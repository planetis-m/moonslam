## Scalar shaping, angles, turns and places.

import std/math
from kit/ddcore import Mat4, cross, dot, length
import kit/types
import ../core/points

export types, Pi, fraction, mix, smooth, smoother
export ddcore.Mat4, ddcore.cross, ddcore.dot, ddcore.length

type
  Seconds* = float64
    ## A point on a clock. The only thing here that isn't `float32`: after an
    ## hour that has no room for the time between two ticks. What is left or
    ## gone of a time is `float32`.

  Axes* = object
    ## Where a turn takes the three unit axes. May stretch them, too.
    x*, y*, z*: Vec3

  Place* = object
    axes*: Axes
    at*: Vec3

const
  LongAgo*: Seconds = -1e9
  LongAhead*: Seconds = 1e9
  Tau*: float32 = 6.28318530717959
  Degree*: float32 = 0.0174532925199433
  Zero* = Vec3(x: 0, y: 0, z: 0)

# -----------------------------------------------------------------------------
# Numbers

func one*(yes: bool): float32 {.inline.} =
  if yes: 1'f32 else: 0

func nearest*(x: float32): float32 {.inline.} =
  ## The nearest whole number.
  floor(x + 0.5)

func signOf*(x: float32): float32 {.inline.} =
  if x > 0: 1'f32 elif x < 0: -1 else: 0

func nearFraction*(x: float32): float32 {.inline.} =
  ## The distance to the nearest whole number, with its sign.
  x - nearest(x)

func wrap*(x, length: float32): float32 {.inline.} =
  ## `x` on a clock that starts anew every `length`.
  x - length * floor(x / length)

func wrapAngle*(a: float32): float32 {.inline.} =
  ## The same angle between -pi and pi.
  a - Tau * nearest(a / Tau)

func length*(x, y: float32): float32 {.inline.} = sqrt(x * x + y * y)

func softCap*(x, cap: float32): float32 {.inline.} =
  ## `x` where it is small, never past `cap` either way.
  let share = x / cap
  let square = share * share
  result = x / sqrt(sqrt(1 + square * square))

func softMax*(x, floor, blend: float32): float32 {.inline.} =
  ## The larger of the two, rounded where they are close: 0.7 `blend` more
  ## where they meet, nothing 4 `blend` away.
  let width = blend * 4.16
  let near = max(0'f32, 1 - abs(x - floor) / width)
  result = max(x, floor) + near * near * near * width * (1'f32 / 6)

func softMin*(x, ceiling, blend: float32): float32 {.inline.} = -softMax(-x, -ceiling, blend)

func riseOf*(x, blend: float32): tuple[x, slope, bend: float32] {.inline.} =
  ## `softMax(x, 0, blend)`, its slope and how that changes.
  let width = blend * 4.16
  let near = max(0'f32, 1 - abs(x) / width)
  let slope = near * near / 2
  result = (x: max(x, 0'f32) + near * slope * width / 3, slope: (if x > 0: 1 - slope else: slope),
    bend: near / width)

func sideOf*(limb: int): float32 {.inline.} =
  ## Limbs come in pairs, the left one first.
  if (limb and 1) == 0: 1'f32 else: -1

func hump*(x: float32): float32 {.inline.} =
  ## 1 at 0, gone at -1 and 1.
  if abs(x) >= 1: 0'f32 else: (1 - x * x) * (1 - x * x)

func pulse*(x: float32): float32 =
  ## Up to 1 and down again between 0 and 1.
  let s = sin(Pi * clamp(x, 0, 1))
  result = s * s

func scatter*(x: float32): float32 =
  ## A repeatable dice roll: 0 to 1 from a number.
  let s = sin(float64(x) * 12.9898) * 43758.5453
  result = float32(s - floor(s))

func wave*(time: Seconds; pace: float32; offset: float32 = 0): float32 {.inline.} =
  ## A sine at `pace` radians a second.
  float32(sin(time * pace + offset))

# -----------------------------------------------------------------------------
# Vectors

proc unit*(v: Vec3): Vec3 {.inline.} =
  ## Of length 1; nothing stays nothing.
  let size = length(v)
  result = if size == 0: v else: v * (1 / size)

proc flat*(v: Vec3): Vec3 {.inline.} = vec3(v.x, 0, v.z)

proc across*(v, way: Vec3): Vec3 {.inline.} =
  ## What of `v` is square to the unit vector `way`.
  v - way * dot(v, way)

proc mix*(a, b: Vec3; share: float32): Vec3 {.inline.} = a + (b - a) * share

proc heading*(yaw: float32): Vec3 {.inline.} = vec3(sin(yaw), 0, cos(yaw))

proc yawOf*(v: Vec3): float32 {.inline.} = arctan2(v.x, v.z)

proc times*(a, b: Vec3): Vec3 {.inline.} = vec3(a.x * b.x, a.y * b.y, a.z * b.z)
  ## Each part by itself.

# -----------------------------------------------------------------------------
# Turns

const Upright* = Axes(x: Vec3(x: 1, y: 0, z: 0), y: Vec3(x: 0, y: 1, z: 0),
  z: Vec3(x: 0, y: 0, z: 1))

proc `*`*(a: Axes; v: Vec3): Vec3 {.inline.} = a.x * v.x + a.y * v.y + a.z * v.z

proc `*`*(a, b: Axes): Axes =
  ## `b` first, then `a`.
  Axes(x: a * b.x, y: a * b.y, z: a * b.z)

proc seenFrom*(v: Vec3; a: Axes): Vec3 {.inline.} =
  ## A direction in the world as the turn's own axes have it.
  vec3(dot(v, a.x), dot(v, a.y), dot(v, a.z))

proc turned*(yaw, pitch, roll: float32): Axes =
  ## Roll first, then pitch, then yaw.
  let (cy, sy) = (cos(yaw), sin(yaw))
  let (cp, sp) = (cos(pitch), sin(pitch))
  let (cr, sr) = (cos(roll), sin(roll))
  result = Axes(x: vec3(cy * cr + sy * sp * sr, cp * sr, cy * sp * sr - sy * cr),
    y: vec3(sy * sp * cr - cy * sr, cp * cr, sy * sr + cy * sp * cr),
    z: vec3(sy * cp, -sp, cy * cp))

proc aboutAxis*(axis: Vec3; angle: float32): Axes =
  ## The turn by `angle` about a unit axis.
  let c = cos(angle)
  let s = sin(angle)
  let v = axis * (1 - c)
  result = Axes(x: vec3(c + v.x * axis.x, v.x * axis.y + axis.z * s, v.x * axis.z - axis.y * s),
    y: vec3(v.x * axis.y - axis.z * s, c + v.y * axis.y, v.y * axis.z + axis.x * s),
    z: vec3(v.x * axis.z + axis.y * s, v.y * axis.z - axis.x * s, c + v.z * axis.z))

proc aboutVector*(v: Vec3): Axes =
  ## The turn about `v` by as many radians as it is long.
  let angle = length(v)
  result = if angle < 1e-6: Upright else: aboutAxis(v * (1 / angle), angle)

proc scaled*(a: Axes; size: Vec3): Axes {.inline.} =
  Axes(x: a.x * size.x, y: a.y * size.y, z: a.z * size.z)

# -----------------------------------------------------------------------------
# Places

proc place*(at: Vec3): Place {.inline.} = Place(axes: Upright, at: at)

proc turnAbout*(axis: Vec3; angle: float32): Place {.inline.} =
  ## A turn about a unit axis through the origin.
  Place(axes: aboutAxis(axis, angle), at: Zero)

proc `*`*(p: Place; v: Vec3): Vec3 {.inline.} = p.axes * v + p.at

proc `*`*(a, b: Place): Place {.inline.} =
  ## `b` first, then `a`.
  Place(axes: a.axes * b.axes, at: a * b.at)

proc turnAround*(at, axis: Vec3; angle: float32): Place =
  ## A turn about a unit axis through `at`.
  let axes = aboutAxis(axis, angle)
  result = Place(axes: axes, at: at - axes * at)

proc turnXYZ*(x, y, z: float32): Place =
  ## Turns about z, then y, then x, in radians.
  Place(axes: aboutAxis(Upright.x, x) * aboutAxis(Upright.y, y) * aboutAxis(Upright.z, z),
    at: Zero)

proc transposed*(a: Axes): Axes =
  ## Undoes a turn that doesn't stretch.
  Axes(x: vec3(a.x.x, a.y.x, a.z.x), y: vec3(a.x.y, a.y.y, a.z.y), z: vec3(a.x.z, a.y.z, a.z.z))

proc inverse*(a: Axes): Axes =
  ## Also undoes stretching. What is flat has no inverse and gives zeros.
  let x = cross(a.y, a.z)
  let y = cross(a.z, a.x)
  let z = cross(a.x, a.y)
  let size = dot(a.x, x)
  let k = if size != 0: 1 / size else: 0'f32
  result = Axes(x: vec3(x.x, y.x, z.x) * k, y: vec3(x.y, y.y, z.y) * k, z: vec3(x.z, y.z, z.z) * k)

proc inverse*(p: Place): Place =
  let axes = inverse(p.axes)
  result = Place(axes: axes, at: -(axes * p.at))

proc matrix*(p: Place): Mat4 =
  Mat4(m: [[p.axes.x.x, p.axes.x.y, p.axes.x.z, 0], [p.axes.y.x, p.axes.y.y, p.axes.y.z, 0],
    [p.axes.z.x, p.axes.z.y, p.axes.z.z, 0], [p.at.x, p.at.y, p.at.z, 1]])

# -----------------------------------------------------------------------------
# Quaternions: turns that mix

const NoTurn* = Quat(x: 0, y: 0, z: 0, w: 1)

proc dot*(a, b: Quat): float32 {.inline.} = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w

proc `-`*(q: Quat): Quat = Quat(x: -q.x, y: -q.y, z: -q.z, w: -q.w)
  ## The same turn, come to the other way round.

proc inverse*(q: Quat): Quat = Quat(x: -q.x, y: -q.y, z: -q.z, w: q.w)

proc normalized*(q: Quat): Quat =
  let size = sqrt(dot(q, q))
  result = if size == 0: NoTurn
    else: Quat(x: q.x / size, y: q.y / size, z: q.z / size, w: q.w / size)

proc `*`*(a, b: Quat): Quat =
  ## `b` first, then `a`.
  Quat(x: a.x * b.w + a.w * b.x + a.y * b.z - a.z * b.y,
    y: a.y * b.w + a.w * b.y + a.z * b.x - a.x * b.z,
    z: a.z * b.w + a.w * b.z + a.x * b.y - a.y * b.x,
    w: a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z)

proc turning*(axis: Vec3; angle: float32): Quat =
  ## A turn about a unit axis.
  let s = sin(angle / 2)
  result = Quat(x: axis.x * s, y: axis.y * s, z: axis.z * s, w: cos(angle / 2))

proc fromTo*(a, b: Vec3): Quat =
  ## The shortest turn that takes one unit vector to another.
  let w = dot(a, b) + 1
  if w < 1e-6:
    result = if abs(a.x) > abs(a.z): Quat(x: -a.y, y: a.x, z: 0, w: 0)
      else: Quat(x: 0, y: -a.z, z: a.y, w: 0)
  else:
    let c = cross(a, b)
    result = Quat(x: c.x, y: c.y, z: c.z, w: w)
  result = result.normalized

proc quatOf*(a: Axes): Quat =
  ## Of a turn that doesn't stretch.
  let trace = a.x.x + a.y.y + a.z.z
  if trace > 0:
    let s = 0.5 / sqrt(trace + 1)
    result = Quat(w: 0.25 / s, x: (a.y.z - a.z.y) * s, y: (a.z.x - a.x.z) * s,
      z: (a.x.y - a.y.x) * s)
  elif a.x.x > a.y.y and a.x.x > a.z.z:
    let s = 2 * sqrt(1 + a.x.x - a.y.y - a.z.z)
    result = Quat(w: (a.y.z - a.z.y) / s, x: 0.25 * s, y: (a.y.x + a.x.y) / s,
      z: (a.z.x + a.x.z) / s)
  elif a.y.y > a.z.z:
    let s = 2 * sqrt(1 + a.y.y - a.x.x - a.z.z)
    result = Quat(w: (a.z.x - a.x.z) / s, x: (a.y.x + a.x.y) / s, y: 0.25 * s,
      z: (a.z.y + a.y.z) / s)
  else:
    let s = 2 * sqrt(1 + a.z.z - a.x.x - a.y.y)
    result = Quat(w: (a.x.y - a.y.x) / s, x: (a.z.x + a.x.z) / s, y: (a.z.y + a.y.z) / s,
      z: 0.25 * s)

proc axesOf*(q: Quat): Axes =
  let (x, y, z) = (q.x * 2, q.y * 2, q.z * 2)
  result = Axes(x: vec3(1 - q.y * y - q.z * z, q.x * y + q.w * z, q.x * z - q.w * y),
    y: vec3(q.x * y - q.w * z, 1 - q.x * x - q.z * z, q.y * z + q.w * x),
    z: vec3(q.x * z + q.w * y, q.y * z - q.w * x, 1 - q.x * x - q.y * y))

proc slerp*(a, b: Quat; share: float32): Quat =
  ## Part of the way from one turn to another, the shorter way round.
  var to = b
  var along = dot(a, b)
  if along < 0:
    to = -b
    along = -along
  var (keep, take) = (1 - share, share)
  if along < 0.9995:
    let angle = arccos(along)
    let s = sin(angle)
    keep = sin(keep * angle) / s
    take = sin(take * angle) / s
  result = Quat(x: a.x * keep + to.x * take, y: a.y * keep + to.y * take,
    z: a.z * keep + to.z * take, w: a.w * keep + to.w * take).normalized

proc shortened*(q: Quat; share: float32): Quat =
  ## A share of a turn.
  let s = sqrt(max(0'f32, 1 - q.w * q.w))
  result = if s < 1e-5: NoTurn
    else: turning(vec3(q.x, q.y, q.z) * (1 / s), 2 * arctan2(s, q.w) * share)

proc toward*(a, b: Place; share: float32): Place =
  ## Part of the way from `a` to `b`, neither of them stretched.
  Place(axes: axesOf(slerp(quatOf(a.axes), quatOf(b.axes), share)),
    at: a.at + (b.at - a.at) * share)
