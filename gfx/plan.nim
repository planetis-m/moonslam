## The arena's floor: what is engraved, laid and grown on it, as rows for the
## `floor` and `stone` looks. A grid of half-metre squares says which parts,
## moss cushions and flowers touch each square; the shader looks only at those.

import std/[algorithm, math, tables]
import kit/types
import ../core/points
import ../core/stadium
import drawing

type
  Finish* {.pure.} = enum
    ## What a drawing is made of; the shader knows them by number.
    Groove, Brass, Enamel, Pale, Chalk, Crack, Clay, Foot, Bed, Sand, Dent,
    Bare, Slab, Patch, Worn, Dust, Paint

  Sign* {.pure.} = enum
    ## The emblems on the ends of the walls.
    Hare, Comet, Snail, Kettle, Umbrella, Bell, Key, Whale, Hourglass, Moth,
    Mushroom, Boot, Crown, Fish, Ladder, Eye

  Drawing = object
    finish: Finish
    parts: seq[Part]
    seed: int

  Spot = object
    ## A cushion of moss or a flower.
    at: Place
    r, kind: float64
    order: float64

  Floor = object
    drawings: seq[Drawing]

  Dice* = object
    state: uint32

const
  Square = 0.5
  SquaresX = 216
  SquaresZ = 120
  Squares = SquaresX * SquaresZ  ## the emblems' records follow the squares'
  RingRadius = 11.46
  LogoRadius = 9.87               # the middle of the stones between the brass rings
  LogoSize = 1.5
  SavedWithin = 18.0              # the moon this near a core: last chance
  StepSize = 23283064e-17

func roll*(d: var Dice): float64 =
  d.state = d.state + 0x6d2b79f5'u32
  let e = d.state
  var t = (e xor (e shr 15)) * (1'u32 or e)
  t = (t + (t xor (t shr 7)) * (61'u32 or t)) xor t
  result = float64(t xor (t shr 14)) / 4294967296.0

func dice*(seed: int): Dice = Dice(state: uint32(seed))

func signParts(sign: Sign): seq[Part] =
  case sign
  of Hare:
    result = all([
      drop(-0.42, -0.34, 0.1, -0.1, 0.38, 0.28), drop(0.1, -0.1, 0.36, 0.2,
      0.26, 0.17), drop(0.42, 0.24, 0.66, 0.12, 0.2, 0.11), taper(0.1, 0.05,
      [0.32, 0.34, 0.1, 0.72, -0.2, 0.92]), taper(0.1, 0.05, [0.44, 0.38, 0.4,
      0.76, 0.24, 0.98]), taper(0.12, 0.07, [0.2, -0.24, 0.44, -0.52, 0.4,
      -0.84]), drop(-0.52, -0.72, -0.02, -0.8, 0.13, 0.08), dot(-0.84, -0.18,
      0.14), cut([dot(0.5, 0.26, 0.05), stroke(0.035, arc(-0.42, -0.38, 0.27,
      -40, 130))])])
  of Comet:
    result = all([
      dot(0.36, 0.36, 0.16), moved(rays(5, 0, 0.56, 0.17, 0.015, 60), 0.36,
      0.36), taper(0.02, 0.09, [-0.9, -0.24, -0.4, 0.08, -0.06, 0.24]),
      taper(0.02, 0.09, [-0.72, -0.72, -0.3, -0.3, -0.02, -0.02]), taper(0.02,
      0.09, [-0.24, -0.9, 0.08, -0.4, 0.24, -0.06]), cut([dot(0.36, 0.36,
      0.07)])])
  of Snail:
    result = all([
      dot(-0.14, 0.14, 0.6), drop(-0.84, -0.66, 0.48, -0.64, 0.07, 0.17),
      drop(0.48, -0.62, 0.7, -0.14, 0.17, 0.14), stroke(0.045, [0.64, -0.1,
      0.56, 0.34]), stroke(0.045, [0.76, -0.1, 0.92, 0.3]), dot(0.56, 0.36,
      0.08), dot(0.92, 0.32, 0.08), cut([stroke(0.05, arc(-0.14, 0.14, 0.4,
      -100, 80, 8) & arc(-0.18, 0.14, 0.31, 90, 250, 7) & arc(-0.13, 0.12, 0.21,
      270, 420, 6) & arc(-0.16, 0.12, 0.1, 80, 240, 4))])])
  of Kettle:
    result = all([
      drop(-0.1, -0.26, 0.14, -0.26, 0.46), drop(-0.34, -0.6, 0.38, -0.6, 0.12),
      drop(-0.24, 0.24, 0.28, 0.24, 0.08), dot(0.02, 0.42, 0.1), taper(0.17,
      0.07, [0.42, -0.3, 0.66, -0.1, 0.86, 0.22]), ring(-0.58, -0.18, 0.28,
      0.065, 50, 310), taper(0.03, 0.06, [0.78, 0.42, 0.66, 0.58, 0.8, 0.74,
      0.68, 0.92]), cut([stroke(0.035, [-0.4, 0.08, 0.44, 0.08])])])
  of Umbrella:
    result = all([
      dot(0, 0.02, 0.86), cut([drop(-1.2, -1.02, 1.2, -1.02, 0.94), dot(-0.57,
      -0.14, 0.27), dot(0, -0.14, 0.29), dot(0.57, -0.14, 0.27)]),
      cut([stroke(0.028, [0.0, 0.86, -0.1, 0.5, -0.28, -0.06])]),
      cut([stroke(0.028, [0.0, 0.86, 0.1, 0.5, 0.28, -0.06])]), drop(0, 0.8, 0,
      0.98, 0.06, 0.03), drop(0, 0.04, 0, -0.7, 0.055), ring(0.17, -0.7, 0.17,
      0.055, 180, 350)])
  of Bell:
    result = all([
      drop(0, 0.34, 0, -0.1, 0.34, 0.44), drop(-0.52, -0.46, 0.52, -0.46, 0.12),
      drop(0, -0.1, 0, -0.4, 0.44, 0.56), ring(0, 0.76, 0.12, 0.06),
      cut([drop(-0.8, -0.86, 0.8, -0.86, 0.28), stroke(0.035, [-0.6, -0.28, 0.6,
      -0.28])]), dot(0, -0.74, 0.16)])
  of Key:
    result = all([
      ring(-0.38, 0.38, 0.34, 0.12), dot(-0.38, 0.38, 0.09), drop(-0.1, 0.1,
      0.74, -0.74, 0.1), drop(0.72, -0.72, 0.9, -0.5, 0.09), drop(0.48, -0.48,
      0.7, -0.24, 0.09)])
  of Whale:
    result = all([
      drop(-0.4, -0.12, 0.2, -0.1, 0.46, 0.32), drop(0.2, -0.1, 0.62, 0.22, 0.3,
      0.11), drop(0.62, 0.22, 0.5, 0.56, 0.11, 0.05), drop(0.62, 0.22, 0.94,
      0.42, 0.12, 0.05), drop(-0.06, -0.4, 0.16, -0.74, 0.14, 0.06), taper(0.05,
      0.03, [-0.46, 0.44, -0.5, 0.7, -0.72, 0.84]), taper(0.05, 0.03, [-0.4,
      0.44, -0.36, 0.72, -0.14, 0.86]), cut([dot(-0.56, 0.02, 0.055),
      stroke(0.03, [-0.9, -0.2, -0.4, -0.26, -0.1, -0.12]), stroke(0.025,
      [-0.72, -0.36, -0.34, -0.42])])])
  of Hourglass:
    result = all([
      drop(-0.52, 0.84, 0.52, 0.84, 0.1), drop(-0.52, -0.84, 0.52, -0.84, 0.1),
      drop(0, 0.5, 0, 0.02, 0.44, 0.06), drop(0, -0.5, 0, -0.02, 0.44, 0.06),
      cut([drop(-0.28, 0.52, 0.28, 0.52, 0.14), drop(-0.2, 0.62, 0.2, 0.62,
      0.1)]), stroke(0.05, [-0.62, 0.84, -0.62, -0.84]), stroke(0.05, [0.62,
      0.84, 0.62, -0.84])])
  of Moth:
    result = all([
      drop(-0.16, 0.22, -0.62, 0.5, 0.2, 0.32), drop(0.16, 0.22, 0.62, 0.5, 0.2,
      0.32), drop(-0.14, -0.1, -0.42, -0.42, 0.16, 0.26), drop(0.14, -0.1, 0.42,
      -0.42, 0.16, 0.26), drop(0, 0.34, 0, -0.6, 0.12, 0.06), taper(0.05, 0.03,
      [0.03, 0.4, 0.14, 0.74, 0.34, 0.92]), taper(0.05, 0.03, [-0.03, 0.4,
      -0.14, 0.74, -0.34, 0.92]), cut([ring(-0.62, 0.48, 0.14, 0.045),
      ring(0.62, 0.48, 0.14, 0.045), dot(-0.42, -0.42, 0.09), dot(0.42, -0.42,
      0.09), stroke(0.025, [-0.13, 0.3, -0.1, -0.4]), stroke(0.025, [0.13, 0.3,
      0.1, -0.4])])])
  of Mushroom:
    result = all([
      dot(0, 0.02, 0.84), cut([drop(-1.2, -0.84, 1.2, -0.84, 0.86)]), drop(-0.7,
      0.02, 0.7, 0.02, 0.13), drop(0, -0.02, 0, -0.7, 0.17, 0.25),
      cut([dot(-0.34, 0.38, 0.13), dot(0.16, 0.56, 0.12), dot(0.48, 0.24, 0.09),
      stroke(0.03, [-0.4, -0.14, 0.4, -0.14])])])
  of Boot:
    result = all([
      drop(-0.18, 0.66, -0.14, -0.3, 0.27, 0.25), drop(-0.1, -0.44, 0.5, -0.48,
      0.27, 0.23), drop(-0.38, -0.84, 0.66, -0.84, 0.09), dot(-0.3, -0.72,
      0.13), drop(-0.44, 0.86, 0.1, 0.86, 0.09), cut([stroke(0.03, [0.0, 0.44,
      0.24, 0.44]), stroke(0.03, [0.0, 0.22, 0.24, 0.22]), stroke(0.03, [0.0,
      0.0, 0.24, 0.0]), stroke(0.03, [-0.44, -0.72, 0.8, -0.72])]), drop(-0.42,
      0.4, -0.7, 0.56, 0.05, 0.04), drop(-0.42, 0.3, -0.72, 0.3, 0.05, 0.04)])
  of Crown:
    result = all([
      drop(-0.62, -0.56, 0.62, -0.56, 0.17), drop(-0.56, -0.4, -0.76, 0.4, 0.22,
      0.03), drop(0, -0.4, 0, 0.62, 0.34, 0.03), drop(0.56, -0.4, 0.76, 0.4,
      0.22, 0.03), dot(-0.78, 0.46, 0.11), dot(0, 0.72, 0.13), dot(0.78, 0.46,
      0.11), cut([stroke(0.03, [-0.8, -0.4, 0.8, -0.4]), dot(-0.4, -0.57, 0.06),
      dot(0, -0.57, 0.08), dot(0.4, -0.57, 0.06)])])
  of Fish:
    result = all([
      drop(-0.36, 0, 0.16, 0, 0.4, 0.34), drop(0.16, 0, 0.6, 0, 0.3, 0.08),
      drop(0.58, 0, 0.86, 0.36, 0.1, 0.07), drop(0.58, 0, 0.86, -0.36, 0.1,
      0.07), drop(-0.1, 0.36, 0.2, 0.56, 0.12, 0.04), drop(-0.06, -0.36, 0.14,
      -0.54, 0.1, 0.04), cut([dot(-0.5, 0.1, 0.06), stroke(0.03, arc(-0.62, 0,
      0.42, -50, 50, 6)), stroke(0.025, arc(-0.36, 0, 0.42, -42, 42, 6)),
      stroke(0.025, arc(-0.12, 0, 0.42, -32, 32, 5))])])
  of Ladder:
    result = all([
      dot(-0.22, 0.24, 0.66), cut([dot(0.06, 0.38, 0.5)]), stroke(0.05, [0.02,
      -0.92, 0.34, 0.74]), stroke(0.05, [0.36, -0.88, 0.68, 0.64])])
    for e in [-0.7, -0.4, -0.1, 0.2, 0.5]:
      add result, drop(0.06 + (e + 0.7) * 0.193, e, 0.4 + (e + 0.7) * 0.193,
        e - 0.02, 0.04)
  of Eye:
    result = all([
      ring(0, -0.62, 1.1, 0.075, 34, 146), ring(0, 0.62, 1.1, 0.075, 214, 326),
      dot(0, 0, 0.3), cut([dot(0.09, 0.1, 0.09)])])
    let lashes = rays(5, 0.68, 0.96, 0.06, 0.03, 90)
    for i in [0, 1, 4]: add result, lashes[i]

func add(f: var Floor; finish: Finish; parts: seq[Part]) =
  add f.drawings, Drawing(finish: finish, parts: parts,
    seed: len(f.drawings) + 1)

func put(f: var Floor; finish: Finish; parts: seq[Part]; x, z: float64;
    turn: float64 = 0; size: float64 = 1) =
  f.add(finish, placed(parts, x, z, turn, size))

func putTwice(f: var Floor; finish: Finish; parts: seq[Part];
    x, z: float64; turn: float64 = 0; size: float64 = 1) =
  ## Once for each side of the arena.
  f.put(finish, parts, x, z, turn, size)
  f.put(finish, parts, -x, -z, turn + 180, size)

func putStone(f: var Floor; x, z, w, h, turn: float64) =
  ## A slab with a worn border, for words.
  f.put(Slab, box(0, 0, w, h, 0.12), x, z, turn)
  f.put(Worn, outlined(0.032, box(0, 0, w - 0.11, h - 0.11, 0.07)), x, z, turn)

func putStone(f: var Floor; x, z, w, h, turn: float64; first: string;
    y1, size1: float64; second: string; y2, size2: float64) =
  f.putStone(x, z, w, h, turn)
  f.put(Worn, moved(lettered(first, size1), 0, y1), x, z, turn)
  f.put(Worn, moved(lettered(second, size2), 0, y2), x, z, turn)

func grow(parts: var seq[Part]; d: var Dice; x, y, turn, length, r: float64;
    branches: bool) =
  let count = max(3, int(floor(length / 0.55 + 0.5)))
  var (x, y, a) = (x, y, turn)
  for i in 0..<count:
    a += (turn - a) * 0.5 + (d.roll() - 0.5) * 1.25
    let step = length / float64(count) * (0.7 + d.roll() * 0.6)
    let (toX, toY) = (x + cos(a) * step, y + sin(a) * step)
    let r0 = r * (1 - float64(i) / float64(count))
    let r1 = r * (1 - float64(i + 1) / float64(count))
    add parts, drop(x, y, toX, toY, r0 + 0.006, r1 + 0.004)
    if branches and d.roll() < 0.42 and i > 0 and i < count - 1:
      let side = if d.roll() < 0.5: -1.0 else: 1.0
      let branch = a + side * (0.7 + d.roll() * 0.6)
      let reach = length * (0.18 + d.roll() * 0.2)
      grow(parts, d, toX, toY, branch, reach, r1 * 0.8, false)
    x = toX
    y = toY

func crack(seed: int; x, z, turn, length, r: float64): seq[Part] =
  var d = dice(seed)
  var parts: seq[Part] = @[]
  grow(parts, d, 0, 0, 0, length, r, true)
  result = placed(parts, x, z, turn)

func addTracks(f: var Floor; print: seq[Part]; step: float64;
    way: openArray[float64]) =
  ## Footprints along a way.
  var side = 1.0
  for i in 1..<len(way) div 2:
    let (ax, az) = (way[i * 2 - 2], way[i * 2 - 1])
    let (bx, bz) = (way[i * 2], way[i * 2 + 1])
    let length = hypot(bx - ax, bz - az)
    let (u, v) = ((bx - ax) / length, (bz - az) / length)
    let turn = arctan2(-v, u) / Degree - 90
    var gone = 0.0
    while gone < length - step * 0.4:
      side = -side
      let x = ax + u * gone - v * side * 0.16
      let z = az + v * gone + u * side * 0.16
      if abs(hypot(x, z) - RingRadius) > 0.8:
        f.put(Worn, print, x, z, turn)
      gone += step

func onRoad(way, off: float64; near: bool): (float64, float64, float64) =
  ## A place on the road around the arena, and its turn.
  let r = max(0.0, abs(way) - 22) / 20.4
  let side = if way < 0: -1.0 else: 1.0
  let a = 20.4 + off
  let x = side * (min(abs(way), 22.0) + a * sin(r))
  let z = a * cos(r)
  let half = if near: 1.0 else: -1.0
  result = (x, half * z, half * side * r / Degree)

func tally(count: int; x, y: float64): seq[Part] =
  result = @[]
  for i in 0..<count:
    let left = x + float64(i div 5) * 0.8
    let k = i mod 5
    if k < 4:
      let at = left + float64(k) * 0.14
      add result, drop(at, y - 0.2, at + 0.03, y + 0.22, 0.026)
    else:
      add result, drop(left - 0.1, y - 0.12, left + 0.54, y + 0.14, 0.028)

func thick(a, b: Point; r: float32): seq[Part] =
  drop(float64(a.x), float64(a.z), float64(b.x), float64(b.z), float64(r))

func addGround(f: var Floor) =
  ## What stands and grows on the floor.
  for w in TheArena.walls: f.add(Foot, thick(w.a, w.b, w.r))
  for e in TheArena.edges:
    f.add(Foot, thick(e.a - e.normal, e.b - e.normal, 1))
  for g in TheArena.gongs: f.add(Foot, thick(g.a, g.a, g.r))
  for c in TheArena.cover: f.add(Foot, thick(c.p, c.p, c.r))
  for side in 0..1:
    for p in Lighthouses[side]: f.add(Foot, thick(p, p, 1.5))
  for core in Cores: f.add(Foot, thick(core, core, 3.2))
  for g in TheArena.grass: f.add(Bed, thick(g.p, g.p, g.r))
  for corner in 0..3:
    let sx = if corner < 2: 1.0 else: -1.0
    let sz = if corner mod 2 == 0: 1.0 else: -1.0
    let paths = [@[-24.4, 8.2, -28.4, 13.4, -29.0, 18.0],
      @[-24.4, 8.2, -21.4, 13.4, -20.4, 18.0],
      @[-7.6, 10.0, -4.6, 14.2, -5.2, 18.0], @[-24.6, 23.0, -26.4, 26.2],
      @[-36.0, 9.4, -31.0, 12.6, -29.0, 16.0], @[-51.4, -6.0, -51.4, 6.0]]
    for k in 0..<len(paths):
      var way = paths[k]
      for i in 0..<len(way): way[i] = way[i] * (if i mod 2 == 0: sx else: sz)
      f.add(Bare, stroke(0.62, way))

  var d = dice(19)
  # The sand that the crab sleeps in.
  var heap = ring(0, 0, 2.75, 0.55)
  let turns = [0.4, 1.5, 2.3, 3.6, 4.5, 5.6]
  for n in 0..<len(turns):
    let r = 2.9 + float64(n mod 2) * 0.25
    add heap, dot(cos(turns[n]) * r, sin(turns[n]) * r,
      0.62 + float64(n mod 3) * 0.12)
  f.add(Sand, heap)
  var scratches: seq[Part] = @[]
  for n in 0..<34:
    let i = (float64(n) + 0.6 * d.roll()) / 34 * PI * 2
    let r = 2.3 + 0.95 * d.roll()
    let o = i + (d.roll() - 0.5) * 0.9
    let (x, z) = (cos(i) * r, sin(i) * r)
    add scratches, drop(x, z, x + cos(o) * 0.24, z + sin(o) * 0.24, 0.05,
      0.016)
  f.add(Groove, scratches)
  for v in TheArena.vents:
    let (x, z) = (float64(v.p.x), float64(v.p.z))
    let turn = float64(arctan2(-v.dir.z, v.dir.x)) / Degree
    f.add(Slab, ring(x, z, 1.66, 0.27))
    f.add(Groove, ring(x, z, 1.78, 0.016))
    var arrows: seq[Part] = @[]
    for t in 0..2:
      let at = 2.45 + 0.5 * float64(t)
      let h = 0.3 - float64(t) * 0.04
      add arrows, stroke(0.052 - float64(t) * 0.008,
        [at - 0.24, h, at, 0.0, at - 0.24, -h])
    f.put(Brass, arrows, x, z, turn)

func addRing(f: var Floor) =
  ## The face, the game's name and the stars around the middle.
  var face: seq[Part] = @[]
  for e in [1.0, -1.0]:
    add face, all([drop(-0.94 * e, 0.5 * e, -0.24 * e, 0.2 * e, 0.085, 0.05),
      drop(0.94 * e, 0.5 * e, 0.24 * e, 0.2 * e, 0.085, 0.05),
      dot(0.5 * e, 0, 0.135),
      ring(0, -1.3 * e, 0.52, 0.045, (if e > 0: 42.0 else: 222.0),
        (if e > 0: 138.0 else: 318.0)),
      drop(0.03 * e, 0, 0.13 * e, -0.24 * e, 0.045, 0.06),
      ring(-1.02 * e, -0.3 * e, 0.15, 0.022),
      ring(0.66 * e, -0.86 * e, 0.11, 0.02)])
  f.put(Groove, face, 0, 0)
  for letter in logo():
    let turn = letter.middle * LogoSize / LogoRadius
    f.putTwice(Paint, letter.parts, LogoRadius * sin(turn), LogoRadius * cos(turn),
      turn / Degree, LogoSize)
  for turn in [-137.0, -43.0, 43.0, 137.0]:
    var star: seq[Part] = @[]
    for t in 0..7:
      let a = float64(t) * PI / 4
      let r = if t mod 2 == 1: 0.16 else: 0.3
      add star, drop(11.46, 0, 11.46 + r * cos(a), r * sin(a), 0.05, 0.008)
    f.put(Brass, star, 0, 0, turn)

func addSigns(f: var Floor) =
  ## The words and marks that guide players.
  f.putTwice(Brass, ring(0, 0, SavedWithin, 0.036, -24, 24), -45, 0)
  f.putTwice(Brass, ring(0, 0, SavedWithin + 0.34, 0.013, -24, 24), -45, 0)
  for turn in [13.0, -13.0]:
    f.putTwice(Worn, letteredRound("LAST CHANCE", SavedWithin + 0.86, 0.46,
      turn), -45, 0)
  f.putTwice(Worn, letteredRound("HOME SWEET HOME", 7.32, 0.62, -90), -45, 0)
  f.putTwice(Worn, letteredRound("VISITORS WIPE YOUR FEET", 7.32, 0.56, 90),
    -45, 0)
  f.putTwice(Worn, moved(lettered("TO THE FIGHT", 0.46), 0, 0.3), -32, 4.1)
  f.putTwice(Worn, stroke(0.05, [-1.7, -0.42, 1.7, -0.42]) &
    stroke(0.05, [1.36, -0.14, 1.7, -0.42, 1.36, -0.7]), -32, 4.1)
  f.putTwice(Worn, moved(lettered("TO BED", 0.46), 0, 0.3), -32, -3.9)
  f.putTwice(Worn, stroke(0.05, [-1.2, -0.42, 1.2, -0.42]) &
    stroke(0.05, [-0.86, -0.14, -1.2, -0.42, -0.86, -0.7]), -32, -3.9)
  for i in 0..1:
    let x = if i == 0: -35.0 else: -25.0
    let number = if i == 0: "10" else: "20"
    let mark = stroke(0.04, [0.0, 0.0, 0.0, 0.62])
    for n in [1, -1]:
      f.putTwice(Brass, mark, x, 7.52)
      f.putTwice(Worn, lettered(number, 0.62), x + 0.72, 6.98)
      if n < 0:
        f.putTwice(Brass, mark, x, -7.52, 180)
        f.putTwice(Worn, lettered(number, 0.62), x - 0.72, -6.98, 180)

  # A map of the arena.
  const
    Small = 1.42 / 54
    MapX = -38.4
    MapZ = -4.6
    MoonWay = [-45.0, 0.0, -41.5, -7.0, -35.0, -16.0, -26.0, -20.0, -10.0,
      -20.5, 10.0, -20.5, 26.0, -20.0, 35.0, -16.0, 41.5, -7.0, 45.0, 0.0]
  f.put(Slab, box(0, 0, 1.72, 1.24, 0.12), MapX, MapZ)
  f.put(Slab, box(0, 0, 1.72, 1.24, 0.12), -MapX, -MapZ, 180)
  func small(points: openArray[float64]; side: float64 = 1): seq[float64] =
    result = @[]
    for i in 0..<len(points): add result, points[i] * side * Small
  let map = all([stroke(0.022, small([-41.0, -30.0, 41.0, -30.0, 54.0, -17.0,
      54.0, 17.0, 41.0, 30.0, -41.0, 30.0, -54.0, 17.0, -54.0, -17.0, -41.0,
      -30.0])),
    stroke(0.013, small(MoonWay, -1)), stroke(0.013, small(MoonWay)),
    ring(0, 0, 12 * Small, 0.013),
    stroke(0.011, small([-40.0, 8.0, 40.0, 8.0])),
    stroke(0.011, small([-40.0, -8.0, 40.0, -8.0]))])
  f.putTwice(Worn, moved(map, 0, 0.26), MapX, MapZ)
  f.putTwice(Brass, dot(MapX * Small, 0.38096296296296295, 0.075), MapX, MapZ)
  f.putTwice(Worn, moved(lettered("YOU ARE HERE", 0.25, 0.021), 0, -0.88),
    MapX, MapZ)
  f.putTwice(Worn, stroke(0.016, [-0.86, -0.7, -1.0, -0.4, MapX * Small, 0.26]),
    MapX, MapZ)

  for z in [20.4, -20.4]:
    f.put(Slab, dot(0, 0, 1.96), 0, z)
    f.put(Brass, ring(0, 0, 1.9, 0.04), 0, z)
    f.put(Enamel, ring(0, 0, 1.02, 0.045), 0, z)
    if z > 0:
      var sun = dot(0, 0, 0.34)
      for t in 0..11:
        let a = float64(t) * PI / 6
        let r = if t mod 2 == 1: 0.74 else: 0.86
        add sun, drop(0.48 * cos(a), 0.48 * sin(a), r * cos(a), r * sin(a),
          0.085, 0.012)
      f.put(Clay, sun, 0, z)
    else:
      var flake: seq[Part] = @[]
      for t in 0..5:
        add flake, placed(all([drop(0, 0, 0.84, 0, 0.045),
          drop(0.42, 0, 0.66, 0.22, 0.036),
          drop(0.42, 0, 0.66, -0.22, 0.036)]), 0, 0, float64(t) * 60)
      f.put(Enamel, flake, 0, z)
    for turn in [-90.0, 90.0]:
      f.put(Worn, letteredRound("HALF WAY", 1.46, 0.36, turn), 0, z)

  for near in [true, false]:
    for way in [-43.0, -28.6, -9.6, 5.5, 20.6, 36.4]:
      let (x, z, turn) = onRoad((if near: way else: -way), 3.13, near)
      f.put(Enamel, box(0, 0, 0.74, 0.21, 0.05), x, z, turn)
      var bars: seq[Part] = @[]
      for e in [-0.5, -0.25, 0.0, 0.25, 0.5]:
        add bars, drop(e, -0.13, e, 0.13, 0.045)
      f.put(Worn, bars, x, z, turn)
  let miles = ["V", "IIII", "III", "II", "I"]
  for i in 0..<len(miles):
    for near in [true, false]:
      for side in [1.0, -1.0]:
        let (x, z, turn) = onRoad(8.2 * float64(i + 1) * side, -3.13, near)
        f.put(Pale, box(0, 0, 0.42, 0.25, 0.06), x, z, turn)
        f.put(Worn, lettered(miles[i], 0.28, 0.024), x, z,
          turn + (if side < 0: 0.0 else: 180.0))

  for e in [1.0, -1.0]:
    let turn = if e > 0: 0.0 else: 180.0
    f.putStone(-14.4 * e, 15.75 * e, 3.05, 0.56, turn)
    f.put(Worn, lettered("NO BALL GAMES", 0.56), -14.4 * e, 15.75 * e, turn)
    f.putStone(-14.4 * e, -15.75 * e, 3.55, 0.54, turn)
    f.put(Worn, lettered("DO NOT FEED THE MOON", 0.46), -14.4 * e, -15.75 * e,
      turn)
  f.putStone(-35.9, -26.6, 2.15, 0.8, 0, "HERE FELL DAVE", 0.26, 0.38, "TWICE",
    -0.34, 0.34)
  f.putStone(35.9, 26.6, 2.35, 0.8, 180, "MIND THE EDGE", 0.26, 0.38,
    "DAVE DID NOT", -0.34, 0.34)
  f.putStone(-35.9, 26.6, 2.6, 0.8, 0, "PLEASE DO NOT", 0.26, 0.38, "FALL OFF",
    -0.34, 0.38)
  f.putStone(35.9, -26.6, 2.3, 0.8, 180, "LOST", 0.28, 0.4, "ONE UMBRELLA",
    -0.32, 0.34)
  f.putTwice(Worn, letteredRound("KEEP OFF THE GRASS", 3.02, 0.4, -72), -15,
    7.2)
  f.putTwice(Dust, lettered("LOOK UP", 0.86, 0.066), -16, 1.9)

func addGames(f: var Floor) =
  ## Repairs, and what people scratched and chalked.
  let mended = ["MENDED", "MENDED", "GAVE UP"]
  let years = ["1412", "1413", "1414"]
  let (mendX, mendZ) = ([-22.667, -20.0, -20.0], [-4.0, -4.0, -1.333])
  for e in [1.0, -1.0]:
    let turn = if e > 0: 0.0 else: 180.0
    for t in 0..2:
      let (x, z) = (mendX[t] * e, mendZ[t] * e)
      f.put(Patch, box(0, 0, 1.26, 1.26, 0.34), x, z, turn)
      f.put(Dust, moved(lettered(mended[t], 0.29, 0.022), 0, 0.42), x, z, turn)
      f.put(Dust, moved(lettered(years[t], 0.6, 0.042), 0, -0.22), x, z, turn)
  f.putTwice(Slab, box(0, 0, 0.92, 0.92, 0.14), -20.6, -18.6)
  f.putTwice(Worn, outlined(0.028, box(0, 0, 0.82, 0.82, 0.1)), -20.6, -18.6)
  f.putTwice(Brass, moved(signParts(Snail), 0, 0.05), -20.6, -18.6, 0, 0.62)

  # Nine men's morris.
  let e = [1.74, 1.16, 0.58]
  f.put(Slab, box(0, 0, 2.12, 2.12, 0.14), -40.2, 21.6)
  var board: seq[Part] = @[]
  for r in e: add board, stroke(0.032, [-r, -r, r, -r, r, r, -r, r, -r, -r])
  f.put(Worn, board, -40.2, 21.6)
  f.put(Worn, all([stroke(0.032, [e[2], 0.0, e[0], 0.0]),
    stroke(0.032, [0.0, e[2], 0.0, e[0]]),
    stroke(0.032, [-e[2], 0.0, -e[0], 0.0]),
    stroke(0.032, [0.0, -e[2], 0.0, -e[0]])]), -40.2, 21.6)
  f.put(Pale, all([dot(-e[0], -e[0], 0.2), dot(0, -e[0], 0.2),
    dot(e[1], 0, 0.2), dot(-e[1], e[1], 0.2), dot(0, e[2], 0.2)]), -40.2, 21.6)
  f.put(Enamel, all([dot(e[0], -e[0], 0.2), dot(e[0], e[0], 0.2),
    dot(-e[1], 0, 0.2), dot(0, -e[1], 0.2)]), -40.2, 21.6)
  f.put(Dust, lettered("MY TURN", 0.34, 0.03), -40, 19.1)

  # Not a door.
  f.put(Enamel, box(0, 0, 1.42, 1.18, 0.08), 40.2, -21.6, 180)
  var planks: seq[Part] = @[]
  for x in [-0.7, 0.0, 0.7]: add planks, stroke(0.022, [x, -1.1, x, 1.1])
  f.put(Worn, planks, 40.2, -21.6, 180)
  f.put(Brass, outlined(0.1, box(0, 0, 1.52, 1.28, 0.1)), 40.2, -21.6, 180)
  f.put(Brass, all([drop(-1.42, -0.72, -0.4, -0.72, 0.09, 0.05),
    dot(-0.34, -0.72, 0.1), drop(-1.42, 0.72, -0.4, 0.72, 0.09, 0.05),
    dot(-0.34, 0.72, 0.1)]), 40.2, -21.6, 180)
  f.put(Brass, ring(0.92, 0, 0.2, 0.042) & dot(0.92, 0.22, 0.07), 40.2, -21.6,
    180)
  f.put(Dust, lettered("NOT A DOOR", 0.4, 0.034), 40.2, -19.650000000000002,
    180)
  f.put(Dust, lettered("IT IS", 0.34, 0.034), 39.900000000000006, -23.5, 174)

  # Hopscotch.
  const Step = 0.8
  let (hopX, hopY) = ([0.0, 1.0, 1.0, 2.0, 3.0, 3.0, 4.0],
    [0.0, 0.5, -0.5, 0.0, 0.5, -0.5, 0.0])
  var (boxes, digits) = (newSeq[Part](0), newSeq[Part](0))
  for i in 0..6:
    let (x, y) = (hopX[i] * Step + 0.4, hopY[i] * Step)
    add boxes, outlined(0.055, box(x, y, Step / 2, Step / 2, 0.03))
    add digits, moved(lettered($(i + 1), 0.4, 0.03), x, y)
  f.put(Dust, boxes, -9.7, 26.5)
  f.put(Dust, digits, -9.7, 26.5)
  f.put(Dust, ring(5 * Step, 0, 0.72, 0.028, -90, 90) &
    moved(lettered("SKY", 0.28, 0.026), 4.32, 0), -9.7, 26.5)

  # Noughts and crosses.
  let games = ["XOX.XOO.X", "XXXOO.O..", "OX.XX.OXO"]
  let turns = [4.0, -7.0, 9.0]
  for g in 0..2:
    var game = all([stroke(0.028, [-0.25, -0.75, -0.25, 0.75]),
      stroke(0.028, [0.25, -0.75, 0.25, 0.75]),
      stroke(0.028, [-0.75, -0.25, 0.75, -0.25]),
      stroke(0.028, [-0.75, 0.25, 0.75, 0.25])])
    for i in 0..8:
      let x = float64(i mod 3 - 1) * 0.5
      let y = float64(1 - i div 3) * 0.5
      if games[g][i] == 'X':
        add game, drop(x - 0.14, y - 0.14, x + 0.14, y + 0.14, 0.028)
        add game, drop(x - 0.14, y + 0.14, x + 0.14, y - 0.14, 0.028)
      elif games[g][i] == 'O': add game, ring(x, y, 0.15, 0.028)
    if g == 1: add game, stroke(0.034, [-0.8, 0.52, 0.8, 0.5])
    f.put(Dust, game, 5.4 + float64(g) * 1.95, -26.2 - float64(g mod 2) * 0.7,
      180 + turns[g], 0.96)

func addChalk(f: var Floor) =
  f.putTwice(Dust, all([moved(lettered("US", 0.4, 0.032), -1.25, 0.36),
    tally(12, -0.6, 0.36), moved(lettered("MOON", 0.4, 0.032), -1.15, -0.36),
    tally(23, -0.34, -0.36)]), -50.9, 9.6)
  f.putTwice(Dust, all([moved(lettered("KEY UNDER STONE", 0.34, 0.03), 0, 0.3),
    stroke(0.03, [-0.9, -0.2, 0.8, -0.24]),
    stroke(0.03, [0.56, -0.02, 0.8, -0.24, 0.56, -0.44])]), -50.6, -9.8)
  f.putTwice(Dust, all([ring(0, 0, 0.92, 0.036),
    stroke(0.05, [-0.52, 0.34, -0.16, 0.18]),
    stroke(0.05, [0.52, 0.34, 0.16, 0.18]), dot(-0.3, 0.08, 0.075),
    dot(0.3, 0.08, 0.075), ring(0, -0.62, 0.36, 0.036, 35, 145),
    drop(0.12, -0.3, 0.16, -0.52, 0.085, 0.07), ring(-0.55, -0.28, 0.13, 0.02),
    ring(0.55, 0.62, 0.1, 0.02)]), -25, 10.1)
  f.putTwice(Dust, outlined(0.055, all([drop(0, 0.45, 0, -0.35, 0.3, 0.25),
    dot(0.08, 0.98, 0.27), drop(-0.2, 0.5, -0.9, 0.9, 0.13, 0.1),
    drop(0.2, 0.5, 0.78, 0.02, 0.13, 0.1),
    drop(-0.1, -0.4, -0.46, -1.24, 0.16, 0.12),
    drop(0.12, -0.4, 0.74, -1.02, 0.16, 0.12),
    drop(0, 1.2, -0.24, 1.78, 0.1, 0.075),
    drop(0.18, 1.2, 0.3, 1.82, 0.1, 0.075)])), -29.9, -0.6, -24)

  let paw = all([drop(-0.05, -0.05, 0.05, -0.05, 0.085),
    dot(-0.13, 0.08, 0.042), dot(-0.045, 0.14, 0.045), dot(0.045, 0.14, 0.045),
    dot(0.13, 0.08, 0.042)])
  let claw = all([drop(0, -0.1, 0, 0.17, 0.018),
    drop(0, -0.02, -0.12, 0.12, 0.016), drop(0, -0.02, 0.12, 0.12, 0.016)])
  f.addTracks(paw, 0.62, [38.2, 28.0, 33.6, 28.2, 29.8, 27.2, 27.6, 26.2])
  f.addTracks(paw, 0.62, [4.6, 5.0, 2.6, 7.4, 3.2, 10.4, 5.6, 12.0])
  f.addTracks(claw, 0.4, [-46.6, -20.6, -44.6, -23.4, -41.8, -25.6])

func addDamage(f: var Floor) =
  let cracks = [
    [3.0, -33.6, -17.2, 24.0, 5.4, 0.06], [4.0, 16.2, 18.2, 158.0, 5.8, 0.06],
    [5.0, -7.2, 5.2, -62.0, 4.4, 0.05], [6.0, 27.4, 4.2, 100.0, 4.6, 0.05],
    [7.0, -44.6, 12.8, -28.0, 4.8, 0.055], [8.0, 9.2, -13.4, 65.0, 4.2, 0.05],
    [9.0, 40.8, -10.6, 212.0, 4.8, 0.055], [10.0, -2.6, 22.6, 12.0, 4.6, 0.05],
    [11.0, 5.8, -18.6, 200.0, 4.4, 0.05],
    [12.0, -28.4, 21.4, 40.0, 4.4, 0.05]]
  for c in cracks: f.add(Crack, crack(int(c[0]), c[1], c[2], c[3], c[4], c[5]))
  let bow = drop(-0.26, 0, 0, 0, 0.13, 0.035) &
    drop(0.26, 0, 0, 0, 0.13, 0.035)
  let bows = [[-32.3, -17.9, 112.0], [-30.9, -18.3, 100.0], [14.8, 17.8, 66.0],
    [13.2, 17.2, 80.0], [-6.4, 6.6, 28.0], [27.1, 2.6, 8.0]]
  for b in bows: f.put(Brass, bow, b[0], b[1], b[2])
  let dents = [[21.0, -21.0, 4.7, 1.5], [22.0, 18.6, -4.1, 1.7],
    [23.0, -9.6, -19.7, 1.35], [24.0, 11.4, 21.3, 1.45],
    [25.0, 31.2, 1.6, 1.25], [26.0, -37.0, 14.6, 1.2]]
  for d in dents:
    f.add(Dent, dot(d[1], d[2], d[3]))
    for i in [20, 95, 170, 250, 310]:
      let a = float64(i) * Degree
      f.add(Crack, crack(int(d[0]) * 9 + i, d[1] + cos(a) * d[3] * 0.86,
        d[2] - sin(a) * d[3] * 0.86, float64(i),
        d[3] * (0.55 + float64((i * 7 + int(d[0])) mod 5) * 0.12), 0.035))
  f.putTwice(Dust, lettered("HE WAS HERE", 0.3, 0.028), -21, 6.6, -4)

func isBare(f: Floor; x, z: float64): bool =
  ## Whether there is room for a scratched rune.
  if abs(x) >= 52 or abs(z) >= 28.5 or abs(x) + abs(z) >= 69 or
      hypot(x, z) <= 12.6: return false
  let at = point(float32(x), float32(z))
  for w in TheArena.walls:
    if within(at, lerp(w.a, w.b, 0.5), 4.6): return false
  for g in TheArena.gongs:
    if within(at, g.a, g.r + 0.7): return false
  for c in TheArena.cover:
    if within(at, c.p, c.r + 0.7): return false
  for g in TheArena.grass:
    if within(at, g.p, g.r + 0.7): return false
  for d in f.drawings:
    if d.finish notin {Foot, Bare}:
      for p in d.parts:
        if p.kind != Ring and hypot(x - p.a.x, z - p.a.z) <= 1.3:
          return false
  result = true

func addRunes(f: var Floor) =
  var d = dice(77)
  var (tries, made) = (0, 0)
  while tries < 900 and made < 64:
    inc tries
    let x = (d.roll() - 0.5) * 106
    let z = (d.roll() - 0.5) * 58
    if not f.isBare(x, z): continue
    inc made
    var rune = drop(0, -0.21, 0, 0.21, 0.022)
    var t = 0
    # The source rolls for the number of strokes again before each.
    while t < 2 + int(floor(d.roll() * 2)):
      let ax = floor(d.roll() * 3) * 0.13 - 0.13
      let ay = floor(d.roll() * 4) * 0.13 - 0.195
      var bx = floor(d.roll() * 3) * 0.13 - 0.13
      var by = floor(d.roll() * 4) * 0.13 - 0.195
      if ax == bx and ay == by:
        bx = -ax
        by = ay + 0.13
      add rune, drop(ax, ay, bx, by, 0.022, 0.018)
      inc t
    if d.roll() < 0.3: add rune, ring(0, 0.3, 0.09, 0.018)
    f.put(Worn, rune, x, z, if x < 0: 0.0 else: 180.0)

# -----------------------------------------------------------------------------
# Moss and flowers

func hash(x, z: int): uint32 =
  let n = (cast[uint32](int32(x)) * 0x5f356495'u32 xor
    cast[uint32](int32(z)) * 3812015801'u32) * 0x5f356495'u32
  result = n xor (n shr 15)

func hashes(x, z: int): array[4, float64] =
  let n = hash(x, z)
  result = [float64(n) * StepSize, float64(n * 48271'u32) * StepSize,
    float64(n * 69621'u32) * StepSize, float64(n * 40692'u32) * StepSize]

func noise(x, z: float64): float64 =
  func ease(t: float64): float64 = t * t * t * (t * (t * 6 - 15) + 10)
  let (n, r) = (floor(x), floor(z))
  let (a, o) = (ease(x - n), ease(z - r))
  let (i, j) = (int(n), int(r))
  result = StepSize * (
    (float64(hash(i, j)) * (1 - a) + float64(hash(i + 1, j)) * a) * (1 - o) +
    (float64(hash(i, j + 1)) * (1 - a) + float64(hash(i + 1, j + 1)) * a) * o)

func share(x: float64): float64 = max(0.0, min(1.0, x))

func neglect(x, z: float64): float64 =
  ## How little a place is walked on.
  let (n, r) = (abs(x), abs(z))
  let (i, a) = (abs(n - 25), abs(r - 15.5))
  let road = abs(hypot(max(n - 22, 0.0), z) - 20.4) - 3.4
  let lane = min(max(r - 8, n - 40), min(hypot(x, z) - 12,
    hypot(n - 45, z) - 9))
  let off = min(road, min(lane, max(i, max(a, (i + a) * 0.70711)) - 3.1))
  let edge = min(54 - n, min(30 - r, (71 - n - r) * 0.70711))
  let wild = noise(x * 0.27 + 5, z * 0.27 + 5) * 0.72 +
    noise(x * 0.71 + 19, z * 0.71 + 19) * 0.28
  let kept = if off > 0: min(off, 1.5) * 0.42
    else: off * (if lane < 0: 3.2 else: 1.05)
  result = kept + (wild - 0.6) * 3.6 + 0.55 * share(1 - edge * 0.3) - 0.12

type Nearby = object
  part: Part
  bounds: Bounds

func partsOf(f: Floor; finish: Finish): seq[Nearby] =
  result = @[]
  for d in f.drawings:
    if d.finish == finish:
      for p in d.parts: add result, Nearby(part: p, bounds: bounds(p))

func nearest(parts: seq[Nearby]; x, z: float64): float64 =
  result = 9
  for i in 0..<len(parts):
    let b = parts[i].bounds
    if x > b.x0 - 1 and x < b.x1 + 1 and z > b.z0 - 1 and z < b.z1 + 1:
      result = min(result, distance(parts[i].part, x, z))

proc plants(f: Floor): (seq[Spot], seq[Spot]) =
  ## Cushions, the topmost first, and flowers.
  const Cell = 0.66
  let (feet, bare) = (f.partsOf(Foot), f.partsOf(Bare))
  let (sand, beds) = (f.partsOf(Sand), f.partsOf(Bed))
  var cushions: seq[Spot] = @[]
  var inCell = initTable[int, int]()
  for row in -46..45:
    for column in -82..81:
      let u = hashes(column + 901, row + 901)
      let x = (float64(column) + 0.5 + (u[0] - 0.5) * 0.62) * Cell
      let z = (float64(row) + 0.5 + (u[1] - 0.5) * 0.62) * Cell
      let wild = neglect(x, z)
      if wild < -0.65 or abs(x) + abs(z) > 71.6: continue
      let foot = nearest(feet, x, z)
      let r = (0.4 + 0.22 * u[2]) * share((wild + 0.6 * share(1 - foot * 2.2) -
        2.4 * share(0.6 - nearest(bare, x, z) * 1.1)) * 1.25 + 0.25)
      if r < 0.12 or foot < -r or nearest(sand, x, z) < 0 or
          nearest(beds, x, z) < 0.3 - r: continue
      inCell[column * 1000 + row] = len(cushions)
      add cushions, Spot(at: place(x, z), r: r, kind: 0.955 +
        0.035 * floor(u[2] * 3) + 0.03 * u[0] + (if u[1] > 0.55: 2.0 else: 0.0),
        order: u[3])
  var flowers: seq[Spot] = @[]
  for row in -33..32:
    for column in -59..58:
      let n = hashes(column + 313, row + 313)
      let x = (float64(column) + 0.5 + (n[0] - 0.5) * 0.5) * 0.92
      let z = (float64(row) + 0.5 + (n[1] - 0.5) * 0.5) * 0.92
      let often = if noise(x * 0.22 + 40, z * 0.22 + 40) > 0.63: 0.55 else: 0.03
      if n[3] > often: continue
      let (cx, cz) = (int(floor(x / Cell)), int(floor(z / Cell)))
      var depth = 9.0
      for j in -1..1:
        for i in -1..1:
          let c = inCell.getOrDefault((cx + i) * 1000 + cz + j, -1)
          if c >= 0:
            depth = min(depth, hypot(x - cushions[c].at.x,
              z - cushions[c].at.z) - cushions[c].r)
      if depth < -0.12:
        let kind = if float64(hash(int(floor(x / 7)) + 3, int(floor(z / 7)) +
          3)) * StepSize > 0.5: 1.0 else: 0.0
        add flowers, Spot(at: place(x, z), r: 0.13 + 0.06 * n[2], kind: kind,
          order: 0)
  sort(cushions, func (a, b: Spot): int =
    if a.order > b.order: -1 elif a.order < b.order: 1 else: 0)
  result = (cushions, flowers)

# -----------------------------------------------------------------------------
# The grid

type Entry = object
  cell, list, item: int   # `list` 0 for parts, 1 for cushions, 2 for flowers

proc rowsOf(p: Part; finish, seed: int; opens: bool): array[2, Vec4] =
  var op = finish * 16
  if opens: op += 1
  if p.cut: op += 2
  if p.kind == Ring: op += 4
  elif p.kind == Box: op += 8
  result = [
    vec4(float32(p.a.x), float32(p.a.z), float32(p.b.x), float32(p.b.z)),
    vec4(float32(p.r0), float32(p.r1), float32(op), float32(seed))]

iterator squares(b: Bounds; reach: float64): (int, float64, float64) =
  ## The squares that `b` may touch, with their middles.
  let x0 = max(0, int(floor((b.x0 - reach + 54) / Square)))
  let x1 = min(SquaresX - 1, int(floor((b.x1 + reach + 54) / Square)))
  let z0 = max(0, int(floor((b.z0 - reach + 30) / Square)))
  let z1 = min(SquaresZ - 1, int(floor((b.z1 + reach + 30) / Square)))
  for z in z0..z1:
    for x in x0..x1:
      yield (x + z * SquaresX, (float64(x) + 0.5) * Square - 54,
        (float64(z) + 0.5) * Square - 30)

proc planRows*(): seq[Vec4] =
  ## The whole plan: a row for each square with where its records start and how
  ## many there are, then one for each `Sign`, then the records. It takes a
  ## while, so do it once.
  var f = Floor(drawings: @[])
  f.addGround()
  f.addRing()
  f.addSigns()
  f.addGames()
  f.addChalk()
  f.addDamage()
  f.addRunes()
  let (cushions, flowers) = f.plants()

  const
    Cells = Squares + ord(high(Sign)) + 1
    HalfSquare = Square * 0.7072
  var entries: seq[Entry] = @[]
  var parts: seq[array[2, Vec4]] = @[]
  var counts = newSeq[array[3, int]](Cells)
  for i in 0..<Cells: counts[i] = [0, 0, 0]
  func enter(entries: var seq[Entry]; counts: var seq[array[3, int]];
      cell, list, item, size: int) =
    add entries, Entry(cell: cell, list: list, item: item)
    counts[cell][list] += size

  var last = newSeq[int](Cells)
  for i in 0..<Cells: last[i] = -1
  for t in 0..<len(f.drawings):
    let d = f.drawings[t]
    if d.finish == Bare: continue
    let reach =
      case d.finish
      of Foot: 0.38
      of Bed: 0.35
      of Sand: 0.28
      else: 0.13
    for p in d.parts:
      let first = len(parts)
      add parts, rowsOf(p, ord(d.finish), d.seed, true)
      add parts, rowsOf(p, ord(d.finish), d.seed, false)
      for (cell, x, z) in squares(bounds(p), reach):
        if distance(p, x, z) >= HalfSquare + reach: continue
        let opens = last[cell] != t
        if opens and p.cut: continue
        last[cell] = t
        enter(entries, counts, cell, 0, (if opens: first else: first + 1), 2)
  for list in 1..2:
    let reach = if list == 1: 0.17 else: 0.06
    let count = if list == 1: len(cushions) else: len(flowers)
    for i in 0..<count:
      let s = if list == 1: cushions[i] else: flowers[i]
      let b = Bounds(x0: s.at.x - s.r, z0: s.at.z - s.r, x1: s.at.x + s.r,
        z1: s.at.z + s.r)
      for (cell, x, z) in squares(b, reach):
        if hypot(x - s.at.x, z - s.at.z) < s.r + reach + HalfSquare:
          enter(entries, counts, cell, list, i, 1)
  for sign in Sign:
    let drawn = signParts(sign)
    for r in 0..<len(drawn):
      add parts, rowsOf(drawn[r], 0, ord(sign), r == 0)
      enter(entries, counts, Squares + ord(sign), 0, len(parts) - 1, 2)

  var starts = newSeq[array[3, int]](Cells)
  var next = Cells
  for i in 0..<Cells:
    starts[i] = [0, 0, 0]
    for list in 0..2:
      starts[i][list] = next
      next += counts[i][list]
  result = newSeq[Vec4](next)
  for i in 0..<Cells:
    result[i] = vec4(float32(starts[i][0]), float32(counts[i][0] div 2),
      float32(counts[i][1]), float32(counts[i][2]))
  for e in entries:
    let at = starts[e.cell][e.list]
    if e.list == 0:
      result[at] = parts[e.item][0]
      result[at + 1] = parts[e.item][1]
      starts[e.cell][0] += 2
    else:
      let s = if e.list == 1: cushions[e.item] else: flowers[e.item]
      result[at] = vec4(float32(s.at.x), float32(s.at.z), float32(s.r),
        float32(s.kind))
      starts[e.cell][e.list] += 1
