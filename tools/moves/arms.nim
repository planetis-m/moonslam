## Arms: from the pose's swings to bones, kept off the head, the trunk, the
## ground and each other.
##
## An arm works in the frame of the joint it grows from, mirrored so that both
## sides look like the left one.

import std/math
import ../../rig/[figure, maths, rigging]
import bank, channels, shoulders, state

const
  HeadAhead: float32 = 0.014   # how far ahead a hand's way into something is seen, seconds
  MeetAhead: float32 = 0.02
  FallAhead: float32 = 0.008
  Deep: float32 = 0.76         # the share of a hand that must stay out of the trunk
  ClearMost: float32 = 0.14
  NearestCos: float32 = -0.3
  Stretch: float32 = 0.05
  Curl: float32 = 1.6          # radians a finger bends in a fist

proc mirrored(v: Vec3; side: float32): Vec3 {.inline.} = vec3(v.x * side, v.y, v.z)

proc intoArm(v: Vec3; axes: Axes; side: float32): Vec3 {.inline.} =
  ## A direction in the world, in the arm's frame.
  v.seenFrom(axes).mirrored(side)

proc guess(g: var Guess; now, ahead: float32): float32 =
  ## What `now` will be a moment on, from its speed and braking.
  let speed = if g.known: clamp((now - g.last) / Step, -60, 60) else: 0'f32
  let brake = if speed > 0: min(0'f32, speed - g.pace) / Step else: 0'f32
  let time = if brake < 0: min(ahead, -speed / brake) else: ahead
  g = Guess(known: true, last: now, pace: speed)
  result = now + (speed + 0.5 * brake * time) * time

proc swings*(a: var Arms; b: Body; x: Lane; t: Trunk; breath, puff: float32) =
  ## Takes each arm's part of the pose, with breath and hanging weight added.
  let up = sin(t.breath - 0.75) * breath * (1 + 0.6 * puff)
  for i in 0..<len(b.arms):
    template arm: untyped = a.each[i]
    let first = ArmAt[i]
    let slack = 1 - x[TenseAt + i]
    let free = x[FreeAt + i] * slack
    let k = float32(i)
    let sway = (wave(t.time, 1.13, k * 2) + wave(t.time, 0.71, k)) * 0.022 *
      (0.4 + 0.6 * t.still)
    arm.ahead = softCap(x[HangAt + i * 2], 0.85) * (0.25 * slack + 0.75 * free)
    arm.aside = softCap(x[HangAt + i * 2 + 1], 1) * (0.2 * slack + 0.8 * free) + 0.08 * up
    arm.a = x[first + SwingA] + sway
    arm.b = x[first + SwingB] + sway * 0.8
    arm.bend = softMax(x[first + Bend] + 0.6 * softMax(arm.ahead, 0, 0.12) - 0.05 + 0.05 * up,
      0.05, 0.16)
    arm.twist = x[first + Twist]
    arm.wrist = x[first + Wrist] + x[Tremble] * 0.12 * wave(t.time, 61, k)
    arm.palm = x[first + Palm]
    arm.shrug = x[first + Shrug] + 0.06 * up
    arm.reach = x[first + Reach]
    arm.grip = x[first + Grip]
    let (away, clear) = (AwayAt + i * 3, ClearAt + i * 3)
    arm.away = vec3(x[away], x[away + 1], x[away + 2])
    arm.clear = vec3(x[clear], x[clear + 1], x[clear + 2])

# -----------------------------------------------------------------------------
# Where the arm is

proc pushed(s: var ArmState; arm: Arm; by: Vec3) =
  ## Moves the wrist by `by`, a little less where the arm would grow too long
  ## or too short.
  let long = arm.upper + arm.fore
  let goal = s.way.along * s.far + by
  let far = length(goal)
  let to = goal * (1 / max(far, 1e-6'f32))
  let off = far - s.far
  # a straight arm gives a little before its elbow bends
  let slack = Stretch * long * clamp((s.far / long - 0.86) / 0.1, 0, 1)
  let least = min(s.far, 0.34 * long)
  let most = max(s.far, 0.97 * long)
  s.far = clamp(s.far + off * abs(off) / (abs(off) + slack + 1e-6), least, most)
  s.elbow = elbowBend(arm, s.far)
  s.way.elbow -= (s.way.along + to) * (dot(s.way.elbow, to) / (1.0001 + dot(s.way.along, to)))
  s.way.along = to

proc headClear(s: var ArmState; b: Body; arm: Arm; skull: Vec3) =
  ## How far the arm, its shoulder at the origin, must turn to get past the
  ## head, and about which axis.
  let e = elbowOff(arm, s.elbow)
  let round = (b.halfHead.x + b.halfHead.y + b.halfHead.z) / 3
  let far = length(skull)
  let elbow = (s.way.along * e.along + s.way.elbow * e.across) * arm.upper
  let wrist = s.way.along * s.far
  s.headDeep = -9
  template past(at: Vec3; thick: float32) =
    let p = at
    let size = length(p)
    let r = round + thick
    let least = arccos(min(1'f32, softMax((size * size + far * far - r * r) / (2 * size * far),
      NearestCos, 0.12)))
    s.headDeep = softMax(s.headDeep, least - arccos(clamp(dot(p, skull) / (size * far), -1, 1)),
      0.05)
  past elbow, arm.thickUpper * 1.15
  past (elbow + wrist) * 0.5, arm.thickFore
  past elbow + (wrist - elbow) * (1 + arm.palm / arm.fore), 0.85 * knuckle(arm.hand)
  let axis = cross(skull, s.way.along) * (1 / far) + vec3(0, 0, -0.12)
  let square = dot(axis, axis)
  s.headAxis = axis * (sqrt(square) / (square + 0.0025))

proc reach(s: var ArmState; b: Body; arm: Arm; t: Trunk) =
  ## The arm before the ground has a say: shoulder, direction, wrist.
  proc hung(v: Vec3; ahead, aside: float32): Vec3 {.nimcall.} =
    let (c, n) = (cos(ahead), sin(ahead))
    let (d, m) = (cos(aside), sin(aside))
    let y = v.y * c + v.z * n
    result = vec3(v.x * d - y * m, v.x * m + y * d, v.z * c - v.y * n)
  let way = armWay(s.a, s.b, s.twist)
  s.way = ArmWay(along: hung(way.along, s.ahead, s.aside), elbow: hung(way.elbow, s.ahead, s.aside))
  s.elbow = if s.bend > 1.7: 1.7 + 0.85 * (1 - exp((1.7 - s.bend) / 0.85)) else: s.bend
  s.far = elbowOff(arm, s.elbow).far
  s.rise = shoulderRise(s.way.along.y) + s.shrug
  s.swing = shoulderReach(s.way.along.z, s.far / (arm.upper + arm.fore)) + s.reach
  let breadth = vec3(t.wide, t.tall, t.wide)
  s.shoulder = times(shoulderAt(arm, s.rise, s.swing), breadth)
  let on = t.joints[arm.on]
  s.headDeep = -9
  if b.halfHead.x > 0.05:
    headClear s, b, arm, (t.joints[Head] * b.skull - on.at).intoArm(on.axes, arm.side) - s.shoulder
  let turn = aboutVector(s.away)
  s.way = ArmWay(along: turn * s.way.along, elbow: turn * s.way.elbow)
  if dot(s.clear, s.clear) > 1e-12: pushed s, arm, s.clear
  let e = elbowOff(arm, s.elbow)
  let elbow = (s.way.along * e.along + s.way.elbow * e.across) * arm.upper
  let wrist = s.way.along * s.far
  s.palmAt = s.shoulder + elbow + (wrist - elbow) * (1 + arm.palm / arm.fore)
  s.height = (on * (s.shoulder + wrist).mirrored(arm.side)).y + t.root.y

proc bodyClear(s: var ArmState; b: Body; arm: Arm; t: Trunk) =
  ## How deep the hand is in the trunk, and which way out is.
  let on = t.joints[arm.on]
  # where it would be without what already keeps it clear
  let at = on * (s.palmAt - s.clear).mirrored(arm.side)
  let hand = knuckle(arm.hand)
  s.bodyDeep = -9
  var way = Zero
  var inside: float32 = 0
  template past(part: Bone; middle, half: Vec3) =
    let j = t.joints[part]
    let size = times(half, vec3(t.wide, t.tall, t.wide))
    let p = (at - j * middle).seenFrom(j.axes)
    let to = vec3(p.x / size.x, p.y / size.y, p.z / size.z)
    let out1 = vec3(to.x / size.x, to.y / size.y, to.z / size.z)
    let far = length(to) + 1e-6
    let slope = length(out1) + 1e-6
    let deep = Deep * hand - far * (far - 1) / slope
    s.bodyDeep = softMax(s.bodyDeep, deep, 0.1 * hand)
    inside = max(inside, 1 - far)
    way += j.axes * out1 * (exp(min(0'f32, deep) / (0.3 * hand)) *
      (1 + max(0'f32, deep) / hand) / slope)
  let belly = b.joint(Chest, Waist) * 0.5
  past Hips, Zero, b.halfHips
  past Waist, belly, b.halfBelly
  past Chest, vec3(0, b.joint(Neck, Chest).y * 0.42, 0), b.halfRibs
  s.bodyWay = unit(unit(way.intoArm(on.axes, arm.side)) + vec3(0.4, 0, 0.9) * inside)

proc lower(s: var ArmState; arm: Arm; press, meet: float32; t: Trunk) =
  ## Lifts the hand off the ground and away from the other one, then says where
  ## the elbow, the forearm and the hand end up.
  if abs(press) + abs(meet) > 1e-6:
    pushed s, arm, Upright.y.intoArm(t.joints[arm.on].axes, arm.side) * press + vec3(meet, 0, 0)
  let e = elbowOff(arm, s.elbow)
  s.upperWay = s.way.along * e.along + s.way.elbow * e.across
  s.foreWay = (s.way.along * s.far - s.upperWay * arm.upper) * (1 / arm.fore)
  let thumb = cross(s.way.along, s.way.elbow)
  s.handWay = s.foreWay * cos(s.wrist) - cross(thumb, s.foreWay) * sin(s.wrist)

# -----------------------------------------------------------------------------
# A step

proc put(x: var Lane; first: int; v: Vec3) {.inline.} =
  x[first] = v.x
  x[first + 1] = v.y
  x[first + 2] = v.z

proc flatTurn(hand, up: Vec3; slope: float32): Vec3 =
  ## The turn that lays a hand near the ground flat, as a vector.
  let much = softMax(-dot(hand, up) - slope, 0, 0.08)
  let to = unit(hand + up * (much * (1 - 0.6 * up.z)) + vec3(0, 0, 0.6 * much))
  let axis = cross(hand, to)
  let size = length(axis)
  result = axis * (if size > 1e-6: arctan2(size, dot(hand, to)) / size else: 1'f32)

proc touches*(a: var Arms; b: Body; s: var Springs; t: Trunk) =
  ## Sets the goals that keep hands out of the ground, the head, the trunk and
  ## each other.
  for i in 0..<len(b.arms):
    template arm: untyped = a.each[i]
    reach arm, b, b.arms[i], t
    let fall = if arm.known: clamp((arm.height - arm.wasHigh) / Step, -90, 90) else: 0'f32
    arm.wasHigh = arm.height
    arm.known = true
    s.goal[PressAt + i] = softMax(handDrop(knuckle(b.arms[i].hand), b.arms[i].palm, 0) -
      arm.height - fall * FallAhead, 0, 0.15 * knuckle(b.arms[i].hand))
    let high = arm.height + fall * 1.5 * FallAhead + s.x1[PressAt + i]
    let up = Upright.y.intoArm(t.joints[b.arms[i].on].axes, b.arms[i].side)
    let deepHead = arm.toHead.guess(arm.headDeep, HeadAhead)
    put s.goal, AwayAt + i * 3, arm.headAxis * min(1.5'f32, softMax(deepHead, 0, 0.05))
    bodyClear arm, b, b.arms[i], t
    let deepBody = arm.toBody.guess(arm.bodyDeep, HeadAhead)
    put s.goal, ClearAt + i * 3, arm.bodyWay * softMax(deepBody, 0, ClearMost * b.arms[i].hand)
    # the palm's place counts without the ground's push
    let palm = arm.palmAt
    lower arm, b.arms[i], s.x1[PressAt + i], s.x1[MeetAt + i div 2], t
    put s.goal, LieAt + i * 3,
      flatTurn(arm.handWay, up, clamp(handSlope(b.arms[i].hand, b.arms[i].palm, high), -0.1, 1.6))
    let at = t.joints[b.arms[i].on] * palm.mirrored(b.arms[i].side)
    arm.fast = if t.known: (at - arm.at) * (1 / Step) else: Zero
    arm.at = at
  for i in 0..<len(b.arms) div 2:
    let (l, r) = (a.each[i * 2].palmAt, a.each[i * 2 + 1].palmAt)
    let size = 0.86 * (b.arms[i * 2].hand + b.arms[i * 2 + 1].hand)
    let gap = vec3(0, l.y - r.y, l.z - r.z)
    let apart = l.x + r.x
    let speed = if a.pairs[i].known: (gap - a.gap[i]) * (1 / Step) else: Zero
    a.gap[i] = gap
    # how far they pass by each other
    let time = clamp(-dot(gap, speed) / (dot(speed, speed) + 1e-6), 0, MeetAhead)
    let miss = gap + speed * time
    let far = dot(miss, miss) / (size * size)
    let deep = a.pairs[i].guess(-apart, MeetAhead)
    s.goal[MeetAt + i] = 0.5 * softMin(softMax((1 - far) * (1 + 0.5 * min(far, 2)) * size + deep,
      0, 0.03), 1.2 * size, 0.1 * size) * smooth(1 + apart / (0.6 * size))

# -----------------------------------------------------------------------------
# Bones

proc boneAxes(arm: Arm; trunk: Axes; way, side: Vec3): Axes =
  ## Turns a bone so that its rest direction lies along `way`, given as a left
  ## arm's.
  let along = way.mirrored(arm.side)
  let second = side.mirrored(arm.side)
  let third = cross(along, second)
  # the rest direction and the one square to it make up x and y
  let x = arm.rest.x * arm.side
  let y = arm.rest.y
  result = trunk * Axes(x: along * x - second * (y * arm.side), y: along * y + second * arm.rest.x,
    z: third * arm.side)

proc finger(hand: Joint; at: Vec3; curl, spread: float32): Joint =
  Joint(at: hand.at + hand.axes * at, size: hand.size,
    axes: hand.axes * (aboutAxis(Upright.y, spread) * aboutAxis(Upright.z, curl)))

proc bones*(a: var Arms; b: Body; i: int; x: Lane; t: Trunk; into: var Joints) =
  ## Writes the arm's six bones.
  template s: untyped = a.each[i]
  template arm: untyped = b.arms[i]
  reach s, b, arm, t
  lower s, arm, x[PressAt + i], x[MeetAt + i div 2], t
  let on = t.joints[arm.on]
  let trunk = Place(axes: on.axes, at: into[arm.on].at)
  let side = arm.side
  let first = arm.first
  let flat = aboutVector(vec3(x[LieAt + i * 3], x[LieAt + i * 3 + 1], x[LieAt + i * 3 + 2]))
  let elbow = s.shoulder + s.upperWay * arm.upper
  let wrist = s.shoulder + s.way.along * s.far
  let thumb = cross(s.way.along, s.way.elbow)
  let hand = flat * s.handWay
  let thumb1 = flat * thumb
  let one1 = vec3(1, 1, 1)
  into[first] = Joint(at: trunk * times(arm.collar, vec3(t.wide, t.tall, t.wide)).mirrored(side),
    axes: trunk.axes *
      (aboutAxis(Upright.y, -side * s.swing) * aboutAxis(Upright.z, side * s.rise)), size: one1)
  into[first + 1] = Joint(at: trunk * s.shoulder.mirrored(side), size: one1,
    axes: arm.boneAxes(trunk.axes, s.upperWay, thumb))
  into[first + 2] = Joint(at: trunk * elbow.mirrored(side), size: one1,
    axes: arm.boneAxes(trunk.axes, s.foreWay, thumb))
  let hand1 = Joint(at: trunk * wrist.mirrored(side), size: one1,
    axes: arm.boneAxes(trunk.axes, hand,
      thumb1 * cos(s.palm) + cross(hand, thumb1) * sin(s.palm)))
  let along = arm.rest.mirrored(side) * arm.palm
  let curl = -side * clamp(s.grip, -0.2, 1.15)
  into[first + 3] = hand1
  into[first + 4] = finger(hand1, along, curl * Curl, 0)
  into[first + 5] = finger(hand1, along * 0.55 + vec3(0, 0, arm.hand * 0.75),
    curl * Curl * 0.45, curl * 0.75)
