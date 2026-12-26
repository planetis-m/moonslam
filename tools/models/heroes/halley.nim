## Halley's body: hair that flies, goggles, a scarf, a jacket, boots and the board on
## the back.

import ../../../rig/heroes/halley_figure
import ".."/[clay, forms, outlines]

type
  Paint {.pure.} = enum
    Skin, Hair, Cream, Yellow, Cloth, Glove, Boot, Dark, Leather, Brass, Lens, Team, Deck, Star

  HairLock = object
    path: array[4, V]
    wide: float64
    thick: float64 = 0.62
    wind: float64              ## how much of it flies; without, it hangs like the fringe

  HairRow = object
    ## Locks side by side round the head, in degrees.
    up, down, span, wide, off, wind: float64
    count: int

  BoardOutline = object
    grown: float64

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  FaceLook = look(Skin, 1)
  CrownLook = look(Hair, 2)
  NeckLook = look(Skin, 3)
  BandLook = look(Dark, 4)
  GogglesLook = look(Brass, 5)
  GlassLook = look(Lens, 6)
  ScarfLook = look(Team, 7)
  JacketLook = look(Cream, 8)
  SleeveLook = look(Cream, 9)
  CuffLook = look(Yellow, 10)
  GloveLook = look(Glove, 11)
  BeltLook = look(Yellow, 12)
  TrousersLook = look(Cloth, 13)
  BootLook = look(Boot, 14)
  SoleLook = look(Dark, 15)
  BootstrapLook = look(Leather, 16)
  BrassLook = look(Brass, 17)
  StrapLook = look(Leather, 18)
  PouchLook = look(Leather, 19)
  WoolLook = look(Cream, 20)
  BoardLook = look(Deck, 40)
  GemLook = look(Star, 42)
  FirstLock = 100              ## each lock is a part of its own

  SkullAt: V = [0.0, 1.74, -0.055]
  Elbow = -0.304               ## down from the shoulder
  Wrist = Elbow - 0.247
  LegWide = 0.205

  Fingers: array[3, array[3, V]] = [
    [[-0.035, -0.245, 0.058], [-0.042, -0.34, 0.072], [-0.083, -0.395, 0.055]],
    [[-0.018, -0.242, -0.025], [-0.027, -0.341, -0.033], [-0.072, -0.401, -0.045]],
    [[-0.022, -0.207, -0.097], [-0.026, -0.286, -0.121], [-0.065, -0.34, -0.126]]]

  Flying = [
    HairLock(path: [[0.03, 2.05, 0.12], [0.02, 2.42, -0.1], [-0.04, 2.26, -0.58],
      [0.03, 2.62, -1.06]], wide: 0.19, wind: 1),
    HairLock(path: [[0.18, 2.01, 0.12], [0.29, 2.34, -0.1], [0.21, 2.14, -0.54],
      [0.4, 2.4, -0.98]], wide: 0.17, wind: 1),
    HairLock(path: [[-0.16, 2.02, 0.13], [-0.29, 2.38, -0.06], [-0.22, 2.2, -0.56],
      [-0.42, 2.52, -0.96]], wide: 0.17, wind: 1),
    HairLock(path: [[0.32, 1.91, 0.08], [0.54, 2.13, -0.12], [0.44, 1.94, -0.5],
      [0.68, 2.13, -0.86]], wide: 0.15, wind: 0.9),
    HairLock(path: [[-0.32, 1.91, 0.08], [-0.55, 2.17, -0.1], [-0.44, 1.98, -0.5],
      [-0.72, 2.22, -0.82]], wide: 0.15, wind: 0.9),
    HairLock(path: [[0.42, 1.77, 0.02], [0.63, 1.86, -0.18], [0.47, 1.72, -0.48],
      [0.68, 1.81, -0.76]], wide: 0.13, wind: 0.7),
    HairLock(path: [[-0.42, 1.77, 0.02], [-0.63, 1.88, -0.18], [-0.48, 1.74, -0.48],
      [-0.7, 1.87, -0.72]], wide: 0.13, wind: 0.7),
    HairLock(path: [[0.44, 1.61, -0.04], [0.6, 1.62, -0.22], [0.44, 1.52, -0.46],
      [0.56, 1.56, -0.68]], wide: 0.105, wind: 0.5),
    HairLock(path: [[-0.44, 1.61, -0.04], [-0.6, 1.63, -0.22], [-0.44, 1.53, -0.46],
      [-0.58, 1.6, -0.66]], wide: 0.105, wind: 0.5),
    HairLock(path: [[0.09, 2.08, -0.22], [0.11, 2.14, -0.6], [0.09, 1.92, -0.66],
      [0.17, 2.12, -1.02]], wide: 0.15, wind: 0.9),
    HairLock(path: [[-0.1, 2.08, -0.22], [-0.13, 2.16, -0.6], [-0.11, 1.94, -0.66],
      [-0.2, 2.18, -0.98]], wide: 0.15, wind: 0.9),
    HairLock(path: [[0.1, 2.1, 0.08], [0.16, 2.35, 0.14], [0.19, 2.46, -0.04],
      [0.32, 2.61, -0.24]], wide: 0.1, thick: 0.7, wind: 0.6),
    HairLock(path: [[-0.13, 2.1, 0.08], [-0.21, 2.34, 0.13], [-0.27, 2.43, -0.04],
      [-0.42, 2.55, -0.24]], wide: 0.1, thick: 0.7, wind: 0.6),
    HairLock(path: [[0.3, 2.0, 0.09], [0.43, 2.17, 0.12], [0.5, 2.21, -0.06],
      [0.67, 2.32, -0.25]], wide: 0.09, thick: 0.7, wind: 0.5),
    HairLock(path: [[-0.31, 2.0, 0.09], [-0.45, 2.15, 0.11], [-0.53, 2.18, -0.07],
      [-0.7, 2.26, -0.27]], wide: 0.09, thick: 0.7, wind: 0.5)]

  Rows = [
    HairRow(up: -8, down: 56, count: 7, span: 66, wide: 0.092, off: 0.05, wind: 0),
    HairRow(up: 22, down: 64, count: 6, span: 60, wide: 0.122, off: 0.1, wind: 0.3),
    HairRow(up: 52, down: 70, count: 5, span: 50, wide: 0.15, off: 0.17, wind: 0.6)]

  Fringe = [
    HairLock(path: [[0.12, 1.955, 0.29], [0.03, 2.045, 0.47], [-0.26, 1.985, 0.48],
      [-0.46, 1.77, 0.29]], wide: 0.105, thick: 0.5),
    HairLock(path: [[-0.08, 1.93, 0.3], [-0.24, 1.97, 0.44], [-0.41, 1.85, 0.36],
      [-0.475, 1.63, 0.18]], wide: 0.09, thick: 0.5),
    HairLock(path: [[0.14, 1.95, 0.3], [0.27, 2.02, 0.44], [0.42, 1.92, 0.36],
      [0.49, 1.73, 0.19]], wide: 0.1, thick: 0.5),
    HairLock(path: [[0.07, 1.945, 0.33], [0.115, 2.0, 0.48], [0.075, 1.905, 0.515],
      [-0.02, 1.815, 0.455]], wide: 0.05, thick: 0.6),
    HairLock(path: [[0.42, 1.77, 0.08], [0.51, 1.68, 0.14], [0.48, 1.52, 0.17],
      [0.4, 1.39, 0.22]], wide: 0.066, thick: 0.55),
    HairLock(path: [[-0.42, 1.77, 0.08], [-0.51, 1.68, 0.14], [-0.485, 1.54, 0.16],
      [-0.415, 1.42, 0.2]], wide: 0.066, thick: 0.55),
    HairLock(path: [[-0.05, 2.14, -0.02], [-0.12, 2.46, 0.1], [0.08, 2.58, 0.06],
      [0.17, 2.53, -0.12]], wide: 0.04, thick: 0.8, wind: 0.5)]

# -----------------------------------------------------------------------------
# The head

func onSkull(round, up: float64; off = 0.0): V =
  let (a, b) = (radians(round), radians(up))
  result = SkullAt + [sin(a) * cos(b) * (0.49 + off), sin(b) * (0.455 + off),
    -cos(a) * cos(b) * (0.485 + off)]

func locks(): seq[HairLock] =
  result = @[]
  for l in Flying: result.add l
  for s in 0..<Rows.len:
    let row = Rows[s]
    for i in 0..<row.count:
      let round = ((float64(i) + 0.5) / float64(row.count) - 0.5) * 2 * row.span
      let stray = float64((i * 7 + s * 3) mod 5) / 5 - 0.4
      let aside = stray * 20 + round * 0.12
      let down = row.down * (1 + 0.26 * stray)
      result.add HairLock(path: [onSkull(round, row.up, -0.015),
        onSkull(round + aside * 0.2, row.up - down * 0.34, row.off * 0.9),
        onSkull(round + aside * 0.8, row.up - down * 0.74, row.off * 0.7),
        onSkull(round + aside, row.up - down, row.off * 1.3) +
          [0.0, 0.03 * float64(s), -0.02 * float64(s)]],
        wide: row.wide * (1 - 0.18 * stray), thick: 0.5, wind: row.wind)
  for l in Fringe: result.add l

func goggles(turn: float64; size = 1.0): V =
  let (s, c) = (sin(turn * Tau), cos(turn * Tau))
  let x = 0.315 * signOf(s) * pow(abs(s), 0.72) * size
  let nose = x / 0.075
  let y = (0.112 * signOf(c) * pow(abs(c), 0.74) - 0.04 * exp(-(nose * nose)) * smooth(0, 0.8, c)) *
    size
  result = [x, -1.22 * x * x, y]

proc gogglesHatch(p: V; k: Kept): float64 = size(p[0] * 0.36, p[2])

proc head(c: var Clay) =
  c.part FaceLook, towards([0.12, 1.0, 0.3]), pen = 0.42
  c.egg Head, [0.0, 1.64, 0.02], [0.42, 0.42, 0.4]
  c.egg Head, [0.0, 1.47, 0.09], [0.315, 0.225, 0.3], k = 0.16
  for s in [1.0, -1.0]:
    c.ball Head, [0.215 * s, 1.475, 0.225], 0.13, k = 0.12
    c.egg Head, [0.435 * s, 1.585, 0.0], [0.05, 0.1, 0.075], k = 0.03, rot = [0.0, 25 * s, -8 * s]
    c.egg Head, [0.475 * s, 1.59, 0.03], [0.02, 0.055, 0.04], k = 0.02, melt = Cuts
  c.egg Head, [0.0, 1.548, 0.445], [0.05, 0.042, 0.05], k = 0.045
  c.part CrownLook, towards([1.0, 0.0, 0.0])
  c.egg Head, [0.0, 1.74, -0.055], [0.49, 0.455, 0.485]
  c.egg Head, [0.0, 1.55, 0.5], [0.4, 0.375, 0.42], k = 0.05, melt = Cuts
  c.slab Head, [0.0, 1.1, 0.0], [0.7, 0.26, 0.7], 0.02, k = 0.08, melt = Cuts
  for (start, stop) in [(0.09, 0.32), (0.68, 0.91)]:
    c.part BandLook, towards([0.0, 1.0, 0.3]), pen = 0.45
    c.fit Head:
      band m, ovalTrack(0.494), 0.014, 0.052, 36, 14, 0.55, start, stop,
        frame([0.0, 1.885, -0.06], [-21.0, 0, 0])
  c.framed frame([0.0, 2.1, 0.285], [44.0, 0, 0]):
    c.part GogglesLook, field(gogglesHatch)
    c.fit Head:
      var line: seq[V] = @[]
      for i in 0..<72: line.add goggles(float64(i) / 72)
      sweep m, boxRim(0.021, 0.034, 0.013, 0.4), line, closed = true, up = Up, along = true
    c.part GlassLook, towards([1.0, 0.0, 0.6]), pen = 0.35
    c.fit Head:
      let since = mark(m)
      for r in 0..<9:
        let away = float64(r) / 8
        for i in 0..56:
          let p = goggles(float64(i) / 56, 1.02 * away)
          m.add Corner(p: [p[0], p[1] + 0.008 + 0.034 * (1 - away * away), p[2]], n: Up, h: p[0],
            climb: [1.0, 0.0, 0.0], u: p[0], v: p[2])
      m.join since.corners, 57, 9, flip = true
      m.relax since

proc hair(c: var Clay) =
  c.part CrownLook
  var m = newMesh(CrownLook)
  let all = locks()
  for i in 0..<all.len:
    let l = all[i]
    m.look.piece = FirstLock + i
    let hang = if l.wind > 0: hang(@[c.at(Head), c.at(Hair0), c.at(Hair1)],
        @[(0.25, 0.25 + 0.4 / l.wind), (0.55, 0.55 + 0.45 / l.wind)])
      else: hang(@[c.at(Head), c.at(Fringe0)], @[(0.2, 0.9)])
    lock m, bezier(l.path[0], l.path[1], l.path[2], l.path[3]), l.wide,
      l.path[0] - [0.0, 1.66, -0.06], thick = l.thick, nu = 20, nv = 34, hang = hang
  c.exact m

# -----------------------------------------------------------------------------
# The body

proc scarfHatch(p: V; k: Kept): float64 = arctan2(p[0], p[2]) * 0.34

proc scarfFolds(p: V; k: Kept): float64 =
  let turn = arctan2(p[0], p[2])
  result = (0.012 * sin(turn * 5 + p[1] * 26) + 0.007 * sin(turn * 9 - p[1] * 40)) *
    smooth(1.4, 1.31, p[1])

proc jacketFolds(p: V; k: Kept): float64 =
  let y = p[1]
  result = if y > 0.68 and y < 1.02: 0.013 * (1 - abs(sin((y - 0.7) / 0.125 * PI))) *
      smooth(0.68, 0.74, y) * (1 - smooth(0.96, 1.02, y))
    else: 0.0

proc sleeveFolds(p: V; k: Kept): float64 = 0.011 * (1 - abs(sin(-p[1] / 0.125 * PI + 0.5)))

proc trunk(c: var Clay) =
  c.part ScarfLook, field(scarfHatch), field(scarfFolds), pen = 0.55
  c.ring Neck, [0.0, 1.285, -0.01], 0.245, 0.095, k = 0.02, rot = [-7.0, 0, 4]
  c.ring Chest, [0.0, 1.175, -0.005], 0.275, 0.098, k = 0.075, rot = [5.0, 0, -6]
  c.ball Chest, [0.2, 1.24, -0.27], 0.105, k = 0.03
  c.part NeckLook
  c.limb Neck, [0.0, 1.2, -0.01], [0.0, 1.42, -0.01], 0.2, 0.17
  c.part JacketLook, towards([0.05, 1.0, 0.12]), field(jacketFolds)
  c.egg Chest, [0.0, 1.02, -0.01], [0.345, 0.235, 0.265]
  c.egg Waist, [0.0, 0.82, 0.0], [0.335, 0.2, 0.27], k = 0.12
  c.can Hips, [0.0, 0.71, 0.0], 0.06, 0.29, 0.31, 0.04, oval = 0.85, k = 0.06

proc arm(c: var Clay; upper: Bone) =
  ## From the bone of the upper arm the others count on.
  let (shoulder, fore, hand) = (upper + -1, upper + 1, upper + 2)
  let (mitt, thumb) = (upper + 3, upper + 4)
  c.framed c.hang(upper, fore):
    c.part SleeveLook, towards([0.0, -1.0, 0.0]), field(sleeveFolds)
    c.ball shoulder, [-0.037, 0.008, -0.005], 0.135, k = 0.05
    c.limb upper, [0.0, 0.0, 0.0], [0.0, Elbow, 0.0], 0.128, 0.122
    c.limb fore, [0.0, Elbow, 0.0], [0.0, Elbow - 0.202, 0.0], 0.122, 0.128, k = 0.05
    c.part CuffLook
    c.fit fore:
      band m, ovalTrack(0.092), 0.046, 0.047, 36, 12, 0.9, on = frame([0.0, Elbow - 0.234, 0.0])
    c.part GloveLook, towards(Up), pen = 0.55, res = Fine * 0.85
    c.egg hand, [-0.016, Wrist - 0.135, 0.007], [0.112, 0.145, 0.135], rot = [3.0, 0, -8]
    c.can hand, [0.0, Wrist - 0.039, 0.0], 0.05, 0.1, 0.128, 0.02, k = 0.04
    let palm: V = [0.0, Wrist, 0.0]
    for f in Fingers:
      c.limb mitt, f[0] + palm, f[1] + palm, 0.056, 0.054, k = 0.022
      c.limb mitt, f[1] + palm, f[2] + palm, 0.054, 0.049, k = 0.012
    let knuckle = palm + [-0.115, -0.228, 0.147]
    c.limb thumb, palm + [-0.059, -0.146, 0.082], knuckle, 0.056, 0.05, k = 0.03
    c.limb thumb, knuckle, palm + [-0.127, -0.288, 0.155], 0.05, 0.045, k = 0.012

proc boot(c: var Clay; thigh: Bone; s: float64) =
  let (shin, foot, toe) = (thigh + 1, thigh + 2, thigh + 3)
  let (x, wide) = (LegWide * s, (LegWide + 0.017) * s)
  c.part BootLook, towards([0.0, 1.0, -0.35]), pen = 0.55
  c.can shin, [x, 0.3, 0.0], 0.09, 0.135, 0.156, 0.03
  c.egg foot, [wide, 0.165, 0.07], [0.158, 0.145, 0.255], k = 0.09
  c.ball toe, [wide, 0.155, 0.245], 0.155, k = 0.06
  c.slab foot, [x, -0.12, 0.08], [0.5, 0.17, 0.6], 0.01, k = 0.03, melt = Cuts
  let (skin, leather) = (c.skin, c.last)
  c.part SoleLook, towards([0.0, 0.2, 1.0]), pen = 0.6
  c.fit foot, leather:
    band m, ovalTrack(0.13, 0.285), 0.056, 0.052, 64, 18, 0.52, on = frame([wide, 0.048, 0.09])
    var outline: Loop = @[]
    for i in 0..<48:
      let turn = float64(i) / 48 * Tau
      outline.add [0.126 * sin(turn), 0.281 * cos(turn)]
    plate m, @[outline], 0.012, 0.004,
      on = looking([wide, 0.018, 0.09], [0.0, -1.0, 0.0], [0.0, 0.0, 1.0])
  let at: V = [x, 0.268, 0.012]
  let outwards = unit([s, 0.0, 0.12])
  let away = skin.lifted(at, outwards)
  c.part BootstrapLook
  c.fit shin, leather:
    strap m, skin, at, [0.0, cos(radians(15)), -sin(radians(15))], 0.029, 0.011, 48, lift = 0.004,
      slant = 0.1
  c.part BrassLook
  c.fit shin:
    band m, boxTrack(0.044, 0.042, 0.018), 0.011, 0.013, 32, 10, 0.8,
      on = frame(at + outwards * (away + 0.018), [0.0, 0, -98 * s])
  c.part WoolLook
  c.fit shin:
    band m, ovalTrack(0.15), 0.037, 0.039, 48, 16, 0.95, on = frame([x, 0.386, 0.004], [-5.0, 0, 0])

proc trousers(c: var Clay) =
  c.part TrousersLook, towards([0.06, 1.0, 0.1]), hidden = false
  c.egg Hips, [0.0, 0.615, 0.0], [0.25, 0.12, 0.205]
  for (thigh, s) in [(ThighL, 1.0), (ThighR, -1.0)]:
    let x = (LegWide - 0.006) * s
    c.limb thigh, [0.13 * s, 0.6, 0.0], [x, 0.38, 0.02], 0.135, 0.125
    c.ball thigh + 1, [x, 0.38, 0.018], 0.128, k = 0.02
    c.egg thigh, [x, 0.468, 0.006], [0.163, 0.056, 0.16], k = 0.05

proc strapAndPouch(c: var Clay; jacket: Solid; cloth: int) =
  let axis = unit([0.6, 0.8, 0.05])
  let middle: V = [0.02, 0.99, 0.0]
  c.part StrapLook
  c.fit Chest, cloth:
    strap m, jacket, middle, axis, 0.046, 0.013, 72, 14, 0.01, 0.35, 0.6
  c.part BrassLook
  c.fit Chest:
    let way = unit(square(unit([-0.055, 1.045, 0.3] - middle), axis))
    let away = jacket.lifted(middle, way, 0.6)
    buckle m, looking(middle + way * (away + 0.02), way, axis) * turnX(PI / 2), 0.062, 0.058, 0.013
  c.part PouchLook, res = Fine * 0.8
  c.slab Hips, [-0.3, 0.655, 0.045], [0.052, 0.085, 0.085], 0.03, rot = [0.0, 12, -6]
  c.part BrassLook
  c.fit Hips: ball m, [-0.355, 0.64, 0.055], 0.022, 20

# -----------------------------------------------------------------------------
# The board

proc at(o: BoardOutline; x, y: float64): float64 =
  ## A fish: a pointed nose and three fins for a tail.
  let half = 0.243 * pow(max(1e-4, sin(PI * (0.3 + 0.7 * within((y + 0.52) / 1.37)))), 0.62)
  let side = abs(x) - half
  let ends = max(-0.52 - y, y - 0.86)
  let soft = max(0.03 - abs(side - ends), 0) / 0.03
  result = (max(side, ends) + soft * soft * 0.0075) * 0.85
  for (a, b, r0, r1) in [([0.0, -0.3], [0.0, -0.92], 0.12, 0.035),
      ([0.12, -0.3], [0.205, -0.76], 0.1, 0.032), ([-0.12, -0.3], [-0.205, -0.76], 0.1, 0.032)]:
    result = joined(result, toTaper(x, y, a, b, r0, r1), 0.06)
  result -= o.grown

proc boardBend(y: float64): Spot = [-0.085 * y * y, -0.17 * y]

proc board(c: var Clay) =
  c.framed (turnX(0.34) * turnBy(0, 0, 0.86)).moved([0.02, 1.0, -0.445]):
    c.part BoardLook, towards([1.0, 0.0, 0.0]), pen = 0.6
    c.fit Board:
      var outline: seq[Loop] = @[]
      for l in traced(BoardOutline(grown: 0.012), -0.4, -1.1, 0.4, 0.95, 0.02):
        outline.add simpler(l, 4e-4)
      plate m, outline, 0.039, 0.03, steps = 3, bend = bent(boardBend), step = 0.05
    c.part GemLook
    c.fit Board: ball m, [0.0, 0.4, -0.052], [0.085, 0.085, 0.032]

proc halleyBody*(): Shape =
  var c = initClay(HalleyShape, Fine, 0.07, 0.05, @[ArmLoose, {Board}])
  c.head
  c.trunk
  let (jacket, cloth) = (c.skin, c.last)
  c.part BeltLook
  c.fit Hips:
    band m, ovalTrack(0.262, 0.225), 0.052, 0.06, 64, 14, 0.9, on = frame([0.0, 0.655, 0.0])
  c.arm UpperL
  c.arm UpperR
  c.boot ThighL, 1
  c.boot ThighR, -1
  c.trousers
  c.strapAndPouch jacket, cloth
  c.board
  c.hair
  result = c.shape
