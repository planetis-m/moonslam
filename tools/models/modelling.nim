## Building shapes from code: sheets of vertices, tubes and balls with the ink
## data that the shaders read.

import std/math
import kit/geometry
import ../../gfx/shapes

type
  SurfacePoint* = object
    ## A vertex, to be packed.
    p*, n*: Vec3
    grain*: Vec3 = Vec3(x: 0, y: 1, z: 0)  ## which way the hatching climbs
    h*: float32                 ## height for the hatching
    seam*: float32 = 9          ## distance to a seam
    u*, v*: float32

  Modeller* = object
    ink*, piece*: int           ## what the next vertices belong to
    shape*: Shape

  Plain* = object
    ## Without ink data; the game finds its lines, see `plainShape`.
    places*, normals*: seq[Vec3]
    triangles*: seq[uint32]

proc corner*(p, n: Vec3; h = 0'f32; u = 0'f32; v = 0'f32): SurfacePoint =
  SurfacePoint(p: p, n: n, h: h, u: u, v: v)

func whole(x, top: float32): int = int(clamp(x, -1, 1) * top)

func packed*(n: Vec3): array[4, int16] =
  [int16(whole(n.x, 32767)), int16(whole(n.y, 32767)), int16(whole(n.z, 32767)), 0'i16]

proc add*(m: var Modeller; c: SurfacePoint): uint32 {.discardable.} =
  result = uint32(m.shape.vertices.len)
  add m.shape.vertices, Vertex(position: c.p,
    normal: c.n.packed,
    climb: [int8(whole(c.grain.x, 127)), int8(whole(c.grain.y, 127)),
      int8(whole(c.grain.z, 127)), 127'i8],
    ink: vec4(c.h, c.seam, c.u, c.v),
    part: [uint8(m.ink), uint8(m.piece), 127'u8, 0'u8])

proc triangle*(m: var Modeller; a, b, c: uint32) =
  add m.shape.triangles, a
  add m.shape.triangles, b
  add m.shape.triangles, c

proc quad*(m: var Modeller; a, b, c, d: uint32) =
  triangle m, a, b, c
  triangle m, a, c, d

proc join*(m: var Modeller; first: uint32; across, down: int; wrap = false;
    flip = false) =
  ## Triangles between `across` x `down` vertices, added row by row.
  let columns = if wrap: across else: across - 1
  for r in 0..<down - 1:
    for c in 0..<columns:
      let a = first + uint32(r * across + c)
      let b = first + uint32(r * across + (c + 1) mod across)
      let (d, e) = (b + uint32(across), a + uint32(across))
      if flip: quad m, a, e, d, b
      else: quad m, a, b, d, e

proc unit(a: Vec3): Vec3 =
  ## The one in `rig/maths` rounds otherwise.
  safeNormalize(a, a, 1e-9)

proc tube*(m: var Modeller; lift: float32; a, b: Vec3; r: float32; ink: int;
    sides = 5) =
  ## An open pipe from `a` to `b`. `lift` is added to every height.
  m.ink = ink
  let way = unit(b - a)
  let side = unit(cross(way,
    if abs(way.y) > 0.9: vec3(1, 0, 0) else: vec3(0, 1, 0)))
  let up = cross(way, side)
  let first = uint32(m.shape.vertices.len)
  for end0 in 0..1:
    let at = if end0 == 1: b else: a
    for i in 0..<sides:
      let turn = float32(i) / float32(sides) * float32(2 * PI)
      let n = side * cos(turn) + up * sin(turn)
      add m, corner(at + n * r + vec3(0, lift, 0), n, float32(end0),
        float32(end0))
  m.join(first, sides, 2, wrap = true)

proc ball*(m: var Modeller; lift: float32; at, size: Vec3; across, down: int;
    ink: int; first = 0'f32; last = 1'f32) =
  ## A squashed ball, or the part of it from `first` to `last` of the way up.
  m.ink = ink
  let start = uint32(m.shape.vertices.len)
  for o in 0..<down:
    let v = float32(o) / float32(down - 1)
    let up = (first + (last - first) * v) * float32(PI)
    for i in 0..<across:
      let turn = float32(i) / float32(across) * float32(2 * PI)
      let d = vec3(sin(up) * sin(turn) * size.x, -cos(up) * size.y,
        sin(up) * cos(turn) * size.z)
      add m, corner(at + d + vec3(0, lift, 0),
        unit(vec3(d.x / size.x / size.x, d.y / size.y / size.y,
          d.z / size.z / size.z)), d.y, turn, v)
  m.join(start, across, down, wrap = true)

proc slab*(m: var Modeller; lift: float32; outline: openArray[(float32, float32)];
    half: float32; ink: int; at: Vec3) =
  ## A flat board with this outline, `2 * half` thick.
  m.ink = ink
  let count = outline.len
  var (cx, cy) = (0'f32, 0'f32)
  for (x, y) in outline:
    cx += x / float32(count)
    cy += y / float32(count)
  for side in [1'f32, -1'f32]:
    let n = vec3(0, 0, side)
    let z = at.z + half * side
    let middle = m.add corner(vec3(cx + at.x, cy + at.y + lift, z), n, cy, cx,
      cy)
    for (x, y) in outline:
      add m, corner(vec3(x + at.x, y + at.y + lift, z), n, y, x, y)
    for i in 0..<count:
      let (a, b) = (middle + 1 + uint32(i), middle + 1 + uint32((i + 1) mod count))
      if side > 0: triangle m, middle, a, b
      else: triangle m, middle, b, a
  for i in 0..<count:
    let (ax, ay) = outline[i]
    let (bx, by) = outline[(i + 1) mod count]
    let n = unit(vec3(by - ay, ax - bx, 0))
    let (front, back) = (at.z + half, at.z - half)
    let y = at.y + lift
    let first = m.add corner(vec3(ax + at.x, ay + y, front), n, 1, 99)
    add m, corner(vec3(ax + at.x, ay + y, back), n, -1, 99)
    add m, corner(vec3(bx + at.x, by + y, back), n, -1, 99)
    add m, corner(vec3(bx + at.x, by + y, front), n, 1, 99)
    quad m, first, first + 1, first + 2, first + 3

proc finished*(m: Modeller): Shape =
  ## The shape; its hull is the whole of it.
  result = m.shape
  result.hull = m.shape.triangles
