## Moss's body: a tortoise with a moustache and a garden on its shell, with a pond,
## a tree, a bench and flags round the rim.

import ../../../rig/heroes/moss_figure
import ".."/[clay, forms, outlines]

type
  Paint* {.pure.} = enum
    Skin, Plate, Groove, Lawn, Leaf, Bark, Cream, Mustard, Brass, Water, Stone, Feather, Straw,
    Team, Deep, Claw

  Ground {.pure.} = enum
    ## What a pad lies on.
    Dome, Crown

  Dome = object
    ## The shell from its top outwards: how far out and how high, by the way along it.
    out0, high, far: seq[float64]

  Bump = proc (x, z: float64): float64

  PadTop = object
    ## The upper side of a pad, from its rim to its middle.
    ground: Ground
    rim: Loop
    middle: Spot
    high: float64
    rise: Curve
    bump: Bump

  Whisker = object
    path: array[4, V]
    wide: float64
    curl: float64              ## how much its tip turns up

  Cushion = object
    x, z, size, lot: float64

  Mushroom = object
    x, z, wide, high, turn, upright: float64
    spots: seq[V]              ## degrees round the cap, how far out, how big

  Branch = object
    along: float64             ## where it leaves the trunk
    tip: V
    wide: float64
    leaves: int
    leafWide: float64

  Flag = object
    first: float64             ## degrees where its string begins
    middle: float64            ## its place on the string
    lot: float64

  RosetteTail = object
    on: Frame
    side: float64

  BowTail = object
    side: float64

template look*(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  HeadLook = look(Skin, 1)
  LegLook = look(Skin, 2)
  TailLook = look(Skin, 3)
  FoldLook = look(Skin, 4)
  NailLook = look(Claw, 5)
  MoustacheLook = look(Cream, 6)
  BrowLook = look(Cream, 7)
  EarHornLook = look(Brass, 8)
  GrooveLook = look(Groove, 10)
  RimLook = look(Plate, 11)
  UnderLook = look(Groove, 12)
  BellyLook = look(Plate, 13)
  FirstScute = 20              ## each scute is a part of its own
  FirstEdge = 40
  LawnLook = look(Lawn, 60)
  CushionLook = look(Lawn, 61)
  PathLook = look(Stone, 62)
  RockLook = look(Stone, 63)
  WaterLook = look(Water, 64)
  PadLook = look(Leaf, 65)
  PetalLook* = look(Cream, 66)
  HeartLook* = look(Mustard, 67)
  GrassLook = look(Leaf, 68)
  TrunkLook* = look(Bark, 70)
  TwigLook = look(Bark, 71)
  LeafLook* = look(Leaf, 72)
  BushLook* = look(Leaf, 73)
  CordLook* = look(Cream, 74)
  NutLook* = look(Mustard, 75)
  CupLook = look(Bark, 76)
  CutLook = look(Straw, 77)
  StemLook* = look(Cream, 80)
  GillsLook* = look(Straw, 81)
  CapLook* = look(Mustard, 82)
  SpotLook = look(Cream, 83)
  NestLook = look(Straw, 84)
  HollowLook = look(Groove, 84)
  BirdLook* = look(Feather, 85)
  BeakLook* = look(Mustard, 86)
  BenchLook = look(Straw, 87)
  GlassesLook = look(Brass, 88)
  StalkLook = look(Leaf, 89)
  BudLook = look(Cream, 89)
  FlagLook* = look(Team, 90)
  PegLook* = look(Brass, 91)
  BowLook = look(Team, 92)
  PrizeLook = look(Mustard, 93)
  StapleLook = look(Brass, 94)
  MossLook = look(Lawn, 95)
  BirdHeadLook* = look(Feather, 96)
  BadgeLook = look(Cream, 97)

  Ahead = 0.16                 ## how far the finished body moves ahead
  Back = -Ahead                ## the middle of the shell until then
  HeadSize = 1.16
  LegOut = 0.5
  LegFronts = [0.32, -0.62]
  Knee = 0.46
  LawnHigh = 0.15
  ScutesEnd = 1.045
  Nowhere: Spot = [Inf, Inf]
  TrunkSteps = 40
  Cleft = 0.44                 ## where along the trunk a branch was cut off
  FlagsStart = 27.0
  FlagSpan = 306.0 / 7
  StringAway = 1.11
  BowAt: V = [0.0, 0.475, -1.34]

  DomeSpots: array[9, Spot] = [[-0.24, 1.395], [0.0, 1.415], [0.24, 1.395], [0.45, 1.32],
    [0.63, 1.19], [0.76, 1.025], [0.85, 0.87], [0.94, 0.755], [1.075, 0.69]]

  Moustache = [
    Whisker(path: [[0.08, 1.2, 1.58], [0.38, 1.34, 1.63], [0.68, 1.2, 1.42], [0.93, 1.0, 1.14]],
      wide: 0.12, curl: 0.06),
    Whisker(path: [[0.06, 1.145, 1.63], [0.22, 1.14, 1.75], [0.35, 0.92, 1.7], [0.41, 0.62, 1.58]],
      wide: 0.1, curl: 0.02),
    Whisker(path: [[0.04, 1.165, 1.65], [0.27, 1.18, 1.78], [0.51, 0.94, 1.68], [0.66, 0.6, 1.44]],
      wide: 0.135, curl: 0.06),
    Whisker(path: [[0.0, 1.19, 1.68], [0.32, 1.32, 1.84], [0.64, 1.1, 1.64], [0.91, 0.76, 1.28]],
      wide: 0.17, curl: 0.13)]

  Brow = [
    Whisker(path: [[0.2, 1.56, 1.36], [0.34, 1.76, 1.42], [0.47, 1.74, 1.3], [0.55, 1.6, 1.12]],
      wide: 0.085),
    Whisker(path: [[0.17, 1.54, 1.42], [0.33, 1.69, 1.48], [0.45, 1.61, 1.38], [0.52, 1.41, 1.28]],
      wide: 0.08),
    Whisker(path: [[0.11, 1.56, 1.45], [0.23, 1.76, 1.55], [0.38, 1.75, 1.46], [0.49, 1.57, 1.35]],
      wide: 0.09),
    Whisker(path: [[0.05, 1.53, 1.48], [0.11, 1.7, 1.59], [0.23, 1.71, 1.58], [0.35, 1.6, 1.52]],
      wide: 0.078)]

  MossOnHead: array[12, Spot] = [[0.27, 0.0], [0.25, 0.16], [0.13, 0.2], [0.04, 0.12],
    [-0.09, 0.19], [-0.23, 0.13], [-0.28, -0.05], [-0.24, -0.26], [-0.12, -0.4], [0.03, -0.33],
    [0.14, -0.42], [0.26, -0.22]]

  ## The corners between the scutes, down the right side of the middle ones.
  ScuteCorners: array[7, Spot] = [[0.23, 0.62], [0.38, 0.42], [0.23, 0.2], [0.38, 0.0],
    [0.23, -0.21], [0.38, -0.42], [0.22, -0.63]]

  HalfBelly: array[15, Spot] = [[0.0, 0.6], [0.17, 0.58], [0.27, 0.48], [0.28, 0.34], [0.34, 0.2],
    [0.56, 0.1], [0.78, 0.03], [0.8, -0.16], [0.78, -0.35], [0.56, -0.41], [0.34, -0.48],
    [0.28, -0.68], [0.31, -0.9], [0.2, -1.03], [0.0, -1.05]]

  LawnRim: array[22, Spot] = [[0.1, 0.7], [0.28, 0.58], [0.48, 0.42], [0.62, 0.22], [0.57, 0.02],
    [0.64, -0.18], [0.68, -0.4], [0.52, -0.56], [0.36, -0.58], [0.24, -0.7], [0.1, -0.62],
    [-0.04, -0.58], [-0.18, -0.68], [-0.32, -0.76], [-0.5, -0.66], [-0.66, -0.5], [-0.64, -0.28],
    [-0.62, -0.06], [-0.67, 0.16], [-0.58, 0.44], [-0.36, 0.6], [-0.1, 0.62]]

  Cushions = [
    Cushion(x: 0.88, z: -0.44, size: 0.12, lot: 1), Cushion(x: 0.96, z: 0.12, size: 0.09, lot: 2),
    Cushion(x: -0.16, z: -0.98, size: 0.1, lot: 3), Cushion(x: -0.92, z: -0.14, size: 0.1, lot: 4),
    Cushion(x: -0.86, z: 0.36, size: 0.085, lot: 5), Cushion(x: 0.5, z: -0.88, size: 0.085, lot: 6),
    Cushion(x: 0.33, z: 0.9, size: 0.085, lot: 7)]

  PathStones = [
    Cushion(x: 0.1, z: 0.56, size: 0.085, lot: 1), Cushion(x: 0.24, z: 0.42, size: 0.09, lot: 2),
    Cushion(x: 0.2, z: 0.24, size: 0.078, lot: 3), Cushion(x: 0.29, z: 0.07, size: 0.09, lot: 4),
    Cushion(x: 0.3, z: -0.13, size: 0.075, lot: 5)]

  Branches = [
    Branch(along: 0.3, tip: [0.87, 1.9, -0.64], wide: 0.28, leaves: 17, leafWide: 0.135),
    Branch(along: 0.55, tip: [-0.02, 2.04, -0.86], wide: 0.24, leaves: 15, leafWide: 0.118),
    Branch(along: 0.78, tip: [0.6, 2.24, -0.3], wide: 0.18, leaves: 12, leafWide: 0.095)]

  Tufts = [(0.52, 0.16, 5), (-0.02, 0.6, 4), (-0.62, 0.32, 5), (0.0, -0.18, 4), (0.58, -0.44, 5),
    (-0.28, -0.72, 5), (-0.66, -0.4, 4), (0.38, 0.5, 4)]

# -----------------------------------------------------------------------------
# What the garden shares with the things that grow from it

proc stalkedWidth(t: float64; k: Kept): float64 =
  if t < 0.1: result = 0.12
  else:
    let blade = (t - 0.1) / 0.9
    result = mix(0.12, (0.4 + 0.6 * sin(PI * pow(blade, 1.15))) *
      (0.75 + 0.25 * cos(blade * Tau * 3 + PI)), smooth(0.1, 0.2, t)) *
      pow(max(0, 1 - pow(t, 8)), 0.5)

proc stalkedLeaf*(): Curve = curve(stalkedWidth)
  ## As wide as a leaf of the oak: first its stalk, then its lobes.

proc taper(t: float64; k: Kept): float64 = mix(k.numbers[0], k.numbers[1], t)

proc taper*(start, stop: float64): Curve = curve(taper, @[start, stop])

func lying(line: openArray[Spot]): seq[V] =
  result = @[]
  for p in line: result.add [p[0], p[1], 0.0]

proc smoothLoop(line: openArray[Spot]; steps: int): Loop =
  result = @[]
  for p in spline(lying(line), steps, true): result.add [p[0], p[1]]

func scaled(line: openArray[Spot]; size: float64): seq[Spot] =
  result = @[]
  for p in line: result.add [p[0] * size, p[1] * size]

proc acorn*(m: var Mesh; on: Frame; size: float64) =
  m.look = NutLook
  lathe m, scaled([[0.001, -1.2], [0.05, -1.17], [0.12, -1.06], [0.42, -0.86], [0.76, -0.42],
    [0.88, 0.05], [0.84, 0.4]], size), 40, up = true, on = on
  m.look = CupLook
  lathe m, scaled([[0.82, 0.2], [0.98, 0.22], [1.06, 0.34], [1.0, 0.6], [0.74, 0.86], [0.36, 1.0],
    [0.14, 1.04], [0.12, 1.2], [0.15, 1.3], [0.001, 1.32]], size), 40, on = on

# -----------------------------------------------------------------------------
# Places on the shell and on the head

proc domeOf(): Dome =
  result = Dome(out0: @[], high: @[], far: @[])
  for p in spline(lying(DomeSpots), 800):
    if p[0] >= 0:
      let n = result.far.len
      result.far.add(if n > 0: result.far[n - 1] + size(p[0] - result.out0[n - 1],
        p[1] - result.high[n - 1]) else: p[0])
      result.out0.add p[0]
      result.high.add p[1]

let
  TheDome = domeOf()
  Brim = TheDome.far[TheDome.far.len - 1]

proc wave(x, z, away: float64): float64 =
  ## The brim rises over the head and between the legs.
  let turn = arctan2(x, z)
  let aside = abs(turn) / 0.86
  let over = 1 - aside * aside
  result = (if aside < 1: 0.22 * over * over else: 0.0) * smooth(0.78, Brim, away) -
    0.05 * smooth(0.9, Brim, away) * cos(4 * turn)

proc onDome(x, z: float64): V =
  let away = size(x, z)
  let last = TheDome.far.len - 1
  var (i, stop) = (0, last)
  if away >= Brim: i = last - 1
  else:
    while stop - i > 1:
      let middle = (i + stop) shr 1
      if TheDome.far[middle] > away: stop = middle
      else: i = middle
  let step = TheDome.far[i + 1] - TheDome.far[i]
  let t = (away - TheDome.far[i]) / (if step == 0: 1.0 else: step)
  let k = if away < 1e-6: 1.0 else: mix(TheDome.out0[i], TheDome.out0[i + 1], t) / away
  result = [x * k, mix(TheDome.high[i], TheDome.high[i + 1], t) + wave(x, z, away), z * k + Back]

func onHead(x, y, z: float64): V =
  [x * HeadSize, 1.2 + (y - 1.2) * HeadSize, 1.15 + (z - 1.15) * HeadSize]

func onHead(p: V): V = onHead(p[0], p[1], p[2])

func onCrown(x, z: float64): V =
  let away = size(x, z)
  let up = away / (0.38 * HeadSize)
  let k = if away < 1e-6: 0.0 else: sin(up) / away
  result = onHead(0, 1.4, 1.2) + [x * k * 0.4 * HeadSize, cos(up) * 0.35 * HeadSize,
    z * k * 0.4 * HeadSize]

proc spot(ground: Ground; x, z: float64): V =
  case ground
  of Dome: result = onDome(x, z)
  of Crown: result = onCrown(x, z)

proc normal(ground: Ground; x, z: float64): V =
  let d = 0.006
  result = unit(cross(ground.spot(x, z + d) - ground.spot(x, z - d),
    ground.spot(x + d, z) - ground.spot(x - d, z)))

proc over(ground: Ground; x, z, up: float64): V = ground.spot(x, z) + ground.normal(x, z) * up

proc onShell(x, z: float64; up = 0.0): V = over(Ground.Dome, x, z, up)

proc roundShell(degrees, away: float64; up = 0.0): V =
  let turn = radians(degrees)
  result = onShell(sin(turn) * away, cos(turn) * away, up)

proc overBrim(degrees, away, up: float64): V =
  ## What goes beyond the brim hangs down.
  let last = Brim - 0.07
  let rest = max(0, away - last)
  let turn = radians(degrees)
  var (aside, down) = (0.0, 0.0)
  for i in 0..<8:
    let steep = 0.38 + min(0.95, (float64(i) + 0.5) / 8 * rest * 7)
    aside += cos(steep) * rest / 8
    down -= sin(steep) * rest / 8
  result = roundShell(degrees, min(away, last), up) + [sin(turn) * aside, down, cos(turn) * aside]

proc standingOnShell(x, z, up: float64; degrees = 0.0; upright = 0.6): Frame =
  let way = normal(Ground.Dome, x, z) * (1 - upright) + [0.0, upright, 0.0]
  result = standing(onShell(x, z, up), unit(way)) * turnBy(0, radians(degrees), 0)

# -----------------------------------------------------------------------------
# Pads: scutes, moss and stones that follow what they lie on

proc even(x, z: float64): float64 = 0.0

proc spot(top: PadTop; i: int; share: float64): V =
  let p = top.rim[(i + top.rim.len) mod top.rim.len]
  let (x, z) = (mix(p[0], top.middle[0], share), mix(p[1], top.middle[1], share))
  result = over(top.ground, x, z, top.high + top.rise.at(share) + top.bump(x, z))

func cornersOf(outline: Loop; round: float64): Rim =
  let own = if area(outline) < 0: backwards(outline) else: outline
  if round > 0: result = rounded(own, round, false, 0.5)
  else:
    result = @[]
    for i in 0..<own.len:
      let (a, b) = (own[(i + own.len - 1) mod own.len], own[(i + 1) mod own.len])
      let (x, z) = (b[0] - a[0], b[1] - a[1])
      let long = size(x, z)
      result.add RimPoint(p: own[i], n: [z / long, -x / long])

func finer(rim: Rim; step: float64): Rim =
  result = @[]
  for i in 0..<rim.len:
    let (a, b) = (rim[i], rim[(i + 1) mod rim.len])
    let n = max(1, many(size(b.p[0] - a.p[0], b.p[1] - a.p[1]) / step))
    for k in 0..<n:
      let t = float64(k) / float64(n)
      let (x, z) = (mix(a.n[0], b.n[0], t), mix(a.n[1], b.n[1], t))
      let long = size(x, z)
      result.add RimPoint(p: [mix(a.p[0], b.p[0], t), mix(a.p[1], b.p[1], t)],
        n: [x / long, z / long])

proc pad(m: var Mesh; outline: Loop; high, bevel: float64; rows: seq[float64]; rise = level(0);
    bump: Bump = even; low = -0.02; steps = 2; round = 0.05; gap = 0.0; fine = 0.1;
    ground = Ground.Dome; middle = Nowhere) =
  ## `high` over the ground. `gap` is left free inside the outline, `rows` are the
  ## shares of the way from the rim to the middle that get corners.
  let rim = finer(cornersOf(outline, round), fine)
  let n = rim.len
  var foot: Loop = @[]
  var top = PadTop(ground: ground, rim: @[], middle: middle, high: high, rise: rise, bump: bump)
  for e in rim:
    foot.add [e.p[0] - e.n[0] * gap, e.p[1] - e.n[1] * gap]
    let last = foot[foot.len - 1]
    top.rim.add [last[0] - e.n[0] * bevel, last[1] - e.n[1] * bevel]
  if middle == Nowhere:
    var (x, z) = (0.0, 0.0)
    for p in top.rim:
      x += p[0]
      z += p[1]
    top.middle = [x / float64(n), z / float64(n)]
  var reach: seq[float64] = @[]
  for p in top.rim: reach.add size(p[0] - top.middle[0], p[1] - top.middle[1])
  var least = Inf
  for r in reach: least = min(least, r)
  least = max(least, 0.03)
  var (outs, ups): (seq[V], seq[V]) = (@[], @[])
  for i in 0..<n:
    let (p, e) = (foot[i], rim[i].n)
    outs.add unit(ground.spot(p[0] + e[0] * 0.01, p[1] + e[1] * 0.01) - ground.spot(p[0], p[1]))
    ups.add ground.normal(p[0], p[1])
  let first = m.corners.len
  for row in -1..steps:
    let turn = float64(max(0, row)) / float64(steps) * PI * 0.5
    let (s, c) = (sin(turn), cos(turn))
    for i in 0..<n:
      let e = rim[i].n
      let inwards = bevel * (1 - c)
      let (x, z) = (foot[i][0] - e[0] * inwards, foot[i][1] - e[1] * inwards)
      let up = if row < 0: low
        else: high + bump(top.rim[i][0], top.rim[i][1]) - bevel * (1 - s)
      m.add Corner(p: over(ground, x, z, up), n: unit(outs[i] * c + ups[i] * s),
        h: up - high - bevel, climb: (if row > 0: unit(ups[i] * c - outs[i] * s) else: ups[i]),
        u: x, v: z, open: (if row < 0: 0.3 elif row == 0: 0.8 else: 1.0),
        edge: (if steps <= 2 and round > 0: sin(turn * 2) else: 0.0))
  for share in rows:
    for i in 0..<n:
      let inwards = top.spot(i, min(1, share + 0.02)) - top.spot(i, max(0, share - 0.02))
      let along = top.spot(i + 1, min(share, 0.96)) - top.spot(i - 1, min(share, 0.96))
      let normal = unit(cross(inwards, along))
      m.add Corner(p: top.spot(i, share), n: (if dot(normal, ups[i]) < 0: -normal else: normal),
        h: share * least, climb: unit(inwards) * min(1, least / max(reach[i], 1e-4)),
        u: mix(top.rim[i][0], top.middle[0], share), v: mix(top.rim[i][1], top.middle[1], share))
  m.join first, n, steps + 2 + rows.len, wrap = true, flip = true

func domed(t: float64): float64 = 1 - (1 - t) * (1 - t)

proc mossRise(t: float64; k: Kept): float64 = k.numbers[0] * domed(t)

# -----------------------------------------------------------------------------
# The body under the shell

let NeckLine = alongLimb(@[[0.0, 0.6, 0.4], [0.0, 0.63, 0.9], [0.0, 0.88, 1.12], [0.0, 1.7, 1.14]],
  0.16)

proc neckHatch(p: V; k: Kept): float64 = NeckLine.at(p)

proc wrinkles(p: V; k: Kept): float64 =
  let along = NeckLine.at(p)
  result = -0.02 * abs(sin(along * PI / 0.105)) * smooth(0.2, 0.34, along) *
    (1 - smooth(0.96, 1.06, along))

proc foldHatch(p: V; k: Kept): float64 = arctan2(p[0], 0.62 - p[1]) * 0.24

proc headAndNeck(c: var Clay) =
  let s = HeadSize
  c.part HeadLook, field(neckHatch), field(wrinkles), pen = 0.5
  c.egg Head, onHead(0, 1.4, 1.2), [0.4, 0.35, 0.4] * s
  c.egg Head, onHead(0, 1.26, 1.46), [0.28, 0.19, 0.24] * s, k = 0.14
  for e in [1.0, -1.0]:
    c.ball Head, onHead(0.235 * e, 1.24, 1.3), 0.17 * s, k = 0.12
    c.egg Head, onHead(0.185 * e, 1.44, 1.47), [0.13, 0.13, 0.12] * s, k = 0.05
  c.egg Head, onHead(0, 1.265, 1.655), [0.1, 0.1, 0.07] * s, k = 0.07
  c.egg Head, onHead(0, 1.085, 1.37), [0.24, 0.12, 0.25] * s, k = 0.06
  c.limb Neck, [0.0, 1.2, 1.12], [0.0, 0.9, 1.12], 0.2, 0.18
  c.limb Chest, [0.0, 0.9, 1.12], [0.0, 0.66, 0.92], 0.18, 0.19, k = 0.12
  c.limb Waist, [0.0, 0.65, 0.92], [0.0, 0.62, 0.36], 0.19, 0.2, k = 0.1
  c.part FoldLook, field(foldHatch), pen = 0.3, res = Fine * 2
  c.ring Waist, [0.0, 0.635, 0.71], 0.2, 0.075, tall = 1.2, rot = [90.0, 0, 0]

proc leg(c: var Clay; thigh: Bone; x, z, ahead: float64) =
  let (shin, foot, toe) = (thigh + 1, thigh + 2, thigh + 3)
  c.part LegLook, towards(Up), res = Fine * 1.5
  c.limb thigh, [x * 0.88, 0.68, z - 0.05 * ahead], [x, Knee, z], 0.17, 0.165
  c.limb shin, [x, Knee, z], [x, 0.17, z], 0.165, 0.205, k = 0.05
  c.can foot, [x, 0.09, z + 0.02], 0.09, 0.25, 0.21, 0.06, k = 0.06
  c.egg toe, [x, 0.075, z + 0.15], [0.2, 0.075, 0.12], k = 0.05
  c.slab foot, [x, -0.12, z], [0.5, 0.125, 0.6], 0.01, k = 0.02, melt = Cuts

proc tail(m: var Mesh; c: Clay) =
  let root: V = [0.0, 0.575, -0.84]
  let since = mark(m)
  m.look = TailLook
  lathe m, @[[0.165, 0.0], [0.135, 0.15], [0.108, 0.32], [0.08, 0.5], [0.05, 0.63], [0.022, 0.69],
    [0.001, 0.7]], 28, on = standing(root, [0.0, -0.2, -1.0])
  for i in since.corners..<m.corners.len:
    let far = root[2] - m.corners[i].p[2]
    let (a, b) = (smooth(0.12, 0.3, far), smooth(0.34, 0.52, far))
    m.corners[i].grip = grip([c.at(Hips), c.at(Tail0), c.at(Tail1)], [1 - a, a * (1 - b), a * b])

proc nails(m: var Mesh; toe: int; x, z: float64) =
  m.heldBy toe:
    m.look = NailLook
    for degrees in [-54.0, 0.0, 54.0]:
      let turn = radians(degrees)
      ball m, [0.0, 0.0, 0.0], [0.07, 0.062, 0.1], 21,
        on = frame([x + sin(turn) * 0.2, 0.068, z + 0.08 + cos(turn) * 0.19], [24.0, degrees, 0])

# -----------------------------------------------------------------------------
# On the head

proc curling(t: float64; k: Kept): V =
  bezier(k.points, t) + [0.0, k.numbers[0] * t * t * t * t * t, 0.0]

proc moustacheWidth(t: float64; k: Kept): float64 =
  (0.42 + 0.58 * smooth(0, 0.3, t)) * pow(max(0, 1 - pow(t, 1.9)), 0.95)

proc whiskers(m: var Mesh; all: openArray[Whisker]; side: float64; width: Curve; nv: int;
    hang: Hang) =
  for i in 0..<all.len:
    let l = all[i]
    var points: seq[V] = @[]
    for p in l.path: points.add onHead(p[0] * side, p[1], p[2])
    let up = points[0] - onHead(0, 1.24, 1.2)
    lock m, trail(curling, @[l.curl], points), l.wide * HeadSize, up, width, nu = 16, nv = nv,
      pen = 0.36 + 0.04 * float64(i), hang = hang

proc face(m: var Mesh; c: Clay; tash, brow: Bone; side: float64) =
  m.look = MoustacheLook
  whiskers m, Moustache, side, curve(moustacheWidth), 32,
    hang(@[c.at(Head), c.at(tash), c.at(tash + 1), c.at(tash + 2)],
      @[(0.04, 0.22), (0.3, 0.55), (0.6, 0.85)])
  m.look = BrowLook
  whiskers m, Brow, side, hairLike(), 22, hang(@[c.at(brow)])

proc earHorn(m: var Mesh) =
  let on = (frame(onHead(-0.36, 1.4, 1.1)) * standing([0.0, 0.0, 0.0], [-0.8, 0.42, 0.42]))
    .scaled([HeadSize, HeadSize, HeadSize])
  m.look = EarHornLook
  lathe m, @[[0.022, -0.02], [0.026, 0.06], [0.04, 0.17], [0.075, 0.27], [0.13, 0.335],
    [0.142, 0.345], [0.136, 0.352], [0.12, 0.34], [0.07, 0.285], [0.035, 0.2], [0.001, 0.16]], 34,
    on = on
  band m, ovalTrack(0.034), 0.012, 0.016, 24, 10, on = on * frame([0.0, 0.13, 0.0])

proc daisy(m: var Mesh; at, up: V; size: float64) =
  let on = standing(at, up)
  m.press 0.3:
    m.look = PetalLook
    for i in 0..<9:
      let turn = float64(i) / 9 * Tau
      let (x, z) = (sin(turn) * size, cos(turn) * size)
      lock m, bezier(on * [x * 0.1, 0.0, z * 0.1], on * [x * 0.45, size * 0.2, z * 0.45],
        on * [x * 0.8, size * 0.24, z * 0.8], on * [x, size * 0.12, z]), size * 0.3, up,
        petalLike(), thick = 0.22, nu = 8, nv = 10, root = 0.8
  m.look = HeartLook
  lathe m, scaled([[0.3, 0.0], [0.32, 0.14], [0.2, 0.27], [0.001 / size, 0.3]], size), 24, on = on

proc headBump(x, z: float64): float64 = 0.006 * sin(x * 19) * cos(z * 17)

proc mossOnHead(m: var Mesh) =
  m.look = MossLook
  pad m, smoothLoop(MossOnHead, 72), 0.055, 0.038, @[0.2, 0.5, 0.8, 1.0], curve(mossRise, @[0.03]),
    headBump, low = -0.04, steps = 5, round = 0, fine = 1, ground = Ground.Crown
  let normal = normal(Ground.Crown, -0.11, -0.1)
  daisy m, over(Ground.Crown, -0.11, -0.1, 0.075), unit(normal + [0.0, 0.2, -0.45]), 0.12

# -----------------------------------------------------------------------------
# The shell

func arc(start, stop, away: float64): Loop =
  let n = many(abs(stop - start) / 7)
  result = @[]
  for i in 0..n:
    let turn = radians(mix(start, stop, float64(i) / float64(n)))
    result.add [sin(turn) * away, cos(turn) * away]

func mirrored(p: Spot): Spot = [-p[0], p[1]]

func mirrored(l: Loop): Loop =
  result = @[]
  for p in l: result.add mirrored(p)

func whole(half: openArray[Spot]): Loop =
  ## With the other side as its mirror image.
  result = @[]
  for p in half: result.add p
  for i in countdown(half.len - 1, 0): result.add mirrored(half[i])

func joined(a: Loop; more: openArray[Spot]): Loop =
  result = a
  for p in more: result.add p

proc grooves(m: var Mesh) =
  const Across = 73
  let since = mark(m)
  m.look = GrooveLook
  let rows = [0.3, 0.55, 0.75, 0.9, 1.05, 1.2, Brim]
  for away in rows:
    for i in 0..<Across:
      let degrees = float64(i) / float64(Across - 1) * 360
      let (s, c) = (sin(radians(degrees)), cos(radians(degrees)))
      m.add Corner(p: roundShell(degrees, away), h: away, climb: [s, 0.0, c], u: s * away,
        v: c * away)
  m.join since.corners, Across, rows.len, flip = true
  m.relax since

proc scuteRise(t: float64; k: Kept): float64 =
  0.016 * smooth(0.13, 0.18, t) + 0.045 * domed(t)

proc edgeRise(t: float64; k: Kept): float64 = 0.012 * smooth(0.4, 0.47, t) + 0.016 * t

proc scutes(m: var Mesh) =
  let c = ScuteCorners
  var all = @[joined(arc(17, -17, ScutesEnd), [mirrored(c[0]), c[0]]), whole([c[0], c[1], c[2]]),
    whole([c[2], c[3], c[4]]), whole([c[4], c[5], c[6]]),
    joined(arc(197, 163, ScutesEnd), [c[6], mirrored(c[6])])]
  let sides = [joined(arc(17, 58, ScutesEnd), [c[1], c[0]]),
    joined(arc(58, 93, ScutesEnd), [c[3], c[2], c[1]]),
    joined(arc(93, 127, ScutesEnd), [c[5], c[4], c[3]]),
    joined(arc(127, 163, ScutesEnd), [c[6], c[5]])]
  for l in sides: all.add l
  for l in sides: all.add mirrored(l)
  for i in 0..<all.len:
    m.look = look(Plate, FirstScute + i)
    pad m, all[i], 0.055, 0.022, @[0.08, 0.13, 0.18, 0.36, 0.66, 1.0], curve(scuteRise),
      round = 0.07, gap = 0.02, fine = 0.09
  for i in 0..<18:
    let start = float64(i) / 18 * 360 - 10
    let stop = start + 20
    m.look = look(Plate, FirstEdge + i)
    pad m, joined(arc(start, stop, Brim - 0.005), arc(stop, start, ScutesEnd)), 0.045, 0.022,
      @[0.4, 0.47, 1.0], curve(edgeRise), round = 0.05, gap = 0.02, fine = 0.11

proc underside(m: var Mesh) =
  const Across = 73
  let since = mark(m)
  m.look = UnderLook
  let rows = [0.0, 0.12, 0.28, 0.45, 0.75, 1.0]
  for inwards in rows:
    for i in 0..<Across:
      let degrees = float64(i) / float64(Across - 1) * 360
      let p = roundShell(degrees, Brim, -0.03)
      m.add Corner(p: [p[0] * (1 - inwards), mix(p[1], 0.72, smooth(0.05, 0.4, inwards)),
        mix(p[2], Back, inwards)], h: inwards,
        climb: [sin(radians(degrees)), 0.0, cos(radians(degrees))],
        open: mix(0.7, 0.3, smooth(0, 0.3, inwards)))
  m.join since.corners, Across, rows.len, flip = true
  m.relax since

proc belly(m: var Mesh) =
  var outline: Loop = @[]
  for p in HalfBelly: outline.add p
  for i in countdown(HalfBelly.len - 2, 1): outline.add mirrored(HalfBelly[i])
  m.look = BellyLook
  plate m, @[smoothLoop(outline, 96)], 0.07, 0.05, steps = 4, grain = 90,
    on = looking([0.0, 0.475, 0.0], [0.0, -1.0, 0.0], [0.0, 0.0, 1.0])
  for s in [1.0, -1.0]: ball m, [0.82 * s, 0.57, Back], [0.15, 0.13, 0.25], 28

proc staples(m: var Mesh) =
  ## They hold a crack together.
  m.look = StapleLook
  for (x, z, degrees) in [(-0.56, -0.6, 30.0), (-0.66, -0.68, 38.0), (-0.75, -0.77, 24.0)]:
    let (a, b) = (cos(radians(degrees)) * 0.06, -sin(radians(degrees)) * 0.06)
    tube m, @[onShell(x - a, z - b, 0.05), onShell(x - a * 0.9, z - b * 0.9, 0.125),
      onShell(x + a * 0.9, z + b * 0.9, 0.125), onShell(x + a, z + b, 0.05)], 0.014, 8, 10

proc shell(m: var Mesh) =
  m.grooves
  m.scutes
  var brim: seq[V] = @[]
  for i in 0..<48: brim.add roundShell(float64(i) / 48 * 360, Brim, -0.012)
  m.look = RimLook
  tube m, brim, 0.045, 14, 100, closed = true
  m.underside
  m.belly
  m.staples

# -----------------------------------------------------------------------------
# The garden

let PondAt = onShell(-0.29, 0.1, 0.16)

proc pondDip(x, z: float64): float64 =
  ## The lawn is level round the pond and sinks under it.
  let p = onShell(x, z, LawnHigh)
  let away = size(p[0] - PondAt[0], p[2] - PondAt[2])
  result = 0
  if away <= 0.5:
    result = (PondAt[1] - p[1]) / normal(Ground.Dome, x, z)[1] * smooth(0.48, 0.32, away) -
      0.05 * smooth(0.28, 0.22, away)

proc lawnBump(x, z: float64): float64 =
  0.012 * sin(x * 9 + 1) * cos(z * 8 - 0.6) + pondDip(x, z)

proc lawn(m: var Mesh) =
  m.look = LawnLook
  pad m, smoothLoop(LawnRim, 170), LawnHigh - 0.01, 0.06,
    @[0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.72, 0.86, 1.0], bump = lawnBump, low = 0, steps = 5,
    round = 0, fine = 1, middle = [0.0, -0.04]
  m.look = CushionLook
  for c in Cushions:
    var outline: Loop = @[]
    for i in 0..<28:
      let turn = float64(i) / 28 * Tau
      let r = c.size * (1 + 0.16 * sin(turn * 3 + c.lot) + 0.08 * sin(turn * 5 + c.lot * 2))
      outline.add [c.x + r * cos(turn), c.z + r * sin(turn)]
    pad m, outline, 0.125, c.size * 0.5, @[1.0], curve(mossRise, @[0.02]), low = 0.02, steps = 4,
      round = 0, fine = 1
  m.look = PathLook
  for c in PathStones:
    var outline: Loop = @[]
    for i in 0..<7:
      let turn = float64(i) / 7 * Tau
      let r = c.size * (0.92 + 0.16 * sin(turn * 3 + c.lot * 1.9))
      outline.add [c.x + r * cos(turn + c.lot) * 1.12, c.z + r * sin(turn + c.lot)]
    pad m, outline, 0.18, 0.016, @[1.0], bump = lawnBump, low = 0.12, round = 0.035, fine = 0.2

proc pond(m: var Mesh) =
  m.look = WaterLook
  lathe m, @[[0.28, 0.0], [0.156, 5e-4], [0.078, 8e-4], [0.001, 0.001]], 48, on = frame(PondAt)
  var chance = dice(8)
  m.press 0.3:
    m.look = RockLook
    for i in 0..<10:
      let turn = (float64(i) + (chance.roll() - 0.5) * 0.4) / 10 * Tau
      let long = 0.8 + 0.55 * chance.roll()
      let high = 0.05 + 0.012 * chance.roll()
      let nod = (chance.roll() - 0.5) * 16
      let tilt = (chance.roll() - 0.5) * 20
      ball m, [0.0, 0.0, 0.0], [0.09 * long, high, 0.062], 17,
        on = frame(PondAt + [sin(turn) * 0.295, 0.004, cos(turn) * 0.295],
          [nod, turn * 180 / PI, tilt])

proc lilyPad(m: var Mesh; at: V; r, turn: float64) =
  var outline: Loop = @[]
  for i in 0..<26:
    let round = (float64(i) + 0.5) / 26 * (Tau - 0.7) + 0.35 + turn
    outline.add [r * cos(round), r * sin(round)]
  outline.add [0.0, 0.0]
  m.look = PadLook
  plate m, @[outline], 0.007, 0.006, 0.008, on = looking(at, Up, [0.0, 0.0, 1.0])

proc lily(m: var Mesh) =
  let water = PondAt + [0.0, 0.012, 0.0]
  lilyPad m, water + [-0.09, 0.0, 0.03], 0.09, 0.6
  lilyPad m, water + [0.03, 0.0, -0.12], 0.065, 3.4
  let at = water + [-0.09, 0.004, -0.03]
  m.look = PetalLook
  for (n, long, high, wide, first) in [(7, 0.105, 0.035, 0.04, 0.0), (5, 0.068, 0.075, 0.034, 0.5)]:
    for i in 0..<n:
      let turn = (float64(i) + first) / float64(n) * Tau
      let way: V = [sin(turn), 0.0, cos(turn)]
      lock m, bezier(at + way * 0.012, at + way * (long * 0.45) + Up * (high * 0.35),
        at + way * (long * 0.85) + Up * (high * 0.7), at + way * long + Up * (high * 1.25)), wide,
        Up, leafLike(), thick = 0.24, nu = 8, nv = 10, root = 0.8
  m.look = HeartLook
  ball m, at + [0.0, 0.026, 0.0], [0.026, 0.02, 0.026], 20

proc mushroom(m: var Mesh; s: Mushroom) =
  let on = standingOnShell(s.x, s.z, 0.12, s.turn, s.upright)
  let (r, high) = (s.wide, s.high)
  func onStem(line: openArray[Spot]; r, high: float64): seq[Spot] =
    result = @[]
    for p in line: result.add [p[0] * r, high + p[1] * r]
  m.look = StemLook
  lathe m, @[[r * 0.56, 0.0], [r * 0.44, high * 0.2], [r * 0.36, high * 0.6],
    [r * 0.38, high + r * 0.1]], 28, up = true, floor = -0.12, on = on
  m.look = GillsLook
  lathe m, onStem([[0.34, 0.1], [0.62, 0.0], [0.9, -0.03], [0.95, 0.0]], r, high), 40, up = true,
    on = on
  m.look = CapLook
  lathe m, onStem([[0.94, -0.012], [1.0, 0.01], [1.015, 0.08], [0.97, 0.24], [0.8, 0.46],
    [0.52, 0.62], [0.2, 0.69], [0.001, 0.695]], r, high), 42, on = on
  m.press 0.25:
    m.look = SpotLook
    for spot in s.spots:
      let (turn, out0, size) = (radians(spot[0]), spot[1], spot[2] * r)
      let cube = out0 * out0 * out0
      let steep = 0.26 * out0 + 1.68 * cube
      let y = high + r * (0.695 - 0.13 * out0 * out0 - 0.42 * cube * out0)
      lathe m, @[[size, -0.012], [size * 0.96, 0.006], [size * 0.6, 0.016], [0.001, 0.02]], 18,
        on = on * standing([sin(turn) * r * out0, y, cos(turn) * r * out0],
          [sin(turn) * steep, 1.0, cos(turn) * steep])

proc mushrooms(m: var Mesh) =
  mushroom m, Mushroom(x: -0.42, z: -0.42, wide: 0.27, high: 0.21, turn: 0, upright: 0.75,
    spots: @[[200.0, 0.4, 0.21], [320.0, 0.5, 0.16], [80.0, 0.45, 0.18], [260.0, 0.78, 0.13],
      [150.0, 0.8, 0.14], [20.0, 0.75, 0.13]])
  mushroom m, Mushroom(x: -0.65, z: -0.18, wide: 0.165, high: 0.13, turn: 40, upright: 0.4,
    spots: @[[180.0, 0.35, 0.24], [300.0, 0.6, 0.18], [60.0, 0.55, 0.2]])
  mushroom m, Mushroom(x: -0.2, z: -0.6, wide: 0.13, high: 0.1, turn: 80, upright: 0.4,
    spots: @[[180.0, 0.3, 0.26], [320.0, 0.6, 0.2], [90.0, 0.6, 0.2]])

# -----------------------------------------------------------------------------
# The tree

let
  TrunkLine = spline(@[[0.41, 1.24, -0.52], [0.5, 1.46, -0.58], [0.47, 1.66, -0.62],
    [0.32, 1.86, -0.58], [0.25, 2.04, -0.48], [0.29, 2.22, -0.38]], TrunkSteps)
  TreeTop = TrunkLine[TrunkSteps]
  ForkAt = TreeTop + [-0.01, 0.16, 0.03]

proc onTrunk(share: float64): V =
  let along = within(share) * float64(TrunkSteps)
  let i = min(TrunkSteps - 1, int(floor(along)))
  result = mix(TrunkLine[i], TrunkLine[i + 1], along - float64(i))

func treeGrip(c: Clay; share: float64): Grip =
  let along = within(share) * 5 - 0.5
  let i = floor(along)
  let t = smooth(0, 1, along - i)
  result = grip([c.at(Tree0) + int(within(i, 0, 4)), c.at(Tree0) + int(within(i + 1, 0, 4))],
    [1 - t, t])

template hold(m: var Mesh; by: Grip; body: untyped) =
  ## What `body` adds to `m` hangs from these bones.
  let since = mark(m)
  body
  m.regrip since, by

proc trunkWidth(t: float64; k: Kept): float64 =
  func knot(t, at: float64): float64 =
    let far = (t - at) / 0.05
    exp(-(far * far))
  result = mix(0.11, 0.058, pow(t, 0.7)) + 0.055 * pow(1 - t, 7) + 0.014 * knot(t, 0.36) +
    0.012 * knot(t, 0.66)

proc trunk(m: var Mesh; c: Clay) =
  var long = 0.0
  for i in 0..<TrunkSteps: long += size(TrunkLine[i + 1] - TrunkLine[i])
  let since = mark(m)
  m.look = TrunkLook
  tube m, TrunkLine, curve(trunkWidth), 20, 50
  for i in since.corners..<m.corners.len: m.corners[i].grip = c.treeGrip(m.corners[i].u / long)

proc roots(m: var Mesh) =
  let (x, z) = (0.4, -0.34)
  m.look = TrunkLook
  for (degrees, long, r) in [(20.0, 0.26, 0.05), (95.0, 0.3, 0.055), (165.0, 0.26, 0.05),
      (235.0, 0.3, 0.06), (300.0, 0.22, 0.045)]:
    let (s, c) = (sin(radians(degrees)), cos(radians(degrees)))
    tube m, @[onShell(x + s * 0.03, z + c * 0.03, 0.25), onShell(x + s * 0.12, z + c * 0.12, 0.2),
      onShell(x + s * long * 0.7 + c * 0.05, z + c * long * 0.7 - s * 0.05, 0.168),
      onShell(x + s * long * 1.15, z + c * long * 1.15, 0.1)], taper(r, r * 0.3), 10, 13

proc branch(m: var Mesh; b: Branch) =
  let root = onTrunk(b.along)
  m.look = TrunkLook
  tube m, @[root, mix(root, b.tip, 0.5) + [0.0, -0.03, 0.0], b.tip], taper(0.05, 0.028), 11, 12
  m.look = BushLook
  ball m, b.tip, [b.wide * 0.66, b.wide * 0.5, b.wide * 0.66], 22
  func at(b: Branch; way: V; r, out0, up: float64): V =
    b.tip + [way[0] * r * out0, way[1] * r * out0 * 0.78 + up * r, way[2] * r * out0]
  m.press 0.32:
    m.look = LeafLook
    let ways = spread(b.leaves, -0.55)
    for i in 0..<ways.len:
      let way = ways[i]
      let r = b.wide * (1 + 0.1 * sin(float64(i) * 2.4))
      let droop = 0.12 + 0.3 * (1 - abs(way[1]))
      lock m, bezier(b.at(way, r, 0.25, 0.1), b.at(way, r, 0.65, 0.2), b.at(way, r, 1.02, 0.12),
        b.at(way, r, 1.26, 0.06 - droop)), b.leafWide, way * 0.9 + [0.0, 0.5, 0.0], stalkedLeaf(),
        thick = 0.15, nu = 6, nv = 19, root = 0.5, fold = 0.2, twist = 14 * sin(float64(i) * 1.7)

proc stump(m: var Mesh) =
  let on = standing(onTrunk(Cleft), [0.5, 0.35, -1.0])
  m.look = TrunkLook
  lathe m, @[[0.055, 0.02], [0.05, 0.12], [0.048, 0.135]], 22, up = true, on = on
  m.look = CutLook
  lathe m, @[[0.048, 0.135], [0.033, 0.138], [0.001, 0.138]], 22, on = on

proc fork(m: var Mesh) =
  ## Twigs tied to the top that hold the acorn.
  func at(x, z, away, up: float64): V = ForkAt + [x * away, up - z * away * 0.25, z * away]
  m.look = TwigLook
  for i in 0..<7:
    let turn = (float64(i) + 0.3) / 7 * Tau
    let (x, z) = (sin(turn), cos(turn))
    tube m, @[TreeTop + [x * 0.034, -0.12, z * 0.034], TreeTop + [x * 0.05, 0.02, z * 0.05],
      at(x, z, 0.15, -0.02), at(x, z, 0.205, 0.09),
      at(x, z, 0.18 + float64(i mod 2) * 0.02, 0.2 + float64(i mod 3) * 0.03)], taper(0.03, 0.015),
      9, 24
  m.look = CordLook
  for y in [-0.07, -0.03]:
    var loop: seq[V] = @[]
    for i in 0..<10:
      let turn = float64(i) / 10 * Tau
      loop.add TreeTop + [sin(turn) * 0.078, y + 0.01 * sin(turn * 2), cos(turn) * 0.078]
    rope m, loop, 0.02, steps = 36, n = 12, closed = true

proc tree(m: var Mesh; c: Clay) =
  m.trunk c
  m.heldBy c.at(Shell): m.roots
  for b in Branches:
    m.hold c.treeGrip(b.along): m.branch b
  m.hold c.treeGrip(Cleft): m.stump
  m.hold c.treeGrip(1): m.fork
  m.heldBy c.at(Acorn):
    acorn m, frame(ForkAt + [0.0, 0.07, 0.0], [62.0, 24, 0]) * frame([0.0, 0.02, 0.0]), 0.15

# -----------------------------------------------------------------------------
# Who and what lives in the garden

let NestAt = onShell(-0.42, 0.42, 0.14)

proc nest(m: var Mesh) =
  m.look = NestLook
  let rings = [(0.15, 0.02), (0.175, 0.05), (0.165, 0.07), (0.14, 0.095)]
  for i in 0..<rings.len:
    let (r, y) = rings[i]
    let lot = float64(i) * 1.7
    var ring: seq[V] = @[]
    for k in 0..<12:
      let turn = float64(k) / 12 * Tau
      ring.add NestAt + [sin(turn) * r * (1 + 0.05 * sin(turn * 3 + lot)),
        y + 0.014 * sin(turn * 2 + lot), cos(turn) * r * (1 + 0.05 * cos(turn * 2 + lot))]
    rope m, ring, 0.036, turns = 3, steps = 40, n = 9, closed = true
  m.look = HollowLook
  lathe m, @[[0.15, 0.05], [0.07, 0.035], [0.001, 0.03]], 24, on = frame(NestAt)

proc bird(m: var Mesh) =
  let on = frame(NestAt + [0.0, 0.12, 0.0], [0.0, 152, 0])
  m.look = BirdLook
  ball m, [0.0, 0.0, 0.0], [0.1, 0.1, 0.115], 28, on = on
  m.look = BirdHeadLook
  ball m, [0.0, 0.0, 0.0], 0.088, 28, [0.0, 0.0, 1.0], on * frame([0.0, 0.12, 0.035])
  m.look = BeakLook
  lathe m, @[[0.032, 0.0], [0.022, 0.035], [0.001, 0.074]], 16,
    on = on * frame([0.0, 0.112, 0.112]) * standing([0.0, 0.0, 0.0], [0.0, -0.1, 1.0])
  m.look = BirdLook
  for s in [-1.0, 0.0, 1.0]:
    lock m, bezier(on * [0.01 * s, 0.02, -0.08], on * [0.02 * s, 0.06, -0.15],
      on * [0.04 * s, 0.1, -0.21], on * [0.06 * s, 0.16, -0.26]), 0.032, Up, featherLike(),
      thick = 0.3, nu = 8, nv = 12
  for i in 0..<3:
    let back = float64(i)
    lock m, bezier(on * [0.0, 0.19, 0.04], on * [0.0, 0.23, 0.03 - back * 0.014],
      on * [0.0, 0.26, -back * 0.024], on * [0.0, 0.27, -0.04 - back * 0.024]), 0.016,
      [1.0, 0.0, 0.0], spikeLike(), nu = 6, nv = 8

proc bench(m: var Mesh) =
  ## With a pair of glasses left on it.
  let on = standingOnShell(0.05, 0.1, LawnHigh, 78, 0.95)
  proc board(m: var Mesh; on: Frame; at, half: V; nod = 0.0) =
    plate m, box(half[0], half[1]), half[2], 0.007, grain = 90, on = on * frame(at, [nod, 0.0, 0.0])
  m.look = BenchLook
  board m, on, [0.0, 0.1, -0.034], [0.17, 0.034, 0.012], -90
  board m, on, [0.0, 0.1, 0.044], [0.17, 0.034, 0.012], -90
  board m, on, [0.0, 0.172, -0.09], [0.17, 0.03, 0.011], -12
  board m, on, [0.0, 0.244, -0.105], [0.17, 0.03, 0.011], -12
  for s in [-1.0, 1.0]:
    board m, on, [0.13 * s, 0.05, 0.035], [0.014, 0.055, 0.018]
    board m, on, [0.13 * s, 0.12, -0.08], [0.014, 0.14, 0.013], -6
  m.look = GlassesLook
  for s in [-1.0, 1.0]:
    band m, ovalTrack(0.032), 0.006, 0.006, 28, 8,
      on = on * frame([0.035 + 0.04 * s, 0.12, 0.016], [6.0, 0, 0])
    tube m, @[on * [0.035 + 0.072 * s, 0.12, 0.016], on * [0.035 + 0.074 * s, 0.123, -0.03],
      on * [0.035 + 0.055 * s, 0.118, -0.06]], 0.005, 8, 10

proc bud(m: var Mesh) =
  const Size = 1.3
  let root = onShell(-0.02, -0.44, 0.13)
  let top = root + [0.03, 0.27, -0.02]
  m.look = StalkLook
  tube m, @[root, root + [-0.02, 0.1, 0.01], root + [0.0, 0.2, 0.0], top], taper(0.026, 0.02),
    12, 16
  m.look = LeafLook
  for s in [1.0, -1.0]:
    lock m, bezier(root + [0.0, 0.03, 0.0], root + [0.08 * s, 0.13, -0.01],
      root + [0.16 * s, 0.13, -0.03], root + [0.24 * s, 0.05, -0.05]), 0.055, Up, leafLike(),
      thick = 0.18, nu = 10, nv = 18, pen = 0.32, fold = 0.25
  m.look = BudLook
  lathe m, scaled([[0.02, -0.01], [0.052, 0.03], [0.07, 0.08], [0.058, 0.14], [0.026, 0.19],
    [0.001, 0.21]], Size), 32, up = true, on = standing(top, [0.1, 1.0, -0.08])
  func at(top, way: V; away, up: float64): V =
    top + [way[0] * away + up * 0.1, up, way[2] * away - up * 0.08] * Size
  m.look = StalkLook
  for i in 0..<5:
    let turn = float64(i) / 5 * Tau
    let way: V = [sin(turn), 0.0, cos(turn)]
    lock m, bezier(at(top, way, 0.015, -0.012), at(top, way, 0.075, 0.015),
      at(top, way, 0.09, 0.075), at(top, way, 0.062, 0.14)), 0.036 * Size, way, leafLike(),
      thick = 0.25, nu = 8, nv = 14, pen = 0.32

proc grass(m: var Mesh) =
  var chance = dice(11)
  m.look = GrassLook
  for (x, z, count) in Tufts:
    for i in 0..<count:
      let turn = chance.roll() * Tau
      let high = 0.09 + 0.08 * chance.roll()
      let root = onShell(x + 0.04 * cos(turn), z + 0.04 * sin(turn), 0.12 + pondDip(x, z))
      let (a, b) = (cos(turn) * high * 0.55, sin(turn) * high * 0.55)
      lock m, bezier(root, root + [a * 0.1, high * 0.5, b * 0.1],
        root + [a * 0.5, high * 0.95, b * 0.5], root + [a, high, b]), 0.018, [a, 0.01, b],
        spikeLike(), thick = 0.35, nu = 6, nv = 8, pen = 0.3

# -----------------------------------------------------------------------------
# What it is decorated with

func sag(t: float64): float64 = StringAway + 0.2 * t * (1 - t)

proc spot(f: Flag; u, v: float64): V =
  let along = f.middle + 0.205 * (1 - 2 * u) * (1 - 0.985 * v)
  result = overBrim(f.first + FlagSpan * along, sag(along) + v * 0.49,
    0.09 - 0.012 * v + 0.012 * sin(v * 5 + (1 - 2 * u) * (1 - v) * 1.6 + f.lot) * v)

proc flags(m: var Mesh; c: Clay) =
  for i in 0..<7:
    let first = FlagsStart + FlagSpan * float64(i)
    m.heldBy c.at(Shell):
      var line: seq[V] = @[]
      for k in 0..8:
        let t = float64(k) / 8
        line.add roundShell(first + FlagSpan * t, sag(t), 0.09)
      m.look = CordLook
      tube m, line, 0.015, 10, 22
    m.heldBy c.at(FlagA0 + i):
      m.press 0.4:
        m.look = FlagLook
        for middle in [0.27, 0.73]:
          cloth m, Flag(first: first, middle: middle, lot: float64(i)), 6, 11, 0.016, along = true,
            corners = true, inside = 0.7

proc spot(t: RosetteTail; u, v: float64): V =
  t.on * [t.side * (0.02 + 0.05 * v) + (0.5 - u) * 0.07,
    -0.04 - 0.16 * v - 0.03 * abs(u * 2 - 1) * v, -0.012 + 0.03 * v + 0.006 * sin(v * 6)]

proc pegsAndRosette(m: var Mesh) =
  m.look = PegLook
  for i in 0..7:
    let degrees = FlagsStart + FlagSpan * float64(i)
    let turn = radians(degrees)
    bolt m, roundShell(degrees, StringAway, 0.075),
      normal(Ground.Dome, sin(turn) * StringAway, cos(turn) * StringAway), 0.048, n = 17
  let (x, z) = (sin(radians(47)) * 0.87, cos(radians(47)) * 0.87)
  let on = looking(onShell(x, z, 0.12), normal(Ground.Dome, x, z))
  m.look = PrizeLook
  for s in [1.0, -1.0]:
    cloth m, RosetteTail(on: on, side: s), 5, 8, 0.012, along = true, corners = true
  plate m, star(14, 0.13, 0.86), 0.012, 0.01, 0.012, back = false, on = on
  m.look = BadgeLook
  plate m, oval(0.078, 32), 0.014, 0.01, back = false, on = on * frame([0.0, 0.0, 0.014])

proc loopWidth(t: float64; k: Kept): float64 =
  (0.26 + 0.74 * smooth(0, 0.62, t)) * pow(max(0, 1 - pow(t, 5)), 0.5)

proc spot(t: BowTail; u, v: float64): V =
  let aside = (0.5 - u) * (0.06 + 0.07 * smooth(0, 0.3, v))
  result = BowAt + [t.side * (0.02 + 0.15 * v) + aside,
    0.07 - 0.29 * v - 0.05 * abs(aside / 0.065) * v, -0.03 - 0.14 * v + 0.02 * sin(v * 6 + t.side)]

proc bow(m: var Mesh; c: Clay) =
  let tail = c.at(Tail1)
  m.look = BowLook
  m.heldBy tail:
    band m, ovalTrack(0.077), 0.014, 0.036, 32, 10, 0.7, on = frame(BowAt, [104.0, 0, 0])
    ball m, BowAt + [0.0, 0.09, -0.01], [0.062, 0.056, 0.05], 24
  for s in [1.0, -1.0]:
    lock m, bezier(BowAt + [0.02 * s, 0.09, -0.015], BowAt + [0.14 * s, 0.16, -0.05],
      BowAt + [0.26 * s, 0.2, -0.07], BowAt + [0.37 * s, 0.19, -0.06]), 0.12, [0.0, 0.35, -1.0],
      curve(loopWidth), thick = 0.4, nu = 14, nv = 34, root = 0.8, pen = 0.4, hang = hang(@[tail])
    let since = mark(m)
    cloth m, BowTail(side: s), 7, 14, 0.014, along = true, corners = true
    for i in since.corners..<m.corners.len:
      let v = m.corners[i].v
      let (a, b) = (smooth(0.1, 0.4, v), smooth(0.5, 0.8, v))
      m.corners[i].grip = grip([tail, c.at(Bow0), c.at(Bow1)], [1 - a, a * (1 - b), a * b])

# -----------------------------------------------------------------------------

proc mossBody*(): Shape =
  var c = initClay(MossShape, Fine, 0.07, 0.07, @[{ThighL..ToeR2}, {Neck, Head}])
  c.headAndNeck
  for (side, thighs) in [(1.0, [ThighL, ThighL2]), (-1.0, [ThighR, ThighR2])]:
    for i in 0..<2: c.leg thighs[i], LegOut * side, LegFronts[i], (if i == 0: 1.0 else: -1.0)
  var m = c.built()
  m.tail c
  for (side, toes) in [(1.0, [ToeL, ToeL2]), (-1.0, [ToeR, ToeR2])]:
    for i in 0..<2: m.nails c.at(toes[i]), LegOut * side, LegFronts[i]
  m.face c, TashL0, BrowL, 1
  m.face c, TashR0, BrowR, -1
  m.heldBy c.at(Horn): m.earHorn
  m.heldBy c.at(Head): m.mossOnHead
  m.heldBy c.at(Shell):
    m.shell
    m.lawn
    m.pond
  m.heldBy c.at(Lily):
    m.press 0.3: m.lily
  m.heldBy c.at(Shrooms): m.mushrooms
  m.tree c
  m.heldBy c.at(Shell): m.nest
  m.heldBy c.at(Bird):
    m.press 0.35: m.bird
  m.heldBy c.at(Shell):
    m.press 0.35: m.bench
  m.heldBy c.at(Bud): m.bud
  m.heldBy c.at(Shell): m.grass
  m.flags c
  m.heldBy c.at(Shell): m.pegsAndRosette
  m.bow c
  for corner in mitems(m.corners): corner.p[2] = corner.p[2] + Ahead
  result = shape(m, c.bonesOf)
