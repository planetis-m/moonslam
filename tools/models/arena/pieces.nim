## Plain building pieces of the arena: boards with chamfered edges, turned columns,
## bent balls and pipes.

import ".."/[meshes, outlines, vectors]

type
  Bulge* = proc (p: V; turn, up: float64; k: Kept): V
    ## Moves a place of a ball; the angles are in radians, `up` from below.

func same0(p: V; turn, up: float64; k: Kept): V = p

proc board*(m: var Mesh; outline: seq[Loop]; half, chamfer: float64; on: Frame; back = false) =
  ## A board `2 * half` thick. Every loop that runs the other way is a hole in the one
  ## before it. Without `back` only the front has a chamfer.
  let normals = facing(on)
  proc put(m: var Mesh; on, normals: Frame; x, y, z: float64; n: V; edge: float64): int =
    let isFlat = abs(n[1]) > 0.98
    m.add Corner(p: on * [x, y, z], n: unit(turned(normals, n)),
      climb: unit(turned(normals, (if isFlat: [0.0, 0.0, 1.0] else: Up))),
      h: (if isFlat: z else: y), u: x, v: y, edge: edge)
  var inner: seq[Loop] = @[]
  for l in outline:
    var own: Loop = @[]
    func across(a, b: Spot): Spot =
      let (x, y) = (b[1] - a[1], a[0] - b[0])
      let long = size(x, y)
      let whole = if long == 0: 1.0 else: long
      [x / whole, y / whole]
    for i in 0..<l.len:
      let p = l[i]
      let s = across(l[(i + l.len - 1) mod l.len], p)
      let c = across(p, l[(i + 1) mod l.len])
      let k = chamfer / max(0.3, 1 + s[0] * c[0] + s[1] * c[1])
      own.add [p[0] - (s[0] + c[0]) * k, p[1] - (s[1] + c[1]) * k]
    inner.add own
  let sides = if back: 2 else: 1
  var first = 0
  while first < outline.len:
    var stop = first + 1
    while stop < outline.len and area(outline[stop]) < 0: inc stop
    var holes: seq[Loop] = @[]
    var all: Loop = inner[first]
    for i in first + 1..<stop:
      holes.add inner[i]
      for p in inner[i]: all.add p
    let faces = triangulated(inner[first], holes)
    for s in 0..<sides:
      let way = if s == 0: 1.0 else: -1.0
      let start = m.corners.len
      for p in all: discard put(m, on, normals, p[0], p[1], half * way, [0.0, 0.0, way], 0)
      for t in 0..<faces.len div 3:
        let (a, b, c) = (start + faces[t * 3], start + faces[t * 3 + 1], start + faces[t * 3 + 2])
        if s == 0: triangle m, a, b, c
        else: triangle m, a, c, b
    first = stop
  for i in 0..<outline.len:
    let l = outline[i]
    for k in 0..<l.len:
      let j = (k + 1) mod l.len
      let (a, b, c, d) = (l[k], l[j], inner[i][k], inner[i][j])
      let long0 = size(b[0] - a[0], b[1] - a[1])
      let long = if long0 == 0: 1.0 else: long0
      let (nx, ny) = ((b[1] - a[1]) / long, (a[0] - b[0]) / long)
      let low = if back: chamfer - half else: -half
      let n: V = [nx, ny, 0.0]
      let start = m.corners.len
      discard put(m, on, normals, a[0], a[1], low, n, 0)
      discard put(m, on, normals, b[0], b[1], low, n, 0)
      discard put(m, on, normals, b[0], b[1], half - chamfer, n, 0)
      discard put(m, on, normals, a[0], a[1], half - chamfer, n, 0)
      quad m, start, start + 1, start + 2, start + 3
      for s in 0..<sides:
        let way = if s == 0: 1.0 else: -1.0
        let n: V = [nx, ny, way]
        let e = m.corners.len
        discard put(m, on, normals, a[0], a[1], (half - chamfer) * way, n, 0.9)
        discard put(m, on, normals, b[0], b[1], (half - chamfer) * way, n, 0.9)
        discard put(m, on, normals, d[0], d[1], half * way, n, 0.9)
        discard put(m, on, normals, c[0], c[1], half * way, n, 0.9)
        if s == 0: quad m, e, e + 1, e + 2, e + 3
        else: quad m, e, e + 3, e + 2, e + 1

proc column*(m: var Mesh; x, z: float64; profile: seq[Spot]; sides: int; looks: seq[Ink]) =
  ## Turned round y at `x`, `z`, with sharp edges. One look for each step of the
  ## profile, or the same for all.
  for o in 0..<profile.len - 1:
    let (s, c) = (profile[o][0], profile[o][1])
    let (l, u) = (profile[o + 1][0], profile[o + 1][1])
    let d = unit([u - c, s - l, 0.0])
    let isSmall = size(l - s, u - c) < 0.16
    m.look = looks[min(o, looks.len - 1)]
    let first = m.corners.len
    for row in 0..1:
      let (r, y) = if row == 1: (l, u) else: (s, c)
      for i in 0..sides:
        let turn = float64(i) / float64(sides) * Tau
        m.add Corner(p: [x + r * sin(turn), y, z + r * cos(turn)],
          n: [d[0] * sin(turn), d[1], d[0] * cos(turn)], h: y,
          climb: [-d[1] * sin(turn), d[0], -d[1] * cos(turn)], u: turn * profile[0][0], v: y,
          edge: (if isSmall: 0.9 else: 0.0))
    m.join first, sides + 1, 2

proc lump*(m: var Mesh; at, half: V; across, down, ink: int; bulge: Bulge = same0;
    kept = Kept()) =
  ## A ball, or what `bulge` makes of it, as the next part of the mesh.
  m.look = Ink(ink: ink, piece: m.look.piece + 1)
  proc spot(at, half: V; turn, up: float64; bulge: Bulge; kept: Kept): V =
    bulge([sin(up) * sin(turn) * half[0], -cos(up) * half[1], sin(up) * cos(turn) * half[2]], turn,
      up, kept) + at
  let first = m.corners.len
  for r in 0..<down:
    for i in 0..<across:
      let turn = float64(i) / float64(across) * Tau
      let up = float64(r) / float64(down - 1) * PI
      let tiny = 0.02
      let near = min(PI - 0.02, max(0.02, up))
      let p = spot(at, half, turn, up, bulge, kept)
      let x = spot(at, half, turn + tiny, near, bulge, kept) -
        spot(at, half, turn - tiny, near, bulge, kept)
      let y = spot(at, half, turn, near + tiny, bulge, kept) -
        spot(at, half, turn, near - tiny, bulge, kept)
      m.add Corner(p: p, n: unit(cross(x, y)), h: p[1], climb: unit(y), u: turn, v: up)
  m.join first, across, down, wrap = true

proc pipe*(m: var Mesh; path: Trail; r: Curve; across, down, ink: int) =
  ## An open pipe as the next part of the mesh.
  m.look = Ink(ink: ink, piece: m.look.piece + 1)
  var long = 0.0
  for i in 0..<8: long += size(path.at(float64(i + 1) / 8) - path.at(float64(i) / 8))
  let first = m.corners.len
  for row in 0..<down:
    let s = float64(row) / float64(down - 1)
    let middle = path.at(s)
    let way = unit(path.at(min(1, s + 0.02)) - path.at(max(0, s - 0.02)))
    let x = unit(cross(way, (if abs(way[2]) > 0.9: [1.0, 0.0, 0.0] else: [0.0, 0.0, 1.0])))
    let y = cross(x, way)
    for i in 0..<across:
      let turn = float64(i) / float64(across) * Tau
      let n = x * cos(turn) + y * sin(turn)
      m.add Corner(p: middle + n * r.at(s), n: n, h: s * long, climb: way, u: turn, v: s)
  m.join first, across, down, wrap = true, flip = true

proc dropEmpty*(m: var Mesh) =
  ## Without the triangles that have two corners at the same place.
  func same(a, b: Corner): bool =
    let d = a.p - b.p
    abs(d[0]) + abs(d[1]) + abs(d[2]) < 1e-6
  let old = m.triangles
  m.triangles = @[]
  for t in 0..<old.len div 3:
    let (a, b, c) = (old[t * 3], old[t * 3 + 1], old[t * 3 + 2])
    if not same(m.corners[a], m.corners[b]) and not same(m.corners[b], m.corners[c]) and
        not same(m.corners[c], m.corners[a]): triangle m, a, b, c
