## Things of metal, rubber and cardboard: the backfire, the double tap, the hot trail,
## the superball and the cardboard armour.

import pieces

type
  BackfirePaint {.pure.} = enum
    Steel, Copper, Drum, Strap, Mouth

  TapPaint {.pure.} = enum
    Glove, Cuff, Spring, Wood, Brass

  TrailPaint {.pure.} = enum
    Wood, Tar, Grip, Fire

  BallPaint {.pure.} = enum
    Rubber, Swirl, Net, Brass

  BoxPaint {.pure.} = enum
    Cardboard, Dark, Leg

template look(paint: BackfirePaint; part: int): Ink = ink(ord(paint), part)
template look(paint: TapPaint; part: int): Ink = ink(ord(paint), part)
template look(paint: TrailPaint; part: int): Ink = ink(ord(paint), part)
template look(paint: BallPaint; part: int): Ink = ink(ord(paint), part)
template look(paint: BoxPaint; part: int): Ink = ink(ord(paint), part)

const
  DrumLook = look(Drum, 1)
  DrumStrapLook = look(Strap, 2)
  DrumBoltLook = look(Copper, 3)
  PipeLook = look(Steel, 4)              ## the left pipe's; the right one's are one more
  BellLook = look(Copper, 6)
  MouthLook = look(Mouth, 8)

  BaseLook = look(TapPaint.Wood, 1)
  BaseBoltLook = look(TapPaint.Brass, 2)
  SpringLook = look(Spring, 3)
  CuffLook = look(Cuff, 4)
  FistLook = look(TapPaint.Glove, 5)
  ThumbLook = look(TapPaint.Glove, 6)

  StickLook = look(TrailPaint.Wood, 1)
  TarLook = look(Tar, 2)
  GripLook = look(Grip, 3)
  FlameLook = look(Fire, 4)
  SparkLook = look(Fire, 5)

  RubberLook = look(Rubber, 1)
  NetLook = look(Net, 3)
  KnotLook = look(Net, 4)
  HookLook = look(BallPaint.Brass, 5)

  CartonLook = look(Cardboard, 1)
  InsideLook = look(BoxPaint.Dark, 2)
  FlapLook = look(Cardboard, 2)          ## with the number of the part added
  LegLook = look(Leg, 7)

  PipeEnd: V = [0.29, 0.1, 0.46]
  PipeWay: V = [0.3, 0.62, 0.72]
  TrailEnd: V = [0.0, 0.02, 1.02]
  BallAt: V = [0.0, -0.44, 0.28]
  BallWide = 0.28
  CoilSteps = 90
  Flame: array[6, Spot] = [[0.001, -0.1], [0.7, 0], [1.0, 0.16], [0.92, 0.34], [0.5, 0.64],
    [0.001, 1]]

  BoxWide = 0.32
  BoxDeep = 0.21
  BoxAhead = 0.22
  BoxTop = 0.2
  BoxBottom = -0.3
  BoxHalf = 0.25

# -----------------------------------------------------------------------------
# Backfire

proc exhaust(m: var Mesh; side: int; s: float64) =
  func aside(p: V; s: float64): V = [p[0] * s, p[1], p[2]]
  m.look = PipeLook
  m.look.piece += side
  tube m, @[aside([0.13, 0.02, 0.1], s), aside([0.2, -0.09, 0.2], s), aside([0.25, -0.1, 0.33], s),
    aside([0.275, 0.0, 0.42], s), aside(PipeEnd, s)], 0.068, 20, 24, ends = OpenEnds
  let on = standing(aside([0.268, 0.045, 0.4], s), aside(PipeWay, s))
  m.look = BellLook
  m.look.piece += side
  lathe m, @[[0.07, 0], [0.085, 0.1], [0.128, 0.22], [0.15, 0.27], [0.152, 0.29], [0.136, 0.292],
    [0.118, 0.26]], 40, up = true, on = on
  m.look = MouthLook
  m.look.piece += side
  lathe m, @[[0.122, 0.27], [0.08, 0.14], [0.001, 0.12]], 40, on = on

proc backfire*(): Shape =
  var m = newMesh(DrumLook)
  lathe m, @[[0.001, -0.2], [0.1, -0.19], [0.14, -0.14], [0.14, 0.14], [0.1, 0.19], [0.001, 0.2]],
    36, round = 0.03, on = frame([0.0, 0.02, 0.06], [0.0, 0, 90], [1.0, 1.35, 0.9])
  m.look = DrumStrapLook
  for x in [-0.12, 0.12]:
    band m, ovalTrack(0.148, 0.135), 0.02, 0.035, 40, 8, 0.6,
      on = frame([x, 0.02, 0.06], [0.0, 0, 90])
  m.look = DrumBoltLook
  for x in [-0.12, 0.12]: bolt m, [x, 0.06, 0.2], [0.0, 0.3, 1], 0.03, hex = true, n = 12
  m.moving 1: m.exhaust 0, 1
  m.moving 2: m.exhaust 1, -1
  result = m.shape(partBones([[0.13, 0.02, 0.1], [-0.13, 0.02, 0.1]]))

# -----------------------------------------------------------------------------
# Double tap

proc doubleTap*(): Shape =
  var m = newMesh(BaseLook)
  plate m, box(0.13, 0.12), 0.055, 0.016, on = frame([0.0, 0.05, 0], [90.0, 0, 0])
  m.look = BaseBoltLook
  for x in [-0.085, 0.085]: bolt m, [x, 0.105, 0.075], Up, 0.022, n = 14
  m.moving 1:
    m.look = SpringLook
    var coil: seq[V] = @[]
    for i in 0..CoilSteps:
      let t = float64(i) / float64(CoilSteps)
      let turn = t * 4.5 * Tau
      coil.add [0.1 * sin(turn), 0.1 + 0.3 * t, 0.1 * cos(turn)]
    tube m, coil, 0.026, 9, CoilSteps
    m.look = CuffLook
    lathe m, @[[0.001, 0.385], [0.13, 0.39], [0.155, 0.425], [0.15, 0.53], [0.13, 0.56]], 36
    m.look = FistLook
    ball m, [0.0, 0.745, 0], [0.255, 0.265, 0.225], 44
    m.look = ThumbLook
    ball m, [0.215, 0.665, 0.125], [0.1, 0.155, 0.1], 26, [0.3, 1, 0.1]
  result = m.shape(partBones([[0.0, 0.1, 0]]))

# -----------------------------------------------------------------------------
# Hot trail

proc flame(m: var Mesh; at, up: V; wide, high: float64) =
  var profile: seq[Spot] = @[]
  for p in Flame: profile.add [p[0] * wide, p[1] * high]
  lathe m, profile, 26, up = true, on = standing(at, up)

proc hotTrail*(): Shape =
  var m = newMesh(StickLook)
  sweep m, boxRim(0.075, 0.075, 0.016), @[[0.0, 0, -0.32], [0.0, 0, 0.5],
    [0.0, 0, TrailEnd[2] - 0.04]], ends = flatEnds(0.016), up = Up
  m.look = TarLook
  ball m, [0.0, 0, TrailEnd[2]], [0.125, 0.125, 0.16], 36, [0.0, 0, 1]
  m.look = GripLook
  band m, boxTrack(0.1, 0.1, 0.03), 0.022, 0.07, 36, 8, 0.6, on = frame([0.0, 0, 0], [90.0, 0, 0])
  m.moving 1:
    m.look = FlameLook
    m.flame TrailEnd, Up, 0.21, 0.86
    m.look = SparkLook
    m.flame TrailEnd + [0.07, 0.02, 0.0], [0.58, 0.81, 0], 0.12, 0.5
  result = m.shape(partBones([TrailEnd]))

# -----------------------------------------------------------------------------
# Superball

proc superball*(): Shape =
  ## In its net.
  let knot: V = [0.0, -0.11, 0.15]
  var m = newMesh()
  m.moving 1:
    m.look = RubberLook
    ball m, BallAt, BallWide, 52, [0.3, 1, 0.2]
  m.look = NetLook
  for i in 0..<6:
    let turn = float64(i) / 6 * Tau + 0.3
    let way: V = [sin(turn), 0.0, cos(turn)]
    tube m, @[BallAt + way * (BallWide * 0.86) + [0.0, BallWide * 0.58, 0],
      BallAt + way * (BallWide * 0.5) + [0.0, BallWide, 0], knot], 0.019, 9, 8, ends = OpenEnds
  m.look = KnotLook
  ball m, knot, [0.055, 0.05, 0.055], 16
  tube m, @[knot, [0.0, -0.05, 0.09], [0.0, 0, 0.03]], 0.026, 9, 8
  m.look = HookLook
  band m, ovalTrack(0.055), 0.02, 0.02, 24, 8, on = frame([0.0, 0, 0.045], [0.0, 90, 0])
  result = m.shape(partBones([BallAt]))

proc bouncingBall*(): Shape =
  var m = newMesh(RubberLook)
  ball m, [0.0, 0, 0], 1, 60, [0.3, 1, 0.2]
  result = m.shape

# -----------------------------------------------------------------------------
# Cardboard armour

proc flap(m: var Mesh; part: int; long, wide: float64; on: Frame) =
  ## Hangs from its upper edge outwards; there it is a little narrower.
  m.moving part:
    m.look = FlapLook
    m.look.piece += part
    var outline = box(wide, long / 2)
    for p in mitems(outline[0]):
      if p[1] > 0: p[0] = p[0] * 0.94
      p[1] = p[1] + long / 2
    plate m, outline, 0.018, 0.012, steps = 1, on = on

proc cardboardArmour*(): Shape =
  var m = newMesh(CartonLook)
  stone m, @[side([1.0, 0, 0], BoxWide), side([-1.0, 0, 0], BoxWide), side([0.0, 0, 1], BoxDeep),
    side([0.0, 0, -1], BoxDeep), side([0.0, -1, 0], BoxHalf), side([0.0, 1, 0], BoxHalf)], 0.022, 1,
    @[Up, Up, Up, Up, Up, Up], on = frame([0.0, (BoxTop + BoxBottom) / 2, BoxAhead])
  m.look = InsideLook
  m.tub [ring(BoxWide * 1.3, BoxDeep * 1.3, BoxTop + 0.004, BoxAhead),
    ring(0.02, 0.02, BoxTop + 0.002, BoxAhead)], 4
  m.flap 1, 0.27, BoxDeep - 0.01, looking([BoxWide - 0.01, BoxTop, BoxAhead], [1.0, 0, 0])
  m.flap 2, 0.27, BoxDeep - 0.01, looking([0.01 - BoxWide, BoxTop, BoxAhead], [-1.0, 0, 0])
  m.flap 3, 0.2, 0.3, looking([0.0, BoxTop, 0.42], [0.0, 0, 1])
  m.flap 4, 0.2, 0.3, looking([0.0, BoxTop, 0.02], [0.0, 0, -1])
  for (part, x) in [(5, 0.15), (6, -0.15)]:
    m.moving part:
      m.look = LegLook
      if x < 0: m.look.piece += 1
      tube m, @[[x, BoxBottom + 0.02, BoxAhead], [x, -0.42, BoxAhead], [x, -0.45, 0.32]], 0.05, 6, 4
  result = m.shape(partBones([[BoxWide, BoxTop, BoxAhead], [-BoxWide, BoxTop, BoxAhead],
    [0.0, BoxTop, 0.43], [0.0, BoxTop, 0.01], [0.15, BoxBottom, BoxAhead],
    [-0.15, BoxBottom, BoxAhead]]))
