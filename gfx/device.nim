## Owning SDL GPU resources. Each handle releases itself when it goes out of
## scope or its owner is overwritten, and can't be copied. SDL keeps a released
## resource alive until the frames that use it are done.
##
## A failed SDL call raises `Failure`, with SDL's reason in `SDL_GetError()`.

import kit/sdl

type
  GpuDevice* = nil ptr SDL_GPUDevice

  Releasable* = concept
    proc release(device: GpuDevice; raw: nil ptr Self)

proc release*(device: GpuDevice; raw: nil ptr SDL_GPUTexture) =
  SDL_ReleaseGPUTexture(device, raw)
proc release*(device: GpuDevice; raw: nil ptr SDL_GPUSampler) =
  SDL_ReleaseGPUSampler(device, raw)
proc release*(device: GpuDevice; raw: nil ptr SDL_GPUBuffer) =
  SDL_ReleaseGPUBuffer(device, raw)
proc release*(device: GpuDevice; raw: nil ptr SDL_GPUTransferBuffer) =
  SDL_ReleaseGPUTransferBuffer(device, raw)

type
  Owned*[T: Releasable] = object
    device: GpuDevice
    raw: nil ptr T

  GpuTexture* = Owned[SDL_GPUTexture]
  GpuSampler* = Owned[SDL_GPUSampler]
  GpuBuffer* = Owned[SDL_GPUBuffer]
  TransferBuffer = Owned[SDL_GPUTransferBuffer]

proc `=destroy`*[T: Releasable](x: Owned[T]) =
  if x.raw != nil:
    release(x.device, x.raw)
proc `=wasMoved`*[T: Releasable](x: var Owned[T]) =
  x.raw = nil
proc `=copy`*[T: Releasable](dest: var Owned[T]; src: Owned[T]) {.error.}

proc own[T: Releasable](device: GpuDevice; raw: nil ptr T): Owned[T]
    {.raises.} =
  ## Takes over what an `SDL_CreateGPU…` call returned.
  if raw == nil:
    raise Failure
  result = Owned[T](device: device, raw: raw)

func handle*[T: Releasable](x: Owned[T]): nil ptr T = x.raw
  ## The SDL object; nil when nothing is open.

func sampled*(t: GpuTexture; s: GpuSampler): SDL_GPUTextureSamplerBinding =
  result = SDL_GPUTextureSamplerBinding(texture: t.raw, sampler: s.raw)

# -----------------------------------------------------------------------------
# Creating

proc openSampler*(device: GpuDevice; wrapU, wrapV: SDL_GPUSamplerAddressMode;
    mips = 1): GpuSampler {.raises.} =
  ## A linear sampler that also blends between `mips` levels.
  let mipmapMode =
    if mips > 1: SDL_GPU_SAMPLERMIPMAPMODE_LINEAR
    else: SDL_GPU_SAMPLERMIPMAPMODE_NEAREST
  var info = SDL_GPUSamplerCreateInfo(min_filter: SDL_GPU_FILTER_LINEAR,
    mag_filter: SDL_GPU_FILTER_LINEAR, mipmap_mode: mipmapMode,
    address_mode_u: wrapU, address_mode_v: wrapV,
    address_mode_w: SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE,
    max_lod: float32(mips - 1))
  result = own(device, SDL_CreateGPUSampler(device, addr info))

# -----------------------------------------------------------------------------
# Commands and uploads

proc openCommands*(device: GpuDevice): nil ptr SDL_GPUCommandBuffer
    {.raises.} =
  result = SDL_AcquireGPUCommandBuffer(device)
  if result == nil:
    raise Failure

proc submit*(commands: nil ptr SDL_GPUCommandBuffer) {.raises.} =
  if not SDL_SubmitGPUCommandBuffer(commands):
    raise Failure

proc pushVertexUniform*[T](commands: nil ptr SDL_GPUCommandBuffer; slot: int;
    value: T) =
  var value = value
  SDL_PushGPUVertexUniformData(commands, uint32(slot), addr value,
    uint32(sizeof(T)))

proc pushFragmentUniform*[T](commands: nil ptr SDL_GPUCommandBuffer; slot: int;
    value: T) =
  var value = value
  SDL_PushGPUFragmentUniformData(commands, uint32(slot), addr value,
    uint32(sizeof(T)))

proc stage(device: GpuDevice; data: nil pointer; size: int): TransferBuffer
    {.raises.} =
  ## A transfer buffer holding a copy of `data`.
  var info = SDL_GPUTransferBufferCreateInfo(
    usage: SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD, size: uint32(size))
  result = own(device, SDL_CreateGPUTransferBuffer(device, addr info))
  let mapped = SDL_MapGPUTransferBuffer(device, result.raw, false)
  if mapped == nil or data == nil:
    raise Failure
  copyMem(mapped, data, size)
  SDL_UnmapGPUTransferBuffer(device, result.raw)

proc uploadTexture*(device: GpuDevice; format: SDL_GPUTextureFormat;
    width, height, pixelSize: int; pixels: nil pointer): GpuTexture {.raises.} =
  var info = SDL_GPUTextureCreateInfo(`type`: SDL_GPU_TEXTURETYPE_2D, format: format,
    usage: SDL_GPU_TEXTUREUSAGE_SAMPLER, width: uint32(width), height: uint32(height),
    layer_count_or_depth: 1, num_levels: 1, sample_count: SDL_GPU_SAMPLECOUNT_1)
  result = own(device, SDL_CreateGPUTexture(device, addr info))
  let staged = stage(device, pixels, width * height * pixelSize)
  let commands = openCommands(device)
  let pass = SDL_BeginGPUCopyPass(commands)
  var source = SDL_GPUTextureTransferInfo(transfer_buffer: staged.raw,
    pixels_per_row: uint32(width), rows_per_layer: uint32(height))
  var region = SDL_GPUTextureRegion(texture: result.raw, w: uint32(width),
    h: uint32(height), d: 1)
  SDL_UploadToGPUTexture(pass, addr source, addr region, false)
  SDL_EndGPUCopyPass(pass)
  submit(commands)

proc uploadBuffer*[T](device: GpuDevice; usage: SDL_GPUBufferUsageFlags;
    items: seq[T]): GpuBuffer {.raises.} =
  ## `items` must not be empty.
  let size = items.len * sizeof(T)
  var info = SDL_GPUBufferCreateInfo(usage: usage, size: uint32(size))
  result = own(device, SDL_CreateGPUBuffer(device, addr info))
  let staged = stage(device, addr items[0], size)
  let commands = openCommands(device)
  let pass = SDL_BeginGPUCopyPass(commands)
  var source = SDL_GPUTransferBufferLocation(transfer_buffer: staged.raw)
  var region = SDL_GPUBufferRegion(buffer: result.raw, size: uint32(size))
  SDL_UploadToGPUBuffer(pass, addr source, addr region, false)
  SDL_EndGPUCopyPass(pass)
  submit(commands)
