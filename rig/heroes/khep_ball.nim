## Khep's ball as it is drawn: a hot heart, clods, and what it has rolled up
## on the way. The model is `heroes_khep.ball`; place it at the origin.

import std/math
from kit/ddcore import Mat4
import ../../core/chance
import ../maths

const
  Clods = 26
  Rays = 8
  # how high each thing stands and from what size on it sticks
  High = [0.36'f32, 0.3, 0.08, 0.36, 0.14, 0.1, 0.3, 0.12, 0.42, 0.44, 0.5, 0.42, 0.24, 0.86, 0.4,
    0.5, 0.74, 1.04, 0.64]
  From = [0.3'f32, 0.3, 0.3, 0.3, 0.3, 0.3, 0.3, 0.86, 0.86, 0.86, 0.86, 0.86, 1.26, 1.26, 1.26,
    1.66, 1.66, 1.66, 1.66]
  Things = High.len
  Calf = 15
  # which bone is which
  HeartBone = 0
  ClodBone = 1
  ThingBone = ClodBone + Clods
  LegBone = ThingBone + Things
  RayBone = LegBone + 1
  BallBones* = RayBone + Rays
  CalfHip = Vec3(x: 0.085, y: 0.1, z: 0.01)
  Up = Upright.y

type
  Stuck = object
    spot: Vec3
    turn: Quat
    since: float32

  BallLook* = object
    ## What the ball is told every frame.
    at*: Vec3
    r*: float32
    burn*, swell*, burst*: float32
    hasHim*: bool              ## Khep holds it, and lies this way from it
    him*: Vec3
    camera*: Vec3

  Ball* = object
    seed*: int
    turn*: Quat
    clods: array[Clods, Vec3]
    stuck: array[Things, Stuck]
    ripe*: float32             ## the caller sets it; stays until set again
    numbers*: array[4, float32]  ## `uBall`

proc round(count, i: int): Vec3 =
  ## Points spread evenly over a globe.
  let y = 1 - (float32(i) + 0.5) / float32(count) * 2
  let a = sqrt(max(0'f32, 1 - y * y))
  let o = float32(i) * 2.399963
  result = vec3(cos(o) * a, y, sin(o) * a)

proc spots(): array[Things - 2, Vec3] =
  ## Each as far as possible from those before.
  const n = Things - 2
  var used = default(array[n, bool])
  result = default(array[n, Vec3])
  for have in 0..<n:
    var best = 0
    var most: float32 = -1
    for i in 0..<n:
      if not used[i]:
        var near: float32 = 9
        for k in 0..<have: near = min(near, length(round(n, i) - result[k]))
        if near > most:
          most = near
          best = i
    used[best] = true
    result[have] = round(n, best)

proc off(c: var Chance): float32 = c.roll - 0.5

proc anyTurn(c: var Chance): Quat =
  Quat(x: c.off, y: c.off, z: c.off, w: c.off).normalized

proc turned(q: Quat; v: Vec3): Vec3 {.inline.} = axesOf(q) * v

proc initBall*(seed: int): Ball =
  result = default(Ball)
  result.seed = seed
  var shape = Chance(seed: 29)
  for i in 0..<Clods:
    result.clods[i] = unit(round(Clods, i) + vec3(shape.off, shape.off, shape.off) * 0.42)
    discard shape.roll         # its size, which is in the model
  var c = Chance(seed: uint32(seed * 7919 + 5))
  let all = c.anyTurn
  let free = spots()
  # the small things first, those of a size in any order
  var order = default(array[Things, int])
  var by = default(array[Things, float32])
  for i in 0..<Things:
    by[i] = c.roll
    var k = i
    while k > 0 and (From[order[k - 1]] > From[i] or
        (From[order[k - 1]] == From[i] and by[order[k - 1]] > by[i])):
      order[k] = order[k - 1]
      dec k
    order[k] = i
  result.turn = c.anyTurn
  var small, taken, nth = 0
  var last: float32 = 0
  for i in order:
    nth = if From[i] == last: nth + 1 else: 0
    last = From[i]
    if From[i] < 0.5: inc small
    let sticks = From[i] > 0.5 or small <= 5
    var spot = Up
    if sticks:
      spot = free[taken]
      inc taken
    spot = all.turned(unit(spot + vec3(c.off, c.off, c.off) * 0.24))
    result.stuck[i] = Stuck(spot: spot, turn: fromTo(Up, spot) * turning(Up, c.roll * Tau),
      since: if sticks: From[i] + 0.075 * float32(nth) else: 99'f32)

proc roll*(b: var Ball; by: Vec3; r: float32) =
  ## Rolls it along the ground.
  let far = length(flat(by))
  if far > 1e-5 and far < 3:
    b.turn = (turning(vec3(by.z, 0, -by.x) * (1 / far), far / max(r, 0.05)) * b.turn).normalized

func pops(t: float32): float32 =
  ## Shoots out, a little too far.
  if t <= 0: 0'f32
  elif t >= 1: 1
  else: 1 + (t - 1) * (t - 1) * (2.4 * (t - 1) + 1.4)

func atLeastSoft(x, soft: float32): float32 =
  if x <= -soft: 0'f32
  elif x >= soft: x
  else: (x + soft) * (x + soft) / (4 * soft)

proc compose(at: Vec3; turn: Quat; size: float32): Place =
  Place(axes: axesOf(turn).scaled(vec3(size, size, size)), at: at)

proc room(way: Vec3; gap, r: float32; look: BallLook): float32 =
  ## How far something may stick out before it is in the ground or in Khep.
  result = 9
  if way.y < -0.04: result = max(0'f32, look.at.y + gap) / -way.y - r
  if look.hasHim:
    let toHim = dot(way, look.him)
    if toHim > 0.04: result = min(result, (r + gap) / toHim - r)

proc flung(at: var Vec3; turn: var Quat; way: Vec3; i: int; burst: float32) =
  ## When it bursts, everything flies.
  let n = float32(i)
  let far = burst * (1.5 + 1.2 * fraction(n * 0.618))
  at += way * far
  at.y = max(at.y + far * 0.9 - 2.6 * burst * burst, min(at.y, 0.12))
  turn = turning(unit(vec3(sin(n * 2.4), 0.3, cos(n * 2.4))), burst * (4 + float32(i mod 5))) * turn

proc pose*(b: var Ball; look: BallLook; now: Seconds; bones: var openArray[Mat4]) =
  ## Writes `BallBones` matrices.
  let r = max(look.r, 0.02)
  let burn = clamp(look.burn, 0, 1)
  let burst = clamp(look.burst, 0, 1)
  let whole = 1 - smooth((burst - 0.55) / 0.45)
  let young = 1 - smooth((r - 0.1) / 0.65)
  let grown = 1.22 + 0.12 * r
  b.numbers = [r, burn, b.ripe, 0]
  bones[HeartBone] = compose(look.at, b.turn, max(0.001'f32, r * (1 - smooth(burst / 0.45)))).matrix
  for i in 0..<Clods:
    let out1 = 0.11 * look.swell + burn * (0.03 + 0.022 * wave(now, 3.1, float32(i) * 2.4))
    let way = b.turn.turned(b.clods[i])
    var turn = b.turn
    var at = look.at + way * (r * (1 + out1))
    var size = r * (1 - 0.07 * burn - 0.16 * young)
    if burst > 0:
      flung at, turn, way, ClodBone + i, burst
      size *= whole
    bones[ClodBone + i] = compose(at - turn.turned(b.clods[i]) * size, turn, size).matrix
  for i in 0..<Things:
    let s = b.stuck[i]
    let way = b.turn.turned(s.spot)
    let shows = pops((r - s.since) / 0.3)
    let deep = atLeastSoft(High[i] * grown * shows - room(way, -0.03, r, look), 0.07)
    var turn = b.turn * s.turn
    var at = look.at + way * (r * (1.035 + 0.1 * look.swell) - deep)
    if i == Calf: turn = turn * turning(Up, 0.16 * wave(now, 7))
    var size = shows * grown
    if burst > 0:
      flung at, turn, way, ThingBone + i, burst
      size *= whole
    let place = compose(at, turn, size)
    bones[ThingBone + i] = place.matrix
    if i == Calf:
      bones[LegBone] = (place * turnAround(CalfHip, vec3(1, 0, 0), 0.55 * wave(now, 14))).matrix
  # rays round it, facing the camera
  let toEye = unit(look.camera - look.at)
  let side = unit(cross(Up, toEye))
  let over = cross(toEye, side)
  let shine = burn * whole
  for i in 0..<Rays:
    let angle = float32(i) / float32(Rays) * Tau + wrap(float32(now * 0.21), Tau)
    let long = shine * (0.45 + 0.42 * r) * (0.86 + 0.14 * wave(now, 5.3, float32(i) * 2.1))
    let way = over * cos(angle) + side * sin(angle)
    let across = side * cos(angle) - over * sin(angle)
    let size = (0.1 * r + long - atLeastSoft(long - max(0'f32, room(way, 0.12, r, look)),
      0.1)) / 0.66
    bones[RayBone + i] = Place(axes: Axes(x: across * max(r * shine * 0.9, 1e-4),
      y: way * max(size * shine, 1e-4), z: toEye * max(r * 0.5 * shine, 1e-4)),
      at: look.at + way * (0.9 * (r - size * shine))).matrix
