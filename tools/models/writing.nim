## Writes shapes as GLB files, the way `gfx/shapes` reads them and other programs
## can open them.

import std/jsonfmt
import kit/geometry
import ../../gfx/shapes
import modelling

type
  Glb = object
    blocks: seq[string]      ## the bytes that accessors refer to
    accessors: seq[Json]

func list(v: Vec3): Json = %[v.x, v.y, v.z]

func bytesOf[T](items: seq[T]): string =
  result = newString(items.len * sizeof(T))
  if items.len > 0:
    let p = beginStore(result, result.len)
    copyMem(p, addr items[0], items.len * sizeof(T))
    endStore(result)

proc accessor[T](g: var Glb; items: seq[T]; component: int; kind: string;
    more: seq[(string, Json)] = @[]): int =
  ## Its number. What is in the file already isn't written again.
  let bytes = bytesOf(items)
  var at = g.blocks.find(bytes)
  if at < 0:
    at = g.blocks.len
    add g.blocks, bytes
  result = g.accessors.len
  add g.accessors, %(@{"bufferView": %at, "componentType": %component, "count": %items.len,
    "type": %kind} & more)

proc positions(g: var Glb; places: seq[Vec3]): int =
  var (low, high) = (places[0], places[0])
  for p in places:
    low = vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
    high = vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
  result = g.accessor(places, 5126, "VEC3", @{"min": list(low), "max": list(high)})

proc triangles(g: var Glb; list: seq[uint32]; vertices: int): int =
  if vertices > 65535: result = g.accessor(list, 5125, "SCALAR")
  else:
    var small = newSeqOfCap[uint16](list.len)
    for i in list: add small, uint16(i)
    result = g.accessor(small, 5123, "SCALAR")

proc primitive(g: var Glb; s: Shape; isPen: bool): Json =
  var places, faces: seq[Vec3] = @[]
  var normals: seq[array[4, int16]] = @[]
  var climbs: seq[array[4, int8]] = @[]
  var inks: seq[Vec4] = @[]
  var parts, joints, weights: seq[array[4, uint8]] = @[]
  for v in s.vertices:
    add places, v.position
    let n = vec3(float32(v.normal[0]), float32(v.normal[1]), float32(v.normal[2]))
    add faces, safeNormalize(n, vec3(0, 1, 0), 1e-9)
    add normals, v.normal
    add climbs, v.climb
    add inks, v.ink
    add parts, v.part
  for skin in s.skinning:
    add joints, skin.joints
    add weights, skin.weights
  let normalized = @{"normalized": %true}
  var attributes = @{"POSITION": g.positions(places)}
  if not isPen:
    add attributes, ("NORMAL", g.accessor(faces, 5126, "VEC3"))
    add attributes, ("_AG", g.accessor(climbs, 5120, "VEC4", normalized))
    add attributes, ("_AX", g.accessor(inks, 5126, "VEC4"))
  add attributes, ("_AN", g.accessor(normals, 5122, "VEC4", normalized))
  add attributes, ("_AM", g.accessor(parts, 5121, "VEC4"))
  if joints.len > 0:
    add attributes, ("JOINTS_0", g.accessor(joints, 5121, "VEC4"))
    add attributes, ("WEIGHTS_0", g.accessor(weights, 5121, "VEC4", normalized))
  result = %{"attributes": %attributes, "indices": %g.triangles(s.triangles, s.vertices.len)}

func number(x: uint32): string =
  result = ""
  for k in 0..3: add result, char((x shr (k * 8)) and 0xFF)

proc file(g: Glb; mesh: Json; nodes: seq[Json]): string =
  ## The mesh is the first node, its bones follow. Each stands for itself, so that
  ## its matrix is all of its pose.
  var roots, joints: seq[int] = @[]
  for i in 0..<nodes.len:
    add roots, i
    if i > 0: add joints, i
  var binary = ""
  var views: seq[Json] = @[]
  for bytes in g.blocks:
    add views, %{"buffer": 0, "byteOffset": binary.len, "byteLength": bytes.len}
    add binary, bytes
    while binary.len mod 4 != 0: add binary, '\0'
  var document = @{"asset": %{"version": "2.0"}, "scene": %0, "scenes": %[%{"nodes": roots}],
    "nodes": %nodes, "meshes": %[mesh], "buffers": %[%{"byteLength": binary.len}],
    "bufferViews": %views, "accessors": %g.accessors}
  if joints.len > 0: add document, ("skins", %[%{"joints": joints}])
  var json = $(%document)
  while json.len mod 4 != 0: add json, ' '
  result = "glTF" & number(2) & number(uint32(28 + json.len + binary.len)) &
    number(uint32(json.len)) & "JSON" & json & number(uint32(binary.len)) & "BIN\0" & binary

proc glb*(s: Plain): string =
  var g = Glb()
  let attributes = %{"POSITION": g.positions(s.places),
    "NORMAL": g.accessor(s.normals, 5126, "VEC3")}
  let primitive = %{"attributes": attributes,
    "indices": %g.triangles(s.triangles, s.places.len)}
  result = g.file(%{"primitives": [primitive]}, @[%{"mesh": 0}])

proc glb*(s: Shape; pen = Shape()): string =
  ## With a `pen`, that is what the pen follows instead of the shape; see
  ## `readPen` in `gfx/shapes`.
  var g = Glb()
  var primitives = @[g.primitive(s, isPen = false)]
  if pen.vertices.len > 0: add primitives, g.primitive(pen, isPen = true)
  var mesh = @{"primitives": %primitives}
  if s.numbers.len > 0:
    var numbers: seq[float32] = @[]
    for v in s.numbers:
      for x in [v.x, v.y, v.z, v.w]: add numbers, x
    add mesh, ("extras", %{"numbers": numbers})
  var first = @{"mesh": 0}
  if s.bones.len > 0: add first, ("skin", 0)
  var nodes = @[%first]
  for i, b in s.bones:
    var node = @{"name": %b.name, "extras": %{"parent": %b.parent, "at": list(b.at)}}
    if i < s.pose.len:
      var matrix: seq[float32] = @[]
      for column in s.pose[i].m:
        for x in column: add matrix, x
      add node, ("matrix", %matrix)
    add nodes, %node
  result = g.file(%mesh, nodes)
