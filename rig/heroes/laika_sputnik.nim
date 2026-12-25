## Laika's satellite: wings that fold, aerials that trail, a lamp, and flames
## when it falls. The model is `heroes_laika.sputnik`.

import std/math
import kit/geometry
import ../[maths, springs]

const
  # which bone is which
  BallBone = 0
  LampBone = 1
  WingBone = 2
  AerialBone = 6
  ArcBone = 18
  FlameBone = 21
  SputnikBones* = 24
  Radius: float32 = 0.54
  Shoulder: float32 = 0.66
  Elbow: float32 = 1.232
  Lamp = Vec3(x: 0, y: -0.46, z: 0)
  Along = [0'f32, 0.34, 0.67]
  Right = Upright.x
  Up = Upright.y
  Ahead = Upright.z

type
  SputnikLook* = object
    ## What it is told every frame.
    dt*: float32
    at*: Vec3
    yaw*, pitch*: float32
    size*: float32 = 1
    open*: float32 = 1         ## the wings
    charge*, lamp*: float32
    falling*: bool
    fall*: Vec3                ## which way
    hasStuck*: bool            ## it hit the ground, `stuck` seconds ago
    stuck*: float32

  Aerial = object
    root, way: Vec3
    long: float32
    up, side: Swing

  Sputnik* = object
    seed: float32
    known: bool
    yaw, rate, rise, falls, hot, star, lit: float32
    last, down: Vec3
    roll, wings, flap: Swing
    aerials: array[4, Aerial]
    satellite*, eye*: array[4, float32]  ## `uSat` and `uEye1`

proc initSputnik*(seed: int): Sputnik =
  result = default(Sputnik)
  result.seed = float32(seed)
  result.down = vec3(0, -1, 0)
  for i in 0..<4:
    let side: float32 = if (i and 1) == 0: 1 else: -1
    result.aerials[i] = if i < 2: Aerial(root: unit(vec3(0.42 * side, 0.42, -0.8)),
        way: unit(vec3(0.23 * side, 0.17, -0.96)), long: 1.72, up: swingAt(0), side: swingAt(0))
      else: Aerial(root: unit(vec3(0.78 * side, -0.22, -0.58)),
        way: unit(vec3(0.6 * side, -0.03, -0.8)), long: 1.62, up: swingAt(0), side: swingAt(0))

proc about(p: Place; at: Vec3; x, y, z: float32): Place =
  ## Turned round one of its own points, about y, then x, then z.
  let axes = aboutAxis(Up, y) * aboutAxis(Right, x) * aboutAxis(Ahead, z)
  result = p * Place(axes: axes, at: at - axes * at)

proc pose*(s: var Sputnik; look: SputnikLook; now: Seconds; bones: var openArray[Mat4]) =
  ## Writes `SputnikBones` matrices.
  let dt = min(look.dt, 0.1)
  let size = look.size
  let stuck = look.hasStuck
  proc nears(x: var float32; goal, pace, dt: float32) {.nimcall.} =
    x += (goal - x) * (1 - exp(-pace * dt))
  if not s.known:
    s.known = true
    s.yaw = look.yaw
    s.last = look.at
  let was = s.yaw
  nears s.yaw, s.yaw + wrapAngle(look.yaw - s.yaw), 26, dt
  if dt > 0:
    nears s.rate, (s.yaw - was) / dt, 18, dt
    nears s.rise, (look.at.y - s.last.y) / dt, 12, dt
  s.last = look.at
  nears s.falls, one(look.falling), (if look.falling: 7'f32 else: 20), dt
  nears s.hot, one(look.falling and not stuck), (if stuck: 30'f32 else: 4), dt
  nears s.star, min(1'f32, look.charge * 3), 12, dt
  nears s.lit, look.lamp, 6, dt
  let falls = smooth(s.falls)
  let shakes = 0.045 * s.hot + (if stuck: 0.13 * exp(-7 * look.stuck) else: 0'f32)
  let roll = s.roll.follow(clamp(-s.rate * 0.105, -0.6, 0.6), 11, 0.55, dt)
  let open = s.wings.follow(look.open, 15, 0.42, dt)
  let flap = s.flap.follow(clamp(-s.rise * 0.022, -0.35, 0.35), 13, 0.3, dt)
  var turn = rotation(Up, s.yaw) * rotation(Right, look.pitch + 0.02 * wave(now, 2.3, s.seed)) *
    rotation(Ahead, roll)
  if look.falling: s.down = look.fall
  if falls > 0:
    let screws = wrap(float32((if stuck: now - look.stuck else: now) * 2.6) + s.seed, Tau)
    turn = slerp(turn, rotationBetween(Ahead, unit(s.down)) * rotation(Ahead, screws), falls)
  if shakes > 0:
    turn = turn * rotation(Right, shakes * wave(now, 61)) * rotation(Up, shakes * wave(now, 53, 1)) *
      rotation(Ahead, shakes * wave(now, 47, 2))
  let body = Place(axes: axesOf(turn).scaled(vec3(size, size, size)),
    at: look.at + vec3(0, 0.05 * wave(now, 2.9, s.seed * 1.7) * (1 - falls), 0))
  bones[BallBone] = body.matrix
  bones[LampBone] = body.about(Lamp, 0.1 * wave(now, 1.3, s.seed), 0, 0.1 * wave(now, 1.7)).matrix
  let shut = 1 - open
  let swept = falls * (0.95 + 0.1 * wave(now, 37))
  for i in 0..<2:
    let side: float32 = if i == 0: 1 else: -1
    let late = float32(i * 2)
    let up = flap + 0.045 * wave(now, 3.1, late) + 1.34 * shut + 0.3 * falls +
      shakes * 1.5 * wave(now, 57, late)
    let wing = body.about(vec3(Shoulder * side, 0, 0), 0, side * swept, side * up)
    let bend = flap * 1.3 + 0.05 * wave(now, 3.1, late - 0.7) - 2.95 * shut
    bones[WingBone + i * 2] = wing.matrix
    bones[WingBone + i * 2 + 1] = wing.about(vec3(Elbow * side, 0.012, 0), 0, 0, side * bend).matrix
  for i in 0..<4:
    let n = float32(i)
    let pace = 15 + 2.1 * n
    template aerial: untyped = s.aerials[i]
    let way = aerial.way
    let side = aerial.side.follow(clamp(-s.rate * 0.085, -0.5, 0.5) +
      way.x * (0.75 * shut - 0.4 * falls) + 0.028 * wave(now, 4.1 + n * 0.7, n * 2), pace, 0.16, dt)
    let up = aerial.up.follow(clamp(s.rise * 0.018, -0.3, 0.3) +
      0.022 * wave(now, 3.3 + n * 0.6, n), pace, 0.16, dt)
    let whirs = falls * 0.05 * wave(now, 71 + 9 * n)
    var place = body
    for k in 0..<3:
      let much = 0.3 + 0.28 * float32(k)
      place = place.about(aerial.root * (Radius * 0.97) + way * (aerial.long * Along[k]),
        (up + whirs) * much, (side + whirs) * much, 0)
      bones[AerialBone + i * 3 + k] = place.matrix
  # sparks round it while it charges
  for i in 0..<3:
    let n = float32(i)
    let time = now * 2.1 + n / 3
    let round = floor(time)
    let part = float32(time - round)
    let much = s.star * pow(sin(part * Pi), 0.45)
    if much < 0.02: bones[ArcBone + i] = Mat4()
    else:
      let k = float32(round - 1000 * floor(round / 1000))
      let turn = aboutAxis(vec3(sin(k * 2.4 + n), 0, cos(k * 2.4 + n)),
        0.35 + 0.75 * scatter(k + n * 17)) * aboutAxis(Up, (scatter(k * 3 + n) + part * 0.55) * Tau)
      let big = size * (0.86 + 0.14 * much) * (if much < 0.5: much * 2 else: 1'f32)
      bones[ArcBone + i] = Place(axes: turn.scaled(vec3(big, big, big)), at: look.at).matrix
  for i in 0..<3:
    let n = float32(i)
    let long = s.hot * (1 + 0.16 * wave(now, 23 + 7 * n, n * 2))
    if long < 0.02: bones[FlameBone + i] = Mat4()
    else:
      let wide = 0.7 + 0.3 * s.hot
      let flame = turnAbout(Ahead, 0.1 * wave(now, 9 + 2 * n)).axes.scaled(vec3(wide, wide, long))
      bones[FlameBone + i] = (body * Place(axes: flame, at: Zero)).matrix
  let blinks = fraction(float32(now * 0.31 - floor(now * 0.31)) + s.seed * 0.37) / 0.045
  let blink = if blinks < 1: sin(blinks * Pi) else: 0'f32
  s.satellite = [look.charge * 2, s.lit, s.hot, 0.9]
  s.eye = [blink * (1 - s.star), s.star, falls, s.star]
