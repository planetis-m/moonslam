## Tails, scarves and ears that trail behind, and lumps that wobble.
##
## A chain is a row of points a fixed distance apart, pushed by weight, wind
## and springs that hold its rest shape. Its places are kept from its root, so
## that the root can be drawn between two ticks without the chain lagging.

import std/math
import ../core/pools
import figure, maths, rigging, springs

const
  MostLumps = 5                 # Digby's
  MostChains = 12               # Moss's and Newt's
  ChainStep*: float32 = 1 / 120
  Skin: float32 = 0.055         # metres in which something begins to push back
  PushOut: float32 = 5200
  PushDamp: float32 = 90
  Unfold: float32 = 1.3
  UnfoldForce: float32 = 5200
  RootJerk: float32 = 480
  FastAir: float32 = 45
  WeightForce: float32 = 11
  AirForce: float32 = 4
  WaveSpeed: float32 = 5.2
  WaveLength: float32 = 2.4
  LumpPush: float32 = 0.62
  LumpTilt: float32 = 1.3
  MostJerk: float32 = 500

type
  Link = object
    ## A point of a chain, and the bone from there to the next. Places are
    ## from the chain's root.
    q0, q, q1: Vec3          ## at the last three ticks
    side0, side, side1: Vec3 ## which way the bone's side points
    v: Vec3
    aim: Vec3                  ## where its spring last pulled it
    rest: Axes                 ## of the bone: along it, its side, the third
    rel: Vec3                  ## the way along, as the bone before has it
    pace, damp: float32       ## of its spring, in radians a second
    near: array[3, float32]    ## how near it may come to the hips, the ribs and the skull

  Chain = object
    on, first: Bone
    links: range[1..15]
    each: array[16, Link]
    seg: float32
    root, anchor: Vec3        ## where it begins: from its bone at rest, and in the world
    fromAxis, fromBowl: Vec3
    heavy, drag, flutter, clear, glass: float32
    round: bool
    swim, wave: float32       ## the wind its shape brings along, and how far it has waved

  Lump = object
    on, bone: Bone
    rest, away, side, give: Vec3
    tilt, way: float32
    pace, damp: float32
    was: array[2, Vec3]        ## where it hung at the last two ticks
    known: int                 ## how many of those there are
    sways: array[5, Swing]     ## aside, up and out; tilted about both

  Ball = object
    on: Bone
    from1: Vec3                ## its middle, from the bone
    at: Vec3
    r: float32

  Loose* = object
    ## Everything that swings along.
    lumps: List[MostLumps, Lump]
    chains: seq[Chain]
    balls: array[3, Ball]      ## hips, ribs and skull, for chains to keep off

  Air = object
    wind: Vec3
    flap, flap1, calm, calm1: float32  ## phases of the ways it flutters

proc initChain(shape: ChainShape; b: Body; balls: array[3, Ball]): Chain =
  let n = shape.links
  let inBowl = shape.inside.r > 0
  result = Chain(on: shape.on, first: shape.first, links: n,
    seg: shape.length / float32(n), root: b.joint(shape.first, shape.on),
    fromAxis: vec3(shape.at.x, 0, shape.at.z), fromBowl: shape.at - shape.inside.at,
    heavy: shape.weight * WeightForce, drag: 1 - exp(-shape.air * AirForce * ChainStep),
    flutter: shape.flutter, clear: shape.clear, glass: shape.inside.r,
    round: shape.root > 0, swim: length(shape.wind))
  let bend = aboutAxis(Upright.x, shape.curl * Degree)
  var way = unit(shape.dir)
  var before = Upright
  for i in 0..<n:
    let side = unit((if abs(way.x) < 0.94: Upright.x else: Upright.z).across(way))
    let rest = Axes(x: way, y: side, z: cross(way, side))
    result.each[i].rest = rest
    result.each[i].rel = way.seenFrom(before)
    before = rest
    let pace = Tau * mix(shape.root, shape.tip, float32(i) / float32(max(1, n - 1)))
    result.each[i + 1].pace = pace
    result.each[i + 1].damp = min(0.5'f32, 2 * shape.damp * pace * ChainStep)
    way = bend * way
  # how near each point may come to the hips, the ribs and the skull
  for k in 0..<3:
    let mid = b.skeleton.rest[balls[k].on] + balls[k].from1
    let size = if inBowl and length(mid - shape.inside.at) < 0.1: shape.inside.head
      else: balls[k].r
    for i in 1..n:
      let at = if i < n: b.skeleton.rest[shape.first + i]
        else: b.skeleton.rest[shape.first + (n - 1)] + result.each[n - 1].rest.x * result.seg
      result.each[i].near[k] = if size > 0: min(size + Skin, length(at - mid) - 0.004) else: 0'f32

proc place(c: var Chain; axes: Axes) =
  ## Hangs the chain at rest from its anchor.
  let n = c.links
  var at = Zero
  for i in 0..n:
    let rest = c.each[min(i, n - 1)].rest
    let side = axes * rest.y
    template p: untyped = c.each[i]
    p.q0 = at
    p.q = at
    p.q1 = at
    p.aim = c.anchor + at
    p.side0 = side
    p.side = side
    p.side1 = side
    p.v = Zero
    at += axes * rest.x * c.seg

proc tighten(p: var array[16, Vec3]; n: range[1..15]; seg: float32) =
  ## Brings the points back to a fixed distance apart, all at once: Newton's
  ## method, a row of three numbers a link.
  var e = default(array[17, Vec3])
  var low, mid, pull = default(array[17, float32])
  for round in 0..<3:
    for i in 1..n: e[i] = p[i] - p[i - 1]
    for i in 1..n:
      let square = dot(e[i], e[i])
      let back = if i > 1: -dot(e[i], e[i - 1]) else: 0'f32
      let next = if i < n: -dot(e[i], e[i + 1]) else: 0'f32
      let d = 1 / max(1e-9'f32, (if i > 1: 2'f32 else: 1) * square - back * low[i - 1])
      low[i] = next * d
      mid[i] = ((square - seg * seg) / 2 - back * mid[i - 1]) * d
    pull[n + 1] = 0
    e[n + 1] = Zero
    for i in countdown(n, 1): pull[i] = mid[i] - low[i] * pull[i + 1]
    for i in 1..n: p[i] += e[i + 1] * pull[i + 1] - e[i] * pull[i]
  for i in 1..n: p[i] = p[i - 1] + unit(p[i] - p[i - 1]) * seg

proc sides(c: var Chain; axes: Axes) =
  ## Carries each link's sideways axis along, without needless twist.
  let n = c.links
  let k = 1 / c.seg
  var before = axes * c.each[0].rest.x
  var side = axes * c.each[0].rest.y
  for i in 0..<n:
    template p: untyped = c.each[i]
    p.side0 = p.side
    p.side = p.side1
    let was = (c.each[i + 1].q - p.q) * k
    let way = (c.each[i + 1].q1 - p.q1) * k
    # as it was, turned with the link; then a little toward the one before it
    var s = p.side - (was + way) * (dot(p.side, way) / (1.001 + dot(was, way)))
    let same = (1 + dot(before, way)) / 2
    let first = i == 0
    let much = if c.round: (if first: 0.75'f32 else: 0.51) * same
      else: (if first: 0.36'f32 else: 0.19) * same * same
    let like = side - (before + way) * (dot(side, way) / (0.05 + 2 * same))
    s += (like - s) * much
    side = unit(s.across(way))
    p.side1 = side
    before = way

proc tick(c: var Chain; at: Vec3; axes: Axes; balls: array[3, Ball]; air: Air) =
  ## Moves the chain on by one step, its root now at `at`, on a bone turned
  ## like `axes`.
  let n = c.links
  let root = (at - c.anchor) * (1 / ChainStep)
  let jump = root - c.each[0].v
  # a root thrown about takes all of the chain along
  let along = 1 - softCap(1, RootJerk * ChainStep / max(1e-6'f32, length(jump)))
  var o = default(array[16, Vec3])   # where the points are
  var p = default(array[16, Vec3])   # and will be
  var w = default(array[16, Vec3])   # what else adds to their speed
  for i in 0..n:
    o[i] = c.anchor + c.each[i].q1
    if along > 0.001: c.each[i].v += jump * along
  p[0] = at
  c.each[0].v = root
  # neighbours share speed, and a folded chain opens. Where springs hold the
  # shape they share little: much would drive a stiff chain on and on.
  for i in 1..n:
    let much: float32 = if c.each[i].pace > 0: 0.1 else: 0.45
    w[i] = ((c.each[i - 1].v + c.each[min(i + 1, n)].v) * 0.5 - c.each[i].v) * much
  for i in 1..<n:
    let gap = o[i + 1] - o[i - 1]
    let far = length(gap)
    if far < c.seg * Unfold:
      let push = gap * ((c.seg * Unfold - far) * UnfoldForce * ChainStep / (far + 0.02))
      w[i + 1] += push
      if i > 1: w[i - 1] -= push
  if c.swim > 0: c.wave += WaveSpeed * sqrt(length(air.wind - c.each[n div 2].v)) * ChainStep
  let axis = at - axes * c.fromAxis
  let bowl = at - axes * c.fromBowl
  var back = c.anchor
  var aim = axes * c.each[0].rel
  for i in 1..n:
    template link: untyped = c.each[i]
    let k = float32(i)
    let past = air.wind - link.v
    let wind = length(past)
    let square = (wind / FastAir) * (wind / FastAir)
    let drag = c.drag / sqrt(sqrt(1 + square * square))
    var v = link.v + w[i] + past * drag - vec3(0, c.heavy * ChainStep, 0)
    if c.flutter > 0 and wind > 0.01:
      let much = min(9'f32, wind * wind * 0.13) * c.flutter *
        (0.3 + 0.7 * k / float32(n)) * ChainStep
      var (aside, up) = (0'f32, 0'f32)
      if c.swim > 0:
        let far = k * c.seg
        let calm = c.swim * drag * 0.42
        aside = sin(c.wave - far * WaveLength) * much + sin(air.calm - far * 1.5) * calm
        up = cos(c.wave - far * WaveLength) * much * 0.7 + cos(air.calm1 - far * 1.2) * calm * 0.7
      else:
        aside = sin(air.flap - k * 1.05) * much
        up = cos(air.flap1 - k * 0.85) * much * 0.8
      v += vec3(past.z * aside / wind, up, -past.x * aside / wind)
    let want = back + aim * c.seg
    if link.pace > 0:
      v += (want - o[i]) * (link.pace * link.pace * ChainStep) +
        ((want - link.aim) * (1 / ChainStep) - link.v) * link.damp
    link.aim = want
    for b in 0..<3:
      let off = o[i] - balls[b].at
      let far = max(1e-6'f32, length(off))
      let deep = link.near[b] - far
      if link.near[b] > 0.02 and deep > 0:
        let speed = dot(link.v - c.each[0].v, off) / far
        let push = (PushOut * deep - PushDamp * min(1'f32, deep / Skin) * speed) * ChainStep
        if push > 0: v += off * (push / far)
    let under = 0.045 + Skin - o[i].y
    if under > 0:
      let much = min(1'f32, under / Skin)
      v.x -= v.x * 0.116 * much
      v.y += max(0'f32, (PushOut * min(under, 0.2) - PushDamp * much * link.v.y) * ChainStep)
      v.z -= v.z * 0.116 * much
    p[i] = o[i] + v * ChainStep
    if c.clear > 0:
      let off = (p[i] - axis).across(axes.y)
      let far = max(1e-6'f32, length(off))
      if far < c.clear: p[i] += off * (0.75 * (c.clear - far) / far)
    if c.glass > 0:
      let off = p[i] - bowl
      let far = length(off)
      if far > c.glass: p[i] += off * (c.glass / far - 1)
    if i < n:
      let way = unit(o[i] - back)
      aim = Axes(x: way, y: c.each[i - 1].side1, z: cross(way, c.each[i - 1].side1)) * link.rel
      back = o[i]
  tighten p, n, c.seg
  for i in 0..n:
    c.each[i].q0 = c.each[i].q
    c.each[i].q = c.each[i].q1
    c.each[i].q1 = p[i] - at
    if i > 0: c.each[i].v = (p[i] - o[i]) * (1 / ChainStep)
  c.anchor = at
  sides c, axes

proc linkAxes(rest: Axes; way, side: Vec3): Axes =
  ## The turn from the link's rest axes to these.
  let along = unit(way)
  let aside = unit(side.across(along))
  result = Axes(x: along, y: aside, z: cross(along, aside)) * rest.transposed

proc write(c: Chain; at: Vec3; time: float32; into: var Joints) =
  ## Writes the chain's bones as they are `time` ticks after the last, the
  ## root now at `at`.
  let (early, now, late) = ((1 - time) * (1 - time) / 2, 0.5 + time - time * time, time * time / 2)
  proc between(a, b, c: Vec3; x, y, z: float32): Vec3 {.nimcall.} = a * x + b * y + c * z
  var here = between(c.each[0].q0, c.each[0].q, c.each[0].q1, early, now, late)
  for i in 0..<c.links:
    let next = between(c.each[i + 1].q0, c.each[i + 1].q, c.each[i + 1].q1, early, now, late)
    into[c.first + i] = Joint(at: at + here, size: vec3(1, 1, 1), axes: linkAxes(c.each[i].rest,
      next - here, between(c.each[i].side0, c.each[i].side, c.each[i].side1, early, now, late)))
    here = next

# -----------------------------------------------------------------------------
# Everything loose on one character

proc initLoose*(b: Body): Loose =
  let low = b.joint(Chest, Hips).z > 0.4  # on all fours
  let origin = Zero
  result = Loose(balls: [
    Ball(on: Hips, from1: origin, at: origin, r: (b.halfHips.x + b.halfHips.z) / 2 * 0.98),
    Ball(on: Chest, from1: vec3(0, (if low: 0'f32 else: b.joint(Neck, Chest).y * 0.42), 0),
      at: origin, r: (if low: 0.26'f32 else: (b.halfRibs.x + b.halfRibs.z) / 2)),
    Ball(on: Head, from1: b.skull, at: origin,
      r: (b.halfHead.x + b.halfHead.y + b.halfHead.z) / 3)])
  for i in 0..<len(b.shape.lumps):
    let e = b.shape.lumps[i]
    let rest = b.joint(e.bone, e.on)
    let away = if length(rest.x, rest.z) > 0.04: unit(flat(rest)) else: Upright.z
    add result.lumps, Lump(on: e.on, bone: e.bone, rest: rest, away: away,
      side: vec3(away.z, 0, -away.x), give: e.give, was: [origin, origin],
      tilt: clamp(max(e.give.x, e.give.z) / 0.25, 0.06, 0.5),
      way: (if e.on == Hips: 1'f32 else: -1), pace: Tau * e.hz, damp: 1 - (1 - e.damp) * 0.92)
  result.chains = newSeqOfCap[Chain](MostChains) # one size for all: play needs no more memory
  for i in 0..<len(b.shape.chains):
    add result.chains, initChain(b.shape.chains[i], b, result.balls)

proc hook(j: Joint; rest: Vec3): Vec3 {.inline.} = j.at + j.axes * times(rest, j.size)
  ## Where something at `rest` on a bone is now.

proc wobble(l: Lump; late: float32; into: var Joints) =
  ## Writes a lump's bone as it is `late` seconds after the last tick.
  let on = into[l.on]
  template x(i: int): float32 = l.sways[i].x + l.sways[i].v * late
  let aside = softCap(x(0), l.give.x + 1e-4)
  let up = softCap(x(1), l.give.y + 1e-4)
  let out1 = softCap(x(2), (if x(2) > 0: l.give.z else: l.give.z * 0.3) + 1e-4)
  into[l.bone] = Joint(
    at: on.hook(l.rest) + on.axes * (l.side * aside + l.away * out1 + vec3(0, up, 0)),
    size: vec3(1, 1, 1), axes: on.axes * (aboutAxis(l.side, softCap(x(3), l.tilt)) *
      aboutAxis(l.away, -softCap(x(4), l.tilt))))

proc swing(l: var Lump; f: Joints) =
  ## Throws it against the way its bone speeds up.
  let at = f[l.on].hook(l.rest)
  var acc = Zero
  if l.known > 1:
    acc = (at - l.was[1] * 2 + l.was[0]) * (1 / (ChainStep * ChainStep))
    acc = vec3(clamp(acc.x, -MostJerk, MostJerk), clamp(acc.y, -MostJerk, MostJerk),
      clamp(acc.z, -MostJerk, MostJerk)).seenFrom(f[l.on].axes)
  l.was[0] = l.was[1]
  l.was[1] = at
  inc l.known
  let (aside, away) = (dot(acc, l.side), dot(acc, l.away))
  let forces = [-LumpPush * aside, -LumpPush * acc.y, -LumpPush * away,
    l.way * LumpTilt * (away + 0.35 * acc.y), l.way * LumpTilt * aside]
  for i in 0..<5:
    let pace = l.pace * (if i < 3: 1'f32 else: 1.15)
    follow l.sways[i], forces[i] / (pace * pace), pace, l.damp, ChainStep

proc place*(l: var Loose; f: var Joints) =
  ## Puts everything at rest on the pose in `f`.
  for i in 0..<l.lumps.len:
    l.lumps.items[i].sways = default(array[5, Swing])
    l.lumps.items[i].known = 0
    wobble l.lumps.items[i], 0, f
  for i in 0..<len(l.chains):
    let on = f[l.chains[i].on]
    l.chains[i].anchor = on.hook(l.chains[i].root)
    place l.chains[i], on.axes

proc tick*(l: var Loose; b: Body; f: var Joints; time: Seconds; wind: float32) =
  for i in 0..<3: l.balls[i].at = f[l.balls[i].on].at + f[l.balls[i].on].axes * l.balls[i].from1
  for i in 0..<l.lumps.len:
    swing l.lumps.items[i], f
    wobble l.lumps.items[i], 0, f
  for i in 0..<len(l.chains):
    let on = f[l.chains[i].on]
    let now = time + Seconds(i) * 0.37
    template phase(pace: float32): float32 = float32(now * pace - Tau * floor(now * pace / Tau))
    let air = Air(wind: vec3(wind * 0.9, 0, wind * 0.5) + on.axes * b.shape.chains[i].wind,
      flap: phase(15), flap1: phase(11.3), calm: phase(2.2), calm1: phase(1.7))
    tick l.chains[i], on.hook(l.chains[i].root), on.axes, l.balls, air

proc draw*(l: Loose; b: Body; f: var Joints; late: float32) =
  ## Writes the loose bones into a frame shown `late` seconds after the last tick.
  for i in 0..<l.lumps.len: wobble l.lumps.items[i], late, f
  for i in 0..<len(l.chains):
    write l.chains[i], f[l.chains[i].on].hook(l.chains[i].root),
      late / ChainStep, f
  for i in 0..<len(b.shape.own):
    let e = b.shape.own[i]
    let on = f[e.on]
    f[e.bone] = Joint(at: on.hook(b.joint(e.bone, e.on)), axes: on.axes, size: vec3(1, 1, 1))
