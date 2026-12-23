## The hero that "Cardboard You" sets up, as its own side sees it: a picture
## of the hero from the front, printed on a board with a strut and two
## wheels. `cutBoard` makes one out of the hero's body.
##
## The print is the hero's own body pressed nearly flat by its bones, so its
## look draws it as ever.

import std/math
from kit/ddcore import Mat4
import kit/types
import ../core/kinds
import ../rig/[actor, character, maths]
import ../gfx/[modelling, shapes]

type
  Board* = object
    ## Two shapes. The first `print.bones.len` bones of either stand, the
    ## others belong to what is above the fold of a torn one.
    print*, card*: Shape
    pressed*: seq[Mat4]        ## the hero's bones, from its rest to the board
    numbers*: array[4, Vec4]   ## the face, for the look

  Grid = object
    ## How far in front the hero is at each spot, and how far outside it.
    x, y: float32
    across, down: int
    front, out1: seq[float32]

  Hole = object
    x, y, r: float32           ## no hole if `r` is 0

const
  Fine: float32 = 0.022
  Border: float32 = 0.085
  Lift: float32 = 0.13   ## of the picture over the ground
  Flat: float32 = 0.035
  Cell: float32 = 0.06
  Half: float32 = 0.022
  Lean*: float32 = 0.3
  Nowhere: float32 = -9
  White* = 0                   ## the card's inks
  Kraft* = 1
  Wood* = 2
  Rubber* = 3

  BoardHeights: array[HeroKind, float32] = [2.555'f32, 3.202, 2.639, 2.787, 3.09, 2.567,
    2.683, 2.6, 2.728]
    ## How high each hero's picture reaches, as `cutBoard` measures it.

func foldOf*(hero: HeroKind): float32 = Lift + (BoardHeights[hero] - Lift) * 0.45
  ## How high a torn board is folded.

func heightOf*(hero: HeroKind): float32 = BoardHeights[hero]

# The pose

proc pose(hero: HeroKind; model: Model; bones: var seq[Mat4]): array[4, Vec4] =
  var c = initCharacter(hero, model, 0)
  bones = newSeq[Mat4](c.bones)
  for i in 0..<14:
    discard c.update(Actor(dt: 0.1, posing: Front, seat: -1, camera: vec3(0, 2.4, 14)), bones)
  result = c.performer.numbers

proc blend(s: Skinning; bones: seq[Mat4]): Mat4 =
  result = default(Mat4)
  for k in 0..<4:
    let w = float32(s.weights[k]) / 255
    if w > 0:
      let b = bones[int(s.joints[k])]
      for i in 0..<4:
        for j in 0..<3: result.m[i][j] += b.m[i][j] * w

func placed(m: Mat4; p: Vec3): Vec3 =
  Vec3(x: m.m[0][0] * p.x + m.m[1][0] * p.y + m.m[2][0] * p.z + m.m[3][0],
    y: m.m[0][1] * p.x + m.m[1][1] * p.y + m.m[2][1] * p.z + m.m[3][1],
    z: m.m[0][2] * p.x + m.m[1][2] * p.y + m.m[2][2] * p.z + m.m[3][2])

func turned(m: Mat4; n: Vec3): Vec3 =
  Vec3(x: m.m[0][0] * n.x + m.m[1][0] * n.y + m.m[2][0] * n.z,
    y: m.m[0][1] * n.x + m.m[1][1] * n.y + m.m[2][1] * n.z,
    z: m.m[0][2] * n.x + m.m[1][2] * n.y + m.m[2][2] * n.z)

func turnedBack(m: Mat4; n: Vec3): Vec3 =
  ## Which normal the bones turn into `n`: a pose only turns and scales, so its
  ## transpose does.
  Vec3(x: m.m[0][0] * n.x + m.m[0][1] * n.y + m.m[0][2] * n.z,
    y: m.m[1][0] * n.x + m.m[1][1] * n.y + m.m[1][2] * n.z,
    z: m.m[2][0] * n.x + m.m[2][1] * n.y + m.m[2][2] * n.z)

func normalOf(v: Vertex): Vec3 =
  Vec3(x: float32(v.normal[0]) / 32767, y: float32(v.normal[1]) / 32767,
    z: float32(v.normal[2]) / 32767)

func packed(n: Vec3): array[4, int16] =
  [int16(int(n.x * 32767)), int16(int(n.y * 32767)), int16(int(n.z * 32767)), 0'i16]

# Where the hero covers the picture

proc raster(at: seq[Vec3]; triangles: seq[uint32]): Grid =
  var (left, right, low, high) = (9'f32, -9'f32, 9'f32, -9'f32)
  for p in at:
    left = min(left, p.x)
    right = max(right, p.x)
    low = min(low, p.y)
    high = max(high, p.y)
  const Room: float32 = 0.205
  left -= Room
  low = min(low, 0'f32) - Room
  let across = int(ceil((right + Room - left) / Fine)) + 1
  let down = int(ceil((high + Room - low) / Fine)) + 1
  result = Grid(x: left, y: low, across: across, down: down,
    front: newSeq[float32](across * down), out1: newSeq[float32](across * down))
  for i in 0..<result.front.len: result.front[i] = Nowhere
  for t in 0..<triangles.len div 3:
    let (a, b, c) = (at[int(triangles[t * 3])], at[int(triangles[t * 3 + 1])],
      at[int(triangles[t * 3 + 2])])
    let (ax, ay) = ((a.x - left) / Fine, (a.y - low) / Fine)
    let (bx, by) = ((b.x - left) / Fine, (b.y - low) / Fine)
    let (cx, cy) = ((c.x - left) / Fine, (c.y - low) / Fine)
    let area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
    if area > 1e-6:
      let slack = -0.6 / sqrt(area)
      for y in int(floor(min(ay, min(by, cy))))..int(ceil(max(ay, max(by, cy)))):
        for x in int(floor(min(ax, min(bx, cx))))..int(ceil(max(ax, max(bx, cx)))):
          let (dx, dy) = (float32(x), float32(y))
          let f = ((bx - dx) * (cy - dy) - (by - dy) * (cx - dx)) / area
          let p = ((cx - dx) * (ay - dy) - (cy - dy) * (ax - dx)) / area
          if f >= slack and p >= slack and 1 - f - p >= slack:
            let z = f * a.z + p * b.z + (1 - f - p) * c.z
            let i = x + y * across
            if z > result.front[i]: result.front[i] = z
  # how many steps each spot is away from it
  for i in 0..<result.out1.len: result.out1[i] = if result.front[i] > Nowhere: 0'f32 else: 99
  const Slant: float32 = 1.4142
  template near(i, j: int; far: float32) =
    if result.out1[j] + far < result.out1[i]: result.out1[i] = result.out1[j] + far
  for y in 1..<down:
    for x in 1..<across - 1:
      let i = x + y * across
      near i, i - 1, 1
      near i, i - across, 1
      near i, i - across - 1, Slant
      near i, i - across + 1, Slant
  for back in 2..down:
    let y = down - back
    for side in 2..<across:
      let i = across - side + y * across
      near i, i + 1, 1
      near i, i + across, 1
      near i, i + across + 1, Slant
      near i, i + across - 1, Slant

func isSeen(g: Grid; p: Vec3): bool =
  ## Nothing is in front of it.
  let x = clamp(int(floor((p.x - g.x) / Fine + 0.5)), 0, g.across - 1)
  let y = clamp(int(floor((p.y - g.y) / Fine + 0.5)), 0, g.down - 1)
  result = p.z > g.front[x + y * g.across] - 0.09

func outside(g: Grid; x, y: float32): float32 =
  ## How far a spot is outside the board, below 0 within.
  let n = clamp((x - g.x) / Fine, 0'f32, float32(g.across) - 1.001)
  let r = clamp((y - g.y) / Fine, 0'f32, float32(g.down) - 1.001)
  let (i, a) = (int(n), int(r))
  let o = i + a * g.across
  let (u, v) = (n - float32(i), r - float32(a))
  let low = g.out1[o] + (g.out1[o + 1] - g.out1[o]) * u
  let high = g.out1[o + g.across] + (g.out1[o + g.across + 1] - g.out1[o + g.across]) * u
  let foot = max(abs(x) - 0.42, abs(y - 0.02) - 0.02) - Border
  result = min((low + (high - low) * v) * Fine - Border, foot)

func beyond(h: Hole; x, y: float32): float32 =
  ## How far a spot of the board is from the ragged hole, below 0 in it.
  let (dx, dy) = (x - h.x, y - h.y)
  let a = arctan2(dy, dx)
  result = if h.r <= 0: 9'f32
    else: length(dx, dy) - h.r * (1 + 0.15 * cos(a * 5 + 1) + 0.12 * cos(a * 8))

func ragged(h: Hole; x, y: float32): float32 =
  ## The same for where the print is torn off around it.
  if h.r <= 0: 9'f32
  else: h.beyond(x, y) - 0.055 - 0.03 * cos(arctan2(y - h.y, x - h.x) * 11)

# The shapes

const
  Clear: float32 = 0.034   # the print's distance from the board's middle

proc print(body: Shape; at: seq[Vec3]; bend: seq[Mat4]; g: Grid; hole: Hole; fold: float32;
    hidden: openArray[int]): Shape =
  ## The part of the body that the picture shows. Normals are such that the
  ## pressed bones turn them up and to the front.
  result = default(Shape)
  let upright = Vec3(x: 0, y: cos(Lean), z: sin(Lean))
  var pen = default(Shape)
  var known = newSeq[int](body.vertices.len)
  for i in 0..<known.len: known[i] = -1
  let bones = body.bones.len
  func gone(v: Vertex; hidden: openArray[int]): bool {.nimcall.} =
    result = false
    for part in hidden:
      if int(v.part[1]) == part: result = true
  for t in 0..<body.triangles.len div 3:
    var seen = false
    var torn = true
    for k in 0..<3:
      let i = int(body.triangles[t * 3 + k])
      if g.isSeen(at[i]): seen = true
      if hole.ragged(at[i].x, at[i].y + Lift) > 0: torn = false
    if seen and not torn and not gone(body.vertices[int(body.triangles[t * 3])], hidden):
      for k in 0..<3:
        let i = int(body.triangles[t * 3 + k])
        if known[i] < 0:
          known[i] = result.vertices.len
          let n = turned(bend[i], body.vertices[i].normalOf).unit
          let flat = Vec3(x: n.x * Flat, y: n.y * Flat, z: n.z).unit
          proc back(m: Mat4; n: Vec3): Vec3 {.nimcall.} =
            turnedBack(m, Vec3(x: n.x, y: n.y, z: n.z / Flat)).unit
          var v = body.vertices[i]
          v.normal = back(bend[i], Vec3(x: flat.x * 0.3 + upright.x,
            y: flat.y * 0.3 + upright.y, z: flat.z * 0.3 + upright.z).unit).packed
          result.vertices.add v
          v.normal = back(bend[i], flat).packed
          pen.vertices.add v
          var s = body.skinning[i]
          if hole.r > 0 and at[i].y + Lift > fold:
            for j in 0..<4: s.joints[j] = uint8(int(s.joints[j]) + bones)
          result.skinning.add s
        result.triangles.add uint32(known[i])
  result.hull = result.triangles
  result.bones = body.bones
  if hole.r > 0:
    for b in body.bones: result.bones.add ShapeBone(name: b.name, parent: -1, at: b.at)
  pen.skinning = result.skinning
  result.points = inkPoints(pen)
  result.edges = strokes(result, result.triangles)

proc hard(pen: var Shape; edges: var seq[ShapeEdge]; a, b, na, nb: Vec3; joint: uint8) =
  ## A line where two faces meet.
  let first = uint32(pen.vertices.len)
  for (p, n) in [(a, na), (b, nb)]:
    pen.vertices.add Vertex(position: p, normal: n.packed)
    pen.skinning.add Skinning(joints: [joint, 0'u8, 0'u8, 0'u8],
      weights: [255'u8, 0'u8, 0'u8, 0'u8])
  edges.add ShapeEdge(a: first, b: first + 1, c: first, how: 127'u32 + 512)


proc piece(m: var Modeller; pen: var Shape; edges: var seq[ShapeEdge]; g: Grid; hole: Hole;
    fold: float32; above: bool; joint: uint8) =
  ## The board, or what is above or below its fold: every cell of a grid is
  ## filled as far as it lies inside.
  const Front = Vec3(x: 0, y: 0.849, z: 0.529)
  const Back = Vec3(x: 0, y: 0.287, z: -0.958) # it is in light only once it lies
  let across = int(ceil(float32(g.across - 1) * Fine / Cell)) + 1
  let down = int(ceil((float32(g.down - 1) * Fine + Lift) / Cell)) + 1
  func far(g: Grid; hole: Hole; fold: float32; above: bool; x, y: float32): float32 =
    result = max(g.outside(x, y - Lift), -hole.beyond(x, y))
    if hole.r > 0: result = max(result, if above: fold - y else: y - fold)
  var fronts = newSeq[int](across * down)
  var backs = newSeq[int](across * down)
  var fars = newSeq[float32](across * down)
  func spot(g: Grid; c, r: int): (float32, float32) =
    (g.x + float32(c) * Cell, g.y + float32(r) * Cell)
  for r in 0..<down:
    for c in 0..<across:
      let (x, y) = g.spot(c, r)
      fars[c + r * across] = far(g, hole, fold, above, x, y)
      fronts[c + r * across] = -1
  proc both(m: var Modeller; hole: Hole; x, y: float32): (int, int) {.nimcall.} =
    m.ink = if hole.ragged(x, y) < 0: Kraft else: White
    m.piece = 1
    let front = m.add corner(vec3(x, y, Half), Front, y, x, y)
    m.ink = Kraft
    m.piece = 2
    let back = m.add corner(vec3(x, y, -Half), Back, y, x, y)
    result = (int(front), int(back))
  for r in 0..<down - 1:
    for c in 0..<across - 1:
      var corners: seq[(int, int)] = @[] # of the front and of the back
      var rim: seq[(float32, float32)] = @[]
      for k in 0..<4:
        let (c0, r0) = (c + (if k == 1 or k == 2: 1 else: 0), r + (if k > 1: 1 else: 0))
        let n = (k + 1) and 3
        let (c1, r1) = (c + (if n == 1 or n == 2: 1 else: 0), r + (if n > 1: 1 else: 0))
        let (i, j) = (c0 + r0 * across, c1 + r1 * across)
        let (x0, y0) = g.spot(c0, r0)
        if fars[i] < 0:
          if fronts[i] < 0:
            let (a, b) = both(m, hole, x0, y0)
            fronts[i] = a
            backs[i] = b
          corners.add (fronts[i], backs[i])
        if (fars[i] < 0) != (fars[j] < 0):
          let (x1, y1) = g.spot(c1, r1)
          let t = fars[i] / (fars[i] - fars[j])
          let (x, y) = (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t)
          corners.add both(m, hole, x, y)
          rim.add (x, y)
      for k in 1..<corners.len - 1:
        m.triangle uint32(corners[0][0]), uint32(corners[k][0]), uint32(corners[k + 1][0])
        m.triangle uint32(corners[0][1]), uint32(corners[k + 1][1]), uint32(corners[k][1])
      if rim.len == 2:
        # Whether the first of the two crossings leaves the board tells which
        # way the wall faces: the inside is to its left.
        var (a, b) = (rim[0], rim[1])
        if fars[c + r * across] >= 0: swap a, b
        let long = max(1e-9, length(b[0] - a[0], b[1] - a[1]))
        if long > 1e-6:
          let n = vec3((b[1] - a[1]) / long, (a[0] - b[0]) / long, 0)
          m.ink = Kraft
          m.piece = 3
          let first = m.add corner(vec3(a[0], a[1], Half), n)
          m.add corner(vec3(a[0], a[1], -Half), n)
          m.add corner(vec3(b[0], b[1], -Half), n)
          m.add corner(vec3(b[0], b[1], Half), n)
          m.quad first, first + 1, first + 2, first + 3
          for side in [1'f32, -1]:
            hard pen, edges, vec3(a[0], a[1], Half * side), vec3(b[0], b[1], Half * side),
              vec3(0, 0, side), n, joint

proc bar(m: var Modeller; a, b: Vec3; r: float32) =
  m.piece = 4
  m.tube 0, a, b, r, Wood, sides = 6

proc wheel(m: var Modeller; pen: var Shape; edges: var seq[ShapeEdge]; side: float32) =
  const Sides = 20
  m.piece = 5
  m.ink = Rubber
  let (x0, x1) = (0.34 * side, 0.43 * side)
  let middle = m.add corner(vec3(x1, 0.15, -0.09), vec3(side, 0, 0))
  for i in 0..<Sides:
    let t = float32(i) / float32(Sides) * float32(2 * PI)
    m.add corner(vec3(x1, 0.15 + 0.15 * sin(t), -0.09 + 0.15 * cos(t)), vec3(side, 0, 0))
  let tread = middle + 1 + uint32(Sides)
  for i in 0..Sides:
    let t = float32(i) / float32(Sides) * float32(2 * PI)
    for x in [x0, x1]:
      m.add corner(vec3(x, 0.15 + 0.15 * sin(t), -0.09 + 0.15 * cos(t)), vec3(0, sin(t), cos(t)))
  for i in 0..<Sides:
    let (a, b) = (middle + 1 + uint32(i), middle + 1 + uint32((i + 1) mod Sides))
    let t = tread + uint32(i * 2)
    if side < 0:
      m.triangle middle, a, b
      m.quad t, t + 2, t + 3, t + 1
    else:
      m.triangle middle, b, a
      m.quad t, t + 1, t + 3, t + 2
    let (p, q) = (m.shape.vertices[int(a)].position, m.shape.vertices[int(b)].position)
    hard pen, edges, p, q, vec3(side, 0, 0),
      unit(vec3(0, p.y - 0.15, p.z + 0.09)), 0

proc card(g: Grid; hole: Hole; fold: float32): Shape =
  var m = Modeller()
  var pen = default(Shape)
  var edges: seq[ShapeEdge] = @[]
  m.piece pen, edges, g, hole, fold, false, 0
  let top = m.shape.vertices.len
  if hole.r > 0: m.piece pen, edges, g, hole, fold, true, 1
  let rest = m.shape.vertices.len
  m.bar vec3(0, 1.15, -0.03), vec3(0, 0.17, -0.34), 0.03
  m.bar vec3(-0.34, 0.15, -0.09), vec3(0.34, 0.15, -0.09), 0.025
  m.bar vec3(0, 0.15, -0.05), vec3(0, 0.15, -0.39), 0.025
  for side in [-1'f32, 1]: m.wheel pen, edges, side
  result = m.finished
  for i in 0..<result.vertices.len:
    result.skinning.add Skinning(
      joints: [if i >= top and i < rest: 1'u8 else: 0'u8, 0'u8, 0'u8, 0'u8],
      weights: [255'u8, 0'u8, 0'u8, 0'u8])
  for i in 0..1: result.bones.add ShapeBone(name: "", parent: -1, at: vec3(0, 0, 0))
  # What is round needs no edges: its outline follows from the triangles.
  var round: seq[uint32] = @[]
  for t in 0..<result.triangles.len div 3:
    if int(result.triangles[t * 3]) >= rest:
      for k in 0..<3: round.add result.triangles[t * 3 + k]
  var all = Shape(vertices: result.vertices, skinning: result.skinning)
  let first = uint32(all.vertices.len)
  for i in 0..<pen.vertices.len:
    all.vertices.add pen.vertices[i]
    all.skinning.add pen.skinning[i]
  result.edges = strokes(result, round)
  for e in edges:
    result.edges.add ShapeEdge(a: e.a + first, b: e.b + first, c: e.c + first, how: e.how)
  result.points = inkPoints(all)

proc cutBoard*(hero: HeroKind; model: Model; body: Shape; torn: bool): Board =
  ## `model` and `body` are the hero's. A `torn` board has a hole and a fold.
  var bones: seq[Mat4] = @[]
  let numbers = pose(hero, model, bones)
  var bend = newSeqOfCap[Mat4](body.vertices.len)
  var at = newSeqOfCap[Vec3](body.vertices.len)
  for i in 0..<body.vertices.len:
    bend.add blend(body.skinning[i], bones)
    at.add placed(bend[i], body.vertices[i].position)
  # Laika's bubble would hide the face, and follows the eye.
  let hidden = if hero == Laika: @[9, 10, 36] else: @[-1]
  var shown = newSeqOfCap[uint32](body.triangles.len)
  for t in 0..<body.triangles.len div 3:
    if int(body.vertices[int(body.triangles[t * 3])].part[1]) notin hidden:
      for k in 0..<3: shown.add body.triangles[t * 3 + k]
  var outer: seq[Vec3] = @[]
  for i in shown: outer.add at[int(i)]
  var plain = newSeqOfCap[uint32](outer.len)
  for i in 0..<outer.len: plain.add uint32(i)
  let g = raster(outer, plain)
  var high, back = Nowhere
  back = 9
  for p in outer:
    high = max(high, p.y)
    if g.isSeen(p): back = min(back, p.z)
  high += Lift
  let fold = Lift + (high - Lift) * 0.45
  let hole = if torn: Hole(x: 0.04, y: fold + 0.18, r: 0.21) else: Hole()
  result = Board(print: print(body, at, bend, g, hole, fold, hidden), card: card(g, hole, fold),
    pressed: bones, numbers: numbers)
  for i in 0..<bones.len:
    for k in 0..<4: result.pressed[i].m[k][2] = bones[i].m[k][2] * Flat
    result.pressed[i].m[3][1] += Lift
    result.pressed[i].m[3][2] += Clear - back * Flat

# How it stands

type
  Stand* = object
    ## Where a board is and how it leans.
    at*: Vec3
    yaw*: float32
    lean*: float32 = Lean
    roll*: float32
    size*: float32 = 1
    bend*: float32             ## of a torn one, at its fold

proc placeOf*(s: Stand): Place =
  result = place(s.at) * turnAbout(vec3(0, 1, 0), s.yaw) * turnAbout(vec3(1, 0, 0), -s.lean) *
    turnAbout(vec3(0, 0, 1), s.roll)
  result.axes = result.axes.scaled(vec3(s.size, s.size, s.size))

proc topOf*(s: Stand; fold: float32): Place =
  ## The part above the fold.
  s.placeOf * place(vec3(0, fold, 0)) * turnAbout(vec3(1, 0, 0), s.bend) *
    place(vec3(0, -fold, 0))
