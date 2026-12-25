## Draws the mouse pointers into `art/pointers`, each once for every sharpness a
## screen may have. Run it from the game's folder.

import std/[colors, math]
import kit/types
import ../app/pointer
import ../ui/style
import staging

const
  Size = 32                   ## of a picture, in points
  Line: float32 = 1.9         ## how thick the ink is
  Corners = [Vec2(x: 3.5, y: 3.5), Vec2(x: 24, y: 11.5), Vec2(x: 14.6, y: 14.6),
    Vec2(x: 11.5, y: 24)]
  Moon = Vec2(x: 21.5, y: 21.5)
  MoonSize: float32 = 5
  Middle = Vec2(x: 16, y: 16) ## of the ring: half of `Size`
  RingSize: float32 = 10      ## from its middle to the middle of its line
  RingLine: float32 = 1       ## half of it
  Dot: float32 = 1.5
  RingInk: float32 = 1.5

proc toArrow(p: Vec2): float32 =
  ## How far `p` is from the arrow's edge, less than 0 inside.
  var nearest: float32 = 1e9
  var isInside = false
  var b = Corners[high(Corners)]
  for a in Corners:
    let side = b - a
    let way = p - a
    let t = clamp((way.x * side.x + way.y * side.y) / (side.x * side.x + side.y * side.y), 0, 1)
    let gap = way - side * t
    nearest = min(nearest, gap.x * gap.x + gap.y * gap.y)
    if (a.y > p.y) != (b.y > p.y) and way.x < side.x * way.y / side.y: isInside = not isInside
    b = a
  result = if isInside: -sqrt(nearest) else: sqrt(nearest)

proc toMoon(p: Vec2): float32 =
  let way = p - Moon
  result = sqrt(way.x * way.x + way.y * way.y) - MoonSize

proc toRing(p: Vec2): float32 =
  ## The same for the ring and the dot in it.
  let way = p - Middle
  let far = sqrt(way.x * way.x + way.y * way.y)
  result = min(abs(far - RingSize) - RingLine, far - Dot)

func over(top, low: Color; cover: float32): Color =
  ## `low` where `cover` is 0, `top` where it is 1.
  result = Color(0'u32)
  for i in 0..3:
    let shift = 8 * i
    let a = float32((uint32(top) shr shift) and 0xFF)
    let b = float32((uint32(low) shr shift) and 0xFF)
    result = Color(uint32(result) or (uint32(b + (a - b) * cover + 0.5) shl shift))

proc colorOf(kind: PointerKind; x, y, scale: int): Color =
  ## Of one pixel, when a point is `scale` pixels wide.
  let sharp = float32(scale)
  let p = vec2((float32(x) + 0.5) / sharp, (float32(y) + 0.5) / sharp)
  template covers(gap: float32): float32 = clamp(0.5 - (gap) * sharp, 0, 1)
  case kind
  of Arrow:
    let arrow = toArrow(p)
    let moon = toMoon(p)
    result = over(Brass, Night, covers(moon))
    result = over(Night, result, covers(arrow - Line))
    result = over(Paper, result, covers(arrow))
    result = fade(result, covers(min(arrow, moon) - Line))
  of Ring:
    let ring = toRing(p)
    result = fade(over(Paper, Night, covers(ring)), covers(ring - RingInk))

proc main() =
  for kind in PointerKind:
    for scale in 1..Sharpest:
      let size = Size * scale
      var pixels: seq[uint8] = @[]
      for y in 0..<size:
        for x in 0..<size:
          let color = uint32(colorOf(kind, x, y, scale))
          for i in 0..3: add pixels, uint8((color shr (24 - 8 * i)) and 0xFF)
      save fileOf(kind, scale), pixels, size, size

main()
