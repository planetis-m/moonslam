## The logo alone, for pages outside of the game.
##
##   logo FOLDER WIDTH
##
## Saves `moonslam.png`, transparent around a dark edge that keeps the letters
## readable on any ground, and `moonslam-dark.png` on Night. Run it with
## SDL_VIDEO_DRIVER=offscreen from the game's folder.

import std/[cmdline, math, parseutils, paths, syncio]
import kit/[sdl, types]
import ../gfx
import ../ui/[canvas, logo, painter]
import staging

const
  Tall = 0.47                 ## of the width
  Border = 0.05'f32
  Edge = 0.016'f32            ## how thick the dark edge is

proc shoot(r: var Renderer; p: var Painter; c: var Canvas; ground: Color;
    width, height: int; hasEdge: bool): seq[uint8] {.raises.} =
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 35, 1.5)
  result = @[]
  # Letters and shapes are complete after a few frames.
  for frame in 0..3:
    c.begin(float32(width), float32(height))
    c.fill(rect(0, 0, c.width, c.height), ground)
    let x = Border * c.width
    let y = Border * c.width - 0.01 * c.width
    let wide = c.width - 2 * x
    if hasEdge:
      for i in 0..<96:
        let turn = float32(i) * float32(PI) / 48
        c.logo(x + cos(turn) * Edge * c.width, y + sin(turn) * Edge * c.width, wide,
          letters = Night, face = Night)
    c.logo(x, y, wide)
    r.begin
    show p, r, c
    result = r.finishAndRead(eye, 0.016)

proc main() {.raises.} =
  let folder = paramStr(1)
  var width = 0
  if parseInt(paramStr(2), width) == 0: quit "logo FOLDER WIDTH"
  let height = int(float32(width) * Tall)
  if not SDL_Init(SDL_INIT_VIDEO): quit "no video"
  var r = openRenderer(width, height, path("gfx/shaders/spv"))
  var c = openCanvas(path("art"), path("ui/drawings.txt"))
  var p = openPainter(r, c, path("art"))
  var dark = r.shoot(p, c, Night, width, height, false)
  saveSolid folder & "/moonslam-dark.png", dark, width, height
  # What differs between black and white behind it is what shows through.
  let onBlack = r.shoot(p, c, Color(0x000000FF'u32), width, height, true)
  let onWhite = r.shoot(p, c, Color(0xFFFFFFFF'u32), width, height, true)
  var clear = onBlack
  for i in 0..<width * height:
    let solid = clamp(255 - (int(onWhite[i * 4 + 1]) - int(onBlack[i * 4 + 1])), 0, 255)
    for j in 0..2:
      clear[i * 4 + j] = if solid == 0: 0'u8
        else: uint8(min(255, int(onBlack[i * 4 + j]) * 255 div solid))
    clear[i * 4 + 3] = uint8(solid)
  save folder & "/moonslam.png", clear, width, height
  p.close
  r.close

try: main()
except ErrorCode as e: quit "failed: " & $e & ", " & $SDL_GetError()
