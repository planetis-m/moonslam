## Points, directions and speeds on the floor, and what can be asked about lines
## and circles there. Heights are separate numbers.

import std/math

type
  Point* {.plugin: "std/deps/avoidtemps".} = object
    x*, z*: float32

  Relative* = object
    ## A point seen from a ray: how far along it, and how far beside it.
    along*, side*: float32

const
  Pi*: float32 = 3.14159265
  Far*: float32 = 1e9         ## what a ray that hits nothing gives
  Forward* = Point(x: 0, z: -1)

template degrees*(angle: float32): float32 = angle * (3.14159265'f32 / 180)

func point*(x, z: float32): Point = Point(x: x, z: z)

func `+`*(a, b: Point): Point = Point(x: a.x + b.x, z: a.z + b.z)
func `-`*(a, b: Point): Point = Point(x: a.x - b.x, z: a.z - b.z)
func `-`*(a: Point): Point = Point(x: -a.x, z: -a.z)
  ## Also the same place on the other team's half.
func `*`*(a: Point; k: float32): Point = Point(x: a.x * k, z: a.z * k)

func `+=`*(a: var Point; b: Point) =
  a.x += b.x
  a.z += b.z

func `-=`*(a: var Point; b: Point) =
  a.x -= b.x
  a.z -= b.z

func `*=`*(a: var Point; k: float32) =
  a.x *= k
  a.z *= k

func dot*(a, b: Point): float32 = a.x * b.x + a.z * b.z
func length*(a: Point): float32 = sqrt(a.dot(a))
func distance*(a, b: Point): float32 = length(a - b)

func within*(a, b: Point; r: float32): bool =
  ## Whether they are at most `r` apart. Never for a negative `r`.
  let d = a - b
  result = r >= 0 and d.dot(d) <= r * r

func offset*(p, dir: Point; dist: float32): Point = p + dir * dist
func lerp*(a, b: Point; t: float32): Point = a + (b - a) * t

func normalized*(a: Point; fallback = Forward): Point =
  let n = a.length
  result = if n > 1e-6: a * (1 / n) else: fallback

func direction*(a, b: Point; fallback = Forward): Point = normalized(b - a, fallback)
  ## From `a` to `b`.

func perpendicular*(a: Point): Point = Point(x: a.z, z: -a.x)

func reflected*(dir, normal: Point): Point =
  ## `dir` bounced off a surface it runs into; unchanged when it leaves it.
  let into = dir.dot(normal)
  result = if into < 0: normalized(dir - normal * (into * 2)) else: dir

# Angles. A heading of 0 looks along z.

func heading*(a: Point): float32 = arctan2(a.x, a.z)
func headingDir*(angle: float32): Point = Point(x: sin(angle), z: cos(angle))

func rotated*(a: Point; angle: float32): Point =
  let c = cos(angle)
  let s = sin(angle)
  result = Point(x: a.x * c + a.z * s, z: a.z * c - a.x * s)

func turnAngle*(a, b: Point): float32 = arctan2(a.z * b.x - a.x * b.z, a.dot(b))
  ## From `a` to `b`, with its sign.

func angleDelta*(a, b: float32): float32 =
  ## The shorter turn from heading `a` to heading `b`.
  result = (b - a) mod (Pi * 2)
  if result > Pi: result -= Pi * 2
  elif result < -Pi: result += Pi * 2

# Lines and circles

func relative*(origin, dir, p: Point): Relative =
  let d = p - origin
  result = Relative(along: d.dot(dir), side: d.dot(perpendicular(dir)))

func nearestOnSegment*(a, b, p: Point): Point =
  let way = b - a
  let square = way.dot(way)
  var t: float32 = 0
  if square > 1e-6: t = clamp((p - a).dot(way) / square, 0, 1)
  result = a + way * t

func segmentDistance*(p, a, b: Point): float32 = distance(p, nearestOnSegment(a, b, p))

func segmentsCross*(a, b, c, d: Point): bool =
  func side(a, b, p: Point): float32 {.nimcall.} = (p - a).dot(perpendicular(b - a))
  result = side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0

func rayCircle*(p, dir, center: Point; r: float32): float32 =
  ## How far along the ray the circle begins: 0 from inside, `Far` for a miss.
  let d = p - center
  let along = d.dot(dir)
  let outside = d.dot(d) - r * r
  if along >= 0: result = Far
  elif outside <= 0: result = 0
  else:
    let square = along * along - outside
    result = if square < 0: Far else: -along - sqrt(square)

# Numbers

func unit*(x: float32): float32 {.inline.} = clamp(x, 0, 1)

func mix*(a, b, share: float32): float32 {.inline.} = a + (b - a) * share

func fraction*(x: float32): float32 {.inline.} = x - floor(x)

func smooth*(t: float32): float32 =
  ## From 0 to 1, slow at both ends.
  let c = clamp(t, 0, 1)
  result = c * c * (3 - 2 * c)

func smoother*(t: float32): float32 {.inline.} =
  ## The same, with no acceleration at the ends either.
  let c = clamp(t, 0, 1)
  result = c * c * c * (c * (6 * c - 15) + 10)
