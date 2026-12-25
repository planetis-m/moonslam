## Every way of drawing, opened once and shared by all that ask for the same.
##
## `ask` says what will be needed; worker threads open it. On a computer that
## has never run the game one takes up to a few hundred milliseconds. `need`
## waits for one. SDL doesn't promise that pipelines may be opened on other
## threads, so with `threads` 0 the caller of `work` opens them, one a call.
##
## The workers see only `Shared`: plain memory at one address, without strings.

import std/[atomics, cpuinfo, paths, rawthreads, tables]
import kit/[errors, gpu, sdl]
import kit/ffi/sdl_runtime
import device

const
  MaxPipelines = 512
  MostThreads = 14

type
  PipelineId* = distinct int   ## 0 is none

  State = enum
    Waiting, Working, Done, Failed

  Job = object
    info: SDL_GPUGraphicsPipelineCreateInfo
    target: SDL_GPUColorTargetDescription
    attributes: array[8, SDL_GPUVertexAttribute]
    streams: array[2, SDL_GPUVertexBufferDescription]
    raw: nil ptr SDL_GPUGraphicsPipeline
    state: int                 ## a `State`, for atomics

  Shared = object
    device: GpuDevice
    count: int                 ## jobs that workers may look at
    active: int                ## workers at work
    stop: int
    workers: array[MostThreads, RawThread]  ## here because a thread keeps its address
    started: int
    jobs: array[MaxPipelines, Job]

  Pipelines* = object
    folder: Path
    shared: nil ptr Shared
    known: Table[string, int]
    shaders: Table[string, nil ptr SDL_GPUShader]
    threads*: int              ## how many workers; 0 for none
    late*: int                 ## how many a frame had to wait for

func isNone*(id: PipelineId): bool = int(id) == 0

proc openPipelines*(device: GpuDevice; folder: Path): Pipelines {.raises.} =
  let shared = cast[ptr Shared](alloc0(sizeof(Shared)))
  shared.device = device
  shared.count = 1
  result = Pipelines(folder: folder, shared: shared,
    known: initTable[string, int](),
    shaders: initTable[string, nil ptr SDL_GPUShader](),
    threads: clamp(countProcessors() - 1, 1, MostThreads))

proc claim(job: var Job): bool =
  var expected = ord(Waiting)
  result = atomicCompareExchange(job.state, expected, ord(Working))

proc open(device: GpuDevice; job: var Job) =
  ## For a job that the caller has claimed.
  job.raw = SDL_CreateGPUGraphicsPipeline(device, addr job.info)
  atomicStore(job.state, if job.raw == nil: ord(Failed) else: ord(Done))

proc claimNext(s: ptr Shared): int =
  ## The next job, or 0.
  result = 0
  let count = atomicLoad(s.count)
  for i in 1..<count:
    if atomicLoad(s.jobs[i].state) == ord(Waiting) and claim(s.jobs[i]):
      return i

proc workOn(arg: pointer) {.nimcall.} =
  let s = cast[ptr Shared](arg)
  while atomicLoad(s.stop) == 0:
    let i = claimNext(s)
    if i == 0: break
    open(s.device, s.jobs[i])
  discard atomicFetchSub(s.active, 1)

proc keyOf(look: PipelineLook): string =
  result = look.vertex.file & " " & look.fragment.file
  for n in [ord(look.input), look.rows, ord(look.blend), ord(look.cullBack),
      int(look.depth), ord(look.writesDepth), int(look.stencil.test),
      int(look.stencil.pass), int(look.stencil.mask), int(look.stencil.writes),
      int(look.colorFormat), int(look.depthFormat), int(look.samples)]:
    add result, " "
    add result, $n

proc shaderOf(p: var Pipelines; device: GpuDevice; use: ShaderUse;
    stage: SDL_GPUShaderStage): nil ptr SDL_GPUShader {.raises.} =
  result = p.shaders.getOrDefault(use.file, nil)
  if result == nil:
    result = openShader(device, p.folder, use, stage)
    p.shaders[use.file] = result

proc ask*(p: var Pipelines; look: PipelineLook): PipelineId {.raises.} =
  ## The pipeline that draws like this, which may not be open yet.
  let key = keyOf(look)
  let s = p.shared
  if s == nil: fail(BadOperation, "the pipelines are closed")
  let old = p.known.getOrDefault(key, 0)
  if old > 0: return PipelineId(old)
  let i = s.count
  if i == MaxPipelines: fail(BadOperation, "too many pipelines")
  let vertex = p.shaderOf(s.device, look.vertex, SDL_GPU_SHADERSTAGE_VERTEX)
  let fragment = p.shaderOf(s.device, look.fragment, SDL_GPU_SHADERSTAGE_FRAGMENT)
  let job = addr s.jobs[i]
  describe(look, vertex, fragment, job.info, job.target, job.attributes,
    job.streams)
  job.state = ord(Waiting)
  p.known[key] = i
  atomicStore(s.count, i + 1)
  result = PipelineId(i)

proc left*(p: Pipelines): int =
  ## How many aren't open yet.
  result = 0
  let s = p.shared
  if s != nil:
    for i in 1..<s.count:
      if atomicLoad(s.jobs[i].state) <= ord(Working): inc result

func count*(p: Pipelines): int =
  let s = p.shared
  result = if s == nil: 0 else: s.count - 1

proc join(s: ptr Shared) =
  for i in 0..<s.started: join(s.workers[i])
  s.started = 0

proc work*(p: var Pipelines) =
  ## Sees to it that what was asked for gets opened. Call it now and then.
  let s = p.shared
  if s == nil: return
  if p.threads == 0:
    let i = claimNext(s)
    if i > 0: open(s.device, s.jobs[i])
  elif atomicLoad(s.active) == 0 and p.left > 0:
    s.join
    try:
      for n in 0..<p.threads:
        discard atomicFetchAdd(s.active, 1)
        create(s.workers[n], workOn, s)
        inc s.started
    except:
      discard atomicFetchSub(s.active, 1)
      if s.started == 0: p.threads = 0   # then without them

proc need*(p: var Pipelines; id: PipelineId) {.raises.} =
  ## Returns when it is open.
  let s = p.shared
  if s == nil: fail(BadOperation, "the pipelines are closed")
  if atomicLoad(s.jobs[int(id)].state) == ord(Done): return
  inc p.late
  if claim(s.jobs[int(id)]): open(s.device, s.jobs[int(id)])
  while atomicLoad(s.jobs[int(id)].state) == ord(Working): SDL_Delay(1)
  if atomicLoad(s.jobs[int(id)].state) == ord(Failed):
    # Once more here: SDL keeps errors by thread.
    open(s.device, s.jobs[int(id)])
    if s.jobs[int(id)].raw == nil:
      var name = ""
      for key, i in p.known:
        if i == int(id): name = key
      fail(Failure, "open the pipeline " & name & ": " &
        fromCString(SDL_GetError()))

func handle*(p: Pipelines; id: PipelineId): nil ptr SDL_GPUGraphicsPipeline =
  let s = p.shared
  result = if s == nil: nil else: s.jobs[int(id)].raw

proc close*(p: var Pipelines) =
  let s = p.shared
  if s == nil: return
  atomicStore(s.stop, 1)
  s.join
  for i in 1..<s.count:
    if s.jobs[i].raw != nil:
      SDL_ReleaseGPUGraphicsPipeline(s.device, s.jobs[i].raw)
  for _, shader in p.shaders: SDL_ReleaseGPUShader(s.device, shader)
  dealloc s
  p.shared = nil
