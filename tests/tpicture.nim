## What a match looks like, without a window. Only the bodies need a graphics
## card, for their shapes.

import std/[paths, syncio]
import kit/sdl
import ../gfx
import picture/[fights, looks, poses, secrets]

proc main() {.raises.} =
  testSecrets()
  testLooks()
  testFightsShown()
  if not SDL_Init(SDL_INIT_VIDEO) or
      not SDL_GPUSupportsShaderFormats(SDL_GPU_SHADERFORMAT_SPIRV, nil):
    echo "skip: no graphics card for the bodies"
    return
  var r = openRenderer(320, 200, path"gfx/shaders/spv")
  testPoses r
  r.close()
  echo "ok"

try: main()
except ErrorCode as e: quit "failed: " & $e
