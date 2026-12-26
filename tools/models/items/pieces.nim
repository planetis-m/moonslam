## What the items share: their moving parts, the patterns on them, oval tubs and
## fabric with a folded hem.

import kit/geometry
import ../../../gfx/shapes
import ".."/[forms, meshes, outlines, vectors]

export Shape, forms, meshes, outlines, vectors

type
  Pattern* {.pure.} = enum
    ## The parts that what is sewn, cooked or cast has: each is drawn in its own way.
    Plain, Cloth, Back, Pack, Flap, Gingham, Dots, Stripes, Gores, Letter, Lid, Vest, Sole, Bun,
    Sock, Patch

  Ring* = object
    ## An oval round y.
    wide*, deep*, high*: float64
    ahead*: float64            ## how far its middle is moved along z

  Hem* {.pure.} = enum
    Start, Stop, Left, Right   ## where v is 0 or 1, and where u is 0 or 1

  Stitch = object
    p, n, a, b: V              ## its place and normal; how it changes with u and v
    u, v: float64

const
  AllHems = {Start, Stop, Left, Right}

template ink*(paint: int; pattern: Pattern): Ink = ink(paint, ord(pattern))

template look*[P: enum](paint: P; pattern: Pattern): Ink = ink(ord(paint), pattern)

proc partBones*(places: openArray[V]): seq[ShapeBone] =
  ## The item itself and its moving parts, which sit on it.
  result = @[ShapeBone(name: "part0", parent: -1, at: vec3(0, 0, 0))]
  for i in 0..<places.len:
    let p = places[i]
    result.add ShapeBone(name: "part" & $(i + 1), parent: 0,
      at: vec3(float32(p[0]), float32(p[1]), float32(p[2])))

template moving*(m: var Mesh; part: int; body: untyped) =
  ## What `body` adds belongs to a moving part.
  let since = mark(m)
  body
  m.regrip since, grip(part)

func rounder*(x, e: float64): float64 = signOf(x) * pow(abs(x), e)
  ## Of a sine or cosine: below 1 the oval gets corners.

func ring*(wide, deep, high: float64; ahead = 0.0): Ring =
  Ring(wide: wide, deep: deep, high: high, ahead: ahead)

proc tub*(m: var Mesh; rings: openArray[Ring]; n: int; e = 1.0) =
  ## From ring to ring, from below. With `e` below 1 it is squarer.
  let since = mark(m)
  for r in rings:
    for i in 0..n:
      let turn = float64(i) / float64(n) * Tau
      m.add Corner(p: [r.wide * rounder(sin(turn), e), r.high,
        r.ahead + r.deep * rounder(cos(turn), e)], n: Up, h: r.high, u: turn, v: r.high)
  m.join since.corners, n + 1, rings.len
  m.relax since
  m.closeSeam since.corners, n + 1, rings.len

proc fabric*[S: Surface](m: var Mesh; s: S; nu, nv: int; thick: float64; hems = AllHems;
    back = NoInk; dark = 0.7; wide = 1.0; long = 1.0; closed = false) =
  ## A surface with two sides and a flat hem where it ends. `dark` is how open its
  ## back is, `wide` and `long` its size for the pattern. `closed`: u comes back to
  ## its start.
  let tiny = 0.001
  let half = thick / 2
  let own = m.look
  let across = if closed: nu + 1 else: nu
  proc spotAt(s: S; u, v: float64; closed: bool): V =
    s.spot((if closed: u - floor(u) else: within(u)), within(v))
  let far = size(spotAt(s, 0.5, 1, closed) - spotAt(s, 0.5, 0, closed))
  var all: seq[Stitch] = @[]
  for r in 0..<nv:
    for i in 0..<across:
      let (u, v) = (float64(i) / float64(across - 1), float64(r) / float64(nv - 1))
      let a = spotAt(s, u + tiny, v, closed) - spotAt(s, u - tiny, v, closed)
      let b = spotAt(s, u, v + tiny, closed) - spotAt(s, u, v - tiny, closed)
      all.add Stitch(p: spotAt(s, u, v, closed), n: unit(cross(a, b)), a: unit(a), b: unit(b), u: u,
        v: v)
  proc put(m: var Mesh; t: Stitch; n: V; half, far, wide, long, open: float64): int =
    m.add Corner(p: t.p + n * half, n: n, h: t.v * far, climb: t.b, u: t.u * wide, v: t.v * long,
      open: open)
  for side in [1.0, -1.0]:
    if side < 0 and back != NoInk: m.look = back
    let first = m.corners.len
    for t in all:
      discard put(m, t, t.n * side, half, far, wide, long, (if side > 0: 1.0 else: dark))
    m.join first, across, nv, flip = side < 0
  m.look = own
  for hem in Hem:
    if hem in hems:
      let isRow = hem in {Start, Stop}
      let count = if isRow: across else: nv
      let first = m.corners.len
      for row in 0..2:
        for k in 0..<count:
          let t = all[case hem
            of Start: k
            of Stop: k + across * (nv - 1)
            of Left: k * across
            of Right: k * across + across - 1]
          let outwards = (if isRow: t.b else: t.a) * (if hem in {Start, Left}: -1.0 else: 1.0)
          let n = if row == 0: t.n elif row == 1: outwards else: -t.n
          discard put(m, t, n, half, far, wide, long, 1)
      m.join first, count, 3, flip = hem in {Stop, Left}
