## One character in motion, played from clips: the gait under the act, cut
## over without a jump, with feet that stand where they stand and a body that
## gives when it is hit, speeds up or lands.

import std/math
import chains, clips, figure, maths, model, moves, rigging, snapshot, springs

export snapshot

type
  Foot = object
    ## The ball of the foot goes where the clip has it, and `off` from there.
    since*: float32            ## how long it has been down, or was when it left the ground
    landed*: bool              ## it came down in this frame
    stands: bool
    at: Vec3                   ## where it stands, and turned how
    yaw: float32
    shown, before: Vec3        ## where it was drawn in the last two frames
    shownYaw: float32
    off, offV: Vec3
    turn: float32
    step: float32              ## how much of a step on the spot is done, 1 none
    off0: Vec3
    turn0: float32

  Feet = object
    each*: array[4, Foot]
    n*: int
    phase*, rate*: float32     ## of the stride
    cycle*: float32            ## where the body is in its round
    clip: float32              ## and the gait's clip

  Source {.pure.} = enum
    ## What plays.
    Gaits, InAir, AnAct, Tumbling, Lying, Rising

  Fade = object
    ## What is left of the pose before a cut.
    turns, turnsV: array[MostTurns, Vec3]
    legs, legsV: array[4, array[3, Vec3]]  ## knee, foot and toe
    hips, hipsV: Vec3

  Puppet* = object
    model*: Model
    seedling*: int
    rig*: Rig
    feet*: Feet
    hipYaw*, chestYaw*: float32
    face*: array[5, float32]
    trails*: array[Trails, float32]
    airborne*, helpless*: bool
    born: bool
    time: Seconds
    now: Snapshot
    source: Source
    act: Move
    since, dur, hit: float32   ## of the act
    began: Seconds
    n: int
    mirrored: bool
    idle: float32
    pace: Ease                 ## how fast it runs, a little late
    backwards: bool
    last, before: Motion       ## the last two frames' poses
    lastDt: float32
    fade: Fade
    # the body's own motion
    hips, chest: Swing
    give, giveZ, push, pushZ: Swing  ## how the trunk bends
    lag: array[3, Swing]       ## how far the hips are behind: x, y, z
    climb: float32
    flip, flipRate, flipWay, drop, lies: float32
    waiting: Vec3              ## a blow not yet felt
    starts: Vec3               ## a change of speed that the trunk hasn't felt yet
    loose: Loose
    posed: Joints              ## the last frame's, before anybody else bent them
    late: float32              ## since the loose things' last tick

const
  Cut: float32 = 17            ## how fast the pose before a cut fades
  FootCut: float32 = 20
  StepTime: float32 = 0.22
  Squashes: float32 = 0.4      ## how much of a landing goes into the trunk
  Leans: float32 = 1.9         ## how far a start or stop throws it
  OnBoard = {Ride, RideAttack, Barrel, Jump}  ## the feet go along with what they stand on
  Stands: float32 = 0.05       ## slower than this it stands

proc initPuppet*(m: Model; seedling: int): Puppet =
  result = Puppet(model: m, seedling: seedling, rig: initRig(m.body.skeleton),
    loose: initLoose(m.body))
  result.feet.n = len(m.body.legs)
  for i in 0..<4: result.feet.each[i].step = 1

func rides(p: Puppet): bool = p.source == AnAct and p.act in OnBoard

func sinceHit*(p: Puppet): float32 =
  if p.source == AnAct: p.since - p.hit else: 1e9

func playing*(p: Puppet): Move =
  case p.source
  of Gaits, InAir: None
  of AnAct: p.act
  of Tumbling: Tumble
  of Lying: Flat
  of Rising: Getup

proc hit*(p: var Puppet; way: Vec3; much: float32) =
  p.waiting += unit(flat(way)) * (much * p.model.temper.gives)

proc lift*(p: var Puppet) =
  ## It leaves the ground, or what it stood on.
  for i in 0..<p.feet.n: p.feet.each[i].stands = false

# -----------------------------------------------------------------------------
# What plays

proc withMood(p: Puppet; e: Snapshot): Snapshot =
  ## Who has nothing to do may be dazed or rooted.
  result = e
  if e.act == None or not p.model.has(e.act):
    result.act = if p.source in {Tumbling, Lying, Rising}: None
      elif Dazed in e.flags: Dizzy
      elif Held in e.flags: Rooted
      else: None
    if result.act != None:
      result.n = -1
      result.t = if p.act == result.act: p.since + float32(e.time - p.now.time) else: 0'f32
      result.dur = 0
      result.hit = 0

proc picks(p: var Puppet; e: Snapshot): bool =
  ## Chooses what plays now; whether that is a cut.
  let was = p.source
  let began = e.time - e.t
  let acts = e.act != None and p.model.has(e.act)
  let isNew = e.act != p.act or e.n != p.n or began > p.began + 0.04
  # an act may be asked for longer than its clip lasts, and isn't begun again then
  let isOver = not isNew and p.model.moves[p.act].repeats < 0 and e.t > p.dur + 0.2
  var fresh = false
  if Flung in e.flags:
    p.source = Tumbling
    p.act = None
  elif was == Tumbling and not p.airborne:
    p.source = Lying
    p.lies = 0
  elif acts and (isNew or (was != AnAct and not isOver)):
    let clip = p.model.moves[e.act].length
    fresh = p.act != e.act or was != AnAct or e.act notin {Dizzy, Rooted}
    p.source = AnAct
    p.act = e.act
    p.n = e.n
    p.began = began
    p.dur = if e.dur > 0: e.dur else: clip
    p.hit = if e.hit > 0: e.hit else: p.model.moves[e.act].hit * p.dur / clip
    p.mirrored = p.model.moves[e.act].turns and (e.n and 1) == 1
  elif was == Lying:
    if p.lies > (if length(e.v) > 1: 0.13'f32 else: 0.26): p.source = Rising
  elif was == Rising and p.since > p.model.moves[Getup].length: p.source = Gaits
  elif was != Rising:
    if not acts or isOver: p.source = if p.airborne: InAir else: Gaits
  if p.source == AnAct: p.since = e.t
  elif p.source != was: p.since = 0
  result = fresh or p.source != was

proc between(p: Puppet; speed: float32): (GaitKind, GaitKind, float32) =
  ## The two gaits next to this speed, and how much the second one counts.
  template speedOf(k: GaitKind): float32 = p.model.gaits[k].speed
  var (a, b) = (Still, Back)
  if speed > 0:
    b = Walk
    while b < Sprint and speed > speedOf(b):
      a = b
      inc b
  result = (a, b, clamp((speed - speedOf(a)) / (speedOf(b) - speedOf(a)), 0, 1))

proc runAt(p: Puppet; clip, speed: float32; into: var Motion) =
  ## Mixes two gaits, in step with each other.
  let (a, b, share) = p.between(speed)
  template time(k: GaitKind): float32 = clip * float32(p.model.gaits[k].frames - 1) / FrameRate
  var other = default(Motion)
  sample p.model.gaits[a], time(a), p.model.body, into
  sample p.model.gaits[b], time(b), p.model.body, other
  for i in 0..<p.model.body.turnsOf: into.turns[i] = nlerp(into.turns[i], other.turns[i], share)
  for i in 0..<p.feet.n: into.legs[i] = mix(into.legs[i], other.legs[i], share)
  into.extra = mix(into.extra, other.extra, share)

proc world(p: Puppet; e: Snapshot; v: Vec3): Vec3 {.inline.} =
  ## A place given from where it stands.
  e.at + aboutAxis(Upright.y, p.hips.x) * v

proc setsOff(p: var Puppet; e: Snapshot; speed: float32) =
  ## Begins the stride where its feet are now.
  var least: float32 = 1e9
  for n in 0..<32:
    let clip = float32(n) / 32
    var m = default(Motion)
    runAt p, clip, speed, m
    var off: float32 = 0
    for i in 0..<p.feet.n:
      let to = p.world(e, m.legs[i].ball)
      if m.legs[i].down > 0.5: off += length(flat(to - p.feet.each[i].shown))
    if off < least:
      least = off
      p.feet.clip = clip

func idleStart(p: Puppet): float32 =
  ## Those who play the same hero don't idle in step.
  fraction(float32(p.seedling) * 0.618) * p.model.gaits[Idle].length

proc gaitNow(p: var Puppet; e: Snapshot; speed, dt: float32; sets: bool; into: var Motion) =
  if abs(speed) < Stands:
    p.idle = wrap(p.idle + dt, p.model.gaits[Idle].length)
    sample p.model.gaits[Idle], p.idle, p.model.body, into
    p.feet.rate = 0
  else:
    p.idle = p.idleStart
    if sets: setsOff p, e, speed
    let (a, b, share) = p.between(speed)
    template stride(k: GaitKind): float32 = abs(p.model.gaits[k].speed) * p.model.gaits[k].length
    # nobody strides while standing still
    let long = if a == Still: stride(b) else: mix(stride(a), stride(b), share)
    p.feet.rate = length(e.v) / long
    p.feet.clip = fraction(p.feet.clip + p.feet.rate * dt)
    p.feet.phase = fraction(p.feet.clip + p.model.gaits[b].phase)
    p.feet.cycle = fraction(p.feet.clip + p.model.gaits[b].cycle)
    runAt p, p.feet.clip, speed, into

proc playClip(p: Puppet; act: Move; t, hit, dur: float32; mirrored: bool; into: var Motion) =
  ## The act at `t`, its wind-up stretched so that the blow falls at `hit`.
  template c: untyped = p.model.moves[act]
  var at = t
  if hit > 0 and c.hit > 0:
    at = if t < hit: t * c.hit / hit
      else: c.hit + (t - hit) * (c.length - c.hit) / max(0.05'f32, dur - hit)
  if c.repeats >= 0 and at > c.repeats: at = c.repeats + wrap(at - c.repeats, c.length - c.repeats)
  sample c, at, p.model.body, into
  if mirrored:
    let m = into
    proc mirror(q: Quat): Quat {.nimcall.} = Quat(x: q.x, y: -q.y, z: -q.z, w: q.w)
    proc mirror(v: Vec3): Vec3 {.nimcall.} = vec3(-v.x, v.y, v.z)
    for i in 0..<p.model.body.turnsOf:
      # each limb takes the other side's turns
      let from1 = if i < 5: i elif isLeft((i - 5) div 6): i + 6 else: i - 6
      into.turns[i] = mirror(m.turns[from1])
    for i in 0..<p.feet.n:
      let leg = m.legs[i xor 1]
      into.legs[i] = LegPose(ball: mirror(leg.ball), knee: mirror(leg.knee), foot: mirror(leg.foot),
        toe: mirror(leg.toe), down: leg.down)
    into.extra.hips = mirror(m.extra.hips)
    for i in 0..<4: into.extra.big[i] = m.extra.big[i xor 1]

proc mixture(p: var Puppet; e: Snapshot; dt: float32; sets: bool): Motion =
  ## The pose as the clips have it, before anything of its own.
  result = default(Motion)
  case p.source
  of InAir: sample p.model.gaits[Air], 0, p.model.body, result
  of Tumbling: playClip p, Tumble, p.since, 0, 0, false, result
  of Lying: playClip p, Flat, p.since, 0, 0, false, result
  of Rising: playClip p, Getup, p.since, 0, 0, false, result
  of Gaits: gaitNow p, e, p.pace.x, dt, sets, result
  of AnAct:
    # the act's legs stand still, so who runs has those of the gait
    let whole = p.airborne or p.rides or p.feet.n == 0 or abs(p.pace.x) < 0.3
    if whole: playClip p, p.act, p.since, p.hit, p.dur, p.mirrored, result
    else:
      let low = 1 - smooth((abs(p.pace.x) - 0.3) / 1.5)
      var act = default(Motion)
      gaitNow p, e, p.pace.x, dt, sets, result
      playClip p, p.act, p.since, p.hit, p.dur, p.mirrored, act
      let chest = act.turns[0] * act.turns[1] * act.turns[2]
      result.turns[0] = nlerp(result.turns[0], act.turns[0], low)
      for i in 3..<p.model.body.turnsOf: result.turns[i] = act.turns[i]
      result.turns[1] = QuatIdentity
      result.turns[2] = result.turns[0].inverse * chest
      for i in 0..<p.feet.n: result.legs[i] = mix(result.legs[i], act.legs[i], low)
      let hips = result.extra.hips
      result.extra = act.extra
      result.extra.hips = hips + (act.extra.hips - hips) * low

# -----------------------------------------------------------------------------
# Cuts

proc logOf(q: Quat): Vec3 =
  let s: float32 = if q.w < 0: -1 else: 1
  let size = sqrt(q.x * q.x + q.y * q.y + q.z * q.z)
  let k = if size < 1e-5: 2'f32 else: 2 * arctan2(size, q.w * s) / size
  result = vec3(q.x, q.y, q.z) * (k * s)

proc quatFrom(v: Vec3): Quat =
  let size = length(v)
  result = if size < 1e-6: QuatIdentity else: rotation(v * (1 / size), size)

proc fades(x, v: var Vec3; pace, dt: float32) {.inline.} =
  let speed = v + x * pace
  let keep = exp(-pace * dt)
  x = (x + speed * dt) * keep
  v = (v - speed * (pace * dt)) * keep

proc fadesIn(p: var Puppet; m: var Motion; cut: bool; dt: float32) =
  ## Goes on from the last pose after a cut: what is between the two fades,
  ## with the speed it had.
  template f: untyped = p.fade
  let turns = p.model.body.turnsOf
  if cut and p.born:
    let k = if p.lastDt > 0: 0.7 / p.lastDt else: 0'f32
    for i in 0..<turns:
      f.turns[i] = logOf(p.last.turns[i] * m.turns[i].inverse)
      f.turnsV[i] = logOf(p.last.turns[i] * p.before.turns[i].inverse) * k
    for i in 0..<p.feet.n:
      template last: untyped = p.last.legs[i]
      template before: untyped = p.before.legs[i]
      f.legs[i] = [last.knee - m.legs[i].knee, logOf(last.foot * m.legs[i].foot.inverse),
        logOf(last.toe * m.legs[i].toe.inverse)]
      f.legsV[i] = [(last.knee - before.knee) * k, logOf(last.foot * before.foot.inverse) * k,
        logOf(last.toe * before.toe.inverse) * k]
    f.hips = p.last.extra.hips - m.extra.hips
    f.hipsV = (p.last.extra.hips - p.before.extra.hips) * k
  for i in 0..<turns:
    fades f.turns[i], f.turnsV[i], Cut, dt
    m.turns[i] = quatFrom(f.turns[i]) * m.turns[i]
  for i in 0..<p.feet.n:
    for k in 0..<3: fades f.legs[i][k], f.legsV[i][k], Cut, dt
    m.legs[i].knee += f.legs[i][0]
    m.legs[i].foot = quatFrom(f.legs[i][1]) * m.legs[i].foot
    m.legs[i].toe = quatFrom(f.legs[i][2]) * m.legs[i].toe
  fades f.hips, f.hipsV, Cut, dt
  m.extra.hips += f.hips
  p.before = p.last
  p.last = m
  p.lastDt = dt

# -----------------------------------------------------------------------------
# Feet

proc goes(p: var Puppet; i: int; e: Snapshot; goal: LegPose; cut: bool;
    dt: float32): (Vec3, float32) =
  ## Where the ball of a foot is now, and how far it is turned from its goal.
  ## It stays where it came down; on the spot it steps when it has to.
  template f: untyped = p.feet.each[i]
  let long = p.model.body.legLength
  let speed = length(e.v)
  let yaw = yawOf(axesOf(goal.foot).z)
  if cut and p.born:
    # goes on from where it was drawn
    f.off = f.shown - goal.ball
    f.offV = if dt > 0: (f.shown - f.before) * (0.7 / dt) else: Zero
    f.turn = wrapAngle(f.shownYaw - yaw)
  f.landed = false
  let down = goal.down > 0.5 and not p.airborne and not p.helpless and not p.rides
  let ground = e.at.y
  if down and not f.stands and goal.ball.y + f.off.y < ground + 0.03:
    f.stands = true
    f.at = goal.ball + f.off
    f.yaw = yaw + f.turn
    f.step = 1
    f.since = 0
    f.landed = p.born
  elif not down: f.stands = false
  var lift: float32 = 0
  if f.stands:
    f.since += dt
    f.offV = Zero
    if f.step >= 1:
      f.off = f.at - goal.ball
      f.off.y = f.off.y * exp(-30 * dt)
      f.at.y = goal.ball.y + f.off.y
      f.turn = wrapAngle(f.yaw - yaw)
      let much = length(flat(f.off)) + 0.22 * max(0'f32, abs(f.turn) - 0.2)
      let free = p.feet.each[i xor 1].step >= 1
      let far = if speed < 0.5: 0.12 * long else: 0.9 * long
      if free and much > far:
        f.step = 0
        f.off0 = f.off
        f.turn0 = f.turn
    if f.step < 1:
      f.step = min(1'f32, f.step + dt / StepTime)
      let left = 1 - smooth(f.step)
      f.off = f.off0 * left
      f.turn = f.turn0 * left
      lift = 0.6 * long * f.step * (1 - f.step)
      f.at = goal.ball + f.off
      f.yaw = yaw + f.turn
      if f.step >= 1:
        f.since = 0
        f.landed = true
  else:
    fades f.off, f.offV, FootCut, dt
    f.turn *= exp(-14 * dt)
  result = (goal.ball + f.off + vec3(0, lift, 0), f.turn)
  if not p.airborne: result[0].y = max(result[0].y, ground)
  f.before = f.shown
  f.shown = result[0]
  f.shownYaw = yaw + f.turn

proc reachLeg(p: var Puppet; first: Bone; ankle, pole: Vec3; foot, toe: Axes) =
  ## Bends a leg so that its ankle gets there.
  template j(b: Bone): untyped = p.rig.joints[b]
  let hip = j(first).at
  let (thigh, shin) = (p.model.body.shape.leg.thigh, p.model.body.shape.leg.shin)
  let to = ankle - hip
  let far = max(length(to), 1e-5)
  let most = (thigh + shin) * 0.995
  let stretch = clamp(far / most, 1, 1.24)
  let r = clamp(far / stretch, 0.4 * (thigh + shin), most)
  let way = to * (1 / far)
  let knee = unit(pole.across(way))
  let c = clamp((thigh * thigh + r * r - shin * shin) / (2 * thigh * r), -1, 1)
  let upper = way * c + knee * sqrt(1 - c * c)
  let kneeAt = hip + upper * (thigh * stretch)
  let end1 = hip + way * (r * stretch)
  let side = unit(cross(way, knee))
  proc bone(way, side: Vec3): Axes {.nimcall.} = Axes(x: side, y: -way, z: cross(way, side))
  let long = vec3(1, stretch, 1)
  j(first) = Joint(at: hip, axes: bone(upper, side), size: long)
  j(first + 1) = Joint(at: kneeAt, axes: bone(unit(end1 - kneeAt), side), size: long)
  j(first + 2) = Joint(at: end1, axes: foot, size: vec3(1, 1, 1))
  j(first + 3) = Joint(at: end1 + foot * p.model.body.joint(first + 3, first + 2), axes: foot * toe,
    size: vec3(1, 1, 1))

# -----------------------------------------------------------------------------
# From a mixture to bones

proc bones(p: var Puppet; e: Snapshot; m: Motion; balls: array[4, Vec3]; turns: array[4, float32]) =
  let b = p.model.body
  template j(bone: Bone): untyped = p.rig.joints[bone]
  let gives = vec3(p.giveZ.x + p.pushZ.x, 0, -p.give.x - p.push.x)
  let long = b.legLength
  let lag = vec3(softCap(p.lag[0].x, 0.4 * long), softCap(p.lag[1].x, 0.6 * long),
    softCap(p.lag[2].x, 0.4 * long))
  # who lands is squashed, and stretches as it comes up
  let tall = m.extra.tall * (1 + Squashes * lag.y / max(long, 0.4))
  let wide = 1 / sqrt(tall)
  let breadth = vec3(wide, tall, wide)
  j(Hips) = Joint(at: e.at + m.extra.hips + lag,
    axes: aboutVector(gives * 0.5) * axesOf(m.turns[0]), size: breadth)
  j(Chest).axes = aboutVector(gives) * axesOf(m.turns[2])
  j(Waist).axes = axesOf(slerp(quatOf(j(Hips).axes), quatOf(j(Chest).axes), 0.5))
  j(Neck).axes = j(Chest).axes * axesOf(m.turns[3])
  j(Head).axes = j(Neck).axes * axesOf(m.turns[4])
  for part in Waist..Head:
    let below = pred(part)
    j(part).at = j(below).at + j(below).axes * times(b.joint(part, below), vec3(1, tall, 1))
    j(part).size = if part > Chest: vec3(1, 1, 1) else: breadth
  for i in 5..<b.turnsOf:
    let bone = boneAt(i)
    let parent = p.rig.skeleton.parent[bone]
    # close up in a menu a blow doesn't make the hand grow
    let big = if (i - 5) mod 6 >= 3 and Posing notin e.flags: m.extra.big[(i - 5) div 6] else: 1'f32
    j(bone) = Joint(
      at: j(parent).at + j(parent).axes * times(b.joint(bone, parent), j(parent).size),
      axes: j(parent).axes * axesOf(m.turns[i]), size: vec3(big, big, big))
  for i in 0..<p.feet.n:
    let first = b.legs[i].first
    j(first).at = j(Hips).at + j(Hips).axes * times(b.joint(first, Hips), j(Hips).size)
    let turn = aboutAxis(Upright.y, turns[i])
    let foot = turn * axesOf(m.legs[i].foot)
    reachLeg p, first, balls[i] - foot * b.joint(first + 3, first + 2), turn * m.legs[i].knee, foot,
      axesOf(m.legs[i].toe)

proc sway(p: var Puppet; e: Snapshot; dt: float32) =
  ## Scarves, hair and gear, in ticks of their own between two frames.
  let b = p.model.body
  p.late += dt
  var ends = p.rig.joints
  while p.late >= ChainStep:
    p.late -= ChainStep
    let share = clamp(1 - p.late / dt, 0, 1)
    template between(bone: Bone) =
      ends[bone] = Joint(at: p.posed[bone].at + (p.rig.joints[bone].at - p.posed[bone].at) * share,
        axes: axesOf(nlerp(quatOf(p.posed[bone].axes), quatOf(p.rig.joints[bone].axes), share)),
        size: p.rig.joints[bone].size)
    for part in Hips..Head: between part
    for i in 0..<len(b.arms):
      for part in 0..5: between b.arms[i].first + part
    tick p.loose, b, ends, e.time - p.late, 0.5 + 0.4 * wave(e.time, 0.7, float32(p.seedling))
  draw p.loose, b, p.rig.joints, p.late

# -----------------------------------------------------------------------------
# The body's own motion

proc turnsRound(p: var Puppet; e: Snapshot; dt: float32) =
  follow p.chest, p.chest.x + wrapAngle(e.aim - p.chest.x), 24, 0.74, dt
  var turn: float32 = 0
  if length(e.v) > 0.45 and not p.airborne:
    turn = wrapAngle(yawOf(e.v) - e.aim)
    if not p.backwards and abs(turn) > 2.05: p.backwards = true
    elif p.backwards and abs(turn) < 1.35: p.backwards = false
    if p.backwards: turn = wrapAngle(turn + Pi)
    turn *= 0.8
  else: p.backwards = false
  follow p.hips, p.hips.x + wrapAngle(e.aim + turn - p.hips.x), 21, 0.8, dt

proc gives(p: var Puppet; e: Snapshot; climb, dt: float32) =
  ## Takes blows, starts, stops and landings.
  let change = e.v - p.now.v
  if length(change) < 13:
    p.starts += change
    p.lag[0].v -= change.x * 0.6
    p.lag[2].v -= change.z * 0.6
  let felt = p.starts * (1 - exp(-25 * dt))
  p.starts -= felt
  p.give.v += felt.x * Leans
  p.giveZ.v += felt.z * Leans
  p.push.v += p.waiting.x * 16
  p.pushZ.v += p.waiting.z * 16
  p.waiting = Zero
  let jolt = climb - p.climb
  if abs(jolt) > 2: p.lag[1].v -= clamp(jolt, -9, 30) * 1.1
  follow p.give, 0, 16, 0.66, dt
  follow p.giveZ, 0, 16, 0.66, dt
  follow p.push, 0, 19, 0.6, dt
  follow p.pushZ, 0, 19, 0.6, dt
  follow p.lag[0], 0, 18, 0.66, dt
  follow p.lag[1], 0, 17, 0.5, dt
  follow p.lag[2], 0, 18, 0.66, dt

proc turnsOver(p: var Puppet; e: Snapshot; climb, dt: float32) =
  ## Goes head over heels, so as to come down flat.
  if p.source == Tumbling:
    let pull = max(10'f32, if dt > 0: (p.climb - climb) / dt else: 40)
    let left = max(0.05'f32, (climb + sqrt(max(0'f32, climb * climb + 2 * pull * e.at.y))) / pull)
    let there = p.model.flat + Tau * nearest((p.flip + p.flipRate * left - p.model.flat) / Tau)
    if e.at.y > 0.05:
      p.flipRate += (clamp((there - p.flip) / left, -13, 13) - p.flipRate) * (1 - exp(-12 * dt))
    p.flip += p.flipRate * dt
    if left < 0.25: p.drop += (p.model.lieLow - p.drop) * (1 - exp(-12 * dt))
  elif p.source == Lying:
    let to = p.model.flat + Tau * nearest((p.flip - p.model.flat) / Tau)
    p.flip += (to - p.flip) * (1 - exp(-25 * dt))
    p.drop += (p.model.lieLow - p.drop) * (1 - exp(-25 * dt))
    p.lies += dt

proc intoWorld(p: Puppet; e: Snapshot; m: var Motion) =
  ## Turns the pose the way it faces, and over.
  let faces = aboutAxis(Upright.y, p.hips.x)
  var over = Place(axes: Upright, at: Zero)
  if p.helpless:
    over = place(vec3(0, p.drop, 0)) * turnAround(vec3(0, p.model.body.high * 1.24, 0),
      vec3(cos(p.flipWay), 0, -sin(p.flipWay)), p.flip)
  let turn = quatOf(over.axes * faces)
  let chest = m.turns[0] * m.turns[1] * m.turns[2]
  m.turns[0] = turn * m.turns[0]
  m.turns[1] = QuatIdentity
  m.turns[2] = quatOf(over.axes) * rotation(Upright.y, p.chest.x) * chest
  m.extra.hips = over * (faces * m.extra.hips)
  for i in 0..<p.feet.n:
    m.legs[i].ball = e.at + over * (faces * m.legs[i].ball)
    m.legs[i].knee = over.axes * (faces * m.legs[i].knee)
    m.legs[i].foot = turn * m.legs[i].foot

# -----------------------------------------------------------------------------
# A frame

proc pose(p: var Puppet; asked: Snapshot; dt: float32) =
  let e = p.withMood(asked)
  let flew = p.airborne
  p.airborne = e.at.y > 0.035
  let (was, ran, wasBack) = (p.source, p.pace.x, p.backwards)
  var cut = p.picks(e) or p.airborne != flew
  if p.source == Tumbling and was != Tumbling:
    p.flip = 0
    p.flipRate = -5.6
    p.drop = 0
    p.flipWay = if length(p.push.v, p.pushZ.v) > 0.5: yawOf(vec3(-p.push.v, 0, -p.pushZ.v))
      else: e.yaw
    p.chest.x = p.flipWay + wrapAngle(p.chest.x - p.flipWay)
  p.helpless = p.source in {Tumbling, Lying}
  if p.source != AnAct: p.since += dt
  turnsRound p, e, dt
  let climb = if dt > 0: (e.at.y - p.now.at.y) / dt else: 0'f32
  gives p, e, climb, dt
  turnsOver p, e, climb, dt
  p.climb = climb
  # a start, a stop and a turn right round are cuts, too
  if p.backwards != wasBack: p.pace = startAt(-p.pace.x)
  let speed = if p.airborne: 0'f32 elif p.backwards: -length(e.v) else: length(e.v)
  follow p.pace, speed, 26, dt
  let runs = abs(p.pace.x) >= Stands
  let sets = runs and (abs(ran) < Stands or p.backwards != wasBack)
  if sets or (abs(ran) >= Stands and not runs): cut = true
  var m = p.mixture(e, dt, sets)
  intoWorld p, e, m
  var balls = default(array[4, Vec3])
  var turns = default(array[4, float32])
  for i in 0..<p.feet.n: (balls[i], turns[i]) = p.goes(i, e, m.legs[i], cut, dt)
  fadesIn p, m, cut, dt
  bones p, e, m, balls, turns
  let posed = p.rig.joints
  if p.born and dt > 0: sway p, e, dt
  p.posed = posed
  p.now = e
  p.hipYaw = p.hips.x
  p.chestYaw = p.chest.x
  p.face = m.extra.face
  p.trails = m.extra.trails

proc update*(p: var Puppet; e: Snapshot) =
  ## Takes the next snapshot and poses the bones for it.
  let dt = if p.born: float32(e.time - p.time) else: 0'f32
  if not p.born:
    p.hips = swingAt(e.yaw)
    p.chest = swingAt(e.aim)
    p.pace = startAt(length(e.v))
    p.now = e
    p.idle = p.idleStart
    pose p, e, 0
    place p.loose, p.rig.joints
    p.born = true
  pose p, e, dt
  p.time = e.time
