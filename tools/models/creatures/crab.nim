## The crab: a rock with flowers and grass on its back, a shell with claws, legs and
## eyes, a ribbon with two tails and a brush for its rope.

import std/math
import kit/geometry
import ../../../gfx/shapes
import ".."/[forms, meshes, outlines, vectors]

type
  Paint {.pure.} = enum
    Stone, Moss, Shell, Claw, Belly, Eye, White, Violet, Yellow, Leaf, Cloth, Hemp, Sand

  Hide = concept
    ## A closed skin: a place for each turn about it, in radians, and each share of
    ## the way along it.
    proc spot(h: Self; turn, along: float64): V

  Ball = object
    at, half: V

  Turned = object
    profile: Loop              ## pairs of radius and height

  Limb = object
    path: seq[V]
    wide: Loop                 ## pairs of a share of the way and half the width there

  Hull = object
  Palm = object
    ball: Ball
  Bow = object
    side: float64
  Petals = object
    at: V
    size: float64
    count: int
  Band = object
    rock: seq[Side]
  Knob = object
  Heap = object

  Flower = object
    x, z, high, size: float64
    paint: Paint
    count: int                 ## of petals

  Chip = object
    ## A stone that leans on the rock.
    seed: int
    wide, high, x, z, turn, lean: float64

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  RockLook = look(Stone, 1)
  ChipLook = look(Stone, 2)
  BodyLook = look(Shell, 3)
  ThighLook = look(Shell, 4)
  ShinLook = look(Shell, 5)
  ArmLook = look(Shell, 6)
  PalmLook = look(Shell, 7)
  FingerLook = look(Shell, 8)
  JawLook = look(Claw, 9)
  StalkLook = look(Shell, 10)
  EyeLook = look(Eye, 11)      ## the right one is the next part
  PetalPart = 13
  HeartPart = 14
  StemLook = look(Leaf, 15)
  GrassLook = look(Leaf, 16)   ## three blades, each a part
  BandLook = look(Cloth, 20)
  KnotLook = look(Cloth, 21)
  BowLook = look(Cloth, 22)
  TailLook = look(Cloth, 23)
  KnobLook = look(Hemp, 24)
  BrushLook = look(Hemp, 25)
  SandLook = look(Sand, 26)

  # In the order rig/crab.nim counts them. Of two the left one is first.
  RockBone = 1
  StalkBone = 2
  EyeBone = 4
  ArmBone = 6
  HandBone = 8
  JawBone = 10
  LegBone = 12                 ## thigh and shin of each leg
  FlowerBone = 24
  HullBone = 31
  BandBone = 32
  KnotBone = 33
  TailBone = 34                ## four for each tail
  EndBone = 42                 ## the knob, then the brush
  SandBone = 44
  BoneCount = 45

  RockAt: V = [0.0, 0.5, -0.12]
  ClawSizes = [1.42, 1.14]
  EyeSize = 0.235
  TailWide = 0.19
  TailThick = 0.028

  Chips = [
    Chip(seed: 6, wide: 0.5, high: 0.42, x: -0.72, z: -0.62, turn: 0, lean: 8),
    Chip(seed: 9, wide: 0.42, high: 0.34, x: 0.84, z: 0.36, turn: 40, lean: -14),
    Chip(seed: 13, wide: 0.36, high: 0.28, x: 0.62, z: -0.86, turn: 80, lean: -6),
    Chip(seed: 17, wide: 0.3, high: 0.24, x: -1, z: 0.24, turn: 20, lean: 10),
    Chip(seed: 23, wide: 0.24, high: 0.2, x: -0.2, z: -1.16, turn: 60, lean: 4)]

  Flowers = [
    Flower(x: 0.26, z: 0.06, high: 0.24, size: 0.29, paint: White, count: 8),
    Flower(x: -0.3, z: -0.02, high: 0.2, size: 0.25, paint: Violet, count: 6),
    Flower(x: 0.04, z: -0.44, high: 0.27, size: 0.24, paint: White, count: 8),
    Flower(x: 0.44, z: -0.34, high: 0.17, size: 0.19, paint: Yellow, count: 8),
    Flower(x: -0.4, z: -0.44, high: 0.16, size: 0.18, paint: White, count: 8),
    Flower(x: -0.08, z: 0.26, high: 0.15, size: 0.17, paint: Yellow, count: 8),
    Flower(x: 0.02, z: -0.14, high: 0.12, size: 0.16, paint: Violet, count: 6)]

# -----------------------------------------------------------------------------
# Lines through places

func between(before, a, b, after, t: float64; isFirst, isLast: bool): float64 =
  let start = if isFirst: b - a else: (b - before) / 2
  let stop = if isLast: b - a else: (after - a) / 2
  let (t2, t3) = (t * t, t * t * t)
  result = a * (2 * t3 - 3 * t2 + 1) + start * (t3 - 2 * t2 + t) + b * (3 * t2 - 2 * t3) +
    stop * (t3 - t2)

func span(count: int; along: float64): (int, float64) =
  ## Between which two of the places, and how far from the first of them.
  let far = min(float64(count - 1) - 1e-6, max(0, along * float64(count - 1)))
  result = (int(floor(far)), far - floor(far))

func onLine(line: seq[V]; along: float64): V =
  let last = line.len - 1
  let (i, t) = span(line.len, along)
  result = default(V)
  for k in 0..<3:
    result[k] = between(line[max(0, i - 1)][k], line[i][k], line[i + 1][k],
      line[min(last, i + 2)][k], t, i == 0, i == last - 1)

func onLine(line: Loop; along: float64): Spot =
  let last = line.len - 1
  let (i, t) = span(line.len, along)
  result = default(Spot)
  for k in 0..<2:
    result[k] = between(line[max(0, i - 1)][k], line[i][k], line[i + 1][k],
      line[min(last, i + 2)][k], t, i == 0, i == last - 1)

func wideAt(wide: Loop; along: float64): float64 =
  var i = 1
  while i < wide.len - 1 and wide[i][0] < along: inc i
  let (a, b) = (wide[i - 1][0], wide[i][0])
  let t = float64(i - 1) + within((along - a) / (b - a))
  result = onLine(wide, t / float64(wide.len - 1))[1]

# -----------------------------------------------------------------------------
# The rock

func rockSides(): seq[Side] =
  var c = dice(41)
  result = @[side(unit([0.05, 1.0, 0.1]), 1.25), side([0.0, -1.0, 0.0], 0.1)]
  for (count, up, away, start) in [(6, 2.1, 1.33, 0.3), (6, 0.86, 1.21, 0.9), (7, 0.1, 1.12, 0.0)]:
    for i in 0..<count:
      let turn = start + (float64(i) + 0.55 * (c.roll() - 0.5)) / float64(count) * Tau
      let steep = up * (0.85 + 0.3 * c.roll())
      result.add side(unit([cos(turn), steep, sin(turn)]), away * (0.95 + 0.09 * c.roll()))

func skinAt(rock: seq[Side]; way: V): float64 =
  ## How far the skin of the rock is from its middle that way.
  result = Inf
  for s in rock:
    let slope = dot(s.way, way)
    result = min(result, if slope > 0.001: s.away / slope else: 9.0)

func topAt(rock: seq[Side]; x, z: float64): float64 =
  ## How high the rock is there.
  result = Inf
  for s in rock:
    if s.way[1] > 0.05:
      result = min(result, (s.away - s.way[0] * (x - RockAt[0]) - s.way[2] * (z - RockAt[2])) /
        s.way[1])
  result += RockAt[1]

func onBand(rock: seq[Side]; turn, across, off: float64): V =
  ## Where the ribbon goes round the rock; `across` it from -1 to 1.
  let up = 0.8 + 0.07 * cos(turn) + 0.185 * across
  func way(turn, up: float64): V = [sin(turn) * cos(up), sin(up), cos(turn) * cos(up)]
  var mean = 0.0
  for i in -3..3: mean += skinAt(rock, way(turn + float64(i) * 0.09, up)) / 7
  result = RockAt + way(turn, up) * (max(skinAt(rock, way(turn, up)), mean) + off)

func rootOf(f: Flower; rock: seq[Side]): V = [f.x, topAt(rock, f.x, f.z) - 0.03, f.z]

func knotAt(rock: seq[Side]): V = onBand(rock, PI, 0.1, 0.07)

# -----------------------------------------------------------------------------
# Skins

proc skin[H: Hide](m: var Mesh; h: H; look: Ink; across, down: int; start = PI; flip = false;
    pen = 0.5) =
  ## The hatching climbs up. `u` is the turn and `v` how far along.
  let tiny = 0.012
  m.look = look
  let first = m.corners.len
  for r in 0..<down:
    let along = float64(r) / float64(down - 1)
    let near = within(along, tiny, 0.988)
    let row = m.corners.len
    for i in 0..across:
      let turn = start + float64(i) / float64(across) * Tau
      let n = unit(cross(h.spot(turn + tiny, near) - h.spot(turn - tiny, near),
        h.spot(turn, near + tiny) - h.spot(turn, near - tiny)))
      let p = h.spot(turn, along)
      m.add Corner(p: p, n: (if flip: -n else: n), h: p[1], u: turn, v: along, pen: pen)
    if size(m.corners[row].p - m.corners[row + across div 2].p) < 0.001:
      # The row is a single point.
      var sum: V = [0.0, 0.0, 0.0]
      for i in 1..across: sum = sum + m.corners[row + i].n
      for i in 0..across: m.corners[row + i].n = unit(sum)
  m.join first, across + 1, down, flip = flip

func onBall(b: Ball; turn, along: float64): V =
  ## From its middle.
  let up = along * PI
  result = [sin(turn) * sin(up) * b.half[0], -cos(up) * b.half[1], cos(turn) * sin(up) * b.half[2]]

func ballOf(at: V; r: float64): Ball = Ball(at: at, half: [r, r, r])

proc spot(b: Ball; turn, along: float64): V = b.at + onBall(b, turn, along)

proc spot(t: Turned; turn, along: float64): V =
  let p = onLine(t.profile, along)
  result = [sin(turn) * p[0], p[1], cos(turn) * p[0]]

proc spot(l: Limb; turn, along: float64): V =
  let way = unit(onLine(l.path, min(1, along + 0.01)) - onLine(l.path, max(0, along - 0.01)))
  let x = unit(cross((if abs(way[0]) > 0.9: [0.0, 0.0, 1.0] else: [1.0, 0.0, 0.0]), way))
  let y = cross(way, x)
  result = onLine(l.path, along) + (x * cos(turn) + y * sin(turn)) * wideAt(l.wide, along)

proc spot(h: Hull; turn, along: float64): V =
  let p = onBall(Ball(half: [1.28, 0.335, 1.18]), turn, along)
  let ahead = max(0, p[2]) / 1.18
  result = [p[0] * (1 - 0.1 * ahead), 0.58 + (p[1] * (1 - 0.15 * ahead) - 0.03 * ahead),
    0.04 + p[2]]

proc spot(h: Palm; turn, along: float64): V =
  let p = onBall(h.ball, turn, along)
  result = h.ball.at + [p[0] * (1 + 0.35 * p[2]), p[1], p[2]]

proc spot(b: Bow; turn, along: float64): V =
  let p = onBall(Ball(half: [0.27, 0.1, 0.17]), turn, along)
  let far = p[0] * b.side + 0.27
  result = [b.side * 0.27 + p[0], 0.06 + (p[1] * (0.35 + 1.3 * far) + 0.16 * far * far),
    -0.02 + p[2] * (0.38 + 1.35 * far)]

func petalLine(along: float64): Spot =
  ## How far out, as a share, and how high.
  onLine(@[[0.0, -0.05], [0.45, -0.01], [0.85, 0.035], [1.0, 0.02], [0.8, 0.06], [0.4, 0.045],
    [0.0, 0.03]], along)

proc spot(p: Petals; turn, along: float64): V =
  let line = petalLine(along)
  let notch = 1 - pow(abs(cos(turn * float64(p.count) / 2)), 0.55)
  let away = line[0] * (p.size * (1 - 0.3 * line[0] * notch))
  result = p.at + [sin(turn) * away, p.size / 0.26 * line[1], cos(turn) * away]

proc spot(b: Band; turn, along: float64): V =
  let off = 0.05 * (1 - pow(abs(2 * along - 1), 7)) - 0.022 +
    0.01 * sin(turn * 5 + along * 4) * sin(turn * 3)
  result = onBand(b.rock, turn, 2 * along - 1, off)

proc spot(k: Knob; turn, along: float64): V =
  let p = onBall(Ball(half: [0.215, 0.185, 0.215]), turn, along)
  result = [0.0, -0.06, 0.0] + p * (1 + 0.1 * sin(arctan2(p[0], p[2]) * 3 + p[1] * 14))

proc spot(h: Heap; turn, along: float64): V =
  let p = onLine(@[[0.3, -0.05], [0.62, 0.03], [0.98, 0.115], [1.28, 0.085], [1.6, 0.02],
    [1.78, -0.05]], along)
  let away = p[0] * (1 + 0.05 * sin(turn * 3 + 1) + 0.035 * sin(turn * 7 + along * 3))
  result = [sin(turn) * away, p[1] * (1 + 0.35 * sin(turn * 5 + 2) * sin(turn * 2)),
    cos(turn) * away - 0.05]

# -----------------------------------------------------------------------------
# The crab

proc rock(m: var Mesh; sides: seq[Side]) =
  m.look = RockLook
  stone m, sides, 0.05, floor = 0.45, on = frame(RockAt)
  m.look = ChipLook
  for i in 0..<Chips.len:
    let c = Chips[i]
    stone m, crag(c.seed, c.wide, c.high), 0.034,
      on = frame([c.x, 0.52 + float64(i mod 2) * 0.05, c.z], [0.0, c.turn, c.lean])
  var c = dice(7)
  for i in 0..<10:
    let isLow = i > 5
    let turn = float64(i) * 2.4 + 0.5
    let away = if isLow: 1.04 else: 0.34 + float64(i mod 2) * 0.12
    let (x, z) = (sin(turn) * away, RockAt[2] + cos(turn) * away)
    let y = if isLow: 0.86 + 0.1 * c.roll() else: topAt(sides, x, z)
    for blade in 0..<3:
      let to = turn + float64(blade - 1) * 0.8
      let long = 0.2 + 0.06 * c.roll()
      let (s, k) = (sin(to) * long, cos(to) * long)
      m.look = GrassLook
      m.look.piece += blade
      lock m, bezier([x, y - 0.06, z], [x + s * 0.35, y + long * 0.8, z + k * 0.35],
        [x + s * 0.9, y + long * 0.9, z + k * 0.9], [x + s * 1.25, y + long * 0.45, z + k * 1.25]),
        0.062, Up, leafLike(), 0.25, nu = 10, nv = 12, fold = 0.3

func sideOf(i: int): float64 = (if i == 0: 1.0 else: -1.0)
func stalkAt(i: int): V = [sideOf(i) * 0.33, 0.7, 1.0]
func eyeAt(i: int): V = [sideOf(i) * 0.42, 1.4, 1.22]
func handAt(i: int): V = [sideOf(i) * 1.3, 0.52, 1.02]
func jawAt(i: int): V = handAt(i) + [sideOf(i) * -0.15, 0.05, 0.46] * ClawSizes[i]

proc claw(m: var Mesh; i: int) =
  let (side, size) = (sideOf(i), ClawSizes[i])
  func scaled(line: openArray[V]; at: V; side, size: float64): seq[V] =
    result = @[]
    for p in line: result.add at + [side * p[0] * size, p[1] * size, p[2] * size]
  m.heldBy ArmBone + i:
    skin m, Turned(profile: @[[0.0, -1.04], [0.11, -0.98], [0.165, -0.72], [0.175, -0.42],
      [0.135, -0.1], [0.0, 0.04]]), ArmLook, 14, 12
  m.heldBy HandBone + i:
    let middle = scaled([[0.02, 0.02, 0.3]], handAt(i), side, size)[0]
    skin m, Palm(ball: Ball(at: middle, half: [0.315 * size, 0.235 * size, 0.36 * size])), PalmLook,
      36, 20
    skin m, Limb(path: scaled([[0.19, 0.02, 0.44], [0.3, 0.04, 0.72], [0.24, 0.05, 0.98],
      [0.03, 0.05, 1.14]], handAt(i), side, size),
      wide: @[[0.0, 0.165 * size], [0.35, 0.15 * size], [0.72, 0.09 * size], [1.0, 0.006]]),
      FingerLook, 16, 18, flip = true
  m.heldBy JawBone + i:
    skin m, Limb(path: scaled([[-0.03, 0.0, -0.1], [0.1, 0.03, 0.14], [0.1, 0.04, 0.4],
      [-0.06, 0.04, 0.58]], jawAt(i), -side, size),
      wide: @[[0.0, 0.12 * size], [0.35, 0.115 * size], [0.72, 0.07 * size], [1.0, 0.006]]),
      JawLook, 16, 18, flip = true

proc eye(m: var Mesh; i: int) =
  m.heldBy StalkBone + i:
    let (a, b) = (stalkAt(i), eyeAt(i))
    skin m, Limb(path: @[a, mix(a, b, 0.5) + [0.0, 0.0, 0.05], b],
      wide: @[[0.0, 0.115], [0.5, 0.078], [1.0, 0.086]]), StalkLook, 12, 10, flip = true
  m.heldBy EyeBone + i:
    var look = EyeLook
    look.piece += i
    skin m, ballOf(eyeAt(i), EyeSize), look, 36, 20

proc leg(m: var Mesh; i: int) =
  m.heldBy LegBone + i * 2:
    skin m, Turned(profile: @[[0.0, -1.08], [0.095, -1.02], [0.13, -0.8], [0.158, -0.45],
      [0.12, -0.1], [0.0, 0.05]]), ThighLook, 16, 12
  m.heldBy LegBone + i * 2 + 1:
    skin m, Turned(profile: @[[0.0, -1.0], [0.04, -0.86], [0.086, -0.58], [0.128, -0.22],
      [0.132, -0.04], [0.085, 0.05], [0.0, 0.07]]), ShinLook, 16, 14

proc flower(m: var Mesh; f: Flower; root: V) =
  let top = root + [0.0, f.high, 0.0]
  let grown = f.size / 0.26
  skin m, Limb(path: @[root - [0.0, 0.08, 0.0], root + [0.02, f.high * 0.5, 0.0], top],
    wide: @[[0.0, 0.032], [1.0, 0.024]]), StemLook, 8, 6, flip = true
  let first = m.corners.len
  skin m, Petals(at: top, size: f.size, count: f.count), look(f.paint, PetalPart), f.count * 8, 13,
    start = 0, pen = 0.7
  for i in first..<m.corners.len:
    # The hatching goes outwards, and `u` counts the petals.
    let turn = m.corners[i].u
    let away = petalLine(m.corners[i].v)[0]
    m.corners[i].h = away * f.size
    m.corners[i].climb = [sin(turn), 0.0, cos(turn)]
    m.corners[i].u = turn * float64(f.count) / Tau
    m.corners[i].v = away
  skin m, Ball(at: top + [0.0, grown * 0.05, 0.0],
    half: [f.size * 0.34, f.size * 0.2, f.size * 0.34]),
    look((if f.paint == Yellow: Claw else: Yellow), HeartPart), 14, 8, pen = 0.7

proc ribbon(m: var Mesh; sides: seq[Side]) =
  m.heldBy BandBone:
    let first = m.corners.len
    skin m, Band(rock: sides), BandLook, 72, 11, pen = 0.8
    for i in first..<m.corners.len: m.corners[i].v = 2 * m.corners[i].v - 1
  m.heldBy KnotBone:
    let at = knotAt(sides)
    let y = unit(at - RockAt)
    let x: V = [1.0, 0.0, 0.0]
    m.placed Frame(x: x, y: y, z: cross(x, y), at: at):
      for side in [1.0, -1.0]: skin m, Bow(side: side), BowLook, 22, 14, pen = 0.8
      skin m, Ball(at: [0.0, 0.07, 0.0], half: [0.105, 0.085, 0.125]), KnotLook, 16, 10, pen = 0.8

proc tail(m: var Mesh; bone: int) =
  ## A strip as long as four bones, one unit each, with a notch at its end.
  let (across, down) = (12, 17)
  m.look = TailLook
  let first = m.corners.len
  for r in 0..<down:
    let isLast = r == down - 1
    let far = float64(r) / float64(down - 1) * 4
    let own = min(3, int(floor(far)))
    let t = far - float64(own)
    let next = if t < 0.5: max(0, own - 1) else: min(3, own + 1)
    let weight = if own == next: 1.0 elif t < 0.5: 0.5 + t else: 1.5 - t
    let wide = TailWide * (0.62 + 0.38 * min(1, far / 1.2)) * (if isLast: 0.98 else: 1.0)
    for i in 0..across:
      let turn = float64(i) / float64(across) * Tau
      let (c, s) = (cos(turn), sin(turn))
      let notch = if isLast: 0.42 * (1 - abs(c)) else: 0.0
      m.add Corner(p: [c * wide, notch - far, s * TailThick],
        n: unit([c / wide, 0.0, s / TailThick]), h: c * wide, climb: [1.0, 0.0, 0.0], u: far, v: c,
        pen: 0.8, grip: grip([bone + own, bone + next], [weight, 1 - weight]))
  m.join first, across + 1, down, flip = true

proc ropeEnd(m: var Mesh) =
  m.heldBy EndBone:
    skin m, Knob(), KnobLook, 24, 16
    skin m, Turned(profile: @[[0.0, -1.02], [0.095, -0.98], [0.105, -0.5], [0.105, -0.1],
      [0.0, 0.0]]), KnobLook, 12, 8
  m.heldBy EndBone + 1:
    skin m, Turned(profile: @[[0.0, -0.94], [0.15, -1.0], [0.17, -0.8], [0.115, -0.3],
      [0.135, -0.08], [0.09, 0.03], [0.0, 0.05]]), BrushLook, 18, 12

proc sand(m: var Mesh) =
  ## The heap it digs itself into.
  let first = m.corners.len
  skin m, Heap(), SandLook, 48, 12, flip = true, pen = 0.35
  for i in first..<m.corners.len:
    let turn = m.corners[i].u
    m.corners[i].h = m.corners[i].v * 1.48
    m.corners[i].climb = [sin(turn), 0.0, cos(turn)]

proc dropThin(m: var Mesh) =
  ## Without the triangles that have no area.
  let old = m.triangles
  m.triangles = @[]
  for t in 0..<old.len div 3:
    let (a, b, c) = (old[t * 3], old[t * 3 + 1], old[t * 3 + 2])
    let p = m.corners[a].p
    if size(cross(m.corners[b].p - p, m.corners[c].p - p)) > 1e-7: triangle m, a, b, c

proc bonesOf(rock: seq[Side]): seq[ShapeBone] =
  var places = newSeq[V](BoneCount)
  places[0] = [0.0, 0.6, 0.0]
  places[RockBone] = [0.0, 0.5, -0.1]
  for i in 0..1:
    places[StalkBone + i] = stalkAt(i)
    places[EyeBone + i] = eyeAt(i)
    places[HandBone + i] = handAt(i)
    places[JawBone + i] = jawAt(i)
  for i in 0..<Flowers.len: places[FlowerBone + i] = rootOf(Flowers[i], rock)
  places[HullBone] = [0.0, 0.55, 0.0]
  places[BandBone] = RockAt
  places[KnotBone] = knotAt(rock)
  result = @[]
  for i in 0..<places.len:
    let p = places[i]
    result.add ShapeBone(name: "b" & $i, parent: -1,
      at: vec3(float32(p[0]), float32(p[1]), float32(p[2])))

proc crab*(): Shape =
  let sides = rockSides()
  var m = newMesh()
  m.heldBy RockBone: m.rock sides
  m.heldBy HullBone: skin m, Hull(), BodyLook, 44, 18
  for i in 0..1:
    m.claw i
    m.eye i
  for i in 0..<6: m.leg i
  for i in 0..<Flowers.len:
    m.heldBy FlowerBone + i: m.flower Flowers[i], rootOf(Flowers[i], sides)
  m.ribbon sides
  for i in 0..1: m.tail TailBone + i * 4
  m.ropeEnd
  m.heldBy SandBone: m.sand
  m.dropThin
  result = m.shape(bonesOf(sides))
