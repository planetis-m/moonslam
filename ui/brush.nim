## The brush and the pen of `STYLE.md`: strokes, painted panels, washes and
## hatching. The same `seed` gives the same edge, so that nothing flickers.

import std/math
import kit/types
import canvas

const
  Hairs = 7
  PanelSeed = 81

func rnd*(i, seed: int): float32 =
  ## 0 to 1, always the same for the same two numbers.
  var n = uint32(i) * 0x9E3779B9'u32 + uint32(seed) * 0x85EBCA6B'u32
  n = (n xor (n shr 15)) * 0x2C1B3C6D'u32
  n = (n xor (n shr 12)) * 0x297A2D39'u32
  result = float32((n xor (n shr 15)) and 0xFFFF'u32) / 65535

func wobble*(t: float32; seed: int): float32 =
  ## -1 to 1, smooth.
  let whole = floor(t)
  let i = int(whole)
  let f = t - whole
  let u = f * f * (3 - 2 * f)
  result = (rnd(i, seed) * (1 - u) + rnd(i + 1, seed) * u) * 2 - 1

proc stroke*(c: var Canvas; a, b: Vec2; wide: float32; color: Color; seed: int;
    dry: float32 = 0.55; isDryTwice = false) =
  ## One pull of the brush: blunt where it lands, bristles where it lifts.
  ## `dry` is how far the bristles reach, in widths.
  let way = b - a
  let long = sqrt(way.x * way.x + way.y * way.y)
  if long >= 1:
    let ux = way.x / long
    let uy = way.y / long
    template at(along, side: float32) =
      c.point(a.x + ux * (along) - uy * (side), a.y + uy * (along) + ux * (side))
    let steps = clamp(int(long / (wide * 0.5)), 3, 22)
    let h = wide / 2
    c.start
    for i in 0..steps:
      at(long * float32(i) / float32(steps) * 0.985,
        -h * (0.95 + 0.07 * wobble(float32(i) * 0.8, seed)))
    for i in 0..<Hairs:
      at(long + wide * dry * (rnd(i, seed + 5) - 0.15),
        -h + wide * (float32(i) + 0.3) / float32(Hairs))
      if i < Hairs - 1:
        at(long - min(wide * dry * 0.5 * rnd(i, seed + 9), long * 0.5),
          -h + wide * (float32(i) + 0.9) / float32(Hairs))
    for i in 0..steps:
      at(long * (1 - float32(i) / float32(steps)) * 0.985,
        h * (0.95 + 0.07 * wobble(float32(i) * 0.8, seed + 31)))
    if isDryTwice:
      for i in 0..<Hairs:
        at(-wide * dry * (rnd(i, seed + 15) - 0.15),
          h - wide * (float32(i) + 0.3) / float32(Hairs))
        if i < Hairs - 1:
          at(min(wide * dry * 0.5 * rnd(i, seed + 19), long * 0.5),
            h - wide * (float32(i) + 0.9) / float32(Hairs))
    else:
      for i in 0..3:
        at(-wide * (0.05 + 0.1 * rnd(i, seed + 3)), h * (0.62 - 0.41 * float32(i)))
    fillShape c, color

type
  Side {.pure.} = enum
    Top, Right, Low, Left

proc edge(c: var Canvas; box: Rect; side: Side; color: Color; seed: int; k: float32) =
  ## A strip of brushed edge. It only touches the box: over it, it would show.
  let long = if side in {Top, Low}: box.w else: box.h
  let n = clamp(int(long / (15 * k)), 4, 40)
  template at(t, out1: float32) =
    case side
    of Side.Top: c.point(box.x + box.w * t, box.y - out1)
    of Low: c.point(box.x + box.w * t, box.y + box.h + out1)
    of Side.Left: c.point(box.x - out1, box.y + box.h * t)
    of Side.Right: c.point(box.x + box.w + out1, box.y + box.h * t)
  c.start
  at(0, 0)
  for i in 0..n:
    at(float32(i) / float32(n), 5 * k * (0.55 + 0.45 * wobble(float32(i) * 0.55, seed)) *
      (0.7 + 0.3 * rnd(i, seed)))
  at(1, 0)
  fillShape c, color

proc panel*(c: var Canvas; box: Rect; color: Color; k: float32; seed = PanelSeed) =
  ## A painted panel. Its edge reaches 5k further out.
  # Whole points, so that the edges meet it without a seam.
  let x = floor(box.x)
  let y = floor(box.y)
  let whole = rect(x, y, floor(box.x + box.w) - x, floor(box.y + box.h) - y)
  c.fill(whole, color)
  for side in Side: c.edge(whole, side, color, seed + ord(side), k)

proc wash*(c: var Canvas; right: float32; color: Color; u: float32) =
  ## Covers the window's left side as far as `right`, with bristles there.
  const Pieces = 5
  let x = floor(right - 9 * u)
  c.fill(rect(0, 0, x, c.height), color)
  var y: float32 = 0
  var n = 0
  for piece in 1..Pieces:
    let stop = if piece == Pieces: c.height else: floor(c.height * float32(piece) / float32(Pieces))
    c.start
    c.point(x, y)
    while y < stop:
      let thick = u * (0.8 + 2.6 * rnd(n, 21))
      let long = 9 * u + 5.5 * u * wobble(y / (24 * u), 7) + 4 * u * (rnd(n, 3) - 0.5)
      let low = min(stop, y + thick)
      c.point(x + long - 0.5 * u, y)
      c.point(x + long, (y + low) / 2)
      c.point(x + long - 0.7 * u, low)
      if rnd(n, 5) > 0.45: c.point(x + long - u * (2 + 5 * rnd(n, 9)), min(stop, low + 0.25 * u))
      y = min(stop, low + 0.5 * u)
      inc n
    c.point(x, stop)
    fillShape c, color

proc floorWash*(c: var Canvas; top: float32; color: Color; u: float32) =
  ## The same along the window's lower edge.
  const Pieces = 8
  let y = floor(top + 5 * u)
  c.fill(rect(0, y, c.width, c.height - y), color)
  var x: float32 = 0
  var n = 0
  for piece in 1..Pieces:
    let stop = if piece == Pieces: c.width else: floor(c.width * float32(piece) / float32(Pieces))
    c.start
    c.point(x, y)
    while x < stop:
      let thick = u * (1 + 3 * rnd(n, 23))
      let long = 5 * u + 2.4 * u * wobble(x / (24 * u), 11) + 2.4 * u * (rnd(n, 3) - 0.5)
      let far = min(stop, x + thick)
      c.point(x, y - long + 0.4 * u)
      c.point((x + far) / 2, y - long)
      c.point(far, y - long + 0.6 * u)
      if rnd(n, 5) > 0.45: c.point(min(stop, far + 0.25 * u), y - long + u * (1 + 3 * rnd(n, 9)))
      x = min(stop, far + 0.5 * u)
      inc n
    c.point(stop, y)
    fillShape c, color

proc hatch*(c: var Canvas; box: Rect; color: Color; k: float32; gap: float32 = 7) =
  ## Parallel pen lines, falling to the right as the arena's shadows do.
  let was = c.clip
  c.clip = overlap(was, c.placed(box))
  var x = -box.h
  while x < box.w:
    c.line(vec2(box.x + x, box.y), vec2(box.x + x + box.h, box.y + box.h), color, 1.6 * k)
    x += gap * k * 1.414
  c.clip = was

proc band(c: var Canvas; x, y, w, h, tip: float32; color: Color) =
  ## `tip` is how far its two ends stand out.
  if tip <= 0: c.fill(rect(x, y, w, h), color)
  else:
    c.polygon([vec2(x, y), vec2(x + w, y), vec2(x + w + tip, y + h / 2), vec2(x + w, y + h),
      vec2(x, y + h), vec2(x - tip, y + h / 2)], color)

proc bar*(c: var Canvas; x, y, w, h: float32; share, late, shield: float32; color: Color;
    k: float32; isTheirs: bool) =
  ## Square ends for friends, points for enemies; `x`, `y` at its top left.
  let tip: float32 = if isTheirs: h * 0.75 else: 0
  c.band(x - 2 * k, y - 2 * k, w + 4 * k, h + 4 * k, tip, Night)
  if isTheirs and share > 0:
    c.polygon([vec2(x, y), vec2(x, y + h), vec2(x - tip, y + h / 2)], color)
    if share > 0.98: c.polygon([vec2(x + w, y), vec2(x + w + tip, y + h / 2), vec2(x + w, y + h)],
      color)
  if late > share: c.fill(rect(x + w * share, y, w * (late - share), h), Shade)
  c.fill(rect(x, y, w * share, h), color)
  if shield > 0:
    let wide = w * min(shield, 1)
    c.fill(rect(min(x + w * share, x + w - wide), y, wide, h), Shade)
  for i in 1..4:
    c.fill(rect(x + w * float32(i) / 5, y, 1.4 * k, h * 0.55), Night)

proc keyWidth*(c: Canvas; text: string; size: float32): float32 =
  max(24 * size / Tiny, c.wide(text, size, Bold) + 14 * size / Tiny)

proc key*(c: var Canvas; text: string; x, y, size: float32; ink: Color): float32 {.discardable.} =
  ## A keycap in outline; `x` is its left end. Returns its width.
  let k = size / Tiny
  result = c.keyWidth(text, size)
  c.frame(rect(x, y - 12 * k, result, 24 * k), ink, 1.6 * k, 5 * k)
  c.text(text, x + result / 2, y, size, ink, Center, Bold)

proc mouse*(c: var Canvas; x, y, size: float32; ink: Color;
    isRight = false): float32 {.discardable.} =
  ## A mouse with one button pressed, as large as a keycap. Returns its width.
  let k = size / Tiny
  result = 18 * k
  let left = if isRight: x + 9 * k else: x + 3.4 * k
  c.frame(rect(x, y - 12 * k, result, 24 * k), ink, 1.6 * k, 8 * k)
  c.fill(rect(left, y - 8.6 * k, 5.6 * k, 8 * k), ink, 2 * k)
  c.line(vec2(x + k, y + 1.4 * k), vec2(x + result - k, y + 1.4 * k), ink, 1.6 * k)
