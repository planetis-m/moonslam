## Solid things as distances: balls, eggs, limbs and the like that melt into one
## another. Below 0 is inside.

import vectors

type
  Field* = object
    ## A number for every place.
    formula: proc (p: V; k: Kept): float64
    kept: Kept
    inner: Frame               ## from the world into its own frame
    isTurned: bool
    isSet*: bool

  Melt* {.pure.} = enum
    Joins, Cuts, Keeps         ## `Keeps` leaves only what is inside both

  PieceKind* {.pure.} = enum
    Ball, Egg, Limb, Block, Ring, Can, Own

  Piece* = object
    kind*: PieceKind
    melt*: Melt
    bone*: int
    k*: float64                ## how softly it melts
    low*, high*: V             ## a box around it
    a, b: V                    ## the middle and the half axes, or both ends of a limb
    r0, r1, soft, tall, wide: float64
    turn: Frame                ## from the world's directions to its own
    isTurned: bool
    inner: Frame
    isInner: bool
    own: Field

  Solid* = object
    pieces*: seq[Piece]
    relief*: Field             ## what is added near the skin, if it is set

# -----------------------------------------------------------------------------
# Fields

proc field*(formula: proc (p: V; k: Kept): float64; numbers: seq[float64] = @[];
    points: seq[V] = @[]): Field =
  Field(formula: formula, kept: Kept(numbers: numbers, points: points), inner: Here, isSet: true)

proc nothing(p: V; k: Kept): float64 = 0.0

proc noField*(): Field = Field(formula: nothing, inner: Here)
  ## Not set.

proc at*(f: Field; p: V): float64 =
  f.formula((if f.isTurned: f.inner * p else: p), f.kept)

func within*(f: Field; inner: Frame): Field =
  ## The same field in a frame; `inner` goes from the world into it.
  result = f
  if f.isSet and inner != Here:
    result.inner = if f.isTurned: f.inner * inner else: inner
    result.isTurned = true

proc along(p: V; k: Kept): float64 = dot(k.points[0], p)

proc towards*(way: V): Field = field(along, points = @[unit(way)])

proc turning(p: V; k: Kept): float64 =
  let s = p - k.points[0]
  result = arctan2(dot(s, k.points[1]), dot(s, k.points[2])) * k.numbers[0]

proc staves*(at, axis: V; n: float64): Field =
  ## Round an axis.
  let way = unit(axis)
  let x = unit(cross(way, (if abs(way[1]) > 0.9: [1.0, 0.0, 0.0] else: Up)))
  result = field(turning, @[n], @[at, x, cross(way, x)])

proc distance(p: V; k: Kept): float64 = size(p - k.points[0])

proc rings*(at: V): Field = field(distance, points = @[at])

proc alongLimb(p: V; k: Kept): float64 =
  ## The points: all joints, then the ways between them, then the ways halfway
  ## between two of those.
  let sides = k.points.len div 3
  template joint(i: int): V = k.points[i]
  template way(i: int): V = k.points[sides + 1 + i]
  template halfway(i: int): V = k.points[2 * sides + 1 + i]
  proc far(p, a, way: V; s: float64): float64 =
    s + (p[0] - a[0]) * way[0] + (p[1] - a[1]) * way[1] + (p[2] - a[2]) * way[2]
  let soft = k.numbers[0]
  result = far(p, joint(0), way(0), k.numbers[1])
  for i in 1..<sides:
    result = mix(result, far(p, joint(i), way(i), k.numbers[1 + i]),
      smooth(-soft, soft, dot(p - joint(i), halfway(i - 1))))

proc alongLimb*(joints: seq[V]; soft = 0.12): Field =
  ## How far along the joints.
  let sides = joints.len - 1
  var points = joints
  var numbers = @[soft, 0.0]
  for i in 0..<sides:
    points.add unit(joints[i + 1] - joints[i])
    numbers.add numbers[i + 1] + size(joints[i + 1] - joints[i])
  for i in 1..<sides: points.add unit(points[sides + 1 + i] + points[sides + i])
  result = field(alongLimb, numbers, points)

proc slope*(f: Field; p: V; d: float64): V =
  ## Which way it climbs, also where it jumps.
  let middle = f.at(p)
  result = default(V)
  for i in 0..<3:
    var (a, b) = (p, p)
    a[i] = p[i] + d
    b[i] = p[i] - d
    let (e, t) = (f.at(a), f.at(b))
    result[i] = (if abs(e - 2 * middle + t) < 0.1: (e - t) * 0.5
      elif abs(e - middle) < abs(middle - t): e - middle
      else: middle - t) / d

# -----------------------------------------------------------------------------
# Pieces

func eggAt(p, half: V): float64 =
  let (x, y, z) = (p[0] * p[0], p[1] * p[1], p[2] * p[2])
  let (a, b, c) = (half[0] * half[0], half[1] * half[1], half[2] * half[2])
  let u = sqrt(x / a + y / b + z / c)
  let d = sqrt(x / (a * a) + y / (b * b) + z / (c * c))
  result = if d < 1e-6: -min(half[0], min(half[1], half[2])) else: u * (u - 1) / d

func limbAt(p, a, b: V; r0, r1: float64): float64 =
  let (x, y, z) = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
  let long0 = x * x + y * y + z * z
  let long = if long0 == 0: 1e-6 else: long0
  let u = r0 - r1
  let d = long - u * u
  let f = 1 / long
  let (px, py, pz) = (p[0] - a[0], p[1] - a[1], p[2] - a[2])
  let g = px * x + py * y + pz * z
  let h = g - long
  let (vx, vy, vz) = (px * long - x * g, py * long - y * g, pz * long - z * g)
  let away = vx * vx + vy * vy + vz * vz
  let (s, e) = (g * g * long, h * h * long)
  let edge = signOf(u) * u * u * away
  result = if signOf(h) * d * e > edge: sqrt(away + e) * f - r1
    elif signOf(g) * d * s < edge: sqrt(away + s) * f - r0
    else: (sqrt(away * d * f) + g * u) * f - r0

func canAt(p: V; high, low, top, soft, wide: float64): float64 =
  let r = size(p[0], p[2] / wide)
  let slope = top - low
  let steep = 2 * high
  let i = r - min(r, if p[1] < 0: low else: top)
  let a = abs(p[1]) - high
  let o = within(((top - r) * slope + (high - p[1]) * steep) / (slope * slope + steep * steep))
  let h = r - top + slope * o
  let g = p[1] - high + steep * o
  result = (if h < 0 and a < 0: -1.0 else: 1.0) * sqrt(min(i * i + a * a, h * h + g * g)) - soft

proc at*(e: Piece; place: V): float64 =
  var p = if e.isInner: e.inner * place else: place
  if e.kind notin {Limb, Own}:
    p = p - e.a
    if e.isTurned: p = turned(e.turn, p)
  case e.kind
  of Ball: result = sqrt(p[0] * p[0] + p[1] * p[1] + p[2] * p[2]) - e.r0
  of Egg: result = eggAt(p, e.b)
  of Limb: result = limbAt(p, e.a, e.b, e.r0, e.r1)
  of Block:
    let (x, y, z) = (abs(p[0]) - e.b[0], abs(p[1]) - e.b[1], abs(p[2]) - e.b[2])
    result = size(max(x, 0), max(y, 0), max(z, 0)) + min(max(x, max(y, z)), 0) - e.soft
  of Ring:
    result = (size(size(p[0], p[2] / e.wide) - e.r0, p[1] / e.tall) - e.r1) * min(1, e.tall)
  of Can: result = canAt(p, e.b[0], e.r0, e.r1, e.soft, e.wide)
  of Own: result = e.own.at(p)

func around(at: V; r: float64): (V, V) = (at - [r, r, r], at + [r, r, r])

proc ballPiece*(at: V; r: float64): Piece =
  let (low, high) = around(at, r)
  result = Piece(kind: Ball, a: at, r0: r, low: low, high: high)

proc eggPiece*(at, half: V): Piece =
  let (low, high) = around(at, max(half[0], max(half[1], half[2])))
  result = Piece(kind: Egg, a: at, b: half, low: low, high: high)

proc limbPiece*(a, b: V; r0, r1: float64): Piece =
  let r = max(r0, r1)
  result = Piece(kind: Limb, a: a, b: b, r0: r0, r1: r1,
    low: [min(a[0], b[0]) - r, min(a[1], b[1]) - r, min(a[2], b[2]) - r],
    high: [max(a[0], b[0]) + r, max(a[1], b[1]) + r, max(a[2], b[2]) + r])

proc blockPiece*(at, half: V; round: float64): Piece =
  let r = min(round, min(half[0], min(half[1], half[2])))
  let (low, high) = around(at, size(half))
  result = Piece(kind: Block, a: at, b: half - [r, r, r], soft: r, low: low, high: high)

proc ringPiece*(at: V; r, thick, tall, wide: float64): Piece =
  let (low, high) = around(at, (r + thick * max(1, tall)) * max(1, wide))
  result = Piece(kind: Ring, a: at, r0: r, r1: thick, tall: tall, wide: wide, low: low, high: high)

proc canPiece*(at: V; half, bottom, top, round, wide: float64): Piece =
  let s = min(round, min(half * 0.95, max(bottom, top) * 0.95))
  let (low, high) = around(at, size(half, max(bottom, top) * max(1, wide)))
  result = Piece(kind: Can, a: at, b: [half - s, 0.0, 0.0], r0: max(0, bottom - s),
    r1: max(0, top - s), soft: s, wide: wide, low: low, high: high)

proc ownPiece*(f: Field; low, high: V): Piece = Piece(kind: Own, own: f, low: low, high: high)

proc turn*(e: var Piece; degrees: V) =
  if degrees != [0.0, 0.0, 0.0]:
    # The rows of the turn: from the world into the piece.
    e.turn = inverse(frame([0.0, 0.0, 0.0], degrees))
    e.isTurned = true

proc place*(e: var Piece; frame, inner: Frame) =
  ## It was made in the frame; `inner` is the way back.
  e.inner = inner
  e.isInner = true
  var (low, high): (V, V) = ([Inf, Inf, Inf], [-Inf, -Inf, -Inf])
  for i in 0..<8:
    let p = frame * [(if (i and 1) == 0: e.low[0] else: e.high[0]),
      (if (i and 2) == 0: e.low[1] else: e.high[1]), (if (i and 4) == 0: e.low[2] else: e.high[2])]
    for k in 0..<3:
      low[k] = min(low[k], p[k])
      high[k] = max(high[k], p[k])
  e.low = low
  e.high = high

# -----------------------------------------------------------------------------
# Solids

func melted*(d, e, k: float64; melt: Melt): float64 =
  ## `d` with a piece added that is `e` away.
  if melt == Joins:
    let s = max(k - abs(d - e), 0) / k
    result = min(d, e) - s * s * k * 0.25
  else:
    let f = if melt == Cuts: -e else: e
    let s = max(k - abs(d - f), 0) / k
    result = max(d, f) + s * s * k * 0.25

proc at*(s: Solid; p: V): float64 =
  result = 1e3
  for e in s.pieces: result = melted(result, e.at(p), e.k, e.melt)
  if s.relief.isSet and result < 0.12: result += s.relief.at(p)

proc at*(s: Solid; p: V; picks: seq[int]): float64 =
  ## Only with some of its pieces.
  result = 1e3
  for i in picks: result = melted(result, s.pieces[i].at(p), s.pieces[i].k, s.pieces[i].melt)
  if s.relief.isSet and result < 0.12: result += s.relief.at(p)
