## The mesh a generator fills: corners with the ink data the shaders read, and
## triangles between them.

import kit/geometry
import ../../gfx/shapes
import vectors

type
  Ink* = object
    ## The ink a corner has and the part it belongs to.
    ink*, piece*: int

  Grip* = object
    ## The bones that hold a corner, and how firmly.
    bones*: array[4, int]
    weights*: array[4, float64] = [1.0, 0, 0, 0]

  Corner* = object
    p*, n*: V
    climb*: V = [0.0, 1.0, 0.0]  ## which way the hatching climbs
    h*: float64                  ## height for the hatching
    u*, v*: float64
    seam*: float64 = 9           ## distance to a seam
    open*: float64 = 1           ## how little is hollow around it
    pen*: float64 = 0.5          ## how hard the pen presses
    edge*: float64               ## how worn
    grip*: Grip
    look*: Ink                   ## set when it is added

  Mesh* = object
    look*: Ink                   ## what the next corners belong to
    corners*: seq[Corner]
    triangles*: seq[int]

  Mark* = object
    ## How much of a mesh there was.
    corners*, triangles*: int

template ink*(paint, part: int): Ink = Ink(ink: paint, piece: part)

template look*[P: enum](paint: P; part = 0): Ink = ink(ord(paint), part)

func grip*(bone: int): Grip = Grip(bones: [bone, 0, 0, 0], weights: [1.0, 0, 0, 0])

func grip*(bones: openArray[int]; weights: openArray[float64]): Grip =
  ## The first four count.
  result = Grip(bones: [0, 0, 0, 0], weights: [0.0, 0, 0, 0])
  for i in 0..<min(4, bones.len):
    result.bones[i] = bones[i]
    result.weights[i] = weights[i]

func newMesh*(look = Ink()): Mesh = Mesh(look: look, corners: @[], triangles: @[])

func mark*(m: Mesh): Mark = Mark(corners: m.corners.len, triangles: m.triangles.len)

proc add*(m: var Mesh; c: Corner): int {.discardable.} =
  result = m.corners.len
  var own = c
  own.look = m.look
  own.seam = min(c.seam, 0.3)
  m.corners.add own

proc triangle*(m: var Mesh; a, b, c: int) =
  m.triangles.add a
  m.triangles.add b
  m.triangles.add c

proc quad*(m: var Mesh; a, b, c, d: int) =
  triangle m, a, b, c
  triangle m, a, c, d

proc join*(m: var Mesh; first, across, down: int; wrap = false; flip = false) =
  ## Triangles between `across` x `down` corners, added row by row.
  for r in 0..<down - 1:
    for c in 0..<(if wrap: across else: across - 1):
      let a = first + r * across + c
      let b = first + r * across + (c + 1) mod across
      if flip: quad m, a, a + across, b + across, b
      else: quad m, a, b, b + across, a + across

proc relax*(m: var Mesh; since: Mark) =
  ## Smooth normals from the triangles added since then.
  let first = since.corners
  for i in first..<m.corners.len: m.corners[i].n = [0.0, 0.0, 0.0]
  for t in since.triangles div 3 ..< m.triangles.len div 3:
    let (a, b, c) = (m.triangles[t * 3], m.triangles[t * 3 + 1], m.triangles[t * 3 + 2])
    if a >= first:
      let n = cross(m.corners[b].p - m.corners[a].p, m.corners[c].p - m.corners[a].p)
      for i in [a, b, c]: m.corners[i].n = m.corners[i].n + n
  for i in first..<m.corners.len: m.corners[i].n = unit(m.corners[i].n)

proc closeSeam*(m: var Mesh; first, across, down: int) =
  ## The first and the last corner of each row get the same normal.
  for r in 0..<down:
    let a = first + r * across
    let b = a + across - 1
    let n = unit(m.corners[a].n + m.corners[b].n)
    m.corners[a].n = n
    m.corners[b].n = n

func bare(a: V): V =
  ## As `unit`, but rounded the way whole meshes are turned.
  let long = sqrt(dot(a, a))
  a * (1 / (if long > 0: long else: 1.0))

proc move(m: var Mesh; since: Mark; to: Frame) =
  ## What was added since then goes where the frame takes it.
  let n = facing(to)
  for i in since.corners..<m.corners.len:
    m.corners[i].p = to * m.corners[i].p
    m.corners[i].n = bare(turned(n, m.corners[i].n))
    m.corners[i].climb = bare(turned(n, m.corners[i].climb))
  if volume(to) < 0:
    for t in since.triangles div 3 ..< m.triangles.len div 3:
      swap m.triangles[t * 3 + 1], m.triangles[t * 3 + 2]

template placed*(m: var Mesh; to: Frame; body: untyped) =
  ## What `body` adds to `m` goes where the frame takes it.
  let since = mark(m)
  body
  if to != Here: m.move since, to

proc append*(m: var Mesh; other: Mesh; to = Here; piece = -1) =
  ## With `piece`, all of it becomes that part.
  let since = mark(m)
  for c in other.corners:
    m.corners.add c
    if piece >= 0: m.corners[m.corners.len - 1].look.piece = piece
  for i in other.triangles: m.triangles.add i + since.corners
  if to != Here: m.move since, to

proc regrip*(m: var Mesh; since: Mark; grip: Grip) =
  ## The bones for what was added since then.
  for i in since.corners..<m.corners.len: m.corners[i].grip = grip

template heldBy*(m: var Mesh; bone: int; body: untyped) =
  ## What `body` adds to `m` hangs from this bone.
  let first = mark(m)
  body
  m.regrip first, grip(bone)

template press*(m: var Mesh; hard: float64; body: untyped) =
  ## The pen presses this hard on what `body` adds to `m`.
  let since = mark(m)
  body
  for i in since.corners..<m.corners.len: m.corners[i].pen = hard

func part(x, top: float64): int = int(within(x, -1, 1) * top)

func gripped(g: Grip): Skinning =
  result = default(Skinning)
  var left = 255
  for i in countdown(3, 1):
    let w = nearest(g.weights[i] * 255)
    result.weights[i] = uint8(w)
    left -= w
  result.weights[0] = uint8(max(0, left))
  for i in 0..<4: result.joints[i] = uint8(g.bones[i])

proc shape*(m: Mesh; bones: seq[ShapeBone] = @[]): Shape =
  ## The mesh as the game's files have it.
  result = Shape(vertices: @[], skinning: @[], triangles: @[], hull: @[], bones: bones, points: @[],
    edges: @[], pose: @[], numbers: @[])
  for c in m.corners:
    result.vertices.add Vertex(
      position: vec3(float32(c.p[0]), float32(c.p[1]), float32(c.p[2])),
      normal: [int16(part(c.n[0], 32767)), int16(part(c.n[1], 32767)),
        int16(part(c.n[2], 32767)), 0'i16],
      climb: [int8(part(c.climb[0], 127)), int8(part(c.climb[1], 127)),
        int8(part(c.climb[2], 127)), int8(int(within(c.open) * 127))],
      ink: vec4(float32(c.h), float32(c.seam), float32(c.u), float32(c.v)),
      part: [uint8(c.look.ink), uint8(c.look.piece and 255), uint8(int(c.pen * 255)),
        uint8(nearest(c.edge * 255))])
    if bones.len > 0: result.skinning.add gripped(c.grip)
  for i in m.triangles: result.triangles.add uint32(i)
