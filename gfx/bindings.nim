## What kit doesn't bind yet of SDL's GPU calls and SDL3_ttf.

import kit/sdl
import kit/ffi/ttf

const
  SdlHeader = "<SDL3/SDL.h>"
  TtfHeader = "<SDL3_ttf/SDL_ttf.h>"

type
  SDL_GPUViewport* {.bycopy, importc: "SDL_GPUViewport",
    header: SdlHeader.} = object
    x*, y*, w*, h*: float32
    min_depth*, max_depth*: float32

const
  SDL_GPU_BUFFERUSAGE_GRAPHICS_STORAGE_READ* = 0x00000008'u32

proc SDL_SetGPUViewport*(render_pass: nil ptr SDL_GPURenderPass;
    viewport: ptr SDL_GPUViewport) {.importc, header: SdlHeader, cdecl.}
proc SDL_SetGPUScissor*(render_pass: nil ptr SDL_GPURenderPass;
    scissor: ptr SDL_Rect) {.importc, header: SdlHeader, cdecl.}
proc SDL_SetGPUStencilReference*(render_pass: nil ptr SDL_GPURenderPass;
    reference: uint8) {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUVertexSamplers*(render_pass: nil ptr SDL_GPURenderPass;
    first_slot: uint32; bindings: ptr SDL_GPUTextureSamplerBinding;
    num_bindings: uint32) {.importc, header: SdlHeader, cdecl.}
type SDL_GPUBufferPtr* = nil ptr SDL_GPUBuffer
proc SDL_BindGPUVertexStorageBuffers*(render_pass: nil ptr SDL_GPURenderPass;
    first_slot: uint32; storage_buffers: ptr SDL_GPUBufferPtr;
    num_bindings: uint32) {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUFragmentStorageBuffers*(render_pass: nil ptr SDL_GPURenderPass;
    first_slot: uint32; storage_buffers: ptr SDL_GPUBufferPtr;
    num_bindings: uint32) {.importc, header: SdlHeader, cdecl.}
proc SDL_GPUTextureSupportsFormat*(device: nil ptr SDL_GPUDevice;
    format: SDL_GPUTextureFormat; `type`: SDL_GPUTextureType;
    usage: SDL_GPUTextureUsageFlags): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_WaitForGPUIdle*(device: nil ptr SDL_GPUDevice): bool
  {.importc, header: SdlHeader, cdecl.}

# The window's own picture
proc SDL_ClaimWindowForGPUDevice*(device: nil ptr SDL_GPUDevice;
    window: nil ptr SDL_Window): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseWindowFromGPUDevice*(device: nil ptr SDL_GPUDevice;
    window: nil ptr SDL_Window) {.importc, header: SdlHeader, cdecl.}
proc SDL_SetGPUSwapchainParameters*(device: nil ptr SDL_GPUDevice;
    window: nil ptr SDL_Window; composition: SDL_GPUSwapchainComposition;
    present_mode: SDL_GPUPresentMode): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetGPUSwapchainTextureFormat*(device: nil ptr SDL_GPUDevice;
    window: nil ptr SDL_Window): SDL_GPUTextureFormat
  {.importc, header: SdlHeader, cdecl.}
type SDL_GPUTexturePtr* = nil ptr SDL_GPUTexture
proc SDL_WaitAndAcquireGPUSwapchainTexture*(
    command_buffer: nil ptr SDL_GPUCommandBuffer; window: nil ptr SDL_Window;
    texture: ptr SDL_GPUTexturePtr; width, height: ptr uint32): bool
  {.importc, header: SdlHeader, cdecl.}

proc TTF_GetStringSize*(font: nil ptr TTF_Font; text: cstring; length: csize_t;
    w, h: ptr cint): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetFontAscent*(font: nil ptr TTF_Font): cint
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetGlyphMetrics*(font: nil ptr TTF_Font; ch: uint32;
    minx, maxx, miny, maxy, advance: ptr cint): bool
  {.importc, header: TtfHeader, cdecl.}

type
  SDL_GPUTextureLocation* {.importc, header: SdlHeader.} = object
    texture*: nil ptr SDL_GPUTexture
    mip_level*, layer*, x*, y*, z*: uint32

proc SDL_CopyGPUTextureToTexture*(pass: nil ptr SDL_GPUCopyPass;
    source, destination: ptr SDL_GPUTextureLocation; w, h, d: uint32;
    cycle: bool) {.importc, header: SdlHeader, cdecl.}
