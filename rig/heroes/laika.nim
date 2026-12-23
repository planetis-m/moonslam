## Laika: a dog in a space suit. Runs on all fours, keeps its gun level, and
## its tail says how it feels.

import std/math
import ../../core/kinds
import ../[actor, figure, limbs, maths, model, moves, performer, pose, rigging, springs]
import laika_figure

export LaikaShape, LaikaTemper

type
  LaikaParts* = object
    idle, calm, fetched, hopped, hp, up: float32
    phase, rate: float32         ## of its gallop, which ends a little after the run
    here, fetching: bool
    wag: float32
    thrown, gaze: Vec3
    thrownAt: float32
    four, long, glad, stiff, sad, fights, lamp, sits, level, gunUp, carries, walks: Ease
    shake, looks, ball, howls, fog, paceX, paceZ: Ease
    clear: array[2, array[3, Ease]]
    lags: array[3, Swing]        ## how far the gun trails its hand
    handAt: Vec3                 ## from the unit, a frame ago

  Bump = object
    ## A round thing on a bone that stays out of the helmet.
    bone: Bone
    at: Vec3
    r: float32

  Habit = object
    at: float32
    act: Move
    long: float32

  Throw = object
    begins, ends, high: float32

const
  HelmetAt = Vec3(x: 0, y: 1.69, z: 0)
  HelmetR: float32 = 0.627
  RimAt = Vec3(x: 0, y: 1.1235, z: 0)
  Soft: float32 = 0.09
  TailTip = Vec3(x: 0, y: 0.172, z: -0.12)
  Paw: float32 = 0.15
  WristBends: float32 = 0.9    ## radians
  CarriedUp: float32 = 34      ## degrees more while there is nothing to aim at
  FreeSwing: float32 = 14      ## degrees
  RaisedBends: float32 = 0.4   ## as much more with the gun held up
  GallopBends: float32 = 0.3   ## and while the hand runs along
  # the gun held up, all as the chest has it, so that it goes with every breath
  RaisedHand = Vec3(x: -0.36, y: -0.05, z: 0.2) ## from the shoulder
  RaisedElbow = Vec3(x: -0.8, y: -0.9, z: -0.3)
  RaisedLong = Vec3(x: -0.3, y: 0.9, z: -0.15)
  RaisedThumb = Vec3(x: 0.575, y: 0.097, z: -0.86)
  GunLags: float32 = 0.06      ## radians for each m/s of the hand
  MostLag: float32 = 0.1
  TailWaves = [0.3'f32, 0.7, 1.1, 1.1, 1]
  HandPhases = [0.6'f32, 0.48]
  Habits = [Habit(at: 6, act: Toss, long: 4.1), Habit(at: 15, act: Bow, long: 2.3),
    Habit(at: 22, act: Scratch, long: 3), Habit(at: 31, act: Doze, long: 1e9)]
  LooseGun = {Win, Lose, Fall, Flat, Getup, Tumble, Dizzy, Scratch}
  Throws = [Throw(begins: 1.05, ends: 1.84, high: 0.9), Throw(begins: 2.15, ends: 3.14, high: 1.5)]
  RightBumps = [Bump(bone: Gun, at: Vec3(x: -0.155, y: -0.35, z: 0.224), r: 0.19),
    Bump(bone: Gun, at: Vec3(x: 0.2, y: 0.42, z: 0.29), r: 0.08),
    Bump(bone: Gun, at: Vec3(x: -0.017, y: -0.038, z: 0.36), r: 0.06),
    Bump(bone: MittR, at: Vec3(x: 0.02, y: -0.13, z: 0), r: 0.11),
    Bump(bone: HandR, at: Vec3(x: -0.04, y: -0.06, z: 0), r: 0.14)]
  LeftBumps = [Bump(bone: MittL, at: Vec3(x: 0.03, y: -0.13, z: 0), r: 0.11),
    Bump(bone: HandL, at: Vec3(x: 0.04, y: -0.06, z: 0), r: 0.14)]

proc initLaika*(seed: int): LaikaParts =
  result = default(LaikaParts)
  result.calm = 9
  result.fetched = 9
  result.hopped = 9
  result.wag = float32(seed)
  result.gaze = vec3(0, 0.4, 1)

func into(x: float32): float32 =
  ## How deep, starting softly.
  if x <= 0: 0'f32
  elif x < Soft: x * x / (2 * Soft)
  else: x - Soft / 2

func bell(x, wide: float32): float32 {.inline.} = 1 - smooth(abs(x) / wide)

proc laikaRule*(p: var Performer; d: var LaikaParts): (bool, Move) =
  let e = p.actor
  result = (false, None)
  if not d.here or e.act notin {None, Attack, Q, Space, R, Q2, Space2, R2}: return
  let fast = length(p.now.v) > 1.2
  let busy = case e.act
    of None: 0'f32
    of Attack: 0.56
    of Q: 0.95
    of Space: 0.98
    of R: (if fast: e.actDur + 0.06 else: 2.1)
    else: 0.6
  if e.act != None and e.actT < busy: return
  let hops = e.where == Ground and e.at.y < 0.3 and p.now.at.y * p.big > e.at.y + 0.02
  d.hopped = if hops: 0'f32 else: d.hopped + e.dt
  if d.hopped < 0.16: return
  result = (true, None)
  if e.where != Ground or e.at.y > 0.05 or e.flags * {Stun, Root, Air} != {}: discard
  elif d.calm < 1.4 and fast: result = (true, Ready)
  elif d.fetched < 0.9 and not fast: result = (true, Catch)
  elif e.posing == InPlay:
    for i in 0..<Habits.len:
      if d.idle > Habits[i].at and d.idle < Habits[i].at + Habits[i].long:
        return (true, Habits[i].act)

proc reach(p: var Performer; arm: int; goal: Vec3; hasBend: bool; bend: Vec3; share: float32) =
  ## The hand reaches for a point; the arm may stretch a little.
  let upper = ArmBones[arm] + 1
  let (fore, hand) = (upper + 1, upper + 2)
  let root = p.rig.at(upper)
  let old = p.rig.at(hand)
  let (long1, long2) = (length(p.rig.at(fore) - root), length(old - p.rig.at(fore)))
  var side = unit((p.rig.at(fore) - root).across(unit(old - root)))
  let to = old + (goal - old) * share - root
  let far = max(1e-6'f32, length(to))
  let most = 0.985 * (long1 + long2)
  let stretch = clamp(far / most, 1, 1 + 0.15 * share)
  let r = clamp(far, 0.25 * (long1 + long2), most * stretch)
  let (a, b) = (long1 * stretch, long2 * stretch)
  let way = to * (1 / far)
  if hasBend: side += (bend - side) * share
  side = side.across(way)
  if hasBend and dot(side, side) < 1e-6: side = bend.across(way)
  side = unit(side)
  let along = clamp((a * a + r * r - b * b) / (2 * a * r), -1, 1)
  let tip = root + way * r
  let elbow = root + way * (along * a) + side * (sqrt(1 - along * along) * a)
  p.point upper, fore, elbow
  if stretch > 1:
    p.rig.stretch upper, vec3(1, stretch, 1)
    p.rig.put fore, Place(axes: p.rig.place(fore).axes, at: elbow)
  p.point fore, hand, tip
  if stretch > 1:
    p.rig.stretch fore, vec3(1, stretch, 1)
    p.rig.put hand, Place(axes: p.rig.place(hand).axes, at: tip)

proc gallop(p: var Performer; phase, pace, much: float32; v: Vec3) =
  ## The hands run along on the ground.
  let size = p.big
  let speed = length(v)
  let fast = max(1.6'f32, speed)
  let rate = max(0.8'f32, pace)
  let hips = heading(p.puppet.hipYaw)
  let straight = smooth((dot(hips, v) - 0.75 * speed) / (0.2 * speed + 0.001)) *
    smooth((speed - 1.6) / 2)
  var ahead = unit(hips + (v * (1 / fast) - hips) * straight)
  var side = vec3(hips.z, 0, -hips.x)
  # a twisted chest takes the hands along
  let between = flat((p.rig.at(UpperL) + p.rig.at(UpperR)) * 0.5 - p.rig.at(Hips))
  let twist = arctan2(dot(between, side), dot(between, hips))
  let turn = aboutAxis(Upright.y, twist * smooth((abs(twist) - 0.2) / 0.4) *
    (1 - smooth((abs(twist) - 1.2) / 0.8)) * smooth((length(between) - 0.15) / 0.2))
  ahead = turn * ahead
  side = turn * side
  let stride = min(0.76'f32, 0.5 * fast / rate)
  let ground = stride * rate / fast          # the share of a round a hand is down
  for arm in [1, 0]:
    let left = sideOf(arm)
    let at = fraction(phase - HandPhases[arm])
    let swing = max(0'f32, (at - ground) / (1 - ground))
    let push = (1 - ground) / ground
    let along = if at < ground: 0.5 - at / ground
      else: -0.5 + swing * (-push + swing * (3 + 3 * push - swing * (2 + 2 * push)))
    let lift = 0.16 * pow(4 * swing * (1 - swing), 1.3)
    let tips = Degree * (if at < ground: 52 * smooth((at / ground - 0.5) * 2)
      else: 52 * (1 - smooth(swing / 0.85)) + 90 * bell(swing - 0.32, 0.32) -
        16 * bell(swing - 0.86, 0.14))
    let fingers = ahead * cos(tips) - vec3(0, sin(tips), 0)
    let back = ahead * sin(tips) + vec3(0, cos(tips), 0)
    var goal = p.actor.at + ahead * ((0.24 + along * stride) * size) + side * (left * 0.36 * size) -
      fingers * (Paw * size)
    let high = goal.y - p.actor.at.y + (0.15 + 0.09 * max(0'f32, sin(tips)) + lift) * size
    let shoulder = p.rig.at(ArmBones[arm] + 1).y - p.actor.at.y
    goal.y = p.actor.at.y + softMin(high, softMax(shoulder - 0.2 * size, 0.26 * size, 0.05 * size),
      0.05 * size)
    p.reach arm, goal, true, side * (0.4 * left) - ahead, much
    let rest = p.puppet.model.body.arms[arm].rest
    let axes = Axes(x: fingers, y: -back, z: cross(fingers, back) * left) *
      Axes(x: vec3(rest.x, rest.y, 0) * left, y: vec3(rest.y, -rest.x, 0), z: Upright.z)
    let hand = ArmBones[arm] + 3
    p.rig.put hand, Place(axes: axes, at: p.rig.at(hand)), much

proc atNeck(p: Performer; at: Vec3): Vec3 = p.rig.at(Neck, at - p.rig.skeleton.rest[Neck])

proc keepClear(p: var Performer; d: var LaikaParts; arm: int; bumps: openArray[Bump];
    share: float32) =
  ## Keeps the hand and what it holds out of the helmet, its rim and the
  ## ground.
  let size = p.big
  let helmet = p.atNeck(HelmetAt)
  let rim = p.atNeck(RimAt)
  let axis = unit(helmet - rim)
  var off = Zero
  for round in 0..<3:
    for i in 0..<bumps.len:
      let r = bumps[i].r
      let much = if bumps[i].bone == Gun: 1'f32 else: share
      let at = p.rig.at(bumps[i].bone, bumps[i].at)
      if much > 0.001:
        var from1 = at + off - helmet
        var far = max(1e-6'f32, length(from1))
        off += from1 * (much * into((HelmetR + r) * size + Soft / 2 - far) / far)
        from1 = at + off - rim
        far = max(1e-6'f32, length(from1))
        let up = dot(from1, axis)
        let wide = sqrt(max(0'f32, far * far - up * up)) / ((0.547 + r) * size + Soft / 2)
        let high = up / ((0.13 + r) * size + Soft / 2)
        let inside = max(1e-6'f32, length(wide, high))
        off += from1 * (much * into(far / inside - far) / far)
      off.y += into(p.actor.at.y + r * size + Soft / 2 - (at.y + off.y))
  let much = length(off) / (0.3 * size)
  off = off * (1 / sqrt(sqrt(1 + much * much * much * much)))
  # eased as seen from the hips
  let hips = turned(p.puppet.hipYaw, 0, 0)
  let seen = off.seenFrom(hips)
  template clear: untyped = d.clear[arm]
  off = hips * vec3(clear[0].eased(seen.x, p.actor.dt, 0.12),
    clear[1].eased(seen.y, p.actor.dt, 0.12), clear[2].eased(seen.z, p.actor.dt, 0.12))
  let hand = ArmBones[arm] + 3
  let held = p.rig.place(hand)
  p.reach arm, held.at + off, false, off, 1
  p.rig.put hand, Place(axes: held.axes, at: p.rig.at(hand))

proc keepTail(p: var Performer) =
  ## Keeps the tail out of the helmet and the ground.
  let helmet = p.atNeck(HelmetAt)
  for round in 0..<2:
    let off = p.rig.at(Tail4, TailTip) - helmet
    let far = max(1e-6'f32, length(off))
    let deep = into((HelmetR + 0.12) * p.big + Soft / 2 - far)
    if deep > 0: p.point Tail0, Tail4, p.rig.at(Tail4) + off * (1.3 * deep / far)
  for round in 0..<2:
    let deep = into(0.09 * p.big + Soft / 2 - p.rig.at(Tail4, TailTip).y)
    if deep > 0: p.point Tail0, Tail4, p.rig.at(Tail4) + vec3(0, deep, 0)

proc wags(p: var Performer; d: var LaikaParts; shows: Move; four, fights: float32) =
  let dt = p.actor.dt
  let (act, time) = (p.doing, p.now.t)
  let hit = p.now.hit
  let glad = d.glad.eased(act in {Win, Bow, Catch, Toss} or (act == Q and time > hit), dt, 0.25)
  let stiff = d.stiff.eased(shows == Rooted, dt, 0.2)
  let sad = d.sad.eased(shows in {Lose, Dizzy, Doze, Flat}, dt, 0.4)
  let lamp = d.lamp.eased(p.actor.values[0], dt, 0.5)
  let sits = d.sits.eased(act == Doze or (act == R and time < hit + 1.5), dt, 0.2)
  let rate = mix(1.4 + 0.22 * lamp + 0.6 * four + 1.1 * fights + 2.6 * glad, 0.6, sad)
  d.wag = wrap(d.wag + dt * Tau * rate, Tau)
  let wide = mix(10 + 3 * lamp - 4 * fights + 9 * glad, 4, sad) * (1 - 0.8 * stiff)
  let lean = arcsin(clamp(-p.rig.place(Hips).axes.z.y, -1, 1)) / Degree
  let up = mix(mix(14, 22, fights), -52, sad) - 0.95 * max(0'f32, lean - 14) - 14 * stiff -
    40 * sits
  for i in 0..<5:
    let share = if i < 2: 0.5'f32 elif i < 4: 0.12 else: 0
    p.rig.turn Tail0 + i, share * up, wide * TailWaves[i] * sin(d.wag - 0.62 * float32(i)) +
      1.6 * stiff * wave(p.t, 71, float32(i)), 0
  p.keepTail

proc toward(way, to: Vec3; most: float32): Axes =
  ## A turn that brings `way` to within `most` radians of `to`.
  let across = cross(way, to)
  let turn = arctan2(length(across), dot(way, to)) - most
  result = if turn > 0 and dot(across, across) > 1e-8: aboutAxis(unit(across), turn)
    else: Upright

proc lagging(p: Performer; d: var LaikaParts): Vec3 =
  ## The gun is heavy: its bell trails the hand a little and comes to rest.
  let e = p.actor
  let at = (p.rig.at(HandR) - e.at) * (1 / p.big)
  var goal = Zero
  if d.here and e.dt > 0:
    let v = (at - d.handAt) * (1 / e.dt)
    let speed = length(v)
    if speed > 1e-4: goal = v * (-softCap(speed * GunLags, MostLag) / speed)
  d.handAt = at
  result = vec3(d.lags[0].follow(goal.x, 11, 0.7, e.dt), d.lags[1].follow(goal.y, 11, 0.7, e.dt),
    d.lags[2].follow(goal.z, 11, 0.7, e.dt))

proc levelsGun(p: var Performer; d: var LaikaParts; shows: Move; four, fights: float32) =
  ## In play the gun stays about level whatever the arm does, as far as the
  ## wrist bends; at rest it is held up and goes with the chest and the arm. The
  ## hand turns with it, so that its handle stays in the fist.
  let e = p.actor
  let level = d.level.eased(shows notin LooseGun, e.dt, 0.14)
  if level > 0.001:
    let since = p.now.t - p.now.hit
    let kick = if p.doing == Attack and since > 0: 46 * bell(since - 0.09, 0.1) else: 0'f32
    let still = d.gunUp.eased(p.doing == PoseStill, e.dt, 0.3)
    let yaw = p.puppet.hipYaw - 0.22 * (1 - four) * (1 - fights)
    let carries = d.carries.eased(p.doing in {None, Toss, Catch} and four < 0.5, e.dt,
      (if p.doing != Attack: 0.25'f32 else: 0.05))
    let pitch = (mix(8, 14, four) + CarriedUp * carries + kick) * Degree
    let roll = mix(1.1, 1.3, four)
    var long = heading(yaw) * cos(pitch) + vec3(0, sin(pitch), 0)
    let side = vec3(-cos(yaw), 0, sin(yaw))
    var thumb = cross(side, long) * cos(roll) + side * sin(roll)
    if still > 0.001:
      # held up beside the helmet, the elbow bent
      let chest = p.rig.place(Chest).axes
      p.reach 1, p.rig.at(UpperR) + chest * RaisedHand * p.big, true, chest * RaisedElbow, still
      long = unit(long + (chest * RaisedLong - long) * still)
      thumb += (chest * RaisedThumb - thumb) * still
    long = unit(long + p.lagging(d))
    thumb = unit(thumb.across(long))
    let hand = p.rig.at(HandR)
    let bent = long.toward(unit(hand - p.rig.at(ForeR)),
      WristBends + RaisedBends * still + GallopBends * four)
    long = bent * long
    thumb = bent * thumb
    let rest = p.puppet.model.body.arms[1].rest
    # from the hand's rest pose, which hangs along the arm
    p.rig.put HandR, Place(axes: Axes(x: long, y: thumb, z: cross(long, thumb)) *
      Axes(x: vec3(-rest.x, 0, rest.y), y: vec3(rest.y, 0, rest.x), z: Upright.y),
      at: hand), level

proc watches(p: var Performer; d: var LaikaParts; stopped: bool; four: float32) =
  ## Looks at its satellite.
  let e = p.actor
  let act = p.doing
  let head = p.rig.at(Head)
  let far = if e.partner.there: length(flat(e.partner.at - e.at)) else: 26'f32
  if e.fetches and not d.fetching: d.fetched = 0
  d.fetching = e.fetches
  let free = act == None or (act == Q and p.now.t > p.now.hit + 0.3)
  let sees = far < (if four > 0.5: 9'f32 else: 22) and d.calm > 1.6 and free
  let looks = d.looks.eased(far < 26 and not stopped and (act == PoseStill or sees), e.dt, 0.3)
  if far < 26:
    var to = unit(e.partner.at - head)
    if e.posing != InPlay: to.y = min(to.y, 0.35)
    d.gaze += (to - d.gaze) * (1 - exp(-9 * e.dt))
  if looks > 0.001:
    let turn = arccos(clamp(dot(p.rig.place(Head).axes.z, unit(d.gaze)), -1, 1))
    p.rig.aim Head, head + d.gaze * 5, share = looks * min(1'f32, 1.15 / (turn + 0.001))

proc tosses(p: var Performer; d: var LaikaParts) =
  ## Throws its ball up.
  let time = p.now.t
  let much = d.ball.eased(p.doing == Toss and time > 0.36 and time < 3.62, p.actor.dt, 0.14)
  if much > 0.001:
    var at = p.rig.at(MittL, 0.02, -0.02, 0.12)
    var flies = false
    for i in 0..<Throws.len:
      let throw = Throws[i]
      if p.doing == Toss and time > throw.begins and time < throw.ends:
        flies = true
        if d.thrownAt != throw.begins:
          d.thrownAt = throw.begins
          d.thrown = at
        let share = (time - throw.begins) / (throw.ends - throw.begins)
        at = d.thrown + (at - d.thrown) * share + vec3(0, 4 * throw.high * share * (1 - share), 0)
    if not flies: d.thrownAt = 0
    p.rig.put BallPouch, Place(axes: p.rig.place(BallPouch).axes, at: at), much

proc laikaParts*(p: var Performer; d: var LaikaParts) =
  let e = p.actor
  let act = p.doing
  let (time, hit) = (p.now.t, p.now.hit)
  let speed = length(p.now.v)
  let ground = e.where == Ground and e.at.y < 0.05
  let stopped = e.flags * {Stun, Root, Air} != {}
  let shows = if act != None: act else: p.puppet.playing
  d.here = true
  d.up = if shows == Getup: d.up + e.dt else: 0'f32
  d.calm = if e.act == Attack and e.actT < e.actDur: 0'f32 else: d.calm + e.dt
  d.fetched += e.dt
  d.idle = if speed > 0.3 or not ground or stopped or e.hp < d.hp - 1 or Hero3 in e.flags or
      act notin {None, Toss, Bow, Scratch, Doze}: 0'f32
    else: d.idle + e.dt
  d.hp = e.hp
  # on all fours when it runs
  let runs = ground and act == None and speed > 2 and not p.puppet.helpless
  let four = d.four.eased(runs, e.dt, (if runs: 0.2'f32 else: 0.13))
  if runs: d.rate = p.puppet.feet.rate
  d.phase = fraction(d.phase + d.rate * e.dt)
  if runs:
    let share = if four < 0.05: 1'f32 else: 1 - exp(-20 * e.dt)
    d.phase = fraction(d.phase + nearFraction(p.puppet.feet.cycle - d.phase) * share)
  let v = vec3(d.paceX.eased(p.now.v.x, e.dt, 0.16), 0, d.paceZ.eased(p.now.v.z, e.dt, 0.16))
  # on two legs the free arm swings a little
  let walks = d.walks.eased(ground and act == None and not runs and speed > 0.4 and
    not p.puppet.helpless, e.dt, 0.2)
  if walks > 0.001:
    p.rig.turn UpperL, -FreeSwing * walks * sin(Tau * p.puppet.feet.cycle), 0, 0
  if four > 0.001:
    let phase = d.phase
    let rise = (0.13 + 0.07 * bell(phase - 0.36, 0.3) -
      0.04 * (bell(phase - 0.9, 0.25) + bell(phase + 0.1, 0.25))) * four
    p.rig.move Waist, vec3(0, 0.4 * rise, 0)
    p.rig.move Chest, vec3(0, 0.6 * rise, 0)
    p.rig.move ShoulderL, vec3(0, 0, 0.1 * four)
    p.rig.move ShoulderR, vec3(0, 0, 0.1 * four)
    p.gallop phase, d.rate, four, v
  let long = d.long.eased((if act == Bow and time < 1.4: 0.12'f32
    elif act == Space and time > 0.08 and time < hit: 0.14 else: 0), e.dt, 0.18)
  if long > 0.001:
    p.rig.move Waist, vec3(0, 0.4 * long, 0)
    p.rig.move Chest, vec3(0, 0.6 * long, 0)
  let fights = d.fights.eased(d.calm < 1.4, e.dt, 0.3)
  p.wags d, shows, four, fights
  p.levelsGun d, shows, four, fights
  p.keepClear d, 1, RightBumps, 1 - four
  p.keepClear d, 0, LeftBumps, 1 - four
  # shakes itself after a fall
  let shaken = if act == Fall: smooth((time - hit - 0.45) / 0.12) *
    (1 - smooth((time - hit - 0.95) / 0.3))
    else: smooth((d.up - 0.58) / 0.12) * (1 - smooth((d.up - 0.95) / 0.28))
  let shake = d.shake.eased(shaken, e.dt, 0.05)
  if shake > 0.002:
    p.rig.turn Waist, 0, 10 * shake * wave(p.t, 40), 0
    p.rig.turn Chest, 0, 24 * shake * wave(p.t, 40, -0.5), 7 * shake * wave(p.t, 40)
    p.rig.turn Head, 0, 22 * shake * wave(p.t, 40, -1.3), 16 * shake * wave(p.t, 40, -1.1)
  p.watches d, stopped, four
  p.tosses d
  let howls = d.howls.eased(act == R and time > hit - 0.06 and time < hit + 1.42, e.dt, 0.1)
  let calmBreath = act == Doze or act == Lose
  let fog = if act == R and time > hit: 1'f32
    elif act == Lose: 0.75
    elif act == Doze: 0.6
    elif act == Win: 0.8
    else: 0
  p.numbers[2] = vec4(d.fog.eased(fog, e.dt, 0.4) *
    (0.72 + 0.28 * wave(p.t, (if calmBreath: 1.9'f32 else: 9))), 0, 0, 0)
  p.numbers[3] = vec4(howls, 0, 0, 0)
