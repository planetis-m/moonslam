## Thump's body: a drum that walks. A skin with stone rims, brass claws and ropes, stone
## arms and legs, felt fists, tassels, a sprout and a bird in its nest.

import ../../../rig/heroes/thump_figure
import ../../../rig/figure
import ".."/[clay, forms, outlines]

type
  Paint {.pure.} = enum
    Hide, Stone, Team, Brass, Leather, Felt, Dark, Green, Bird

  Hoop = object
    ## A ring of stone round the drum: how far out and up its middle is, and half its
    ## size.
    away, high, thick, tall: float64

  Tassel = object
    cord: Ink
    first: Bone
    links: int
    thick: float64
    knotAt: float64            ## a share of the way down
    hasBrush: bool

  Leaf = object
    turn, at, long: float64    ## in radians; a share of the stem

  Layer = object
    ## The two bones that hold the drum at this height.
    high: float64
    bones: array[2, Bone]

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  SkinLook = look(Hide, 1)
  TieLook = look(Team, 2)
  RimLook = look(Stone, 3)
  ShellLook = look(Stone, 4)
  FootRimLook = look(Stone, 5)
  InsideLook = look(Dark, 6)
  ClawLook = look(Brass, 7)
  StapleLook = look(Brass, 8)
  RopeLook = look(Team, 9)
  KnotLook = look(Team, 10)
  TasselLook = look(Team, 11)
  BeadLook = look(Stone, 12)
  GauntletLook = look(Stone, 13)
  FistLook = look(Felt, 14)
  CuffLook = look(Leather, 15)
  LegLook = look(Stone, 16)
  ToesLook = look(Stone, 17)
  NestLook = look(Leather, 18)
  BirdLook = look(Bird, 19)
  LeafLook = look(Green, 20)
  PetalLook = look(Felt, 21)
  FlowerLook = look(Brass, 21)
  CharmLook = look(Brass, 22)
  BeakLook = look(Leather, 23)

  # Where the claws and the staples are, in degrees round the drum. The ropes go
  # from one to the other; in front, where the face is, there are none.
  Claws = [39.0, 70, 110, 145, 180, -145, -110, -70, -39]
  Staples = [54.0, 90, 127.5, 162.5, -162.5, -127.5, -90, -54]
  HandleAt = -145.0

  Around = 120
  SkinHigh = 2.45
  SkinWide = 0.86
  Rim = Hoop(away: 0.985, high: 2.315, thick: 0.085, tall: 0.215)
  FootRim = Hoop(away: 0.82, high: 0.75, thick: 0.08, tall: 0.112)
  RopeThick = 0.046
  Belly: seq[V] = @[[0.725, 0.66, 0], [0.785, 0.84, 0], [0.842, 1.06, 0], [0.88, 1.3, 0],
    [0.892, 1.54, 0], [0.876, 1.78, 0], [0.848, 1.98, 0], [0.828, 2.16, 0]]
  ClawLine: array[8, Spot] = [[0.885, 2.49], [0.9, 2.562], [1.066, 2.562], [1.102, 2.5],
    [1.102, 2.1], [1.118, 1.985], [1.165, 1.975], [1.18, 2.03]]
  StapleLine: array[4, Spot] = [[0.89, 0.68], [0.93, 0.68], [0.984, 0.715], [0.992, 0.785]]
  HandleLine: array[6, V] = [[-8.5, 0.84, 1.235], [-8.0, 0.918, 1.238], [-6.4, 0.932, 1.245],
    [6.4, 0.932, 1.325], [8.0, 0.918, 1.332], [8.5, 0.84, 1.335]]

  Tassels = [
    Tassel(cord: TasselLook, first: EndL0, links: 3, thick: 0.036, knotAt: 0.52, hasBrush: true),
    Tassel(cord: TasselLook, first: EndR0, links: 3, thick: 0.036, knotAt: 0.52),
    Tassel(cord: KnotLook, first: Tail0, links: 4, thick: 0.044, knotAt: 0.62, hasBrush: true)]

  ShoulderHigh = 1.68
  Elbow = -0.52                ## down from the shoulder
  Wrist = Elbow - 0.52
  Palm = Wrist - 0.41
  LegWide = 0.43
  Toes: array[3, V] = [[-0.195, 0.118, 0.39], [0.015, 0.134, 0.44], [0.222, 0.112, 0.378]]
    ## how far aside, how big, how far ahead

  Leaves = [Leaf(turn: 0.6, at: 0.35, long: 0.17), Leaf(turn: 2.9, at: 0.52, long: 0.15),
    Leaf(turn: 4.6, at: 0.12, long: 0.19), Leaf(turn: 5.9, at: 0.06, long: 0.14)]
  FlowerWay: V = [-0.1, 0.8, 0.56]

  ShellLayers = [Layer(high: 0.84, bones: [Hips, Waist]), Layer(high: 1.1, bones: [Waist, Waist]),
    Layer(high: 1.4, bones: [Chest, Chest]), Layer(high: 1.64, bones: [Chest, Chest]),
    Layer(high: 1.98, bones: [Head, Head])]
  RopeLayers = [Layer(high: 0.74, bones: [Hips, Waist]), Layer(high: 1.1, bones: [Waist, Chest]),
    Layer(high: 1.5, bones: [Chest, Chest]), Layer(high: 2.0, bones: [Head, Head])]

func onDrum(turn, away, high: float64): V =
  [sin(radians(turn)) * away, high, cos(radians(turn)) * away]

func alongDrum(turn: float64): V = [cos(radians(turn)), 0.0, -sin(radians(turn))]

# -----------------------------------------------------------------------------
# The drum

func skinHeight(away: float64): float64 =
  let slope = cos(min(1, away / SkinWide) * PI / 2)
  result = SkinHigh - 0.022 * (slope * slope)

proc drumhead(m: var Mesh) =
  const
    Rows = 22
    Near = 0.004
  let first = m.corners.len
  for row in 0..<Rows:
    let away = max(1e-4, SkinWide * (float64(row) / float64(Rows - 1)))
    let steep = (skinHeight(away + Near) - skinHeight(max(0, away - Near))) / (2 * Near)
    for i in 0..Around:
      let turn = float64(i) / float64(Around) * Tau
      let way: V = [sin(turn), 0.0, cos(turn)]
      m.add Corner(p: [way[0] * away, skinHeight(away), way[2] * away],
        n: unit([-steep * way[0], 1.0, -steep * way[2]]), h: away, climb: way, u: way[0] * away,
        v: way[2] * away)
  m.join first, Around + 1, Rows, flip = true

proc rimStones(m: var Mesh) =
  for i in 0..<Claws.len:
    let start = Claws[i]
    let next = Claws[(i + 1) mod Claws.len]
    let stop = if next < start: next + 360 else: next
    var chance = dice(i * 7 + 5)
    let up = (chance.roll() - 0.5) * 0.02
    let inwards = -0.008 * chance.roll()
    let steps = nearest((stop - start) / 4)
    var line: seq[V] = @[]
    for k in 0..steps:
      line.add onDrum(mix(start, stop, float64(k) / float64(steps)), Rim.away + inwards,
        Rim.high + up)
    sweep m, boxRim(Rim.thick, Rim.tall, 0.036, 0.5), line, ends = flatEnds(0.024), up = Up

proc clamp(m: var Mesh; line: openArray[Spot]; turn, wide, thick, round, bevel: float64) =
  ## A strip of brass that is bent along the line, out and up.
  var path: seq[V] = @[]
  for p in line: path.add onDrum(turn, p[0], p[1])
  sweep m, boxRim(wide, thick, round, 1.2), path, ends = flatEnds(bevel), up = alongDrum(turn)

proc ropeBetween(m: var Mesh; claw, staple: float64) =
  const Steps = 14
  let start = if claw - staple > 180: claw - 360 else: claw
  var line: seq[V] = @[]
  for i in 0..Steps:
    let t = float64(i) / float64(Steps)
    line.add onDrum(mix(start, staple, t), mix(1.128, 0.95, t), mix(2.015, 0.73, t))
  tube m, line, RopeThick, n = 14, steps = Steps

proc drum(c: var Clay) =
  c.part SkinLook
  c.fit Head: m.drumhead
  c.part TieLook
  c.fit Head:
    band m, ovalTrack(0.842), 0.072, 0.072, Around, 16, on = frame([0.0, SkinHigh + 0.02, 0.0])
  c.part RimLook
  c.fit Head: m.rimStones
  c.part ClawLook
  c.fit Head:
    for turn in Claws:
      m.clamp ClawLine, turn, 0.021, 0.062, 0.014, 0.012
      bolt m, onDrum(turn, 0.985, 2.578), Up, 0.044, hex = true, n = 24
  c.part ShellLook
  c.fit Chest:
    var side: seq[Spot] = @[]
    for p in spline(Belly, 30): side.add [p[0], p[1]]
    lathe m, side, Around
  c.part InsideLook
  c.fit Hips:
    lathe m, @[[0.001, 1.1], [0.4, 1.06], [0.64, 0.9], [0.74, 0.66]], 72, up = true
  c.part FootRimLook
  c.fit Hips:
    let (low, high) = (FootRim.high - FootRim.tall, FootRim.high + FootRim.tall)
    let away = FootRim.away + FootRim.thick
    lathe m, @[[0.7, low], [away, low], [away + 0.014, high], [0.74, high]], Around, round = 0.032,
      up = true
  c.part StapleLook
  c.fit Hips:
    for turn in Staples: m.clamp StapleLine, turn, 0.018, 0.034, 0.012, 0.01
  c.part StapleLook
  c.fit Chest:
    var line: seq[V] = @[]
    for p in HandleLine: line.add onDrum(HandleAt + p[0], p[1], p[2])
    tube m, line, 0.023, n = 12, steps = 24
  c.part RopeLook
  c.fit Chest:
    for i in 0..<Claws.len:
      if i > 0: m.ropeBetween Claws[i], Staples[i - 1]
      if i < Claws.len - 1: m.ropeBetween Claws[i], Staples[i]

# -----------------------------------------------------------------------------
# What hangs from it

func chainOf(first: Bone): (V, V, float64) =
  ## Where the chain begins, its way and its length.
  result = ([0.0, 0.0, 0.0], Up, 0.0)
  for chain in ThumpShape.chains:
    if chain.first == first:
      result = ([float64(chain.at.x), float64(chain.at.y), float64(chain.at.z)],
        unit([float64(chain.dir.x), float64(chain.dir.y), float64(chain.dir.z)]),
        float64(chain.length))

proc tassel(m: var Mesh; c: Clay; t: Tassel) =
  let (at, way, long) = chainOf(t.first)
  let r = t.thick
  let since = mark(m)
  m.look = t.cord
  tube m, @[at + way * (long * -0.03), at + way * (long * (t.knotAt * 0.5)),
    at + way * (long * t.knotAt)], r, n = 14, steps = 18
  m.look = KnotLook
  ball m, at + way * (long * t.knotAt), r * 1.9, 24, way
  if t.hasBrush:
    let brush = long * (1 - t.knotAt)
    m.look = TasselLook
    lathe m, @[[r * 0.6, 0.0], [r * 1.5, long * 0.04], [r * 2, long * 0.16], [r * 1.9, brush],
      [r * 0.9, brush + 0.012], [0.001, brush + 0.014]], 28, up = true,
      on = standing(at + way * (long * (t.knotAt + 0.02)), way)
  for i in since.corners..<m.corners.len:
    let down = within(dot(m.corners[i].p - at, way) / long)
    let link = within(down * float64(t.links) - 0.5, 0, float64(t.links - 1))
    let a = int(floor(link))
    let more = link - floor(link)
    m.corners[i].grip = grip([c.at(t.first + a), c.at(t.first + min(t.links - 1, a + 1))],
      [1 - more, more])

proc tassels(c: var Clay) =
  c.part TasselLook
  var m = newMesh()
  for t in Tassels: m.tassel c, t
  c.exact m
  c.part CharmLook
  c.fit EndR2:
    let (at, way, long) = chainOf(EndR0)
    let middle = at + way * 0.485
    ball m, middle, 0.085, 40
    band m, ovalTrack(0.084), 0.01, 0.012, 40, 8, on = frame(middle)

# -----------------------------------------------------------------------------
# Arms and legs

func roundStone(seed: int; half, wide, chip: float64; taper = 0.0): seq[Side] =
  ## A stone with eight sides and two flat ends, `2 * half` high; `chip` is how much
  ## is off its edges.
  var c = dice(seed)
  result = @[side(Up, half), side(-Up, half)]
  let lean = taper * half
  for i in 0..<8:
    let isCorner = i mod 2 == 1
    let turn = float64(i div 2) / 4 * Tau + (if isCorner: PI / 4 else: 0.0) +
      (c.roll() - 0.5) * 0.12
    let away = wide * (if isCorner: 1.16 else: 1.0) * (1 - 0.05 * c.roll())
    let (x, z) = (sin(turn), cos(turn))
    result.add side([x, 0.0, z], away)
    for way in [1.0, -1.0]:
      let high = half - lean * way
      let n = unit([x * high, (away - chip) * way, z * high])
      result.add side(n, n[0] * x * chip + n[2] * z * chip + n[1] * half * way)

func everySide(sides: seq[Side]; grain: V): seq[V] =
  result = @[]
  for i in 0..<sides.len: result.add grain

proc fistFolds(p: V; k: Kept): float64 =
  ## Two furrows between the fingers.
  func furrow(x: float64): float64 = exp(-((x / 0.034) * (x / 0.034)))
  let y = p[1] - Palm
  result = 0.038 * smooth(0.06, -0.12, y) * smooth(-0.36, -0.24, y) *
    (furrow(p[2] - 0.155) + furrow(p[2] + 0.155))

proc arm(c: var Clay; upper: Bone; s: float64) =
  ## From the bone of the upper arm the others count on.
  let (shoulder, fore, hand) = (upper + -1, upper + 1, upper + 2)
  let (mitt, thumb) = (upper + 3, upper + 4)
  let seed = if s > 0: 3 else: 11
  c.part KnotLook
  c.fit shoulder:
    for (x, wide) in [(0.89, 0.18), (0.985, 0.192)]:
      band m, ovalTrack(wide), 0.055, 0.052, 40, 12,
        on = frame([x * s, ShoulderHigh, 0.0], [0.0, 0, 90])
  c.framed c.hang(upper, fore):
    c.part KnotLook
    c.fit upper: ball m, [0.0, 0.0, 0.0], 0.18, 40
    c.fit fore: ball m, [0.0, Elbow, 0.0], 0.155, 40
    c.fit hand:
      for y in [0.035, -0.045]:
        band m, ovalTrack(0.165), 0.055, 0.048, 40, 12, on = frame([0.0, Wrist + y, 0.0])
    c.part BeadLook
    c.fit upper:
      let sides = roundStone(seed, 0.185, 0.226, 0.15, -0.1)
      stone m, sides, 0.024, 3, grain = everySide(sides, [0.12, 1.0, 0.1]),
        on = frame([0.0, Elbow * 0.5, 0.0])
    c.part GauntletLook
    c.fit fore:
      let sides = roundStone(seed + 2, 0.207, 0.276, 0.16, -0.22)
      stone m, sides, 0.026, 3, grain = everySide(sides, [-0.1, 1.0, 0.12]),
        on = frame([0.0, (Elbow + Wrist) / 2, 0.0])
    c.part FistLook, towards(Up), field(fistFolds), pen = 0.6
    c.egg hand, [0.0, Palm + 0.02, 0.0], [0.445, 0.435, 0.47]
    c.egg mitt, [-0.01, Palm - 0.09, 0.0], [0.44, 0.375, 0.465], k = 0.1
    c.egg mitt, [-0.14, Palm - 0.19, 0.0], [0.3, 0.25, 0.4], k = 0.1
    c.part FistLook, towards([0.35, 1.0, 0.0]), pen = 0.6
    let knuckle: V = [-0.1, Palm + 0.06, 0.405]
    c.limb thumb, [-0.15, Palm + 0.27, 0.27], knuckle, 0.105, 0.13
    c.limb thumb, knuckle, [0.025, Palm - 0.115, 0.44], 0.13, 0.14, k = 0.05
    c.part CuffLook
    c.fit hand:
      band m, ovalTrack(0.175), 0.06, 0.05, 40, 12, on = frame([0.0, Palm + 0.405, 0.0])

proc leg(c: var Clay; thigh: Bone; s: float64) =
  let (shin, foot, toe) = (thigh + 1, thigh + 2, thigh + 3)
  let x = LegWide * s
  c.part LegLook, towards([0.05, 1.0, 0.06]), hidden = false
  c.ball thigh, [x, 0.6, 0.01], 0.245
  c.can shin, [x, 0.36, 0.015], 0.15, 0.3, 0.265, 0.055, k = 0.02
  c.part ToesLook, towards([0.0, 1.0, 0.25]), res = Fine * 0.9
  c.slab foot, [x, 0.13, 0.04], [0.315, 0.14, 0.325], 0.095
  for t in Toes:
    let r = t[1]
    c.egg toe, [x + t[0] * s, r * 0.98, t[2]], [r, r * 1.02, r * 1.25], k = 0.012
  c.part KnotLook
  c.fit foot:
    band m, ovalTrack(0.288), 0.044, 0.042, 48, 12, on = frame([x, 0.262, 0.015], [4.0, 0, 0])

# -----------------------------------------------------------------------------
# The bird and the sprout

proc plumage(m: var Mesh; at: V) =
  proc feather(m: var Mesh; at, a, b, c, d: V; wide: float64) =
    lock m, bezier(at + a, at + b, at + c, at + d), wide, Up, petalLike(), thick = 0.35, nu = 10,
      nv = 14
  for e in [-0.022, 0.022]:      # the tail
    m.feather at, [-0.05 - e, 0.095, -0.05 + e], [-0.09 - e, 0.13, -0.085 + e],
      [-0.125 - e * 1.6, 0.165, -0.115 + e * 1.6], [-0.15 - e * 2.2, 0.215, -0.135 + e * 2.2], 0.03
  for s in [-1.0, 1.0]:          # the wings
    m.feather at, [0.03 - s * 0.055, 0.115, 0.025 + s * 0.06],
      [-0.02 - s * 0.075, 0.125, -0.015 + s * 0.078],
      [-0.07 - s * 0.075, 0.115, -0.06 + s * 0.074],
      [-0.105 - s * 0.055, 0.105, -0.095 + s * 0.052], 0.046

proc birdInNest(c: var Clay) =
  let at = c.where(Bird)
  c.part NestLook
  c.fit Head:
    for (y, wide, thick) in [(-0.012, 0.098, 0.038), (0.03, 0.112, 0.034)]:
      band m, ovalTrack(wide), thick, thick * 0.9, 36, 10,
        on = frame(at + [0.0, y, 0.0], [120 * thick, 0, -4])
  c.part BirdLook, res = 0.015
  c.egg Bird, at + [0.0, 0.08, 0.0], [0.088, 0.078, 0.098], rot = [0.0, 40, 0]
  c.ball Bird, at + [0.044, 0.165, 0.04], 0.072, k = 0.03
  c.part BeakLook
  c.fit Bird:
    lathe m, @[[0.027, 0.0], [0.022, 0.014], [0.012, 0.038], [0.001, 0.062]], 20,
      on = standing(at + [0.09, 0.16, 0.084], [0.72, -0.1, 0.68])
  c.part BirdLook
  c.fit Bird: m.plumage at

proc stemWidth(t: float64; k: Kept): float64 = 0.017 - 0.006 * t

proc sprout(c: var Clay) =
  let (at, way, long) = chainOf(Sprout0)
  let tip = at + way * long
  c.part LeafLook
  var plant = newMesh()
  tube plant, @[at, at + way * (long * 0.5), tip], curve(stemWidth), n = 12, steps = 12
  for l in Leaves:
    let root = at + way * (long * l.at)
    func reach(root: V; l: Leaf; away, high: float64): V =
      root + [sin(l.turn) * away * l.long, high * l.long, cos(l.turn) * away * l.long]
    lock plant, bezier(root, reach(root, l, 0.45, 0.5), reach(root, l, 0.9, 0.55),
      reach(root, l, 1.25, 0.25)), 0.052, Up, leafLike(), thick = 0.2, nu = 10, nv = 16
  for i in 0..<plant.corners.len:
    let t = smooth(0.3, 0.7, (plant.corners[i].p[1] - at[1]) / long)
    plant.corners[i].grip = grip([c.at(Sprout0), c.at(Sprout1)], [1 - t, t])
  c.exact plant
  # The flower's own directions: z looks out of it.
  let z = unit(FlowerWay)
  let y = unit(cross([1.0, 0.0, 0.0], z))
  let flower = Frame(x: cross(z, y), y: y, z: z, at: tip)
  c.part PetalLook
  c.fit Sprout1:
    for i in 0..<8:
      let turn = float64(i) / 8 * Tau
      func petal(f: Frame; turn, away, high: float64): V =
        f * [sin(turn) * away, cos(turn) * away, high]
      lock m, bezier(petal(flower, turn, 0.018, 0.004), petal(flower, turn, 0.06, 0.03),
        petal(flower, turn, 0.105, 0.034),
        petal(flower, turn, 0.142, 0.012 + float64(i mod 2) * 0.012)), 0.041, z, petalLike(),
        thick = 0.25, nu = 10, nv = 14
  c.part FlowerLook
  c.fit Sprout1: ball m, flower * [0.0, 0.0, 0.022], [0.044, 0.034, 0.044], 24

# -----------------------------------------------------------------------------
# What bends with what

proc layered(c: Clay; layers: openArray[Layer]; high: float64; isEven: bool): Grip =
  ## Between two layers their bones share the hold, `isEven`ly or softly.
  var above = 0
  while above < layers.len and layers[above].high <= high: inc above
  let (a, b) = (max(0, above - 1), min(layers.len - 1, above))
  var t = 0.0
  if a != b:
    t = if isEven: within((high - layers[a].high) / (layers[b].high - layers[a].high))
      else: smooth(layers[a].high, layers[b].high, high)
  var bones: seq[int] = @[]
  var weights: seq[float64] = @[]
  for (layer, share) in [(a, 1 - t), (b, t)]:
    for bone in layers[layer].bones:
      let i = bones.find(c.at(bone))
      if i >= 0: weights[i] = weights[i] + share / 2
      else:
        bones.add c.at(bone)
        weights.add share / 2
  # The firmest first.
  var (firm, holds): (seq[int], seq[float64]) = (@[], @[])
  for i in 0..<bones.len:
    if weights[i] > 0.001:
      var k = holds.len
      firm.add bones[i]
      holds.add weights[i]
      while k > 0 and holds[k - 1] < weights[i]:
        firm[k] = firm[k - 1]
        holds[k] = holds[k - 1]
        dec k
      firm[k] = bones[i]
      holds[k] = weights[i]
  result = grip(firm, holds)

proc gripDrum(m: var Mesh; c: Clay) =
  ## The drum bends as one, whichever part a corner is of.
  for i in 0..<m.corners.len:
    let p = m.corners[i].p
    let look = m.corners[i].look
    if look == FootRimLook or (look == StapleLook and p[1] < 1):
      m.corners[i].grip = grip([c.at(Hips), c.at(Waist)], [0.5, 0.5])
    elif look == LegLook:
      let thigh = if p[0] > 0: ThighL else: ThighR
      let up = smooth(0.3, 0.6, p[1])
      m.corners[i].grip = grip([c.at(thigh), c.at(thigh + 1)], [up, 1 - up])
    elif look == SkinLook:
      let away = within(size(p[0], p[2]) / 0.8)
      let inner = 1 - away * away
      let give = inner * inner
      m.corners[i].grip = grip([c.at(Head), c.at(Hide)], [1 - give, give])
    elif look == RopeLook:
      m.corners[i].grip = c.layered(RopeLayers, p[1] - RopeThick * m.corners[i].n[1], true)
    elif look == ShellLook or look == StapleLook or look == InsideLook:
      m.corners[i].grip = c.layered(ShellLayers, p[1], false)

proc thumpBody*(): Shape =
  var c = initClay(ThumpShape, Fine, 0.05, 0.045, @[ArmLoose, {Tail0..Tail3}, {EndL0..EndL2},
    {EndR0..EndR2}, {Sprout0, Sprout1}])
  c.drum
  c.tassels
  c.arm UpperL, 1
  c.arm UpperR, -1
  c.leg ThighL, 1
  c.leg ThighR, -1
  c.birdInNest
  c.sprout
  var m = c.built
  m.gripDrum c
  result = shape(m, c.bonesOf)
