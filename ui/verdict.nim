## WON and LOST: cut letters on one wide pull of ink, with the moon as the O.
## Winning lifts it over the stroke's edge, losing lets it sink, cracked.

import std/math
import kit/types
import ../core/points
import brush, canvas

type
  Part = object
    ## A letter, or the moon. Sizes as in the drawings: a capital is 100 high.
    which: Drawing
    middle: Vec2              ## of the letter in its own drawing
    at: Vec2                  ## from the middle of the word
    lean: float32             ## in radians
    starts: float32           ## seconds until it comes
    seed: int                 ## of a letter's uneven edge

  Place* = object
    ## Where a part lies in the window, `k` large.
    x*, y*, k*, lean*: float32

const
  Won = [
    Part(which: LetterW, middle: vec2(56, 50), at: vec2(-117, 1), lean: -0.045,
      starts: 0.1, seed: 87),
    Part(which: LetterN, middle: vec2(45, 50), at: vec2(126, -1), lean: 0.03,
      starts: 0.18, seed: 83),
    Part(which: Glad, middle: vec2(0, 0), at: vec2(10, -9), lean: -0.03, starts: 0.28)]
  Lost = [
    Part(which: LetterL, middle: vec2(33, 50), at: vec2(-155, -3), lean: -0.02,
      starts: 0.1, seed: 85),
    Part(which: LetterS, middle: vec2(42, 50), at: vec2(48, 1), lean: 0.04,
      starts: 0.18, seed: 84),
    Part(which: LetterT, middle: vec2(41, 50), at: vec2(140, 5), lean: 0.15,
      starts: 0.26, seed: 88),
    Part(which: Grumpy, middle: vec2(0, 0), at: vec2(-61, 13), lean: -0.24, starts: 0.2)]
  MoonSize: float32 = 56
  InkTime: float32 = 0.16     ## the stroke is pulled
  StampedIn: float32 = 0.18   ## a letter, or the moon of a win
  SinkAt: float32 = 0.42      ## the moon of a loss gives way
  SinkFor: float32 = 0.36
  ShineAt: float32 = 0.44
  ShineFor: float32 = 0.14
  Settled* = 0.8'f32          ## seconds until nothing moves any more
  Bend: float32 = 2.2         ## how far a letter's edge is off the straight
  Side: float32 = 24          ## the longest straight piece of it

# Shapes in a leaning place

proc put*(c: var Canvas; w: Place; x, y: float32) =
  let along = cos(w.lean)
  let across = sin(w.lean)
  c.point(w.x + (x * along - y * across) * w.k, w.y + (x * across + y * along) * w.k)

proc cut(c: var Canvas; which: Drawing; middle: Vec2; w: Place; color: Color;
    bend: float32 = 0; seed = 0) =
  ## The drawing as if cut out by hand: its edges give way by `bend`.
  let span = c.drawings.spans[which]
  start c
  let base = len(c.points)
  var first = 0
  for e in span.firstEnd..<span.firstEnd + span.ends:
    let stop = c.drawings.ends[e]
    for i in first..<stop:
      let a = c.drawings.points[span.first + i]
      let b = c.drawings.points[span.first + (if i + 1 == stop: first else: i + 1)]
      let way = b - a
      let pieces = if bend > 0: 1 + int(sqrt(way.x * way.x + way.y * way.y) / Side) else: 1
      for j in 0..<pieces:
        let p = a + way * (float32(j) / float32(pieces))
        c.put(w, p.x - middle.x + bend * wobble(p.y * 0.043 + p.x * 0.011, seed),
          p.y - middle.y + bend * wobble(p.x * 0.043 + p.y * 0.013, seed + 40))
    add c.ends, len(c.points) - base
    first = stop
  fillShape c, color

proc crack(c: var Canvas; w: Place; open: float32) =
  ## From the moon's upper edge down past the brow; `open` from 0 to 1.
  const
    Left = [vec2(9, -57), vec2(4, -43), vec2(13, -34), vec2(8, -23)]
    Right = [vec2(17, -31), vec2(19, -38), vec2(10, -45), vec2(17, -56)]
  if open > 0:
    start c
    for p in Left: c.put(w, p.x, -57 + (p.y + 57) * open)
    for p in Right: c.put(w, p.x, -57 + (p.y + 57) * open)
    fillShape c, Pen

proc moon*(c: var Canvas; which: Drawing; w: Place; color: Color; open: float32;
    edge = Pen) =
  ## With its shadow hatched, as the arena's are; `open` is how far it is cracked.
  const Slant: float32 = 0.70711
  let r = MoonSize * w.k
  c.disc(vec2(w.x, w.y), r + 4.5 * w.k, edge)
  c.disc(vec2(w.x, w.y), r, color)
  for i in 0..3:
    let out1 = (0.935 - 0.06 * float32(i)) * r
    let half = sqrt(r * r - out1 * out1)
    let x = w.x - Slant * out1
    let y = w.y + Slant * out1
    let stop = half * (0.8 - 0.16 * float32(i))
    c.line(vec2(x - Slant * half * 0.95, y - Slant * half * 0.95),
      vec2(x + Slant * stop, y + Slant * stop), Pen, 1.7 * w.k)
  crack c, w, open
  cut c, which, Vec2(), w, Pen

proc shine(c: var Canvas; w: Place; share: float32) =
  ## Seven short strokes over the moon.
  const Count = 7
  for i in 0..<Count:
    let turn = (float32(i) - 3) * 0.28 + 0.07 * (rnd(i, 3) - 0.5)
    let x = sin(turn)
    let y = -cos(turn)
    let long = (if i mod 2 == 1: 25'f32 else: 15'f32) * (0.9 + 0.2 * rnd(i, 9))
    for isEdge in [true, false]:
      let more: float32 = if isEdge: 3.5 else: 0
      let a = MoonSize + 11 - more
      let b = MoonSize + 11 + long * share + more
      let thin = 2.4 + more
      let wide = 5 + more
      start c
      c.put(w, x * a - y * thin, y * a + x * thin)
      c.put(w, x * b - y * wide, y * b + x * wide)
      c.put(w, x * (b + 2) + y * wide, y * (b + 2) - x * wide)
      c.put(w, x * a + y * thin, y * a - x * thin)
      c.fillShape(if isEdge: Pen else: Brass)

proc ink(c: var Canvas; w: Place; left, right, wide: float32; seed: int) =
  ## A brush so wide that its hairs show one by one, and streaks where it ran dry.
  const
    Steps = 9
    Hairs = 15
  let half = wide / 2
  start c
  let base = len(c.points)
  for i in 0..Steps:
    c.put(w, left + (right - left) * float32(i) / float32(Steps),
      -half * (0.95 + 0.07 * wobble(float32(i) * 0.8, seed)))
  for i in 0..<Hairs:
    let y = -half + wide * (float32(i) + 0.3 + 0.4 * rnd(i, seed + 5)) / float32(Hairs)
    c.put(w, right + 15 + 13 * wobble(float32(i) * 0.45, seed + 7) + 17 * rnd(i, seed + 9), y)
    if i < Hairs - 1:
      c.put(w, right + 4 - 22 * rnd(i, seed + 11) * rnd(i, seed + 12),
        y + 0.55 * wide / float32(Hairs))
  for i in 0..Steps:
    c.put(w, right - (right - left) * float32(i) / float32(Steps),
      half * (0.95 + 0.07 * wobble(float32(i) * 0.8, seed + 31)))
  for i in 0..4: c.put(w, left - 4 - 9 * rnd(i, seed + 3), half * (0.66 - 0.33 * float32(i)))
  add c.ends, len(c.points) - base
  for i in 0..2:
    let y = half * (-0.55 + 0.52 * float32(i) + 0.2 * rnd(i, seed + 15))
    let x = right - 42 + 14 * rnd(i, seed + 17)
    c.put(w, x, y)
    c.put(w, right - 20, y - 1.3)
    c.put(w, right - 21, y + 1.3)
    add c.ends, len(c.points) - base
  c.fillShape(Night.fade(0.92), isEvenOdd = true)

# The word

proc letters(c: var Canvas; parts: openArray[Part]; word: Place; hasWon: bool; age: float32) =
  let was = c.opacity
  for part in parts:
    let isMoon = part.which in {Glad, Grumpy}
    let come = easeOut((age - part.starts) / StampedIn)
    var w = Place(x: word.x + part.at.x * word.k, y: word.y + part.at.y * word.k, k: word.k,
      lean: part.lean)
    c.opacity = was * unit((age - part.starts) / 0.06)
    if hasWon: w.k *= mix(if isMoon: 1.6'f32 else: 1.3'f32, 1, come)
    else: w.y -= 16 * word.k * (1 - come)
    if not isMoon: cut c, part.which, part.middle, w, Paper, Bend, part.seed
    elif hasWon:
      if age > ShineAt: shine c, w, easeOut((age - ShineAt) / ShineFor)
      moon c, part.which, w, Brass, 0
    else:
      # It stands straight for a moment.
      let sunk = easeOut((age - SinkAt) / SinkFor)
      w.lean *= sunk
      w.y -= part.at.y * word.k * (1 - sunk)
      moon c, part.which, w, Shade, unit((age - SinkAt) / 0.1)
  c.opacity = was

proc verdict*(c: var Canvas; hasWon: bool; middle, y, high: float32; age = Settled;
    hasInk = true) =
  ## Around `middle` and `y`; `high` is that of its capitals.
  let k = high / 100
  if hasInk:
    let pulled = mix(-160, 200, easeOut(age / InkTime))
    ink c, Place(x: middle, y: y, k: k, lean: if hasWon: -0.035 else: 0.03), -208, pulled, 130,
      if hasWon: 211 else: 223
  let word = Place(x: middle, y: y, k: k)
  if hasWon: letters c, Won, word, hasWon, age
  else: letters c, Lost, word, hasWon, age
