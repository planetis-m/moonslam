## A core: a hall of ten walls under a roof of ten windows with shutters, the lamp
## on its mast, and what shows once walls have broken off.

import pieces

type
  CoreBone {.pure.} = enum
    ## In the order the game counts them.
    Place = "place", Foot = "foot", Body = "body", Crown = "crown", Gear = "gear", Mast = "mast",
    Head = "head", Lid = "lid", RingA = "ringA", RingB = "ringB", Petal0 = "petal0",
    Petal1 = "petal1", Petal2 = "petal2", Petal3 = "petal3", Petal4 = "petal4", Petal5 = "petal5",
    Petal6 = "petal6", Petal7 = "petal7", Petal8 = "petal8", Petal9 = "petal9", Flame = "flame",
    Jet = "jet", Wall7 = "wall7", Roof7 = "roof7", Wall8 = "wall8", Roof8 = "roof8",
    Wall9 = "wall9", Roof9 = "roof9", Wall0 = "wall0", Roof0 = "roof0", Wall1 = "wall1",
    Roof1 = "roof1", Wall2 = "wall2", Roof2 = "roof2", Pier = "pier", Ruin0 = "ruin0",
    Ruin1 = "ruin1"

  Stub = object
    ## A stone of a broken wall: its row, and where it is along the gap in degrees.
    row, along: float64

  Rubble = object
    along, away, up, size: float64

  Root = object
    ## A pipe that sticks out: how long it is, and how it bends.
    turn, away, long, bend: float64

  Hood = object

const
  Eye = 7.4
  Sides = 10
  Around = 96                  ## corners of what is turned
  RoofTilt = 0.5917
  RoofUp = 3.685
  RoofOut = 1.936
  Hinge: Spot = [-1.34, 0.08]  ## of a shutter: down the roof, and off it
  Whole = [0, 3, 7]            ## sides that begin at a pier instead of a post
  FirstOff = 7                 ## the sides from here on, and the first three, break off
  RibLook = look(Brass, Rib)
  WindowLow = 0.8975           ## half as wide as a side of the roof is, below and above
  WindowHigh = 0.3595
  WindowTall = 1.05

  BrokenPipes = [
    Root(turn: 20, away: 1.5, long: 1.5, bend: 0.5),
    Root(turn: 135, away: 1.2, long: 1.9, bend: -0.6),
    Root(turn: 205, away: 1.6, long: 1.3, bend: 0.4),
    Root(turn: 300, away: 1.35, long: 1.7, bend: 0.55)]

  TornPipes = [
    Root(turn: 15, away: 1.95, bend: 0.7), Root(turn: 84, away: 2.1, bend: -0.5),
    Root(turn: 160, away: 1.9, bend: 0.6), Root(turn: 232, away: 2.12, bend: 0.8),
    Root(turn: 305, away: 1.96, bend: -0.7)]

  Stubs = [
    Stub(row: 0, along: 11), Stub(row: 0, along: 29), Stub(row: 0, along: 47),
    Stub(row: 0, along: 83), Stub(row: 0, along: 100), Stub(row: 1, along: 19),
    Stub(row: 1, along: 38), Stub(row: 2, along: 13), Stub(row: 2, along: 28),
    Stub(row: 3, along: 15)]

  Heap = [
    Rubble(along: 24, away: 1.75, up: 0.8, size: 0.34),
    Rubble(along: 58, away: 1.35, up: 0.78, size: 0.26),
    Rubble(along: 66, away: 2.3, up: 0.84, size: 0.36),
    Rubble(along: 90, away: 1.8, up: 0.8, size: 0.3),
    Rubble(along: 44, away: 2.95, up: 0.7, size: 0.2),
    Rubble(along: 74, away: 2.9, up: 0.72, size: 0.24)]

func softened(l: Loop; radii: openArray[float64]): Loop =
  ## With round corners.
  result = @[]
  for p in rounded(l, radii, false, 0.35): result.add p.p

func turnOf(side: int): float64 = float64(18 + side * 36)

func onRoof(side: int): Frame =
  ## The middle of that side of the roof: x along it, y up, z off it.
  let a = radians(turnOf(side))
  result = looking(around(turnOf(side), RoofUp, RoofOut),
    [sin(a) * sin(RoofTilt), cos(RoofTilt), cos(a) * sin(RoofTilt)], Up)

func wallBone(side: int): CoreBone =
  if side >= FirstOff: CoreBone(ord(Wall7) + (side - FirstOff) * 2)
  elif side < 3: CoreBone(ord(Wall0) + side * 2)
  else: Body

func roofBone(side: int): CoreBone =
  if side >= FirstOff or side < 3: CoreBone(ord(wallBone(side)) + 1) else: Crown

func placeOf(b: CoreBone): V =
  case b
  of Place, Foot: result = [0.0, 0.0, 0.0]
  of Body, Jet, Ruin0, Ruin1: result = [0.0, 0.6, 0.0]
  of Crown: result = [0.0, 3.0, 0.0]
  of Gear: result = [0.0, 4.4, 0.0]
  of Mast: result = [0.0, 4.3, 0.0]
  of Head, Lid, RingA, RingB: result = [0.0, Eye, 0.0]
  of Petal0..Petal9:
    result = around(turnOf(ord(b) - ord(Petal0)),
      RoofUp + Hinge[0] * sin(RoofTilt) + Hinge[1] * cos(RoofTilt),
      RoofOut - Hinge[0] * cos(RoofTilt) + Hinge[1] * sin(RoofTilt))
  of Flame: result = [0.0, 2.0, 0.0]
  of Pier: result = [0.0, 3.2, 2.5]
  of Wall7..Roof2:
    let nth = ord(b) - ord(Wall7)
    let turn = turnOf((nth div 2 + FirstOff) mod Sides)
    result = if nth mod 2 == 0: around(turn, 1.8, 2.5) else: around(turn, RoofUp, RoofOut)

# -----------------------------------------------------------------------------
# What stays when the core has flown off

proc foot(m: var Mesh) =
  m.look = look(DarkHoney, Base)
  spun m, @[[3.28, 0.0], [3.28, 0.3], [3.1, 0.33], [3.06, 0.62], [0.001, 0.62]], Around, 0.07
  m.look = look(Honey, Stump)
  for i in 0..<12:
    let high = float64(i mod 4)
    brick m, float64(i * 30 + 7), 0.78 + high * 0.08, 2.2, [0.5, 0.2 + high * 0.09, 0.2], i + 40,
      float64((i mod 5) * 6 - 12), 1
  m.look = RibLook
  for p in BrokenPipes:
    tube m, @[around(p.turn, 0.5, p.away), around(p.turn, 0.5 + p.long * 0.6, p.away),
      around(p.turn + p.bend * 40, 0.55 + p.long * 0.85, p.away + 0.15),
      around(p.turn + p.bend * 60, 0.4 + p.long, p.away + 0.45)], 0.13, 8, 7, ends = flatEnds(0.03)
  m.look = look(Cream, Candle)
  spun m, @[[0.36, 0.6], [0.34, 1.0], [0.3, 1.9], [0.001, 1.86]], 18, 0.07, up = true

proc ruin(m: var Mesh; start, way: float64; seed: int) =
  ## The stones left where walls broke off, from `start` degrees on that way round.
  m.look = look(Honey, Stump)
  let grain = float64(seed)
  for i in 0..<Stubs.len:
    let (s, nth) = (Stubs[i], float64(i))
    brick m, start + way * s.along, 0.87 + s.row * 0.53, 2.46 + 0.05 * sin(nth * 7 + grain),
      [0.37, 0.255, 0.18], i + seed, 5 * sin(nth * 5 + grain), 3
  for i in 0..<Heap.len:
    let (r, nth) = (Heap[i], float64(i))
    m.look = look((if i mod 2 == 1: Pale else: DarkHoney), Stump)
    stone m, boulder([r.size, r.size * 0.6, r.size * 0.75], i * 3 + seed, 4), round = 0.04,
      steps = 1, on = frame(around(start + way * r.along, r.up, r.away),
        [14 * sin(nth + grain), nth * 67 + grain, 12 * cos(nth * 3)])
  m.look = look(DeepTeam, Stump)
  let turn = start + way * 48
  plate m, @[softened(@[[-0.62, -0.7], [0.1, -0.82], [0.58, -0.4], [0.3, 0.05], [0.5, 0.5],
    [-0.05, 0.38], [-0.4, 0.72]], [0.1, 0.03, 0.1, 0.03, 0.03, 0.03, 0.03])], 0.08, 0.03, steps = 1,
    rim = RibLook, on = looking(around(turn, 1.05, 1.95), around(turn, 1.5, 1.1))

# -----------------------------------------------------------------------------
# The hall

proc wallStrip(m: var Mesh; side: int; profile: seq[Spot]) =
  ## The profile, as pairs of radius and height, along one side.
  let middle: Spot = [2.5, 1.8]
  var rim: Loop = @[]
  for p in profile: rim.add [p[0] - middle[0], p[1] - middle[1]]
  var path: seq[V] = @[]
  for i in 0..6: path.add around((float64(side) + float64(i) / 6) * 36, middle[1], middle[0])
  sweep m, rim, path, 0.04, ends = flatEnds(0.02), along = true, up = Up

proc wall(m: var Mesh; side: int) =
  m.look = look(Honey, Wall)
  m.wallStrip side, @[[2.66, 0.6], [2.6, 1.7], [2.55, 2.8], [2.26, 2.8], [2.26, 0.6]]
  m.look = look(DarkHoney, Cornice)
  m.wallStrip side, @[[2.3, 2.64], [2.5, 2.64], [2.86, 2.7], [2.98, 2.84], [2.98, 3.0], [2.8, 3.06],
    [2.3, 3.06]]
  m.look = look(Brass, Rail)
  band m, ovalTrack(3), 0.045, 0.055, 10, 6, start = float64(side) / float64(Sides),
    stop = float64(side + 1) / float64(Sides), on = frame([0.0, 2.92, 0.0])
  if side notin Whole:
    m.look = look(Pale, Post)
    stone m, blockOf([0.2, 1.12, 0.2]), round = 0.05, steps = 1,
      on = outwards(float64(side * 36), 1.72, 2.66)

proc pier(m: var Mesh; turn: float64; above, below: CoreBone) =
  m.heldBy ord(below):
    m.look = look(Team, Part.Pier)
    stone m, blockOf([0.3, 1.22, 0.24]), round = 0.07, steps = 1, on = outwards(turn, 1.8, 2.76)
  m.heldBy ord(above):
    m.look = look(Team, Part.Pier)
    stone m, blockOf([0.27, 0.98, 0.2]), round = 0.07, steps = 1,
      on = looking(around(turn, 3.68, 2.26), around(turn, 1.6, 1))
    m.look = RibLook
    ball m, around(turn, 3.12, 3.06), 0.3, 16

proc underside(m: var Mesh) =
  ## Seen once the core has torn itself off.
  m.look = look(DarkHoney, Keel)
  spun m, @[[0.001, 0.655], [2.64, 0.655]], Around, 0.001
  m.look = RibLook
  for p in TornPipes:
    tube m, @[around(p.turn, 0.66, p.away), around(p.turn, 0.42, p.away),
      around(p.turn + p.bend * 14, 0.24, p.away + 0.12),
      around(p.turn + p.bend * 26, 0.2, p.away + 0.34)], 0.13, 8, 6, ends = flatEnds(0.03)
  m.look = look(Honey, Stump)
  for i in 0..<8:
    brick m, float64(i * 45 + 28), 0.5 - float64(i mod 3) * 0.07, 2.36 - float64(i mod 2) * 0.2,
      [0.34, 0.2, 0.2], i + 60, float64((i mod 5) * 9 - 18), 1

# -----------------------------------------------------------------------------
# The roof

proc roof(m: var Mesh; side: int) =
  let on = onRoof(side)
  let sheet: Loop = @[[-WindowLow, -WindowTall], [WindowLow, -WindowTall], [WindowHigh, WindowTall],
    [-WindowHigh, WindowTall]]
  let (low, high) = (WindowLow - 0.17, WindowHigh - 0.1)
  let window = softened(@[[-low, -0.92], [low, -0.92], [high, 0.92], [-high, 0.92]],
    [0.34, 0.34, 0.2, 0.2])
  m.look = look(DeepTeam, Slope, side)
  panel m, sheet, @[window], 0.13, 0.045, 90, 90, RibLook, look(Lamp, Glass, side), on
  m.look = look(DeepTeam, Stump)
  plate m, @[sheet], 0.08, 0.03, steps = 1, on = on * frame([0.0, 0.0, -0.225])
  if side notin Whole:
    let turn = float64(side * 36)
    m.look = RibLook
    tube m, @[around(turn, 3.06, 3), around(turn, 4.3, 1.08)], 0.085, 9, ends = OpenEnds
    lathe m, @[[0.15, 0.0], [0.12, 0.1], [0.001, 0.16]], 10,
      on = standing(around(turn, 3.1, 2.98), around(turn, 1, 0.7))

proc shutter(m: var Mesh; side: int) =
  let (low, off) = (Hinge[0], Hinge[1])
  let on = onRoof(side)
  m.look = look(Team, Shutter, side)
  plate m, @[softened(@[[-0.5, low], [0.5, low], [0.8, -0.78], [0.42, 0.98], [0.0, 1.1],
    [-0.42, 0.98], [-0.8, -0.78]], [0.05, 0.05, 0.3, 0.2, 0.3, 0.2, 0.3])], 0.05, 0.03, steps = 1,
    rim = RibLook, on = on * frame([0.0, 0.0, off + 0.03])
  m.look = RibLook
  tube m, @[[-0.5, low, off], [0.5, low, off]], 0.085, 8, ends = flatEnds(0.02), on = on

# -----------------------------------------------------------------------------
# The lamp

proc mast(m: var Mesh) =
  m.look = look(Pale, Hub)
  spun m, @[[0.4, 4.2], [1.02, 4.2], [1.02, 4.56], [0.86, 4.7], [0.5, 4.84], [0.42, 5.02]], 36, 0.06
  m.look = look(Brass, Neck)
  spun m, @[[0.66, 0.66], [0.66, 0.86], [0.42, 1.0], [0.4, 1.7], [0.6, 1.78], [0.6, 1.98],
    [0.4, 2.06], [0.4, 4.24]], 20, 0.04, 1
  spun m, @[[0.42, 4.98], [0.46, 5.1], [0.3, 5.18], [0.24, 5.5], [0.24, 5.9], [0.4, 5.98],
    [0.4, 6.1], [0.26, 6.2], [0.26, 6.36], [0.62, 6.6], [0.3, 6.7]], 24, 0.04, 1

proc spot(h: Hood; u, v: float64): V =
  let aside = (u * 2 - 1) * 1.4
  let up = 1.05 + v * 2.75
  let r = 1 + 0.1 * sin(v * PI) * cos(aside)
  result = [sin(aside) * r, Eye + cos(aside) * sin(up) * r, cos(aside) * cos(up) * r]

proc rayWidth(t: float64; k: Kept): float64 = 0.14 * (1 - t) + 0.012

proc lid(m: var Mesh) =
  let inner = look(Brass, Gills)
  m.look = look(Team, Part.Lid)
  cloth m, Hood(), 23, 12, 0.08, along = true, back = inner, rim = inner
  m.look = look(Gold, Ray)
  for i in -3..3:
    let aside = float64(i) * 0.36
    let way: V = [sin(aside), cos(aside) * sin(1.62), cos(aside) * cos(1.62)]
    let long = if i mod 2 != 0: 0.55 else: 0.85
    let middle: V = [0.0, Eye, 0.0]
    tube m, @[middle + way, middle + way * (1.1 + long)], curve(rayWidth), 7, 1, ends = OpenEnds

proc orbit(m: var Mesh; r, bead: float64) =
  ## A hoop round the lamp with three beads.
  m.look = look(Brass, Hoop)
  band m, ovalTrack(r), 0.05, 0.05, Around, 6, on = frame([0.0, Eye, 0.0])
  for i in 0..<3:
    m.look = look((if i == 1: Cream else: Gold), Hoop)
    ball m, around(float64(i * 130) + r * 40, Eye, r), bead * (if i == 1: 1.25 else: 0.9), 12

proc coreTower*(): Shape =
  var m = newMesh()
  m.heldBy ord(CoreBone.Foot): m.foot
  m.heldBy ord(CoreBone.Flame):
    flame m, @[[0.001, 1.92], [0.23, 2.22], [0.12, 2.66], [0.001, 3.02]], 14
  m.heldBy ord(Body):
    m.look = look(Plum, Hall)
    spun m, @[[2.4, 0.665], [0.001, 0.665]], Around, 0.001
  for side in 0..<Sides:
    m.heldBy ord(wallBone(side)): m.wall side
  m.heldBy ord(Ruin0): m.ruin 252, 1, 3
  m.heldBy ord(Ruin1): m.ruin 108, -1, 11
  m.pier 0, CoreBone.Pier, CoreBone.Pier
  for turn in [108.0, 252.0]: m.pier turn, Crown, Body
  m.heldBy ord(Body): m.underside
  m.heldBy ord(CoreBone.Jet):
    m.look = look(Lamp, Part.Jet)
    lathe m, @[[0.001, -5.4], [0.34, -3.9], [0.92, -2.1], [1.4, -0.7], [1.46, 0.0], [1.1, 0.5],
      [0.001, 0.62]], 22
  for side in 0..<Sides:
    m.heldBy ord(roofBone(side)): m.roof side
  m.heldBy ord(Gear):
    m.look = look(Brass, Cog)
    plate m, @[gear(14, 1.42, 0.2, 0)[0], oval(0.95, 28)[0]], 0.075, 0.025, steps = 1, back = false,
      on = looking([0.0, 4.42, 0.0], Up, [0.0, 0.0, -1.0])
  m.heldBy ord(Mast): m.mast
  m.heldBy ord(Head): lamp m, Eye, 0.99, 0.2, Brass
  m.heldBy ord(CoreBone.Lid): m.lid
  m.heldBy ord(RingA): m.orbit 1.42, 0.17
  m.heldBy ord(RingB): m.orbit 1.66, 0.13
  for side in 0..<Sides:
    m.heldBy ord(Petal0) + side: m.shutter side
  var bones: seq[ShapeBone] = @[]
  for b in CoreBone: bones.add bone($b, placeOf(b))
  result = m.shape(bones)
