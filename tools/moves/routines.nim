## Turns scripts into goals for one body: places for hands become swings of the
## arms, kept clear of the head, the trunk and the ground.

import std/math
import ../../rig/[figure, maths, moves]
import channels, script, shoulders

type
  Beat* = object
    whenHit*, whenEnd*, when0*: float32  ## the time: hit * a + end * b + c
    says*: array[Posed, Say]
    goal*: Pose
    feel*: array[Posed, Feel]
    lifted*: int                         ## a bit for each foot off the ground

  Routine* = object
    act*: Move
    beats*: seq[Beat]
    repeats*: int
    turns*, lands*, flips*: bool
    length*, hit*: float32
    big*: array[4, float32]    ## how much each hand grows as it strikes

const
  LowestSlope: float32 = 0.45
  FullBend: float32 = 2.65
  BendShare: float32 = 0.2
  UsualLegs: float32 = 0.65
  TrailingPalm: float32 = -1.3  # radians
  # how much of the first pair's motion a second pair takes over
  Echoes: array[ArmParts, float32] = [0.5'f32, 0.5, 0.45, 0.4, 0.6, 0.5, 0.4, 0.5, 1]

func mirrorOf(channel: int): int =
  ## The same channel on the other side.
  if channel >= ArmL and channel < Squash:
    result = if channel < ArmR: channel + ArmParts else: channel - ArmParts
  elif channel >= Arm2 and channel < Posed:
    result = if channel < Arm2 + ArmParts: channel + ArmParts else: channel - ArmParts
  elif channel >= LegAt and channel < Arm2:
    result = if ((channel - LegAt) div 4).isLeft: channel + 4 else: channel - 4
  else:
    result = channel

func flipsSign(channel: int): bool =
  channel in [HipSide, HipTurn, HipTilt, ChestTurn, ChestTilt, HeadTurn, HeadTilt, Spin]

# -----------------------------------------------------------------------------
# Where a hand goes

proc trunkAxes(arm: Arm; p: Pose; side: float32): Axes =
  if arm.on == Chest:
    result = turned(p[ChestTurn] * side, p[ChestLean], p[ChestTilt] * side)
  else:
    result = turned((p[ChestTurn] + p[HipTurn]) / 2 * side, (p[ChestLean] + p[HipLean]) / 2,
      (p[ChestTilt] + p[HipTilt]) / 2 * side)

proc shoulderHeight(b: Body; arm: Arm; p: Pose): float32 =
  let tall = 1 + p[Squash]
  let low = p[HipLean]
  let high = p[ChestLean]
  let mid = (low + high) / 2
  result = b.high * (1 + 0.35 * p[Squash]) + p[HipUp] - 0.04 +
    tall * b.joint(Waist, Hips).y * cos(low)
  if arm.on == Chest:
    result += tall * (b.joint(Chest, Waist).y * cos(mid) + arm.joint.y * cos(high))
  else: result += tall * arm.joint.y * cos(mid)

proc swingsTo(arm: Arm; axes: Axes; s: Spot; height: float32): Vec3 =
  ## Swing, swing and bend that bring the wrist to the spot.
  let long = arm.upper + arm.fore
  let x = if s.mid: s.x * long else: arm.joint.x + s.x * long
  let goal = vec3(x, height * long, s.z * long).seenFrom(axes) + vec3(0, arm.joint.y, arm.joint.z)
  var (rise, reach) = (0'f32, 0'f32)
  result = Zero
  for round in 0..<4:
    let way = goal - shoulderAt(arm, rise, reach)
    let far = length(way)
    let near = clamp(far, long * 0.3, long * 0.985)
    let (a, b) = armSwings(way)
    result = vec3(a, b, elbowBend(arm, near))
    let along = unit(way)
    rise = shoulderRise(along.y)
    reach = shoulderReach(along.z, near / long)

func poseForBite(b: Body; p, before: Pose; lands: bool): Pose =
  ## The pose a blow ends in: a little past what the beat asks.
  result = p
  for e in [HipUp, HipLean, ChestTurn, ChestLean, ChestTilt, Squash]:
    result[e] += 0.12 * (p[e] - before[e])
  if lands: result[HipUp] = crouch(b) + 0.06 - b.high * (1 + 0.35 * result[Squash])

proc foreWay(arm: Arm; way: ArmWay; bend: float32): Vec3 =
  ## Which way the forearm points.
  let e = elbowOff(arm, bend)
  result = (way.along * e.far - (way.along * e.along + way.elbow * e.across) * arm.upper) *
    (1 / arm.fore)

proc flatHand(arm: Arm; axes: Axes; swing: Vec3; twist, wrist: float32): (float32, float32) =
  ## The wrist bend that lays the hand flat, and the slope it ends with.
  let way = armWay(swing.x, swing.y, twist)
  let fore = foreWay(arm, way, swing.z)
  let palm = cross(cross(way.along, way.elbow), fore)
  let up = vec3(axes.x.y, axes.y.y, axes.z.y)
  let (v, y) = (dot(fore, up), dot(palm, up))
  let now = y * sin(wrist) - v * cos(wrist)
  let slope = clamp(now, 0, LowestSlope)
  if slope == now:
    result = (wrist, now)
  else:
    let turn = arccos(clamp(-slope / length(v, y), -1, 1))
    let from1 = arctan2(y, v)
    let first = wrapAngle(turn - from1)
    let second = wrapAngle(-turn - from1)
    result = (clamp((if abs(first) < abs(second): first else: second), -1.35, 1.35), slope)

# -----------------------------------------------------------------------------
# Keeping the arm out of the head and the trunk

type
  Dodge = object
    ## What the search for a clear arm looks at.
    arm: Arm
    skull, headHalf, ribs, belly: Vec3
    noHead: bool
    headAxes: Axes     # seen from the chest
    ribsAt, bellyAt: float32
    twist, wrist, hand, palm: float32

proc over(v, half: Vec3): Vec3 = vec3(v.x / half.x, v.y / half.y, v.z / half.z)

proc depthIn(v, half: Vec3; thick: float32): float32 =
  ## How deep a ball is in an egg around the origin, roughly.
  let to = v.over(half)
  let far = length(to)
  result = thick - far * (far - 1) / max(1e-9'f32, length(to.over(half)))

proc depth(d: Dodge; point: int; swing: Vec3; aside: float32): tuple[deep, above: float32] =
  ## How deep a point of the arm is inside the head, or the hand in the trunk,
  ## and how high over the skull's middle it is.
  let e = elbowOff(d.arm, swing.z)
  let way = armWay(swing.x, swing.y, d.twist)
  let shoulder = shoulderAt(d.arm, shoulderRise(way.along.y),
    shoulderReach(way.along.z, e.far / (d.arm.upper + d.arm.fore)))
  let fore = foreWay(d.arm, way, swing.z)
  var at = shoulder + (way.along * e.along + way.elbow * e.across) * d.arm.upper
  var thick = d.arm.thickFore
  case point
  of 0: thick = d.arm.thickUpper * 1.1
  of 1: at = at + fore * (d.arm.fore * 0.35)
  of 2: at = at + fore * (d.arm.fore * 0.7)
  else:
    let palm = cross(cross(way.along, way.elbow), fore)
    thick = d.hand * 0.85
    at = at + fore * d.arm.fore + (fore * cos(d.wrist) - palm * sin(d.wrist)) * d.palm
  var p = (at - d.skull + vec3(aside, 0, 0)).seenFrom(d.headAxes)
  let half = d.headHalf
  result = (deep: -9'f32, above: p.y / half.y)
  if p.y > 0:
    # over the head only its back counts
    p.z = p.z * max(0'f32, 1 - p.y / (0.6 * half.y))
    p.y = 0
  p.z = max(0'f32, p.z)
  if not d.noHead: result.deep = depthIn(p, half, thick + 0.02)
  if point == 3:
    let hand = 0.8 * d.hand
    result.deep = max(result.deep, depthIn(at - vec3(0, d.ribsAt, 0), d.ribs, hand))
    result.deep = max(result.deep, depthIn(at - vec3(0, d.bellyAt, 0), d.belly, hand))

proc worst(d: Dodge; swing: Vec3): float32 =
  result = d.depth(0, swing, 0).deep
  for i in 1..<4: result = max(result, d.depth(i, swing, 0).deep)

proc swungClear(d: Dodge; way, axis: Vec3; bend: float32): Vec3 =
  ## Swings the arm round until it is clear, or as clear as it gets.
  proc at(way, axis: Vec3; angle, bend: float32): Vec3 {.nimcall.} =
    let (a, b) = armSwings(aboutAxis(axis, angle) * way)
    result = vec3(a, b, bend)
  const Clear: float32 = 0.002
  var best: float32 = 0
  var least = d.worst(at(way, axis, 0, bend))
  for step in 1..51:
    let angle = float32(step) * 0.05
    let deep = d.worst(at(way, axis, angle, bend))
    if deep < least:
      least = deep
      best = angle
      if deep < Clear:
        var low = angle - 0.05
        for k in 0..<6:
          let mid = (low + best) / 2
          if d.worst(at(way, axis, mid, bend)) < Clear: best = mid
          else: low = mid
        break
  result = at(way, axis, best, bend)

proc nudged(swing, way, across, over: Vec3; e, t, bend: float32): Vec3 =
  let (a, b) = armSwings(way + across * e + over * t)
  result = vec3(a, b, max(0.05'f32, swing.z + bend))

proc clearSwings(b: Body; arm: Arm; p: Pose; side: float32; wanted: Vec3;
    twist, wrist, hand, palm: float32): Vec3 =
  let (turn, lean, tilt) = (p[ChestTurn] * side, p[ChestLean], p[ChestTilt] * side)
  let headTurn = p[HeadTurn] * side
  let headLean = p[HeadNod] + 0.3 * lean
  let headTilt = p[HeadTilt] * side + 0.3 * tilt
  let chest = turned(turn, lean, tilt)
  let neck = turned(turn + 0.4 * (headTurn - turn), (lean + headLean) / 2, (tilt + headTilt) / 2)
  let head = turned(headTurn, headLean, headTilt)
  let throat = b.joint(Neck, Chest)
  let d = Dodge(arm: arm,
    skull: (neck * b.joint(Head, Neck) + head * b.skull).seenFrom(chest) + throat,
    headHalf: b.halfHead, ribs: b.halfRibs, belly: b.halfBelly, noHead: b.halfHead.x < 0.05,
    headAxes: Axes(x: head.x.seenFrom(chest), y: head.y.seenFrom(chest), z: head.z.seenFrom(chest)),
    ribsAt: throat.y * 0.42, bellyAt: b.joint(Waist, Chest).y / 2, twist: twist, wrist: wrist,
    hand: hand, palm: palm)

  let start = armWay(wanted.x, wanted.y, 0).along
  result = wanted
  if not d.noHead and d.depth(3, wanted, 0).above > 0 and d.worst(wanted) > 0.002:
    result = d.swungClear(start, vec3(0, 0, -1), wanted.z)
  else:
    for round in 0..<60:
      var deepest = -1
      var deep: float32 = 0.002
      for n in 0..<4:
        let r = d.depth(n, result, 0).deep
        if r > deep:
          deep = r
          deepest = n
      if deepest < 0: break
      # down the slope of the depth
      let way = armWay(result.x, result.y, 0).along
      let across = unit(cross(way, if abs(way.y) < 0.8: Upright.y else: Upright.z))
      let over = cross(way, across)
      const Small: float32 = 3e-3
      let aside = 0.3 * b.halfHead.x
      let r = d.depth(deepest, result, aside).deep
      let slope = vec3(
        d.depth(deepest, nudged(result, way, across, over, Small, 0, 0), aside).deep - r,
        d.depth(deepest, nudged(result, way, across, over, 0, Small, 0), aside).deep - r,
        (d.depth(deepest, nudged(result, way, across, over, 0, 0, Small), aside).deep - r) *
          BendShare) * (1 / Small)
      let square = max(1e-9'f32, dot(slope, slope))
      let by = -min(deep / square, 0.2 / sqrt(square))
      result = nudged(result, way, across, over, by * slope.x, by * slope.y,
        by * slope.z * BendShare)
    if result.z > FullBend:
      result = d.swungClear(start, vec3(0, (if start.z < 0: -1'f32 else: 1), 0), wanted.z)

# -----------------------------------------------------------------------------
# Whole moves

type
  Compiling = object
    ## A move while its beats are worked out. Hands and channels are the
    ## script's: `put` and `asked` see to the mirroring.
    move: Routine
    mirrored: bool
    rest: Pose                 # how the body stands
    now: Pose                  # the pose at the beat

func there(c: Compiling; channel: int): int {.inline.} =
  if c.mirrored: mirrorOf(channel) else: channel

proc put(c: var Compiling; beat, channel: int; x: float32) =
  let to = c.there(channel)
  c.now[channel] = x
  c.move.beats[beat].says[to] = Goal
  c.move.beats[beat].goal[to] = if c.mirrored and flipsSign(to): -x else: x

func asked(c: Compiling; beat, channel: int): Say = c.move.beats[beat].says[c.there(channel)]

proc putHand(c: var Compiling; s: Script; i, hand: int; body: Body; before: Pose) =
  ## Works out how the arm goes where the beat wants the hand.
  let first = ArmAt[hand]
  let other = hand xor 1
  let arm = body.arms[if c.mirrored: other else: hand]
  let long = arm.upper + arm.fore
  let side = sideOf(hand)
  var spot = s.beats[i].hands[hand]
  let twin = s.beats[i].hands[other]
  let twinHand = body.arms[if c.mirrored: hand else: other].hand
  let apart = 0.86 * (arm.hand + twinHand) / long
  if twin.given and spot.mid and twin.mid and
      length(spot.y - twin.y, spot.z - twin.z) < apart * 0.7 and spot.x + twin.x < apart:
    spot.x += (apart - spot.x - twin.x) / 2
  let pose = if s.beats[i].feels[first] == Bite: poseForBite(body, c.now, before, s.lands)
    else: c.now
  let hand1 = arm.hand
  let palm = arm.palm
  let height = shoulderHeight(body, arm, pose)
  let axes = trunkAxes(arm, pose, side)
  func said(b: ScriptBeat; channel: int): float32 {.nimcall.} =
    if b.says[channel] == Goal: b.goal[channel] else: 0'f32
  let twist = s.beats[i].said(first + Twist)
  var swing = swingsTo(arm, axes, spot, spot.y)
  if spot.y < 0 and spot.y < (handDrop(hand1, palm, LowestSlope) - height) / long:
    # it would go through the ground: lay it flat on it
    var slope = LowestSlope
    var wrist: float32 = 0
    let asks = s.beats[i].said(first + Wrist)
    for round in 0..<4:
      swing = swingsTo(arm, axes, spot, (handDrop(hand1, palm, slope) - height) / long)
      (wrist, slope) = flatHand(arm, axes, swing, twist, asks)
    put c, i, first + Wrist, wrist
  elif hand < 2:
    swing = clearSwings(body, arm, c.now, side, swing, twist, c.now[first + Wrist], hand1, palm)
  put c, i, first + SwingA, swing.x
  put c, i, first + SwingB, swing.y
  put c, i, first + Bend, swing.z
  if c.asked(i, first + Twist) == Nothing: put c, i, first + Twist, 0
  if c.asked(i, first + Palm) == Nothing:
    # a hand that trails turns its palm down, or its fingers would curl up
    put c, i, first + Palm, mix(c.rest[first + Palm], TrailingPalm, smooth(-spot.z / 0.4))

proc echoArm(c: var Compiling; s: Script; i, hand: int) =
  ## A second pair of arms does a little of what the first does.
  for part in 0..<ArmParts:
    let mine = ArmAt[hand] + part
    let first = ArmAt[hand - 2] + part
    let says = c.asked(i, first)
    if not s.beats[i].hands[hand].given and says != Nothing and c.asked(i, mine) == Nothing:
      if says == Leave:
        c.move.beats[i].says[c.there(mine)] = Leave
      else:
        let x = c.move.beats[i].goal[c.there(first)]
        put c, i, mine, c.rest[mine] + Echoes[part] * (x - c.rest[first])
      c.move.beats[i].feel[c.there(mine)] = c.move.beats[i].feel[c.there(first)]

proc compile*(s: Script; act: Move; body: Body; mirrored: bool; ease: Pose): Routine =
  ## Goals for every beat. `ease` is how the body stands, which a beat's
  ## unmentioned parts keep to.
  var c = Compiling(mirrored: mirrored, move: Routine(act: act, repeats: s.repeats,
    turns: s.turns, lands: s.lands, length: s.length, hit: s.hit))
  for hand in 0..<4: c.move.big[if mirrored: hand xor 1 else: hand] = s.big[hand]
  let size = body.legLength / UsualLegs
  for e in 0..<Posed:
    c.rest[c.there(e)] = if mirrored and flipsSign(e): -ease[e] else: ease[e]
  c.now = c.rest
  for i in 0..<len(s.beats):
    let beat = s.beats[i]
    let before = c.now
    add c.move.beats, Beat(whenHit: beat.whenHit, whenEnd: beat.whenEnd, when0: beat.when0,
      lifted: (if mirrored: ((beat.lifted and 5) shl 1) or ((beat.lifted and 10) shr 1)
        else: beat.lifted))
    if beat.home: c.now = c.rest
    for e in 0..<Posed:
      c.move.beats[i].feel[c.there(e)] = beat.feels[e]
      if beat.says[e] == Leave or (beat.home and beat.says[e] == Nothing):
        c.move.beats[i].says[c.there(e)] = Leave
    for e in 0..<Posed:
      if beat.says[e] == Goal:
        var x = beat.goal[e]
        if e in [HipSide, HipUp, HipAhead]: x *= size
        elif e == Drop: x *= body.skeleton.rest[Hips].y / 0.83
        elif e == Flip: c.move.flips = true
        put c, i, e, x
    for hand in 0..<len(body.arms):
      if beat.hands[hand].given: putHand c, s, i, hand, body, before
    for hand in 2..<len(body.arms): echoArm c, s, i, hand
  result = c.move
