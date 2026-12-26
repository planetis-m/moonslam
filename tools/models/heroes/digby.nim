## Digby's body: a mole with a star for a nose, a miner's helmet, a digging paw,
## and an engine with a drill where the other one was.

import ../../../rig/heroes/digby_figure
import ".."/[clay, forms, outlines]
import digby_things

type
  Tuft = object
    ## Fur that sticks out at the edge of the face, on both sides of it.
    round, high: float64       ## in degrees, and where it grows
    long, wide, off, aside: float64

  Middle = object
    ## The belly and the trousers together.
    belly, trousers: Solid

  Vest = object
    belly: Solid

const
  FaceLook = look(Fur, 1)
  MuzzleLook = look(Pale, 2)
  StarLook = look(Skin, 3)
  TeethLook = look(Cream, 4)
  TuftLook = look(Fur, 5)
  GogglesLook = look(Brass, 6)
  GlassLook = look(Lens, 7)
  StrapLook = look(Leather, 8)
  WhiskerLook = look(Rubber, 9)
  HelmetLook = look(Enamel, 10)
  BrimLook = look(Enamel, 11)
  HelmetBandLook = look(Leather, 12)
  CombLook = look(Enamel, 13)
  LampcaseLook = look(Brass, 14)
  LampLook = look(Lamp, 15)
  CandleLook = look(Cream, 16)
  WickLook = look(Rubber, 17)
  CardLook = look(Cream, 18)
  CableLook = look(Rubber, 19)
  BatteryLook = look(Leather, 20)
  LinerLook = look(Leather, 21)
  BellyLook = look(Pale, 25)
  VestLook = look(Team, 26)
  ArmholeLook = look(Team, 27)
  BeltLook = look(Leather, 28)
  BrassLook = look(Brass, 29)
  TrousersLook = look(Canvas, 30)
  TailLook = look(Skin, 31)
  WellyLook = look(Welly, 32)
  BootLook = look(Boot, 33)
  SoleLook = look(Rubber, 34)
  TurnupLook = look(Canvas, 35)
  WellyTopLook = look(Cream, 35)
  ArmLook = look(Fur, 40)
  CuffLook = look(Leather, 41)
  CompassLook = look(Brass, 42)
  DialLook = look(Cream, 43)
  PawLook = look(Skin, 44)
  ClawLook = look(Claw, 45)
  SleeveLook = look(Leather, 46)
  EngineLook = look(Enamel, 47)
  FinLook = look(Iron, 48)
  PipeLook = look(Brass, 49)
  TankLook = look(Team, 50)
  StarterLook = look(Iron, 51)
  CordLook = look(Cream, 52)
  HandleLook = look(Leather, 53)
  JointLook = look(Iron, 54)
  PlugLook = look(Cream, 57)
  MapLook = look(Cream, 60)
  TieLook = look(Leather, 61)
  LunchboxLook = look(Steel, 62)
  MugLook = look(Cream, 63)
  CageLook = look(Iron, 64)
  CanaryLook = look(Feather, 65)
  BeakLook = look(Boot, 66)

  Still: V = [0.0, 0.0, 0.0]
  Lathed = 0.7                 ## how fine the turned things are

  NoseAt: V = [0.0, 1.475, 0.905]
  NoseWay: V = [0.0, 0.3, 1.0]
  GogglesAt: V = [0.19, 1.71, 0.478]
  GogglesWay: V = [0.17, 0.36, 1.0]
  GogglesWide = 0.138

  HelmetWide = 0.435
  HelmetHigh = 0.4
  HelmetDeep = 1.05            ## as many times as deep as wide
  LampAt: V = [0.0, 0.17, 0.435]
  LampWay: V = [0.0, 0.42, 1.0]
  LampWide = 0.175
  CardTurn = -58.0

  LegWide = 0.33
  LeftElbow = -0.26            ## down from the shoulder
  LeftWrist = LeftElbow - 0.2
  RightElbow = -0.36
  RightWrist = RightElbow - 0.26
  EngineAt = RightElbow - 0.17
  TankAt: V = [-0.01, RightElbow + 0.06, 0.292]
  CordWay = 66.0               ## the drill arm's lean from the body, in degrees

  MapAt: V = [0.0, 0.566, -0.762]
  LunchboxAt: V = [0.64, 0.49, -0.44]
  MugAt: V = [-0.655, 0.485, -0.44]
  CageAt: V = [0.53, 0.462, 0.57]
  CageBars = 9

  Tufts = [
    Tuft(round: 62, high: 1.2, long: 0.15, wide: 0.066, off: 0.085, aside: 0.05),
    Tuft(round: 73, high: 1.24, long: 0.21, wide: 0.08, off: 0.105, aside: 0.05),
    Tuft(round: 85, high: 1.26, long: 0.26, wide: 0.085, off: 0.12, aside: 0.045),
    Tuft(round: 98, high: 1.27, long: 0.23, wide: 0.076, off: 0.135, aside: 0.05),
    Tuft(round: 111, high: 1.28, long: 0.29, wide: 0.088, off: 0.15, aside: 0.03),
    Tuft(round: 125, high: 1.28, long: 0.25, wide: 0.08, off: 0.16, aside: 0.04),
    Tuft(round: 139, high: 1.28, long: 0.3, wide: 0.09, off: 0.165, aside: 0.02),
    Tuft(round: 153, high: 1.28, long: 0.25, wide: 0.08, off: 0.165, aside: 0.03),
    Tuft(round: 166, high: 1.28, long: 0.31, wide: 0.088, off: 0.165, aside: 0.01),
    Tuft(round: 180, high: 1.28, long: 0.26, wide: 0.08, off: 0.165, aside: 0),
    Tuft(round: 67, high: 1.36, long: 0.17, wide: 0.07, off: 0.07, aside: 0.05),
    Tuft(round: 79, high: 1.41, long: 0.2, wide: 0.078, off: 0.075, aside: 0.05),
    Tuft(round: 92, high: 1.44, long: 0.22, wide: 0.078, off: 0.085, aside: 0.045),
    Tuft(round: 105, high: 1.42, long: 0.2, wide: 0.074, off: 0.1, aside: 0.05),
    Tuft(round: 118, high: 1.41, long: 0.24, wide: 0.08, off: 0.115, aside: 0.03),
    Tuft(round: 132, high: 1.4, long: 0.2, wide: 0.074, off: 0.12, aside: 0.04),
    Tuft(round: 146, high: 1.4, long: 0.25, wide: 0.08, off: 0.125, aside: 0.02),
    Tuft(round: 160, high: 1.4, long: 0.21, wide: 0.074, off: 0.125, aside: 0.02),
    Tuft(round: 173, high: 1.4, long: 0.24, wide: 0.072, off: 0.125, aside: 0.01)]
  CuffTufts = [0.13, 0.16, 0.115, 0.15]

  Fingers: array[4, V] = [[-0.218, -0.405, 0.1], [-0.075, -0.456, 0.115],
    [0.075, -0.458, 0.115], [0.22, -0.402, 0.1]]  ## ahead, down, and how long
  ClawLong = [0.88, 1.02, 0.5, 0.94]
  BrokenClaw = 2

  Fins: array[17, Spot] = [[0.125, 0.18], [0.125, 0.245], [0.092, 0.252], [0.092, 0.275],
    [0.144, 0.28], [0.144, 0.306], [0.092, 0.311], [0.092, 0.334], [0.146, 0.339],
    [0.146, 0.365], [0.092, 0.37], [0.092, 0.393], [0.142, 0.398], [0.142, 0.424],
    [0.108, 0.436], [0.104, 0.462], [0.001, 0.466]]
  Exhausts: array[2, array[5, V]] = [
    [[0.05, 0.02, 0.32], [0.16, 0.03, 0.345], [0.235, 0.13, 0.35], [0.255, 0.31, 0.355],
      [0.268, 0.44, 0.41]],
    [[0.05, -0.03, 0.25], [0.21, -0.04, 0.25], [0.338, 0.07, 0.235], [0.365, 0.25, 0.23],
      [0.38, 0.37, 0.275]]]

func mirrored(p: V; s: float64): V = [p[0] * s, p[1], p[2]]

func squared(x: float64): float64 = x * x

proc tapering(t: float64; k: Kept): float64 =
  mix(k.numbers[0], k.numbers[1], pow(t, k.numbers[2]))

proc taper(a, b: float64; power = 1.0): Curve = curve(tapering, @[a, b, power])

proc tuftWidth(t: float64; k: Kept): float64 =
  if t < 0.28: mix(0.75, 1, smooth(0, 0.28, t)) else: pow(max(0, 1 - (t - 0.28) / 0.72), 0.9)

# -----------------------------------------------------------------------------
# The head

proc snoutHatch(p: V; k: Kept): float64 =
  ## Round a line through the snout.
  arctan2(p[0], (p[1] - 1.47) * 0.928 + (p[2] - 0.9) * 0.371) * 0.4

proc snoutLength(p: V; k: Kept): float64 = (p[1] - 1.47) * 0.371 - (p[2] - 0.9) * 0.928

proc depth(p: V; k: Kept): float64 = -p[1]

proc nose(c: var Clay) =
  c.part StarLook, rings(NoseAt), pen = 0.42
  c.fit Nose:
    let ahead = unit(NoseWay)
    let aside: V = [1.0, 0.0, 0.0]
    let up = cross(ahead, aside)
    ball m, NoseAt - ahead * 0.016, [0.092, 0.088, 0.062], 28, ahead
    for i in 0..<13:
      let turn = float64(i) / 13 * Tau
      let isOdd = i mod 2 == 1
      let long = 0.166 + 0.016 * cos(turn) + 0.014 * cos(turn * 2) + (if isOdd: 0.01 else: -0.008)
      let lift = if isOdd: 0.04 else: 0.008
      var line: seq[V] = @[]
      for (a, r, off) in [(turn, 0.066, -0.006), (turn, 0.112, 0.008 + lift * 0.35),
          (turn + 0.07, long, lift)]:
        line.add NoseAt + (ahead * off + (aside * (sin(a) * r) + up * (cos(a) * r)))
      tube m, line, taper(0.034, 0.0165), n = 10, steps = 6

proc face(c: var Clay) =
  c.part FaceLook, field(snoutHatch), u = field(snoutLength), res = Fine * 1.3
  c.egg Head, [0.0, 1.56, 0.06], [0.49, 0.46, 0.45]
  for s in [1.0, -1.0]: c.ball Head, [0.27 * s, 1.37, 0.17], 0.23, k = 0.14
  c.egg Head, [0.0, 1.2, 0.275], [0.295, 0.185, 0.235], k = 0.13
  c.part MuzzleLook, field(snoutHatch), u = field(snoutLength)
  for s in [1.0, -1.0]: c.ball Head, [0.112 * s, 1.365, 0.455], 0.147, k = 0.05
  c.limb Head, [0.0, 1.45, 0.38], [0.0, 1.462, 0.62], 0.185, 0.125, k = 0.08
  c.limb Nose, [0.0, 1.462, 0.62], [0.0, 1.468, 0.835], 0.125, 0.084, k = 0.04
  c.nose
  c.part TeethLook, towards([1.0, 0.0, 0.0]), pen = 0.4
  c.fit Head:
    for (x, high, lean) in [(0.05, 0.07, -3.0), (-0.049, 0.06, 4.0)]:
      let (low, top) = (0.045 * 1.1, 0.045 * 0.92)
      plate m, @[@[[-low, -high], [low, -high], [top, high], [-top, high]]], 0.021, 0.012, 0.02,
        on = frame([x, 1.262 - high, 0.535], [-6.0, 0, lean])
  c.part WhiskerLook, pen = 0.16
  c.fit Head:
    for s in [1.0, -1.0]:
      for i in 0..<3:
        let k = float64(i)
        let y = 1.405 - k * 0.04
        tube m, @[[0.215 * s, y, 0.53], [(0.36 + k * 0.01) * s, y + 0.04 - k * 0.03,
          0.56 - k * 0.03], [(0.55 - k * 0.03) * s, y + 0.025 - k * 0.075, 0.51 - k * 0.05]],
          taper(0.0068, 0.0068 * 0.3), n = 6, steps = 8

proc goggles(c: var Clay) =
  const R = GogglesWide
  for s in [1.0, -1.0]:
    let on = standing(mirrored(GogglesAt, s), mirrored(GogglesWay, s))
    c.part GogglesLook
    c.fit Head:
      lathe m, @[[R + 0.014, -0.09], [R + 0.036, -0.07], [R + 0.036, 0.004], [R + 0.024, 0.016],
        [R + 0.024, 0.042], [R - 0.004, 0.05], [R - 0.012, 0.004]], 41, 0.008, Lathed, on = on
    c.part GlassLook, pen = 0.3
    c.fit Head:
      lathe m, @[[R, 0.008], [R * 0.72, 0.028], [R * 0.38, 0.038], [0.001, 0.042]], 38,
        fine = Lathed, on = on
  c.part BrassLook
  c.fit Head:
    band m, ovalTrack(0.034, 0.016), 0.013, 0.022, 15, 8,
      on = frame([0.0, 1.737, 0.548], [70.0, 0, 0])
  c.part StrapLook, towards([0.0, 1.0, 0.1]), pen = 0.45
  c.fit Head:
    band m, ovalTrack(0.472, 0.432), 0.014, 0.044, 48, 10, 0.55, 0.075, 0.925,
      frame([0.0, 1.71, 0.055], [-4.0, 0, 0])

proc faceTufts(c: var Clay) =
  c.part TuftLook
  var m = newMesh()
  let (head, chest) = (c.at(Head), c.at(Chest))
  for s in [1.0, -1.0]:
    for t in Tufts:
      if t.round != 180 or s > 0:
        let turn = radians(t.round) * s
        let wide = sqrt(1 - min(0.6, squared((t.high - 1.56) / 0.46)))
        let away: V = [sin(turn), 0.0, cos(turn)]
        let aside: V = [cos(turn) * s, 0.0, -sin(turn) * s]
        let root: V = [0.49 * wide * away[0] * 0.88, t.high, 0.06 + 0.45 * wide * away[2] * 0.88]
        func spot(root, away, aside: V; off, down, side: float64): V =
          root + ([away[0] * off, -down, away[2] * off] + aside * side)
        lock m, bezier(root, spot(root, away, aside, t.off * 0.75, 0, 0),
          spot(root, away, aside, t.off * 1.05, t.long * 0.45, 0),
          spot(root, away, aside, t.off * 0.94, t.long, t.aside)), t.wide, away, curve(tuftWidth),
          0.4, nu = 8, nv = 10, pen = 0.4,
          hang = (if t.high < 1.3: hang(@[head, chest], @[(0.1, 1.5)]) else: hang(@[head]))
  c.exact m

# -----------------------------------------------------------------------------
# The helmet

func onHelmet(turn, share, y: float64): V =
  ## `share` of the way from the middle to the edge; `turn` in radians.
  [sin(turn) * share, y, cos(turn) * share * HelmetDeep]

proc aroundUp(p: V; k: Kept): float64 = size(p[0], p[2])

proc combWidth(t: float64; k: Kept): float64 =
  k.numbers[0] * pow(sin(PI * (0.06 + 0.88 * t)), 0.35)

proc shell(c: var Clay) =
  const R = HelmetWide
  let deeper: V = [1.0, 1.0, HelmetDeep]
  c.part HelmetLook, pen = 0.6
  c.fit Head:
    var profile: seq[Spot] = @[[R - 0.03, -0.02], [R, -0.015]]
    for i in 0..<8:
      let up = float64(i) / 7 * PI * 0.5
      profile.add [max(0.001, R * cos(up)), HelmetHigh * sin(up) + 0.01]
    lathe m, profile, 72, on = frame(Still, Still, deeper)
  c.part LinerLook, field(aroundUp), pen = 0.4
  c.fit Head:
    lathe m, @[[0.001, 0.02], [R - 0.09, 0.015], [R - 0.02, -0.01]], 41, fine = Lathed,
      on = frame([0.0, 0.0, 0.01], Still, deeper)
  c.part BrimLook, pen = 0.6
  c.fit Head:
    lathe m, @[[R - 0.03, -0.014], [R + 0.075, -0.026], [R + 0.115, -0.034], [R + 0.115, -0.014],
      [R + 0.02, 0.014]], 72, 0.009, Lathed,
      on = frame([0.0, 0.0, 0.03], [2.0, 0, 0], [1.0, 1.0, 1.1])
  c.part HelmetBandLook, towards(Up)
  c.fit Head:
    band m, ovalTrack(R + 0.002, (R + 0.002) * HelmetDeep), 0.012, 0.036, 72, 10, 0.5,
      on = frame([0.0, 0.06, 0.0])
  c.part CombLook, pen = 0.3
  c.fit Head:
    for (x, wide, high) in [(0.0, 0.05, 0.034), (0.2, 0.026, 0.02), (-0.2, 0.026, 0.02)]:
      let size = sqrt(1 - squared(x / R))
      var line: seq[V] = @[]
      for i in 0..10:
        let turn = radians(mix(-66, (if x != 0: 58.0 else: 40.0), float64(i) / 10))
        line.add [x, cos(turn) * HelmetHigh * size + 0.012, sin(turn) * R * HelmetDeep * size]
      tube m, line, curve(combWidth, @[wide]), 12, 22, high / wide, up = [0.0, 1.0, 0.001]

proc lamp(c: var Clay) =
  const R = LampWide
  let on = standing(LampAt, LampWay)
  c.part LampcaseLook
  c.fit Head:
    lathe m, @[[0.001, -0.155], [0.08, -0.145], [0.13, -0.095], [R - 0.006, -0.02], [R, 0.03],
      [R + 0.026, 0.036], [R + 0.026, 0.064], [R - 0.008, 0.072], [R - 0.016, 0.044]], 52, 0.012,
      Lathed, on = on
    for s in [1.0, -1.0]:
      bolt m, LampAt + [(R + 0.004) * s, 0.02, -0.01], [s, 0.1, 0.1], 0.032, n = 14
  c.part LampLook, pen = 0.35
  c.fit Head:
    lathe m, @[[R - 0.012, 0.05], [R * 0.8, 0.078], [R * 0.45, 0.1], [0.001, 0.108]], 45, on = on
  c.part CableLook, pen = 0.4
  c.fit Head:
    tube m, @[[0.05, 0.27, 0.33], [0.105, 0.385, 0.2], [0.115, 0.415, 0.02], [0.105, 0.36, -0.22],
      [0.075, 0.24, -0.375], [0.045, 0.15, -0.455]], 0.0145, 8, 22
  c.part BatteryLook, towards([0.0, 1.0, 0.2])
  c.slab Head, [0.0, 0.095, -0.475], [0.1, 0.068, 0.045], 0.022, rot = [-8.0, 0, 0]
  c.part BrassLook
  c.fit Head:
    for s in [1.0, -1.0]: ball m, [0.045 * s, 0.168, -0.465], 0.018, 12

proc candle(c: var Clay) =
  let foot = onHelmet(radians(60), 0.497, 0)
  func beside(foot: V; r, turn, y: float64): V =
    [foot[0] + sin(turn) * r, y, foot[2] + cos(turn) * r]
  c.part CandleLook, pen = 0.45
  c.fit Head:
    lathe m, @[[0.105, -0.012], [0.102, 0.006], [0.076, 0.018], [0.0585, 0.034], [0.056, 0.09],
      [0.055, 0.168], [0.049, 0.182], [0.036, 0.178], [0.001, 0.164]], 28, fine = Lathed,
      on = frame(foot)
    for (turn, low, drop) in [(0.5, 0.075, 0.018), (1.7, 0.115, 0.015), (-0.9, 0.12, 0.016),
        (3.0, 0.09, 0.015)]:
      tube m, @[beside(foot, 0.046, turn, 0.176), beside(foot, 0.057, turn, 0.165),
        beside(foot, 0.058, turn, low + 0.02), beside(foot, 0.06, turn, low)],
        taper(drop * 0.7, drop), 8, 8
  c.part WickLook, pen = 0.3
  c.fit Head:
    tube m, @[beside(foot, 0, 0, 0.16), beside(foot, 0.003, 1, 0.205),
      beside(foot, 0.018, 1.6, 0.232)], 0.0085, 6, 4

proc helmet(c: var Clay) =
  c.framed frame([0.012, 1.885, -0.05], [-18.0, 0, 3]):
    c.shell
    c.lamp
    c.candle
    let turn = radians(CardTurn)
    let ahead = onHelmet(turn, 1, 0.36)
    c.part CardLook, pen = 0.4
    c.fit Card:
      plate m, box(0.088, 0.122), 0.0055, 0.004, 0.02,
        on = looking(onHelmet(turn, 0.478, 0.15), ahead, [0.2, 1.0, 0.1])

# -----------------------------------------------------------------------------
# The body

proc bellyHatch(p: V; k: Kept): float64 = arctan2(p[0], p[2]) * 0.5

proc vestHatch(p: V; k: Kept): float64 = arctan2(p[0], -p[2]) * 0.5

proc at(m: Middle; p: V): float64 = min(m.belly.at(p), m.trousers.at(p))

proc spot(s: Vest; u, v: float64): V =
  ## From one edge round the back to the other, and up from the hem.
  let middle: V = [0.0, 0.9, -0.03]
  func way(turn, up: float64): V = [sin(turn) * cos(up), sin(up), -cos(turn) * cos(up)]
  let across = u * 2 - 1
  let far = abs(across) * (1.7 - 0.7 * abs(across))
  let turn = radians(-(if across < 0: -far else: far) * mix(139, 150, smooth(0, 0.5, v)) *
    mix(1, 0.93, smooth(0.55, 1, v)))
  let hem = 0.69 + 0.15 * pow(max(0, (far - 0.83) / 0.17), 1.9) + 0.012 * sin(turn * 5) * (1 - far)
  var low = -0.4
  for i in 0..<5:
    low = arcsin(max(-0.9, (hem - middle[1]) / s.belly.lifted(middle, way(turn, low), 0.66)))
  let to = way(turn, mix(low, radians(74), v))
  result = middle + to * (s.belly.lifted(middle, to, 0.66) + 0.032 + 0.014 * (1 - v))

proc trunk(c: var Clay) =
  c.part BellyLook, field(bellyHatch), u = field(depth), res = Fine * 1.5
  c.egg Waist, [0.0, 0.75, 0.0], [0.685, 0.42, 0.625]
  c.egg Chest, [0.0, 1.06, -0.04], [0.51, 0.26, 0.44], k = 0.22
  c.egg Belly, [0.0, 0.77, 0.24], [0.47, 0.35, 0.45], k = 0.2
  let (belly, fur) = (c.skin, c.last)
  c.part TrousersLook, towards([0.5, 0.8, 0.3]), res = Fine * 1.3
  c.egg Hips, [0.0, 0.485, -0.01], [0.66, 0.235, 0.605]
  for (thigh, s, knee) in [(ThighL, 1.0, 0.37), (ThighR, -1.0, 0.34)]:
    c.limb thigh, [0.28 * s, 0.44, 0.0], [0.322 * s, knee, 0.015], 0.235, 0.202, k = 0.07
    c.can thigh + 1, [LegWide * s, knee - 0.04, 0.008], 0.05, 0.198, 0.202, 0.02, k = 0.05
  let (trousers, cloth) = (c.skin, c.last)
  c.part TurnupLook
  c.fit ShinR:
    band m, ovalTrack(0.217), 0.018, 0.036, 41, 10, 0.6,
      on = frame([-LegWide, 0.268, 0.008], [2.0, 0, 0])
  c.part VestLook, field(vestHatch), pen = 0.55
  c.fit Chest, fur:
    cloth m, Vest(belly: belly), 52, 22, 0.034, square = true, corners = true
  let middle = Middle(belly: belly, trousers: trousers)
  c.part BeltLook
  c.fit Hips, cloth:
    strap m, middle, [0.0, 0.61, 0.0], [0.0, 1.0, 0.08], 0.05, 0.015, 65, 10, 0.012, 0.4, 0.78
  c.part BrassLook
  c.fit Hips:
    let away = middle.lifted([0.0, 0.564, 0.0], [0.0, 0.0, 1.0], 0.68) + 0.04
    buckle m, Frame(x: [1.0, 0.0, 0.0], y: unit([0.0, 0.06, 1.0]), z: unit([0.0, -1.0, 0.06]),
      at: [0.0, 0.564, away]), 0.082, 0.07, 0.017, 28
  c.part TailLook, towards([0.0, 0.1, 1.0])
  c.limb Tail0, [0.0, 0.41, -0.54], [0.0, 0.405, -0.77], 0.094, 0.071
  c.limb Tail1, [0.0, 0.405, -0.77], [0.0, 0.47, -0.95], 0.071, 0.038, k = 0.02

proc boot(c: var Clay; shin: Bone; s: float64) =
  ## A rubber one on the left, a leather one on the right.
  let (foot, toe) = (shin + 1, shin + 2)
  let isWelly = s > 0
  let (x, wide) = (LegWide * s, (LegWide + 0.024) * s)
  c.part (if isWelly: WellyLook else: BootLook), towards([0.0, 1.0, -0.35]), pen = 0.55,
    res = Fine * 1.15
  if isWelly: c.can shin, [x, 0.24, 0.005], 0.09, 0.184, 0.219, 0.03
  else: c.can shin, [x, 0.2, 0.005], 0.06, 0.184, 0.192, 0.03
  c.egg foot, [wide, 0.152, 0.05], [0.195, 0.145, 0.272], k = 0.09
  c.ball toe, [wide, 0.155, 0.24], 0.193, k = 0.06
  c.slab foot, [x, -0.13, 0.08], [0.5, 0.17, 0.6], 0.01, k = 0.03, melt = Cuts
  let leather = c.last
  c.part SoleLook, towards([0.0, 0.2, 1.0]), pen = 0.6
  c.fit foot, leather:
    band m, ovalTrack(0.164, 0.305), 0.056, 0.048, 45, 12, 0.5, on = frame([wide, 0.044, 0.078])
    plate m, oval(0.158, 31, 0.3), 0.012, 0.004,
      on = looking([wide, 0.018, 0.078], [0.0, -1.0, 0.0], [0.0, 0.0, 1.0])
  if isWelly:
    c.part WellyTopLook
    c.fit shin:
      band m, ovalTrack(0.226), 0.026, 0.031, 45, 10, 0.8,
        on = frame([x, 0.306, 0.008], [-3.0, 0, 3])

# -----------------------------------------------------------------------------
# The arms, each in the frame of its own shoulder

proc armHatch(p: V; k: Kept): float64 = arctan2(p[2], p[0]) * 0.16

proc furryArm(c: var Clay; shoulder: Bone; elbow, stop, wide, wrist: float64) =
  let upper = shoulder + 1
  c.part ArmLook, field(armHatch), u = field(depth), res = Fine * 1.15
  c.ball shoulder, [-0.03, 0.0, 0.0], 0.17, k = 0.05
  c.limb upper, Still, [0.0, elbow, 0.0], 0.162, wide
  c.limb upper + 1, [0.0, elbow, 0.0], [0.0, stop, 0.0], wide, wrist, k = 0.05
  c.part ArmholeLook
  c.fit shoulder:
    band m, ovalTrack(0.172), 0.026, 0.036, 34, 10, 0.8, on = frame([-0.015, -0.055, 0.0])

proc cuff(c: var Clay) =
  c.part TuftLook
  c.fit ForeL:
    for i in 0..<13:
      let turn = (float64(i) + 0.3) / 13 * Tau
      let away: V = [sin(turn), 0.0, cos(turn)]
      let root: V = [away[0] * 0.15, LeftWrist + 0.1 - float64(i mod 2) * 0.02, away[2] * 0.15]
      func spot(root, away: V; off, down, side: float64): V =
        root + [away[0] * off + away[2] * side, -down, away[2] * off - away[0] * side]
      let long = CuffTufts[i mod 4]
      lock m, bezier(root, spot(root, away, 0.036, 0.01, 0), spot(root, away, 0.056, long * 0.5, 0),
        spot(root, away, 0.044, long, 0.018)), 0.05, away, curve(tuftWidth), 0.4, nu = 6, nv = 8,
        pen = 0.36
  c.part CuffLook, towards(Up)
  c.fit ForeL:
    band m, ovalTrack(0.145, 0.155), 0.026, 0.044, 34, 10, 0.6,
      on = frame([0.0, LeftWrist - 0.02, 0.0])
  let on = standing([0.162, LeftWrist - 0.018, 0.0], [1.0, 0.15, 0.0])
  c.part CompassLook
  c.fit ForeL:
    lathe m, @[[0.07, -0.01], [0.088, 0.004], [0.088, 0.03], [0.07, 0.038], [0.066, 0.026]], 28,
      0.008, Lathed, on = on
  c.part DialLook, pen = 0.3
  c.fit ForeL:
    lathe m, @[[0.069, 0.026], [0.04, 0.034], [0.001, 0.037]], 24, fine = Lathed, on = on

proc paw(c: var Clay) =
  const Wrist = LeftWrist
  c.part PawLook, towards(Up), pen = 0.55
  c.egg HandL, [-0.012, Wrist - 0.262, 0.005], [0.14, 0.25, 0.305]
  c.can HandL, [0.0, Wrist - 0.05, 0.0], 0.05, 0.136, 0.146, 0.02, k = 0.07
  for f in Fingers:
    c.limb MittL, [-0.012, Wrist + f[1], f[0]], [-0.034, Wrist + f[1] - f[2], f[0] * 1.13], 0.09,
      0.082, k = 0.028
  c.limb ThumbL, [-0.03, Wrist - 0.18, 0.245], [-0.08, Wrist - 0.29, 0.375], 0.082, 0.072, k = 0.034
  c.part ClawLook, towards(Up), pen = 0.5
  c.fit MittL:
    for i in 0..<Fingers.len:
      let f = Fingers[i]
      let root: V = [-0.03, Wrist + f[1] - f[2] + 0.02, f[0] * 1.13]
      let long = ClawLong[i]
      tube m, @[root, root + [0.021, -0.115 * long, f[0] * 0.1],
        root + [-0.005, -0.225 * long, f[0] * 0.17], root + [-0.066, -0.325 * long, f[0] * 0.2]],
        (if i == BrokenClaw: taper(0.073, 0.05) else: taper(0.073, 0.014, 1.4)), 12, 11, 0.72,
        up = [1.0, 0.0, 0.0]
  c.part ClawLook, towards(Up), pen = 0.5
  c.fit ThumbL:
    tube m, @[[-0.076, Wrist - 0.28, 0.362], [-0.092, Wrist - 0.372, 0.44],
      [-0.132, Wrist - 0.465, 0.478]], taper(0.061, 0.015, 1.3), 12, 8, 0.75, up = [1.0, 0.0, 0.0]

proc dents(p: V; k: Kept): float64 =
  ## Two in the tank.
  proc dent(p, at: V; wide: float64): float64 =
    exp(-(squared(p[0] - at[0]) + squared(p[1] - at[1]) + squared(p[2] - at[2])) / wide)
  result = 0.026 * dent(p, [0.09, TankAt[1] - 0.05, 0.385], 0.0026) +
    0.016 * dent(p, [-0.1, TankAt[1] + 0.06, 0.375], 0.0014)

proc pipeWidth(t: float64; k: Kept): float64 = mix(0.043, 0.049, smooth(0.5, 1, t))

proc cylinder(c: var Clay) =
  ## With its fins, the plug and its cable, and the exhausts.
  let on = standing([-0.03, EngineAt - 0.005, 0.0], [0.0, 0.0, 1.0])
  c.part FinLook, pen = 0.4
  c.fit Engine:
    var profile: seq[Spot] = @[]
    for p in Fins: profile.add p
    lathe m, profile, 31, 0.005, 0.3, on = on
  c.part PlugLook, pen = 0.35
  c.fit Engine:
    lathe m, @[[0.034, 0.456], [0.034, 0.49], [0.022, 0.497], [0.022, 0.535], [0.001, 0.548]], 14,
      0.006, 0.4, on = on
  c.part CableLook, pen = 0.35
  c.fit Engine:
    tube m, @[[-0.03, EngineAt, 0.53], [-0.08, EngineAt + 0.015, 0.565],
      [-0.18, EngineAt + 0.02, 0.48], [-0.215, EngineAt, 0.31], [-0.195, EngineAt, 0.13]], 0.0145,
      8, 18
  c.part PipeLook
  c.fit Engine:
    for pipe in Exhausts:
      var line: seq[V] = @[]
      for p in pipe: line.add p + [0.0, EngineAt, 0.0]
      tube m, line, curve(pipeWidth), 14, 20, ends = OpenEnds, round = true
      lathe m, @[[0.047, -0.03], [0.062, 0.0], [0.075, 0.052], [0.06, 0.054], [0.044, 0.0],
        [0.001, -0.02]], 24, 0.006, Lathed, on = standing(line[4], line[4] - line[3])

proc tank(c: var Clay) =
  c.part TankLook, towards([1.0, 0.0, 0.0]), field(dents)
  c.can Engine, TankAt, 0.165, 0.113, 0.113, 0.03, rot = [0.0, 0, 90]
  c.part BrassLook
  c.fit Engine:
    lathe m, @[[0.03, -0.012], [0.03, 0.02], [0.042, 0.024], [0.042, 0.05], [0.001, 0.056]], 17,
      0.006, Lathed, on = standing(TankAt + [-0.015, 0.0, 0.108], [0.0, 0.0, 1.0])
  c.part TieLook, towards([1.0, 0.0, 0.0])
  c.fit Engine:
    for x in [-0.085, 0.075]:
      band m, ovalTrack(0.114), 0.01, 0.018, 28, 8, 0.6,
        on = frame(TankAt + [x, 0.0, 0.0], [0.0, 0, 90])

proc engine(c: var Clay) =
  const
    Low = RightWrist
    High = EngineAt
  c.part SleeveLook, towards(Up)
  c.fit ForeR:
    lathe m, @[[0.17, RightElbow - 0.1], [0.205, RightElbow - 0.09], [0.205, RightElbow - 0.04],
      [0.222, RightElbow + 0.03], [0.212, RightElbow + 0.052], [0.192, RightElbow + 0.045],
      [0.178, RightElbow - 0.03]], 41, 0.012, Lathed
  c.part EngineLook
  c.fit Engine:
    lathe m, @[[0.15, Low - 0.012], [0.252, Low - 0.006], [0.256, Low + 0.036], [0.24, Low + 0.046],
      [0.24, High + 0.026], [0.254, High + 0.04], [0.254, High + 0.078], [0.232, High + 0.1],
      [0.16, High + 0.108]], 52, 0.012, Lathed
  c.cylinder
  c.tank
  c.part StarterLook
  c.fit Engine:
    lathe m, @[[0.12, -0.05], [0.138, -0.03], [0.138, 0.02], [0.118, 0.036], [0.07, 0.038],
      [0.062, 0.058], [0.001, 0.064]], 34, 0.01, Lathed,
      on = standing([0.232, High, -0.03], [1.0, 0.0, 0.0])

proc drill(c: var Clay) =
  c.part JointLook
  c.fit HandR: ball m, [0.0, RightWrist, 0.0], 0.226, 24
  c.framed frame([0.0, RightWrist, 0.0]):
    c.part CollarLook
    c.fit HandR: chuck m, 65
    c.part BoltLook
    c.fit HandR: bolts m, 12
    c.part BoreLook, pen = 0.55
    c.fit Drill:
      m.placed frame([0.0, -Collar, 0.0]): bore m

proc handleWidth(t: float64; k: Kept): float64 = 0.027 + 0.006 * cos((t - 0.5) * 9)

proc starterCord(c: var Clay) =
  let (root, middle) = (c.where(Cord0), c.where(Cord1))
  let tip = middle - [0.0, 0.0, 0.13]
  c.part CordLook, pen = 0.4
  c.fit Cord0: rope m, @[root, middle], 0.0155, steps = 14, n = 12
  c.fit Cord1: rope m, @[middle, tip], 0.0155, steps = 14, n = 12
  c.part HandleLook
  c.fit Cord1:
    let half: V = [-sin(radians(CordWay)) * 0.085, -cos(radians(CordWay)) * 0.085, 0.0]
    tube m, @[tip - half, tip + half], curve(handleWidth), 12, 10

# -----------------------------------------------------------------------------
# What hangs from the belt

proc luggage(c: var Clay) =
  c.part MapLook, towards([0.0, 1.0, 1.0])
  c.fit Hips:
    tube m, @[MapAt + [-0.4, -0.008, 0.0], MapAt + [0.4, 0.008, 0.0]], 0.084, 24,
      ends = flatEnds(0.012)
  c.part TieLook, towards([1.0, 0.0, 0.0])
  c.fit Hips:
    for x in [-0.215, 0.215]:
      band m, ovalTrack(0.0935, 0.12), 0.011, 0.023, 28, 8, 0.6,
        on = frame(MapAt + [x, 0.004, 0.028], [0.0, 0, 90])
  c.part LunchboxLook, towards(Up)
  c.slab Hips, LunchboxAt, [0.068, 0.076, 0.13], 0.024, rot = [0.0, 35, 0]
  c.limb Hips, LunchboxAt + [-0.055, 0.055, -0.078], LunchboxAt + [0.055, 0.055, 0.078], 0.068,
    0.068, k = 0.01
  c.part TieLook, towards(Up)
  c.fit Hips:
    tube m, @[LunchboxAt + [-0.035, 0.105, -0.05], LunchboxAt + [-0.035, 0.175, -0.04],
      LunchboxAt + [0.03, 0.175, 0.05], LunchboxAt + [0.035, 0.105, 0.05]], 0.0135, 8, 14
  c.part MugLook
  c.fit Mug:
    let on = frame(MugAt, [0.0, 40, -10])
    lathe m, @[[0.001, -0.086], [0.066, -0.086], [0.078, -0.07], [0.082, 0.084], [0.07, 0.084],
      [0.066, -0.05], [0.001, -0.056]], 28, 0.01, Lathed, on = on
    tube m, @[on * [0.0, 0.05, 0.076], on * [0.0, 0.055, 0.125], on * [0.0, 0.0, 0.14],
      on * [0.0, -0.05, 0.118], on * [0.0, -0.05, 0.076]], 0.0135, 8, 14

proc cage(c: var Clay) =
  func bar(turn, r, y: float64): V = CageAt + [sin(turn) * r, y, cos(turn) * r]
  c.part CageLook, pen = 0.3
  c.fit Cage:
    lathe m, @[[0.001, -0.016], [0.118, -0.016], [0.118, 0.016], [0.001, 0.014]], 31, 0.012, Lathed,
      on = frame(CageAt - [0.0, 0.112, 0.0])
    band m, ovalTrack(0.108), 0.0075, 0.0085, 28, 6, on = frame(CageAt + [0.0, 0.098, 0.0])
    for i in 0..<CageBars:
      let turn = (float64(i) + 0.5) / float64(CageBars) * Tau + 0.5
      tube m, @[bar(turn, 0.108, -0.105), bar(turn, 0.108, 0.098), bar(turn, 0.078, 0.155),
        bar(turn, 0.012, 0.184)], 0.0062, 6, 16, ends = OpenEnds
    ball m, CageAt + [0.0, 0.188, 0.0], 0.02, 12
    band m, ovalTrack(0.025), 0.0075, 0.0075, 24, 8,
      on = frame(CageAt + [0.0, 0.222, 0.0], [90.0, 40, 0])

proc canary(c: var Clay) =
  func spot(aside, up, ahead: float64): V =
    let (x, z) = (sin(-0.198), cos(0.198))
    CageAt + [x * ahead + z * aside, up, z * ahead - x * aside]
  c.part CanaryLook, towards(Up), pen = 0.35, res = Fine * 0.6
  c.egg Canary, spot(0, -0.04, -0.004), [0.062, 0.058, 0.062]
  c.ball Canary, spot(0, 0.038, 0.012), 0.053, k = 0.022
  c.limb Canary, spot(0, -0.045, -0.04), spot(0, -0.03, -0.092), 0.022, 0.01, k = 0.02
  c.limb Canary, spot(0.004, 0.08, 0.004), spot(0.012, 0.112, -0.012), 0.012, 0.005, k = 0.015
  c.part BeakLook, pen = 0.3
  c.fit Canary:
    for (y, slope) in [(0.03, 0.006), (0.014, -0.012)]:
      tube m, @[spot(0, y, 0.056), spot(0, y + slope, 0.088)], taper(0.0155, 0.002), 6, 2, 0.6,
        ends = flatEnds(0.002), up = Up

proc digbyBody*(): Shape =
  var c = initClay(DigbyShape, Fine, 0.08, 0.05,
    @[ArmLoose + {Engine, Drill, Cord0, Cord1}, {Cage, Canary}, {Mug}, {Tail0, Tail1}])
  c.face
  c.goggles
  c.faceTufts
  c.helmet
  c.trunk
  c.boot ShinL, 1
  c.boot ShinR, -1
  c.framed c.hang(UpperL, ForeL):
    c.furryArm ShoulderL, LeftElbow, LeftWrist + 0.02, 0.148, 0.168
    c.cuff
    c.paw
  c.framed c.hang(UpperR, ForeR):
    c.furryArm ShoulderR, RightElbow, RightElbow - 0.08, 0.142, 0.14
    c.engine
    c.drill
  c.starterCord
  c.luggage
  c.cage
  c.canary
  result = c.shape
