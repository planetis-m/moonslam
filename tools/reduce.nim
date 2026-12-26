## Makes the coarser meshes the game draws at a distance, offline. For every
## GLB file in a folder it writes a `.cut` file: the triangles of the body and
## of its hull (for shadows and outlines), as indices into the full mesh.
##
##   nimony c -r -d:release --nimcache:nimcache/reduce -p:../kit/src \
##     tools/reduce.nim art/models art/cuts
##
## `tools/bake_models` does this for every model it makes, so this is only for models
## from elsewhere. It makes one more level of the crowd with this, too.
##
## Edges collapse in the order of the error they cause, and in a body only
## where the ink stays as it was.

import std/[cmdline, dirs, files, heapqueue, math, paths, syncio, tables]
import kit/[errors, geometry, sdl]
import ../gfx/shapes

type
  Limits* = object
    few*: int        ## stop below this many triangles, once `fine` is passed
    fine*, rough*: float64  ## the error allowed always, and only to get to `few`
    turn*: float64   ## how alike two joined normals must be
    ink*: bool       ## keep hatching, seams and weights in place

  Recipe* = object
    ## What a shape's generator asks of its reduction.
    big: float64 = 1
    round: seq[uint8]  ## parts whose hull must stay smooth
    bends: seq[uint8]  ## parts whose hull must bend well

  Collapse = object
    cost: float64
    gone, kept: int
    version: int

func `<`(a, b: Collapse): bool = a.cost < b.cost

type
  Quadric = array[10, float64]
  Triple = array[3, int]
  Dir = array[3, float64]

func dotOf(a, b: Dir): float64 = a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
func minus(a, b: Dir): Dir = [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
func crossOf(a, b: Dir): Dir =
  [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2],
    a[0] * b[1] - a[1] * b[0]]
func dirOf(v: Vec3): Dir = [float64(v.x), float64(v.y), float64(v.z)]

func plane(a, b, c: Dir): tuple[n: Dir, area: float64] =
  let n = crossOf(minus(b, a), minus(c, a))
  let area = sqrt(dotOf(n, n))
  let whole = if area > 0: area else: 1.0
  result = ([n[0] / whole, n[1] / whole, n[2] / whole], area)

func press(q: var Quadric; n: Dir; d, weight: float64) =
  q[0] += weight * n[0] * n[0]
  q[1] += weight * n[0] * n[1]
  q[2] += weight * n[0] * n[2]
  q[3] += weight * n[0] * d
  q[4] += weight * n[1] * n[1]
  q[5] += weight * n[1] * n[2]
  q[6] += weight * n[1] * d
  q[7] += weight * n[2] * n[2]
  q[8] += weight * n[2] * d
  q[9] += weight * d * d

type
  Mesh = object
    ## The mesh while it shrinks: corners at the same place are one spot.
    shape: Shape
    spotOf: seq[int]
    vertices: seq[seq[int]]  ## each spot's vertices
    place, normal: seq[Dir]
    quadric: seq[Quadric]
    weight: seq[float64]
    version: seq[int]
    faces: seq[Triple]       ## spots
    corners: seq[Triple]     ## vertices
    alive: seq[bool]
    around: seq[seq[int]]    ## each spot's faces
    left: int

func cornerOf(f: Triple; spot: int): int =
  if f[0] == spot: 0 elif f[1] == spot: 1 elif f[2] == spot: 2 else: -1

proc neighbours(m: Mesh; spot: int): seq[int] =
  result = @[]
  for f in m.around[spot]:
    for s in m.faces[f]:
      if s != spot and s notin result:
        add result, s

proc error(m: Mesh; gone, kept: int): float64 =
  let p = m.place[kept]
  var q = m.quadric[gone]
  for i in 0..<10: q[i] += m.quadric[kept][i]
  let e = q[0] * p[0] * p[0] + q[4] * p[1] * p[1] + q[7] * p[2] * p[2] +
    2 * (q[1] * p[0] * p[1] + q[2] * p[0] * p[2] + q[5] * p[1] * p[2] +
    q[3] * p[0] + q[6] * p[1] + q[8] * p[2]) + q[9]
  let total = m.weight[gone] + m.weight[kept]
  result = max(0.0, e) / (if total > 0: total else: 1.0)

func weightOf(s: Skinning; bone: uint8): float64 =
  result = 0
  for k in 0..<4:
    if s.joints[k] == bone and s.weights[k] > 0:
      return float64(s.weights[k])

proc openMesh(shape: Shape; triangles: seq[uint32]; apart: bool): Mesh =
  ## `apart` keeps spots of different bones apart.
  result = Mesh(shape: shape, spotOf: newSeq[int](shape.vertices.len))
  var spots = initTable[(int, int, int), seq[int]]()
  func grid(x: float32): int = int(floor(float64(x) * 20000 + 0.5))
  for i, v in shape.vertices:
    let key = (grid(v.position.x), grid(v.position.y), grid(v.position.z))
    let bone = if apart: int(shape.skinning[i].joints[0]) else: 0
    var spot = -1
    for known in spots.getOrDefault(key, @[]):
      let first = result.vertices[known][0]
      if not apart or int(shape.skinning[first].joints[0]) == bone:
        spot = known
    if spot < 0:
      spot = result.vertices.len
      add result.vertices, @[]
      add spots.mgetOrPut(key, @[]), spot
    add result.vertices[spot], i
    result.spotOf[i] = spot
  for own in result.vertices:
    var n: Dir = [0.0, 0.0, 0.0]
    for i in own:
      for k in 0..<3: n[k] += float64(shape.vertices[i].normal[k])
    let size = sqrt(dotOf(n, n))
    if size > 0:
      for k in 0..<3: n[k] = n[k] / size
    add result.normal, n
    add result.place, dirOf(shape.vertices[own[0]].position)
    add result.quadric, default(Quadric)
    add result.weight, 0
    add result.version, 0
    add result.around, @[]
  var borders = initTable[(int, int), int]()
  for t in 0 ..< triangles.len div 3:
    let c: Triple = [int(triangles[t * 3]), int(triangles[t * 3 + 1]),
      int(triangles[t * 3 + 2])]
    let f: Triple = [result.spotOf[c[0]], result.spotOf[c[1]],
      result.spotOf[c[2]]]
    if f[0] != f[1] and f[1] != f[2] and f[0] != f[2]:
      let face = result.faces.len
      add result.faces, f
      add result.corners, c
      add result.alive, true
      inc result.left
      for s in f: add result.around[s], face
      let (n, area) = plane(result.place[f[0]], result.place[f[1]],
        result.place[f[2]])
      if area > 0:
        let d = -dotOf(n, result.place[f[0]])
        for s in f:
          press(result.quadric[s], n, d, 1)
          result.weight[s] += 1
        for k in 0..<3:
          let (a, b) = (f[k], f[(k + 1) mod 3])
          inc borders.mgetOrPut((min(a, b), max(a, b)), 0)
  # A rim must not shrink inwards: a steep wall stands on every border edge.
  for edge, count in borders:
    if count == 1:
      let (a, b) = edge
      for f in result.around[a]:
        if cornerOf(result.faces[f], b) >= 0:
          let t = result.faces[f]
          let (n, _) = plane(result.place[t[0]], result.place[t[1]],
            result.place[t[2]])
          var wall = crossOf(minus(result.place[b], result.place[a]), n)
          let size = sqrt(dotOf(wall, wall))
          if size > 0:
            for k in 0..<3: wall[k] = wall[k] / size
          let d = -dotOf(wall, result.place[a])
          press(result.quadric[a], wall, d, 4)
          press(result.quadric[b], wall, d, 4)
          result.weight[a] += 4
          result.weight[b] += 4
          break

func inkOf(v: Vertex): array[8, float64] =
  result = [float64(v.ink.x), float64(v.ink.y), float64(v.ink.z),
    float64(v.ink.w), float64(v.climb[3]), float64(v.normal[0]),
    float64(v.normal[1]), float64(v.normal[2])]

proc sameInk(m: Mesh; gone, kept: int; heir: Table[int, int]): bool =
  ## Whether hatching, seams, normals and weights at the vanishing spot are
  ## what the faces that will cover it say.
  let p = m.place[gone]
  for lost, taken in heir:
    var (best, u, v) = (-9.0, 0.0, 0.0)
    var (b, c) = (0, 0)
    for f in m.around[gone]:
      let i = cornerOf(m.faces[f], gone)
      if m.corners[f][i] == lost and cornerOf(m.faces[f], kept) < 0:
        let o = m.place[kept]
        let e1 = minus(m.place[m.faces[f][(i + 1) mod 3]], o)
        let e2 = minus(m.place[m.faces[f][(i + 2) mod 3]], o)
        let r = minus(p, o)
        let (aa, ab, bb) = (dotOf(e1, e1), dotOf(e1, e2), dotOf(e2, e2))
        let (ra, rb) = (dotOf(r, e1), dotOf(r, e2))
        let det = aa * bb - ab * ab
        if det >= 1e-18:
          let (s, t) = ((ra * bb - rb * ab) / det, (rb * aa - ra * ab) / det)
          let inside = min(s, min(t, 1 - s - t))
          if inside > best:
            (best, u, v) = (inside, s, t)
            b = m.corners[f][(i + 1) mod 3]
            c = m.corners[f][(i + 2) mod 3]
    if best != -9.0:
      let y = clamp(u, 0.0, 1.0)
      let z = clamp(v, 0.0, 1 - y)
      let x = 1 - y - z
      let (first, second, third) = (inkOf(m.shape.vertices[taken]),
        inkOf(m.shape.vertices[b]), inkOf(m.shape.vertices[c]))
      let own = inkOf(m.shape.vertices[lost])
      var off = default(array[8, float64])
      for i in 0..<8:
        off[i] = abs(first[i] * x + second[i] * y + third[i] * z - own[i])
      if off[0] > 0.012 or (own[1] < 0.12 and off[1] > 0.008) or
          off[2] > 0.03 or off[3] > 0.03 or off[4] > 16 or
          off[5] + off[6] + off[7] > 8519.42:
        return false
      if m.shape.skinning.len > 0:
        let skin = m.shape.skinning[lost]
        for k in 0..<4:
          let bone = skin.joints[k]
          if skin.weights[k] > 0 and
              abs(weightOf(m.shape.skinning[taken], bone) * x +
              weightOf(m.shape.skinning[b], bone) * y +
              weightOf(m.shape.skinning[c], bone) * z -
              float64(skin.weights[k])) > 14:
            return false
  result = true

proc bendsAlike(m: Mesh; recipe: Recipe; gone, kept: int): bool =
  let (a, b) = (m.vertices[gone][0], m.vertices[kept][0])
  result = true
  if m.shape.skinning.len > 0 and
      m.shape.vertices[a].part[1] in recipe.bends:
    for k in 0..<4:
      let bone = m.shape.skinning[a].joints[k]
      if abs(float64(m.shape.skinning[a].weights[k]) -
          weightOf(m.shape.skinning[b], bone)) > 24:
        return false

proc reduce*(shape: Shape; triangles: seq[uint32]; limits: Limits;
    recipe = Recipe()): seq[uint32] =
  ## The triangles that are left, as indices into the shape's vertices.
  let isHull = not limits.ink
  var m = openMesh(shape, triangles, isHull and shape.skinning.len > 0)
  var queue = initHeapQueue[Collapse]()
  proc offer(queue: var HeapQueue[Collapse]; m: Mesh; recipe: Recipe;
      isHull: bool; gone, kept: int) =
    let e = minus(m.place[gone], m.place[kept])
    let part = m.shape.vertices[m.vertices[gone][0]].part[1]
    let dear = if isHull and part in recipe.round: 9.0 else: 1.0
    push queue, Collapse(cost: (error(m, gone, kept) + dotOf(e, e) * 2e-4) *
      dear, gone: gone, kept: kept, version: m.version[gone] + m.version[kept])
  for spot in 0..<m.around.len:
    for other in m.neighbours(spot):
      queue.offer(m, recipe, isHull, spot, other)

  let (fine, rough) = (limits.fine * limits.fine, limits.rough * limits.rough)
  while queue.len > 0:
    let next = queue.pop()
    let (gone, kept) = (next.gone, next.kept)
    if next.cost > rough or (m.left <= limits.few and next.cost > fine):
      break
    var fits = next.version == m.version[gone] + m.version[kept] and
      m.around[gone].len > 0 and m.around[kept].len > 0 and
      dotOf(m.normal[gone], m.normal[kept]) >= limits.turn and
      (not isHull or m.bendsAlike(recipe, gone, kept))
    if fits:
      let near = m.neighbours(kept)
      var shared = 0
      for s in m.neighbours(gone):
        if s in near: inc shared
      fits = gone in near and shared <= 2
    if fits:
      for f in m.around[gone]:
        let t = m.faces[f]
        if cornerOf(t, kept) < 0:
          let i = cornerOf(t, gone)
          let (before, size) = plane(m.place[t[0]], m.place[t[1]],
            m.place[t[2]])
          var moved = t
          moved[i] = kept
          let (after, area) = plane(m.place[moved[0]], m.place[moved[1]],
            m.place[moved[2]])
          if area < 1e-9 or (size > 0 and dotOf(before, after) < 0.35):
            fits = false
            break
    var heir = initTable[int, int]()  # which vertex takes over from which
    if fits and limits.ink:
      for f in m.around[gone]:
        let k = cornerOf(m.faces[f], kept)
        if k >= 0:
          let lost = m.corners[f][cornerOf(m.faces[f], gone)]
          let taken = m.corners[f][k]
          if heir.getOrDefault(lost, taken) != taken: fits = false
          heir[lost] = taken
      for f in m.around[gone]:
        if not heir.hasKey(m.corners[f][cornerOf(m.faces[f], gone)]):
          fits = false
      fits = fits and m.sameInk(gone, kept, heir)
    if fits:
      let old = m.around[gone]
      for f in old:
        let i = cornerOf(m.faces[f], gone)
        if cornerOf(m.faces[f], kept) >= 0:
          m.alive[f] = false
          dec m.left
          for s in m.faces[f]:
            if s != gone:
              let at = m.around[s].find(f)
              if at >= 0: delete m.around[s], at
        else:
          m.faces[f][i] = kept
          if limits.ink:
            m.corners[f][i] = heir.getOrDefault(m.corners[f][i], 0)
          add m.around[kept], f
      m.around[gone] = @[]
      for i in 0..<10: m.quadric[kept][i] += m.quadric[gone][i]
      m.weight[kept] += m.weight[gone]
      inc m.version[gone]
      inc m.version[kept]
      for s in m.neighbours(kept):
        queue.offer(m, recipe, isHull, kept, s)
        queue.offer(m, recipe, isHull, s, kept)

  result = @[]
  for f in 0..<m.faces.len:
    if m.alive[f]:
      if limits.ink:
        for v in m.corners[f]: add result, uint32(v)
      else:
        # Of a spot's vertices, the one that looks the way the face does.
        let t = m.faces[f]
        let (n, _) = plane(m.place[t[0]], m.place[t[1]], m.place[t[2]])
        for s in t:
          var (best, vertex) = (-Inf, 0)
          for v in m.vertices[s]:
            let q = shape.vertices[v].normal
            let d = dotOf(n, [float64(q[0]), float64(q[1]), float64(q[2])])
            if d > best: (best, vertex) = (d, v)
          add result, uint32(vertex)

proc cutBytes*(body, hull: seq[uint32]): string =
  ## The contents of a `.cut` file.
  var words = @[CutMagic, uint32(body.len), uint32(hull.len)]
  for index in body: add words, index
  for index in hull: add words, index
  result = newString(words.len * 4)
  let p = beginStore(result, result.len)
  copyMem(p, addr words[0], words.len * 4)
  endStore(result)

func recipeOf(name: string): Recipe =
  ## What some shapes ask for; the others need nothing.
  case name
  of "heroes_laika.body": result = Recipe(round: @[9'u8], bends: @[26'u8])
  of "heroes_laika.sputnik.shape":
    result = Recipe(round: @[1'u8], bends: @[12'u8, 15'u8, 16'u8])
  of "heroes_newt.body": result = Recipe(round: @[6'u8, 14'u8])
  of "render_creatures_crab.shape": result = Recipe(bends: @[23'u8])
  of "render_arena_gong.shape", "render_arena_petal.shape":
    result = Recipe(big: 0.3)
  of "render_moon_moon.shape": result = Recipe(big: 2.7)
  else: result = Recipe()

proc cutOf*(shape: Shape; name: string): string =
  ## The contents of the `.cut` file of the shape with this name.
  let recipe = recipeOf(name)
  let body = reduce(shape, shape.triangles, Limits(
    few: int(9000 * recipe.big), fine: 0.003 / recipe.big,
    rough: 0.01 / recipe.big, turn: 0.8, ink: true), recipe)
  let hull = reduce(shape, body, Limits(few: int(6000 * recipe.big),
    fine: 0.0035 / recipe.big, rough: 0.03 / recipe.big, turn: 0.85), recipe)
  result = cutBytes(body, hull)
  echo name, ": ", shape.triangles.len div 3, " -> ", body.len div 3, ", hull ",
    hull.len div 3

proc main() {.raises.} =
  if paramCount() != 2:
    fail(BadOperation, "usage: reduce <folder of .glb files> <output folder>")
  let (source, target) = (path(paramStr(1)), path(paramStr(2)))
  createDir(target)
  for entry in walkDir(source):
    let (_, name, ext) = splitFile(entry.path)
    if ext == ".glb":
      writeFile(target / path($name & ".cut"), cutOf(readShape(entry.path), $name))

when isMainModule:
  try:
    main()
  except ErrorCode as e:
    quit "reduce: " & $e & ": " & $SDL_GetError()
