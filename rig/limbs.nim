## Puts hands and feet on given points: two bones reach, the middle joint
## bends a given way, and nothing snaps when a grip is taken or let go.

import std/math
import figure, maths, performer, pose, rigging

type
  Grip = object
    last, since, from1: Seconds
    turn, sum, miss: float32
    way, all, lack: Quat

  Limbs* = object
    grips: array[24, Grip]   # four hands and two feet, for each kind of grip

const
  Fades: float32 = 0.4

proc initLimbs*(): Limbs =
  result = default(Limbs)
  for i in 0..<24:
    result.grips[i] = Grip(last: LongAgo, since: LongAgo, from1: LongAgo, way: QuatIdentity,
      all: QuatIdentity, lack: QuatIdentity)

func fades(t: float32): float32 = (1 + 26 * t) * exp(-26 * t)

func isNew(g: Grip; now: Seconds): bool = now < g.last or now - g.last >= 0.1

proc short(q: Quat): Quat =
  if q.w < 0: -q else: q

proc turnEnd(p: var Performer; g: var Grip; bone: Bone; at: Vec3; goal: Axes; held: Quat;
    share: float32) =
  let way = short(quatOf(goal) * held.inverse)
  var turn = shortened(way, share)
  if g.isNew(p.t):
    g.from1 = LongAgo
  elif dot(way, g.way) < 0:
    # now the other way round is shorter: goes over to it bit by bit
    g.lack = short(g.all * turn.inverse)
    g.from1 = p.t
  if p.since(g.from1) < Fades: turn = shortened(g.lack, fades(p.since(g.from1))) * turn
  g.way = way
  g.all = turn
  g.last = p.t
  put p.rig, bone, Place(axes: axesOf(turn * held), at: at)

proc point*(p: var Performer; bone, next: Bone; at: Vec3) =
  ## Turns the bone so that `next`, further out, lies toward `at`.
  let now = p.rig.place(bone)
  aim p.rig, bone, at, unit((p.rig.at(next) - now.at).seenFrom(now.axes))

proc reach(p: var Performer; g: var Grip; first: Bone; goal, bend: Vec3; share, longest: float32):
    (Vec3, Quat) =
  ## Bends the two bones from `first`; returns where the end is and how it was
  ## turned.
  let root = p.rig.at(first)
  let mid = p.rig.at(first + 1)
  let old = p.rig.at(first + 2)
  let held = quatOf(p.rig.place(first + 2).axes)
  let (upper, lower) = (length(mid - root), length(old - mid))
  let side0 = (mid - root).across(unit(old - root))
  let to = old + (goal - old) * share - root
  let far = max(1e-6'f32, length(to))
  let most = mix(1, 0.985, share) * (upper + lower)
  let stretch = clamp(far / most, 1, longest)
  let r = clamp(far, abs(upper - lower) + 0.2 * share * min(upper, lower), most * stretch)
  let (a, b) = (upper * stretch, lower * stretch)
  let way = to * (1 / far)
  let bent = unit(bend.across(way))
  var side = side0.across(way)
  side = if dot(side, side) > 1e-8: unit(side) else: bent
  # the middle joint turns round the line to the goal; a leap in that fades out
  let much = 1 - (1 - share) * min(1'f32, length(side0) / (0.1 * upper))
  let turn = arctan2(dot(cross(side, bent), way), dot(side, bent))
  if g.isNew(p.t):
    g.since = LongAgo
  elif abs(turn - g.turn) > Pi:
    g.miss = wrapAngle(g.sum - turn * much)
    g.since = p.t
  g.turn = turn
  g.sum = turn * much
  if p.since(g.since) < Fades: g.sum += g.miss * fades(p.since(g.since))
  side = aboutAxis(way, g.sum) * side
  let along = clamp((a * a + r * r - b * b) / (2 * a * r), -1, 1)
  let tip = root + way * r
  let knee = root + way * (along * a) + side * (sqrt(1 - along * along) * a)
  point p, first, first + 1, knee
  if stretch > 1:
    stretch p.rig, first, vec3(1, stretch, 1)
    put p.rig, first + 1, Place(axes: p.rig.place(first + 1).axes, at: knee)
  point p, first + 1, first + 2, tip
  if stretch > 1: stretch p.rig, first + 1, vec3(1, stretch, 1)
  result = (tip, held)

proc grip*(p: var Performer; l: var Limbs; arm: int; at, fingers, off: Vec3; share: float32;
    kind = 0; elbow = Zero) =
  ## Lays the palm on `at`, the fingers along `fingers` and the back of the
  ## hand toward `off`. The elbow points along `elbow`; without it, out and
  ## down. Arms are left, right, second left, second right.
  if share >= 0.001:
    let side = sideOf(arm)
    let shape = p.puppet.model.body.arms[arm]
    let slot = arm + kind * 6
    let goal = at - fingers * (shape.palm * p.actor.size) + off * (shape.hand * 0.55 * p.actor.size)
    let bend = if dot(elbow, elbow) > 0: elbow
      else: p.rig.place(Chest).axes.x * side - vec3(0, 0.55, 0)
    let (tip, held) = p.reach(l.grips[slot], shape.first + 1, goal, bend, share, 1)
    let axes = Axes(x: fingers, y: -off, z: cross(fingers, off) * side)
    # the hand's rest axes, the other way round
    let rest = Axes(x: vec3(shape.rest.x, shape.rest.y, 0) * side,
      y: vec3(shape.rest.y, -shape.rest.x, 0), z: Upright.z)
    turnEnd p, l.grips[slot], shape.first + 3, tip, axes * rest, held, share

proc step*(p: var Performer; l: var Limbs; leg: int; at, toes, up, knee: Vec3; share: float32;
    kind = 0) =
  ## Puts the ankle on `at`. `toes` and `up` turn the foot, the knee points
  ## along `knee`.
  if share >= 0.001:
    let slot = 4 + leg + kind * 6
    let first = LegBones[leg]
    let (tip, held) = p.reach(l.grips[slot], first, at, knee, share, 1.25)
    let side = unit(cross(up, toes))
    turnEnd p, l.grips[slot], first + 2, tip, Axes(x: side, y: unit(cross(toes, side)), z: toes),
      held, share

proc wholeButFeet*(p: var Performer; l: var Limbs; by: Place) =
  ## Moves the figure; the feet stay where they are.
  var feet = [Place(), Place()]
  var knees = default(array[2, Vec3])
  for i in 0..<2:
    feet[i] = p.rig.place(LegBones[i] + 2)
    let root = p.rig.at(LegBones[i])
    knees[i] = (p.rig.at(LegBones[i] + 1) - root).across(unit(feet[i].at - root))
  whole p.rig, by
  for i in 0..<2:
    if dot(knees[i], knees[i]) < 1e-6: knees[i] = p.actor.face
    step p, l, i, feet[i].at, unit(feet[i].axes.z), unit(feet[i].axes.y), knees[i], 1, 3
