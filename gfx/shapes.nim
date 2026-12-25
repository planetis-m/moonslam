## Shapes: meshes read from GLB files into plain
## data. Nothing here touches the GPU.
##
## Besides positions and normals a shape carries what the ink needs: which way
## the hatching climbs, how far the next seam is, which ink a part has and how
## hard the pen presses. The files keep these as `_AN`, `_AG`, `_AX` and
## `_AM`; see `Vertex`. A file without them gets the defaults for plain meshes. A second
## primitive is what the pen follows instead of the shape; see `readPen`.
##
## Raises `IOError` when a file can't be read, `SyntaxError` or `ValueError`
## for JSON that isn't glTF, and `FormatMismatch` when the parts don't fit
## together; `SDL_GetError()` has the reason.

import std/[base64, files, json, math, opt, paths, strutils, syncio, tables]
import kit/[errors, geometry]

type
  Vertex* = object
    ## Mirrors shaders/vertex.glsl.
    position*: Vec3
    normal*: array[4, int16]
    climb*: array[4, int8]   ## which way the hatching climbs; w: hollow
    ink*: Vec4               ## hatch height, distance to a seam, u, v
    part*: array[4, uint8]   ## ink, part, pen strength, worn edge

  Skinning* = object
    joints*: array[4, uint8]
    weights*: array[4, uint8]

  ShapeBone* = object
    name*: string
    parent*: int  ## -1 at the top; a parent comes before its children
    at*: Vec3     ## where it sits in the resting shape

  ShapeEdge* = object
    ## A pen stroke's source: a smooth triangle that may turn away from the
    ## eye, or (`kind` 1 and 2) a hard edge between `a` and `b`.
    a*, b*, c*: uint32
    how*: uint32  ## strength, plus 256 times the kind

  InkPoint* = object
    ## Mirrors `InkPoint` in line.vert.glsl.
    position*: Vec3
    room: float32
    normal*: uint32
    joints*: array[4, uint8]
    weights*: array[4, uint8]
    room2: uint32

  Shape* = object
    vertices*: seq[Vertex]
    skinning*: seq[Skinning]  ## empty for a stiff shape
    triangles*: seq[uint32]   ## what the picture shows
    hull*: seq[uint32]        ## a coarser cover for shadows and outlines
    bones*: seq[ShapeBone]
    points*: seq[InkPoint]    ## what the pen follows; if none, the vertices
    edges*: seq[ShapeEdge]    ## its strokes; if none, the triangles
    pose*: seq[Mat4]          ## where the bones stand, if the file says so
    numbers*: seq[Vec4]       ## what the look reads, if the file says so

# -----------------------------------------------------------------------------
# The parts of the glTF schema this uses, under their JSON names

type
  ComponentType {.pure.} = enum
    Int8, Uint8, Int16, Uint16, Uint32, Float32

  ElementType {.pure.} = enum
    Scalar = "SCALAR", Vec2 = "VEC2", Vec3 = "VEC3", Vec4 = "VEC4",
    Mat4 = "MAT4"

  BufferJson = object
    uri: Opt[string]
    byteLength: int

  BufferViewJson = object
    buffer, byteOffset, byteLength: int
    byteStride: Opt[int]

  AccessorJson = object
    bufferView: Opt[int]
    byteOffset, count: int
    componentType: ComponentType
    `type`: ElementType
    normalized: bool

  PrimitiveJson = object
    attributes: Table[string, int]
    indices: Opt[int]

  NumbersJson = object
    numbers: seq[float32]

  MeshJson = object
    primitives: seq[PrimitiveJson]
    extras: Opt[NumbersJson]

  BoneJson = object
    parent: int = -1
    at: seq[float32]

  NodeJson = object
    name: string
    matrix: seq[float32]
    extras: Opt[BoneJson]

  SkinJson = object
    joints: seq[int]

  Document = object
    buffers: seq[BufferJson]
    bufferViews: seq[BufferViewJson]
    accessors: seq[AccessorJson]
    meshes: seq[MeshJson]
    nodes: seq[NodeJson]
    skins: seq[SkinJson]

  Source = object
    ## A parsed document with its binary buffers.
    doc: Document
    buffers: seq[string]

const
  ComponentSize: array[ComponentType, int] = [1, 1, 2, 2, 4, 4]
  ElementWidth: array[ElementType, int] = [1, 2, 3, 4, 16]
  MaxBones = 256  # a vertex names its bones in bytes

proc fromJson(c: var JsonNode; t: typedesc[ComponentType];
    opts: var JsonOptions): ComponentType {.raises.} =
  case fromJson(c, int, opts)
  of 5120: result = Int8
  of 5121: result = Uint8
  of 5122: result = Int16
  of 5123: result = Uint16
  of 5125: result = Uint32
  of 5126: result = Float32
  else: raise ValueError

# -----------------------------------------------------------------------------
# The GLB container and accessors

proc at[T](items: seq[T]; index: int; what: string): lent T {.raises.} =
  ## `items[index]`, for an index that comes from the file.
  if index < 0 or index >= items.len:
    fail(FormatMismatch, &("glTF: no ", what, " ", index))
  result = items[index]

func load[T: HasDefault](bytes: string; offset: int): T
    {.requires: 0 <= offset and offset <= bytes.len - sizeof(T).} =
  ## The little-endian `T` at `offset`; kit's platforms are little-endian too.
  result = default(T)
  copyMem(addr result, readRawData(bytes, offset), sizeof(T))

proc splitGlb(file: string): tuple[json, binary: string] {.raises.} =
  ## The JSON chunk and the optional binary chunk of a GLB file.
  const
    HeaderSize = 12
    ChunkHeaderSize = 8
    JsonChunk = 0x4E4F534A'u32
    BinaryChunk = 0x004E4942'u32
  result = ("", "")
  var pos = HeaderSize
  while pos + ChunkHeaderSize <= file.len:
    let size = int(load[uint32](file, pos))
    let kind = load[uint32](file, pos + 4)
    pos += ChunkHeaderSize
    if size > file.len - pos:
      fail(FormatMismatch, "glTF: truncated GLB chunk")
    if kind == JsonChunk:
      result.json = substr(file, pos, pos + size - 1)
    elif kind == BinaryChunk:
      result.binary = substr(file, pos, pos + size - 1)
    pos += size

proc parseSource(bytes: string): Source {.raises.} =
  var (text, binary) = (bytes, "")
  if text.startsWith("glTF"):
    (text, binary) = splitGlb(bytes)
  var tree = parseJson(text)
  if tree.hasError:
    fail(SyntaxError, "glTF: " & errorMsg(tree))
  result = Source()
  try:
    result.doc = fromJson(tree, Document,
      JsonOptions(allowMissingKeys: true, allowExtraKeys: true))
  except ErrorCode as e:
    fail(e, "glTF: " & errorMsg(tree))
  for buffer in result.doc.buffers:
    var bytes = binary
    case buffer.uri
    of Some(uri):
      let comma = uri.find(',')
      if not uri.startsWith("data:") or comma < 0:
        fail(FormatMismatch, "glTF: buffers must be inside the file")
      bytes = decode(uri.substr(comma + 1))
    of None: discard
    if bytes.len < buffer.byteLength:
      fail(FormatMismatch, "glTF: buffer is shorter than its byteLength")
    add result.buffers, bytes

type
  Elements = object
    ## An accessor resolved to its bytes; every element is in bounds.
    bytes: string  # the whole buffer, shared with `Source`
    offset, stride, count, width: int
    component: ComponentType
    normalized: bool

proc elements(src: Source; index: int): Elements {.raises.} =
  let accessor = src.doc.accessors.at(index, "accessor")
  var viewIndex = -1
  case accessor.bufferView
  of Some(i): viewIndex = i
  of None: discard
  let view = src.doc.bufferViews.at(viewIndex, "bufferView")
  let whole = src.buffers.at(view.buffer, "buffer").len
  let width = ElementWidth[accessor.`type`]
  let size = width * ComponentSize[accessor.componentType]
  let stride = view.byteStride.get(size)
  # Divided, not multiplied: a hostile count must not overflow the check.
  let room = view.byteLength - accessor.byteOffset - size
  if view.byteOffset < 0 or view.byteLength < 0 or
      view.byteOffset > whole or view.byteLength > whole - view.byteOffset or
      accessor.count < 1 or accessor.byteOffset < 0 or stride < size or
      room < 0 or accessor.count - 1 > room div stride:
    fail(FormatMismatch, &("glTF: accessor ", index, " is out of bounds"))
  result = Elements(bytes: src.buffers[view.buffer],
    offset: view.byteOffset + accessor.byteOffset, stride: stride,
    count: accessor.count, width: width, component: accessor.componentType,
    normalized: accessor.normalized)

func number(e: Elements; element, component: int): float32
    {.requires: 0 <= element and element < e.count.} =
  ## The component as written; a normalized one isn't scaled.
  let at = e.offset + element * e.stride +
    component * ComponentSize[e.component]
  case e.component
  of Int8: result = float32(load[int8](e.bytes, at))
  of Uint8: result = float32(load[uint8](e.bytes, at))
  of Int16: result = float32(load[int16](e.bytes, at))
  of Uint16: result = float32(load[uint16](e.bytes, at))
  of Uint32: result = float32(load[uint32](e.bytes, at))
  of Float32: result = load[float32](e.bytes, at)

func vector(e: Elements; i: int): Vec3
    {.requires: 0 <= i and i < e.count.} =
  result = Vec3(x: e.number(i, 0), y: e.number(i, 1), z: e.number(i, 2))

# -----------------------------------------------------------------------------
# Ink

func fold(x, y, z: float32): uint32 =
  ## A direction folded into two 16-bit numbers.
  func round16(v: float32): uint32 =
    uint32(int(floor(v * 32767 + 0.5)) and 0xFFFF)
  let size = abs(x) + abs(y) + abs(z)
  let whole: float32 = if size > 0: size else: 1
  var (a, b) = (x / whole, y / whole)
  if z < 0:
    (a, b) = ((1 - abs(b)) * (if a < 0: -1.0'f32 else: 1.0'f32),
      (1 - abs(a)) * (if b < 0: -1.0'f32 else: 1.0'f32))
  result = round16(a) or (round16(b) shl 16)

proc inkPoint(position, normal: Vec3): InkPoint =
  result = InkPoint(position: position,
    normal: fold(normal.x, normal.y, normal.z))

proc inkPoints*(s: Shape): seq[InkPoint] =
  ## What the pen follows: the shape's own points if it has any, else its
  ## vertices.
  result = s.points
  if s.edges.len == 0:
    result = newSeqOfCap[InkPoint](s.vertices.len)
    for i, v in s.vertices:
      let n = v.normal
      var p = inkPoint(v.position,
        vec3(float32(n[0]), float32(n[1]), float32(n[2])))
      if i < s.skinning.len:
        p.joints = s.skinning[i].joints
        p.weights = s.skinning[i].weights
      add result, p

proc strokes*(s: Shape; triangles: seq[uint32]): seq[ShapeEdge] =
  ## One stroke per triangle, as hard as its first corner.
  result = newSeqOfCap[ShapeEdge](triangles.len div 3)
  for t in 0 ..< triangles.len div 3:
    let first = triangles[t * 3]
    add result, ShapeEdge(a: first, b: triangles[t * 3 + 1],
      c: triangles[t * 3 + 2], how: uint32(s.vertices[int(first)].part[2]))

type
  Seam = object
    ends: array[2, Vec3]
    sides: array[2, Vec3]
    count: int

proc findEdges(s: var Shape; normals: seq[Vec3]) =
  ## Strokes for a mesh that says nothing about its ink: smooth triangles,
  ## and the edges where faces meet at an angle.
  const Strength: uint32 = 128  # half pressure
  type
    Spot = (int, int, int)
  func spot(p: Vec3): Spot =
    (int(floor(p.x * 2000 + 0.5)), int(floor(p.y * 2000 + 0.5)),
      int(floor(p.z * 2000 + 0.5)))
  var spots = initTable[Spot, int]()
  var seams = initTable[(int, int), int]()
  var found: seq[Seam] = @[]
  for t in 0 ..< s.triangles.len div 3:
    var (p, n) = (default(array[3, Vec3]), default(array[3, Vec3]))
    for k in 0..<3:
      let i = int(s.triangles[t * 3 + k])
      p[k] = s.vertices[i].position
      n[k] = normals[i]
    var face = cross(p[1] - p[0], p[2] - p[0])
    let area = length(face)
    if area >= 1e-9:
      face = face / area
      var flat = true
      for k in 0..<3:
        if dot(n[k], face) <= 0.9998:
          flat = false
      if not flat:
        let first = uint32(s.points.len)
        for k in 0..<3:
          add s.points, inkPoint(p[k], n[k])
        add s.edges, ShapeEdge(a: first, b: first + 1, c: first + 2, how: Strength)
      for k in 0..<3:
        let (p0, p1) = (p[k], p[(k + 1) mod 3])
        let (a, b) = (spots.mgetOrPut(spot(p0), spots.len),
          spots.mgetOrPut(spot(p1), spots.len))
        if a != b:
          let key = (min(a, b), max(a, b))
          let side = safeNormalize(n[k] + n[(k + 1) mod 3], face, 1e-12)
          let known = seams.getOrDefault(key, -1)
          if known < 0:
            seams[key] = found.len
            add found, Seam(ends: [p0, p1], sides: [side, -side], count: 1)
          elif found[known].count == 1:
            found[known].sides[1] = side
            found[known].count = 2
  for seam in found:
    let turn: float32 =
      if seam.count == 2: dot(seam.sides[0], seam.sides[1]) else: -1
    if turn <= 0.9995:
      let first = uint32(s.points.len)
      add s.points, inkPoint(seam.ends[0], seam.sides[0])
      add s.points, inkPoint(seam.ends[1], seam.sides[1])
      let kind: uint32 = if turn > 0.86: 1 else: 2
      add s.edges, ShapeEdge(a: first, b: first + 1, c: first,
        how: Strength + 256 * kind)

# -----------------------------------------------------------------------------
# Whole shapes

func scaled(x, top: float32): int =
  int(floor(clamp(x, -1, 1) * top + 0.5))

proc plainShape*(positions, normals: seq[Vec3]; triangles: seq[uint32]):
    Shape =
  ## A stiff shape without ink data: one ink, hatched up its sides and across
  ## its flat tops, with a line along every hard edge.
  result = Shape(triangles: triangles, hull: triangles)
  for i in 0..<positions.len:
    let (p, n) = (positions[i], normals[i])
    let flat = abs(n.y) > 0.8
    add result.vertices, Vertex(position: p,
      normal: [int16(scaled(n.x, 32767)), int16(scaled(n.y, 32767)),
        int16(scaled(n.z, 32767)), 0'i16],
      climb: if flat: [102'i8, 0'i8, 76'i8, 127'i8]
        else: [0'i8, 127'i8, 0'i8, 127'i8],
      ink: vec4(if flat: p.x * 0.8 + p.z * 0.6 else: p.y, 9, 0, 0),
      part: [0'u8, 0'u8, 128'u8, 0'u8])
  result.findEdges(normals)

proc rigid*(s: Shape): Shape =
  ## The same with bones: one, if it had none. What is worn needs that.
  result = s
  if s.skinning.len == 0:
    for i in 0..<s.vertices.len:
      add result.skinning, Skinning(joints: [0'u8, 0'u8, 0'u8, 0'u8],
        weights: [255'u8, 0'u8, 0'u8, 0'u8])
    add result.bones, ShapeBone(name: "", parent: -1, at: vec3(0, 0, 0))

proc turned*(s: Shape): Shape =
  ## The same with its triangles the other way round, to be drawn with
  ## matrices that mirror it.
  result = s
  for i in 0..<s.triangles.len div 3:
    swap result.triangles[i * 3 + 1], result.triangles[i * 3 + 2]
  for i in 0..<s.hull.len div 3:
    swap result.hull[i * 3 + 1], result.hull[i * 3 + 2]

proc attribute(src: Source; prim: PrimitiveJson; name: string;
    count: int; component: ComponentType; width: int): Elements {.raises.} =
  result = src.elements(prim.attributes.getOrDefault(name, -1))
  if result.count != count or result.component != component or
      result.width != width:
    fail(FormatMismatch, "glTF: unexpected type or count of " & name)

proc copyInto[T: HasDefault](e: Elements; i: int): T =
  load[T](e.bytes, e.offset + i * e.stride)

proc positionsOf(src: Source; prim: PrimitiveJson): Elements {.raises.} =
  result = src.elements(prim.attributes.getOrDefault("POSITION", -1))
  if result.component != Float32 or result.width != 3:
    fail(FormatMismatch, "glTF: unexpected type of POSITION")

proc trianglesOf(src: Source; prim: PrimitiveJson; count: int): seq[uint32] {.raises.} =
  ## Three of the `count` vertices each.
  result = @[]
  case prim.indices
  of Some(accessor):
    let e = src.elements(accessor)
    for i in 0 ..< e.count div 3 * 3:
      let at = e.offset + i * e.stride
      let index =
        case e.component
        of Uint8: uint32(load[uint8](e.bytes, at))
        of Uint16: uint32(load[uint16](e.bytes, at))
        else: load[uint32](e.bytes, at)
      if int(index) >= count:
        fail(FormatMismatch, &("glTF: no vertex ", index))
      add result, index
  of None:
    for i in 0 ..< count div 3 * 3:
      add result, uint32(i)

proc skinningOf(src: Source; prim: PrimitiveJson; count, bones: int): seq[Skinning]
    {.raises.} =
  let joints = src.attribute(prim, "JOINTS_0", count, Uint8, 4)
  let weights = src.attribute(prim, "WEIGHTS_0", count, Uint8, 4)
  result = newSeqOfCap[Skinning](count)
  for i in 0..<count:
    let skin = Skinning(joints: copyInto[array[4, uint8]](joints, i),
      weights: copyInto[array[4, uint8]](weights, i))
    for k in 0..<4:
      if skin.weights[k] > 0 and int(skin.joints[k]) >= bones:
        fail(FormatMismatch, &("glTF: no bone ", int(skin.joints[k])))
    add result, skin

proc readPen(s: var Shape; src: Source; prim: PrimitiveJson) {.raises.} =
  ## What the pen follows, if it isn't the shape itself: a second primitive, in
  ## which a triangle that ends where it begins is a hard edge.
  let positions = src.positionsOf(prim)
  let count = positions.count
  let normal = src.attribute(prim, "_AN", count, Int16, 4)
  let part = src.attribute(prim, "_AM", count, Uint8, 4)
  s.points = newSeqOfCap[InkPoint](count)
  for i in 0..<count:
    add s.points, inkPoint(positions.vector(i), normal.vector(i))
  if s.skinning.len > 0:
    let skinning = src.skinningOf(prim, count, s.bones.len)
    for i in 0..<count:
      s.points[i].joints = skinning[i].joints
      s.points[i].weights = skinning[i].weights
  let corners = src.trianglesOf(prim, count)
  s.edges = newSeqOfCap[ShapeEdge](corners.len div 3)
  for t in 0 ..< corners.len div 3:
    let (a, b, c) = (corners[t * 3], corners[t * 3 + 1], corners[t * 3 + 2])
    let strength = uint32(part.number(int(a), 2))
    add s.edges, ShapeEdge(a: a, b: b, c: c,
      how: if c == a: strength + 512 else: strength)

proc parseShape*(bytes: string): Shape {.raises.} =
  ## Reads the one mesh of a glTF or GLB file held in memory.
  let src = parseSource(bytes)
  let mesh = src.doc.meshes.at(0, "mesh")
  let prim = mesh.primitives.at(0, "primitive")
  let positions = src.positionsOf(prim)
  let count = positions.count
  var places: seq[Vec3] = @[]
  for i in 0..<count:
    add places, positions.vector(i)

  let triangles = src.trianglesOf(prim, count)
  if not prim.attributes.hasKey("_AX"):
    let e = src.attribute(prim, "NORMAL", count, Float32, 3)
    var normals: seq[Vec3] = @[]
    for i in 0..<count:
      add normals, e.vector(i)
    result = plainShape(places, normals, triangles)
  else:
    let normal = src.attribute(prim, "_AN", count, Int16, 4)
    let climb = src.attribute(prim, "_AG", count, Int8, 4)
    let ink = src.attribute(prim, "_AX", count, Float32, 4)
    let part = src.attribute(prim, "_AM", count, Uint8, 4)
    result = Shape(triangles: triangles, hull: triangles)
    result.vertices = newSeqOfCap[Vertex](count)
    for i in 0..<count:
      add result.vertices, Vertex(position: places[i],
        normal: copyInto[array[4, int16]](normal, i),
        climb: copyInto[array[4, int8]](climb, i),
        ink: vec4(ink.number(i, 0), ink.number(i, 1), ink.number(i, 2),
          ink.number(i, 3)),
        part: copyInto[array[4, uint8]](part, i))

  if src.doc.skins.len > 0:
    for joint in src.doc.skins[0].joints:
      let node = src.doc.nodes.at(joint, "node")
      let bone = node.extras.get(BoneJson())
      if bone.at.len != 3 or bone.parent >= result.bones.len:
        fail(FormatMismatch, "glTF: bone " & node.name & " has no place")
      add result.bones, ShapeBone(name: node.name, parent: bone.parent,
        at: vec3(bone.at[0], bone.at[1], bone.at[2]))
      if node.matrix.len == 16:
        var stands = Mat4Identity
        for k in 0..<16: stands.m[k div 4][k mod 4] = node.matrix[k]
        add result.pose, stands
    if result.bones.len > MaxBones:
      fail(FormatMismatch, "glTF: more than 256 bones")
    result.skinning = src.skinningOf(prim, count, result.bones.len)

  if mesh.primitives.len > 1:
    result.readPen(src, mesh.primitives[1])
  let numbers = mesh.extras.get(NumbersJson()).numbers
  for i in 0 ..< numbers.len div 4:
    add result.numbers, vec4(numbers[i * 4], numbers[i * 4 + 1], numbers[i * 4 + 2],
      numbers[i * 4 + 3])

proc readBytes(file: Path): string {.raises.} =
  result = ""
  try:
    result = readFile(file)
  except ErrorCode as e:
    fail(e, "read " & $file & ": " & $e)

# -----------------------------------------------------------------------------
# Reduced shapes: two index lists into a full shape, made by `tools/reduce`

const CutMagic* = 0x31545543'u32  # "CUT1"

proc keepOnly*(s: var Shape; body, hull: seq[uint32]) =
  ## Drops the vertices that neither list uses.
  var place = newSeq[int](s.vertices.len)
  for i in 0..<place.len:
    place[i] = -1
  var (vertices, skinning) = (default(seq[Vertex]), default(seq[Skinning]))
  proc moved(list: seq[uint32]; s: Shape; place: var seq[int];
      vertices: var seq[Vertex]; skinning: var seq[Skinning]): seq[uint32] =
    result = newSeqOfCap[uint32](list.len)
    for index in list:
      let i = int(index)
      if place[i] < 0:
        place[i] = vertices.len
        add vertices, s.vertices[i]
        if i < s.skinning.len:
          add skinning, s.skinning[i]
      add result, uint32(place[i])
  let newBody = moved(body, s, place, vertices, skinning)
  let newHull = moved(hull, s, place, vertices, skinning)
  s.vertices = vertices
  s.skinning = skinning
  s.triangles = newBody
  s.hull = newHull

proc parseCut*(bytes: string; vertices: int): tuple[body, hull: seq[uint32]] {.raises.} =
  ## The lists in a `.cut` file, for a shape with so many vertices.
  const HeaderSize = 12
  if bytes.len < HeaderSize or load[uint32](bytes, 0) != CutMagic:
    fail(FormatMismatch, "not a .cut file")
  let (body, hull) = (int(load[uint32](bytes, 4)), int(load[uint32](bytes, 8)))
  if (bytes.len - HeaderSize) div 4 != body + hull:
    fail(FormatMismatch, "truncated .cut file")
  result = (newSeqOfCap[uint32](body), newSeqOfCap[uint32](hull))
  for i in 0 ..< body + hull:
    let index = load[uint32](bytes, HeaderSize + i * 4)
    if int(index) >= vertices:
      fail(FormatMismatch, "the .cut file belongs to another shape")
    if i < body: add result.body, index
    else: add result.hull, index

proc readShape*(file: Path): Shape {.raises.} =
  result = parseShape(readBytes(file))

proc readModel*(art: Path; name: string; near = false): Shape {.raises.} =
  ## One of `art`/models at the detail the game uses at a distance, or `near` for
  ## close-ups.
  result = readShape(art / path("models/" & name & ".glb"))
  let (body, hull) = parseCut(readBytes(art / path("cuts/" & name & ".cut")),
    result.vertices.len)
  if near: result.hull = hull
  else: result.keepOnly(body, hull)

proc readBaked*(art: Path; name: string): Shape {.raises.} =
  ## One of those that `tools/bake_models` makes.
  result = readShape(art / path("baked/" & name & ".glb"))
