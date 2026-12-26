## Laika's body: a dog's head in a glass bowl, a round suit, two tanks on the back,
## a tail like an aerial and the ray gun in the right hand.

import ../../../rig/heroes/laika_figure
import ".."/[clay, forms, outlines]

type
  Paint {.pure.} = enum
    Fur, Dark, Cream, Green, Rubber, Team, Chrome, Brass, Glass, Tongue, Pale, Tennis

  Biscuit = object
    ## A dog biscuit, for the tag and for the pocket.
    size: float64

  Tuft = object
    ## A lock that hangs round the neck: where in degrees and how high it starts.
    round, wide, y, long: float64
    ahead: float64             ## how much further out than the others

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  FaceLook = look(Fur, 1)
  NoseLook = look(Rubber, 2)
  NeckLook = look(Fur, 3)
  ChestTuftLook = look(Cream, 4)
  TuftLook = look(Fur, 4)
  LeftEarLook = look(Dark, 5)
  RightEarLook = look(Dark, 6)
  TongueLook = look(Tongue, 7)
  BowlLook = look(Glass, 8)
  GlassLook = look(Glass, 9)
  ShineLook = look(Pale, 10)
  RingLook = look(Brass, 11)
  CollarLook = look(Team, 12)
  TagLook = look(Brass, 13)
  SuitLook = look(Cream, 14)
  SleeveLook = look(Cream, 15)
  CuffLook = look(Green, 16)
  GloveLook = look(Green, 17)
  LegsLook = look(Cream, 18)
  BootLook = look(Green, 19)
  SoleLook = look(Rubber, 20)
  BeltLook = look(Rubber, 21)
  TankLook = look(Team, 22)
  BrassLook = look(Brass, 23)
  NozzleLook = look(Rubber, 24)
  HoseLook = look(Rubber, 25)
  TailLook = look(Chrome, 26)
  BulbLook = look(Green, 27)
  GunLook = look(Chrome, 28)
  BellLook = look(Chrome, 29)
  CellLook = look(Green, 30)
  BallLook = look(Tennis, 31)
  PlasterLook = look(Pale, 32)
  PocketLook = look(Cream, 33)
  BiscuitLook = look(Brass, 34)
  PlateLook = look(Rubber, 35)
  HaloLook = look(Glass, 36)

  HeadSize = 1.1               ## the head's own measures are smaller by this
  HeadY = 1.65                 ## the middle of the bowl there
  BowlY = 1.69                 ## and on the body
  BowlAt: V = [0.0, HeadY, 0.0]
  BowlWide = 0.627 / HeadSize
  RimY = 1.135                 ## where the bowl's shine lies on the collar
  RimWide = 0.374
  PlasterWay: V = [-0.363, 0.926, 0.101]

  Elbow = -0.27                ## down from the shoulder
  Wrist = Elbow - 0.25
  GloveSize = 1.15
  LegWide = 0.19
  Barrel = 0.195               ## how high the gun's barrel is over the grip

  Profile: array[7, V] = [
    ## From the nose over the forehead and down the neck: the hatching follows it.
    [0.0, 1.5, 0.5], [0.0, 1.53, 0.3], [0.0, 1.56, 0.1], [0.0, 1.545, -0.06],
    [0.0, 1.46, -0.13], [0.0, 1.3, -0.1], [0.0, 1.05, -0.06]]

  ChestTufts = [
    Tuft(round: -36, wide: 0.072, y: 1.375, long: 0.115),
    Tuft(round: 40, wide: 0.078, y: 1.375, long: 0.12),
    Tuft(round: 3, wide: 0.095, y: 1.365, long: 0.15, ahead: 0.028)]

  NeckTufts = [
    Tuft(round: 92, wide: 0.075, y: 1.415, long: 0.12),
    Tuft(round: -84, wide: 0.08, y: 1.415, long: 0.13),
    Tuft(round: 121, wide: 0.095, y: 1.43, long: 0.16),
    Tuft(round: -112, wide: 0.075, y: 1.43, long: 0.13),
    Tuft(round: -137, wide: 0.095, y: 1.44, long: 0.175),
    Tuft(round: 147, wide: 0.07, y: 1.44, long: 0.14),
    Tuft(round: -166, wide: 0.07, y: 1.44, long: 0.145),
    Tuft(round: 170, wide: 0.1, y: 1.45, long: 0.2)]

  LeftEar: array[6, V] = [[0.118, 1.725, -0.035], [0.158, 1.832, -0.045], [0.216, 1.938, -0.062],
    [0.283, 1.972, -0.145], [0.338, 1.918, -0.222], [0.37, 1.815, -0.25]]
  RightEar: array[6, V] = [[-0.15, 1.765, -0.055], [-0.255, 1.822, -0.055], [-0.362, 1.75, -0.045],
    [-0.418, 1.615, -0.02], [-0.418, 1.47, 0.0], [-0.385, 1.35, 0.01]]

func inHead(p: V): V =
  ## From the head's own measures to the body's.
  [p[0] * HeadSize, (p[1] - HeadY) * HeadSize + BowlY, p[2] * HeadSize]

func list(points: openArray[V]): seq[V] =
  result = @[]
  for p in points: result.add p

# -----------------------------------------------------------------------------
# Lines at an even pace

proc evenly(points: seq[V]): Kept =
  ## A smooth line through the points, and how far along it each of its spots is.
  result = Kept(points: spline(points, (points.len - 1) * 12), numbers: @[0.0])
  for i in 1..<result.points.len:
    result.numbers.add result.numbers[i - 1] + size(result.points[i] - result.points[i - 1])

proc along(share: float64; line: Kept): V =
  let last = line.points.len - 1
  let far = within(share) * line.numbers[last]
  var i = 1
  while i < last and line.numbers[i] < far: inc i
  let span = line.numbers[i] - line.numbers[i - 1]
  result = mix(line.points[i - 1], line.points[i],
    (far - line.numbers[i - 1]) / (if span == 0: 1.0 else: span))

proc shareAt(line: Kept; p: V): float64 =
  ## How far along the line is closest.
  var (best, least) = (0, 99.0)
  for i in 0..<line.points.len:
    let d = size(p - line.points[i])
    if d < least: (best, least) = (i, d)
  result = line.numbers[best] / line.numbers[line.numbers.len - 1]

proc coil(line: Kept; start, stop, r: float64; turns, steps: int): seq[V] =
  ## Round the line, with `steps` spots for each turn.
  result = @[]
  var side: V = [0.0, 0.0, 1.0]
  let count = turns * steps
  for i in 0..count:
    let share = float64(i) / float64(count)
    let at = mix(start, stop, share)
    let way = unit(along(at + 0.01, line) - along(at - 0.01, line))
    side = unit(square(side, way))
    let turn = float64(i) / float64(steps) * Tau
    let away = r * smooth(0, 0.05, share) * smooth(1, 0.95, share)
    result.add along(at, line) +
      (side * (cos(turn) * away) + cross(way, side) * (sin(turn) * away))

# -----------------------------------------------------------------------------
# The head

proc at(b: Biscuit; x, y: float64): float64 =
  result = max(abs(x) - b.size * 0.75, abs(y) - b.size * 0.27)
  for (a, c) in [(-1.0, 1.0), (-1.0, -1.0), (1.0, 1.0), (1.0, -1.0)]:
    result = joined(result, size(x - a * b.size * 0.74, y - c * b.size * 0.23) - b.size * 0.27,
      b.size * 0.11)

proc biscuit(size, step: float64): seq[Loop] =
  traced(Biscuit(size: size), -size * 1.2, -size * 0.65, size * 1.2, size * 0.65, step)

proc furHatch(p: V; k: Kept): float64 =
  ## Round the profile.
  var (least, side) = (99.0, 1.0)
  for i in 1..<k.points.len:
    let (a, b) = (k.points[i - 1], k.points[i])
    let (y, z) = (b[1] - a[1], b[2] - a[2])
    let t = within(((p[1] - a[1]) * y + (p[2] - a[2]) * z) / (y * y + z * z))
    let (up, ahead) = (p[1] - a[1] - y * t, p[2] - a[2] - z * t)
    let d = size(up, ahead)
    if d < least: (least, side) = (d, (if up * -z + ahead * y > 0: 1.0 else: -1.0))
  result = arctan2(abs(p[0]), least * side) * 0.27

proc fur(): Field = field(furHatch, points = spline(list(Profile), 48))

proc face(c: var Clay) =
  c.part FaceLook, fur(), pen = 0.42
  c.egg Head, [0.0, 1.595, -0.06], [0.303, 0.28, 0.303]
  for s in [1.0, -1.0]: c.ball Head, [0.16 * s, 1.477, 0.045], 0.15, k = 0.13
  c.egg Head, [0.0, 1.49, 0.235], [0.15, 0.113, 0.228], k = 0.11, rot = [-5.0, 0, 0]
  c.egg Head, [0.0, 1.404, 0.21], [0.116, 0.064, 0.186], k = 0.035, rot = [-6.0, 0, 0]
  c.part NoseLook, towards(Up), res = Fine * 0.7
  c.egg Head, [0.0, 1.575, 0.448], [0.07, 0.05, 0.045], rot = [-18.0, 0, 0]
  c.part NeckLook, fur()
  c.limb Neck, [0.0, 1.1, -0.03], [0.0, 1.22, -0.045], 0.185, 0.175
  c.limb Head, [0.0, 1.22, -0.045], [0.0, 1.42, -0.06], 0.175, 0.17
  c.part CuffLook
  c.fit Neck:
    band m, ovalTrack(0.205), 0.05, 0.046, 56, 12, 0.9, on = frame([0.0, 1.225, -0.04])

proc furLock(m: var Mesh; a, b, c, d: V; wide: float64; up: V; head: int) =
  lock m, bezier(a, b, c, d), wide, up, thick = 0.5, nu = 12, nv = 16, root = 0.7, pen = 0.4,
    hang = hang(@[head])

proc tuft(m: var Mesh; t: Tuft; head: int) =
  let (s, c) = (sin(radians(t.round)), cos(radians(t.round)))
  proc spot(t: Tuft; s, c, away, down: float64): V =
    [s * (away + t.ahead), t.y - down * t.long, c * (away + t.ahead) - 0.055]
  m.furLock spot(t, s, c, 0.165, 0), spot(t, s, c, 0.215, 0.35), spot(t, s, c, 0.24, 0.7),
    spot(t, s, c, 0.275, 1), t.wide, [s, 0.35, c], head

proc tufts(c: var Clay) =
  let head = c.at(Head)
  c.part ChestTuftLook
  var chest = newMesh()
  for t in ChestTufts: chest.tuft t, head
  c.exact chest
  c.part TuftLook
  var m = newMesh()
  for t in NeckTufts: m.tuft t, head
  m.furLock [0.015, 1.83, 0.06], [0.02, 1.92, 0.11], [-0.02, 1.975, 0.11], [-0.085, 2.02, 0.075],
    0.05, [0.0, 0.3, 1.0], head
  m.furLock [-0.015, 1.85, 0.0], [-0.02, 1.93, 0.03], [-0.065, 1.975, 0.01],
    [-0.135, 1.995, -0.05], 0.05, [0.0, 0.3, 1.0], head
  m.furLock [0.02, 1.85, -0.06], [0.03, 1.92, -0.06], [-0.01, 1.965, -0.1], [-0.07, 1.97, -0.17],
    0.046, [0.0, 1.0, 0.6], head
  for s in [1.0, -1.0]:
    for (y, z, down, long) in [(1.5, -0.02, 14.0, 0.12), (1.42, 0.0, 46.0, 0.13)]:
      let (x, fall) = (cos(radians(down)) * s * long, -sin(radians(down)) * long)
      let cheek: V = [0.235 * s, y, z]
      m.furLock cheek, cheek + [x * 0.5, fall * 0.35 + 0.014, -0.02],
        cheek + [x * 0.85, fall * 0.75, -0.05], cheek + [x * 1.1, fall * 1.25, -0.11], 0.062,
        [0.0, 0.2, 1.0], head
  c.exact m

proc leftEarWidth(t: float64; k: Kept): float64 =
  mix(0.8, 1, smooth(0, 0.15, t)) * pow(max(0, 1 - pow(t, 1.35)), 0.6)

proc rightEarWidth(t: float64; k: Kept): float64 =
  mix(0.55, 1, smooth(0, 0.5, t)) * sqrt(max(0, 1 - pow(t, 7)))

proc rightEarBack(t: float64; k: Kept): V =
  unit(mix([-0.35, 1.0, 0.12], [-0.86, 0.1, 0.5], smooth(0.12, 0.55, t)))

proc earHang(c: Clay; first: Bone; line: Kept): Hang =
  var bones = @[c.at(Head)]
  var reach: seq[(float64, float64)] = @[]
  for i in 0..2:
    let at = BowlAt + (c.where(first + i) - [0.0, BowlY, 0.0]) * (1 / HeadSize)
    let share = line.shareAt(at)
    bones.add c.at(first + i)
    reach.add(if i == 0: (share - 0.05, share + 0.1) else: (share - 0.13, share + 0.13))
  result = hang(bones, reach)

proc ears(c: var Clay) =
  let left = evenly(list(LeftEar))
  c.part LeftEarLook
  var m = newMesh()
  lock m, trail(along, left.numbers, left.points), 0.148, [-0.3, 0.16, 1.0], curve(leftEarWidth),
    thick = 0.3, under = 0.9, nu = 24, nv = 40, root = 0.7, pen = 0.45, fold = -0.26,
    hang = c.earHang(EarL0, left)
  c.exact m
  let right = evenly(list(RightEar))
  c.part RightEarLook
  var n = newMesh()
  lock n, trail(along, right.numbers, right.points), 0.112, trail(rightEarBack),
    curve(rightEarWidth), thick = 0.3, under = 0.9, nu = 24, nv = 40, root = 0.7, pen = 0.45,
    fold = 0.22, hang = c.earHang(EarR0, right)
  c.exact n

proc globe(m: var Mesh; r: float64; inside: bool; bone: int) =
  let first = m.corners.len
  for k in 0..<36:
    let up = float64(k) / 35 * PI
    for i in 0..72:
      let turn = float64(i) / 72 * Tau
      let way: V = [sin(up) * sin(turn), -cos(up), sin(up) * cos(turn)]
      m.add Corner(p: BowlAt + way * r, n: (if inside: way * -1 else: way), h: way[1] * r, u: turn,
        v: up, grip: grip(bone))
  m.join first, 73, 36, flip = inside

proc bowl(c: var Clay) =
  let neck = c.at(Neck)
  c.part BowlLook
  var inner = newMesh()
  inner.globe BowlWide * 0.9995, true, neck
  c.exact inner
  c.part GlassLook, pen = 0.34
  var outer = newMesh()
  outer.globe BowlWide, false, neck
  c.exact outer
  c.part ShineLook
  var shine = newMesh()
  for (start, stop, count) in [(-1.0, 0.52, 40), (0.68, 1.0, 20)]:
    let first = shine.corners.len
    for side in [-1.0, 1.0]:
      for i in 0..<count:
        let turn = mix(start, stop, float64(i) / float64(count - 1))
        let r = RimWide + side * 0.045
        shine.add Corner(p: [sin(turn) * r, RimY, cos(turn) * r], n: Up, h: RimY, u: turn, v: side,
          grip: grip(neck))
    shine.join first, count, 2
  c.exact shine
  c.part HaloLook
  var halo = newMesh()
  for k in 0..8:
    let round = float64(k) / 8 * Tau
    let (r, y) = (RimWide + 0.02 * cos(round), RimY + 0.02 * sin(round))
    for i in 0..64:
      let turn = float64(i) / 64 * Tau
      halo.add Corner(p: [sin(turn) * r, y, cos(turn) * r],
        n: [sin(turn) * cos(round), sin(round), cos(turn) * cos(round)], h: y, u: turn, v: round,
        grip: grip(neck))
  halo.join 0, 65, 9
  c.exact halo

proc tongue(c: var Clay) =
  ## Straight out of the mouth, round a bend and down.
  c.part TongueLook
  var m = newMesh()
  for k in 0..<24:
    let share = float64(k) / 23
    let far = share * 0.215
    let bend = within((far - 0.092) / 0.0346) * PI * 0.5
    let y = 1.62 - 0.022 * (1 - cos(bend)) - max(0, far - 0.1266)
    let z = -0.14 + min(far, 0.092) + 0.022 * sin(bend)
    let r = 0.052 * sqrt(max(0, 1 - pow(share, 5)))
    for i in 0..20:
      let turn = float64(i) / 20 * Tau
      let p: V = [r * cos(turn), y + cos(bend) * r * 0.22 * sin(turn),
        z + sin(bend) * r * 0.22 * sin(turn)]
      m.add Corner(p: p, n: unit([cos(turn) * 0.35, cos(bend) * sin(turn), sin(bend) * sin(turn)]),
        climb: [1.0, 0.0, 0.0], h: p[1], u: share, v: float64(i) / 20, grip: grip(c.at(Head)))
  m.join 0, 21, 24
  c.exact m

proc plasters(c: var Clay) =
  ## Two of them, crossed on the glass.
  c.part PlasterLook, pen = 0.4
  var m = newMesh()
  let x = unit(cross(Up, PlasterWay))
  let y = cross(PlasterWay, x)
  for (turn, long, wide, lift) in [(38.0, 0.135, 0.042, 0.003), (-46.0, 0.115, 0.042, 0.005)]:
    let ahead = x * cos(radians(turn)) + y * sin(radians(turn))
    let aside = cross(PlasterWay, ahead)
    let first = m.corners.len
    for k in 0..6:
      let b = float64(k) / 6 * 2 - 1
      for i in 0..20:
        let a = float64(i) / 20 * 2 - 1
        let half = wide * sqrt(1 - 0.75 * pow(abs(a), 9))
        let way = unit(PlasterWay +
          (ahead * (a * long / BowlWide) + aside * (b * half / BowlWide)))
        m.add Corner(p: BowlAt + way * (BowlWide + lift * mix(0.4, 1, smooth(1, 0.7, abs(a)))),
          n: way, h: b * wide, climb: aside, u: a * long, v: b * wide,
          seam: min((1 - abs(b)) * half, (1 - abs(a)) * long), grip: grip(c.at(Neck)))
    m.join first, 21, 7
  c.exact m

proc collarHatch(p: V; k: Kept): float64 = arctan2(p[0], p[2]) * 0.38

proc collarFolds(p: V; k: Kept): float64 = 0.012 - 0.018 * abs(sin(arctan2(p[0], p[2]) * 6))

proc collar(c: var Clay) =
  c.part RingLook, towards(Up)
  c.fit Neck:
    band m, ovalTrack(0.42), 0.03, 0.034, 88, 14, 0.7, on = frame([0.0, 1.266, 0.0])
    for i in 0..<10:
      let turn = (float64(i) + 0.5) / 10 * Tau
      bolt m, [0.442 * sin(turn), 1.274, 0.442 * cos(turn)], [sin(turn), 0.55, cos(turn)], 0.024,
        n = 14
  c.part CollarLook, field(collarHatch), field(collarFolds), pen = 0.6
  c.ring Neck, [0.0, RimY, 0.0], RimWide, 0.124, tall = 0.96
  c.part TagLook, pen = 0.45
  c.fit Tag:
    plate m, biscuit(0.128, 0.006), 0.012, 0.008, steps = 3,
      on = looking([0.0, 1.085, 0.496], [0.0, 0.22, 1.0])

proc head(c: var Clay) =
  c.framed frame(inHead([0.0, 0.0, 0.0]), [0.0, 0.0, 0.0], HeadSize):
    c.face
    c.tufts
    c.ears
    c.bowl
    c.tongue
    c.plasters
    c.collar

# -----------------------------------------------------------------------------
# The body

proc trunk(c: var Clay) =
  c.part SuitLook, towards([0.0, 1.0, 0.08])
  c.egg Chest, [0.0, 0.915, 0.0], [0.285, 0.19, 0.225]
  c.egg Waist, [0.0, 0.765, 0.028], [0.335, 0.195, 0.285], k = 0.1
  c.egg Hips, [0.0, 0.612, -0.01], [0.29, 0.15, 0.25], k = 0.1
  let (suit, cloth) = (c.skin, c.last)
  let middle: V = [0.0, 0.65, 0.0]
  c.part BeltLook
  c.fit Hips, cloth:
    strap m, suit, middle, [0.0, 1.0, 0.07], 0.036, 0.013, 64, lift = 0.006
  c.part BrassLook
  c.fit Hips:
    let away = suit.lifted(middle, [0.0, 0.0, 1.0])
    buckle m, looking([0.0, 0.645, away + 0.022], [0.0, -0.05, 1.0]) * turnX(PI / 2), 0.054, 0.046,
      0.012, 36
  let way = unit([0.52, 0.08, 1.0])
  let heart: V = [0.0, 0.835, 0.01]
  c.framed looking(heart + way * (suit.lifted(heart, way) + 0.004), way):
    c.part BiscuitLook, pen = 0.42
    c.fit Chest:
      plate m, biscuit(0.078, 0.005), 0.01, 0.007,
        on = frame([0.006, 0.066, -0.012], [-6.0, 0, 76])
    c.part PocketLook, towards(Up), pen = 0.45
    c.slab Chest, [0.0, -0.012, 0.004], [0.07, 0.058, 0.032], 0.024

proc legs(c: var Clay) =
  c.part LegsLook, alongLimb(@[[0.0, 0.62, 0.0], [0.0, 0.41, 0.08], [0.0, 0.2, -0.08]])
  for (thigh, s) in [(ThighL, 1.0), (ThighR, -1.0)]:
    let x = LegWide * s
    c.limb thigh, [0.15 * s, 0.57, -0.01], [x, 0.425, 0.065], 0.15, 0.128
    c.egg thigh, [0.2 * s, 0.49, 0.025], [0.148, 0.155, 0.18], k = 0.06, rot = [-18.0, 0, 0]
    c.limb thigh + 1, [x, 0.415, 0.06], [x, 0.26, -0.06], 0.122, 0.095, k = 0.04

proc boot(c: var Clay; thigh: Bone; s: float64) =
  let (shin, foot, toe) = (thigh + 1, thigh + 2, thigh + 3)
  let (x, wide) = (LegWide * s, (LegWide + 0.015) * s)
  c.part BootLook, alongLimb(@[[x, 0.33, -0.05], [x, 0.21, -0.09], [x, 0.09, 0.12],
    [x, 0.08, 0.4]]), pen = 0.55
  c.limb shin, [x, 0.285, -0.045], [x, 0.225, -0.085], 0.11, 0.106
  c.ball foot, [x, 0.215, -0.105], 0.098, k = 0.05
  c.limb foot, [x, 0.205, -0.075], [wide, 0.125, 0.09], 0.098, 0.118, k = 0.06
  c.egg toe, [wide, 0.128, 0.185], [0.15, 0.108, 0.15], k = 0.06
  for (aside, z, r) in [(-0.092, 0.272, 0.074), (0.0, 0.304, 0.08), (0.092, 0.272, 0.074)]:
    c.ball toe, [wide + aside * s, 0.114, z], r, k = 0.014
  c.slab foot, [x, -0.13, 0.1], [0.5, 0.17, 0.6], 0.01, k = 0.02, melt = Cuts
  let leather = c.last
  c.part SoleLook, towards([0.0, 0.2, 1.0]), pen = 0.6
  c.fit foot, leather:
    band m, ovalTrack(0.118, 0.172), 0.056, 0.048, 56, 14, 0.55, on = frame([wide, 0.048, 0.165])
    var outline: Loop = @[]
    for i in 0..<40:
      let turn = float64(i) / 40 * Tau
      outline.add [0.114 * sin(turn), 0.168 * cos(turn)]
    plate m, @[outline], 0.012, 0.004,
      on = looking([wide, 0.018, 0.165], [0.0, -1.0, 0.0], [0.0, 0.0, 1.0])
  c.part CuffLook
  c.fit shin:
    band m, ovalTrack(0.11), 0.036, 0.044, 40, 12, 0.9,
      on = frame([x, 0.318, -0.022], [30.0, 0, 0])

proc rayGun(c: var Clay) =
  ## Its pipe bends back over itself, and its muzzle is a bell.
  c.framed frame([-0.02, -0.13, 0.0], [90.0, 0, 0]):
    c.part GunLook, pen = 0.5
    c.fit Gun:
      var pipe: seq[V] = @[[0.0, Barrel, 0.15], [0.0, Barrel, 0.0], [0.0, Barrel, -0.18]]
      for i in 0..6:
        let turn = float64(i) / 6 * PI
        pipe.add [0.0, 0.255 - 0.06 * cos(turn), -0.36 - 0.06 * sin(turn)]
      pipe.add [0.0, 0.315, -0.17]
      pipe.add [0.0, 0.315, -0.02]
      tube m, pipe, 0.027, 16, 48
      for z in [-0.3, -0.07]: tube m, @[[0.0, Barrel, z], [0.0, 0.315, z]], 0.014, 12
    c.part BellLook, pen = 0.55
    c.fit Gun:
      lathe m, @[[0.03, 0.0], [0.036, 0.06], [0.056, 0.118], [0.102, 0.168], [0.16, 0.192],
        [0.172, 0.204], [0.162, 0.216], [0.146, 0.21], [0.096, 0.184], [0.046, 0.132],
        [0.024, 0.09], [0.001, 0.085]], 56, fine = 0.6,
        on = standing([0.0, Barrel, 0.135], [0.0, 0.0, 1.0])
    c.part BrassLook, pen = 0.4
    c.fit Gun:
      for (z, r) in [(0.02, 0.058), (0.066, 0.07), (0.112, 0.058)]:
        band m, ovalTrack(r - 0.018), 0.019, 0.012, 28, 9,
          on = standing([0.0, Barrel, z], [0.0, 0.0, 1.0])
    c.part CellLook, pen = 0.45
    c.fit Gun: ball m, [0.0, 0.315, 0.035], [0.05, 0.05, 0.072], 28
    c.part NozzleLook, pen = 0.45
    c.fit Gun:
      tube m, @[[0.0, 0.185, -0.02], [0.0, 0.05, -0.02], [0.0, -0.05, -0.02]], 0.036, 16, 8

proc glove(c: var Clay; hand: Bone; holds: bool) =
  let (mitt, thumb) = (hand + 1, hand + 2)
  c.part GloveLook, towards(Up), pen = 0.55, res = Fine * 0.85
  c.egg hand, [-0.008, -0.122, 0.0], [0.116, 0.128, 0.146], rot = [3.0, 0, -6]
  c.can hand, [0.0, -0.022, 0.0], 0.05, 0.1, 0.118, 0.02, k = 0.04
  for (z, r, long) in [(0.088, 0.066, 0.97), (-0.004, 0.071, 1.04), (-0.096, 0.064, 0.92)]:
    if holds:
      let knuckle: V = [-0.066, -0.262 * long, z]
      c.limb mitt, [-0.02, -0.2, z], knuckle, r, r, k = 0.016
      c.limb mitt, knuckle, [-0.122, -0.222 * long, z * 0.96], r, r * 0.94, k = 0.01
    else:
      c.limb mitt, [-0.014, -0.188, z], [-0.036, -0.272 * long, z * 1.14], r, r, k = 0.014
  if holds:
    c.limb thumb, [-0.066, -0.12, 0.095], [-0.124, -0.165, 0.12], 0.058, 0.055, k = 0.03
    c.limb thumb, [-0.124, -0.165, 0.12], [-0.15, -0.205, 0.08], 0.055, 0.05, k = 0.01
  else:
    c.limb thumb, [-0.05, -0.11, 0.1], [-0.088, -0.165, 0.175], 0.06, 0.06, k = 0.022

proc arm(c: var Clay; upper: Bone; holds: bool) =
  let (shoulder, fore, hand) = (upper + -1, upper + 1, upper + 2)
  c.framed c.hang(upper, fore):
    c.part SleeveLook, towards([0.0, -1.0, 0.0])
    c.ball shoulder, [-0.04, 0.005, 0.0], 0.122, k = 0.05
    c.limb upper, [0.0, 0.0, 0.0], [0.0, Elbow, 0.0], 0.114, 0.106
    c.limb fore, [0.0, Elbow, 0.0], [0.0, Wrist + 0.055, 0.0], 0.106, 0.114, k = 0.05
    c.part CuffLook
    c.fit fore:
      band m, ovalTrack(0.092), 0.044, 0.046, 40, 12, 0.9, on = frame([0.0, Wrist + 0.027, 0.0])
    c.framed frame([0.0, Wrist, 0.0], [0.0, 0.0, 0.0], GloveSize):
      c.glove hand, holds
      if holds: c.rayGun

# -----------------------------------------------------------------------------
# On the back

proc tank(c: var Clay; s: float64) =
  c.framed frame([0.262 * s, 0.7, -0.55], [13.0, 0, -5 * s], 1.1):
    c.part TankLook, towards(Up), pen = 0.6
    c.fit Tanks:
      lathe m, @[[0.001, -0.252], [0.115, -0.232], [0.192, -0.14], [0.213, -0.01], [0.196, 0.128],
        [0.118, 0.228], [0.001, 0.25]], 60, fine = 0.55
    c.part BrassLook, pen = 0.45
    c.fit Tanks:
      lathe m, @[[0.062, 0.215], [0.062, 0.262], [0.03, 0.272], [0.024, 0.3], [0.024, 0.326],
        [0.001, 0.334]], 24, round = 0.006
      band m, ovalTrack(0.068), 0.015, 0.014, 36, 9, on = frame([0.0, 0.31, 0.0])
      for turn in [20.0, 80.0, 140.0]:
        let (x, z) = (0.066 * cos(radians(turn)), 0.066 * sin(radians(turn)))
        tube m, @[[-x, 0.31, -z], [x, 0.31, z]], 0.01, 8
    c.part NozzleLook, pen = 0.5
    c.fit Tanks:
      lathe m, @[[0.001, -0.262], [0.052, -0.285], [0.08, -0.345], [0.1, -0.35], [0.102, -0.336],
        [0.074, -0.265], [0.064, -0.215]], 36, fine = 0.6

proc airHose(c: var Clay) =
  ## A coil from a tank to the bowl.
  c.part HoseLook, pen = 0.32
  var m = newMesh()
  let line = evenly(@[[0.261, 0.88, -0.64], [0.3, 1.02, -0.75], inHead([0.375, 1.18, -0.72]),
    inHead([0.475, 1.33, -0.62]), inHead([0.485, 1.37, -0.44]), inHead([0.385, 1.27, -0.33])])
  tube m, coil(line, 0, 1, 0.04, 15, 11), 0.0165, 8, 180
  for corner in mitems(m.corners):
    let up = smooth(1.02, 1.3, corner.p[1])
    corner.grip = grip([c.at(Tanks), c.at(Neck)], [1 - up, up])
  c.exact m

proc exactOnTail(c: var Clay; mesh: Mesh; line: Kept) =
  var m = mesh
  for corner in mitems(m.corners):
    let far = within(line.shareAt(corner.p) * 5 - 0.5, 0, 3.999)
    let link = int(floor(far))
    let next = smooth(0, 1, far - float64(link))
    corner.grip = grip([c.at(Tail0 + link), c.at(Tail0 + (link + 1))], [1 - next, next])
  c.exact m

proc tail(c: var Clay) =
  ## An aerial of three pipes that slide into one another, on a spring.
  var links: seq[V] = @[]
  for i in 0..4: links.add c.where(Tail0 + i)
  let (root, way) = (links[0], links[1] - links[0])
  links.add links[4] + unit(links[4] - links[3]) * 0.21
  let line = evenly(links)
  c.part HoseLook, pen = 0.4
  var socket = newMesh()
  lathe socket, @[[0.075, -0.02], [0.075, 0.02], [0.05, 0.045], [0.03, 0.05]], 28, round = 0.012,
    on = standing(root, way)
  c.exactOnTail socket, line
  c.part TailLook, pen = 0.4
  var aerial = newMesh()
  tube aerial, coil(line, 0.02, 0.27, 0.036, 6, 12), 0.011, 7, 78
  for (start, stop, r) in [(0.02, 0.52, 0.023), (0.5, 0.76, 0.018), (0.74, 0.97, 0.013)]:
    var pipe: seq[V] = @[]
    for i in 0..6: pipe.add along(mix(start, stop, float64(i) / 6), line)
    tube aerial, pipe, r, 12, 14, ends = flatEnds(0.004)
    band aerial, ovalTrack(r + 0.002), 0.007, 0.011, 14, 8,
      on = standing(along(stop, line), along(stop + 0.02, line) - along(stop - 0.02, line))
  c.exactOnTail aerial, line
  c.part BulbLook, pen = 0.5
  var bulb = newMesh()
  ball bulb, along(1, line), 0.074, 36
  c.exactOnTail bulb, line

proc tennisBall(c: var Clay) =
  ## Bitten, and on a string at the belt.
  c.part BallLook, rings([0.36, 0.66, 0.22]), res = Fine * 0.75
  c.ball BallPouch, [0.335, 0.552, 0.18], 0.098
  c.ball BallPouch, [0.427, 0.604, 0.206], 0.036, k = 0.004, melt = Cuts
  c.ball BallPouch, [0.436, 0.556, 0.224], 0.034, k = 0.004, melt = Cuts
  c.ball BallPouch, [0.42, 0.514, 0.238], 0.03, k = 0.004, melt = Cuts
  c.part HoseLook, pen = 0.35
  c.fit BallPouch:
    tube m, @[[0.3, 0.672, 0.145], [0.318, 0.66, 0.166], [0.33, 0.635, 0.178]], 0.013, 12, 10

proc laikaBody*(): Shape =
  var c = initClay(LaikaShape, Fine, 0.07, 0.05,
    @[ArmLoose + {Gun}, {Head, EarL0..EarR2}, {Tail0..Tail5}])
  c.head
  c.trunk
  c.legs
  c.boot ThighL, 1
  c.boot ThighR, -1
  c.arm UpperL, false
  c.arm UpperR, true
  c.part PlateLook, towards(Up)
  c.slab Tanks, [0.0, 0.74, -0.31], [0.21, 0.15, 0.065], 0.045
  c.tank 1
  c.tank -1
  c.airHose
  c.tail
  c.tennisBall
  result = c.shape
