## Laika's satellite, mended with tape: a ball with an eye, two wings that fold, four
## aerials, a lamp below, and the sparks and flames of its fall.

import kit/geometry
import ../../../gfx/shapes
import ".."/[forms, meshes, outlines, vectors]

type
  Paint {.pure.} = enum
    Chrome, Brass, Rubber, Team, Green, Cream, Pale, Tennis, Tape, Hot, Flame, Glass

  Aerial = object
    root, way: V
    long: float64

  DogBone = object
    long: float64

  BittenLeaf = object
    ## The last leaf of a wing. Something took a bite of it.
    half: float64

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  HullLook = look(Chrome, 1)
  CollarLook = look(Team, 2)
  StudLook = look(Brass, 3)
  TagLook = look(Brass, 4)
  SocketLook = look(Rubber, 5)
  EyeLook = look(Glass, 6)
  StrutLook = look(Chrome, 8)
  HingeLook = look(Brass, 9)
  LeafLook = look(Pale, 10)
  FootLook = look(Rubber, 11)
  WireLook = look(Chrome, 12)
  TennisLook = look(Tennis, 13)
  BulbLook = look(Hot, 14)
  BoneLook = look(Cream, 15)
  WrapLook = look(Tape, 16)
  TapeLook = look(Tape, 17)
  BellowsLook = look(Rubber, 18)
  LampLook = look(Green, 19)
  RingLook = look(Brass, 20)
  LensLook = look(Hot, 21)
  ArcLook = look(Hot, 22)
  FlameLook = look(Flame, 23)
  BowLook = look(Hot, 24)

  # which bone is which, as in rig/heroes/laika_sputnik
  BallBone = 0
  LampBone = 1
  WingBone = 2                 ## each wing has two
  AerialBone = 6               ## each aerial has three
  ArcBone = 18
  FlameBone = 21
  Bones = 24

  Radius = 0.54
  Shoulder = 0.66
  Elbow = 1.232
  Leaves = [(0.74, 1.215), (1.25, 1.725)]
  LeafDeep = 0.315
  Links = [0.34, 0.67]         ## where an aerial's next bone takes over
  LampY = -0.46
  Flames = 13

template held(m: var Mesh; bone: int; own: Ink; body: untyped) =
  ## What `body` adds has this ink and is on this bone.
  block:
    let since = mark(m)
    m.look = own
    body
    m.regrip since, grip(bone)

func onCircle(degrees: float64): V = [sin(radians(degrees)), 0.0, cos(radians(degrees))]

# -----------------------------------------------------------------------------
# Outlines

proc at(b: DogBone; x, y: float64): float64 =
  let r = b.long * 0.135
  let half = b.long / 2 - r
  let knobs = min(size(abs(x) - half, y - r * 0.8), size(abs(x) - half, y + r * 0.8)) - r
  result = joined(toTaper(x, y, [-half, 0.0], [half, 0.0], r * 0.72, r * 0.72), knobs, r * 0.5)

proc boneOutline(long, step: float64): seq[Loop] =
  let r = long * 0.135
  result = traced(DogBone(long: long), -long / 2 - r, -r * 3, long / 2 + r, r * 3, step)

proc at(l: BittenLeaf; x, y: float64): float64 =
  result = max(abs(x) - l.half, abs(y) - LeafDeep)
  for (ax, ay, r) in [(l.half + 0.012, LeafDeep + 0.005, 0.105),
      (l.half - 0.118, LeafDeep + 0.028, 0.075), (l.half + 0.03, LeafDeep - 0.128, 0.078)]:
    result = max(result, r - size(x - ax, y - ay))

func tapeOutline(long, wide: float64): seq[Loop] =
  ## With torn ends.
  var l: Loop = @[]
  for s in [1.0, -1.0]:
    for i in 0..8:
      let torn = if i mod 2 == 1: 0.022 else: float64(i mod 3) * 0.004
      l.add [s * (long / 2 - torn), s * mix(-wide, wide, float64(i) / 8)]
  result = @[l]

# -----------------------------------------------------------------------------
# The ball

proc hull(m: var Mesh) =
  held m, BallBone, HullLook: ball m, [0.0, 0.0, 0.0], Radius, 84
  held m, BallBone, CollarLook: band m, ovalTrack(Radius + 0.012), 0.046, 0.078, 96, 18, 0.62
  for turn in [15.0, 45.0, 135.0, 165.0, 195.0, 225.0, 315.0, 345.0]:
    let way = onCircle(turn)
    held m, BallBone, StudLook:
      lathe m, @[[0.056, -0.012], [0.052, 0.018], [0.03, 0.05], [0.001, 0.086]], 18,
        on = standing(way * (Radius + 0.05), way)
  held m, BallBone, TagLook:
    band m, ovalTrack(0.034), 0.009, 0.009, 20, 8,
      on = looking([0.0, -0.1, Radius + 0.045], [1.0, 0.0, 0.0])
    plate m, boneOutline(0.25, 0.008), 0.013, 0.007, steps = 3,
      on = looking([0.0, -0.185, Radius + 0.05], [0.0, -0.12, 1.0])
  let ahead = unit([0.0, 0.42, 0.91])
  let eye = standing(ahead * (Radius * 0.95), ahead)
  held m, BallBone, SocketLook: band m, ovalTrack(0.186), 0.036, 0.056, 52, 14, 0.8, on = eye
  held m, BallBone, EyeLook:
    lathe m, @[[0.176, 0.0], [0.168, 0.034], [0.128, 0.072], [0.066, 0.092], [0.001, 0.098]], 48,
      on = eye

proc plasters(m: var Mesh) =
  ## Two strips of tape, crossed, with rough edges.
  let way = unit([-0.66, 0.56, 0.36])
  let x = unit(cross(Up, way))
  let y = cross(way, x)
  held m, BallBone, TapeLook:
    for (turn, long, wide, lift) in [(24.0, 0.235, 0.05, 0.006), (-52.0, 0.205, 0.05, 0.01)]:
      let ahead = x * cos(radians(turn)) + y * sin(radians(turn))
      let aside = cross(way, ahead)
      let first = m.corners.len
      for k in 0..8:
        let b = float64(k) / 8 * 2 - 1
        let half = if k mod 2 == 1: long - 0.02 else: long
        for i in 0..26:
          let a = (float64(i) / 26 * 2 - 1) * half
          let n = unit(way + (ahead * (a / Radius) + aside * (b * wide / Radius)))
          m.add Corner(p: n * (Radius + lift), n: n, h: b * wide, climb: aside, u: a, v: b * wide,
            seam: min((1 - abs(b)) * wide, half - abs(a)))
      m.join first, 27, 9

proc lamp(m: var Mesh) =
  held m, LampBone, BellowsLook:
    lathe m, @[[0.15, LampY - 0.155], [0.185, LampY - 0.125], [0.15, LampY - 0.095],
      [0.185, LampY - 0.065], [0.15, LampY - 0.035], [0.18, LampY]], 40
  held m, LampBone, LampLook:
    lathe m, @[[0.348, LampY - 0.46], [0.33, LampY - 0.36], [0.255, LampY - 0.215],
      [0.19, LampY - 0.155], [0.1, LampY - 0.145]], 56
  held m, LampBone, RingLook:
    band m, ovalTrack(0.345), 0.034, 0.042, 60, 14, 0.8,
      on = standing([0.0, LampY - 0.465, 0.0], Up)
  held m, LampBone, LensLook:
    lathe m, @[[0.001, LampY - 0.575], [0.14, LampY - 0.565], [0.255, LampY - 0.53],
      [0.325, LampY - 0.475]], 48

# -----------------------------------------------------------------------------
# The wings

proc wing(m: var Mesh; bone: int; s: float64) =
  held m, BallBone, StrutLook:
    tube m, @[[(Radius + 0.02) * s, 0.0, 0.0], [Shoulder * s, 0.0, 0.0]], 0.042, 18,
      ends = flatEnds(0.006)
  held m, BallBone, HingeLook:
    tube m, @[[Shoulder * s, 0.0, -0.095], [Shoulder * s, 0.0, 0.095]], 0.034, 18,
      ends = flatEnds(0.006)
  held m, bone, StrutLook:
    for z in [-1.0, 1.0]:
      tube m, @[[Shoulder * s, 0.0, 0.055 * z], [(Leaves[0][0] + 0.02) * s, 0.0, 0.215 * z]], 0.017,
        10
  held m, bone + 1, HingeLook:
    for z in [-0.19, 0.19]:
      tube m, @[[Elbow * s, 0.012, z - 0.055], [Elbow * s, 0.012, z + 0.055]], 0.026, 14,
        ends = flatEnds(0.005)
  for i in 0..1:
    let (start, stop) = Leaves[i]
    let half = (stop - start) / 2
    held m, bone + i, LeafLook:
      let outline = if s > 0 and i == 1: traced(BittenLeaf(half: half), -half - 0.05,
          -LeafDeep - 0.05, half + 0.05, LeafDeep + 0.05, 0.012)
        else: box(half, LeafDeep)
      plate m, outline, 0.017, 0.007, round = 0.026,
        on = looking([(start + stop) / 2 * s, 0.0, 0.0], Up, [0.0, 0.0, -1.0])

proc wings(m: var Mesh) =
  m.wing WingBone, 1
  m.wing WingBone + 2, -1
  held m, WingBone + 3, TapeLook:
    for (at, turn, long) in [([-1.5, 0.021, 0.035], 34.0, 0.4), ([-1.44, 0.025, -0.1], -58.0, 0.3)]:
      plate m, tapeOutline(long, 0.046), 0.004, 0.002, steps = 1,
        on = looking(at, Up, onCircle(turn))
  held m, BallBone, WrapLook:
    tube m, @[[-Radius - 0.05, 0.0, 0.0], [-Radius - 0.092, 0.0, 0.0]], 0.053, 20,
      ends = flatEnds(0.004)

# -----------------------------------------------------------------------------
# The aerials

func aerials(): seq[Aerial] =
  result = @[]
  for (root, way, long) in [([0.42, 0.42, -0.8], [0.23, 0.17, -0.96], 1.72),
      ([0.78, -0.22, -0.58], [0.6, -0.03, -0.8], 1.62)]:
    for s in [1.0, -1.0]:
      result.add Aerial(root: unit([root[0] * s, root[1], root[2]]),
        way: unit([way[0] * s, way[1], way[2]]), long: long)

func at(a: Aerial; share: float64): V = a.root * (Radius * 0.97) + a.way * (a.long * share)

func aside(a: Aerial): V = unit(cross(Up, a.way))

proc hangFrom(m: var Mesh; since: Mark; a: Aerial; bone: int) =
  ## On the three bones of the aerial.
  for i in since.corners..<m.corners.len:
    let share = dot(m.corners[i].p - a.at(0), a.way) / a.long
    let second = smooth(Links[0] - 0.09, Links[0] + 0.09, share)
    let third = smooth(Links[1] - 0.09, Links[1] + 0.09, share)
    m.corners[i].grip = grip([bone, bone + 1, bone + 2],
      [1 - second, second * (1 - third), second * third])

template hung(m: var Mesh; index: int; a: Aerial; own: Ink; body: untyped) =
  block:
    let since = mark(m)
    m.look = own
    body
    m.hangFrom since, a, AerialBone + index * 3

proc wireWidth(t: float64; k: Kept): float64 = mix(0.036, 0.018, t)

proc aerials(m: var Mesh) =
  let all = aerials()
  for i in 0..<all.len:
    let a = all[i]
    held m, BallBone, FootLook:
      lathe m, @[[0.078, -0.03], [0.074, 0.03], [0.05, 0.062], [0.046, 0.1], [0.03, 0.13],
        [0.001, 0.132]], 24, on = standing(a.at(0), a.way)
    hung m, i, a, WireLook:
      var line: seq[V] = @[]
      for share in [0.0, 0.17, 0.34, 0.5, 0.67, 0.84, 1.0]: line.add a.at(share)
      tube m, line, curve(wireWidth), 12, 30
  hung m, 0, all[0], TennisLook: ball m, all[0].at(1.02), 0.105, 36
  hung m, 1, all[1], WireLook:
    for (share, half) in [(0.6, 0.2), (0.72, 0.165), (0.84, 0.13), (0.96, 0.095)]:
      let (middle, rung) = (all[1].at(share), all[1].aside * half)
      tube m, @[middle - rung, middle + rung], 0.016, 10
  hung m, 2, all[2], BulbLook: ball m, all[2].at(1.02), 0.066, 30
  hung m, 3, all[3], StudLook: ball m, all[3].at(1.01), 0.05, 26
  hung m, 3, all[3], BoneLook:
    plate m, boneOutline(0.5, 0.012), 0.034, 0.03, steps = 4,
      on = looking(all[3].at(0.5) + [0.0, 0.045, 0.0], Up, all[3].aside)
  hung m, 3, all[3], WrapLook:
    let lift: V = [0.0, 0.022, 0.0]
    for share in [0.43, 0.57]:
      tube m, @[all[3].at(share - 0.024) + lift, all[3].at(share + 0.024) + lift], 0.078, 20,
        ends = flatEnds(0.004)

# -----------------------------------------------------------------------------
# Sparks and flames

proc arcWidth(t: float64; k: Kept): float64 =
  0.12 + 0.88 * pow(sin(PI * within(t, 0.001, 0.999)), 0.6)

proc arcs(m: var Mesh) =
  const Spans = [215.0, 170.0, 190.0]
  for i in 0..2:
    held m, ArcBone + i, ArcLook:
      var line: seq[V] = @[]
      for k in 0..10:
        let share = float64(k) / 10
        let turn = (share - 0.5) * radians(Spans[i])
        let zigzag = if k mod 2 == 1: 1.0 else: -1.0
        let r = Radius + 0.27 + 0.055 * zigzag * sin(share * PI)
        line.add [r * sin(turn),
          0.085 * zigzag * (0.55 + 0.45 * sin(float64(k) * 2.1 + float64(i))), r * cos(turn)]
      sweep m, ovalRim(0.03, 0.03, 10), line, curve(arcWidth)

func chance(flame, roll: int): float64 =
  let x = sin(float64(flame) * 91.7 + float64(roll) * 37.3) * 4373.1
  result = x - floor(x)

# A flame's numbers: where round the bow it starts, how far it winds, where its waves
# begin, how far back it goes.

proc flameAt(t: float64; k: Kept): V =
  let turn = k.numbers[0] + k.numbers[1] * t * t + 0.16 * t * sin(t * 6.5 + k.numbers[2])
  let r = mix(0.26, 0.76, smooth(0, 0.26, t)) - 0.42 * smooth(0.3, 1, t) +
    0.07 * t * sin(t * 8 + k.numbers[2])
  result = [sin(turn) * r, cos(turn) * r, mix(0.58, k.numbers[3], pow(t, 0.92))]

proc flameBack(t: float64; k: Kept): V =
  let p = flameAt(t, k)
  let r = size(p[0], p[1])
  result = unit([p[0] / r, p[1] / r, 0.9 * smooth(0.25, 0, t)])

proc flameWidth(t: float64; k: Kept): float64 =
  hairLike().at(t) * (0.84 + 0.16 * smooth(0, 0.3, t) +
    0.17 * sin(t * 13 + k.numbers[2]) * smooth(0.1, 0.4, t))

proc flames(m: var Mesh) =
  const Long = [0.75, 1.2, 0.35]
  for i in 0..<Flames:
    let numbers = @[float64(i) / float64(Flames) * Tau + 0.3 * chance(i, 4),
      0.35 + 0.5 * chance(i, 2), chance(i, 3) * Tau, -0.75 - Long[i mod 3] - 0.25 * chance(i, 1)]
    held m, FlameBone + i mod 3, FlameLook:
      lock m, trail(flameAt, numbers), 0.2 - 0.05 * chance(i, 5), trail(flameBack, numbers),
        curve(flameWidth, numbers), thick = 0.42, nu = 12, nv = 30
  held m, FlameBone, BowLook:
    lathe m, @[[0.655, -0.1], [0.64, 0.17], [0.52, 0.42], [0.3, 0.6], [0.001, 0.67]], 48,
      on = standing([0.0, 0.0, 0.0], [0.0, 0.0, 1.0])

proc laikaSputnik*(): Shape =
  var m = newMesh()
  m.hull
  m.wings
  m.aerials
  m.plasters
  m.lamp
  m.arcs
  m.flames
  var bones: seq[ShapeBone] = @[]
  for i in 0..<Bones: bones.add ShapeBone(name: "part" & $i, parent: -1, at: vec3(0, 0, 0))
  result = shape(m, bones)
