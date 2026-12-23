## Mira turns a disc of the floor over.

import std/[assertions, colors, math]
import kit/[ddcore, types]
import ../core/points
import ../core/stadium
import looks, renderer, shapes

type
  FloorTurn* = object
    p*: Point
    r*: float32
    inner*: float32  ## the disc that stays, 1.75 wide while it turns
    angle*: float32  ## how far it has turned, in radians
    over*: bool      ## its far side lies open; `angle` and `color` don't matter
    color*: Color    ## of its rim

  FloorPieces* = object
    ## What `openFloorPieces` made for drawing them.
    disc, edge, stone: ShapeId
    floor*: LookId           ## reads the same plan as the floor itself
    rim, pit: LookId

const
  Most = 4
  Around = 96
  Thick: float32 = 0.4
  Waist: float32 = 1.75
  FloorNumbers = 35        # of the floor's own look

proc rings(rows: openArray[Vec3]; normals: openArray[Vec3]): Shape =
  ## Pairs of circles joined by triangles, as floorturn.glsl reads them: how a
  ## circle finds its radius in `y`, its depth in `z`.
  var places, ways: seq[Vec3] = @[]
  var triangles: seq[uint32] = @[]
  for k in 0..<rows.len:
    for i in 0..Around:
      places.add vec3(float32(i), rows[k].y, rows[k].z)
      ways.add normals[k]
  for k in 0..<rows.len div 2:
    for i in 0..<Around:
      let a = uint32(k * 2 * (Around + 1) + i)
      let b = a + uint32(Around + 1)
      for n in [a, b, b + 1, a, b + 1, a + 1]: triangles.add n
  result = plainShape(places, ways, triangles)

proc openFloorPieces*(r: var Renderer): FloorPieces {.raises.} =
  const (Inner, Outer, Core, CoreFoot) = (0'f32, 1'f32, 2'f32, 3'f32)
  let (out1, in1, up) = (vec3(1, 0, 0), vec3(-1, 0, 0), vec3(0, 1, 0))
  # They reach anywhere on the floor.
  let ball = vec4(0, 0, 0, 90)
  result = FloorPieces(
    disc: r.openShape(rings([vec3(0, Inner, 0), vec3(0, Outer, 0)], [up, up]),
      lines = false, ball = ball),
    edge: r.openShape(rings([vec3(0, Outer, 0), vec3(0, Outer, Thick),
      vec3(0, Inner, Thick), vec3(0, Inner, 0)], [out1, out1, in1, in1]),
      lines = false, ball = ball),
    stone: r.openShape(rings([vec3(0, Outer, 0), vec3(0, Outer, 1.5),
      vec3(0, CoreFoot, 7), vec3(0, Core, 0)], [in1, in1, out1, out1]),
      lines = false, ball = ball),
    floor: r.openLook(lookOf(FloorDisc)), rim: r.openLook(lookOf(MiraRim)),
    pit: r.openLook(lookOf(MiraPit)))
  for look in [result.floor, result.rim, result.pit]:
    r.prepare(look, skinned = false)

func reachOf(p, way: Point; radius: float32): float32 =
  ## Up to the arena's edge.
  result = radius
  for e in TheArena.edges:
    let a = way.dot(e.normal)
    if a < -1e-6:
      result = min(result, max(0.01'f32, (p.dot(e.normal) + e.d) / -a - 0.02))

func shifted(x, y, z: float32): Mat4 =
  result = Mat4Identity
  result.m[3] = [x, y, z, 1'f32]

func turnedAbout(x, z, angle: float32): Mat4 =
  ## About a level axis of length 1.
  let (c, s) = (cos(angle), sin(angle))
  let k = 1 - c
  Mat4(m: [
    [k * x * x + c, s * z, k * x * z, 0'f32],
    [-s * z, c, s * x, 0'f32],
    [k * x * z, -s * x, k * z * z + c, 0'f32],
    [0'f32, 0'f32, 0'f32, 1'f32]])

proc draw*(r: var Renderer; pieces: FloorPieces; turns: openArray[FloorTurn];
    floorNumbers: openArray[Vec4]) {.raises.} =
  ## The first four, in this frame. `floorNumbers` are those the floor is drawn
  ## with, so that cracks and waves run on. `Stage` does this.
  const HalfTurn = Mat4(m: [[-1'f32, 0'f32, 0'f32, 0'f32],
    [0'f32, 1'f32, 0'f32, 0'f32], [0'f32, 0'f32, -1'f32, 0'f32],
    [0'f32, 0'f32, 0'f32, 1'f32]])
  assert floorNumbers.len == FloorNumbers
  var drawn = 0
  for t in turns:
    if drawn == Most: break
    if t.over and t.r - t.inner < 0.02: continue
    inc drawn
    let inner = if t.over: t.inner else: Waist
    var numbers = default(array[FloorNumbers + 2 + Around div 4, Vec4])
    for i in 0..<FloorNumbers: numbers[i] = floorNumbers[i]
    numbers[FloorNumbers] = vec4(t.p.x, t.p.z, inner, 1)
    var ways = default(array[Around + 1, Point])
    var reaches = default(array[Around + 1, float32])
    for i in 0..Around:
      ways[i] = headingDir(float32(i) / float32(Around) * 2 * Pi)
      reaches[i] = max(inner, reachOf(t.p, ways[i], t.r))
    for i in countup(0, Around, 4):
      func at(reaches: array[Around + 1, float32]; i: int): float32 =
        reaches[min(i, Around)]
      numbers[FloorNumbers + 1 + i div 4] = vec4(reaches.at(i),
        reaches.at(i + 1), reaches.at(i + 2), reaches.at(i + 3))
    var below = numbers
    below[FloorNumbers].w = -1
    if t.over:
      var place = HalfTurn
      place.m[3][1] = 0.02
      r.draw(Figure(shape: pieces.disc, look: pieces.floor, place: place), [],
        below)
    else:
      let axis = if t.p.length > 0.01: t.p.normalized else: point(1, 0)
      proc turned(p, axis: Point; angle: float32): Mat4 =
        shifted(p.x, -Thick / 2, p.z) * turnedAbout(axis.x, axis.z, angle) *
          shifted(-p.x, Thick / 2, -p.z)
      let place = turned(t.p, axis, t.angle)
      r.draw(Figure(shape: pieces.disc, look: pieces.floor, place: place), [],
        numbers)
      r.draw(Figure(shape: pieces.disc, look: pieces.floor,
        place: turned(t.p, axis, t.angle - Pi) * HalfTurn), [], below)
      r.draw(Figure(shape: pieces.edge, look: pieces.rim, place: place,
        team: t.color), [], numbers)
      r.draw(Figure(shape: pieces.stone, look: pieces.pit, shadow: false), [],
        numbers)
      for i in 0..<Around:
        let (a, b) = (offset(t.p, ways[i], inner), offset(t.p, ways[i + 1], inner))
        let (c, d) = (offset(t.p, ways[i], reaches[i]),
          offset(t.p, ways[i + 1], reaches[i + 1]))
        r.openFloor a, c, d
        r.openFloor a, d, b
