## Saves the scenes of `scenes` as pictures, or compares two folders of them:
##
##   pictures FOLDER [scale=1.25] [Scene ...]
##   pictures compare BEFORE AFTER [Scene ...]
##
## Comparing says how many pixels differ, by how much, and writes both beside
## each other, with the differences, as AFTER/<Scene>-both.png.

import std/[cmdline, parseutils, strutils, syncio]
import kit/sdl
import kit/ffi/stb
import ../gfx
import scenes, staging

const
  Frames = 40
  Plain = 90        # summed over the colours; less isn't seen

type Picture = object
  width, height: int
  pixels: seq[uint8]

proc read(file: string): Picture =
  var file = file
  var w, h, n = cint(0)
  let raw = stbi_load(file.toCString, addr w, addr h, addr n, 4)
  if raw == nil: quit "can't read " & file
  result = Picture(width: int(w), height: int(h),
    pixels: newSeq[uint8](int(w) * int(h) * 4))
  copyMem(addr result.pixels[0], raw, len(result.pixels))
  stbi_image_free(raw)

proc compare(before, after, name: string) =
  let a = read(before & "/" & name & ".png")
  let b = read(after & "/" & name & ".png")
  if a.width != b.width or a.height != b.height:
    quit name & ": the sizes differ"
  var both = Picture(width: a.width * 3, height: a.height,
    pixels: newSeq[uint8](len(a.pixels) * 3))
  var (changed, plain, sum) = (0, 0, 0)
  for y in 0..<a.height:
    for x in 0..<a.width:
      let i = (y * a.width + x) * 4
      var off = 0
      for c in 0..2: off += abs(int(a.pixels[i + c]) - int(b.pixels[i + c]))
      sum += off
      if off > 0: inc changed
      if off > Plain: inc plain
      for c in 0..2:
        let row = y * both.width
        both.pixels[(row + x) * 4 + c] = a.pixels[i + c]
        both.pixels[(row + x + a.width) * 4 + c] = b.pixels[i + c]
        both.pixels[(row + x + a.width * 2) * 4 + c] = uint8(min(255, off))
  saveSolid after & "/" & name & "-both.png", both.pixels, both.width, both.height
  let all = a.width * a.height
  echo name, ": ", float64(changed * 100) / float64(all), " % differ, ",
    float64(plain * 100) / float64(all), " % plainly, on average by ",
    float64(sum) / float64(all * 3)

proc main() {.raises.} =
  if paramCount() == 0: quit "pictures FOLDER | compare BEFORE AFTER, [Scene ...]"
  let comparing = paramStr(1) == "compare"
  if comparing and paramCount() < 3: quit "pictures compare BEFORE AFTER"
  let first = if comparing: 4 else: 2
  var wanted: seq[Scene] = @[]
  var scale = 1.25
  for i in first..paramCount():
    if paramStr(i).startsWith("scale="): discard parseFloat(paramStr(i), scale, 6)
    for s in Scene:
      if $s == paramStr(i): add wanted, s
  if len(wanted) == 0:
    for s in Scene: add wanted, s
  if comparing:
    for s in wanted: compare paramStr(2), paramStr(3), $s
    return
  if not SDL_Init(SDL_INIT_VIDEO): raise Failure
  var r = openRenderer(Width, Height, Shaders)
  apply r, Middling, scale, 1
  let show = openSet(r)
  for scene in wanted:
    start show, scene
    for frame in 0..Frames:
      put show, r, scene, frame
      if frame < Frames: finish r, show.eye, 1 / 60, scene.corner
    var pixels = r.finishAndRead(show.eye, 1 / 60, scene.corner)
    saveSolid paramStr(1) & "/" & $scene & ".png", pixels, Width, Height
    echo scene
  close r
  SDL_Quit()

try: main()
except ErrorCode as e: quit "pictures: " & $e & " " & $SDL_GetError()
