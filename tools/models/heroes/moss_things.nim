## What Moss throws and grows: the acorn, the birds, brambles, a flower, a hedge, the
## parts of an oak and the ball it rolls up into.

import ".."/[forms, meshes, vectors]
import ../../../gfx/shapes
import moss

type
  FlowerLayer = object
    ## Leaves or petals side by side, `long` from `near` the middle.
    count: int
    first, long, near, wide: float64

  Sprout = object
    ## Something that grows from the hedge: where, which way and how long.
    at, way, up: V
    long: float64

  LeafRow = object
    ## Along a side of the hedge.
    high, out0: float64
    count: int
    lean, long: float64

  Crown = object
    at: V
    wide: float64

const
  VineLook = look(Leaf, 101)
  ThornLook = look(Claw, 102)
  SproutLook = look(Lawn, 103)
  BlossomLook = look(Cream, 105)
  SepalLook = look(Leaf, 106)
  DiscLook = look(Mustard, 107)
  FootLook = look(Leaf, 108)
  SoilLook = look(Bark, 108)
  WingLook = look(Feather, 109)
  ShellLook = look(Bark, 100)
  YoungLook = look(Lawn, 72)

  Apart = 4.0                  ## between shapes that share a mesh
  BrambleLong = 3.0

  FlowerLayers = [
    FlowerLayer(count: 7, first: 0.5, long: 1.14, near: 0.14, wide: 0.25),
    FlowerLayer(count: 5, first: 0, long: 0.5, near: 0.1, wide: 0.17),
    FlowerLayer(count: 8, first: 0, long: 1, near: 0.12, wide: 0.27),
    FlowerLayer(count: 8, first: 0.5, long: 0.66, near: 0.1, wide: 0.18)]

  HedgeLong = 1.9
  HedgeHalf: V = [1.02, 0.76, 0.47]
  StringHigh = 1.36
  StringOut = 0.63
  LeafRows = [LeafRow(high: 0.4, out0: 0.45, count: 3, lean: -64, long: 0.46),
    LeafRow(high: 0.78, out0: 0.47, count: 5, lean: -56, long: 0.5),
    LeafRow(high: 1.14, out0: 0.46, count: 5, lean: -44, long: 0.52),
    LeafRow(high: 1.44, out0: 0.3, count: 5, lean: -14, long: 0.52),
    LeafRow(high: 1.56, out0: 0.06, count: 4, lean: 16, long: 0.5)]
  Blooms: array[4, V] = [[-0.56, 1.62, 0.2], [0.5, 1.64, -0.24], [-0.3, 0.74, 0.62],
    [0.42, 0.68, -0.63]]
  Shoots: array[3, V] = [[-0.24, 1.42, -0.12], [0.44, 1.46, 0.14], [0.02, 1.4, 0.24]]
  Shrooms: array[2, V] = [[0.58, 0.02, 0.62], [-0.44, 0.02, -0.64]]

  OakTrunk: array[5, V] = [[0.0, -0.1, 0.0], [0.14, 0.62, 0.05], [-0.07, 1.2, 0.02],
    [0.1, 1.75, -0.05], [0.06, 2.5, 0.03]]
  Crowns = [Crown(at: [0.48, 1.95, 0.12], wide: 0.46), Crown(at: [-0.44, 2.28, -0.14], wide: 0.44),
    Crown(at: [0.1, 2.74, 0.05], wide: 0.52)]

proc aside(m: var Mesh; since: Mark; far: float64) =
  for i in since.corners..<m.corners.len: m.corners[i].p[0] = m.corners[i].p[0] + far

# -----------------------------------------------------------------------------
# What it throws

proc mossAcorn*(): Shape =
  var m = newMesh()
  acorn m, frame([0.0, 0.0, 0.02], [-90.0, 0, 0]), 0.23
  m.look = LeafLook
  lock m, bezier([0.0, 0.02, -0.26], [0.1, 0.16, -0.34], [0.3, 0.2, -0.42], [0.52, 0.12, -0.6]),
    0.13, Up, stalkedLeaf(), thick = 0.15, nu = 10, nv = 34, fold = 0.2, twist = 12
  result = m.shape

proc alongWing(t: float64; k: Kept): V =
  let (side, long, ahead, layer) = (k.numbers[0], k.numbers[1], k.numbers[2], k.numbers[3])
  result = [side * (0.08 + long * t), 0.02 - 0.012 * layer,
    0.06 - 0.09 * layer + ahead * t - 0.12 * t * t]

proc mossBird*(): Shape =
  let ahead: V = [0.0, 0.0, 1.0]
  var m = newMesh(BirdLook)
  ball m, [0.0, 0.0, 0.0], [0.13, 0.12, 0.22], 24, ahead
  m.look = BirdHeadLook
  ball m, [0.0, 0.06, 0.21], 0.105, 22, ahead
  m.look = BeakLook
  lathe m, @[[0.036, 0.0], [0.024, 0.05], [0.001, 0.1]], 12,
    on = turnX(PI / 2).moved([0.0, 0.05, 0.3])
  m.look = WingLook
  for s in [-1.0, 0.0, 1.0]:
    lock m, bezier([0.01 * s, 0.03, -0.16], [0.03 * s, 0.05, -0.26], [0.06 * s, 0.06, -0.36],
      [0.1 * s, 0.05, -0.46]), 0.05, Up, featherLike(), thick = 0.2, nu = 8, nv = 12
  for s in [-1.0, 1.0]:
    for (layer, long, ahead) in [(0.0, 0.62, 0.04), (1.0, 0.46, -0.1)]:
      lock m, trail(alongWing, @[s, long, ahead, layer]), 0.13 - 0.02 * layer, Up, featherLike(),
        thick = 0.12, nu = 8, nv = 16
  result = m.shape

# -----------------------------------------------------------------------------
# Brambles

proc vineWidth(t: float64; k: Kept): float64 = 0.085 * (0.55 + 0.45 * sin(PI * t))

proc thorn(m: var Mesh; on: Frame; long: float64) =
  lathe m, @[[0.075, 0.04], [0.036, 0.04 + long * 0.5], [0.001, 0.04 + long]], 14, on = on

proc mossBramble*(): Shape =
  ## Five of them.
  func at(x, turn, share, away: float64): V =
    [x + sin(turn) * away, cos(turn) * away, share * BrambleLong]
  var m = newMesh()
  for lot in 0..<5:
    let x = float64(lot) * Apart
    var line: seq[V] = @[]
    for i in 0..4: line.add [x, 0.0, float64(i) / 4 * BrambleLong]
    m.look = VineLook
    tube m, line, curve(vineWidth), 16, 48
    m.look = ThornLook
    for i in 0..<11:
      let share = 0.06 + float64(i) * 0.085
      let turn = float64(i) * 2.2 + float64(lot)
      m.thorn turnBy(0, 0, -turn).moved([x, 0.0, share * BrambleLong]),
        0.27 - float64(i mod 3) * 0.05
    m.look = YoungLook
    for i in 0..<4:
      let share = 0.16 + float64(i) * 0.22
      let turn = float64(i) * 2.6 + float64(lot) * 1.7
      let s = if i mod 2 == 1: 1.0 else: -1.0
      lock m, bezier(at(x, turn, share, 0.05), at(x, turn + 0.35 * s, share + 0.03, 0.2),
        at(x, turn + 0.6 * s, share + 0.07, 0.34), at(x, turn + 0.9 * s, share + 0.1, 0.4)), 0.12,
        [sin(turn), cos(turn), 0.0], leafLike(), thick = 0.14, nu = 8, nv = 12, fold = 0.3
  result = m.shape

# -----------------------------------------------------------------------------
# The flower: each layer lies one higher, so that the shader can open them

proc sepalWidth(t: float64; k: Kept): float64 =
  min(leafLike().at(t), k.numbers[0] * (k.numbers[1] + k.numbers[2] * t))

proc blossomWidth(t: float64; k: Kept): float64 =
  min(petalLike().at(t), k.numbers[0] * (k.numbers[1] + k.numbers[2] * t))

proc mossFlower*(): Shape =
  func at(turn, away, high: float64): V = [sin(turn) * away, high, cos(turn) * away]
  var m = newMesh()
  for i in 0..<FlowerLayers.len:
    let l = FlowerLayers[i]
    let isGreen = i < 2
    let high = float64(i)
    let room = @[0.93 * tan(PI / float64(l.count)) / l.wide, l.near, l.long]
    let width = if isGreen: curve(sepalWidth, room) else: curve(blossomWidth, room)
    m.look = if i == 0: LeafLook elif i == 1: SepalLook else: BlossomLook
    for k in 0..<l.count:
      let turn = (float64(k) + l.first) / float64(l.count) * Tau
      lock m, bezier(at(turn, l.near, high), at(turn, l.near + l.long * 0.33, high),
        at(turn, l.near + l.long * 0.67, high), at(turn, l.near + l.long, high)), l.wide, Up, width,
        thick = (if isGreen: 0.16 else: 0.13), nu = 12, nv = 24, root = 0.6, pen = 0.42,
        fold = (if i == 0: 0.18 else: 0.0)
  let on = frame([0.0, float64(FlowerLayers.len), 0.0])
  m.look = DiscLook
  lathe m, @[[0.27, -0.02], [0.29, 0.04], [0.25, 0.12], [0.14, 0.17], [0.001, 0.18]], 48, on = on
  m.look = FootLook
  lathe m, @[[0.13, -0.42], [0.1, -0.2], [0.24, -0.03]], 28, up = true, on = on
  result = m.shape

# -----------------------------------------------------------------------------
# The hedge: each thing on it stands apart, for the shader to put in its place

func at(s: Sprout; along: float64; up = 0.0; aside = 0.0): V =
  s.at + (s.way * (along * s.long) + s.up * (up * s.long) + cross(s.way, s.up) * (aside * s.long))

func power(x, e: float64): float64 = signOf(x) * pow(abs(x), e)

proc bush(m: var Mesh) =
  const (Across, Down) = (41, 26)
  let since = mark(m)
  m.look = BushLook
  for r in 0..<Down:
    let x = float64(r) / float64(Down - 1) * 2 - 1
    let round = pow(1 - pow(abs(x), 5), 0.3)
    for i in 0..<Across:
      let turn = float64(i) / float64(Across - 1) * Tau
      let (s, c) = (sin(turn), cos(turn))
      let k = round * (1 + 0.06 * sin(x * 7 + turn * 3) + 0.05 * sin(turn * 5 - x * 4))
      m.add Corner(p: [x * HedgeHalf[0], HedgeHalf[1] + power(s, 0.62) * HedgeHalf[1] * k,
        power(c, 0.62) * HedgeHalf[2] * k], h: turn * 0.6, climb: [0.0, -s, c], u: x, v: turn,
        open: 0.55 + 0.45 * (s * 0.5 + 0.5))
  m.join since.corners, Across, Down, flip = true
  m.relax since
  m.closeSeam since.corners, Across, Down

proc soil(m: var Mesh) =
  const (Across, Down) = (23, 16)
  let since = mark(m)
  m.look = SoilLook
  for r in 0..<Down:
    let x = float64(r) / float64(Down - 1) * 2 - 1
    let round = pow(1 - pow(abs(x), 6), 0.4)
    for i in 0..<Across:
      let turn = float64(i) / float64(Across - 1) * PI
      let lump = 1 + 0.12 * sin(x * 11 + float64(i)) + 0.1 * sin(x * 5 - float64(i) * 2)
      let z = cos(turn) * 0.8
      m.add Corner(p: [x * 1.05, sin(turn) * 0.17 * round * lump - 0.02,
        z * round * (0.94 + 0.06 * lump)], h: z, climb: [0.0, 0.0, 1.0], u: x, v: turn)
  m.join since.corners, Across, Down, flip = true
  m.relax since

proc leaf(m: var Mesh; s: Sprout) =
  m.look = LeafLook
  lock m, bezier(s.at(-0.12, -0.06), s.at(0.3, 0.17), s.at(0.72, 0.17), s.at(1.04, -0.12)),
    s.long * 0.36, s.up, leafLike(), thick = 0.12, nu = 8, nv = 14, root = 0.7, fold = 0.3

proc cord(m: var Mesh; z: float64) =
  ## It sags between the flags.
  var line: seq[V] = @[]
  for i in 0..12:
    let x = float64(i) / 12 - 0.5
    line.add [x * (HedgeLong + 0.04), StringHigh + 0.05 * (1 - abs(sin(x * 3 * PI + PI / 2))), z]
  m.look = CordLook
  tube m, line, 0.03, 10, 40

proc alongFlag(t: float64; k: Kept): V =
  Sprout(at: k.points[0], way: k.points[1], up: k.points[2], long: k.numbers[0]).at(t,
    0.05 * sin(t * PI))

proc flagWidth(t: float64; k: Kept): float64 = 1 - t

proc flag(m: var Mesh; s: Sprout) =
  m.look = FlagLook
  lock m, trail(alongFlag, @[s.long], @[s.at, s.way, s.up]), 0.3, s.up, curve(flagWidth),
    thick = 0.09, nu = 8, nv = 12, root = 1
  let side = signOf(s.at[2])
  m.look = PegLook
  lathe m, @[[0.055, -0.03], [0.055, 0.03], [0.03, 0.06], [0.001, 0.065]], 14,
    on = turnX(side * PI / 2).moved(s.at + [-HedgeLong / 6, 0.05, side * 0.02])

proc bloom(m: var Mesh; s: Sprout) =
  let x = unit(cross(s.way, s.up))
  let z = cross(x, s.way)
  func at(s: Sprout; x, z: V; away, turn, up: float64): V =
    s.at + (x * (sin(turn) * away) + z * (cos(turn) * away) + s.way * up) * s.long
  m.look = PetalLook
  for i in 0..<5:
    let turn = float64(i) / 5 * Tau
    lock m, bezier(at(s, x, z, 0.08, turn, 0.1), at(s, x, z, 0.42, turn, 0.32),
      at(s, x, z, 0.82, turn, 0.3), at(s, x, z, 1.12, turn, 0.06)), s.long * 0.42, s.way,
      petalLike(), thick = 0.16, nu = 8, nv = 12, root = 0.8
  m.look = HeartLook
  ball m, at(s, x, z, 0, 0, 0.26), s.long * 0.3, 20, s.way

proc shoot(m: var Mesh; s: Sprout; side: float64) =
  m.look = VineLook
  tube m, @[s.at(-0.1), s.at(0.3, 0.03 * side), s.at(0.7, 0.1 * side, 0.05),
    s.at(1, 0.24 * side, 0.1)], taper(0.034, 0.034 * 0.45), 8, 14
  m.look = YoungLook
  for (along, up, hand) in [(0.42, 0.05, 1.0), (0.66, 0.1, -1.0), (0.98, 0.22, 1.0)]:
    let root = s.at(along, up * side, 0.04)
    let way = unit(s.way + cross(s.way, s.up) * (hand * 1.1) + s.up * (0.3 * hand * side))
    func at(root, way: V; along, up: float64): V = root + way * (along * 0.34) + Up * (up * 0.34)
    lock m, bezier(at(root, way, 0, 0), at(root, way, 0.35, 0.16), at(root, way, 0.75, 0.12),
      at(root, way, 1.05, -0.14)), 0.105, Up, leafLike(), thick = 0.14, nu = 8, nv = 12, root = 0.8,
      fold = 0.3

proc shroom(m: var Mesh; at: V; r: float64) =
  let on = frame(at)
  m.look = StemLook
  lathe m, @[[r * 0.5, 0.0], [r * 0.38, r * 0.5], [r * 0.4, r * 1.1]], 20, up = true, on = on
  m.look = GillsLook
  lathe m, @[[r * 0.36, r * 1.05], [r * 0.9, r * 0.94], [r, r]], 28, up = true, on = on
  m.look = CapLook
  lathe m, @[[r, r * 0.98], [r * 1.02, r * 1.1], [r * 0.8, r * 1.5], [r * 0.4, r * 1.72],
    [0.001, r * 1.76]], 28, on = on

proc mossHedge*(): Shape =
  var chance = dice(7)
  proc stray(chance: var Dice; most: float64): float64 = (chance.roll() - 0.5) * most
  var m = newMesh()
  var count = 0
  template apart(body: untyped) =
    let since = mark(m)
    body
    m.aside since, float64(count) * Apart
    inc count
  apart: m.bush
  apart: m.soil
  for side in [1.0, -1.0]:
    for r in 0..<LeafRows.len:
      let row = LeafRows[r]
      for i in 0..<row.count:
        let first = if r mod 2 == 1: 0.28 else: 0.72
        let x = ((float64(i) + first) / float64(row.count) - 0.5) * HedgeLong + chance.stray(0.1)
        let y = row.high + chance.stray(0.08)
        let z = side * (row.out0 + chance.stray(0.05))
        let drift = chance.stray(1.3)
        let long = row.long * (0.86 + 0.36 * chance.roll())
        let lean = radians(row.lean + chance.stray(28))
        let tilt = chance.stray(0.5)
        discard chance.roll()
        apart: m.leaf Sprout(at: [x, y, z], way: unit([drift, sin(lean), side * cos(lean)]),
          up: unit([tilt, cos(lean), -side * sin(lean)]), long: long)
  for side in [1.0, -1.0]:
    apart: m.cord side * StringOut
  for side in [1.0, -1.0]:
    for i in -1..1:
      apart: m.flag Sprout(at: [float64(i) * HedgeLong / 3, StringHigh - 0.02,
        side * (StringOut + 0.02)], way: unit([0.0, -0.62, side * 0.78]),
        up: unit([0.0, 0.78, side * 0.62]), long: 0.66)
  let ahead: V = [0.0, 0.0, 1.0]
  for i in 0..<Blooms.len:
    let p = Blooms[i]
    let way = unit([chance.stray(0.5), (if p[1] > 1.3: 1.0 else: 0.55), p[2] * 1.5])
    apart: m.bloom Sprout(at: p, way: way, up: ahead, long: 0.2 + float64(i mod 3) * 0.035)
  for i in 0..<Shoots.len:
    let x = chance.stray(0.8)
    let z = chance.stray(0.8)
    let side = if count mod 2 == 1: 1.0 else: -1.0
    apart: m.shoot Sprout(at: Shoots[i], way: unit([x, 1.0, z]), up: ahead,
      long: 0.78 + 0.16 * float64(i)), side
  for i in 0..<Shrooms.len:
    apart: m.shroom Shrooms[i], 0.26 - 0.05 * float64(i)
  result = m.shape

# -----------------------------------------------------------------------------
# The oak: its trunk, then each crown apart round its own middle

proc crown(m: var Mesh; c: Crown; lot: float64) =
  func at(way: V; r, out0, up: float64): V =
    [way[0] * r * out0, way[1] * r * out0 * 0.8 + up * r, way[2] * r * out0]
  m.look = BushLook
  ball m, [0.0, 0.0, 0.0], [c.wide * 0.72, c.wide * 0.56, c.wide * 0.72], 24
  m.look = YoungLook
  let ways = spread(20, -0.35)
  for i in 0..<ways.len:
    let way = ways[i]
    let r = c.wide * (1 + 0.1 * sin(float64(i) * 2.4 + lot))
    let droop = 0.12 + 0.3 * (1 - abs(way[1]))
    lock m, bezier(at(way, r, 0.3, 0.1), at(way, r, 0.7, 0.2), at(way, r, 1.06, 0.12),
      at(way, r, 1.34, 0.04 - droop)), 0.17, way * 0.9 + [0.0, 0.5, 0.0], stalkedLeaf(),
      thick = 0.15, nu = 6, nv = 19, root = 0.7, fold = 0.2, twist = 14 * sin(float64(i) * 1.7)
  m.look = NutLook
  for i in 0..<2:
    let turn = float64(i) * 2.6 + lot * 1.9
    ball m, [sin(turn) * c.wide * 0.95, c.wide * 0.42, sin(turn + 1.57) * c.wide * 0.95],
      [0.09, 0.11, 0.09], 18

proc mossOak*(): Shape =
  var line: seq[V] = @[]
  for p in OakTrunk: line.add p
  var m = newMesh(TrunkLook)
  tube m, line, taper(0.17, 0.06), 18, 40
  for i in 0..<Crowns.len:
    let c = Crowns[i]
    if i < 2:
      let root = OakTrunk[if i == 0: 2 else: 3]
      m.look = TrunkLook
      tube m, @[root, [mix(root[0], c.at[0], 0.55), mix(root[1], c.at[1], 0.4),
        mix(root[2], c.at[2], 0.5)], c.at], taper(0.075, 0.04), 11, 14
    let since = mark(m)
    m.crown c, float64(i)
    m.aside since, float64(i + 1) * Apart
  result = m.shape

# -----------------------------------------------------------------------------
# The ball that it rolls up into

proc thornWidth(t: float64; k: Kept): float64 = k.numbers[0] * pow(1 - t, 0.95) + 0.002

proc wreath(m: var Mesh; turn: V; lot: float64) =
  ## A vine with thorns, once round.
  func at(on: Frame; lot, turn, away: float64; off = 0.0): V =
    on * [sin(turn) * away, off + 0.045 * sin(turn * 2 + lot), cos(turn) * away]
  let on = frame([0.0, 0.0, 0.0], turn)
  var line: seq[V] = @[]
  for i in 0..<24: line.add at(on, lot, float64(i) / 24 * Tau, 0.475)
  m.look = VineLook
  m.press 0.315: tube m, line, 0.04, 12, 72, closed = true
  m.look = ThornLook
  for i in 0..<9:
    let turn = (float64(i) + 0.3 * sin(float64(i) * 2.7 + lot)) / 9 * Tau
    let off = (if i mod 2 == 1: 1.0 else: -1.0) * 0.022
    let long = 0.2 - float64(i mod 3) * 0.03
    let wide = 0.082 - float64(i mod 3) * 0.008
    tube m, @[at(on, lot, turn, 0.46, off),
      at(on, lot, turn + 0.012, 0.49 + long * 0.36, off * 2.6),
      at(on, lot, turn + 0.05, 0.49 + long * 0.74, off * 4),
      at(on, lot, turn + 0.12, 0.49 + long, off * 5)], curve(thornWidth, @[wide]), 12, 9,
      ends = OpenEnds

proc mossSeed*(): Shape =
  var m = newMesh(ShellLook)
  ball m, [0.0, 0.0, 0.0], [0.45, 0.45, 0.49], 52, [0.0, 0.0, 1.0]
  m.wreath [78.0, 0, 24], 0
  m.wreath [14.0, 62, 0], 2.1
  m.wreath [-30.0, -56, 12], 4.4
  m.look = SproutLook
  tube m, @[[0.0, 0.0, -0.46], [0.02, 0.05, -0.64], [0.0, 0.18, -0.78], [-0.02, 0.29, -0.71],
    [0.0, 0.26, -0.61], [0.01, 0.19, -0.64]], taper(0.046, 0.046 * 0.4), 12, 28
  for s in [1.0, -1.0]:
    lock m, bezier([0.0, 0.02, -0.52], [0.13 * s, 0.14, -0.62], [0.3 * s, 0.14, -0.76],
      [0.45 * s, 0.02, -0.88]), 0.115, unit([0.0, 1.0, -0.3]), leafLike(), thick = 0.2, nu = 10,
      nv = 20, fold = 0.25
  result = m.shape
