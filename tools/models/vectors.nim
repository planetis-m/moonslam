## Places, turns and curves for the shapes that code makes, in `float64`.

import std/math
from ../../gfx/plan import Dice, dice, roll

export Dice, dice, roll, math

type
  V* = array[3, float64]

  Frame* = object
    ## Where the three axes and the origin go.
    x*, y*, z*, at*: V

  Kept* = object
    ## What a formula needs besides the place or the share it is asked for.
    numbers*: seq[float64]
    points*: seq[V]

  Curve* = object
    ## A number that changes along something, from 0 to 1.
    formula: proc (t: float64; k: Kept): float64
    kept: Kept
    least: float64 = -Inf
    whole: float64 = 1

  Trail* = object
    ## A line through space, from 0 to 1.
    formula: proc (t: float64; k: Kept): V
    kept: Kept

const
  Tau* = 2 * PI
  Up*: V = [0.0, 1.0, 0.0]
  Here* = Frame(x: [1.0, 0.0, 0.0], y: [0.0, 1.0, 0.0], z: [0.0, 0.0, 1.0],
    at: [0.0, 0.0, 0.0])

# -----------------------------------------------------------------------------
# Numbers

func mix*(a, b, t: float64): float64 = a + (b - a) * t

func within*(x: float64; low = 0.0; high = 1.0): float64 = max(low, min(high, x))

func smooth*(a, b, x: float64): float64 =
  ## From 0 at `a` to 1 at `b`, which may be the smaller one.
  let t = within((x - a) / (b - a))
  result = t * t * (3 - 2 * t)

func radians*(degrees: float64): float64 = degrees * (PI / 180)

func signOf*(x: float64): float64 =
  if x > 0: 1.0 elif x < 0: -1.0 else: 0.0

func nearest*(x: float64): int = int(floor(x + 0.5))

func many*(x: float64): int = int(ceil(x))

func size*(parts: openArray[float64]): float64 =
  ## The length of a vector, with little rounding.
  var most = 0.0
  for x in parts: most = max(most, abs(x))
  result = 0.0
  if most > 0:
    var lost = 0.0
    for x in parts:
      let part = abs(x) / most
      let more = part * part - lost
      let sum = result + more
      lost = (sum - result) - more
      result = sum
    result = sqrt(result) * most

func size*(x, y: float64): float64 = size([x, y])
func size*(x, y, z: float64): float64 = size([x, y, z])

# -----------------------------------------------------------------------------
# Vectors

func `+`*(a, b: V): V = [a[0] + b[0], a[1] + b[1], a[2] + b[2]]
func `-`*(a, b: V): V = [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
func `-`*(a: V): V = [-a[0], -a[1], -a[2]]
func `*`*(a: V; k: float64): V = [a[0] * k, a[1] * k, a[2] * k]
func dot*(a, b: V): float64 = a[0] * b[0] + a[1] * b[1] + a[2] * b[2]

func cross*(a, b: V): V =
  [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]

func unit*(a: V): V =
  let long = size(a)
  let whole = if long > 0: long else: 1.0
  result = [a[0] / whole, a[1] / whole, a[2] / whole]

func mix*(a, b: V; t: float64): V =
  [mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t)]

func square*(a, n: V): V =
  ## The part of `a` that is square to `n`, a unit vector.
  a - n * dot(a, n)

# -----------------------------------------------------------------------------
# Frames

func turned*(f: Frame; v: V): V =
  ## `v` along the frame's axes.
  [f.x[0] * v[0] + f.y[0] * v[1] + f.z[0] * v[2],
    f.x[1] * v[0] + f.y[1] * v[1] + f.z[1] * v[2],
    f.x[2] * v[0] + f.y[2] * v[1] + f.z[2] * v[2]]

func `*`*(f: Frame; p: V): V = turned(f, p) + f.at

func `*`*(a, b: Frame): Frame =
  ## First `b`, then `a`.
  Frame(x: turned(a, b.x), y: turned(a, b.y), z: turned(a, b.z), at: a * b.at)

func volume*(f: Frame): float64 = dot(f.x, cross(f.y, f.z))
  ## Below 0 for a mirror.

func facing*(f: Frame): Frame =
  ## What turns the normals when the frame moves the places.
  let all = volume(f)
  let k = if all == 0: 0.0 else: 1 / all
  result = Frame(x: cross(f.y, f.z) * k, y: cross(f.z, f.x) * k, z: cross(f.x, f.y) * k,
    at: [0.0, 0.0, 0.0])

func inverse*(f: Frame): Frame =
  let n = facing(f)
  result = Frame(x: [n.x[0], n.y[0], n.z[0]], y: [n.x[1], n.y[1], n.z[1]],
    z: [n.x[2], n.y[2], n.z[2]], at: [0.0, 0.0, 0.0])
  result.at = -turned(result, f.at)

func moved*(f: Frame; at: V): Frame =
  ## The same axes at another place.
  Frame(x: f.x, y: f.y, z: f.z, at: at)

func scaled*(f: Frame; by: V): Frame =
  ## Longer axes at the same place.
  Frame(x: f.x * by[0], y: f.y * by[1], z: f.z * by[2], at: f.at)

func turnBy*(x, y, z: float64): Frame =
  ## A turn in radians: about x, then y, then z.
  let (cx, sx) = (cos(x), sin(x))
  let (cy, sy) = (cos(y), sin(y))
  let (cz, sz) = (cos(z), sin(z))
  result = Frame(x: [cy * cz, cy * sz, -sy],
    y: [sx * cz * sy - cx * sz, sx * sz * sy + cx * cz, sx * cy],
    z: [cx * cz * sy + sx * sz, cx * sz * sy - sx * cz, cx * cy], at: [0.0, 0.0, 0.0])

func turnX*(angle: float64): Frame =
  Frame(x: [1.0, 0.0, 0.0], y: [0.0, cos(angle), sin(angle)], z: [0.0, -sin(angle), cos(angle)],
    at: [0.0, 0.0, 0.0])

func frame*(at: V; turn: V = [0.0, 0.0, 0.0]; size: V = [1.0, 1.0, 1.0]): Frame =
  ## Degrees about x, then y, then z.
  let t = turnBy(radians(turn[0]), radians(turn[1]), radians(turn[2]))
  result = t.scaled(size).moved(at)

func frame*(at, turn: V; size: float64): Frame = frame(at, turn, [size, size, size])

func standing*(at, up: V): Frame =
  ## With its y axis along `up`.
  let y = unit(up)
  let x = unit(cross((if abs(y[1]) > 0.95: [0.0, 0.0, 1.0] else: Up), y))
  result = Frame(x: x, y: y, z: cross(x, y), at: at)

func looking*(at, ahead: V; up: V = Up): Frame =
  ## With its z axis along `ahead`, and y near `up`.
  let z = unit(ahead)
  let x = unit(cross((if abs(dot(unit(up), z)) > 0.98: [0.0, 0.0, -1.0] else: up), z))
  result = Frame(x: x, y: cross(z, x), z: z, at: at)

# -----------------------------------------------------------------------------
# Curves and trails

proc curve*(formula: proc (t: float64; k: Kept): float64; numbers: seq[float64] = @[];
    points: seq[V] = @[]): Curve =
  Curve(formula: formula, kept: Kept(numbers: numbers, points: points))

proc at*(c: Curve; t: float64): float64 = max(c.formula(t, c.kept), c.least) / c.whole

proc shareOf*(c: Curve; whole, least: float64): Curve =
  ## The curve, never below `least`, as a share of `whole`.
  result = c
  result.whole = whole
  result.least = least

proc steady(t: float64; k: Kept): float64 = k.numbers[0]

proc level*(x: float64): Curve = curve(steady, @[x])
  ## The same all along.

proc trail*(formula: proc (t: float64; k: Kept): V; numbers: seq[float64] = @[];
    points: seq[V] = @[]): Trail =
  Trail(formula: formula, kept: Kept(numbers: numbers, points: points))

proc at*(t: Trail; share: float64): V = t.formula(share, t.kept)

proc bezier*(p: openArray[V]; t: float64): V =
  let n = 1 - t
  let (a, b, c, d) = (n * n * n, 3 * n * n * t, 3 * n * t * t, t * t * t)
  result = default(V)
  for i in 0..<3: result[i] = a * p[0][i] + b * p[1][i] + c * p[2][i] + d * p[3][i]

proc bent(t: float64; k: Kept): V = bezier(k.points, t)

proc bezier*(a, b, c, d: V): Trail = trail(bent, points = @[a, b, c, d])

proc fixed(t: float64; k: Kept): V = k.points[0]

proc always*(v: V): Trail = trail(fixed, points = @[v])

func lerp(a, b: V; t, from0, to: float64): V = mix(a, b, (t - from0) / (to - from0))

proc spline*(points: seq[V]; steps: int; closed = false): seq[V] =
  ## A smooth line through the points: `steps` + 1 places on it, or `steps` if it
  ## closes.
  let n = points.len
  func point(points: seq[V]; i: int; closed: bool): V =
    let n = points.len
    if closed: points[((i mod n) + n) mod n]
    elif i < 0: points[0] * 2 - points[1]
    elif i >= n: points[n - 1] * 2 - points[n - 2]
    else: points[i]
  func knot(a, b: V): float64 = max(1e-4, sqrt(size(a - b)))
  let spans = if closed: n else: n - 1
  result = @[]
  for i in 0..<(if closed: steps else: steps + 1):
    let along = float64(i) / float64(steps) * float64(spans)
    let o = min(int(floor(along)), spans - 1)
    let (a, b) = (point(points, o - 1, closed), point(points, o, closed))
    let (c, d) = (point(points, o + 1, closed), point(points, o + 2, closed))
    let t1 = knot(a, b)
    let t2 = t1 + knot(b, c)
    let t3 = t2 + knot(c, d)
    let t = mix(t1, t2, along - float64(o))
    let (ab, bc, cd) = (lerp(a, b, t, 0, t1), lerp(b, c, t, t1, t2), lerp(c, d, t, t2, t3))
    result.add lerp(lerp(ab, bc, t, 0, t2), lerp(bc, cd, t, t1, t3), t, t1, t2)

proc spline*(points: seq[V]): seq[V] = spline(points, (points.len - 1) * 8)

# -----------------------------------------------------------------------------
# Noise

func hash(x, y, z: int): float64 =
  var h = (cast[uint32](int32(x)) * 374761393'u32) xor (cast[uint32](int32(y)) * 668265263'u32) xor
    (cast[uint32](int32(z)) * 0x4bf19f61'u32)
  h = (h xor (h shr 13)) * 0x41c64e6d'u32
  result = float64(h xor (h shr 16)) / 4294967296.0

func noise*(x, y, z: float64): float64 =
  ## 0 to 1, with bumps one unit apart.
  let (i, j, k) = (int(floor(x)), int(floor(y)), int(floor(z)))
  let (a, b, c) = (x - floor(x), y - floor(y), z - floor(z))
  result = mix(
    mix(mix(hash(i, j, k), hash(i + 1, j, k), a),
      mix(hash(i, j + 1, k), hash(i + 1, j + 1, k), a), b),
    mix(mix(hash(i, j, k + 1), hash(i + 1, j, k + 1), a),
      mix(hash(i, j + 1, k + 1), hash(i + 1, j + 1, k + 1), a), b), c)
