## One character in motion: takes a snapshot of where it is and what it does,
## and gives every bone a place.
##
## Inside, time goes in ticks of the same length whatever the frame rate. Each
## tick sets goals for the springs, lets the feet decide, and works out where
## the body is a tick later; a frame then looks between two ticks.

import std/math
import ../../rig/[figure, maths, moves, rigging]
import acting, arms, bank, channels, cycle, feet, moveset, routines, script, state, stride

export state

const
  KneeRoom: float32 = 0.62      # leg lengths between a foot and its hip when it passes below
  FootAhead: float32 = 0.12
  MostFall: float32 = 420
  PlainFall: float32 = 60
  DownKept: float32 = 36        # a jolt the body takes up itself, down and up
  UpKept: float32 = 9
  Gives: float32 = 1.6
  GivesDown: float32 = 0.32
  CatchShare: float32 = 0.8
  Trails: float32 = 0.66
  LegFold: float32 = 0.72       # leg lengths from hip to ankle in a leg folded up
  Bounced: float32 = 0.5
  PushFade: float32 = 0.018
  FlipHeight: float32 = 0.24

proc initPuppet*(m: MoveSet): Puppet =
  let b = m.body
  let t = m.bearing
  result = Puppet(model: m, springs: initSprings(), rig: initRig(b.skeleton))
  result.feet = initFeet(b)
  result.gait = Walk(cadence: t.cadence, ground: t.ground, lift: t.lift, reach: t.reach,
    heels: t.heels, lands: t.lands, wide: t.wide, stagger: t.stagger, toesOut: t.toesOut)
  halt result.play
  result.breathRate = 1.8
  result.gravity = 40
  result.landIn = -1
  result.actStart = LongAgo
  result.actN = -1
  for i in 0..<4:
    result.clenched[i] = LongAhead
  result.relax = LongAhead
  result.legBeat = -1
  for e in 0..<Channels: base result, e
  template quick(e: int; share, follow: float32) =
    tune result.springs, e, ownPace(e) * share, Tunings[e].damp, follow * share
  for i in 0..<len(b.arms):
    let nimble = b.arms[i].nimble
    quick PressAt + i, 1, 700
    for n in 0..<3:
      quick LieAt + i * 3 + n, nimble, 400
      quick AwayAt + i * 3 + n, nimble, 480
      quick ClearAt + i * 3 + n, 1, 480
  for i in 0..<2: quick MeetAt + i, 1, 600

# -----------------------------------------------------------------------------
# From channels to the trunk

proc stand(p: var Puppet; how: Stride; time: Seconds) =
  ## Adds the run and the habits of standing to the channels in `p.y`.
  template y: untyped = p.y
  if y[HipUp] < 0: y[HipUp] *= 1 - 0.55 * clamp(y[Busy], 0, 1) * smooth(how.pace)
  add p.model.run, y, how.weights, how.at, how.lag
  let calm = clamp(y[IdleAt], 0, 1) * (1 - clamp(y[Busy], 0, 1)) * (1 - clamp(y[InAir], 0, 1))
  if calm > 0:
    var weights = default(Pose)
    for e in 0..<Posed: weights[e] = calm
    for i in 0..<len(p.model.habits):
      let long = p.model.habits[i].length
      let rounds = time / long
      add p.model.habits[i], y, weights, float32(rounds - floor(rounds)),
        0.02 * p.model.bearing.drag / long

proc trunkOf(p: var Puppet; how: Stride; root: Vec3; time: Seconds; breath: float32): Trunk =
  ## The trunk that the channels in `p.y` make.
  stand p, how, time
  template y: untyped = p.y
  let t = p.model.bearing
  let b = p.model.body
  let legs = len(b.legs)
  let size = b.legLength / 0.65
  let still = how.still
  let grounded = 1 - clamp(y[InAir], 0, 1)

  # what keeps it alive when it does nothing
  let deep = t.breath * (1 + 0.7 * max(0'f32, y[Puff]))
  let chestful = sin(breath) * deep
  let headful = sin(breath - 0.7) * deep
  let drift = wave(time, 0.83 * t.restless) + 0.7 * wave(time, 0.47 * t.restless)
  let idleSide = 0.022 * drift / sqrt(1 + drift * drift) * still * grounded
  let rest = y[RestSide] * still * grounded * (if legs == 2: 1'f32 else: 0.35)
  let nods = (wave(time, 1.31) + wave(time, 0.77)) * still
  let sways = (wave(time, 1.09) + wave(time, 1.83)) * still
  let shakes = vec3(wave(time, 83), wave(time, 97, 2), wave(time, 71, 4)) * y[Tremble]

  # how each part is turned
  let tilt = vec3(y[TiltX], 0, y[TiltZ])
  let lean = t.lean * (if legs > 0: 1'f32 else: 1.5)
  let give = vec3(softCap(y[GiveX], 0.6), 0, softCap(y[GiveZ], 0.6)) * lean
  let hipTurn = y[HipYaw] + y[HipTurn] * (1 - 0.35 * min(1'f32, how.pace)) + y[Spin] + 0.17 * rest
  let hipAhead = heading(hipTurn)
  let hipOut = vec3(hipAhead.z, 0, -hipAhead.x)
  let hipTilt = y[HipTilt] + 0.17 * rest + 0.02 * shakes.x
  let hipBow = y[HipLean] + 0.1 * lean * dot(tilt, hipAhead) + 0.012 * nods +
    0.62 * dot(give, hipAhead)
  let hipLean = if legs > 2: softMin(hipBow, 0.36, 0.12) else: hipBow
  let hipRoll = hipTilt - 0.12 * lean * dot(tilt, hipOut) - 0.62 * dot(give, hipOut)
  let chestTurn = y[ChestYaw] + y[ChestTurn] + y[Spin] + 0.02 * nods - 0.1 * rest
  let chestAhead = heading(chestTurn)
  let chestOut = vec3(chestAhead.z, 0, -chestAhead.x)
  let chestBow = y[ChestLean] + 0.12 * lean * dot(tilt, chestAhead) - 0.06 * chestful +
    0.018 * sways + 0.03 * shakes.y + dot(give, chestAhead)
  let chestLean = if legs > 2: softMin(chestBow, 0.4, 0.14) else: chestBow
  let chestRoll = y[ChestTilt] - 0.13 * lean * dot(tilt, chestOut) - dot(give, chestOut) -
    0.13 * rest + 0.03 * shakes.z
  let headTurn = y[HeadYaw] + y[HeadTurn] + y[Cheat] + y[Spin] - 0.62 * sin(y[Spin]) + 0.03 * sways
  let headLean = y[HeadNod] + 0.3 * chestLean - y[Chin] + 0.03 * headful + 0.025 * nods
  let headRoll = y[HeadTilt] + 0.3 * chestRoll + 0.05 * rest + 0.02 * sways

  # how high the hips are
  let squash = softCap(y[Squash], 0.34)
  let tall = 1 + squash
  let over = sin(y[Flip])
  let bounce = if y[SwayY] < 0: y[SwayY] else: softCap(y[SwayY], 0.3)
  var high = b.high * (1 + squash * 0.35) + y[HipUp] + bounce * (1 - over * over) + y[Sag] +
    0.026 * chestful * (0.25 + 0.75 * still) - 0.028 * rest * rest / (0.3 + rest * rest) +
    0.01 * shakes.y
  if legs > 0: high -= size * (t.low * grounded + 0.045 * still)
  else: high += 0.05 * wave(time, 2.1) + 0.022 * wave(time, 3.7, 1)
  let under = high + root.y - b.high
  if under < 0:
    let dip = if legs > 2: b.legs[0].at.z * sin(hipLean) else: 0'f32
    let runs = if legs > 0: 0.2 * b.legLength * smooth(how.pace) * clamp(y[Gait], 0, 1) else: 0'f32
    let room = max(0.3 * b.shape.leg.ankle,
      b.high - crouch(b) - runs - dip * dip / (0.05 + abs(dip)))
    high -= under + room * (1 - exp(under / room))

  let ahead = heading(y[ChestYaw])
  let hips = heading(y[HipYaw])
  let aside = idleSide + 0.115 * size * rest + y[OverLeg] + 0.012 * shakes.x
  result = Trunk(time: time, root: root, breath: breath, known: true, tall: tall,
    wide: 1 / sqrt(tall), ribs: 1 + 0.036 * chestful, pace: how.pace, still: still)
  result.joints[Hips] = Place(axes: turned(hipTurn, hipLean, hipRoll),
    at: vec3(softCap(y[SwayX], 0.5), high, softCap(y[SwayZ], 0.5)) + ahead * y[HipAhead] +
      vec3(ahead.z, 0, -ahead.x) * y[HipSide] + vec3(hips.z, 0, -hips.x) * aside)
  result.joints[Waist].axes = turned((hipTurn + chestTurn) / 2, (hipLean + chestLean) / 2,
    (hipRoll + chestRoll) / 2)
  result.joints[Chest].axes = turned(chestTurn, chestLean, chestRoll)
  result.joints[Neck].axes = turned(chestTurn + (headTurn - chestTurn) * 0.4,
    (chestLean + headLean) / 2, (chestRoll + headRoll) / 2)
  result.joints[Head].axes = turned(headTurn, headLean, headRoll)
  for part in Waist..Head:
    let below = result.joints[pred(part)]
    result.joints[part].at = below * times(b.joint(part, pred(part)), vec3(0, tall, 1))
  if y[Flip] != 0 or y[Drop] != 0:
    # head over heels, about a point above the hips
    let axis = heading(p.flipWay)
    let turn = turnAround(vec3(0, b.high * (1 + FlipHeight), 0), vec3(axis.z, 0, -axis.x), y[Flip])
    for part in Hips..Head:
      result.joints[part] = turn * result.joints[part]
      result.joints[part].at.y += y[Drop]

proc hipJoints(b: Body; t: Trunk): array[4, Vec3] =
  ## Where each leg starts.
  result = default(array[4, Vec3])
  let hips = b.skeleton.rest[Hips]
  for i in 0..<len(b.legs):
    result[i] = t.root + t.joints[Hips] * times(b.legs[i].at - hips, vec3(t.wide, t.tall, t.wide))

proc trunkBones(t: Trunk; into: var Joints) =
  for part in Hips..Head:
    let much: float32 = if part > Chest: 0.45 else: 1
    let ribs = if part == Chest: t.ribs - 1 else: 0'f32
    let wide = 1 + (t.wide - 1) * much
    into[part] = Joint(axes: t.joints[part].axes, at: t.joints[part].at + t.root,
      size: vec3(wide * (1 + ribs), 1 + (t.tall - 1) * much, wide * (1 + 2 * ribs)))

proc takeTrunk(p: var Puppet; root: Vec3; time: Seconds; phase: float32) =
  ## Makes the trunk of the channels in `p.y`, and where the legs start.
  let how = strideOf(p.model, p.y, phase, p.feet.rate)
  p.going = how
  p.trunk = p.trunkOf(how, root, time, p.breath)
  p.joint = hipJoints(p.model.body, p.trunk)

# -----------------------------------------------------------------------------
# What happens to it

proc weigh(p: var Puppet) =
  ## Finds the gravity it falls with from its last heights.
  const Most = Rate div 30
  template past(n: int): float32 = p.heights[(p.k - n) and 31]
  let high = p.at.y
  p.heights[p.k and 31] = high
  if high <= 0:
    p.flown = 0
    p.gravity = 40
    p.weighed = false
  else:
    inc p.flown
    if p.flown > 2 and high - 2 * past(1) + past(2) > Bounced * Step:
      p.flown = 2
    let n = min(Most, (p.flown - 1) div 2)
    p.weighed = n >= Most div 2
    if n > 1:
      let time = float32(n) * Step
      p.gravity = clamp((2 * past(n) - high - past(2 * n)) / (time * time), 6, 600)
      p.drops = (high - past(n)) / time - p.gravity * time / 2

proc lands(p: var Puppet; landIn: float32; time: Seconds) =
  ## Foresees when it lands, and has a move that ends in landing wait for it.
  if not p.airborne:
    p.landIn = -1
  else:
    let climb = if p.weighed: p.drops else: p.climb
    let falls = (climb + sqrt(max(0'f32, climb * climb + 2 * p.gravity * p.at.y))) / p.gravity
    let move = p.play.move
    let waits = move >= 0 and p.model.moves[move].lands
    let hit = float32(p.play.t0 + p.play.hit - p.t)
    p.landIn = if landIn >= 0: max(0'f32, landIn + float32(time - p.t))
      elif p.weighed or not waits: falls
      else: max(0.05'f32, hit)
    if waits and p.weighed and abs(p.landIn - hit) > 0.02 and p.landIn > 0.05:
      let later = p.landIn - hit
      retime p.play, p.model.moves[move], p.play.hit + later,
        p.play.stop + later, p.t, p.model.bearing.drag

func kept(x: float32): float32 =
  ## How much of a jolt up or down the body takes up itself.
  if x > 0: softCap(x, UpKept) else: softCap(x, DownKept) * (1 - smoother((abs(x) - 34) / 30))

# -----------------------------------------------------------------------------
# What it means to do

proc breakOff(p: var Puppet; forget: bool) =
  ## Ends the act early.
  if p.play.move >= 0:
    for e in 0..<Posed:
      if p.play.has[e]:
        base p, e
        if e == Spin or e == Flip:
          release p, e, Soft, 0.35
        else:
          let pace = min(90'f32, abs(p.springs.v[e]) * CatchShare)
          if pace > p.springs.pace[e]:
            tune p.springs, e, pace, 0.82, 2.6 * pace
            p.caught[e] = true
            p.relax = p.t + 0.22
  halt p.play
  if forget: p.actName = None

proc begin(p: var Puppet; move: int; t0: Seconds; hit, stop: float32) =
  begin p.play, p.model.moves[move], move, t0, hit, stop, p.t, p.model.bearing.drag

proc placeLegs(p: var Puppet) =
  ## Which feet the move wants off the ground, and where it wants the others.
  let model = p.model
  var beat = -1
  if p.play.move >= 0:
    beat = p.play.heading(model.moves[p.play.move])
  template m: untyped = model.moves[p.play.move]
  if beat >= 0 and m.lands and p.airborne and p.landIn < p.feet.early + 0.04 and p.climb < 0:
    beat = p.play.beatAt(m, p.play.t0 + p.play.hit)
  let all = (1 shl p.feet.n) - 1
  var lifted = if beat >= 0: m.beats[beat].lifted else: 0
  let upright = cos(p.springs.x[Flip])
  if lifted == all and not p.airborne and upright > 0.7: lifted = 0
  if not p.airborne and upright < 0.5 and p.feet.aloft: lifted = all
  for i in 0..<p.feet.n: p.feet.each[i].lifted = ((lifted shr i) and 1) != 0
  if beat != p.legBeat:
    p.legBeat = beat
    for i in 0..<p.feet.n:
      let e = legAt(i)
      let says = if beat >= 0: m.beats[beat].says[e] else: Leave
      if says != Nothing and not p.feet.each[i].lifted:
        let to = if says == Goal: vec3(m.beats[beat].goal[e], 0, m.beats[beat].goal[e + 2])
          else: Zero
        if length(to - p.feet.each[i].away) > 0.03:
          p.feet.each[i].away = to
          if says == Goal and p.pace < 0.15:
            var next = 0
            while p.play.time(m, next) < p.t: inc next
            order p.feet, i, float32(p.play.time(m, next) - p.t)

proc watch(p: var Puppet) =
  ## Starts and stops moves as the snapshots ask.
  let model = p.model
  let began = p.b.time - p.b.t
  let act = if model.has(p.b.act): p.b.act else: None
  if act != None and (act != p.actName or began > p.actStart + 0.04 or p.b.n != p.actN) and
      p.t >= began - 1e-9:
    breakOff p, false
    p.actName = act
    p.actStart = began
    p.actN = p.b.n
    let plain = model.move(act)
    let move = model.move(act, (p.b.n and 1) == 1)
    let long = if p.b.dur > 0: p.b.dur else: model.moves[plain].length
    let hit = if p.b.hit > 0: p.b.hit
      else: model.moves[plain].hit * (long / model.moves[plain].length)
    begin p, move, began, hit, long
    if abs(p.springs.x[Flip]) < (if model.moves[move].flips: 0.1'f32 else: 5e-4):
      p.flipWay = p.springs.x[ChestYaw]
  elif p.actName != None and act == None and not p.past:
    let move = p.play.move
    if move < 0:
      p.actName = None
    elif model.moves[move].repeats >= 0 or
        (p.t < p.play.t0 + p.play.stop - 0.03 and p.b.t == 0):
      breakOff p, true
  run p
  placeLegs p

proc roll(p: var Puppet): float32 =
  inc p.rolled
  result = scatter(float32(p.rolled) * 0.7717)

proc idles(p: var Puppet) =
  ## Shifts its weight and looks about when nothing happens.
  let restless = p.model.bearing.restless
  if p.idle == 0:
    p.glance = 0
    p.shift = 0
    p.shiftAt = p.t + 0.35
    p.glanceAt = p.t + 0.9
  else:
    if p.t > p.shiftAt:
      let (a, b) = (p.roll, p.roll)
      p.shift = (if p.shift < 0 or (p.shift == 0 and a > 0.5): 1'f32 else: -1) *
        (if b > 0.8: 0.15'f32 else: 0.7 + 0.45 * a)
      p.shiftAt = p.t + (1.3 + 2.2 * a) / restless
      p.dip -= 0.16 / PushFade
    if p.t > p.glanceAt:
      let (a, b) = (p.roll, p.roll)
      let looks = p.glance == 0
      p.glance = if looks: (if p.shift > 0: -1'f32 else: 1) * (0.45 + 0.6 * a) else: 0'f32
      p.glanceAt = p.t + (if looks: 0.4 + 0.7 * b else: (0.9 + 2.4 * b) / restless)

proc sagFor(p: Puppet): float32 =
  ## How much lower the hips must be for the legs to reach the feet, or
  ## how much higher so that the knees have room.
  let b = p.model.body
  let long = b.legLength
  let boot = b.boot
  let (sag, falls) = (p.springs.x[Sag], p.airborne and p.landIn < 0.09 and p.climb < 0)
  var (low, up) = (0'f32, 0'f32)
  if len(b.legs) > 0 and not p.airborne:
    for i in 0..<p.feet.n:
      let ahead = heading(p.springs.x[footAt(i) + 1])
      let at = p.feet.each[i].at
      if p.feet.each[i].mode == Down:
        let off = flat(at - ahead * boot.toe - p.joint[i])
        low = max(low, p.joint[i].y - sag - (boot.shaft + boot.round) -
          sqrt(max(0.03'f32, 0.97 * long * long - dot(off, off))))
      let heel = p.feet.each[i].heel
      let (s, c) = (sin(heel), cos(heel))
      let off = flat(at - ahead * (boot.toe * s - boot.shaft * c) - p.joint[i])
      let speed = flat(p.feet.each[i].v) - p.v - vec3(p.springs.v[SwayX], 0, p.springs.v[SwayZ])
      let time = clamp(-dot(off, speed) / (dot(speed, speed) + 0.5), 0, FootAhead)
      let near = off + speed * time
      let room = KneeRoom * KneeRoom * long * long - dot(near, near)
      if room > 0:
        up = max(up, (at.y + boot.round + boot.shaft * s + boot.toe * c + sqrt(room) -
          p.joint[i].y + sag) * smooth(2 * (FootAhead - time) / FootAhead))
    low *= 1 - min(1'f32, p.pace * 1.6)
  if falls: low = if len(b.legs) > 0: 0.15 * long else: 0'f32
  result = if up > 0: min(up, 0.5 * long) else: -min(low, 0.4)

proc faces(p: var Puppet; going: bool) =
  ## Which way the chest, the hips and the head turn.
  template s: untyped = p.springs
  let looks = s.x[Look]
  p.aimWay = if looks < 0.995: p.yaw + wrapAngle(p.aim - p.yaw) * clamp(looks, 0, 1) else: p.aim
  var off = wrapAngle(p.aimWay - s.x[ChestYaw])
  if abs(off) < 2.9:
    p.about = 0
  else:
    # almost right round: keep turning the same way
    if p.about == 0:
      p.about = signOf(if abs(s.v[ChestYaw]) > 1.5: s.v[ChestYaw] else: p.feet.leg)
    if off * p.about < 0: off += Tau * p.about
  let chest = s.x[ChestYaw] + off
  var hips: float32 = 0
  if going:
    let run = wrapAngle(yawOf(p.v) - p.aimWay)
    if not p.backwards and abs(run) > 2.05: p.backwards = true
    elif p.backwards and abs(run) < 1.35: p.backwards = false
    hips = 0.8 * wrapAngle(if p.backwards: run + Pi else: run)
  else:
    p.backwards = false
    hips = 0.9 * clamp(wrapAngle(p.yaw - p.aimWay), -0.9, 0.9)
  s.goal[HipYaw] = chest + hips
  p.way = chest + hips + s.x[Spin]
  let faced = p.model.body.shape.faceOnChest
  s.goal[ChestYaw] = chest + (if faced: 0.5'f32 else: 0.26) * p.glance
  s.goal[HeadYaw] = s.goal[ChestYaw] + (if faced: 0.14'f32 else: 0.74) * p.glance +
    Tau * nearest((s.x[HeadYaw] - s.x[ChestYaw]) / Tau)

proc goals(p: var Puppet) =
  ## Gives every channel no move has claimed its goal.
  template s: untyped = p.springs
  let t = p.model.bearing
  let busy = p.play.move >= 0
  let speed = length(p.v)
  let going = speed > 0.45 and not p.airborne
  p.pace = min(1.25'f32, length(s.x[PaceX], s.x[PaceZ]) / 7)
  faces p, going
  p.idle = if going or busy or p.airborne: 0'f32 else: p.idle + Step
  idles p
  s.goal[RestSide] = p.shift
  s.goal[IdleAt] = one(p.idle > 0.6)
  s.goal[Chin] = 0.6 * Degree * t.chin * (if busy: 0.7'f32 else: 1)
  if p.t > p.relax:
    p.relax = LongAhead
    for e in 0..<Posed:
      if p.caught[e]:
        p.caught[e] = false
        if not p.play.has[e]: base p, e

  let runs = smoother(min(1'f32, p.pace * 1.25))
  let flies = clamp(s.x[InAir], 0, 1)
  for e in 0..<Posed:
    if not p.play.has[e]:
      s.goal[e] = mix(mix(p.model.stand[e], p.model.running[e], runs), p.model.inAir[e], flies)
  s.goal[PaceX] = p.v.x
  s.goal[PaceZ] = p.v.z
  let pace = speed / 7
  let leans = if pace > 1e-6: softMin(pace, 1.6, 0.25) / speed else: 0'f32
  s.goal[TiltX] = p.v.x * leans
  s.goal[TiltZ] = p.v.z * leans
  for i in 0..<len(p.model.body.arms):
    s.goal[FreeAt + i] = one(not p.play.has[ArmAt[i]])
    if p.t > p.clenched[i]:
      p.clenched[i] = LongAhead
      base p, TenseAt + i
      s.goal[TenseAt + i] = 0
  s.goal[Gait] = one((p.feet.on or p.feet.n == 0) and going)
  s.goal[Busy] = one(busy)
  s.goal[InAir] = one(p.airborne)
  s.goal[OverLeg] = if p.feet.lead >= 0 and p.feet.lead < 2 and not going:
      -sideOf(p.feet.lead) * 0.07 * (p.model.body.legLength / 0.65)
    else: 0'f32
  s.goal[Sag] = p.sagFor
  s.goal[Puff] = min(1'f32, p.pace * 0.8 + 0.7 * one(busy))
  p.breathRate = 2.3 + 3.4 * max(0'f32, s.x[Puff])

func stiffness(p: Puppet; e: int): float32 =
  ## A channel tuned slow for a move feels less of the body's jolts.
  let share = p.springs.pace[e] / (ownPace(e) * p.model.bearing.quick)
  result = if share < 1: share * share else: 1'f32

proc armForces(p: var Puppet; jolt: Vec3) =
  ## Swings the arms about; `jolt` is ahead, up and aside of the chest.
  template s: untyped = p.springs
  let turns = s.a[ChestYaw] + s.a[ChestTurn] + s.a[Spin]
  let speed = s.v[ChestYaw] + s.v[ChestTurn] + s.v[Spin]
  let flung = min(60'f32, speed * speed * 0.28)
  for i in 0..<len(p.model.body.arms):
    let arm = p.model.body.arms[i]
    let much = 1.15 * p.model.bearing.weight * 0.58 / (arm.upper + arm.fore)
    let e = ArmAt[i]
    s.force[HangAt + i * 2] = -much * (if arm.side > 0: 0.6'f32 else: 1) *
      (jolt.x - arm.side * turns * arm.joint.x)
    s.force[HangAt + i * 2 + 1] = -arm.side * much * 0.8 * jolt.z - 0.3 * jolt.y + flung
    s.force[e + Shrug] = -0.16 * jolt.y * p.stiffness(e + Shrug)
    s.force[e + Wrist] = -0.42 * (s.a[e + Bend] + 0.8 * s.a[e + SwingB]) * p.stiffness(e + Wrist)
    # an elbow doesn't bend backwards, nor an arm swing right round
    s.force[e + Bend] = if s.v[e + Bend] < 0:
        -110 * s.v[e + Bend] * smoother((0.2 - s.x[e + Bend]) / 0.3)
      else: 0'f32
    let (a, b) = (s.x[e + SwingA], s.x[e + SwingB])
    let far = length(a, b) + 1e-6
    let out1 = max(0'f32, (a * s.v[e + SwingA] + b * s.v[e + SwingB]) / far)
    let over = far - 2.6
    let stop = (50 * out1 * smoother((over + out1 / 50) / 0.5) +
      900 * max(0'f32, over) * smoother(over / 0.8)) / far
    s.force[e + SwingA] = -stop * a
    s.force[e + SwingB] = -stop * b

proc forces(p: var Puppet) =
  ## What blows, turns and starts do to everything that hangs or bends.
  template s: untyped = p.springs
  template a(e: int): float32 = s.a[e]
  let weight = p.model.bearing.weight
  block:
    let fade = exp(-Step / PushFade)
    p.dipFelt += (p.dip - p.dipFelt) * (1 - exp(-Step / 0.007))
    p.dip *= fade
  let gives = if p.airborne: 0'f32
    else: Gives * (1 - 0.45 * clamp(s.x[Busy], 0, 1))
  s.force[SwayX] = p.feet.tug.x
  s.force[SwayY] = p.dipFelt * 3 + p.feet.tug.y
  s.force[SwayZ] = p.feet.tug.z
  s.force[TiltX] = p.acc.x * 0.05 * weight
  s.force[TiltZ] = p.acc.z * 0.05 * weight
  s.force[GiveX] = p.acc.x * gives
  s.force[GiveZ] = p.acc.z * gives
  if gives != 0: s.force[SwayY] -= GivesDown * weight * length(p.acc)

  # how the hips speed up, as the chest has it: ahead and aside
  let ahead = heading(s.x[ChestYaw] + s.x[ChestTurn] + s.x[Spin])
  let out1 = vec3(ahead.z, 0, -ahead.x)
  let front = heading(s.x[ChestYaw])
  let hips = vec3(a(SwayX), 0, a(SwayZ)) + front * a(HipAhead) +
    vec3(front.z, 0, -front.x) * a(HipSide) + p.acc * (1 - weight * Trails)
  let up = a(SwayY) + a(HipUp) + a(Sag) + p.bounce
  let along = dot(hips, ahead)
  let aside = dot(hips, out1) + 0.115 * a(RestSide) * (1 - min(1'f32, p.pace * 2))
  s.force[ChestLean] = clamp(-0.42 * along * weight, -400, 400)
  s.force[ChestTilt] = clamp(0.36 * aside * weight, -400, 400)
  let headAlong = along + 0.36 * (a(ChestLean) + s.force[ChestLean])
  let headAside = aside - 0.36 * (a(ChestTilt) + s.force[ChestTilt])
  s.force[HeadNod] = -0.5 * headAlong + 0.28 * up
  s.force[HeadTilt] = 0.45 * headAside
  s.force[Squash] = -0.32 * up
  for e in Shoved: s.force[e] *= p.stiffness(e)
  armForces p, vec3(headAlong, up, headAside)

# -----------------------------------------------------------------------------
# A tick

proc crash(p: var Puppet) =
  ## Keeps the feet out of the ground when it comes down hard.
  for round in 0..<2:
    p.y = p.springs.x
    takeTrunk p, vec3(p.at.x, 0, p.at.z), p.t, p.feet.phase
    if round == 0:
      p.springs.x[SwayY] += p.feet.sunk(p.model.body, p.springs.x, p.joint,
        p.trunk.joints[Hips].axes)

proc follow(p: var Puppet) =
  ## Where it is at this tick, between the last two snapshots. What the body
  ## doesn't follow at once, it feels.
  let (a, b) = (p.a, p.b)
  let long = float32(b.time - a.time)
  let share = if long > 0: clamp(float32(p.t - a.time) / long, 0, 1) else: 1'f32
  let square = share * share
  let late = square * (3 - 2 * share)
  let (from1, to) = (share * (1 - share) * (1 - share) * long, square * (share - 1) * long)
  let was = p.at.y
  let time = share * long
  p.at = a.at + (b.at - a.at) * late + a.v * from1 + b.v * to
  if p.falls:
    p.at.y = max(0'f32, a.at.y + p.va * time - 0.5 * p.gravity * time * time)
  else:
    p.at.y = max(0'f32, mix(a.at.y, b.at.y, late) + p.va * from1 + p.vb * to)
  let climb = if p.at.y <= 0: 0'f32
    elif p.falls: p.va - p.gravity * time
    elif long > 0: (b.at.y - a.at.y) * 6 * share * (1 - share) / long +
      p.va * (3 * square - 4 * share + 1) + p.vb * (3 * square - 2 * share)
    else: p.vb
  let v = a.v + (b.v - a.v) * share
  p.past = p.t < b.time - 1e-9
  let quick = 0.12 + 9 * long
  func between(a, b, share, quick: float32): float32 {.nimcall.} =
    let turn = wrapAngle(b - a)
    result = if abs(turn) < quick: a + turn * share else: a
  p.yaw = if p.past: between(a.yaw, b.yaw, share, quick) else: b.yaw
  p.aim = if p.past: between(a.aim, b.aim, share, quick) else: b.aim

  let change = v - p.v
  let much = length(change)
  let feels = if much > 1e-6: softCap(much, 13) / much else: 1'f32
  let weight = feels * p.model.bearing.weight * Trails
  let brake = if p.at.y > 0 and was > 0:
      clamp((p.climb - climb) / Step, 0, MostFall)
    else: 0'f32
  let falling = softMin(brake, PlainFall + (brake - PlainFall) * 0.5, 8)
  p.falling = if p.at.y > 0: falling else: 0'f32
  let jolt = climb - p.climb + falling * Step
  let off = p.at - p.foreseen
  let over = sin(p.springs.x[Flip])
  let stays = vec3(weight * off.x, kept(off.y / Step) * Step,
    weight * off.z)
  p.springs.x[SwayX] -= stays.x
  p.springs.x[SwayY] -= stays.y
  p.springs.x[SwayZ] -= stays.z
  p.springs.v[SwayX] -= weight * change.x
  p.springs.v[SwayY] -= kept(jolt)
  p.springs.v[SwayZ] -= weight * change.z
  let bump = softCap(jolt, if jolt > 0: UpKept else: DownKept) - kept(jolt)
  p.dip -= bump / (3 * PushFade)
  let moved = off - times(stays, vec3(1, 1 - 0.8 * over * over, 1))
  for i in 0..<4: p.joint[i] += moved
  p.acc = change * (feels / Step)
  p.climb = climb
  p.v = v
  p.foreseen = p.at + v * Step + vec3(0, climb * Step - 0.5 * p.falling * Step * Step, 0)
  p.airborne = p.at.y > 0.035 or climb < -4
  p.crashed = bump > 1 and p.at.y == 0 and was > 0

proc tick(p: var Puppet) =
  p.t = Seconds(p.k) * Step
  follow p
  weigh p
  if p.past: lands p, p.a.landIn, p.a.time
  else: lands p, p.b.landIn, p.b.time
  let rises = p.airborne and p.climb > 0
  if rises != p.rises:
    p.rises = rises
    if rises: tune p.springs, SwayY, 40, 0.74, 100
    else: base p, SwayY
  watch p
  goals p
  if p.crashed: crash p
  tickFeet p
  forces p
  tick p.springs
  p.breath += p.breathRate * Step
  p.y = p.springs.x1
  takeTrunk p, p.foreseen, p.t + Step, p.feet.phase + p.feet.rate * Step
  swings p.arms, p.model.body, p.y, p.trunk, p.model.bearing.breath, max(0'f32, p.springs.x1[Puff])
  touches p.arms, p.model.body, p.springs, p.trunk

proc advance(p: var Puppet) =
  inc p.k
  next p.springs
  next p.feet
  tick p

proc catchUp(p: var Puppet; time: Seconds) =
  while Seconds(p.k + 1) * Step <= time + 1e-9: advance p

proc start(p: var Puppet; e: Snapshot) =
  ## Appears, having done nothing for a moment so that all has settled.
  let before: float32 = if e.at.y > 20: 0.1 else: 0.5
  p.born = true
  p.b = e
  p.b.time = e.time - before
  p.b.at -= e.v * before
  p.b.act = None
  p.b.t = 0
  p.aim = e.aim
  p.way = e.yaw
  template put(e: int; x: float32) = put p.springs, e, x
  for c in 0..<Posed: put c, p.model.stand[c]
  for c in HipYaw..HeadYaw: put c, e.yaw
  for i in 0..<len(p.model.body.arms): put FreeAt + i, 1
  put PaceX, e.v.x
  put PaceZ, e.v.z
  put Gait, one(length(e.v) > 0.45 and e.at.y == 0)
  put TiltX, e.v.x / 7
  put TiltZ, e.v.z / 7
  p.k = int(floor(p.b.time / Step))
  p.v = e.v
  p.at = p.b.at
  p.foreseen = p.at
  p.pace = length(e.v) / 7
  placeFeet p
  p.y = p.springs.x
  takeTrunk p, p.at, p.b.time, 0
  swings p.arms, p.model.body, p.y, p.trunk, p.model.bearing.breath, 0
  p.a = p.b
  p.b = e
  tick p
  catchUp p, e.time

# -----------------------------------------------------------------------------
# A frame

proc leg(p: var Puppet; i: int; hip: Vec3) =
  ## Bends one leg from its hip joint to where its foot is, and rolls the boot.
  let b = p.model.body
  let hips = p.shown.joints[Hips].axes
  let long = b.legLength
  let e = footAt(i)
  let free = freeness(p.springs.shown[e + 2])
  let yaw = mix(p.springs.shown[e + 1], pelvisYaw(p.springs.shown), free)
  let heel = p.feet.each[i].shown
  let at = p.feet.each[i].shownAt
  let boot = b.boot
  let sole1 = boot.toe + boot.heel
  let high = at.y
  # the ground's axes for a foot on it, the hips' for one that hangs
  let ahead = unit(heading(yaw) * (1 - free) + hips.z * free)
  let up = unit((Upright.y * (1 - free) + hips.y * free).across(ahead))

  # the boot: `shaft` up it, `toes` along its sole, `side` across
  let rolls = softMax(heel, 0, 0.02)
  let tips = sole1 * sin(min(1.2'f32, rolls - heel)) * 0.85 * (1 - free)
  let shaft = up * cos(heel) + ahead * sin(heel)
  let toes = ahead * cos(heel) - up * sin(heel)
  let side = cross(shaft, toes)
  var ball = at + ahead * (boot.round * rolls * (1 - free)) + vec3(0, boot.round + tips, 0)
  if free > 0:
    ball.y += free * softMax(-(ball.y - shaft.y * boot.round - toes.y * sole1), 0, 0.02)
  let ankle0 = ball + shaft * boot.shaft - toes * boot.toe
  var way = ankle0 - hip
  # a foot high up near its hip goes lower instead of into the trunk
  let near = dot(way, way) / (LegFold * LegFold * long * long)
  if near < 1:
    let room = 0.5 * LegFold * long * ((1 - near) * (1 - near) * (1 - near))
    way -= hips.y * (room * max(0'f32, high) / (room + max(0'f32, high) + 1e-6))
  if high > 1e-6:
    let seen = way.seenFrom(hips) * (1 / long)
    let top = softMin(1.2 * length(seen.x, seen.z) - 0.3, 0.2 + softMax(3 * (seen.z + 0.1), 0, 0.3),
      0.05)
    way -= hips.y * softCap((seen.y - softMin(seen.y, top, 0.04)) * long, high)

  # how long the leg is drawn: a little more than it is rather than snapping straight
  let far = max(1e-6'f32, length(way))
  let lifted = (high / 0.1) * (high / 0.1)
  let most = 1.12 - 0.17 * lifted / (1 + lifted) + 0.2 / (1 + 25 * lifted)
  let drawn = softMin(far, most * long, (0.04 + 0.05 * lifted / (1 + lifted)) * long)
  let bent = softMax(softMin(drawn, 0.993 * long, KneeSoft * long), 0.36 * long, 0.05 * long)
  let stretch = drawn / bent
  way = way * (1 / far)
  let ankle = if drawn < far - 1e-5: hip + way * drawn else: hip + way * far

  # which way the knee points
  let seen = way.seenFrom(hips)
  let leg = b.legs[i]
  let out1: float32 = if len(b.legs) <= 2: 0.1 elif leg.at.z < 0: 1.95 else: 0.75
  let turn = 0.62 * dot(hips.x, ahead) / (1.25 + 0.25 * dot(hips.z, ahead)) + leg.side * out1
  let (s, c) = (sin(turn), cos(turn))
  let bend = (s * seen.x + c * seen.z) / (1.0001 - seen.y)
  let knee = hips * vec3(s - bend * seen.x, -bend * (seen.y - 1), c - bend * seen.z)
  let (thigh, shin) = (b.shape.leg.thigh, b.shape.leg.shin)
  let along = clamp((thigh * thigh + bent * bent - shin * shin) / (2 * thigh * bent), -1, 1)
  let upper = way * along + knee * sqrt(1 - along * along)
  let kneeAt = hip + upper * (thigh * stretch)
  let lower = unit(ankle - kneeAt)
  let across1 = -cross(way, knee)
  template bone(way1: Vec3): Axes = Axes(x: across1, y: -way1, z: cross(way1, across1))
  let tall = vec3(1, stretch, 1)
  let flat1 = clamp(p.springs.shown[FlatAt + i], 0, 1)
  let toe = (rolls * flat1 - 0.3 * (1 - flat1) * (0.5 + 0.5 * cos(heel))) * (1 - 0.7 * free)
  p.rig.joints[leg.first] = Joint(at: hip, axes: bone(upper), size: tall)
  p.rig.joints[leg.first + 1] = Joint(at: kneeAt, axes: bone(lower), size: tall)
  p.rig.joints[leg.first + 2] = Joint(at: ankle, axes: Axes(x: side, y: shaft, z: toes),
    size: vec3(1, 1, 1))
  p.rig.joints[leg.first + 3] = Joint(at: ankle - shaft * b.shape.leg.ankle + toes * boot.toe,
    axes: Axes(x: side, y: shaft * cos(toe) - toes * sin(toe),
      z: toes * cos(toe) + shaft * sin(toe)), size: vec3(1, 1, 1))

proc showTrunk(p: var Puppet; e: Snapshot; time: float32) =
  p.y = p.springs.shown
  let how = strideOf(p.model, p.y, p.feet.phase + p.feet.rate * time, p.feet.rate)
  p.shown = p.trunkOf(how, e.at, e.time, p.breath + p.breathRate * (time - Step))

proc draw(p: var Puppet; e: Snapshot) =
  ## Works out every bone at the frame's own time.
  let b = p.model.body
  let time = float32(e.time - p.t)
  peek p.springs, time
  block:
    # the frame's own place, where it isn't what the last tick foresaw
    let off = (e.at - p.at - p.v * time) * (p.model.bearing.weight * Trails)
    p.springs.shown[SwayX] -= off.x
    p.springs.shown[SwayZ] -= off.z
    if time > 1e-6:
      p.springs.shown[SwayY] -= kept((e.at.y - p.at.y - p.climb * time) / time +
        0.5 * p.falling * time) * time
  showTrunk p, e, time
  var joint = hipJoints(b, p.shown)
  if e.at.y < 1 and p.climb < -34 and p.at.y > 0:
    p.springs.shown[SwayY] += p.feet.sunk(b, p.springs.shown, joint, p.shown.joints[Hips].axes)
    showTrunk p, e, time
    joint = hipJoints(b, p.shown)
  trunkBones p.shown, p.rig.joints
  peekFeet p, joint, time
  for i in 0..<p.feet.n: leg p, i, joint[i]
  swings p.arms, b, p.y, p.shown, p.model.bearing.breath, max(0'f32, p.springs.shown[Puff])
  for i in 0..<len(b.arms): bones p.arms, b, i, p.springs.shown, p.shown, p.rig.joints

proc update*(p: var Puppet; e: Snapshot) =
  ## Takes the next snapshot, later than the last, and poses the bones for it.
  if not p.born: start p, e
  let long0 = float32(p.b.time - p.a.time)
  let climb0 = if long0 > 0: (p.b.at.y - p.a.at.y) / long0 else: 0'f32
  p.a = p.b
  p.b = e
  let long = float32(p.b.time - p.a.time)
  if long > 0:
    let a = p.a
    let climb = (e.at.y - a.at.y) / long
    p.va = if a.at.y > 0: p.vb elif e.at.y > 0: climb else: 0'f32
    p.falls = e.at.y == 0 and a.at.y > 0 and p.vb < 0
    p.vb = if e.at.y == 0: 0'f32
      elif a.at.y == 0 or long0 <= 0: climb
      else: climb + (climb - climb0) * long / (long0 + long)
  catchUp p, e.time
  draw p, e
