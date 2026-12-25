## Writes shapes as GLB files, the way `gfx/shapes` reads them and other programs
## can open them.

import kit/geometry
import ../../gfx/shapes
import modelling

type
  Block = object
    ## What an accessor refers to.
    first, size: int

  Glb = object
    binary: string
    blocks: seq[Block]
    accessors: string
    count: int               ## of accessors

func joined(items: openArray[float32]): string =
  result = "["
  for i in 0..<items.len:
    if i > 0: result.add ","
    result.add $float64(items[i])
  result.add "]"

func bytesOf[T](items: seq[T]): string =
  result = newString(items.len * sizeof(T))
  if items.len > 0:
    let p = beginStore(result, result.len)
    copyMem(p, addr items[0], items.len * sizeof(T))
    endStore(result)

proc accessor[T](g: var Glb; items: seq[T]; component: int; kind: string; count: int;
    more = ""): int =
  ## Its number. What is in the file already isn't written again.
  let bytes = bytesOf(items)
  var at = -1
  for i in 0..<g.blocks.len:
    if g.blocks[i].size == bytes.len and
        g.binary.substr(g.blocks[i].first, g.blocks[i].first + bytes.len - 1) == bytes: at = i
  if at < 0:
    at = g.blocks.len
    add g.blocks, Block(first: g.binary.len, size: bytes.len)
    g.binary.add bytes
    while g.binary.len mod 4 != 0: g.binary.add '\0'
  result = g.count
  inc g.count
  if result > 0: g.accessors.add ","
  g.accessors.add "{\"bufferView\":" & $at & ",\"componentType\":" & $component &
    ",\"count\":" & $count & ",\"type\":\"" & kind & "\"" & more & "}"

proc positions(g: var Glb; places: seq[Vec3]): int =
  var (low, high) = (places[0], places[0])
  for p in places:
    low = vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
    high = vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
  result = g.accessor(places, 5126, "VEC3", places.len, ",\"min\":" &
    joined([low.x, low.y, low.z]) & ",\"max\":" & joined([high.x, high.y, high.z]))

proc triangles(g: var Glb; list: seq[uint32]; vertices: int): int =
  if vertices > 65535: result = g.accessor(list, 5125, "SCALAR", list.len)
  else:
    var small = newSeqOfCap[uint16](list.len)
    for i in list: add small, uint16(i)
    result = g.accessor(small, 5123, "SCALAR", list.len)

proc primitive(g: var Glb; s: Shape; isPen: bool): string =
  let count = s.vertices.len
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
  result = "{\"attributes\":{\"POSITION\":" & $g.positions(places)
  if not isPen:
    result.add ",\"NORMAL\":" & $g.accessor(faces, 5126, "VEC3", count)
    result.add ",\"_AG\":" & $g.accessor(climbs, 5120, "VEC4", count, ",\"normalized\":true")
    result.add ",\"_AX\":" & $g.accessor(inks, 5126, "VEC4", count)
  result.add ",\"_AN\":" & $g.accessor(normals, 5122, "VEC4", count, ",\"normalized\":true")
  result.add ",\"_AM\":" & $g.accessor(parts, 5121, "VEC4", count)
  if joints.len > 0:
    result.add ",\"JOINTS_0\":" & $g.accessor(joints, 5121, "VEC4", count)
    result.add ",\"WEIGHTS_0\":" & $g.accessor(weights, 5121, "VEC4", count,
      ",\"normalized\":true")
  result.add "},\"indices\":" & $g.triangles(s.triangles, count) & "}"

func number(x: uint32): string =
  result = ""
  for k in 0..3: result.add char((x shr (k * 8)) and 0xFF)

proc file(g: Glb; mesh, nodes, rest: string): string =
  var views = ""
  for i in 0..<g.blocks.len:
    if i > 0: views.add ","
    views.add "{\"buffer\":0,\"byteOffset\":" & $g.blocks[i].first & ",\"byteLength\":" &
      $g.blocks[i].size & "}"
  var json = "{\"asset\":{\"version\":\"2.0\"},\"scene\":0," & nodes & ",\"meshes\":[" & mesh &
    "]" & rest & ",\"buffers\":[{\"byteLength\":" & $g.binary.len & "}],\"bufferViews\":[" &
    views & "],\"accessors\":[" & g.accessors & "]}"
  while json.len mod 4 != 0: json.add ' '
  result = "glTF" & number(2) & number(uint32(28 + json.len + g.binary.len)) &
    number(uint32(json.len)) & "JSON" & json & number(uint32(g.binary.len)) & "BIN\0" & g.binary

proc glb*(s: Plain): string =
  var g = Glb()
  let mesh = "{\"primitives\":[{\"attributes\":{\"POSITION\":" & $g.positions(s.places) &
    ",\"NORMAL\":" & $g.accessor(s.normals, 5126, "VEC3", s.normals.len) & "},\"indices\":" &
    $g.triangles(s.triangles, s.places.len) & "}]}"
  result = g.file(mesh, "\"scenes\":[{\"nodes\":[0]}],\"nodes\":[{\"mesh\":0}]", "")

proc glb*(s: Shape; pen = Shape()): string =
  ## With a `pen`, that is what the pen follows instead of the shape; see
  ## `readPen` in `gfx/shapes`.
  var g = Glb()
  var mesh = "{\"primitives\":[" & g.primitive(s, isPen = false)
  if pen.vertices.len > 0: mesh.add "," & g.primitive(pen, isPen = true)
  mesh.add "]"
  if s.numbers.len > 0:
    var numbers: seq[float32] = @[]
    for v in s.numbers:
      for x in [v.x, v.y, v.z, v.w]: add numbers, x
    mesh.add ",\"extras\":{\"numbers\":" & joined(numbers) & "}"
  mesh.add "}"
  # The mesh is the first node, its bones follow. Each stands for itself, so that
  # its matrix is all of its pose.
  var (all, nodes, joints) = ("0", "{\"mesh\":0", "")
  if s.bones.len > 0: nodes.add ",\"skin\":0"
  nodes.add "}"
  for i in 0..<s.bones.len:
    let b = s.bones[i]
    all.add "," & $(i + 1)
    if i > 0: joints.add ","
    joints.add $(i + 1)
    nodes.add ",{\"name\":\"" & b.name & "\""
    if i < s.pose.len:
      var m: seq[float32] = @[]
      for k in 0..<16: add m, s.pose[i].m[k div 4][k mod 4]
      nodes.add ",\"matrix\":" & joined(m)
    nodes.add ",\"extras\":{\"parent\":" & $b.parent & ",\"at\":" &
      joined([b.at.x, b.at.y, b.at.z]) & "}}"
  let skins = if joints.len > 0: ",\"skins\":[{\"joints\":[" & joints & "]}]" else: ""
  result = g.file(mesh, "\"scenes\":[{\"nodes\":[" & all & "]}],\"nodes\":[" & nodes & "]",
    skins)
