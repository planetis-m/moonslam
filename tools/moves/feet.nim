## Feet: where each stands, when it steps, and where it lands.

import std/math
import ../../rig/[figure, maths, rigging]
import bank, channels, cycle, moveset, state, stride

const
  UsualLegs: float32 = 0.65    # the leg length all of this is made for
  RoomAbove: float32 = 0.44    # leg lengths a lifted foot stays under its hip
  LandAhead: float32 = 0.38    # the share of a stance a foot lands ahead of its place
  Settling: float32 = 0.13     # seconds after a fall before it walks
  LandLate: float32 = 0.045
  EarlyMost: float32 = 0.24
  DropSpeed: float32 = 8
  HipDrop: float32 = 0.045
  YawAhead: float32 = 0.06
  YawStep: float32 = 2
  ReadyHeel: float32 = 0.85
  HeelMost: float32 = 1.05
  Drag: float32 = 0.55         # how much a hanging foot trails its leg
  FreeSpeed: float32 = 24
  TugForce: float32 = 2200
  TugDamp: float32 = 40
  StretchAhead: float32 = 0.024
  StretchMost: float32 = 1.24
  Straight: float32 = 0.985    # leg lengths between hip and ankle in a leg that is straight
  DashSpeed: float32 = 14
  DashLate: float32 = 0.1
  FeetApart: float32 = 0.015
  ToeSoft: float32 = 0.02
  KneeSoft*: float32 = 0.03
  HighAt: float32 = 0.42       # when in a step the foot is highest
  HighRun: float32 = 0.27
  KickAt: float32 = 0.3        # when in a running step the heel is up behind,
  KickShin: float32 = 0.98     # the shin's angle then,
  KickHeel: float32 = 1.35     # the heel's
  KickPull: float32 = 1.3
  Steer: float32 = 60 * Step     # how fast a step takes a new aim in, a tick

func freeness*(x: float32): float32 {.inline.} =
  ## How much a foot hangs from its leg, 0 to 1, from its channel.
  smoother((x - 0.01) / 0.98)

func legAt*(foot: int): int {.inline.} = LegAt + foot * 4
func footAt*(foot: int): int {.inline.} = FootAt + foot * 6

proc dangle(x: Lane; foot: int): Vec3 {.inline.} =
  ## How far the foot is from where it would hang at rest.
  let e = footAt(foot) + 3
  result = vec3(x[e], x[e + 1], x[e + 2])

func landLag(foot: int): float32 {.inline.} =
  if foot.isLeft: LandLate else: LandLate * 0.4

func groundSoft(free: float32): float32 {.inline.} = 0.03 * (1 + 1.6 * clamp(free, 0, 1))
  ## How softly the ground stops a hanging foot.

proc sole(b: Body; ahead, up: Vec3; heel: float32): Vec3 =
  ## From the ball's middle to the ankle, the heel raised by an angle.
  let (c, s) = (cos(heel), sin(heel))
  result = up * (b.boot.shaft * c + b.boot.toe * s) + ahead * (b.boot.shaft * s - b.boot.toe * c)

proc initFeet*(b: Body): Feet =
  result = default(Feet)
  result.n = len(b.legs)
  for i in 0..<4: result.each[i].since = 9
  result.ahead = max(0'f32, 0.95 * b.boot.toe - 0.06 * b.legLength)
  result.swing = 0.4
  result.leg = 1
  result.lead = -1
  result.first = -1
  result.early = EarlyMost
  result.down = 9
  result.young = true

proc home(p: Puppet; foot: int; calm: bool): Vec3 =
  ## Where the foot belongs, from the character.
  template leg: untyped = p.model.body.legs[foot]
  let runs = min(1'f32, if calm: p.pace * 0.5 else: p.pace)
  let stands = 1 - runs
  let stagger = if p.feet.n == 2: p.gait.stagger else: 1'f32
  let away = p.feet.each[foot].away * p.model.body.legLength
  let back = p.feet.back
  let x = (leg.at.x + leg.side * (leg.wide * p.gait.wide + away.x)) * stands + leg.lane * runs
  let z = leg.at.z + (leg.ahead * stagger + away.z) * stands +
    (p.feet.ahead * (1 - back) * (1 - back) - p.gait.behind) * runs
  let ahead = heading(p.way)
  result = vec3(ahead.z, 0, -ahead.x) * x + ahead * z
  if back != 0: result -= p.v * (back * p.model.body.boot.toe / length(p.v))

func splay(p: Puppet): float32 = p.gait.toesOut * max(0'f32, 1 - p.pace)

proc placeFeet*(p: var Puppet) =
  ## Puts every foot where it belongs, at rest.
  p.feet.young = true
  p.feet.phase = 0
  p.feet.on = false
  for i in 0..<p.feet.n:
    template foot: untyped = p.feet.each[i]
    foot.mode = Down
    foot.at = p.at + p.home(i, false)
    foot.at.y = if p.at.y > 0.05: p.at.y else: 0'f32
    foot.at1 = foot.at
    foot.v = Zero
    foot.v1 = Zero
    let e = footAt(i)
    put p.springs, e, 0
    put p.springs, e + 1, p.way + sideOf(i) * p.splay
    put p.springs, e + 2, 0
    put p.springs, FlatAt + i, 1

func aloft*(f: Feet): bool =
  result = f.n > 0
  for i in 0..<f.n: result = result and f.each[i].mode == Free

func othersStand(f: Feet; foot: int): bool =
  result = false
  for i in 0..<f.n: result = result or (i != foot and f.each[i].mode == Down)

# -----------------------------------------------------------------------------
# Legs that must reach their feet

proc heelFor(b: Body; start, since: float32; goal, yaw: float32;
    joint, at: Vec3): (float32, float32) =
  ## How far a heel must rise for the leg to reach its foot, from the angle it
  ## has, and how stretched the leg then is. `since` is how long ago the foot
  ## came down.
  let long = b.legLength
  let boot = b.boot
  let ahead = heading(yaw)
  let off = at - joint
  let aside = off.x * ahead.z - off.z * ahead.x
  let along = dot(off, ahead)
  let up = off.y + boot.round
  let hard = smoother(since / 0.07) / (0.0095 * long * long)
  var heel = start
  var stretch: float32 = 0
  # the least of (heel - goal)^2 and the stretch's square, by Newton's method
  for round in 0..<3:
    let (c, s) = (cos(heel), sin(heel))
    let roll = riseOf(heel, ToeSoft)
    let z = along - boot.round * roll.x - boot.toe * c + boot.shaft * s
    let y = up + boot.shaft * c + boot.toe * s
    let dz = -boot.round * roll.slope + boot.toe * s + boot.shaft * c
    let dy = boot.toe * c - boot.shaft * s
    let far = sqrt(aside * aside + z * z + y * y)
    let slope = (z * dz + y * dy) / far
    let bend = (dz * dz + dy * dy + z * (dy - boot.round * roll.bend) -
      y * (boot.shaft * c + boot.toe * s) - slope * slope) / far
    let over = riseOf(far - long * Straight, long * KneeSoft)
    let want = hard * over.x * over.slope * slope + heel - goal
    let rate = hard * ((over.slope * over.slope + over.x * over.bend) * slope * slope +
      over.x * over.slope * bend) + 1
    heel = clamp(heel - clamp(want / max(0.4'f32, rate), -0.5, 0.5), -0.7, 1.5)
    stretch = far / long
  result = (heel, stretch)

proc hangs(b: Body; i: int; x: Lane; heel: float32; joint: Vec3; hips: Axes): Vec3 =
  ## Where the foot is when it only hangs from its leg.
  let long = b.legLength
  let e = legAt(i)
  let from1 = vec3(sideOf(i) * (b.legs[i].wide * 0.5 + x[e] * long), (x[e + 1] - 0.97) * long,
    x[e + 2] * long - b.boot.toe * 0.4)
  result = joint + hips * (from1 - sole(b, Upright.z, Upright.y, heel)) - vec3(0, b.boot.round, 0)

proc sunk*(f: Feet; b: Body; x: Lane; joint: array[4, Vec3]; hips: Axes): float32 =
  ## How deep the lowest hanging foot is under the ground.
  result = 0
  for i in 0..<f.n:
    if f.each[i].mode == Free:
      let at = hangs(b, i, x, x[footAt(i)], joint[i], hips) + dangle(x, i)
      result = max(result, -at.y)

proc limited(b: Body; to, joint: Vec3; yaw: float32): Vec3 =
  ## A place on the ground the leg can reach when its hip is at `joint`.
  let ankle = to + sole(b, heading(yaw), Upright.y, 0)
  let off = flat(ankle - joint)
  let high = joint.y - ankle.y - b.boot.round
  let most = b.legLength * 1.02
  let room = sqrt(max(0.01'f32, most * most - high * high))
  let far = length(off)
  result = if far > room: to - off * (1 - room / far) else: to

# -----------------------------------------------------------------------------
# Changes from one mode to another

proc keepHeel(f: Foot; s: var Springs; e: int) =
  ## Hands the heel's motion over to its spring.
  s.x[e] = f.heel
  s.v[e] = clamp((3 * f.heel - 4 * f.heel0 + f.heel00) / (2 * Step), -70, 70)
  s.a[e] = clamp((f.heel - 2 * f.heel0 + f.heel00) / (Step * Step), -2500, 2500)

proc lift(p: var Puppet; i: int; high, time: float32) =
  ## Starts a step of `time` seconds.
  template foot: untyped = p.feet.each[i]
  if foot.mode == Down: keepHeel foot, p.springs, footAt(i)
  foot.mode = Swinging
  foot.left = time
  foot.gone = 0
  foot.high = high
  foot.kicks = 0
  foot.aimed = false
  foot.source = flat(foot.at)

proc order*(f: var Feet; foot: int; time: float32) =
  ## Asks a foot that is down to step, taking `time` seconds.
  if foot < f.n and f.each[foot].mode == Down: f.each[foot].asked = max(0.1'f32, time)

proc letGo(p: var Puppet; i: int) =
  ## Lets a foot hang from its leg, going on as it moved.
  template foot: untyped = p.feet.each[i]
  let e = footAt(i)
  if foot.mode == Down: keepHeel foot, p.springs, e
  let most = FreeSpeed * p.model.body.legLength
  let off = foot.at - foot.hang
  let speed = foot.v - foot.hangV
  let slow = min(1'f32, most / max(1e-6'f32, length(speed)))
  for k in 0..<3:
    put p.springs, e + 3 + k, 0
  p.springs.x[e + 3] = off.x
  p.springs.x[e + 4] = off.y
  p.springs.x[e + 5] = off.z
  p.springs.v[e + 3] = speed.x * slow
  p.springs.v[e + 4] = speed.y * slow
  p.springs.v[e + 5] = speed.z * slow
  p.springs.a[e + 3] = foot.acc.x
  p.springs.a[e + 4] = foot.acc.y + p.falling
  p.springs.a[e + 5] = foot.acc.z
  foot.since = 0
  foot.mode = Free

proc catch(p: var Puppet; i: int) =
  ## From hanging back to a step: takes over its motion.
  template foot: untyped = p.feet.each[i]
  let e = footAt(i) + 3
  foot.at = foot.hang + dangle(p.springs.x, i)
  foot.v = foot.hangV + vec3(p.springs.v[e], p.springs.v[e + 1], p.springs.v[e + 2])
  foot.acc = foot.hangA + vec3(p.springs.a[e], p.springs.a[e + 1], p.springs.a[e + 2])
  let ground = riseOf(foot.at.y, groundSoft(p.springs.x[footAt(i) + 2]))
  foot.acc.y = ground.slope * foot.acc.y + ground.bend * foot.v.y * foot.v.y
  foot.v.y *= ground.slope
  foot.at.y = ground.x

# -----------------------------------------------------------------------------
# A step's curve

proc solve(f: var Foot; time: float32; to, v, acc: Vec3) =
  ## Sets the curve that takes a foot from where it is to a place, speed and
  ## acceleration in time, and moves it one tick along.
  let off = to - f.at
  let (a, b) = (f.v * time, v * time)
  let (c, d) = (f.acc * (time * time), acc * (time * time))
  let k = 1 / (2 * time * time * time)
  f.path[0] = (off * 20 - a * 12 - b * 8 - c * 3 + d) * k
  f.path[1] = (off * -30 + a * 16 + b * 14 + c * 3 - d * 2) * (k / time)
  f.path[2] = (off * 12 - (a + b) * 6 - c + d) * (k / (time * time))
  let t = Step
  f.at1 = f.at + (f.v + (f.acc * 0.5 + (f.path[0] + (f.path[1] + f.path[2] * t) * t) * t) * t) * t
  f.v1 = f.v + (f.acc + (f.path[0] * 3 + (f.path[1] * 4 + f.path[2] * (5 * t)) * t) * t) * t
  f.acc1 = f.acc + (f.path[0] * 6 + (f.path[1] * 12 + f.path[2] * (20 * t)) * t) * t

proc beside(p: Puppet; i: int; at: Vec3): Vec3 =
  ## Moves where a foot will land off the other feet.
  let boot = p.model.body.boot
  let ahead = heading(p.way)
  let out1 = vec3(ahead.z, 0, -ahead.x)
  let long = boot.toe + boot.heel + boot.round
  var by: float32 = 0
  for k in 0..<p.feet.n:
    if k != i and p.feet.each[k].mode != Free:
      let stands = p.feet.each[k].mode == Down
      let off = at - (if stands: p.feet.each[k].at else: p.feet.each[k].to)
      let near = abs(dot(off, ahead)) / long
      if near < 1:
        let gap = p.model.body.legs[i].lane - p.model.body.legs[k].lane
        let side = if gap == 0: sideOf(i) else: signOf(gap)
        let much = (2 * boot.wide + FeetApart - side * dot(off, out1)) * smooth(2 - 2 * near) *
          (if stands: 1'f32 else: 0.6)
        if much > abs(by): by = side * much
  result = at + out1 * by

proc goal(p: var Puppet; i: int; runs: bool; reach, slow, lands: float32): Vec3 =
  ## Where a swinging foot is to land.
  template foot: untyped = p.feet.each[i]
  template s: untyped = p.springs
  let long = p.model.body.legLength
  let speed = length(p.v)
  let left = foot.left
  let late = if foot.high == 0:
      landLag(i) * min(1'f32, 0.5 * long / max(0.01'f32, speed * LandLate))
    elif runs: reach
    else: 0.03'f32
  let time = min(left + late, lands) + max(0'f32, left + late - lands) * slow
  let sway = vec3(softCap(s.later(SwayX, left + late), 0.5), 0,
    softCap(s.later(SwayZ, left + late), 0.5))
  # the hips' own way ahead and aside counts by half
  let ahead = heading(s.x[ChestYaw])
  let out1 = vec3(ahead.z, 0, -ahead.x)
  var shift = Zero
  if runs:
    shift = (ahead * s.later(HipAhead, left + late) + out1 * s.later(HipSide, left + late)) * 0.5
  result = flat(p.at) + p.v * time + p.home(i, not runs) + shift
  if foot.high > 0:
    result = p.beside(i, result + sway * 0.8)
    let was = vec3(s.x[SwayX], 0, s.x[SwayZ])
    let joint = p.joint[i] + p.v * left + (sway - was) * 0.8 +
      vec3(0, (s.v[HipUp] + s.v[Sag]) * min(left, 0.13) * 0.6 + p.bob(left), 0)
    result = limited(p.model.body, result, joint, s.x[footAt(i) + 1])
  else:
    # only reaches down: not far from below where it hung
    let whole = left / (1 - foot.gone)
    let below = foot.source + p.v * whole
    let off = result - below
    result = below + off * min(1'f32, (DropSpeed * whole + 0.03) / max(0.01'f32, length(off)))

proc swing(p: var Puppet; i: int; runs: bool; facing: float32) =
  ## Moves a swinging foot one tick along to `to`.
  template foot: untyped = p.feet.each[i]
  let b = p.model.body.boot
  let long = p.model.body.legLength
  let quick = min(1.1'f32, p.pace)
  let left = foot.left
  let whole = left / (1 - foot.gone)
  let peak = HighAt + (if runs: HighRun * min(1'f32, quick) * max(0'f32, facing) else: 0'f32)
  let toPeak = left - (1 - peak) * whole
  let tip = max(0'f32, p.springs.x[footAt(i)]) *
    (1 - min(1'f32, 3 * max(0'f32, toPeak) / whole))
  let ceiling = p.joint[i].y + p.bob(max(0'f32, toPeak)) - RoomAbove * long -
    (b.round + b.shaft * cos(tip) + b.toe * sin(tip))
  let brisk = if runs: min(1'f32, whole / 0.24) else: 1'f32
  var high = foot.high * p.gait.lift * long * (0.13 + 0.56 * quick * (0.55 + 0.45 * facing)) *
    brisk * brisk
  if foot.high > 0: high = max(0.05 * long, softMin(high, ceiling, 0.05 * long))
  let bend = 6 * high / (((1 - peak) * whole) * ((1 - peak) * whole))
  # along the ground, then up and down
  let brake = if foot.high > 0: (foot.to - foot.source) * (-5 / (whole * whole)) else: Zero
  let rising = toPeak > 0.035 and high > foot.at.y
  var toY: float32 = 0
  var accY: float32 = if foot.high > 0: bend else: 0'f32
  var timeY = left
  if rising:
    toY = high
    accY = -bend
    timeY = toPeak
  var level = foot
  solve foot, left, vec3(foot.to.x, foot.at.y, foot.to.z), Zero, brake
  solve level, timeY, vec3(0, toY, 0), Zero, vec3(0, accY, 0)
  foot.at1.y = level.at1.y
  foot.v1.y = level.v1.y
  foot.acc1.y = level.acc1.y
  for k in 0..<3: foot.path[k].y = level.path[k].y

  let toKick = left - (1 - KickAt) * whole
  if foot.kicks > 0.05 and runs and toKick > max(0.016'f32, 0.3 * (whole - 0.42)):
    # on a fast stride the heel first swings up behind
    let way = p.v * (1 / length(p.v))
    let joint = p.joint[i] + p.v * toKick
    let back = sole(p.model.body, way, Upright.y, KickHeel)
    let shin = 0.93 * long
    let knee = joint.y + p.bob(toKick) - shin * cos(KickShin) - b.round - back.y
    var there = joint - way * (shin * sin(KickShin)) - flat(back)
    there.y = clamp(knee, 0.03, max(0.03'f32, 0.85 * high))
    let much = foot.kicks * smooth(length(p.v) / 3.5)
    # what the plain curve would do by then
    proc rest(f: Foot; t: float32): Vec3 {.nimcall.} =
      f.at + (f.v + (f.acc * 0.5 + (f.path[0] + (f.path[1] + f.path[2] * t) * t) * t) * t) * t
    proc speed(f: Foot; t: float32): Vec3 {.nimcall.} =
      f.v + (f.acc + (f.path[0] * 3 + (f.path[1] * 4 + f.path[2] * (5 * t)) * t) * t) * t
    let pulled = p.v * KickPull + vec3(0, 1.2 * high * p.feet.rate, 0)
    solve foot, toKick, rest(foot, toKick) * (1 - much) + there * much,
      speed(foot, toKick) * (1 - much) + pulled * much, Zero

# -----------------------------------------------------------------------------
# A tick

type
  Going = object
    ## What all feet have in common this tick.
    runs, runsOn, dash, dashEnds, landing: bool
    speed: float32
    beat, ground: float32      ## strides a second, and the share of one a foot stands
    reach: float32             ## seconds before its place that a foot lands
    fast, slow, lands: float32

proc goingOf(p: var Puppet): Going =
  let long = p.model.body.legLength
  let speed = length(p.v)
  let runs = speed > 0.45 and not p.airborne
  let back = if runs: (0.5 - 0.5 * cos(p.way - yawOf(p.v))) * min(1'f32, p.pace * 1.5) else: 0'f32
  p.feet.back = back
  let rush = clamp((speed - p.pace * 7) / 4, 0, 1)
  let beat = p.gait.cadence * (1.3 + sqrt(min(1.4'f32, p.pace))) * (1 + 0.45 * rush) *
    (1 + 0.25 * back) * sqrt(sqrt(UsualLegs / long))
  let room = (0.66 * long + 0.02) * (1 - 0.42 * back)
  let ground = clamp(2 * room * beat / max(0.4'f32, p.pace * 7), 0.2, 0.6) * p.gait.ground
  let falls = p.airborne and p.landIn > Step
  let fast = if falls: max(1'f32, p.climb + 2 * p.at.y / p.landIn) else: 1'f32
  p.feet.swing = 1 - ground
  p.feet.early = if falls: min(EarlyMost, 0.8 * p.landIn * fast / max(0.1'f32, fast + p.climb))
    else: EarlyMost
  let dash = p.airborne and speed > DashSpeed
  let beat1 = if runs: beat else: max(beat, 2.3'f32)
  result = Going(runs: runs, dash: dash, dashEnds: p.feet.dashed and not p.airborne, speed: speed,
    beat: beat1, ground: ground, fast: fast, slow: min(1'f32, 7.5 / max(0.01'f32, speed)),
    lands: (if falls: p.landIn else: 1e9'f32),
    reach: p.gait.reach * LandAhead * min(ground / beat1, 2 * room / max(0.01'f32, speed)),
    landing: p.airborne and not dash and p.landIn < p.feet.early and p.climb < 0,
    runsOn: p.airborne and not dash and speed > 2.5 and
      fast < 32)

proc foremost(p: Puppet): int =
  ## The foot furthest ahead.
  result = 0
  for i in 1..<p.feet.n:
    if dot(p.feet.each[i].hang - p.feet.each[result].hang, p.v) > 0: result = i

func phaseOf(p: Puppet; foot: int): float32 =
  ## Where in the stride a foot is: 0 it lifts off.
  p.feet.phase + p.model.body.legs[foot].phase + (if foot.isLeft: 0'f32 else: p.gait.gallop)

proc keepStride(p: var Puppet; g: Going) =
  ## Starts and stops the stride and keeps it in step with the s.
  template s: untyped = p.feet
  var (worst, hindmost, moving, counted) = (-1, 0, 0, 0)
  var (most, drift, sides) = (0'f32, 0'f32, 0'f32)
  var last: float32 = -1e9
  let sway = vec3(p.springs.x[SwayX], 0, p.springs.x[SwayZ]) * 0.8
  let behind = max(0.05'f32, g.ground / g.beat * g.speed)
  for i in 0..<s.n:
    template foot: untyped = s.each[i]
    let phase = p.phaseOf(i)
    if foot.mode == Swinging:
      inc moving
      if g.runs and foot.high > 0:
        drift += nearFraction(s.swing - foot.left * g.beat - phase)
        inc counted
    elif foot.mode == Down:
      sides += sideOf(i)
      let off = flat(p.at + p.home(i, false) - foot.at)
      let turn = wrapAngle(p.way + sideOf(i) * p.splay - p.springs.x[footAt(i) + 1])
      foot.need = length(off) + 0.22 * max(0'f32, abs(turn) - 0.35)
      foot.miss = length(off + sway)
      if foot.need > most:
        most = foot.need
        worst = i
      let late = if g.runs: dot(off + sway, p.v) / g.speed else: 0'f32
      if late > last + 0.012:
        last = late
        hindmost = i
      if g.runs:
        drift += nearFraction(s.swing +
          g.ground * clamp(p.gait.reach * LandAhead + late / behind, 0, 1) - phase)
        inc counted
  if sides != 0: s.leg = signOf(sides)
  let posed = worst >= 0 and dot(s.each[max(0, worst)].away, s.each[max(0, worst)].away) > 0
  let restless = not p.airborne and
    most > (if posed: 0.17'f32 else: 0.1)
  template startAt(foot: int; phase: float32) =
    s.on = true
    s.phase = 0
    s.phase = fraction(phase - p.phaseOf(foot))
  if p.airborne:
    s.down = 0
    s.fell = p.climb
    s.on = false
    if not g.runsOn or p.climb > 0: s.first = -1
  else:
    s.down += Step
    if s.first >= 0 or (g.dashEnds and g.runs):
      let foot = if s.first < 0: p.foremost else: s.first
      if g.runs and p.springs.x[Gait] < 0.1:
        startAt foot, s.swing - (if g.dashEnds: DashLate * g.beat else: 0'f32)
      s.first = -1
    elif s.down >= Settling or s.on:
      if not s.on and (g.runs or restless):
        s.on = true
        if p.springs.x[Gait] < 0.003:
          startAt (if g.runs: hindmost else: max(0, worst)), (if g.runs: 0'f32 else: -0.1)
      elif s.on and not g.runs and moving == 0 and not restless:
        s.on = false
  s.lead = if s.on and not g.runs and s.n == 2: worst else: -1
  p.springs.goal[Cadence] = g.beat *
    (if counted > 0: clamp(1 + 4 * drift / float32(counted), 0.5, 1.9) else: 1'f32)
  s.rate = max(0'f32, p.springs.x[Cadence])

proc ready(p: var Puppet; i: int; g: Going) =
  ## Reaches a foot out for the ground it is about to meet.
  let b = p.model.body
  let long = b.legLength
  let lag = landLag(i) * g.slow
  let up = b.boot.round - HipDrop * (p.springs.v[HipUp] + p.springs.v[Sag])
  let there = p.at + p.v * lag + p.home(i, false) + vec3(0, up - p.climb * lag, 0)
  let to = (there - p.joint[i]).seenFrom(p.trunk.joints[Hips].axes) +
    sole(b, Upright.z, Upright.y, ReadyHeel)
  let y = min(-0.3 * long, to.y)
  let short = min(1'f32, 0.93 * long / length(vec3(to.x, y, to.z)))
  let (e, f) = (legAt(i), footAt(i))
  for k in 0..<3:
    tune p.springs, e + k, 24, 0.95, 60
    tune p.springs, f + 3 + k, 34, 0.95, 80
  p.feet.each[i].reached = true
  p.springs.goal[e] = (sideOf(i) * to.x * short - b.legs[i].wide * 0.5) / long
  p.springs.goal[e + 1] = y * short / long + 0.97
  p.springs.goal[e + 2] = (to.z * short + b.boot.toe * 0.4) / long
  p.springs.goal[e + 3] = 0

proc stand(p: var Puppet; i: int; g: Going; lifted: bool; long0: float32) =
  ## A foot that is down: pulls at the hips, and steps or lets go when it must.
  template foot: untyped = p.feet.each[i]
  let b = p.model.body
  let long = b.legLength
  let phase = fraction(p.phaseOf(i))
  let passed = dot(p.at - foot.at, p.v) > 0.05 * g.speed
  let grows = (foot.stretch - long0) / Step
  let limit: float32 = if p.feet.down < 0.06: 1.3
    elif passed or p.airborne: 1.015
    elif foot.since < 0.05: 1.13
    else: 1.06
  let strained = foot.heel > HeelMost or foot.stretch > limit or
    (p.airborne and p.climb > 0 and foot.stretch + grows * StretchAhead > 1)
  if not g.runs and not p.airborne:
    let over = softMax(foot.stretch - 1, 0, 0.01)
    let much = softCap((TugForce * over + TugDamp * max(0'f32, grows) * over / (over + 0.02)) *
      long, 90)
    p.feet.tug += unit(foot.at - p.joint[i]) * (much * smoother(foot.since / 0.1))
  let asked = foot.asked
  foot.asked = 0
  if (lifted and not p.airborne and p.feet.othersStand(i)) or
      (p.airborne and (strained or p.at.y > 1.5 * long)):
    letGo p, i
  elif asked != 0:
    lift p, i, 0.6, asked
  elif not p.airborne and strained and
      (g.runs or foot.miss > 0.05 or foot.stretch > StretchMost):
    if not p.feet.on and p.springs.x[Gait] < 0.003:
      p.feet.on = true
      p.feet.phase = fraction(p.feet.phase - phase)
    let air = p.feet.swing / g.beat
    if g.runs:
      let slack = clamp(nearFraction(-phase), -0.25, 0.25) / g.beat
      let most = 0.42 + max(2.7 * (0.6 - p.gait.cadence), max(air + 0.25 / g.beat - 0.42, 0'f32)) *
        smooth(1.5 * p.pace)
      lift p, i, 1, (if foot.since < 0.03: 0.15'f32 else: clamp(air + slack, 0.14, most))
    else:
      lift p, i, 1, clamp(air, 0.16, 0.34)
  elif p.feet.on and phase < p.feet.swing * 0.5 and foot.since > 0.09 and
      (g.runs or foot.need > 0.05):
    lift p, i, 1, max(0.12'f32, (p.feet.swing - phase) / g.beat)
  if foot.mode == Swinging and g.runs:
    foot.kicks = smooth((dot(p.joint[i] - foot.at, p.v) / g.speed / long - 0.15) / 0.5) *
      min(1'f32, p.pace * p.pace * 1.2) * max(0'f32, 1 - 2 * p.feet.back)

proc land(p: var Puppet; i: int; g: Going) =
  ## A hanging foot meets the ground, or soon will.
  template foot: untyped = p.feet.each[i]
  let phase = fraction(p.phaseOf(i))
  catch p, i
  if not p.airborne and p.feet.fell < -32 and p.feet.down < 0.05:
    foot.v = Zero
    foot.acc = Zero
    if foot.at.y < 0.02:
      foot.mode = Down
      foot.at.y = 0
      foot.since = 0
  if foot.mode != Down:
    if g.runsOn:
      if p.feet.first < 0: p.feet.first = p.foremost
      let first = p.feet.first
      let later = if i == first: 0'f32
        else: fraction(p.phaseOf(first) - p.phaseOf(i)) / max(g.beat, 1.5)
      lift p, i, one(i != first),
        max(0.02'f32, p.landIn + max(0'f32, p.springs.x[SwayY]) / g.fast) + later
    elif g.runs and p.feet.on:
      lift p, i, 1, clamp((p.feet.swing - phase) / g.beat, (if g.dashEnds: DashLate else: 0.17'f32),
        0.4)
      foot.gone = clamp(phase / p.feet.swing, 0, 0.6)
    elif p.airborne:
      lift p, i, 0, clamp(1.6 * foot.at.y / max(1'f32, -foot.v.y), 0.02, 0.1) + float32(i) * 0.006
    else:
      lift p, i, 0, (if p.feet.down < 0.03 and not g.dashEnds: 0.045'f32 else: 0.17)

func swingHeel(p: Puppet; i: int; facing: float32): float32 =
  ## How far the heel is up in a step.
  let g = p.gait
  template foot: untyped = p.feet.each[i]
  let quick = min(1.1'f32, p.pace)
  let t = min(1'f32, foot.gone + 0.034 / max(0.05'f32, foot.left) * (1 - foot.gone))
  if foot.high > 0:
    let toe = (if g.lands > 0: hump((t - 0.82) / 0.2) else: smooth((t - 0.55) / 0.35)) * 0.28 *
      g.lands * min(1'f32, 2 * quick + 0.3)
    let ahead = (1 - smooth(t / 0.66)) * (0.5 + 0.55 * quick) +
      sin(Pi * min(1'f32, t / 0.55)) * 0.62 * g.heels * quick - toe
    let back = (1 - smooth(t / 0.6)) * 0.25 + smooth(t / 0.8) * (1 - smooth((t - 0.8) / 0.2)) * 0.35
    result = (ahead * max(0'f32, facing) + back * max(0'f32, -facing) +
      0.3 * sin(Pi * t) * (1 - abs(facing))) * min(1'f32, 0.45 + foot.high)
  else:
    result = 0.3

proc tickFeet*(p: var Puppet) =
  ## Decides what each foot does and moves it one step on.
  if p.feet.n == 0:
    p.feet.rate = 0.9 * p.gait.cadence
    return
  let b = p.model.body
  let long = b.legLength
  let g = p.goingOf
  keepStride p, g
  p.feet.dashed = g.dash
  p.feet.tug = Zero
  let hips = p.trunk.joints[Hips].axes
  let pelvis = pelvisYaw(p.springs.x)
  for i in 0..<p.feet.n:
    template foot: untyped = p.feet.each[i]
    template s: untyped = p.springs
    let e = footAt(i)
    let free = freeness(s.x[e + 2])
    if free == 0 or free == 1:
      let turns = nearest((pelvis - s.x[e + 1]) / Tau)
      if turns != 0: shift s, e + 1, turns * Tau
    let yaw = s.x[e + 1]
    let way = p.way + Tau * nearest((yaw - pelvis) / Tau)
    let lifted = foot.lifted and not g.landing

    # where it is
    let stretch0 = foot.stretch
    foot.heel00 = foot.heel0
    foot.heel0 = foot.heel
    if foot.mode == Down:
      (foot.heel, foot.stretch) = heelFor(b, foot.heel, foot.since, s.x[e], yaw, p.joint[i],
        foot.at)
    else:
      foot.heel = s.x[e]
    let hang = hangs(b, i, s.x, foot.heel, p.joint[i], hips)
    let v = if p.feet.young: Zero else: (hang - foot.hang) * (1 / Step)
    foot.hangA = (v - foot.hangV) * (1 / Step)
    foot.hangV = v
    foot.hang = hang
    let trails = if foot.mode == Free:
        (foot.hangA + vec3(0, p.falling, 0)) * (-Drag * (0.35 + 0.65 * smoother(foot.since / 0.15)))
      else: Zero
    s.force[e + 3] = clamp(trails.x, -500, 500)
    s.force[e + 4] = clamp(trails.y, -500, 500)
    s.force[e + 5] = clamp(trails.z, -500, 500)

    # what it does next
    if g.landing:
      ready p, i, g
    elif foot.reached and foot.mode == Down:
      foot.reached = false
      for k in 0..<3:
        base p, legAt(i) + k
        base p, e + 3 + k
    case foot.mode
    of Down:
      stand p, i, g, lifted, stretch0
    of Swinging:
      if (lifted and p.feet.othersStand(i)) or
          (p.airborne and (p.climb > 0 or p.landIn > 0.2)):
        letGo p, i
    of Free:
      let soon = if g.runsOn: min(0.11'f32, 0.5 * p.feet.early) else: 0.15 / g.fast + 0.03
      if not lifted and (not p.airborne or
          (not g.dash and p.climb < 0 and p.climb > -32 and p.landIn < soon)):
        land p, i, g

    let facing = if p.pace > 0.1: cos(yawOf(p.v) - yaw) else: 1'f32
    case foot.mode
    of Swinging:
      foot.left = max(foot.left - Step, Step)
      if foot.left < 1.5 * Step: foot.left = Step
      let to = p.goal(i, g.runs, g.reach, g.slow, g.lands)
      if foot.aimed: foot.to += (to - foot.to) * (clamp((foot.left - 0.04) / 0.06, 0, 1) * Steer)
      else: foot.to = to
      foot.aimed = true
      swing p, i, g.runs, facing
      var heel = p.swingHeel(i, facing)
      if heel > 0.2 and b.boot.toe > 0.5 * b.boot.shaft:
        # a leg folded up high can't lift its heel
        let off = foot.at + sole(b, heading(yaw), Upright.y, heel) - p.joint[i]
        heel = 0.2 + (heel - 0.2) * smooth((length(off) / long - 0.35) / 0.4)
      if foot.high > 0 and foot.left < 0.13 and not g.runs:
        # comes down on its toes when the leg wouldn't reach else
        heel = softMax(heel, heelFor(b, 0, 9, 0, yaw, p.joint[i] + p.v * foot.left, foot.to)[0],
          0.03)
      s.goal[e] = heel
      s.goal[e + 1] = yaw + softCap(way + sideOf(i) * p.splay - yaw, YawStep)
      s.goal[e + 2] = 0
      s.goal[FlatAt + i] = one(foot.left < 0.075)
    of Down:
      foot.at1 = foot.at
      s.goal[e] = if p.airborne: 0.9'f32 else: 0
      if foot.since < 0.5 * Step: s.goal[e + 1] = yaw + clamp(s.goal[e + 1] - yaw, -0.5, 0.5)
      let off = way - s.goal[e + 1]
      let most = if g.runs: YawStep else: 0.8'f32
      if abs(off) > most: s.goal[e + 1] += off - most * signOf(off)
      s.goal[e + 2] = 0
      s.goal[FlatAt + i] = 1
    of Free:
      s.goal[e] = if g.landing: ReadyHeel
        elif g.dash and p.climb < 0 and p.landIn < 0.12: 0.05'f32
        else: s.x[legAt(i) + 3] + 0.35
      s.goal[e + 1] = pelvis + YawAhead * pelvisYaw(s.v)
      s.goal[e + 2] = one(not g.landing)
      s.goal[FlatAt + i] = 0
  p.feet.young = false

proc next*(f: var Feet) =
  ## Moves on to the tick worked out last.
  for i in 0..<f.n:
    template foot: untyped = f.each[i]
    foot.since += Step
    if foot.mode == Swinging:
      foot.at = foot.at1
      foot.v = foot.v1
      foot.acc = foot.acc1
      foot.gone += Step * (1 - foot.gone) / foot.left
      foot.since = 0
      if foot.left <= Step * 1.01:
        foot.mode = Down
        foot.at.y = 0
    if foot.mode == Down:
      foot.v = Zero
      foot.acc = Zero
  f.phase = fraction(f.phase + f.rate * Step)

proc peekFeet*(p: var Puppet; joint: array[4, Vec3]; time: float32) =
  ## Places the feet `time` seconds after the tick, below hip joints as drawn.
  let hips = p.shown.joints[Hips].axes
  for i in 0..<p.feet.n:
    template foot: untyped = p.feet.each[i]
    let e = footAt(i)
    foot.shown = p.springs.shown[e]
    case foot.mode
    of Free:
      foot.shownAt = hangs(p.model.body, i, p.springs.shown, foot.shown, joint[i], hips) +
        dangle(p.springs.shown, i)
      foot.shownAt.y = softMax(foot.shownAt.y, 0, groundSoft(p.springs.shown[e + 2]))
    of Swinging:
      foot.shownAt = foot.at + (foot.v + (foot.acc * 0.5 + (foot.path[0] + (foot.path[1] +
        foot.path[2] * time) * time) * time) * time) * time
      foot.shownAt.y = max(0'f32, foot.shownAt.y)
    of Down:
      foot.shownAt = foot.at
      foot.shown = heelFor(p.model.body, foot.heel, foot.since + time, foot.shown,
        p.springs.shown[e + 1], joint[i], foot.at)[0]
