## Nox's body: an owl's head with a moon face, a cloak of feathers with eight trails,
## arms with claws, a chain with a moon on it. And the crescent, which Nox throws.

import ../../../rig/heroes/nox_figure
import ".."/[clay, forms, outlines]

type
  Paint {.pure.} = enum
    Night, Bone, Team, Moon, Dark

  Hem = object
    ## How long a trail is and where it hangs, in degrees.
    turn, long: float64

  EarTuft = object
    path: array[4, V]
    wide: float64

  Finger = object
    ## One of the three: how far aside, how it leans and how big it is.
    aside, lean, size: float64

  Wave = object
    ## A measure that changes from feather to feather.
    middle, sway, beat, start: float64

  Feathers = object
    ## A row of feathers round the cloak. They go from `top` down to `tip`, shares of
    ## the cloak's height, `under` and `over` are how far off it they are, and `flick`
    ## is how much the tip turns up.
    piece, count: int
    turn: float64              ## in degrees
    wide, top, under, over: float64
    drift: float64 = 3         ## in degrees
    tip, flick: Wave

  Notch = object
    ## A bite out of the crescent's edge.
    at, half, deep: float64

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  SkullLook = look(Night, 1)
  FaceLook = look(Bone, 2)
  BeakLook = look(Moon, 3)
  CloakLook = look(Night, 4)
  LiningLook = look(Dark, 5)
  ArmLook = look(Night, 6)
  HandLook = look(Night, 7)
  ChainLook = look(Moon, 9)
  PendantLook = look(Moon, 10)
  RingLook = look(Moon, 11)
  ClawLook = look(Bone, 12)
  EarLook = look(Night, 20)
  WingLook = look(Night, 40)
  MantleLook = look(Night, 60)
  CoatLook = look(Night, 90)
  HemLook = look(Night, 120)
  TrailLook = look(Night, 160)

  Hems = [Hem(turn: 24, long: 1.04), Hem(turn: 68, long: 1.16), Hem(turn: 112, long: 1.32),
    Hem(turn: 156, long: 1.56), Hem(turn: 200, long: 1.8), Hem(turn: 246, long: 1.42),
    Hem(turn: 290, long: 1.2), Hem(turn: 335, long: 1.03)]
  TrailLoose = {TrailA0..TrailH2}

  Rows = [
    Feathers(piece: HemLook.piece, count: 17, wide: 0.15, top: 0.5, under: 0.02, over: 0.045,
      drift: 6, tip: Wave(middle: 1.06, sway: 0.05, beat: 1.7, start: PI / 2),
      flick: Wave(middle: 0.05, sway: 0.03, beat: 2.4)),
    Feathers(piece: CoatLook.piece, count: 14, turn: 9, wide: 0.165, top: 0.26, under: 0.02,
      over: 0.075, tip: Wave(middle: 0.84, sway: 0.02, beat: 2.1), flick: Wave(middle: 0.02)),
    Feathers(piece: MantleLook.piece, count: 12, wide: 0.165, top: 0, under: 0.01, over: 0.095,
      tip: Wave(middle: 0.54, sway: 0.02, beat: 1.9, start: PI / 2), flick: Wave(middle: 0.01))]

  CloakWide: array[8, Spot] = [[0.0, 0.26], [0.08, 0.33], [0.22, 0.41], [0.45, 0.47], [0.65, 0.55],
    [0.82, 0.68], [1.0, 0.88], [1.15, 1.06]]
  CloakHigh: array[8, Spot] = [[0.0, 1.22], [0.08, 1.15], [0.22, 1.01], [0.45, 0.76], [0.65, 0.51],
    [0.82, 0.3], [1.0, 0.12], [1.15, 0.06]]

  FaceAt: V = [0.0, 1.5, 0.05]
  FaceTilt = 26.0              ## in degrees
  EyeAt: Spot = [0.242, 0.02]
  EyeWide = 0.215
  FaceMiddle: Spot = [0.0, -0.02]
  FaceAround = 120
  FaceRows = 26                ## from the middle to the edge, which rounds in 6 more
  FaceSide: array[3, array[4, V]] = [
    [[0.0, 0.175, 0], [0.03, 0.27, 0], [0.13, 0.345, 0], [0.25, 0.345, 0]],
    [[0.25, 0.345, 0], [0.41, 0.345, 0], [0.525, 0.225, 0], [0.525, 0.045, 0]],
    [[0.525, 0.045, 0], [0.525, -0.17, 0], [0.24, -0.29, 0], [0.0, -0.445, 0]]]

  EarTufts = [
    EarTuft(path: [[0.45, 1.62, -0.02], [0.54, 1.74, 0.02], [0.61, 1.81, 0.01],
      [0.76, 1.83, -0.05]], wide: 0.088),
    EarTuft(path: [[0.38, 1.69, 0.03], [0.46, 1.9, 0.09], [0.54, 2.04, 0.08],
      [0.78, 2.13, 0.01]], wide: 0.125),
    EarTuft(path: [[0.28, 1.73, 0.09], [0.34, 2.03, 0.2], [0.47, 2.33, 0.2],
      [0.9, 2.6, 0.1]], wide: 0.18),
    EarTuft(path: [[0.18, 1.8, 0.17], [0.19, 1.95, 0.25], [0.23, 2.08, 0.25],
      [0.37, 2.2, 0.18]], wide: 0.08)]
  TornTuft = 2                 ## on the left

  Elbow = -0.36                ## down from the shoulder
  Wrist = Elbow - 0.35
  Fingers = [Finger(aside: -0.058, lean: -0.32, size: 0.92),
    Finger(aside: 0.004, lean: 0.02, size: 1.1), Finger(aside: 0.066, lean: 0.36, size: 0.9)]

  Round = 0.78                 ## the crescent's outer edge
  HalfTurn = 2.06              ## from its middle to a tip
  Wide = 0.3
  MoonShare = 0.64             ## how much of its width is dark; the rest shines
  Notches = [Notch(at: 0.58, half: 0.05, deep: 0.044), Notch(at: -0.98, half: 0.034, deep: 0.028),
    Notch(at: -1.1, half: 0.024, deep: 0.016)]

# -----------------------------------------------------------------------------
# The cloak's shape and its bones

func through(line: array[8, Spot]; x: float64): float64 =
  ## A smooth curve through the spots.
  func steep(line: array[8, Spot]; i: int): float64 =
    if i <= 0 or i >= line.len - 1: 0.0
    else: (line[i + 1][1] - line[i - 1][1]) / (line[i + 1][0] - line[i - 1][0])
  var n = 0
  while n < line.len - 2 and x > line[n + 1][0]: inc n
  let (a, b) = (line[n], line[n + 1])
  let long = b[0] - a[0]
  let t = within((x - a[0]) / long)
  let t2 = t * t
  let t3 = t2 * t
  result = (2 * t3 - 3 * t2 + 1) * a[1] + (t3 - 2 * t2 + t) * steep(line, n) * long +
    (3 * t2 - 2 * t3) * b[1] + (t3 - t2) * steep(line, n + 1) * long

func onCloak(turn, down: float64; off = 0.0): V =
  ## `down` is 0 at the neck and 1 near the floor.
  let a = radians(turn)
  let low = smooth(0.4, 1.05, down)
  let behind = max(0, -cos(a))
  let away = through(CloakWide, down) * (1 + 0.24 * low * behind) + off +
    0.022 * low * cos(radians(turn - 24) * 8)
  result = [sin(a) * away, through(CloakHigh, down), cos(a) * away * 0.94 - 0.05 * low]

func outOfCloak(turn, down: float64): V =
  let around = onCloak(turn + 0.5, down) - onCloak(turn - 0.5, down)
  let along = onCloak(turn, down + 0.01) - onCloak(turn, down - 0.01)
  result = unit(cross(along, around))

func onFloor(turn, away, high: float64): V =
  [sin(radians(turn)) * away, high, cos(radians(turn)) * away - 0.05]

func trailBone(c: Clay; hem, link: int): int = c.at(TrailA0 + hem * 3 + link)

func cloakGrip(c: Clay; turn, down: float64; hem = -1): Grip =
  ## With `hem`, only that trail's bones hold what is low.
  let chest = 1 - smooth(0.12, 0.34, down)
  let hips = smooth(0.3, 0.52, down)
  let trails = smooth(0.58, 0.84, down)
  let second = smooth(0.8, 1.06, down)
  if trails <= 0:
    result = grip([c.at(Chest), c.at(Waist), c.at(Hips)],
      [chest, (1 - chest) * (1 - hips), (1 - chest) * hips])
  elif hem >= 0:
    let third = smooth(1.05, 1.3, down)
    result = grip([c.at(Hips), c.trailBone(hem, 0), c.trailBone(hem, 1), c.trailBone(hem, 2)],
      [1 - trails, trails * (1 - second), trails * second * (1 - third), trails * second * third])
  else:
    let round = turn - floor(turn / 360) * 360
    var a = Hems.len - 1
    for i in 0..<Hems.len:
      if round >= Hems[i].turn: a = i
    let b = (a + 1) mod Hems.len
    func ahead(x: float64): float64 = (if x < 0: x + 360 else: x)
    let next = smooth(0.1, 0.9, ahead(round - Hems[a].turn) / ahead(Hems[b].turn - Hems[a].turn))
    if second <= 0:
      result = grip([c.at(Hips), c.trailBone(a, 0), c.trailBone(b, 0)],
        [1 - trails, trails * (1 - next), trails * next])
    else:
      result = grip([c.trailBone(a, 0), c.trailBone(b, 0), c.trailBone(a, 1), c.trailBone(b, 1)],
        [(1 - second) * (1 - next), (1 - second) * next, second * (1 - next), second * next])

proc plumeWidth(t: float64; k: Kept): float64 =
  smooth(-0.1, 0.3, t) * pow(max(0, 1 - pow(t, 1.9)), 0.86)

proc plume(): Curve = curve(plumeWidth)

# -----------------------------------------------------------------------------
# The head

func faceWay(v: V): V =
  ## From the face's directions to the world's.
  let (c, s) = (cos(radians(FaceTilt)), sin(radians(FaceTilt)))
  result = [v[0], v[1] * c + v[2] * s, v[2] * c - v[1] * s]

func onFace(x, y, z: float64): V = FaceAt + faceWay([x, y, z])

proc faceOutline(count: int): seq[Spot] =
  ## Once round, in even steps.
  var side: seq[Spot] = @[]
  for part in FaceSide:
    for i in 0..<60:
      let p = bezier(part, float64(i) / 60)
      side.add [p[0], p[1]]
  side.add [0.0, -0.445]
  var line = side
  for i in countdown(side.len - 2, 1): line.add [-side[i][0], side[i][1]]
  var far = @[0.0]
  for i in 0..<line.len:
    let (a, b) = (line[i], line[(i + 1) mod line.len])
    far.add far[i] + size(b[0] - a[0], b[1] - a[1])
  result = @[]
  var at = 0
  for i in 0..<count:
    let goal = float64(i) / float64(count) * far[line.len]
    while far[at + 1] < goal: inc at
    let t = (goal - far[at]) / (far[at + 1] - far[at])
    let (a, b) = (line[at], line[(at + 1) mod line.len])
    result.add [mix(a[0], b[0], t), mix(a[1], b[1], t)]

func faceHigh(x, y: float64): float64 =
  ## A bowl with two rounds for the eyes and a ridge between them.
  let eye = size(abs(x) - EyeAt[0], y - EyeAt[1])
  let (u, v, ridge) = (x / 0.74, y / 0.7, x / 0.045)
  result = 0.555 * sqrt(max(0.05, 1 - u * u - v * v)) +
    0.062 * (1 - smooth(0.06, EyeWide + 0.03, eye)) +
    0.03 * exp(-(ridge * ridge)) * smooth(-0.22, -0.06, y) * (1 - smooth(0.02, 0.16, y))

func faceNormal(x, y: float64): V =
  const Tiny = 0.001
  result = unit([-(faceHigh(x + Tiny, y) - faceHigh(x - Tiny, y)) / (2 * Tiny),
    -(faceHigh(x, y + Tiny) - faceHigh(x, y - Tiny)) / (2 * Tiny), 1.0])

proc face(m: var Mesh; head: int) =
  const Thick = 0.022
  let rim = faceOutline(FaceAround)
  let first = m.corners.len
  for row in 0..<FaceRows + 6:
    for i in 0..<FaceAround:
      let edge = rim[i]
      let (before, after) = (rim[(i + FaceAround - 1) mod FaceAround], rim[(i + 1) mod FaceAround])
      let inwards = unit([after[1] - before[1], before[0] - after[0], 0.0])
      let outwards: V = [-inwards[0], -inwards[1], 0.0]
      let share = min(1, float64(row) / float64(FaceRows - 1))
      let x = mix(FaceMiddle[0], edge[0], share)
      let y = mix(FaceMiddle[1], edge[1], share)
      let behind = max(0, row - FaceRows + 1)
      let high = faceHigh(x, y)
      let ahead = faceNormal(x, y)
      var (place, normal): (V, V) = ([x, y, high], ahead)
      if behind > 0:
        let turn = min(1, float64(behind) / 4) * PI / 2
        let back = if behind > 4: float64(behind - 4) * 0.07 else: 0.0
        place = [x, y, high - Thick] + outwards * (Thick * sin(turn)) +
          [0.0, 0.0, Thick * cos(turn) - back]
        normal = unit(outwards * sin(turn) + ahead * cos(turn))
      m.add Corner(p: onFace(place[0], place[1], place[2]), n: faceWay(normal),
        climb: [1.0, 0.0, 0.0], h: x,
        u: (1 - share) * size(edge[0] - FaceMiddle[0], edge[1] - FaceMiddle[1]),
        v: float64(i) / float64(FaceAround), pen: 0.6, seam: (if behind > 4: 0.0 else: 9.0),
        open: (if behind > 3: 0.4 else: 1.0), grip: grip(head))
  m.join first, FaceAround, FaceRows + 6, wrap = true

proc beakWidth(t: float64; k: Kept): float64 = 0.75 * pow(max(0, 1 - t), 0.7) + 0.25 * (1 - t)

proc tear(m: var Mesh; since: Mark; s: float64) =
  ## A bite out of the tuft's side.
  for i in since.corners..<m.corners.len:
    let (along, across) = (m.corners[i].u, m.corners[i].v)
    let deep = 0.13 * pow(max(0, 1 - abs(along - 0.58 + 0.12 * across) / 0.034), 0.85) *
      smooth(-0.3, 0.8, across)
    m.corners[i].p = m.corners[i].p + [-deep * s, deep * 0.3, 0.0]

proc ear(c: var Clay; first: Bone; s: float64) =
  c.part EarLook, pen = 0.55
  var m = newMesh()
  for i in 0..<EarTufts.len:
    let tuft = EarTufts[i]
    func aside(p: V; s: float64): V = [p[0] * s, p[1], p[2]]
    m.look.piece = EarLook.piece + i + (if s < 0: 4 else: 0)
    let isTorn = s > 0 and i == TornTuft
    let since = mark(m)
    lock m, bezier(aside(tuft.path[0], s), aside(tuft.path[1], s), aside(tuft.path[2], s),
      aside(tuft.path[3], s)), tuft.wide, [0.0, 0.25, 1.0], plume(), thick = 0.26, fold = 0.16,
      slant = 0.8, nu = 16, nv = (if isTorn: 64 else: 28),
      hang = hang(@[c.at(Head), c.at(first), c.at(first + 1)], @[(0.1, 0.45), (0.5, 0.9)])
    if isTorn: m.tear since, s
  c.exact m

proc earring(c: var Clay) =
  const
    Big = 0.062
    At: V = [0.665, 2.045, 0.055]
  c.part RingLook, pen = 0.4
  var m = newMesh()
  var line: seq[V] = @[]
  for i in 0..<12:
    let turn = float64(i) / 12 * Tau
    line.add At + [Big * cos(turn) * 0.55, Big * sin(turn) - Big, Big * cos(turn) * 0.85]
  let since = mark(m)
  tube m, line, 0.0125, n = 12, steps = 40, closed = true
  m.regrip since, grip([c.at(EarL0), c.at(EarL1)], [0.35, 0.65])
  c.exact m

proc head(c: var Clay) =
  c.part SkullLook, pen = 0.6
  c.egg Head, [0.0, FaceAt[1] + 0.02, 0.02], [0.6, 0.49, 0.52]
  c.egg Head, [0.0, 1.34, 0.1], [0.47, 0.32, 0.4], k = 0.16
  c.part FaceLook
  var plate = newMesh()
  plate.face c.at(Head)
  c.exact plate
  c.part BeakLook
  var beak = newMesh()
  lock beak, bezier(onFace(0, -0.045, 0.575), onFace(0, -0.075, 0.665), onFace(0, -0.13, 0.68),
    onFace(0, -0.205, 0.61)), 0.048, faceWay([0.0, 0.4, 1.0]), curve(beakWidth), thick = 1,
    under = 1, nu = 18, nv = 18, hang = hang(@[c.at(Head)])
  c.exact beak
  c.ear EarL0, 1
  c.ear EarR0, -1
  c.earring

# -----------------------------------------------------------------------------
# The cloak

type
  Cloak = object

proc spot(s: Cloak; u, v: float64): V = onCloak(-360 * u, v * 0.9)

proc trailBack(t: float64; k: Kept): V = unit(mix(k.points[0], Up, smooth(0.3, 0.7, t)))

proc trails(c: var Clay) =
  c.part TrailLook, pen = 0.55
  var m = newMesh()
  for i in 0..<Hems.len:
    let (turn, long) = (Hems[i].turn, Hems[i].long)
    m.look.piece = TrailLook.piece + i
    let since = mark(m)
    let low = onCloak(turn, 0.88, 0.02)
    lock m, bezier(onCloak(turn, 0.5, 0.01), low + [0.0, 0.03, 0.0],
      onFloor(turn + 3, mix(size(low[0], low[2] + 0.05), long, 0.5), 0.07),
      onFloor(turn + 16, long, 0.12)), 0.17,
      trail(trailBack, points = @[outOfCloak(turn, 0.55)]), plume(), thick = 0.16, fold = 0.18,
      under = 0.4, slant = 0.9, nu = 18, nv = 40, root = 0.8
    for k in since.corners..<m.corners.len:
      m.corners[k].grip = c.cloakGrip(turn, 0.5 + m.corners[k].u * 0.95, i)
  c.exact m

proc featherLine(t: float64; k: Kept): V =
  ## Numbers: turn, drift, top, tip, under, over, flick.
  template n(i: int): float64 = k.numbers[i]
  result = onCloak(n(0) + n(1) * t * t, mix(n(2), n(3), t),
    mix(n(4), n(5), smooth(0, 0.6, t)) + n(6) * t * t * t)

proc featherBack(t: float64; k: Kept): V =
  template n(i: int): float64 = k.numbers[i]
  let a = radians(n(0))
  result = outOfCloak(n(0) + n(1) * t * t, min(1, mix(n(2), n(3), t))) +
    unit([cos(a), 0.0, -sin(a)]) * (0.26 * (1 - 0.5 * t))

func at(w: Wave; i: int): float64 = w.middle + w.sway * sin(float64(i) * w.beat + w.start)

proc feathers(c: var Clay; row: Feathers) =
  c.part ink(ord(Night), row.piece), pen = 0.55
  var m = newMesh()
  for i in 0..<row.count:
    let turn = (float64(i) + 0.5) / float64(row.count) * 360 + row.turn
    let tip = row.tip.at(i)
    let numbers = @[turn, row.drift, row.top, tip, row.under, row.over, row.flick.at(i)]
    m.look.piece = row.piece + i
    let since = mark(m)
    lock m, trail(featherLine, numbers), row.wide, trail(featherBack, numbers), plume(),
      thick = 0.13, fold = 0.1, under = 0.4, slant = 0.9, nu = 16, nv = 28, root = 0.8
    for k in since.corners..<m.corners.len:
      let p = m.corners[k].p
      m.corners[k].grip = c.cloakGrip(arctan2(p[0], p[2] + 0.05) / (PI / 180),
        mix(row.top, tip, m.corners[k].u))
  c.exact m

proc cloak(c: var Clay) =
  c.part CloakLook, pen = 0.5
  var m = newMesh(CloakLook)
  cloth m, Cloak(), 96, 40, 0.02, closed = true, back = LiningLook, rim = LiningLook,
    inside = 0.5
  for k in 0..<m.corners.len:
    m.corners[k].grip = c.cloakGrip(-360 * m.corners[k].u, m.corners[k].v * 0.9)
  c.exact m
  c.trails
  for row in Rows: c.feathers row

# -----------------------------------------------------------------------------
# The arms

func onFinger(f: Finger; x, y, z: float64): V =
  [0.014 + x * f.size, Wrist - 0.105 - y * f.size, f.aside + f.lean * z * f.size]

proc clawWidth(t: float64; k: Kept): float64 = 0.043 * pow(1 - t, 0.66) + 0.002

proc arm(c: var Clay; upper: Bone; isLeft: bool) =
  ## From the bone of the upper arm the others count on.
  let (fore, hand, mitt, thumb) = (upper + 1, upper + 2, upper + 3, upper + 4)
  let holders = [mitt, mitt, thumb]
  c.framed c.hang(upper, fore):
    c.part ArmLook, towards([0.0, -1.0, 0.0]), pen = 0.55
    c.limb upper, [0.0, 0.02, 0.0], [0.0, Elbow, 0.0], 0.07, 0.048
    c.limb fore, [0.0, Elbow, 0.0], [0.0, Wrist, 0.0], 0.048, 0.04, k = 0.03
    c.part HandLook, pen = 0.55, res = Fine * 0.8
    c.egg hand, [0.0, Wrist - 0.045, 0.0], [0.052, 0.085, 0.085]
    for i in 0..<Fingers.len:
      let f = Fingers[i]
      c.limb holders[i], f.onFinger(0, 0, 0), f.onFinger(0.042, 0.075, 0.055), 0.056, 0.05,
        k = 0.025
    c.part ClawLook, pen = 0.55
    for i in 0..<Fingers.len:
      let f = Fingers[i]
      c.fit holders[i]:
        tube m, @[f.onFinger(0.03, 0.05, 0.03), f.onFinger(0.052, 0.11, 0.08),
          f.onFinger(0.055, 0.2, 0.15), f.onFinger(0.012, 0.29, 0.23),
          f.onFinger(-0.068, 0.35, 0.29)], curve(clawWidth), n = 18, steps = 26
    for i in 0..<7:
      let x = float64(i)
      let top = -0.12 - x * 0.088
      let long = 0.24 + 0.17 * sin((x + 0.8) / 7 * PI)
      let back = 0.55 - 0.05 * x
      c.part look(Night, WingLook.piece + i + (if isLeft: 0 else: 7)), pen = 0.5
      c.fit (if i < 3: upper else: fore):
        lock m, bezier([0.01, top, -0.02], [-0.1 * back, top - long * 0.33, -0.045],
          [-0.3 * back, top - long * 0.72, -0.05], [-0.52 * back, top - long, -0.03]), 0.074,
          [0.3, 0.0, -1.0], plume(), thick = 0.16, fold = 0.12, under = 0.5, slant = 0.9, nu = 12,
          nv = 20
    for i in 0..<3:
      let turn = radians(15 + 38 * float64(i))
      func aside(turn, away, y: float64): V = [cos(turn) * away, y, -sin(turn) * away]
      c.part look(Night, WingLook.piece + 14 + i + (if isLeft: 0 else: 3)), pen = 0.5
      c.fit upper:
        lock m, bezier(aside(turn, 0.02, -0.19), aside(turn, 0.062, -0.28),
          aside(turn, 0.08, -0.37), aside(turn, 0.135, (if i == 1: -0.56 else: -0.5))), 0.056,
          aside(turn, 1, 0), plume(), thick = 0.2, fold = 0.12, under = 0.5, slant = 0.9, nu = 12,
          nv = 20

proc necklace(c: var Clay) =
  c.part ChainLook, pen = 0.4
  var m = newMesh()
  for s in [1.0, -1.0]:
    chain m, @[[0.4 * s, 1.18, 0.3], [0.32 * s, 1.11, 0.46], [0.2 * s, 1.02, 0.575],
      [0.125 * s, 0.955, 0.625]], 0.026, 0.016, 0.0065, 10
  for k in 0..<m.corners.len:
    let p = m.corners[k].p
    let near = 1 - smooth(0, 0.17, size(abs(p[0]) - 0.125, p[1] - 0.955))
    m.corners[k].grip = grip([c.at(Chest), c.at(Pendant)], [1 - near, near])
  c.exact m
  c.part PendantLook, pen = 0.5
  c.fit Pendant:
    plate m, moved(moon(0.155, 0.66, 48), 0, 0, 90), 0.014, 0.009,
      on = looking([0.0, 0.91, 0.635], [0.0, 0.25, 1.0])

proc noxBody*(): Shape =
  var c = initClay(NoxShape, Fine, 0.07, 0.05, @[ArmLoose, TrailLoose, {Pendant}])
  c.head
  c.cloak
  c.arm UpperL, true
  c.arm UpperR, false
  c.necklace
  result = c.shape

# -----------------------------------------------------------------------------
# The crescent

func innerEdge(turn: float64): float64 =
  ## How far from the middle it begins: a circle that meets the outer edge at the
  ## tips.
  const Thin = Round - Wide
  let aside = (Round * Round - Thin * Thin) / (2 * (Thin - Round * cos(HalfTurn)))
  let r = aside + Thin
  let across = aside * sin(turn)
  result = sqrt(r * r - across * across) - aside * cos(turn)

func outerEdge(turn: float64): float64 =
  var bite = 0.0
  for n in Notches: bite += n.deep * max(0, 1 - abs(turn - n.at) / n.half)
  result = Round - bite

func onCrescent(turn, share, side: float64): V =
  ## `share` goes from the inner edge to the outer one, `side` from below to above.
  let inner = innerEdge(turn)
  let wide = Round - inner
  let away = if share < MoonShare: inner + wide * share
    else: mix(inner + wide * MoonShare, outerEdge(turn), (share - MoonShare) / (1 - MoonShare))
  let round = 1 - smooth(0, 0.55, share / MoonShare)
  let thick = 0.06 * pow(max(0, wide / Wide), 0.55) *
    (if share < MoonShare: sqrt(max(0, 1 - round * round))
      else: 0.05 + 0.95 * (1 - share) / (1 - MoonShare))
  let rise = turn / HalfTurn
  result = [sin(turn) * away, side * thick + 0.09 * (rise * rise), cos(turn) * away]

func crescentTurns(): seq[float64] =
  ## Even steps from tip to tip, but at a notch just its ends and its middle.
  result = @[]
  for i in 0..84:
    let turn = mix(-HalfTurn, HalfTurn, float64(i) / 84)
    var isFree = true
    for n in Notches: isFree = isFree and abs(turn - n.at) > n.half * 1.3
    if isFree: result.add turn
  for n in Notches:
    for turn in [n.at - n.half, n.at, n.at + n.half]:
      var i = result.len
      result.add turn
      while i > 0 and result[i - 1] > turn:
        result[i] = result[i - 1]
        dec i
      result[i] = turn

proc crescentSkin(m: var Mesh; paint: int; rows: seq[Spot]) =
  ## Each row is a share of the width and a side.
  m.look = ink(paint, 0)
  let since = mark(m)
  let turns = crescentTurns()
  for turn in turns:
    for row in rows:
      let share = row[0]
      let isDark = share < MoonShare
      m.add Corner(p: onCrescent(turn, share, row[1]), n: Up,
        h: (if isDark: share * (Round - innerEdge(turn)) else: turn * Round),
        climb: (if isDark: [sin(turn), 0.0, cos(turn)] else: [cos(turn), 0.0, -sin(turn)]),
        u: share, v: turn / HalfTurn, pen: 0.55)
  m.join since.corners, rows.len, turns.len
  m.relax since

proc crescent*(): Shape =
  func inwards(stop: float64; i: int): float64 = stop * pow(float64(i) / 12, 1.5)
  var m = newMesh()
  var dark: seq[Spot] = @[]
  for i in countdown(12, 0): dark.add [inwards(MoonShare - 1e-6, i), 1.0]
  for i in 1..12: dark.add [inwards(0.985, i), -1.0]
  m.crescentSkin 0, dark
  m.crescentSkin 1, @[[MoonShare, 1.0], [mix(MoonShare, 1, 0.5), 1.0], [0.985, 1.0], [1.0, 0.4],
    [1.0, -0.4], [0.985, -1.0]]
  result = shape(m)
