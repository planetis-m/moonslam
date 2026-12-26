## What a match looks like, without a window. Only the bodies need a graphics
## card, for their shapes.

import std/[paths, syncio]
import kit/sdl
import ../gfx
from ../gfx/device import ShaderFormat
import picture/[fights, looks, poses, secrets]

proc main() {.raises.} =
  testSecrets()
  testLooks()
  testFightsShown()
  if not SDL_Init(SDL_INIT_VIDEO) or
      not SDL_GPUSupportsShaderFormats(ShaderFormat, nil):
    echo "skip: no graphics card for the bodies"
    return
  var r = openRenderer(320, 200, path"gfx/shaders")
  testPoses r
  r.close()
  echo "ok"

try: main()
except ErrorCode as e: quit "failed: " & $e
