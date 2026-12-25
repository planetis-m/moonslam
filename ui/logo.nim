## MOONSLAM on the title and the loading page: heavy cut letters in two rows.
## While the game loads the moon comes down over the gap that waits for it;
## then it slams in, and the letters give way.

import std/math
import kit/types
import ../core/points
import brush, canvas, verdict

type
  Cut {.pure.} = enum
    M, O, N, S, L, A

  Pose = object
    ## The middle of a letter, 100 to a capital's height, and its lean.
    x, y, lean: float32

  Letter = object
    cut: Cut
    calm, hit: Pose           ## before the moon lands and after

const
  MShape = [vec2(-64, 50), vec2(-61, -48), vec2(-31, -50), vec2(0, -4), vec2(31, -52),
    vec2(62, -48), vec2(64, 49), vec2(30, 51), vec2(29, 3), vec2(7, 37), vec2(-7, 38),
    vec2(-29, 4), vec2(-30, 49)]
  NShape = [vec2(-52, 49), vec2(-50, -49), vec2(-21, -51), vec2(18, -1), vec2(17, -48),
    vec2(52, -50), vec2(50, 51), vec2(22, 49), vec2(-18, 0), vec2(-17, 50)]
  LShape = [vec2(-39, -50), vec2(-4, -48), vec2(-6, 18), vec2(40, 16), vec2(38, 51),
    vec2(-38, 49)]
  AShape = [vec2(-59, 51), vec2(-20, -51), vec2(19, -50), vec2(59, 49), vec2(24, 51),
    vec2(17, 33), vec2(-16, 34), vec2(-23, 49)]
  AHole = [vec2(-8, 10), vec2(0, -17), vec2(10, 9)]
  SShape = [vec2(48.1, -20.8), vec2(41.3, -31.9), vec2(31.3, -42.3), vec2(16.6, -48.6),
    vec2(1.6, -49.6), vec2(-14.6, -48.5), vec2(-27.6, -44.3), vec2(-38.9, -34.1),
    vec2(-42.5, -18.3), vec2(-37.6, -3.8), vec2(-27, 4.9), vec2(-15.4, 9.1), vec2(-3.4, 12.3),
    vec2(8.7, 14.5), vec2(15.4, 16.7), vec2(17, 19.9), vec2(9.3, 23.7), vec2(-1.5, 23.7),
    vec2(-10.2, 23.7), vec2(-16.8, 20.4), vec2(-21.3, 17.5), vec2(-26.2, 8.2), vec2(-48, 21.2),
    vec2(-41.5, 32.8), vec2(-29.7, 42.8), vec2(-15.7, 48.9), vec2(-0.5, 50.3),
    vec2(14.3, 49.2), vec2(27.1, 44), vec2(38.4, 33.4), vec2(42.5, 18.3), vec2(38.6, 3.8),
    vec2(28.2, -6), vec2(16.4, -10.7), vec2(2.6, -13.1), vec2(-7.5, -16.2), vec2(-14.9, -18.2),
    vec2(-9, -22.7), vec2(1.2, -24.4), vec2(10.2, -22.4), vec2(16.8, -20.5), vec2(21.7, -15.7),
    vec2(25.5, -8.1)]
  ORound = 20
  OHole = 16
  Letters = [
    Letter(cut: M, calm: Pose(x: 64, y: 56), hit: Pose(x: 62, y: 60, lean: -0.05)),
    Letter(cut: O, calm: Pose(x: 186, y: 56), hit: Pose(x: 184, y: 57)),
    Letter(cut: N, calm: Pose(x: 418, y: 56), hit: Pose(x: 430, y: 51, lean: 0.07)),
    Letter(cut: S, calm: Pose(x: 158, y: 166), hit: Pose(x: 142, y: 172, lean: -0.06)),
    Letter(cut: L, calm: Pose(x: 246, y: 166), hit: Pose(x: 236, y: 178, lean: -0.05)),
    Letter(cut: A, calm: Pose(x: 344, y: 166), hit: Pose(x: 359, y: 172, lean: 0.1)),
    Letter(cut: M, calm: Pose(x: 466, y: 166), hit: Pose(x: 486, y: 163, lean: 0.06))]
  Wide = 554'f32              ## of the whole word, in the same units
  MoonLarge = 1.33'f32        ## against the verdicts' moon
  Seat = vec2(306, 79)        ## where the moon lands
  Start: float32 = -100       ## its height at the beginning of the loading
  Hover: float32 = 12         ## and at the end
  FallTime: float32 = 0.12
  JoltTime: float32 = 0.24
  Landed* = 0.4'f32           ## seconds until nothing moves any more

proc loop(c: var Canvas; points: openArray[Vec2]; w: Place; base: int) =
  for p in points: c.put(w, p.x, p.y)
  add c.ends, len(c.points) - base

proc letter(c: var Canvas; cut: Cut; w: Place; color: Color) =
  start c
  let base = len(c.points)
  case cut
  of M: loop c, MShape, w, base
  of N: loop c, NShape, w, base
  of S: loop c, SShape, w, base
  of L: loop c, LShape, w, base
  of A:
    loop c, AShape, w, base
    loop c, AHole, w, base
  of O:
    # Its hole is off the middle: a moon on the wane beside the full one.
    for i in 0..<ORound:
      let turn = float32(i) * float32(2 * PI) / float32(ORound)
      let r = 53.5 + 1.3 * wobble(float32(i) * 0.9, 5)
      c.put(w, cos(turn) * r, sin(turn) * r)
    add c.ends, len(c.points) - base
    for i in 0..<OHole:
      let turn = float32(i) * float32(2 * PI) / float32(OHole)
      c.put(w, 7 + cos(turn) * 24, sin(turn) * 26 - 5)
    add c.ends, len(c.points) - base
  c.fillShape(color, isEvenOdd = cut in {A, O})

proc trail(c: var Canvas; w: Place; share: float32; color: Color) =
  ## Three strokes over the falling moon, `share` of their full length.
  if share > 0:
    for i in 0..2:
      let x = (float32(i) - 1) * 34
      let low = -(if i == 1: 72'f32 else: 64'f32)
      let long = (if i == 1: 120'f32 else: 78'f32) * share
      start c
      c.put(w, x - 6, low)
      c.put(w, x + 6, low)
      c.put(w, x + 1.5, low - long)
      c.put(w, x - 1.5, low - long)
      fillShape c, color

proc logo*(c: var Canvas; x, y, wide: float32; progress: float32 = 1; age = Landed;
    letters = Paper; face = Brass) =
  ## `x` and `y` at its top left. The moon comes down with `progress`, and `age`
  ## seconds after the end of that it has landed.
  let k = wide / Wide
  let fallen = unit(age / FallTime)
  let jolt = easeOut((age - FallTime) / JoltTime)
  for one in Letters:
    c.letter(one.cut, Place(x: x + mix(one.calm.x, one.hit.x, jolt) * k,
      y: y + mix(one.calm.y, one.hit.y, jolt) * k, k: k, lean: one.hit.lean * jolt), letters)
  let hung = mix(Start, Hover, progress)
  let w = Place(x: x + Seat.x * k, y: y + mix(hung, Seat.y, fallen * fallen) * k,
    k: k * MoonLarge, lean: -0.16 * jolt)
  c.trail(Place(x: w.x, y: w.y, k: w.k), 1 - jolt, face)
  # The letters keep clear of it.
  c.disc(vec2(w.x, w.y), 62 * w.k, Night)
  moon c, Grumpy, w, face, unit((age - FallTime) / 0.1), Night
