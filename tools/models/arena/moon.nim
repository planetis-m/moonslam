## The moon: a ball with craters, a face on its front, and what comes and goes with its
## moods: legs, stars, drops of sweat.

import kit/geometry
from ../../../core/kinds import MoonRadius
import ../../../gfx/shapes
import ".."/[forms, meshes, outlines, vectors]

type
  Paint {.pure.} = enum
    Rock, Glaze, Brass, Dark

  Crater = object
    x, y, r: float64

  Fold = object
    ## A soft roll of rock along a line on the face.
    path: Trail                ## right, up and out from the ball
    wide, thick: Curve
    count, around: int         ## of corners
    bones: seq[int]            ## along it
    box: float64 = 0.8         ## below 1 it is squarer
    side: float64 = 1
    isShaggy: bool

const
  Radius = float64(MoonRadius)

  # The bones, as in rig/moon.nim; the pairs begin with the left one.
  BallBone = 0
  NoseBone = 1
  CheekBone = 2
  EyeBone = 4
  LidBone = 6
  BagBone = 8
  BrowBone = 10
  CornerBone = 16
  UpBone = 18
  LowBone = 21
  ChinBone = 24
  HaloBone = 25
  DropBone = 26
  LegBone = 29
  TongueBone = 31
  BoneCount = 32

  # The parts, as the moon's look counts them.
  BallPart = 0
  NosePart = 1
  WingPart = 2
  CheekPart = 3
  EyePart = 5
  LidPart = 7
  BagPart = 9
  BrowPart = 11
  UpPart = 13
  LowPart = 14
  ChinPart = 15
  MouthPart = 16
  RingPart = 17
  TonguePart = 18
  StarPart = 20
  DropPart = 30
  LegPart = 40

  # Where things are on the flat face, those on the left.
  NoseAt: Spot = [0.0, -0.36]
  ChinAt: Spot = [0.0, -2.06]
  CheekAt: Spot = [1.62, -0.86]
  EyeAt: Spot = [1.0, 0.14]
  EyeWide = 0.63
  EyeDeep = 0.36
  EyeAhead = 0.6               ## how much the eyes look ahead rather than out
  MouthMiddle: Spot = [0.0, -1.16]
  MouthSide: Spot = [0.62, -1.22]
  MouthCorner: Spot = [1.02, -1.52]
  Brow: array[3, V] = [[0.3, 0.9, 0.0], [1.1, 1.22, 0.0], [2.02, 1.1, 0.0]]
  Lips: array[5, V] = [[1.02, -1.52, 0.0], [0.62, -1.22, 0.0], [0.0, -1.16, 0.0],
    [-0.62, -1.22, 0.0], [-1.02, -1.52, 0.0]]
  Tongue: array[6, V] = [[0.0, 0.02, -0.3], [0.0, 0.04, 0.1], [0.0, 0.06, 0.6], [0.0, -0.3, 0.74],
    [0.0, -0.66, 0.66], [0.0, -1.04, 0.5]]
  LegX = 0.98
  LegY = -2.05
  LegLong = 2.05

  RingAt = 1.98                ## down from the top of the ball
  RingHalf = 0.24
  RingHigh = 0.12

  Craters = [
    Crater(x: -1.24, y: 3.02, r: 0.47), Crater(x: 0.1, y: 2.92, r: 0.22),
    Crater(x: 1.3, y: 3.1, r: 0.34), Crater(x: 3.16, y: -0.86, r: 0.44),
    Crater(x: -3.06, y: -0.4, r: 0.32), Crater(x: 2.62, y: -2.3, r: 0.4),
    Crater(x: -2.36, y: -2.3, r: 0.34), Crater(x: 2.62, y: 0.62, r: 0.22),
    Crater(x: -2.5, y: 0.86, r: 0.15), Crater(x: -1.1, y: -2.4, r: 0.13),
    Crater(x: -3.36, y: 1.3, r: 0.4), Crater(x: 3.4, y: 1.5, r: 0.26),
    Crater(x: 0.86, y: -3.2, r: 0.34), Crater(x: -0.8, y: -3.46, r: 0.22),
    Crater(x: 0.62, y: 3.9, r: 0.26), Crater(x: 0.36, y: 5.02, r: 0.6),
    Crater(x: -1.72, y: 4.62, r: 0.3), Crater(x: 2.46, y: 4.42, r: 0.42),
    Crater(x: -3.1, y: 3.6, r: 0.46), Crater(x: 3.6, y: 2.96, r: 0.4),
    Crater(x: -0.9, y: 6.1, r: 0.44), Crater(x: 1.56, y: 6.24, r: 0.66),
    Crater(x: -3.0, y: 5.7, r: 0.62), Crater(x: 4.6, y: 4.3, r: 0.6),
    Crater(x: 5.2, y: -1.2, r: 0.56), Crater(x: -5.0, y: -2.4, r: 0.62),
    Crater(x: 1.2, y: -5.5, r: 0.7), Crater(x: -2.6, y: -6.1, r: 0.42),
    Crater(x: 4.0, y: -5.2, r: 0.36), Crater(x: -6.2, y: 1.0, r: 0.72),
    Crater(x: 6.4, y: 2.4, r: 0.44), Crater(x: 0.5, y: 8.1, r: 0.52)]

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

# -----------------------------------------------------------------------------
# Places on the ball

func onBall(x, y: float64; away = 0.0): V =
  ## A place of the flat face, wrapped round the ball.
  let far = size(x, y)
  let turn = far / Radius
  let share = if far > 1e-6: sin(turn) / far else: 1 / Radius
  let high = Radius + away
  result = [x * share * high, y * share * high, cos(turn) * high]

func flattened(way: V): Spot =
  ## Where on the flat face that direction from the middle is.
  let far = size(way[0], way[1])
  let long = arccos(within(way[2], -1, 1)) * Radius
  result = if far < 1e-6: [0.0, 0.0] else: [way[0] / far * long, way[1] / far * long]

func upright(at, ahead: V): Frame =
  ## With z ahead and x level.
  let x = unit([ahead[2], 0.0, -ahead[0]])
  result = Frame(x: x, y: cross(ahead, x), z: ahead, at: at)

func facePlace(x, y: float64; away = 0.0; turn = 0.0): Frame =
  let at = onBall(x, y, away)
  result = upright(at, unit(at))
  if turn != 0:
    let (c, s) = (cos(turn), sin(turn))
    result = Frame(x: result.x * c + result.y * s, y: result.y * c - result.x * s, z: result.z,
      at: at)

func socket(side: float64): Frame =
  let at = onBall(EyeAt[0] * side, EyeAt[1], -EyeDeep)
  result = upright(at, unit(mix(unit(at), [0.0, 0.0, 1.0], EyeAhead)))

func restPlaces(): array[BoneCount, V] =
  result = default(array[BoneCount, V])
  result[NoseBone] = onBall(NoseAt[0], NoseAt[1])
  result[ChinBone] = onBall(ChinAt[0], ChinAt[1])
  for i in 0..1:
    let side = float64(1 - 2 * i)
    result[CheekBone + i] = onBall(CheekAt[0] * side, CheekAt[1])
    for bone in [EyeBone, LidBone, BagBone]: result[bone + i] = socket(side).at
    result[LegBone + i] = [LegX * side, LegY, 0.0]
    for k in 0..2: result[BrowBone + i * 3 + k] = onBall(Brow[k][0] * side, Brow[k][1])
    result[CornerBone + i] = onBall(MouthCorner[0] * side, MouthCorner[1])
    for bone in [UpBone, LowBone]: result[bone + i * 2] = onBall(MouthSide[0] * side, MouthSide[1])
  for bone in [UpBone + 1, LowBone + 1, TongueBone]: result[bone] = onBall(0, MouthMiddle[1])

# -----------------------------------------------------------------------------
# Along a row of points

func shares(count: int; along: float64): seq[float64] =
  ## How much each of the points counts there, in a smooth curve that begins at the
  ## first and ends at the last.
  let last = float64(count - 2)
  let t = min(last - 1e-9, max(0, along) * last)
  let start = int(floor(t))
  func knot(i, count: int): float64 = float64(min(count - 2, max(0, i - 2)))
  var some = @[1.0]
  for level in 1..2:
    var next = newSeq[float64](level + 1)
    for i in 0..<level:
      let low = knot(start + 3 - level + i, count)
      let high = knot(start + 3 + i, count)
      let part = if high > low: some[i] / (high - low) else: 0.0
      next[i] += (high - t) * part
      next[i + 1] += (t - low) * part
    some = next
  result = newSeq[float64](count)
  for i in 0..2: result[start + i] = some[i]

func along(points: openArray[V]; t: float64): V =
  let parts = shares(points.len, t)
  result = [0.0, 0.0, 0.0]
  for i in 0..<points.len: result = result + points[i] * parts[i]

func gripAlong(bones: seq[int]; t: float64): Grip =
  if bones.len == 1: result = grip(bones[0])
  else:
    let parts = shares(bones.len, t)
    var own: seq[int] = @[]
    var weights: seq[float64] = @[]
    for i in 0..<bones.len:
      if parts[i] > 1e-5:
        own.add bones[i]
        weights.add parts[i]
    result = grip(own, weights)

func lipBones(first: int): seq[int] =
  @[CornerBone, first, first + 1, first + 2, CornerBone + 1]

func roundEnds(t, head, tail: float64): float64 =
  let left = 1 - min(1, min(t / head, (1 - t) / tail))
  result = sqrt(max(0, 1 - left * left))

# -----------------------------------------------------------------------------
# The ball

func craters(): seq[V] =
  result = @[]
  for c in Craters: result.add unit(onBall(c.x, c.y))

func ground(way: V; middles: seq[V]): (float64, float64) =
  ## How high the ground is there, and how open.
  let flat = flattened(way)
  let (x, y) = (flat[0], flat[1])
  let aside = abs(x)
  let face = smooth(3.3, 2.4, size(x, y + 0.2))
  var high = 0.045 * (sin(way[0] * 3.1 + way[1] * 1.3 + 0.7) *
    cos(way[1] * 2.3 - way[2] * 1.7 + 1.1) +
    sin(way[2] * 4.3 + way[0] * 2.2 - 0.4) * cos(way[1] * 3.7 + 0.9)) * (1 - face)
  var open = 1.0
  for i in 0..<Craters.len:
    let wide = Craters[i].r
    let away = arccos(within(dot(way, middles[i]), -1, 1)) * Radius / wide
    if away <= 1.7:
      high += (if away < 1: -0.3 * wide * (1 - pow(away, 4)) + 0.1 * wide
        else: 0.1 * wide * smooth(1.7, 1, away))
      open = min(open, mix(0.55, 1, smooth(0.5, 1, away)))
  let eye = size((aside - EyeAt[0]) / 0.98, (y - EyeAt[1]) / 0.8)
  high -= 0.26 * smooth(1.1, 0.6, eye)
  open = min(open, mix(0.15, 1, smooth(0.72, 1.16, eye)))
  high -= 0.13 * smooth(1.15, 0.7, size(x / 1.25, (y + 1.72) / 0.82))
  let nose = size(max(0, aside - 0.3), max(0, abs(y + 0.15) - 0.62))
  let ring = abs(size(x, y) - RingAt) + (if y > 0: 0.0 else: 9.0)
  open = min(open, min(mix(0.45, 1, smooth(0, 0.5, nose)), mix(0.5, 1, smooth(0, 0.34, ring))))
  result = (high, open)

proc ball(m: var Mesh) =
  let (across, down) = (208, 124)
  let climb = unit([0.12, 0.96, 0.26])
  let middles = craters()
  m.look = look(Rock, BallPart)
  let since = mark(m)
  for r in 0..<down:
    let up = PI * pow(float64(r) / float64(down - 1), 1.28)
    for i in 0..<across:
      let turn = float64(i) / float64(across) * Tau
      let way: V = [sin(up) * cos(turn), sin(up) * sin(turn), cos(up)]
      let (high, open) = ground(way, middles)
      let p = way * (Radius + high)
      m.add Corner(p: p, n: way, h: dot(p, climb), climb: climb, open: open, pen: 0.7)
  m.join since.corners, across, down, wrap = true, flip = true
  m.relax since

proc ring(m: var Mesh) =
  let turn = RingAt / Radius
  let ahead: V = [0.0, sin(turn), cos(turn)]
  let up: V = [0.0, cos(turn), -sin(turn)]
  m.look = look(Brass, RingPart)
  band m, ovalTrack(Radius + RingHigh * 0.35), RingHigh, RingHalf, 200, 16, 0.42,
    on = Frame(x: cross(up, ahead), y: up, z: ahead, at: [0.0, 0.0, 0.0])

# -----------------------------------------------------------------------------
# What the face is made of

proc swelling(m: var Mesh; on: Frame; half: V; bone, across: int; climb: V = [0.25, 0.86, 0.45];
    reach = 118.0) =
  ## The part of an egg that comes out of the ball, `reach` degrees down from its top.
  let normals = facing(on)
  let own = unit(climb)
  let way = unit(turned(normals, own))
  let down = max(6, nearest(float64(across) * 0.42))
  let first = m.corners.len
  for r in 0..<down:
    let up = radians(float64(r) / float64(down - 1) * reach)
    for i in 0..<across:
      let turn = float64(i) / float64(across) * Tau
      let d: V = [sin(up) * cos(turn), sin(up) * sin(turn), cos(up)]
      let flat: V = [d[0] * half[0], d[1] * half[1], d[2] * half[2]]
      let p = on * flat
      let away = size(p) - Radius
      m.add Corner(p: p,
        n: unit(turned(normals, unit([d[0] / half[0], d[1] / half[1], d[2] / half[2]]))),
        h: dot(flat, own), climb: way, seam: max(0, away),
        open: mix(0.45, 1, smooth(0, 0.22, away)), pen: 0.62, grip: grip(bone))
  m.join first, across, down, wrap = true, flip = true

proc fold(m: var Mesh; f: Fold) =
  proc middle(path: Trail; t: float64): V =
    let p = path.at(within(t))
    onBall(p[0], p[1], p[2])
  func squared(x, box: float64): float64 = signOf(x) * pow(abs(x), box)
  let since = mark(m)
  let (start, stop) = (radians(-58), radians(238))
  var ways, normals, sides, middles: seq[V] = @[]
  var far: seq[float64] = @[]
  for i in 0..<f.count:
    let t = float64(i) / float64(f.count - 1)
    let c = middle(f.path, t)
    middles.add c
    ways.add unit(middle(f.path, t + 0.01) - middle(f.path, t - 0.01))
    normals.add unit(c)
    sides.add unit(cross(normals[i], ways[i])) * f.side
    far.add(if i == 0: 0.0 else: far[i - 1] + size(c - middles[i - 1]))
  for k in 0..<f.around:
    let turn = mix(start, stop, float64(k) / float64(f.around - 1))
    for i in 0..<f.count:
      let t = float64(i) / float64(f.count - 1)
      let tuft = if f.isShaggy: 1 + (if turn < 2.2: 0.085 else: 0.02) *
          sin(t * 31 + cos(turn) * 2.2 + 1 - f.side) * smooth(0.02, 0.12, t) * smooth(1, 0.9, t)
        else: 1.0
      let p = middles[i] + sides[i] * (squared(cos(turn), f.box) * f.wide.at(t) * tuft) +
        normals[i] * (squared(sin(turn), f.box) * f.thick.at(t) * tuft)
      let away = size(p) - Radius
      m.add Corner(p: p, n: normals[i], h: far[i], climb: ways[i], seam: max(0, away),
        open: mix(0.4, 1, smooth(0, 0.2, away)), u: t, v: turn, pen: 0.62,
        grip: gripAlong(f.bones, t))
  m.join since.corners, f.count, f.around, flip = f.side > 0
  m.relax since

proc lid(m: var Mesh; on: Frame; bone: int; isBag: bool) =
  ## A thick skin round the eye: the lid from above, the bag from below.
  func wrinkle(down, aside: float64; isBag: bool): float64 =
    if isBag: 0.11 * smooth(6, 30, down) * smooth(74, 44, down) * cos(aside)
    else: 0.055 * smooth(34, 46, down)
  const EdgeRows = 6           # round the edge
  let way = if isBag: -1.0 else: 1.0
  let inner = EyeWide + (if isBag: 0.01 else: 0.012)
  let outer = EyeWide + (if isBag: 0.1 else: 0.15)
  let stop = radians(if isBag: 104.0 else: 118.0)
  let (across, rows) = (56, (if isBag: 22 else: 26))
  let half = (outer - inner) / 2
  let share = half / outer
  let since = mark(m)
  for r in 0..<EdgeRows + rows:
    let round = radians(mix(-90, 78, float64(r) / 5))
    let down = if r < EdgeRows: share - share * cos(round)
      else: mix(share, stop, pow(float64(r - EdgeRows + 1) / float64(rows), 1.15))
    for i in 0..<across:
      let aside = radians(mix(-88, 88, float64(i) / float64(across - 1)))
      let corner = smooth(52, 86, abs(aside) / (PI / 180))
      let away = (if r < EdgeRows: (outer + inner) / 2 + half * sin(round)
        else: outer + wrinkle(down / (PI / 180), aside, isBag) * (1 - corner)) -
        corner * (outer - inner) * 0.8
      let d: V = [sin(aside), cos(aside) * sin(down) * way, cos(aside) * cos(down)]
      let p = on * (d * away)
      m.add Corner(p: p, n: turned(on, d), h: down * outer,
        climb: turned(on, [0.0, cos(down) * way, -sin(down)]),
        open: mix(0.62, 1, smooth(-0.15, 0.12, size(p) - Radius)), u: aside, v: down, pen: 0.66,
        grip: grip(bone))
  m.join since.corners, across, EdgeRows + rows, flip = isBag
  m.relax since

# -----------------------------------------------------------------------------
# The face

proc nosePath(t: float64; k: Kept): V = [0.05 * sin(t * 3), mix(1.1, -0.24, t), -0.04]
proc noseWide(t: float64; k: Kept): float64 = mix(0.23, 0.33, t) * roundEnds(t, 0.22, 0.12)
proc noseThick(t: float64; k: Kept): float64 =
  mix(0.12, 0.66, pow(t, 1.25)) * roundEnds(t, 0.2, 0.16)

proc nose(m: var Mesh) =
  m.look = look(Rock, NosePart)
  m.fold Fold(path: trail(nosePath), wide: curve(noseWide), thick: curve(noseThick), count: 30,
    around: 26, bones: @[NoseBone], box: 0.95)
  m.swelling facePlace(NoseAt[0] + 0.02, NoseAt[1] - 0.1, 0.27, 0.06), [0.52, 0.43, 0.5], NoseBone,
    64
  m.look = look(Rock, WingPart)
  for side in [1.0, -1.0]:
    m.swelling facePlace(0.43 * side, -0.62, 0.06), [0.27, 0.25, 0.34], NoseBone, 40,
      [0.4 * side, 0.7, 0.5]

proc browPath(t: float64; k: Kept): V =
  let p = along(Brow, t)
  result = [p[0] * k.numbers[0], p[1], 0.1]

proc browWide(t: float64; k: Kept): float64 =
  mix(0.37, 0.17, pow(t, 1.5)) * roundEnds(t, 0.12, 0.22)

proc browThick(t: float64; k: Kept): float64 = mix(0.46, 0.26, t) * roundEnds(t, 0.14, 0.24)

proc eyeAndCheek(m: var Mesh; i: int) =
  let side = float64(1 - 2 * i)
  m.look = look(Rock, CheekPart + i)
  m.swelling facePlace(CheekAt[0] * side, CheekAt[1], -0.1, -0.3 * side) * turnX(-0.3),
    [0.78, 0.62, 0.36], CheekBone + i, 64, [0.45 * side, 0.75, 0.5]
  let eye = socket(side)
  m.look = look(Glaze, EyePart + i)
  m.swelling eye, [EyeWide, EyeWide, EyeWide], EyeBone + i, 56, Up, 128
  m.look = look(Rock, LidPart + i)
  m.lid eye, LidBone + i, isBag = false
  m.look = look(Rock, BagPart + i)
  m.lid eye, BagBone + i, isBag = true
  let first = BrowBone + i * 3
  m.look = look(Rock, BrowPart + i)
  m.fold Fold(path: trail(browPath, @[side]), wide: curve(browWide), thick: curve(browThick),
    count: 120, around: 30, bones: @[first, first + 1, first + 2], box: 0.66, side: side,
    isShaggy: true)

func swell(t, sharp: float64): float64 = pow(max(0, sin(PI * t)), sharp)

proc upperWide(t: float64; k: Kept): float64 =
  let dip = (t - 0.5) / 0.1
  result = (0.05 + 0.135 * swell(t, 0.8) * (1 - 0.22 * exp(-(dip * dip)))) *
    roundEnds(t, 0.05, 0.05)

proc upperThick(t: float64; k: Kept): float64 =
  (0.1 + 0.2 * swell(t, 0.7)) * roundEnds(t, 0.06, 0.06)

proc upperPath(t: float64; k: Kept): V = along(Lips, t) + [0.0, upperWide(t, k) * 0.86, 0.02]

proc lowerWide(t: float64; k: Kept): float64 =
  (0.04 + 0.235 * swell(t, 1.5)) * roundEnds(t, 0.05, 0.05)

proc lowerThick(t: float64; k: Kept): float64 =
  (0.09 + 0.33 * swell(t, 1.3)) * roundEnds(t, 0.06, 0.06)

proc lowerPath(t: float64; k: Kept): V = along(Lips, t) + [0.0, -lowerWide(t, k) * 0.86, 0.03]

proc mouth(m: var Mesh) =
  m.look = look(Rock, UpPart)
  m.fold Fold(path: trail(upperPath), wide: curve(upperWide), thick: curve(upperThick), count: 72,
    around: 22, bones: lipBones(UpBone), box: 0.86)
  m.look = look(Rock, LowPart)
  m.fold Fold(path: trail(lowerPath), wide: curve(lowerWide), thick: curve(lowerThick), count: 72,
    around: 22, bones: lipBones(LowBone), box: 0.86)
  m.look = look(Dark, MouthPart)
  let first = m.corners.len
  for r in 0..1:
    for i in 0..<64:
      let t = float64(i) / 63
      let lip = along(Lips, t)
      let half = 0.012 + 0.06 * max(0, sin(PI * t))
      let p = onBall(lip[0], lip[1] + (if r == 1: -half else: half), 0.05)
      m.add Corner(p: p, n: unit(p), h: lip[1], u: t, v: float64(r), pen: 0,
        grip: gripAlong(lipBones(if r == 1: LowBone else: UpBone), t))
  m.join first, 64, 2

proc tongue(m: var Mesh) =
  let (rows, around) = (40, 24)
  let on = facePlace(0, MouthMiddle[1])
  let since = mark(m)
  m.look = look(Rock, TonguePart)
  for r in 0..<rows:
    let t = float64(r) / float64(rows - 1)
    let middle = along(Tongue, within(t))
    let way = unit(along(Tongue, within(t + 0.01)) - along(Tongue, within(t - 0.01)))
    let top: V = [0.0, way[2], -way[1]]
    let late = max(0, (t - 0.8) / 0.2)
    let tip = max(0, 1 - late * late)
    let round = sqrt(tip)
    for i in 0..<around:
      let turn = float64(i) / float64(around) * Tau
      let (c, s) = (cos(turn), sin(turn))
      let x = c * (0.3 + 0.09 * smooth(0.2, 0.8, t)) * round
      let groove = x / 0.09
      let high = s * 0.105 * (0.3 + 0.7 * round) - 0.035 * exp(-(groove * groove)) * max(0, s)
      m.add Corner(p: on * (middle + [x, 0.0, 0.0] + top * high),
        n: unit(turned(on, top * s + [c * 0.35, 0.0, 0.0])), h: t * 1.7, climb: turned(on, way),
        u: t, v: (if s > 0: x else: 9.0), pen: 0.6)
  m.join since.corners, around, rows, wrap = true
  m.relax since
  m.regrip since, grip(TongueBone)

# -----------------------------------------------------------------------------
# What comes and goes

proc stars(m: var Mesh) =
  for i in 0..<5:
    let since = mark(m)
    m.look = look(Brass, StarPart + i)
    plate m, star(5, 0.34, 0.46), 0.07, 0.03, steps = 1,
      on = turnBy(0, float64(i) / 5 * Tau, 0) * frame([0.0, 0.0, 1.0])
    m.regrip since, grip(HaloBone)

proc drops(m: var Mesh) =
  let (across, down) = (24, 16)
  for i in 0..<3:
    let since = mark(m)
    m.look = look(Glaze, DropPart + i)
    for r in 0..<down:
      let t = float64(r) / float64(down - 1)
      let wide = 0.21 * sin(PI * pow(t, 1.9))
      let y = 0.4 - t * 0.66
      for k in 0..<across:
        let turn = float64(k) / float64(across) * Tau
        m.add Corner(p: [wide * cos(turn), y, wide * sin(turn)],
          n: unit([cos(turn), 0.3, sin(turn)]), h: y)
    m.join since.corners, across, down, wrap = true
    m.relax since
    m.regrip since, grip(DropBone + i)

proc leg(m: var Mesh; i: int) =
  let (across, down) = (36, 16)
  let side = float64(1 - 2 * i)
  let x = LegX * side
  let since = mark(m)
  m.look = look(Rock, LegPart + i)
  for r in 0..<down:
    let t = float64(r) / float64(down - 1)
    let wide = mix(0.58, 0.4, smooth(0, 0.7, t)) + 0.05 * sin(t * 15)
    for k in 0..<across:
      let turn = float64(k) / float64(across) * Tau
      m.add Corner(p: [x + wide * cos(turn), LegY - t * (LegLong - 0.3), wide * sin(turn)],
        n: unit([cos(turn), 0.15, sin(turn)]), h: LegY - t * LegLong, pen: 0.66)
  m.join since.corners, across, down, wrap = true
  m.swelling turnBy(0, 0.22 * side, 0).moved([x + 0.06 * side, LegY - LegLong + 0.36, 0.26]),
    [0.56, 0.38, 0.86], LegBone + i, 56, [0.1, 0.9, 0.3], 180
  m.regrip since, grip(LegBone + i)

proc moonShape*(): Shape =
  var m = newMesh()
  m.ball
  m.ring
  m.nose
  m.look = look(Rock, ChinPart)
  m.swelling facePlace(ChinAt[0], ChinAt[1] - 0.05, -0.05), [0.66, 0.44, 0.36], ChinBone, 56,
    [-0.2, 0.8, 0.55]
  for i in 0..1: m.eyeAndCheek i
  m.mouth
  m.tongue
  m.stars
  m.drops
  for i in 0..1: m.leg i
  var bones: seq[ShapeBone] = @[]
  let places = restPlaces()
  for i in BallBone..<BoneCount:
    let p = places[i]
    bones.add ShapeBone(name: $i, parent: -1,
      at: vec3(float32(p[0]), float32(p[1]), float32(p[2])))
  result = m.shape(bones)
