## The crab that hauls a rope: a rock with flowers on its back, six legs that
## step by themselves, two claws, a ribbon in its team's colour.
##
## It works in the model's own size; what comes in and goes out is in metres.

import std/math
import ../core/chance
import maths, springs

type
  CrabHero* = object
    id*, team*: int
    at*: Vec3
    ground*: bool

  CrabView* = object
    ## What it is told every frame, in metres.
    dt*: float32
    now*: Seconds
    at*, v*, face*: Vec3
    team*: int                 ## 0, 1 or `Neutral`
    hp*: float32 = 1           ## from 0 to 1
    room*: float32 = 1         ## how much rope is left to haul
    dug*, awake*, going*, stunned*: bool
    moonBack*: bool            ## the moon is being hauled up again
    moonAge*: float32
    tie*: Vec3                 ## where its rope hangs from
    middle*: bool              ## it has the middle one of the three ropes
    ring*: Vec3                ## the ring the ropes run to
    myTeam*: int
    night*: bool

  RopeEnd* = object
    ## Its end of the rope, in metres.
    at*, way*: Vec3
    pull*, free*, swing*: float32
    on*: bool

  Leg = object
    at, start: Vec3            ## its foot, and where that stepped from
    along, time: float32       ## how much of the step is done; how long it takes
    last: Seconds              ## when it last came down
    air: bool
    out1: Swing

  ClawPose = object
    at: Vec3                   ## from where the claw is at rest, as a left one
    pitch, turn, open: float32

  Claw = object
    x, y, z, pitch, turn, open: Swing

  Two = object
    x, z: Swing

  CrabRig* = object
    chance: Chance
    id: float32                ## sets its small motions apart from another's
    first, stands, landed, snapped, wasDug: bool
    # seconds since it left (or -1), stood still, woke, changed sides, began to
    # trim a flower, went under or came out
    leaving, still, woke, turned, care, digging: float32
    hurtAt, trimsAt, blinkAt: Seconds
    side: float32              ## which way it runs sideways
    us: float32                ## 1 or -1 by the viewer's team
    beat: float32              ## heaves done
    worst: float32             ## its lowest health since it was whole
    over, flash: float32
    team, by: int
    up, out1, sunk, vx, vz, yaw, pitch, roll, press, rockX, rockZ, twist: Swing
    gazeX, gazeY, lid, brow, pupil, dizzy, hang, wince, run, flip, spin, work, pull, grip: Swing
    tired, glad, weak, loose, bow: Swing
    sway, lies: Two            ## of the rope's end in the claws; where it lies
    legs: array[6, Leg]
    hands: array[2, Claw]
    stalks: array[2, Two]
    stalksOut: array[2, Swing]
    bloom: array[7, Two]
    tails: array[2, array[4, Two]]
    place: array[45, Place]
    rope*: RopeEnd
    gaze*, face*, state*: Vec4  ## what its look reads

  Whole = object
    ## What the parts are told of the whole.
    at: Vec3                   ## where it stands
    sulk, yawn, heave, out1, over, buried, turn, size: float32
    hauls: bool

const
  Size: float32 = 1.4615385
  Neutral* = 2                       ## the team of a crab nobody has won
  # which bone is which
  BodyBone = 0
  RockBone = 1
  StalkBone = 2
  EyeBone = 4
  ArmBone = 6
  HandBone = 8
  JawBone = 10
  LegBone = 12
  FlowerBone = 24
  HullBone = 31
  BandBone = 32
  KnotBone = 33
  TailBone = 34
  EndBone = 42
  SandBone = 44
  CrabBones* = 45
  Flowers = 7
  Stands: float32 = 0.5
  Middle: float32 = 0.6
  RockAt = Vec3(x: 0, y: 0.5, z: -0.1)
  HullAt = Vec3(x: 0, y: 0.55, z: 0)
  BandAt = Vec3(x: 0, y: 0.5, z: -0.12)
  # where things sit on the model's rock
  FlowersAt = [
    Vec3(x: 0.26, y: 1.6967882, z: 0.06), Vec3(x: -0.3, y: 1.7310888, z: -0.02),
    Vec3(x: 0.04, y: 1.7577882, z: -0.44), Vec3(x: 0.44, y: 1.6914896, z: -0.34),
    Vec3(x: -0.4, y: 1.6283977, z: -0.44), Vec3(x: -0.08, y: 1.6937882, z: 0.26),
    Vec3(x: 0.02, y: 1.7287882, z: -0.14)]
  KnotAt = Vec3(x: 0, y: 1.375444, z: -1.0625553)
  RockTop: float32 = 1.7577882
  ClawSizes = [1.42'f32, 1.14]
  PalmUp: float32 = 0.04
  PalmOut: float32 = 0.8
  LegsAhead = [0.36'f32, -0.08, -0.52]
  FeetOut = [1.84'f32, 2.04, 1.78]
  FeetAhead = [0.7'f32, -0.12, -0.92]
  Thigh: float32 = 0.66
  Shin: float32 = 1.02
  LegReach: float32 = 1.1
  # when things happen after it is turned over
  OnBack: float32 = 0.4
  Rights: float32 = 0.88
  Ribboned: float32 = 1.1
  Takes: float32 = 1.14
  Digs: float32 = 1.3
  Snaps: float32 = 1.36
  Turned: float32 = 1.9
  HeaveTime: float32 = 1.8
  WakeTime: float32 = 0.34
  LeaveTime: float32 = 0.22
  MoonTime: float32 = 2.4            ## for the moon to come back up
  TailLong: float32 = 0.46
  Quarter: float32 = Pi / 2         ## makes a cosine of a `wave`
  Nothing = Place(axes: Axes(x: Zero, y: Zero, z: Zero), at: Zero)
  One = Vec3(x: 1, y: 1, z: 1)

func within(x: float32): float32 {.inline.} = clamp(x, 0, 1)

func bump(x: float32): float32 {.inline.} = hump(2 * x - 1)
  ## Up to 1 and down again between 0 and 1.

func toward(angle, goal: float32): float32 {.inline.} = angle + wrapAngle(goal - angle)
  ## The goal, not more than half a turn away.

func legSide(i: int): float32 {.inline.} = (if i < 3: 1'f32 else: -1)
proc eyeAt(i: int): Vec3 = vec3(sideOf(i) * 0.42, 1.4, 1.22)
proc stalkAt(i: int): Vec3 = vec3(sideOf(i) * 0.33, 0.7, 1)
proc handAt(i: int): Vec3 = vec3(sideOf(i) * 1.3, 0.52, 1.02)
proc shoulderAt(i: int): Vec3 = vec3(sideOf(i) * 0.92, 0.54, 0.62)
proc jawAt(i: int): Vec3 = handAt(i) + vec3(sideOf(i) * -0.15, 0.05, 0.46) * ClawSizes[i]
proc hipAt(i: int): Vec3 = vec3(legSide(i) * 0.98, 0.52, LegsAhead[i mod 3])
proc footAt(i: int): Vec3 = vec3(legSide(i) * FeetOut[i mod 3], 0, FeetAhead[i mod 3])

proc joint(pivot: Vec3; pitch, yaw, roll: float32; size = One; by = Zero): Place =
  ## Turned and stretched about a point, and moved.
  let axes = turned(yaw, pitch, roll).scaled(size)
  result = Place(axes: axes, at: pivot + by - axes * pivot)

proc sizedAt(pivot: Vec3; size: Vec3): Place =
  Place(axes: Upright.scaled(size), at: pivot - times(pivot, size))

proc rod(a, b: Vec3; wide: float32; side: Vec3): Place =
  ## A limb from one point to another; `side` is roughly its x axis.
  let long = a - b
  let way = unit(long)
  let x = unit(across(side, way))
  result = Place(axes: Axes(x: x * wide, y: long, z: cross(x, way) * wide), at: a)

proc initCrab*(id: int; v: CrabView): CrabRig =
  result = default(CrabRig)
  result.chance = Chance(seed: uint32(id))
  result.id = float32(id)
  result.first = true
  result.landed = true
  result.snapped = true
  result.leaving = -1
  result.still = 9
  result.side = 1
  result.woke = 9
  result.hurtAt = LongAgo
  result.turned = 99
  result.care = 9
  result.worst = 1
  result.digging = 99
  result.us = 1
  result.team = Neutral
  result.blinkAt = v.now + 2
  result.out1.x = 1
  result.lid.x = 1
  result.pupil.x = 1
  result.bow.x = 1
  result.yaw.x = yawOf(v.face)
  for i in 0..<6:
    result.legs[i].time = 0.2
    result.legs[i].out1.x = 1
  for i in 0..<2: result.hands[i].open.x = 0.2
  result.rope.way = vec3(0, 0, 1)

proc struck*(c: var CrabRig; v: CrabView; way: Vec3; hard: float32; quiet: bool) =
  ## A blow along `way`, which may be nothing.
  if not v.dug:
    let ahead = heading(c.yaw.x)
    let along = dot(way, ahead) * hard
    let aside = (way.x * ahead.z - way.z * ahead.x) * hard
    c.pitch.v += along * 2.2
    c.roll.v -= aside * 2.2
    c.rockX.v += along * 4.4
    c.rockZ.v -= aside * 4.4
    for i in 0..<Flowers:
      c.bloom[i].x.v += along * 11
      c.bloom[i].z.v -= aside * 11
    c.press.v -= 1.5 * hard
    if not quiet: c.flash = min(1'f32, c.flash + 0.35 + 0.35 * hard)
    c.hurtAt = v.now
    for i in 0..<2: c.stalks[i].x.v += 6 * hard
    c.rope.swing += 0.12 * hard

proc wonBy*(c: var CrabRig; hero: int) = c.by = hero

proc leave*(c: var CrabRig) =
  ## It is gone from the game; it still shrinks away.
  if c.leaving < 0: c.leaving = 0
  c.rope.on = false

proc topple(c: var CrabRig) =
  let again = c.flip.x > 1 and c.flip.x < 4.3
  if c.flip.x >= 4.3: c.flip.x -= Tau
  c.turned = if again: OnBack else: 0
  c.spin.x = wrapAngle(c.spin.x)
  c.snapped = false
  c.bow = swingAt(0)
  c.loose = swingAt(1)
  c.beat = 0
  c.rope.swing += 1
  c.press.v += 3
  let shake = 14 * (c.chance.roll - 0.5)
  for i in 0..<Flowers:
    c.bloom[i].x.v += shake
    c.bloom[i].z.v += 9

# -----------------------------------------------------------------------------
# Legs

proc walks(c: var CrabRig; v: CrabView; w: Whole; wide: float32) =
  ## Each leg stands until its foot is too far behind, and then steps.
  let dt = v.dt
  let drift = vec3(c.vx.x, 0, c.vz.x)
  let speed = max(length(drift), min(4'f32, 1.3 * abs(c.yaw.v)))
  let stance = turned(w.turn, 0, 0)
  let body = c.place[BodyBone]
  let paddles = within(w.over * 1.7)
  var up = 0
  for i in 0..<6:
    if c.legs[i].air: inc up
  let slow = w.hauls and speed < 1
  let slack = if slow: 0.3'f32 else: 0.12 + 0.05 * speed
  let time = if slow: 0.36'f32 else: mix(0.24, 0.115, within(speed * Size / 5.4))
  let most = if slow: 2 else: 4
  let loose = c.woke < WakeTime or c.turned < 1.2
  for i in 0..<6:
    var leg = c.legs[i]
    let side = legSide(i)
    let row = i mod 3
    let out1 = leg.out1.follow(one(w.out1 > 0.5), 15 + 2.5 * float32((i * 2) mod 5), 0.7, dt)
    let goal = w.at + stance * (footAt(i) * wide)
    if c.first or out1 < 0.05 or loose or length(flat(leg.at - goal)) > 4:
      leg.at += (goal - leg.at) * (if c.first or not loose: 1'f32 else: 1 - exp(-28 * dt))
      leg.at.y = if loose: 0.5 * bump(c.woke / WakeTime) +
          0.7 * bump((c.turned - Rights + 0.03) / 0.36)
        else: 0'f32
      leg.air = false
    if not leg.air:
      let off = flat(leg.at - goal)
      let far = length(off)
      if far > LegReach: leg.at -= off * (1 - LegReach / far)
      if far > slack and v.now - leg.last > 0.05:
        # not while a neighbour or the leg opposite is up
        template lifts(k: int): bool = c.legs[k].air and c.legs[k].along < 0.72
        let blocked = (row > 0 and lifts(i - 1)) or (row < 2 and lifts(i + 1)) or
          lifts((i + 3) mod 6)
        if not blocked and up < most:
          leg.air = true
          leg.along = 0
          leg.start = flat(leg.at)
          leg.time = time
          inc up
    if leg.air:
      leg.along = min(1'f32, leg.along + dt / leg.time)
      let to = goal + drift * ((1 - leg.along) * leg.time + (if slow: 0.9'f32 else: 0.075))
      leg.at = mix(leg.start, to, smoother(leg.along))
      if leg.along < 1: leg.at.y = pulse(leg.along) * (if slow: 0.34'f32 else: 0.2 + 0.05 * speed)
      else:
        leg.air = false
        leg.last = v.now
        if slow: c.press.v -= 0.35
    c.legs[i] = leg
    let shows = within(out1) * w.out1
    let hip = body * hipAt(i)
    var foot = leg.at
    foot.y += v.at.y / Size
    if paddles > 0.01:
      # on its back
      let pace = float32(17 + row)
      let offset = float32(i) * 2.1
      let ahead = 0.35 * wave(v.now, pace, offset)
      foot = mix(foot, body * vec3(side * (1.55 + 0.2 * wave(v.now, pace, offset + Quarter)),
        -0.32 + ahead * 0.6, FeetAhead[row] * 0.9 + ahead), paddles)
    if shows < 1: foot = mix(body * vec3(side * 0.686, 0.42, LegsAhead[row] * 0.7), foot, shows)
    # the knee
    let reach = foot - hip
    let far = max(0.05'f32, length(reach))
    let way = reach * (1 / far)
    let size = mix(0.4, 1, shows) * w.size
    let (thigh, shin) = (Thigh * size, Shin * size)
    let bent = min(far, (thigh + shin) * 0.985)
    let along = clamp((thigh * thigh - shin * shin + bent * bent) / (2 * bent), -thigh, thigh)
    let bend = unit(across(body.axes.y + body.axes.x * (side * 0.45), way))
    let knee = hip + way * (along * far / bent) +
      bend * sqrt(max(0'f32, thigh * thigh - along * along))
    let thick = within(shows * 3) * w.size
    c.place[LegBone + i * 2] = rod(hip, knee, thick, body.axes.z)
    c.place[LegBone + i * 2 + 1] = rod(knee, foot, thick, body.axes.z)

# -----------------------------------------------------------------------------
# Claws

proc line(c: var CrabRig; v: CrabView): tuple[at, way: Vec3] =
  ## The rope where it leaves the claws.
  let body = c.place[BodyBone]
  let tie = v.tie * (1 / Size)
  let to = if v.middle: vec3(0, 0, -c.us) else: unit(flat(tie - body.at))
  c.over = dot(unit(flat(body.axes.x)), to)
  let at = body * vec3(0.8 * c.over, 1.02, 1.5 - 0.2 * abs(c.over))
  result = (at: at, way: unit(tie - at))

proc takes(c: var CrabRig; v: CrabView; i: int; share: float32) =
  ## The claw closes round the rope.
  let hand = c.place[HandBone + i]
  let (at, way) = c.line(v)
  let along = if i == 1: 0.4'f32 else: -0.08
  let palm = unit(across(c.place[BodyBone].axes * vec3(-0.9 * sideOf(i), -0.1, 0.42), way))
  let goal = at + way * (along - PalmUp * ClawSizes[i]) - palm * (PalmOut * ClawSizes[i])
  let y = unit(mix(unit(hand.axes.y), way, share))
  let z = unit(across(mix(unit(hand.axes.z), palm, share), y))
  let size = length(hand.axes.x)
  let axes = Axes(x: cross(y, z), y: y, z: z).scaled(vec3(size, size, size))
  c.place[HandBone + i] = Place(axes: axes,
    at: mix(hand * handAt(i), goal, smoother(share)) - axes * handAt(i))

proc blend(a: var ClawPose; b: ClawPose; share: float32) =
  a = ClawPose(at: mix(a.at, b.at, share), pitch: mix(a.pitch, b.pitch, share),
    turn: mix(a.turn, b.turn, share), open: mix(a.open, b.open, share))

proc clawPose(c: CrabRig; v: CrabView; w: Whole; i: int): ClawPose =
  ## Where claw `i` would like to be.
  let now = v.now
  let n = float32(i)
  let rests = not c.stands and not v.dug
  let run = c.run.x
  result = ClawPose(at: vec3(0, 0.05 * wave(now, 3.4, n), 0), pitch: -0.1, turn: -0.42,
    open: 0.3 + 0.16 * wave(now, 2.1, n * 2))
  if run > 0:
    let snaps = wave(now, 9.5, n * Pi + c.id)
    result.at += vec3(0, 0.24 + 0.12 * snaps, -0.14) * run
    result.pitch -= 0.35 * run
    result.open += 0.3 * run * max(0'f32, snaps)
  if w.sulk != 0:
    result = ClawPose(at: vec3(-0.1, -0.4, 0.1), pitch: 0.16, turn: -0.15, open: 0.05)
  if rests:
    result = ClawPose(at: vec3((if i == 1: 0.02'f32 else: 0.1),
        0.1 + 0.012 * wave(now, 1.5, c.id), 0.02),
      pitch: 0.04, turn: (if i == 1: -0.95 else: -0.62), open: 0.1 + 0.05 * wave(now, 0.9, n))
  if rests and i == 1 and c.care < 2.5:
    # it trims a flower
    let share = smoother(c.care / 0.5) * (1 - smoother((c.care - 1.75) / 0.55))
    let snips = if c.care > 0.72 and c.care < 1.6: sin((c.care - 0.72) * 21) else: 0'f32
    blend result, ClawPose(at: vec3(-0.35, 1.05 + 0.07 * snips, -0.22), pitch: -0.42, turn: -2.46,
      open: (if c.care < 0.72: 0.95 else: 0.12)), share
    result.pitch -= 0.7 * bump(share)
  if c.digging < 0.4 and v.dug:
    result = ClawPose(at: vec3(0.25, 0.75, -0.2), pitch: -0.7, turn: result.turn, open: 0.9)
  if w.over > 0.05:
    blend result, ClawPose(at: vec3(0.35, 0.12 + 0.16 * wave(now, 14, n * 2), -0.2),
      pitch: 0.3 * wave(now, 14, n * 2 + Quarter), turn: 0.5,
      open: 0.7 + 0.3 * wave(now, 18.2, n * 2.6)), w.over

proc claws(c: var CrabRig; v: CrabView; w: Whole) =
  let dt = v.dt
  let body = c.place[BodyBone]
  let yawn = w.yawn
  let awake = 1 - yawn
  let grip = within(c.grip.x)
  for i in 0..<2:
    let side = sideOf(i)
    let n = float32(i)
    let rest = handAt(i)
    let pose = c.clawPose(v, w, i)
    let x = c.hands[i].x.follow(pose.at.x, 14, 0.6, dt)
    let y = c.hands[i].y.follow(pose.at.y, 14, 0.5, dt)
    let z = c.hands[i].z.follow(pose.at.z, 14, 0.6, dt)
    let pitch = c.hands[i].pitch.follow(pose.pitch, 14, 0.5, dt)
    let turn = c.hands[i].turn.follow(pose.turn, 13, 0.6, dt)
    let open = c.hands[i].open.follow(pose.open, 18, 0.5, dt)
    let shows = within(w.out1 * 1.6 - 0.15 * n)
    let out1 = smoother(shows)
    let at = rest + vec3(side * (x * awake - 0.02 * yawn),
      y * awake + yawn * (1.3 + 0.02 * wave(v.now, 60, n * 2)), z * awake - 0.52 * yawn)
    let size = mix(0.3, 1, out1) * within(shows * 5)
    c.place[HandBone + i] = body * joint(rest, pitch * awake - 1.25 * yawn,
      side * (turn * awake - 0.3 * yawn), side * 0.25 * yawn, One * size,
      mix(vec3(side * 0.45, 0.42, 0.3), at, out1) - rest)
    if grip > 0.002: takes c, v, i, grip
    let hand = c.place[HandBone + i]
    c.place[JawBone + i] = hand *
      joint(jawAt(i), 0, -side * mix(open * awake + 0.85 * yawn, 0.3, grip), 0)
    c.place[ArmBone + i] = rod(body * shoulderAt(i), hand * (rest + vec3(0, 0, 0.06)),
      w.size * size, body.axes.x)

# -----------------------------------------------------------------------------
# Eyes

proc eyes(c: var CrabRig; v: CrabView; heroes: openArray[CrabHero]; w: Whole) =
  ## Its tears are an effect: `face.w` says how weak it is.
  let dt = v.dt
  let now = v.now
  let sulks = w.sulk != 0
  let (tired, weak) = (c.tired.x, c.weak.x)
  let dazed = v.stunned or (c.turned > 0.08 and c.turned < 1)
  let hauls = c.stands and v.team != Neutral
  let rests = not c.stands
  let hurt = float32(now - c.hurtAt)
  var near: float32 = 9
  var sees = false
  var to = Zero
  for i in 0..<len(heroes):
    if heroes[i].ground and not (hauls and heroes[i].team == v.team):
      let way = flat(heroes[i].at - v.at)
      if length(way) < near:
        near = length(way)
        sees = true
        to = way
  if hauls and hurt > 1.6: sees = false
  let proud = c.turned > 1.05 and c.turned < 2.3
  let turn = if proud: wrapAngle((if v.myTeam == 1: Pi else: 0'f32) - c.yaw.x)
    elif sees: wrapAngle(yawOf(to) - c.yaw.x)
    else: 0'f32
  follow c.gazeX, (if sulks: -0.5 * c.side else: clamp(turn, -1.3, 1.3)), 17, 0.8, dt
  follow c.gazeY, (if sulks: -0.3'f32 elif sees and near < 6: -0.1 elif hauls: 0.02 + 0.2 * tired
    else: 0.12), 15, 1, dt
  if now > c.blinkAt + 0.22: c.blinkAt = now + 1.2 + 4 * c.chance.roll
  let shut = max(bump(float32(now - c.blinkAt) / 0.22),
    within(c.wince.follow((if hurt < 0.16: 0.85'f32 else: 0), 45, 1, dt)))
  let trims = rests and c.care < 1.9
  if trims:
    c.gazeX.v -= 6 * dt
    follow c.gazeY, 0.55, 15, 1, dt
  follow c.lid, (if c.glad.x > 0.35: 0.72'f32 elif trims: 0.3 elif sulks: 0.42
    elif w.yawn > 0.16: 0.95 elif rests: (if sees: 0.24'f32 else: 0.6 + 0.14 * wave(now, 0.7, c.id))
    elif proud: 0.42 elif hauls: 0.18 + 0.3 * w.heave + 0.15 * tired else: 0.16),
    (if rests: 5'f32 else: 15), 0.8, dt
  follow c.brow, mix((if sulks: -0.9'f32 elif dazed: -0.4 elif proud: 0.1
    elif hauls: 0.55 - 1.1 * tired elif c.stands: 0.85 elif sees: 0.25 else: 0), -0.95, weak),
    13, 0.8, dt
  follow c.pupil, (if w.yawn > 0.2: 0.62'f32 elif weak > 0.4: 1.2 else: 0.95), 16, 0.6, dt
  follow c.dizzy, one(dazed), 14, 1, dt
  let aside = sin(c.gazeX.x)
  c.gaze = vec4(aside * 1.1, c.gazeY.x, c.pupil.x, c.dizzy.x)
  c.face = vec4(mix(c.lid.x, 1, shut), c.brow.x, c.flash, weak)
  let body = c.place[BodyBone]
  for i in 0..<2:
    let side = sideOf(i)
    let n = float32(i)
    let out1 = c.stalksOut[i].follow((if w.out1 <= 0.6: 0'f32 elif rests: 0.86 else: 1),
      (if rests: 12'f32 else: 17), (if rests: 0.8'f32 else: 0.4), dt)
    let shows = within(out1) * w.out1
    if shows < 0.01:
      c.place[StalkBone + i] = Nothing
      c.place[EyeBone + i] = Nothing
    else:
      let pitch = c.stalks[i].x.follow(0.95 * w.sulk - 0.4 * w.yawn + 0.1 * one(rests) +
        0.16 * weak - 0.16 * w.heave + 0.02 * wave(now, 2.3, n), 16, 0.24, dt)
      let roll = c.stalks[i].z.follow(-0.13 * w.sulk + 0.05 * wave(now, 1.9, n * 2) +
        (if dazed: 0.45 * wave(now, 7, n) else: 0'f32) - 0.1 * aside * side + 0.1 * weak +
        0.2 * side * c.over * within(c.grip.x), 15, 0.26, dt)
      let size = mix(0.55, 1, shows) * within(shows * 6)
      let stalk = body * joint(stalkAt(i), pitch, 0, side * (roll - 0.02),
        vec3(size, size * mix(0.5, 1.02, out1), size))
      c.place[StalkBone + i] = stalk
      # the eye stays upright on its stalk
      let axes = body.axes.scaled(One * size)
      c.place[EyeBone + i] = Place(axes: axes, at: stalk * eyeAt(i) - axes * eyeAt(i))

# -----------------------------------------------------------------------------
# The rope's end and the ribbon

proc loosens(c: var CrabRig; v: CrabView; w: Whole) =
  ## The end of the rope, in its claws or on the sand.
  let dt = v.dt
  let held = smoother(within(c.grip.x))
  let ahead = heading(c.yaw.x)
  let aside = vec3(ahead.z, 0, -ahead.x)
  let goal = flat(v.at) * (1 / Size) + ahead * 2.15 + aside * 0.42
  if c.first or length(goal.x - c.lies.x.x, goal.z - c.lies.z.x) > 12:
    c.lies = Two(x: swingAt(goal.x), z: swingAt(goal.z))
  elif v.team != Neutral or not c.stands:
    follow c.lies.x, goal.x, 8, 1, dt
    follow c.lies.z, goal.z, 8, 1, dt
  let (hold, along) = c.line(v)
  let lies = vec3(c.lies.x.x, 0.12, c.lies.z.x)
  var at = mix(lies, hold - along * 0.3, held)
  at.y += 0.5 * held * (1 - held)
  c.rope.at = at * Size
  c.rope.pull = clamp(c.pull.x, 0, 1.2)
  c.rope.free = one(v.dug)
  c.rope.on = c.leaving < 0
  if (v.dug and c.digging > 0.05) or w.size < 0.5:
    c.place[EndBone] = Nothing
    c.place[EndBone + 1] = Nothing
  else:
    let off = flat(lies - v.ring * (1 / Size))
    let way = unit(mix(aside, unit(off), within((length(off) - 2) / 2)))
    c.rope.way = -way
    let sway = vec3(c.sway.x.follow(0.1 * wave(v.now, 1.7) - 0.25 * c.vx.x, 7, 0.2, dt), 0,
      c.sway.z.follow(0.1 * wave(v.now, 1.4, 1) - 0.25 * c.vz.x, 7, 0.2, dt))
    var first = mix(lies + way * 0.55 + aside * 0.3, at + sway * 0.8 + ahead * 0.1, held)
    first.y = mix(0.15, max(0.36'f32, at.y - 0.62), held)
    var last = first + mix(way * 0.5 + aside * 0.05, sway * 1.1, held)
    last.y = mix(0.14, max(0.1'f32, first.y - 0.55), held)
    c.place[EndBone] = rod(first, at, 1, c.place[BodyBone].axes.x)
    c.place[EndBone + 1] = rod(first, last, 1, c.place[BodyBone].axes.x)

proc ribbon(c: var CrabRig; v: CrabView; heroes: openArray[CrabHero]; w: Whole) =
  let dt = v.dt
  let now = v.now
  let since = c.turned
  if c.team == Neutral or w.buried > 0.7:
    for i in BandBone..<EndBone: c.place[i] = Nothing
  else:
    let flies = if since < Ribboned: 1 - smoother((since - Ribboned + 0.17) / 0.17) else: 0'f32
    let loose = max(-0.06'f32, c.loose.follow(one(since < 1.15), 34, 0.42, dt))
    let wide = 1 + 0.36 * loose
    let bow = max(0.02'f32, c.bow.follow((if since < 1.2: 0.25'f32 else: 1), 24, 0.34, dt))
    var band = c.place[RockBone] * sizedAt(BandAt, vec3(wide, 1 + 0.15 * loose, wide))
    if flies > 0:
      # it flies over from whoever won it
      let along = smoother(since / 0.34)
      var off = Zero
      for i in 0..<len(heroes):
        if heroes[i].id == c.by: off = flat(heroes[i].at - v.at) * (1 / Size)
      let far = length(off)
      if far > 5: off = off * (5 / far)
      let flying = joint(BandAt, 0.3 * wave(now, 9.9), float32(now * 11),
        0.3 * wave(now, 9.9, Quarter), vec3(1.3, 1, 1.3), flat(v.at) * (1 / Size) +
        off * (1 - along) + vec3(0, mix(0.9, 1.5, along) + 0.6 * bump(since / 0.34), 0))
      band = Place(axes: Axes(x: mix(band.axes.x, flying.axes.x, flies),
        y: mix(band.axes.y, flying.axes.y, flies), z: mix(band.axes.z, flying.axes.z, flies)),
        at: mix(band.at, flying.at, flies))
    c.place[BandBone] = band
    c.place[KnotBone] = band * sizedAt(KnotAt, One * bow)
    # its two ends stream behind
    let behind = heading(c.yaw.x) * (-0.5 - 0.5 * c.work.x) + vec3(0.28, 0, 0.16)
    let whirl = c.spin.v * 0.035
    for i in 0..<2:
      var at = band * KnotAt
      let n = float32(i)
      for k in 0..<4:
        let link = float32(k)
        let yaw = yawOf(behind) + sideOf(i) * (0.34 - 0.05 * link) +
          (0.16 + 0.1 * link) * wave(now, 3.4, n * 1.7 - link * 0.9) - whirl * (link + 1)
        let rise = 0.16 - 0.13 * link + 0.24 * wave(now, 4.7, n * 2.3 - link * 1.2)
        template tail: untyped = c.tails[i][k]
        if c.first: tail = Two(x: swingAt(yaw), z: swingAt(rise))
        let turn = tail.x.follow(toward(tail.x.x, yaw), 13 - 1.6 * link, 0.5, dt)
        let up = tail.z.follow(rise, 13 - 1.4 * link, 0.45, dt)
        let way = heading(turn)
        var next = at + (way * cos(up) + vec3(0, sin(up), 0)) * TailLong
        next.y = max(0.12'f32, next.y)
        let twist = 0.45 * wave(now, 3, n * 2 - link * 0.8)
        var part = rod(at, next, w.size,
          vec3(way.z, 0, -way.x) * cos(twist) + vec3(0, sin(twist), 0))
        # each part of the model hangs below the one before
        part.at += part.axes.y * link
        c.place[TailBone + i * 4 + k] = part
        at = next

# -----------------------------------------------------------------------------
# All of it

proc wakes(c: var CrabRig; v: CrabView; stands: bool) =
  ## It gets up or lies down.
  if stands and v.team == Neutral and not v.moonBack and not c.stands and not c.first:
    c.woke = 0
    c.press.v += 3.4
    let shake = (c.chance.roll - 0.5) * 14
    for i in 0..<Flowers:
      c.bloom[i].x.v += shake
      c.bloom[i].z.v += 7
  else: c.woke += v.dt
  if not stands and c.stands: c.landed = false
  c.stands = stands

proc cares(c: var CrabRig; v: CrabView; busy: bool) =
  ## Its health, and now and then a flower to trim.
  if not v.dug and v.hp > 0.995 and c.worst < 0.6 and c.turned >= Turned:
    c.glad = swingAt(1)
    c.press.v += 2.6
    let shake = (c.chance.roll - 0.5) * 12
    for i in 0..<Flowers: c.bloom[i].z.v += shake
  c.worst = if v.hp > 0.995: 1'f32 else: min(c.worst, v.hp)
  follow c.glad, 0, 1.6, 1, v.dt
  let before = c.care
  c.care += v.dt
  if busy: c.trimsAt = v.now + 7
  elif v.now > c.trimsAt:
    c.trimsAt = v.now + 11 + 7 * c.chance.roll
    c.care = 0
  for snip in [0.8'f32, 1.1, 1.4]:
    if c.care >= snip and before < snip:
      c.bloom[1].x.v += 8
      c.bloom[1].z.v += 5

proc flipGoal(since: float32): float32 =
  ## How far it is turned over, in radians.
  if since < OnBack: Pi * smoother(since / OnBack)
  elif since < Rights: Pi + 0.22 * sin((since - OnBack) * 17) * exp((OnBack - since) * 4)
  else: Pi * (1 + smoother((since - Rights) / 0.27))

proc update*(c: var CrabRig; v: CrabView; heroes: openArray[CrabHero];
    bones: var openArray[Mat4]): bool =
  ## Goes on by `v.dt` and writes `CrabBones` matrices. Returns false when it
  ## has left and is gone.
  let dt = v.dt
  let now = v.now
  let first = c.first
  let dug = v.dug
  if c.leaving >= 0: c.leaving += dt
  if c.leaving >= LeaveTime: return false
  let neutral = v.team == Neutral
  let returns = not dug and v.moonBack
  let hauls = not dug and (not neutral or returns)
  let home = if v.myTeam == 1: Pi else: 0'f32
  c.us = if v.myTeam == 1: -1 else: 1
  if v.team != c.team or first:
    if not (first or neutral or dug): topple c
    c.team = v.team
  c.turned += dt
  let since = c.turned
  let rolls = since < Turned
  if not rolls:
    if c.flip.x > 3: c.flip.x -= Tau
    if c.spin.x > 3: c.spin.x -= Tau
  if dug != c.wasDug:
    if not first:
      c.digging = 0
      if not dug:
        c.yaw = swingAt(yawOf(v.face))
        c.woke = 9
    c.wasDug = dug
  c.digging += dt

  # how fast it goes, and whether it stands
  if first:
    c.vx = swingAt(v.v.x / Size)
    c.vz = swingAt(v.v.z / Size)
  let speeds = vec3(c.vx.follow(v.v.x / Size, 20, 1, dt), 0, c.vz.follow(v.v.z / Size, 20, 1, dt))
  let speed = length(speeds)
  let sulk = one(neutral and not v.awake and c.stands and not returns)
  c.still = if speed > 0.2: 0'f32 else: c.still + dt
  let stands = not dug and (v.awake or hauls or (c.still < 1.15 and c.stands and not first))
  wakes c, v, stands
  let high: float32 = if hauls: 0.88 elif stands: 1 else: 0.22
  if first:
    c.up = swingAt(high)
    c.out1 = swingAt(one(not dug))
    c.sunk = swingAt(one(dug))
  let was = c.up.x
  let up = c.up.follow(high, (if stands: 17'f32 else: 7.5), (if stands: 0.6'f32 else: 1), dt)
  let out1 = within(c.out1.follow(one(not dug or c.digging <= 0.25), (if dug: 11'f32 else: 15), 1,
    dt))
  let buried = smoother(c.sunk.follow(one(dug and c.digging > 0.12), (if dug: 7'f32 else: 11),
    (if dug: 1'f32 else: 0.62), dt))
  if not stands and not dug and was > 0.4 and up <= 0.4 and not c.landed:
    c.landed = true
    c.press.v -= 1.6
    for i in 0..<Flowers: c.bloom[i].x.v += 5
  cares c, v, stands or dug or returns
  let weak = c.weak.follow((if not dug and v.hp < 0.35 and not rolls: within((0.4 - v.hp) / 0.2)
    else: 0'f32), 6, 1, dt)

  # hauling
  let works = hauls and (not rolls or since >= Digs) and (not returns or c.digging > 0.3)
  if returns: c.beat = within((v.moonAge / MoonTime - 0.14) / 0.86) * 3
  else: c.beat += dt / HeaveTime * (if v.going: 1'f32 else: 0.22)
  let phase = fraction(c.beat)
  let sways = sin(c.beat * Pi)
  let tired = c.tired.follow(one(v.going and not rolls and int(c.beat) mod 6 == 5), 7, 1, dt)
  let work = c.work.follow(one(works), (if works: 19'f32 else: 12),
    (if works: 0.45'f32 else: 1), dt)
  let heave = within(work) * (1 - tired) *
    (if phase < 0.35: smoother(phase / 0.35) else: 1 - smoother((phase - 0.35) / 0.65))
  let stuck = one(hauls and not returns and v.room < 0.05)
  let turns = neutral and not stands and not dug and c.grip.x > 0.5 and
    abs(wrapAngle(home - c.yaw.x)) > 0.3
  let grips = turns or (hauls and (not rolls or since >= Takes) and
    (not returns or c.digging > 0.16))
  follow c.grip, one(grips), 26, 1, dt
  follow c.pull, (if works and (not rolls or since >= Snaps): 0.88 + 0.12 * heave - 0.16 * tired
    else: 0'f32), (if works: 38'f32 else: 9), (if works: 0.42'f32 else: 1), dt
  if first:
    c.work = swingAt(one(works))
    c.grip = swingAt(one(hauls))
    c.pull = swingAt(0.9 * one(works))
    c.snapped = true
  if works and not c.snapped and since >= Snaps:
    c.snapped = true
    c.press.v -= 2.4
    c.rockX.v += 5
    c.rope.swing -= 0.5

  # which way it goes: sideways when it runs
  let run = c.run.follow((if neutral: within((speed - 0.6) / 1.6) else: 0'f32), 24, 1, dt)
  let hangs = c.hang.follow(sulk, 11, 1, dt)
  if run > 0.2:
    let aside = sin(home - yawOf(speeds))
    if abs(aside) > 0.35: c.side = signOf(aside)
  var goal = home
  if returns: goal = yawOf(v.at - v.ring)
  elif stands or dug:
    goal = (if run > 0 and speed > 0.6: yawOf(speeds) else: yawOf(v.face)) + c.side * 1.18 * run
    if sulk != 0 and speed < 0.3: goal += 2.6 * smoother(c.still / 1.05)
  if first: c.yaw = swingAt(goal)
  if not dug:
    follow c.yaw, toward(c.yaw.x, goal), (if c.woke < 0.5: 15'f32 elif not stands: 4
      elif rolls: 15 else: 9), 0.9, dt
  let turn = c.yaw.x + c.spin.follow((if rolls: Tau * smoother((since - 0.1) / 0.86) else: 0'f32),
    34, 1, dt) + 0.05 * work * sin(c.beat * Pi + 1)
  let way = heading(turn)
  let ahead = dot(speeds, way)
  let aside = speeds.x * way.z - speeds.z * way.x

  # the body
  let yawn = if not dug and not stands: 0.8 * bump((c.digging - 0.3) / 0.95) else: 0'f32
  let flip = c.flip.follow((if rolls: flipGoal(since) else: 0'f32), 42, 1, dt)
  let over = (1 - cos(flip)) / 2
  let leap = if rolls: 0.75 * bump(since / 0.44) + bump((since - Rights + 0.03) / 0.36) else: 0'f32
  let shakes = yawn * 0.018 * wave(now, 58) + stuck * work * 0.006 * wave(now, 49) +
    weak * 0.055 * wave(now, 5.3, c.id) +
    (if dug: 0.17 * wave(now, 38) * bump(c.digging / 0.9) else: 0'f32)
  let breath = 0.012 * wave(now, (if stands: 3.4'f32 else: 1.5), c.id)
  let tall = max(0.6'f32, 1 + c.press.follow(0, 20, 0.3, dt) + breath)
  let pitch = c.pitch.follow(0.03 * ahead + 0.16 * sulk +
    (1 - over) * work * (0.24 + 0.13 * heave - 0.17 * tired + 0.07 * stuck), 14, 0.45, dt) -
    0.58 * yawn
  let roll = c.roll.follow(-0.035 * aside + 0.05 * work * (1 - tired) * sways, 14, 0.45, dt) +
    run * 0.06 * wave(now, 9.5, c.id) + shakes
  let size = if c.leaving >= 0: 1 - smoother(c.leaving / LeaveTime) else: 1'f32
  let middle = mix(Middle, 0.95, over)
  let standing = -Stands * (1 - up) - 0.16 * hangs + run * 0.025 * wave(now, 19, c.id) +
    0.4 * yawn + 0.42 * bump(c.woke / WakeTime) - 0.05 * heave - 0.05 * weak - 0.14 * over + leap +
    v.at.y / Size
  let at = flat(v.at) * (1 / Size)
  let there = at + way * (0.17 * work * (heave - 0.3) - 0.24 * yawn)
  let level = (1 - over) * (1 - buried)
  let wide = size / sqrt(tall)
  let body = joint(vec3(0, middle, 0), pitch * level, turn, roll * level + flip,
    vec3(wide, tall * size, wide),
    there + vec3(0, mix(standing, 0.075 - RockTop, buried) + (tall - 1) * middle * (1 - over), 0))
  c.place[BodyBone] = body
  c.place[HullBone] = body * sizedAt(HullAt, One * out1)
  let rock = body * joint(RockAt,
    c.rockX.follow(-0.05 * ahead - 0.05 * heave, 19, 0.22, dt) * (1 - buried),
    c.twist.follow(0.04 * aside + 0.05 * work * sways, 12, 0.3, dt),
    c.rockZ.follow(0, 19, 0.22, dt) * (1 - buried))
  c.place[RockBone] = rock
  let blooms = mix(1, 0.5, buried) * mix(1, 0.6, over)
  for i in 0..<Flowers:
    let offset = float32(i) * 1.7 + c.id
    let pace = 15 + 3 * scatter(float32(i + 1))
    let nods = c.bloom[i].x.follow(0.1 * wave(now, 1.3, offset) - 0.1 * ahead - pitch * 0.5, pace,
      0.14, dt)
    let leans = c.bloom[i].z.follow(0.09 * wave(now, 1.1, offset * 2) +
      0.1 * aside - roll * 0.5, pace, 0.14, dt)
    c.place[FlowerBone + i] = rock * joint(FlowersAt[i], nods, 0, leans,
      vec3(blooms, blooms * mix(1, 0.5, buried), blooms))
  if buried > 0.01:
    let heap = mix(0.62, 1, buried) * size
    let flattens = if dug: smoother(c.digging - 0.9) else: 1 - smoother(c.digging / 0.25)
    c.place[SandBone] = Place(axes: turned(c.yaw.x, 0, 0).scaled(
      vec3(heap, within(buried * 1.6) * mix(1, 0.2, flattens) * size, heap)), at: at)
  else: c.place[SandBone] = Nothing

  # and the rest
  let whole = Whole(at: there, sulk: sulk, yawn: yawn, heave: heave, out1: out1, over: over,
    buried: buried, turn: turn, size: size, hauls: hauls)
  c.flash *= exp(-15 * dt)
  eyes c, v, heroes, whole
  if out1 < 0.02:
    for i in ArmBone..<FlowerBone: c.place[i] = Nothing
  else:
    walks c, v, whole, (if hauls and not rolls: 1 + 0.1 * stuck elif stands: 1 else: 0.9'f32)
    claws c, v, whole
  loosens c, v, whole
  ribbon c, v, heroes, whole
  c.state = vec4(buried, (if v.night: 0.75'f32 else: 0.3), 0, 0)
  for i in 0..<CrabBones:
    bones[i] = Place(axes: c.place[i].axes.scaled(One * Size), at: c.place[i].at * Size).matrix
  c.first = false
  result = true
