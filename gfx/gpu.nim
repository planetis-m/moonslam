## What the renderer needs from SDL's GPU API besides `device`: pipelines
## with any state, textures to draw into, and buffers refilled every frame.
##
## A failed SDL call raises `Failure`, with SDL's reason in `SDL_GetError()`.

import std/[paths, syncio]
import kit/sdl
import bindings, device, failing
export bindings, device

type
  Commands* = nil ptr SDL_GPUCommandBuffer
  RenderPass* = nil ptr SDL_GPURenderPass
  RawBuffer* = nil ptr SDL_GPUBuffer
  RawTexture* = nil ptr SDL_GPUTexture

# -----------------------------------------------------------------------------
# Resources that `device` can't open

type
  Canvas* = object
    ## A texture to draw into.
    device: GpuDevice
    raw: RawTexture
    width*, height*: int

proc `=destroy`*(x: Canvas) =
  if x.raw != nil: SDL_ReleaseGPUTexture(x.device, x.raw)
proc `=wasMoved`*(x: var Canvas) =
  x.raw = nil
proc `=copy`*(dest: var Canvas; src: Canvas) {.error.}

func handle*(x: Canvas): RawTexture = x.raw

proc openCanvas*(device: GpuDevice; width, height: int;
    format: SDL_GPUTextureFormat; usage: SDL_GPUTextureUsageFlags;
    samples: SDL_GPUSampleCount = SDL_GPU_SAMPLECOUNT_1): Canvas {.raises.} =
  var info = SDL_GPUTextureCreateInfo(`type`: SDL_GPU_TEXTURETYPE_2D,
    format: format, usage: usage, width: uint32(width),
    height: uint32(height), layer_count_or_depth: 1, num_levels: 1,
    sample_count: samples)
  let raw = SDL_CreateGPUTexture(device, addr info)
  if raw == nil: raise Failure
  result = Canvas(device: device, raw: raw, width: width, height: height)

# -----------------------------------------------------------------------------
# Pipelines

type
  Blend* {.pure.} = enum
    None      ## replaces what is there
    Mix       ## by alpha
    Over      ## colours already multiplied by alpha; adds where alpha is 0
    Hidden    ## no colour at all

  Input* {.pure.} = enum
    ## Where the vertices come from.
    None      ## the shader makes them up
    Stiff     ## a shape's vertices
    Skinned   ## and its weights
    Rows      ## `rows` vec4s per instance

  Stencil* = object
    ## Compares the stencil with the reference under `mask`.
    test*: SDL_GPUCompareOp = SDL_GPU_COMPAREOP_ALWAYS
    pass*: SDL_GPUStencilOp = SDL_GPU_STENCILOP_KEEP
    mask*: uint8 = 255
    writes*: uint8 = 0

  ShaderUse* = object
    ## A compiled shader and how many of each resource it declares.
    file*: string
    samplers*, buffers*, uniforms*: int

  PipelineLook* = object
    vertex*, fragment*: ShaderUse
    input*: Input = None
    rows*: int
    blend*: Blend
    cullBack*: bool
    depth*: SDL_GPUCompareOp = SDL_GPU_COMPAREOP_LESS_OR_EQUAL
    writesDepth*: bool
    stencil*: Stencil
    colorFormat*, depthFormat*: SDL_GPUTextureFormat
    samples*: SDL_GPUSampleCount = SDL_GPU_SAMPLECOUNT_1

const
  StiffSize: uint32 = 44   ## bytes of a shape's vertex
  SkinningSize: uint32 = 8
  NoFormat* = SDL_GPU_TEXTUREFORMAT_INVALID

proc openShader*(device: GpuDevice; folder: Path; use: ShaderUse;
    stage: SDL_GPUShaderStage): nil ptr SDL_GPUShader {.raises.} =
  let file = $(folder / path(use.file & ".spv"))
  var code = ""
  try:
    code = readFile(file)
  except ErrorCode as e:
    fail(e, "read " & file & ": " & $e)
  var info = SDL_GPUShaderCreateInfo(code_size: csize_t(code.len),
    code: cast[nil ptr uint8](readRawData(code)), entrypoint: "main".cstring,
    format: SDL_GPU_SHADERFORMAT_SPIRV, stage: stage,
    num_samplers: uint32(use.samplers),
    num_storage_buffers: uint32(use.buffers),
    num_uniform_buffers: uint32(use.uniforms))
  result = SDL_CreateGPUShader(device, addr info)
  if result == nil: raise Failure

func attribute(location, slot, offset: int; format: SDL_GPUVertexElementFormat):
    SDL_GPUVertexAttribute =
  SDL_GPUVertexAttribute(location: uint32(location), buffer_slot: uint32(slot),
    format: format, offset: uint32(offset))

proc describe*(look: PipelineLook; vertex, fragment: nil ptr SDL_GPUShader;
    info: var SDL_GPUGraphicsPipelineCreateInfo;
    target: var SDL_GPUColorTargetDescription;
    attributes: var array[8, SDL_GPUVertexAttribute];
    streams: var array[2, SDL_GPUVertexBufferDescription]) =
  ## Fills in what SDL wants to know. `info` points into the others, so they
  ## must stay where they are.
  var (at, streamCount) = (0, 0)
  proc read(attributes: var array[8, SDL_GPUVertexAttribute]; at: var int;
      slot, offset: int; format: SDL_GPUVertexElementFormat) {.nimcall.} =
    attributes[at] = attribute(at, slot, offset, format)
    inc at
  case look.input
  of None: discard
  of Stiff, Skinned:
    streams[0] = SDL_GPUVertexBufferDescription(slot: 0, pitch: StiffSize,
      input_rate: SDL_GPU_VERTEXINPUTRATE_VERTEX)
    streamCount = 1
    attributes.read(at, 0, 0, SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3)
    attributes.read(at, 0, 12, SDL_GPU_VERTEXELEMENTFORMAT_SHORT4_NORM)
    attributes.read(at, 0, 20, SDL_GPU_VERTEXELEMENTFORMAT_BYTE4_NORM)
    attributes.read(at, 0, 24, SDL_GPU_VERTEXELEMENTFORMAT_FLOAT4)
    attributes.read(at, 0, 40, SDL_GPU_VERTEXELEMENTFORMAT_UBYTE4)
    if look.input == Skinned:
      streams[1] = SDL_GPUVertexBufferDescription(slot: 1, pitch: SkinningSize,
        input_rate: SDL_GPU_VERTEXINPUTRATE_VERTEX)
      streamCount = 2
      attributes.read(at, 1, 0, SDL_GPU_VERTEXELEMENTFORMAT_UBYTE4)
      attributes.read(at, 1, 4,
        SDL_GPU_VERTEXELEMENTFORMAT_UBYTE4_NORM)
  of Rows:
    streamCount = 1
    streams[0] = SDL_GPUVertexBufferDescription(slot: 0,
      pitch: uint32(look.rows * 16),
      input_rate: SDL_GPU_VERTEXINPUTRATE_INSTANCE)
    for i in 0..<look.rows:
      attributes.read(at, 0, i * 16,
        SDL_GPU_VERTEXELEMENTFORMAT_FLOAT4)
  var input = SDL_GPUVertexInputState()
  if streamCount > 0:
    input = SDL_GPUVertexInputState(
      vertex_buffer_descriptions: addr streams[0],
      num_vertex_buffers: uint32(streamCount),
      vertex_attributes: addr attributes[0],
      num_vertex_attributes: uint32(at))

  target = SDL_GPUColorTargetDescription(format: look.colorFormat)
  target.blend_state.enable_blend = look.blend in {Mix, Over}
  target.blend_state.src_color_blendfactor =
    if look.blend == Over: SDL_GPU_BLENDFACTOR_ONE
    else: SDL_GPU_BLENDFACTOR_SRC_ALPHA
  target.blend_state.dst_color_blendfactor =
    SDL_GPU_BLENDFACTOR_ONE_MINUS_SRC_ALPHA
  target.blend_state.color_blend_op = SDL_GPU_BLENDOP_ADD
  target.blend_state.src_alpha_blendfactor = SDL_GPU_BLENDFACTOR_ONE
  target.blend_state.dst_alpha_blendfactor =
    SDL_GPU_BLENDFACTOR_ONE_MINUS_SRC_ALPHA
  target.blend_state.alpha_blend_op = SDL_GPU_BLENDOP_ADD
  target.blend_state.enable_color_write_mask = look.blend == Hidden

  let marks = SDL_GPUStencilOpState(fail_op: SDL_GPU_STENCILOP_KEEP,
    pass_op: look.stencil.pass, depth_fail_op: SDL_GPU_STENCILOP_KEEP,
    compare_op: look.stencil.test)
  let hasDepth = look.depthFormat != NoFormat
  let hasColor = look.colorFormat != NoFormat
  info = SDL_GPUGraphicsPipelineCreateInfo(vertex_shader: vertex,
    fragment_shader: fragment, vertex_input_state: input,
    primitive_type: SDL_GPU_PRIMITIVETYPE_TRIANGLELIST,
    rasterizer_state: SDL_GPURasterizerState(
      fill_mode: SDL_GPU_FILLMODE_FILL,
      cull_mode: if look.cullBack: SDL_GPU_CULLMODE_BACK
        else: SDL_GPU_CULLMODE_NONE,
      front_face: SDL_GPU_FRONTFACE_COUNTER_CLOCKWISE,
      enable_depth_clip: true),
    multisample_state: SDL_GPUMultisampleState(sample_count: look.samples),
    depth_stencil_state: SDL_GPUDepthStencilState(compare_op: look.depth,
      front_stencil_state: marks, back_stencil_state: marks,
      compare_mask: look.stencil.mask, write_mask: look.stencil.writes,
      enable_depth_test: hasDepth, enable_depth_write: look.writesDepth,
      enable_stencil_test: look.stencil.test != SDL_GPU_COMPAREOP_ALWAYS or
        look.stencil.pass != SDL_GPU_STENCILOP_KEEP),
    target_info: SDL_GPUGraphicsPipelineTargetInfo(
      color_target_descriptions: addr target,
      num_color_targets: if hasColor: 1 else: 0,
      depth_stencil_format: look.depthFormat,
      has_depth_stencil_target: hasDepth))

# -----------------------------------------------------------------------------
# Buffers refilled every frame

type
  Stream* = object
    ## Data the processor writes anew each frame. The buffer grows when needed
    ## and SDL swaps it out while an earlier frame still reads it.
    device: GpuDevice
    usage: SDL_GPUBufferUsageFlags
    buffer: RawBuffer
    staging: nil ptr SDL_GPUTransferBuffer
    size: int

proc `=destroy`*(x: Stream) =
  if x.buffer != nil: SDL_ReleaseGPUBuffer(x.device, x.buffer)
  if x.staging != nil: SDL_ReleaseGPUTransferBuffer(x.device, x.staging)
proc `=wasMoved`*(x: var Stream) =
  x.buffer = nil
  x.staging = nil
proc `=copy`*(dest: var Stream; src: Stream) {.error.}

func handle*(x: Stream): RawBuffer = x.buffer

proc openStream*(device: GpuDevice; usage: SDL_GPUBufferUsageFlags;
    size: int): Stream {.raises.} =
  var info = SDL_GPUBufferCreateInfo(usage: usage, size: uint32(size))
  var staging = SDL_GPUTransferBufferCreateInfo(
    usage: SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD, size: uint32(size))
  result = Stream(device: device, usage: usage, size: size,
    buffer: SDL_CreateGPUBuffer(device, addr info),
    staging: SDL_CreateGPUTransferBuffer(device, addr staging))
  if result.buffer == nil or result.staging == nil: raise Failure

proc refill*[T](s: var Stream; pass: nil ptr SDL_GPUCopyPass; items: seq[T])
    {.raises.} =
  ## Sends `items` as the stream's new contents.
  if items.len == 0: return
  let size = items.len * sizeof(T)
  if size > s.size:
    s = openStream(s.device, s.usage, size + size div 2)
  let mapped = SDL_MapGPUTransferBuffer(s.device, s.staging, true)
  if mapped == nil: raise Failure
  copyMem(mapped, addr items[0], size)
  SDL_UnmapGPUTransferBuffer(s.device, s.staging)
  var source = SDL_GPUTransferBufferLocation(transfer_buffer: s.staging)
  var region = SDL_GPUBufferRegion(buffer: s.buffer, size: uint32(size))
  SDL_UploadToGPUBuffer(pass, addr source, addr region, true)

# -----------------------------------------------------------------------------
# Reading back

proc readCanvas*(device: GpuDevice; commands: Commands; canvas: Canvas):
    seq[uint8] {.raises.} =
  ## Submits `commands`, waits for them and returns the canvas's pixels, four
  ## bytes each, rows from the top. Slow: for tests and still pictures.
  let size = canvas.width * canvas.height * 4
  var info = SDL_GPUTransferBufferCreateInfo(
    usage: SDL_GPU_TRANSFERBUFFERUSAGE_DOWNLOAD, size: uint32(size))
  let staging = SDL_CreateGPUTransferBuffer(device, addr info)
  if staging == nil: raise Failure
  defer: SDL_ReleaseGPUTransferBuffer(device, staging)
  let pass = SDL_BeginGPUCopyPass(commands)
  var region = SDL_GPUTextureRegion(texture: canvas.raw,
    w: uint32(canvas.width), h: uint32(canvas.height), d: 1)
  var target = SDL_GPUTextureTransferInfo(transfer_buffer: staging,
    pixels_per_row: uint32(canvas.width),
    rows_per_layer: uint32(canvas.height))
  SDL_DownloadFromGPUTexture(pass, addr region, addr target)
  SDL_EndGPUCopyPass(pass)
  var fence = SDL_SubmitGPUCommandBufferAndAcquireFence(commands)
  if fence == nil: raise Failure
  let waited = SDL_WaitForGPUFences(device, true, addr fence, 1)
  SDL_ReleaseGPUFence(device, fence)
  if not waited: raise Failure
  let mapped = SDL_MapGPUTransferBuffer(device, staging, false)
  if mapped == nil: raise Failure
  result = newSeq[uint8](size)
  copyMem(addr result[0], mapped, size)
  SDL_UnmapGPUTransferBuffer(device, staging)
