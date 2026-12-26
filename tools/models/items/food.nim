## Things to eat, or to be hit with: the big lunch, the soup and the straw.

import pieces

type
  LunchPaint {.pure.} = enum
    Bun, Patty, Lettuce, Cheese, Seed, Steel, Leather

  SoupPaint {.pure.} = enum
    Pot, Rim, Soup, Wood, Steam

  StrawPaint {.pure.} = enum
    Paper, Hole

  LunchStrap = object
    side: float64              ## 1 on the left, -1 on the right

template look(paint: LunchPaint; pattern: Pattern): Ink = ink(ord(paint), pattern)
template look(paint: SoupPaint; part: int): Ink = ink(ord(paint), part)
template look(paint: StrawPaint; part: int): Ink = ink(ord(paint), part)

const
  TrayLook = look(LunchPaint.Steel, Plain)
  BunLook = look(LunchPaint.Bun, Pattern.Bun)
  StrapLook = look(LunchPaint.Leather, Plain)
  SeedLook = look(Seed, Plain)
  LettuceLook = look(Lettuce, Plain)
  PattyLook = look(Patty, Plain)
  CheeseLook = look(Cheese, Plain)

  BowlLook = look(Pot, 1)
  BowlRimLook = look(SoupPaint.Rim, 2)
  BowlSoupLook = look(Soup, 3)
  SpoonLook = look(SoupPaint.Wood, 4)

  PotLook = look(Pot, 1)
  WallLook = look(Soup, 2)
  SoupLook = look(Soup, 3)
  PotRimLook = look(SoupPaint.Rim, 4)
  LeftHandleLook = look(SoupPaint.Rim, 5)
  RightHandleLook = look(SoupPaint.Rim, 6)
  LadleLook = look(SoupPaint.Wood, 7)
  SteamLook = look(Steam, 8)

  LowerLook = look(Paper, 1)
  FoldLook = look(Paper, 2)
  UpperLook = look(Paper, 3)
  StrawRimLook = look(Paper, 4)
  HoleLook = look(Hole, 5)

  LunchWide = 0.3
  LunchLow = 0.09              ## the lower half of the bun
  LunchHigh = 0.17             ## the upper half
  LayerHigh = 0.105
  Layers = 5
  TrayAt: V = [0.0, -0.52, 0.36]
  Seeds: array[7, Spot] = [[20.0, 0.62], [92.0, 0.66], [160.0, 0.6], [232.0, 0.64], [300.0, 0.6],
    [55.0, 0.26], [195.0, 0.24]]  ## degrees round the bun, and how far out

  PotAt: V = [0.0, -0.06, 0.4]
  PotWide = 0.4
  PotDeep = 0.36
  PotHigh = 0.2

  StrawWide = 0.062
  StrawMouth: V = [-0.56, 0.93, 0.38]
  FoldEnd: V = [-0.22, 0.885, 0.32]

# -----------------------------------------------------------------------------
# The big lunch

proc spot(s: LunchStrap; u, v: float64): V =
  [s.side * mix(LunchWide * 0.95, 0.05, v), mix(TrayAt[1], 0.02, v),
    mix(TrayAt[2] - 0.12, 0.05, pow(v, 0.7)) + (u - 0.5) * s.side * 0.09]

proc seed(m: var Mesh; on: Frame) =
  m.placed on:
    let first = m.corners.len
    for (wide, high) in [(1.0, -0.01), (0.75, 0.014), (0.01, 0.024)]:
      for i in 0..12:
        let turn = float64(i) / 12 * Tau
        let (s, c) = (sin(turn), cos(turn))
        m.add Corner(p: [0.044 * wide * s, high, 0.075 * wide * c],
          n: unit([s * wide, 0.6, c * wide]), h: high)
    m.join first, 13, 3

proc bunLid(m: var Mesh) =
  m.look = BunLook
  lathe m, @[[LunchWide * 0.8, 0], [LunchWide * 0.92, 0], [LunchWide * 1.04, 0.045],
    [LunchWide * 0.97, LunchHigh * 0.55], [LunchWide * 0.68, LunchHigh * 0.9], [0.001, LunchHigh]]
  m.look = SeedLook
  for s in Seeds:
    let turn = s[0] / 360 * Tau
    let far = s[1]
    m.seed frame([LunchWide * far * sin(turn), LunchHigh * (1 - 0.52 * far * far) + 0.004,
      LunchWide * far * cos(turn)],
      [cos(turn) * far * 45, s[0] * 2.4, -sin(turn) * far * 45])

proc layer(m: var Mesh; number: int) =
  let shift = float64(number) * 1.3
  m.look = LettuceLook
  let leaf = mark(m)
  for r in 0..3:
    for i in 0..72:
      let turn = float64(i) / 72 * Tau
      let wave = sin(turn * 5 + shift * 3)
      let away = LunchWide * [0.86, 1.2 + 0.05 * wave, 1.17 + 0.05 * wave, 0.86][r]
      m.add Corner(p: [away * sin(turn), [0.045, 0.03 + 0.024 * wave, 0.012 + 0.024 * wave, 0.0][r],
        away * cos(turn)], n: Up, h: turn * LunchWide, climb: [cos(turn), 0.0, -sin(turn)], u: turn,
        v: float64(r))
  m.join leaf.corners, 73, 4
  m.relax leaf
  m.look = PattyLook
  lathe m, @[[LunchWide * 0.8, 0.028], [LunchWide * 1.05, 0.045], [LunchWide * 1.05, 0.075],
    [LunchWide * 0.8, 0.09]], 40
  m.look = CheeseLook
  let slice = mark(m)
  for r in 0..2:
    for i in 0..64:
      # A square, whose corners hang down.
      let turn = float64(i) / 64 * Tau
      let away = min(LunchWide / max(abs(sin(turn)), abs(cos(turn))), LunchWide * 1.28) *
        [0.75, 1.0, 0.99][r]
      m.add Corner(p: [away * sin(turn + shift),
        LayerHigh - 0.012 - max(0, away - LunchWide) * 1.1 - [0.0, 0.0, 0.022][r],
        away * cos(turn + shift)], n: Up, h: turn * LunchWide, climb: [cos(turn), 0.0, -sin(turn)],
        u: turn, v: float64(r))
  m.join slice.corners, 65, 3, flip = true
  m.relax slice

proc bigLunch*(): Shape =
  let on = frame(TrayAt)
  var m = newMesh(TrayLook)
  m.placed on:
    lathe m, @[[LunchWide * 0.8, -0.03], [LunchWide * 1.22, 0.02], [LunchWide * 1.2, 0.045],
      [LunchWide * 0.8, 0.01]], round = 0.01
    m.look = BunLook
    lathe m, @[[LunchWide * 0.84, 0], [LunchWide, 0.045], [LunchWide * 0.95, LunchLow],
      [LunchWide * 0.8, LunchLow]]
  m.look = StrapLook
  for s in [-1.0, 1.0]: fabric m, LunchStrap(side: s), 2, 10, 0.026, {Left, Right}
  m.moving 1:
    m.placed on: m.bunLid
  for i in 0..<Layers:
    m.moving 2 + i:
      m.placed on: m.layer i
  var places: seq[V] = @[]
  for i in 0..Layers: places.add TrayAt
  result = m.shape(partBones(places))

# -----------------------------------------------------------------------------
# The soup

proc spoonWidth(t: float64; k: Kept): float64 = 0.03 + 0.02 * t

proc steamWidth(t: float64; k: Kept): float64 = 0.075 * pow(sin(PI * t), 0.6)

proc soupBowl*(): Shape =
  var m = newMesh(BowlLook)
  m.tub [ring(0.02, 0.02, -0.22), ring(0.15, 0.15, -0.22), ring(0.13, 0.13, -0.17),
    ring(0.23, 0.23, -0.11), ring(0.32, 0.32, 0.01), ring(0.345, 0.345, 0.12)], 18
  m.look = BowlRimLook
  band m, ovalTrack(0.345), 0.028, 0.03, 18, 5, on = frame([0.0, 0.12, 0])
  m.look = BowlSoupLook
  m.tub [ring(0.33, 0.33, 0.085), ring(0.02, 0.02, 0.09)], 18
  m.look = SpoonLook
  tube m, @[[0.08, 0.04, 0.05], [0.26, 0.28, 0.12], [0.4, 0.42, 0.17]], curve(spoonWidth), 5, 4
  result = m.shape

proc soupPot*(): Shape =
  let on = frame(PotAt, [20.0, 0, 0])
  var m = newMesh(PotLook)
  m.placed on:
    m.tub [ring(0.02, 0.02, -0.26), ring(0.27, 0.24, -0.26), ring(0.36, 0.32, -0.19),
      ring(PotWide, PotDeep, 0), ring(PotWide, PotDeep, PotHigh)], 18
    m.look = WallLook
    m.tub [ring(0.39, 0.35, PotHigh), ring(0.37, 0.33, 0.13)], 18
    m.look = SoupLook
    m.tub [ring(0.38, 0.34, 0.135), ring(0.02, 0.02, 0.14)], 18
    m.look = PotRimLook
    band m, ovalTrack(0.405, 0.365), 0.042, 0.036, 18, 4, on = frame([0.0, PotHigh, 0])
    for s in [1.0, -1.0]:
      m.look = if s > 0: LeftHandleLook else: RightHandleLook
      tube m, @[[0.38 * s, 0.06, -0.12], [0.53 * s, 0.09, -0.08], [0.53 * s, 0.09, 0.08],
        [0.38 * s, 0.06, 0.12]], 0.044, 5, 4, ends = OpenEnds
    m.moving 1:
      m.look = LadleLook
      tube m, @[[-0.1, 0.1, 0.05], [-0.26, 0.4, 0.0], [-0.4, 0.64, -0.05]], 0.046, 5, 3,
        ends = flatEnds(0.03)
      ball m, [-0.41, 0.66, -0.05], 0.075, 7
    m.moving 2:
      m.look = SteamLook
      var path: seq[V] = @[]
      for i in 0..5:
        let t = float64(i) / 5
        path.add [0.12 + 0.09 * sin(t * PI * 2), 0.24 + 0.56 * t, -0.1]
      tube m, path, curve(steamWidth), 5, 8, ends = OpenEnds
  result = m.shape(partBones([on * [-0.12, 0.14, 0.04], on * [0.12, PotHigh, -0.1]]))

# -----------------------------------------------------------------------------
# The straw

proc folds(t: float64; k: Kept): float64 =
  let s = sin(t * PI * 7)
  result = StrawWide * (1.06 + 0.15 * (s * s))

proc straw*(): Shape =
  var m = newMesh(LowerLook)
  tube m, @[[0.2, -0.3, 0.03], [0.1, 0.1, 0.1], [0.02, 0.44, 0.18], [-0.05, 0.72, 0.25]], StrawWide,
    20, 16, ends = OpenEnds
  m.look = FoldLook
  tube m, @[[-0.05, 0.72, 0.25], [-0.08, 0.8, 0.275], [-0.14, 0.86, 0.3], FoldEnd], curve(folds),
    20, 42, ends = OpenEnds
  m.look = UpperLook
  tube m, @[FoldEnd, StrawMouth], StrawWide, 20, ends = OpenEnds
  let on = standing(StrawMouth, StrawMouth - FoldEnd)
  m.look = StrawRimLook
  lathe m, @[[StrawWide, -0.02], [StrawWide * 1.05, 0], [StrawWide * 0.95, 0.012],
    [StrawWide * 0.72, 0]], 40, fine = 0.5, on = on
  m.look = HoleLook
  lathe m, @[[StrawWide * 0.74, 0.003], [StrawWide * 0.4, -0.012], [0.001, -0.012]], 40, fine = 0.5,
    on = on
  result = m.shape
