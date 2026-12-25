## What grows and flies in the arena: moss cushions, ivy, flowers and tall
## grass, which bends under feet; butterflies, fireflies and what the vents
## blow about. Every plant is planted once at loading, a few big shapes with
## the leaves' places on the GPU.

import std/math
import kit/geometry
import ../core/points
import ../core/stadium
import camera, looks, modelling, placing, plan, renderer, shapes

type
  V = array[3, float64]

  LeafKind {.pure.} = enum
    Blade, Unused, Ivy, Bush, Strap, Petal, Star

  Leaf = object
    kind: LeafKind
    x, y, z, at: V        ## its axes and its root

  Patch = object
    ## Plants that are drawn together.
    x, z, r: float64
    leaves: seq[Leaf]
    seeds: seq[float64]
    shape: ShapeId
    first, count: int
    thins: bool          ## tall grass, in random order

  Garden = object
    leaves: seq[Leaf]
    dice: Dice

  Flyer {.pure.} = enum
    Butterfly, Firefly, Seed, Air

  Swarm = object
    kind: Flyer
    x, z, r: float64
    places: seq[Mat4]

  Step = object
    x, z, at, weight, wayX, wayZ: float64

  Trail = object
    ## Where something walked through tall grass.
    id: int
    seen: float64 = -99
    reach: float64
    weight: Spring
    steps: seq[Step]

  Walker* = object
    ## Something that parts the grass.
    id*: int              ## the same from frame to frame
    p*, v*: Point
    height*: float64
    reach*: float64 = 1.25  ## 1.25 heroes, 1 minions, 1.5 crabs, 2.9 the moon
    startles*: bool       ## a hero, whom butterflies avoid

  Shy = object
    x, z: float64
    k: Spring

  Greenery* = object
    patches: seq[Patch]
    swarms: seq[Swarm]
    leaves, life: LookId
    lifeShape: ShapeId
    trails: array[10, Trail]
    shy: array[6, Shy]
    shock: array[4, float64]
    now: float64

const
  Tau = 2 * PI
  IvyTop = 2.43
  LeafRows = 3        # vec4s for each leaf
  TrailLife = 1.7
  TrailSteps = 7
  Footsteps = 32
  Up: V = [0.0, 1.0, 0.0]

func mix(a, b, t: float64): float64 = a + (b - a) * t
func `+`(a, b: V): V = [a[0] + b[0], a[1] + b[1], a[2] + b[2]]
func `*`(a: V; k: float64): V = [a[0] * k, a[1] * k, a[2] * k]
func cross(a, b: V): V =
  [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2],
    a[0] * b[1] - a[1] * b[0]]
func unit(a: V): V =
  let l = sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])
  a * (1 / (if l == 0: 1.0 else: l))
func flat(p: Point): V = [float64(p.x), 0.0, float64(p.z)]

# -----------------------------------------------------------------------------
# Planting. The order matters: every roll of the dice counts

func among(g: var Garden; a, b: float64): float64 =
  a + (b - a) * g.dice.roll()

func put(g: var Garden; kind: LeafKind; at, way, up: V; size: float64) =
  let z = unit(way)
  let x = unit(cross(up, z))
  add g.leaves, Leaf(kind: kind, x: x * size, y: cross(z, x) * size,
    z: z * size, at: at)

func bush(g: var Garden; x, z, r: float64; y: float64 = 0) =
  let count = int(floor(15 + r * r * 26 + 0.5))
  let start = g.dice.roll() * Tau
  for i in 0..<count:
    let share = 1 - (float64(i) + 0.5) / float64(count)
    let turn = start + float64(i) * 2.399963
    let away = sqrt(share) * r * 0.82
    let rise = (1 - share) * r * 0.62
    let way: V = [sin(turn), mix(0.95, -0.12, sqrt(share)) +
      g.among(-0.12, 0.12), cos(turn)]
    let up = Up + [sin(turn) * 0.5, 0.0, cos(turn) * 0.5]
    g.put(Bush, [x + sin(turn) * away, y + 0.04 + rise, z + cos(turn) * away],
      way, up, g.among(0.34, 0.5))

func straps(g: var Garden; x, z, size: float64) =
  let start = g.dice.roll() * Tau
  for i in 0..<9:
    let turn = start + float64(i) / 9 * Tau + g.among(-0.2, 0.2)
    let steep = if i mod 3 == 0: 1.7 else: 0.85
    let way: V = [sin(turn), steep * g.among(0.85, 1.15), cos(turn)]
    g.put(Strap, [x + sin(turn) * 0.05, 0.0, z + cos(turn) * 0.05], way,
      [-sin(turn) * steep, 1.0, -cos(turn) * steep], size * g.among(0.8, 1.1))

func flower(g: var Garden; x, y, z, size: float64; star: bool) =
  let start = g.dice.roll() * Tau
  let leanX = g.among(-0.3, 0.3)
  let leanZ = g.among(-0.3, 0.3)
  for i in 0..<5:
    let turn = start + float64(i) / 5 * Tau
    g.put(if star: Star else: Petal, [x, y, z],
      [sin(turn), 0.22 - sin(turn) * leanX - cos(turn) * leanZ, cos(turn)],
      [leanX, 1.0, leanZ], size)

func flowers(g: var Garden; x, z: float64; count: int; r: float64;
    high: float64; star = false) =
  for i in 0..<count:
    let turn = float64(i) * 2.4 + g.dice.roll()
    let away = sqrt((float64(i) + 0.4) / float64(count)) * r
    let y = high * g.among(0.6, 1.25)
    g.flower(x + sin(turn) * away, y, z + cos(turn) * away,
      g.among(0.13, 0.19), star)

func besideEdge(e: Edge; along, inside: float64): V =
  flat(e.a) + flat(direction(e.a, e.b)) * along + flat(e.normal) * inside

func bed(g: var Garden; e: Edge; along, r: float64; what: string) =
  ## `what` grows: b bush, s straps, f flowers, t a smaller bush with stars.
  let p = besideEdge(e, along, r * 0.62)
  if what.contains('b'): g.bush(p[0], p[2], r)
  if what.contains('s'):
    let q = besideEdge(e, along + r + 0.25, 0.42)
    g.straps(q[0], q[2], g.among(0.75, 1))
  if what.contains('f'): g.flowers(p[0], p[2], 4, r * 0.8, r * 0.66 + 0.12)
  if what.contains('t'):
    let q = besideEdge(e, along - r - 0.2, 0.45)
    g.bush(q[0], q[2], r * 0.6)
    g.flowers(q[0], q[2], 3, 0.35, 0.36, true)

func ivy(g: var Garden; root, way, side: V; along, length, deep: float64) =
  ## Creeps `along` the top of a stone, then hangs down its face.
  var (c, l, y) = (0.0, along, IvyTop)
  var drift = g.among(-0.6, 0.6)
  let count = int(floor(length / 0.155 + 0.5))
  for i in 0..<count:
    let size = mix(0.34, 0.19, float64(i) / float64(count)) *
      g.among(0.85, 1.15)
    let turn = (if i mod 2 == 1: 1.0 else: -1.0) * g.among(0.5, 1.2)
    drift = max(-1.0, min(1.0, drift + g.among(-0.35, 0.35)))
    let p: V = [root[0] - way[0] * l + side[0] * c, y,
      root[2] - way[2] * l + side[2] * c]
    if l > 0:
      let lies = way * cos(turn) + side * sin(turn) +
        [0.0, g.among(-0.02, 0.16), 0.0]
      let lifted = p + [0.0, g.among(0.01, 0.07), 0.0]
      g.put(Ivy, lifted, lies, Up, size)
      l -= 0.12
      c += drift * 0.12
    else:
      let hangs = side * (sin(turn) * 0.9) + [0.0, -cos(turn) - 0.25, 0.0] +
        way * 0.22
      let out0 = p + way * g.among(0.04, 0.1)
      g.put(Ivy, out0, hangs, way + [0.0, 0.45, 0.0], size)
      y -= 0.135
      c += drift * 0.07
      if y < IvyTop - deep: return

func ivyOnEdge(g: var Garden; e: Edge; start, stop: float64; count: int;
    outside = false) =
  let side = flat(direction(e.a, e.b))
  let k: float64 = if outside: -1 else: 1
  let inside: float64 = if outside: -2 else: 0
  for i in 0..<count:
    let root = besideEdge(e, mix(start, stop,
      (float64(i) + g.dice.roll()) / float64(count)), inside)
    let along = g.among(0.15, 1)
    g.ivy(root, flat(e.normal) * k, side, along, g.among(1, 2.1), 0.98)

func ivyOnWall(g: var Garden; wall: int; atB: bool; start, stop: float64;
    count: int) =
  let w = TheArena.walls[wall]
  let tip = flat(if atB: w.b else: w.a)
  let u = flat(if atB: direction(w.a, w.b) else: direction(w.b, w.a))
  for i in 0..<count:
    let turn = mix(start, stop, (float64(i) + g.dice.roll()) /
      float64(count)) * PI * 0.5
    let way: V = [u[0] * cos(turn) - u[2] * sin(turn), 0.0,
      u[2] * cos(turn) + u[0] * sin(turn)]
    let along = g.among(0.1, 0.7)
    g.ivy(tip + way * float64(w.r), way,
      [-way[2], 0.0, way[0]], along, g.among(0.8, 1.7), 0.92)

type Bed = tuple[edge: int, along, r: float64, what: string]

proc plantBeds(): seq[Leaf] =
  const Beds: array[32, Bed] = [(4, 46.4, 0.55, "bs"), (4, 50.0, 0.75, "bf"),
    (4, 55.6, 0.6, "bt"), (4, 60.8, 0.7, "b"), (4, 66.2, 0.45, "bs"),
    (4, 70.4, 0.75, "bft"), (4, 75.6, 0.6, "b"), (4, 79.6, 0.9, "bfs"),
    (5, 2.0, 0.85, "bf"), (5, 5.2, 0.55, "s"), (5, 8.4, 0.8, "bt"),
    (5, 12.4, 0.6, "bf"), (5, 16.6, 0.9, "bs"),
    (6, 1.8, 0.75, "bf"), (6, 5.0, 0.5, "bs"), (6, 8.4, 0.7, "bt"),
    (6, 25.6, 0.65, "bs"), (6, 28.8, 0.8, "bf"), (6, 32.2, 0.6, "bt"),
    (7, 1.7, 0.9, "bs"), (7, 5.6, 0.6, "bf"), (7, 9.6, 0.85, "bt"),
    (7, 13.6, 0.55, "s"), (7, 16.4, 0.8, "bf"),
    (0, 2.0, 0.8, "bf"), (0, 5.8, 0.55, "bs"), (0, 12.4, 0.65, "bt"),
    (0, 16.8, 0.45, "s"), (0, 21.6, 0.75, "bf"), (0, 27.4, 0.6, "b"),
    (0, 31.0, 0.7, "bs"), (0, 36.0, 0.55, "bf")]
  var g = Garden(leaves: @[], dice: dice(77))
  for b in Beds: g.bed(TheArena.edges[b.edge], b.along, b.r, b.what)
  g.ivyOnEdge(TheArena.edges[5], 14.5, 18.4, 7)
  g.ivyOnEdge(TheArena.edges[6], 0, 3.4, 6)
  g.ivyOnEdge(TheArena.edges[5], 0, 3, 5)
  g.ivyOnEdge(TheArena.edges[4], 78.5, 82, 6)
  g.ivyOnEdge(TheArena.edges[4], 57, 60, 5, outside = true)
  g.ivyOnEdge(TheArena.edges[4], 44.5, 48, 6, outside = true)
  g.ivyOnEdge(TheArena.edges[4], 65.5, 68, 4)
  g.ivyOnEdge(TheArena.edges[6], 27, 29.4, 5)
  g.ivyOnEdge(TheArena.edges[6], 9.5, 12.5, 5, outside = true)
  g.ivyOnEdge(TheArena.edges[7], 0, 3.2, 6)
  g.ivyOnEdge(TheArena.edges[6], 31.6, 34, 5)
  g.ivyOnEdge(TheArena.edges[7], 15, 18.4, 6)
  g.ivyOnEdge(TheArena.edges[0], 0, 3, 6)
  g.ivyOnEdge(TheArena.edges[0], 18, 21.2, 6)
  g.ivyOnEdge(TheArena.edges[0], 32.8, 36.5, 6)
  g.ivyOnEdge(TheArena.edges[7], 8, 10.5, 4, outside = true)
  g.ivyOnWall(12, true, -1, 1, 7)
  g.ivyOnWall(14, true, -1, 1, 7)
  g.ivyOnWall(8, false, 0.2, 1, 4)
  g.ivyOnWall(10, true, -1, -0.1, 5)
  g.ivyOnWall(4, false, -0.2, 0.9, 4)
  g.ivyOnWall(2, false, -0.8, 0.3, 4)
  g.ivyOnWall(0, false, 0.1, 1, 3)
  func across(a: V): V {.nimcall.} = [-a[0], a[1], -a[2]]
  result = g.leaves
  for l in g.leaves:
    add result, Leaf(kind: l.kind, x: across(l.x), y: across(l.y),
      z: across(l.z), at: across(l.at))

proc plantGrass(at: V; r: float64; d: var Dice): Patch =
  ## A round of tall grass.
  var blades: seq[array[4, float64]] = @[]
  let clumps = int(floor(r * r * PI * 4.5 + 0.5))
  let start = d.roll() * Tau
  for o in 0..<clumps:
    let turn = start + float64(o) * 2.399963 + (d.roll() - 0.5) * 0.5
    let share = sqrt((float64(o) + 0.5) / float64(clumps))
    let away = share * (r - 0.2) + (d.roll() - 0.5) * 0.12
    let x = at[0] + sin(turn) * away
    let z = at[2] + cos(turn) * away
    let rim = ramp(0.74, 1, share)
    let high = mix(1.22, 1.62, d.roll()) * (1 - 0.3 * rim)
    let first = d.roll() * Tau
    for e in 0..<5:
      var a = first + (float64(e) + (d.roll() - 0.5) * 0.5) / 5 * Tau
      let out0 = 0.05 + 0.08 * d.roll()
      if rim > 0.2 and cos(a - turn) > 0.35:
        let k: float64 = if sin(a - turn) < 0: -1 else: 1
        a += k * (1.15 + 0.4 * d.roll()) * rim
      add blades, [x + sin(a) * out0, high * mix(0.66, 1.04, d.roll()),
        z + cos(a) * out0, a]
  let around = int(floor(Tau * r * 4.2 + 0.5))
  for i in 0..<around:
    let a = (float64(i) + 0.5 * d.roll()) / float64(around) * Tau
    let away = r - mix(0.06, 0.34, d.roll())
    for e in 0..<3:
      let high = mix(0.42, 0.86, d.roll())
      let k: float64 = if e mod 2 == 1: 1 else: -1
      add blades, [at[0] + sin(a) * away, high, at[2] + cos(a) * away,
        a + mix(0.9, 2.2, d.roll()) * k]
  for e in countdown(len(blades) - 1, 1):
    let t = int(floor(d.roll() * float64(e + 1)))
    let kept = blades[e]
    blades[e] = blades[t]
    blades[t] = kept
  result = Patch(x: at[0], z: at[2], r: r + 2.4)
  for b in blades:
    let (c, s) = (cos(b[3]), sin(b[3]))
    add result.leaves, Leaf(kind: Blade, x: [c, 0.0, -s], y: Up,
      z: [s, 0.0, c], at: [b[0], b[1], b[2]])
    add result.seeds, d.roll() * 0.98

proc planted*(): seq[Patch] =
  ## Everything that grows, in groups.
  var d = dice(11)
  result = @[]
  for g in TheArena.grass:
    add result, plantGrass(flat(g.p), float64(g.r), d)
    result[^1].thins = true
  let first = len(result)
  var squares: seq[(int, int)] = @[]
  for l in plantBeds():
    let square = (int(floor(l.at[0] / 11)), int(floor(l.at[2] / 11)))
    var i = 0
    while i < len(squares) and squares[i] != square: inc i
    if i == len(squares):
      add squares, square
      add result, Patch()
    add result[first + i].leaves, l
  for i in first..<len(result):
    let count = len(result[i].leaves)
    var (x, z) = (0.0, 0.0)
    for k in 0..<count:
      x += result[i].leaves[k].at[0]
      z += result[i].leaves[k].at[2]
    x = x / float64(count)
    z = z / float64(count)
    var far = 0.0
    for k in 0..<count:
      let at = result[i].leaves[k].at
      far = max(far, hypot(at[0] - x, at[2] - z))
      add result[i].seeds, d.roll() * 0.98
    result[i].x = x
    result[i].z = z
    result[i].r = far + 2.2

func leafCount*(patches: seq[Patch]): int =
  result = 0
  for i in 0..<len(patches): result += len(patches[i].leaves)

proc leafShape(p: Patch; first: int): Shape =
  ## Eleven corners a leaf; the shader bends them. The hull has the three
  ## triangles that serve for shadows.
  const Heights = [0'f32, 0.27'f32, 0.5'f32, 0.7'f32, 0.87'f32, 1'f32]
  result = Shape()
  for i in 0..<len(p.leaves):
    let base = uint32(len(result.vertices))
    let kind = float32(float64(ord(p.leaves[i].kind)) + p.seeds[i])
    for h in 0..<len(Heights):
      for side in [-1'f32, 1'f32]:
        if h < len(Heights) - 1 or side < 0:
          let u: float32 = if h == len(Heights) - 1: 0 else: side
          add result.vertices, Vertex(position: vec3(u, Heights[h], 0),
            normal: [0'i16, 32767'i16, 0'i16, 0'i16],
            climb: [0'i8, 127'i8, 0'i8, 127'i8],
            ink: vec4(float32(first + i), kind, u, Heights[h]),
            part: [0'u8, 0'u8, 127'u8, 0'u8])
    for h in 0'u32..3'u32:
      let a = base + h * 2
      for k in [a, a + 1, a + 3, a, a + 3, a + 2]: add result.triangles, k
    for k in [8'u32, 9'u32, 10'u32]: add result.triangles, base + k
    for k in [0'u32, 1'u32, 5'u32, 0'u32, 5'u32, 4'u32, 4'u32, 5'u32, 10'u32]:
      add result.hull, base + k

# -----------------------------------------------------------------------------
# What flies

proc fan(m: var Modeller; outline: openArray[(float32, float32)];
    middle: (float32, float32); wing: float32) =
  for side in [1'f32, -1'f32]:
    let n = vec3(0, 1, 0)
    let o = m.add corner(vec3(middle[0] * side, 0, middle[1]), n, 0, wing, 0)
    for (x, z) in outline:
      add m, corner(vec3(x * side, 0, z), n, 0, wing, 1)
    for i in 1'u32..uint32(len(outline) - 1):
      if side > 0: triangle m, o, o + i, o + i + 1
      else: triangle m, o, o + i + 1, o + i

proc sliver(m: var Modeller; turn, near, far, half: float32) =
  let (x, y) = (sin(turn), cos(turn))
  proc spot(m: var Modeller; x, y, t, n: float32): uint32 {.nimcall.} =
    add m, corner(vec3(x * t + y * n, y * t - x * n, 0), vec3(0, 0, 1),
      y * t - x * n)
  let a = m.spot(x, y, near, 0)
  let b = m.spot(x, y, (near + far) / 2, -half)
  let c = m.spot(x, y, far, 0)
  let d = m.spot(x, y, (near + far) / 2, half)
  triangle m, a, d, c
  triangle m, a, c, b

proc lifeShape(): Shape =
  ## The four kinds in one shape, told apart by their place.
  var m = Modeller(piece: ord(Butterfly))
  m.fan([(0.012'f32, -0.02'f32), (0.012'f32, 0.1'f32), (0.1'f32, 0.22'f32),
    (0.25'f32, 0.3'f32), (0.36'f32, 0.26'f32), (0.36'f32, 0.14'f32),
    (0.28'f32, 0.02'f32), (0.13'f32, -0.03'f32), (0.012'f32, -0.02'f32)],
    (0.15'f32, 0.13'f32), 0)
  m.fan([(0.012'f32, -0.02'f32), (0.13'f32, -0.03'f32), (0.25'f32, -0.06'f32),
    (0.28'f32, -0.16'f32), (0.22'f32, -0.27'f32), (0.12'f32, -0.28'f32),
    (0.05'f32, -0.16'f32), (0.012'f32, -0.02'f32)], (0.14'f32, -0.13'f32), 1)
  m.ink = 1
  let body = uint32(len(m.shape.vertices))
  for (z, r) in [(0.17'f32, 0.004'f32), (0.11'f32, 0.03'f32),
      (0'f32, 0.024'f32), (-0.13'f32, 0.03'f32), (-0.22'f32, 0.004'f32)]:
    for i in 0..<6:
      let a = float32(i) / 6 * float32(Tau)
      add m, corner(vec3(sin(a) * r, cos(a) * r + 0.012, z),
        vec3(sin(a), cos(a), 0), cos(a) * r + 0.012)
  m.join(body, 6, 5, wrap = true)
  for side in [1'f32, -1'f32]:
    let n = vec3(0, 1, 0)
    let a = m.add corner(vec3(side * 0.008, 0.02, 0.14), n, 0.02)
    let b = m.add corner(vec3(side * 0.022, 0.02, 0.14), n, 0.02)
    let c = m.add corner(vec3(side * 0.075, 0.06, 0.27), n, 0.06)
    if side > 0: triangle m, a, c, b
    else: triangle m, a, b, c
  m.piece = ord(Firefly)
  m.ink = 3
  let middle = m.add corner(vec3(0, 0, 0), vec3(0, 0, 1))
  for i in 0..<12:
    let a = float32(i) / 12 * float32(Tau)
    add m, corner(vec3(sin(a) * 0.062, cos(a) * 0.062, 0), vec3(0, 0, 1),
      cos(a) * 0.062)
  for i in 0'u32..<12'u32:
    triangle m, middle, middle + 1 + (i + 1) mod 12, middle + 1 + i
  for i in 0..<4:
    let far: float32 = if i mod 2 == 1: 0.17 else: 0.26
    m.sliver(float32(i) / 4 * float32(Tau), 0.03, far, 0.018)
  m.piece = ord(Flyer.Seed)
  m.ink = 2
  for i in -3..3:
    m.sliver(float32(i) * 0.42, 0.02, 0.21 - abs(float32(i)) * 0.012, 0.013)
  m.sliver(float32(PI), 0, 0.17, 0.011)
  m.ink = 4
  m.sliver(float32(PI), 0.13, 0.25, 0.024)
  m.piece = ord(Flyer.Air)
  m.ink = 5
  let air = uint32(len(m.shape.vertices))
  for t in 0..20:
    for side in [-1'f32, 1'f32]:
      add m, corner(vec3(side, float32(t) / 20, 0), vec3(0, 0, 1),
        float32(t) / 20)
  for t in 0'u32..<20'u32:
    let n = air + t * 2
    quad m, n, n + 1, n + 3, n + 2
  for i in 0..<len(m.shape.vertices):
    let part = m.shape.vertices[i].part
    m.shape.vertices[i].position.z += float32(part[1]) * 10
    if part[0] == 1: m.shape.vertices[i].position.x += 5
  result = m.finished

proc swarms(): seq[Swarm] =
  const Homes = [(-31.5, 27.5), (-47.5, 17.0), (-15.8, 16.6), (-44.0, -18.5),
    (-24.6, -8.8), (-14.6, -22.8), (-48.5, 10.5), (-9.0, 22.4), (-37.5, 11.6),
    (-3.2, -18.2)]
  result = @[]
  proc put(all: var seq[Swarm]; kind: Flyer; r: float64; places: seq[Mat4])
      {.nimcall.} =
    let first = places[0]
    add all, Swarm(kind: kind, x: float64(first.m[3][0]),
      z: float64(first.m[3][2]), r: r, places: places)
  for i in 0..<len(Homes):
    let (x, z) = Homes[i]
    for side in [1.0, -1.0]:
      var some = @[at(x * side, float64(ord(Butterfly)), z * side)]
      if i mod 2 == 0:
        add some, at((x + 1.4) * side, float64(ord(Butterfly)),
          (z - 0.9) * side)
      result.put(Butterfly, 5.5, some)
      some = @[]
      for n in -1..1:
        add some, at((x + float64(n) * 1.6) * side, float64(ord(Firefly)),
          (z + (if n != 0: 0.0 else: 1.5)) * side)
      result.put(Firefly, 5, some)
  for v in 0..<len(TheArena.vents):
    let vent = TheArena.vents[v]
    let at = flat(vent.p)
    var some: seq[Mat4] = @[]
    for i in 0..<16:
      let kind = if i < 9: ord(Flyer.Seed) else: ord(Flyer.Air)
      add some, standing(at[0] + float64(i mod 4) / 64,
        float64(kind + v * 10),
        at[2] + float64(i div 4) / 64, float64(heading(vent.dir)))
    result.put(Seed, 9, some)

# -----------------------------------------------------------------------------

func looks*(g: Greenery): seq[LookId] =
  ## For painting them in.
  result = @[g.leaves, g.life]

proc openGreenery*(r: var Renderer): Greenery {.raises.} =
  result = Greenery(patches: planted(), swarms: swarms(),
    leaves: r.openLook(lookOf(Leaves)), life: r.openLook(lookOf(Life)),
    shock: [0.0, 0.0, 99.0, 0.0])
  var rows: seq[Vec4] = @[]
  for i in 0..<len(result.patches):
    let first = len(rows) div LeafRows
    for l in result.patches[i].leaves:
      for k in 0..<LeafRows:
        add rows, vec4(float32(l.x[k]), float32(l.y[k]), float32(l.z[k]),
          float32(l.at[k]))
    let p = result.patches[i]
    result.patches[i].shape = r.openShape(leafShape(p, first), lines = false,
      ball = vec4(float32(p.x), 0.8, float32(p.z), float32(p.r + 2)))
    result.patches[i].first = first
    result.patches[i].count = len(p.leaves)
    result.patches[i].leaves = @[]
    result.patches[i].seeds = @[]
  r.fix([result.leaves], rows)
  result.lifeShape = r.openShape(lifeShape(),
    ball = vec4(0, 1.5, 0, 60))
  r.prepare(result.leaves, skinned = false)
  r.prepare(result.life, skinned = false)

proc shake*(g: var Greenery; p: Point; strength: float64) =
  ## A blow sends a wave through the grass.
  g.shock = [float64(p.x), float64(p.z), 0.0, strength]

proc rest*(g: var Greenery) =
  ## Forgets every trail.
  for i in 0..<len(g.trails):
    g.trails[i].seen = -99
    shrink g.trails[i].steps, 0
  g.shock[3] = 0

func isInGrass(p: Point; reach: float32): bool =
  result = false
  for g in TheArena.grass:
    if within(p, g.p, g.r + reach + 1): return true

proc walk(g: var Greenery; w: Walker; dt: float64) =
  if not isInGrass(w.p, float32(w.reach)): return
  let (atX, atZ) = (float64(w.p.x), float64(w.p.z))
  let (wayX, wayZ) = (float64(w.v.x), float64(w.v.z))
  let speed = hypot(wayX, wayZ)
  var t = -1
  for i in 0..<len(g.trails):
    if t < 0 and g.trails[i].id == w.id and g.now - g.trails[i].seen < 0.25 and
        len(g.trails[i].steps) > 0:
      t = i
  if t >= 0:
    let last = g.trails[t].steps[len(g.trails[t].steps) - 1]
    if hypot(atX - last.x, atZ - last.z) > 0.8 + speed * dt * 3: t = -1
  let fresh = t < 0
  if fresh:
    for i in countdown(len(g.trails) - 1, 0):
      if g.now - g.trails[i].seen > TrailLife: t = i
    if t < 0: return
    g.trails[t].id = w.id
    g.trails[t].weight.jump(0)
    shrink g.trails[t].steps, 0
  g.trails[t].seen = g.now
  g.trails[t].reach = w.reach
  let weight = g.trails[t].weight.follow(
    max(0.0, 1 - max(0.0, w.height) / 1.2), 16, dt)
  let step = Step(x: atX, z: atZ, at: g.now, weight: weight,
    wayX: wayX / (speed + 2), wayZ: wayZ / (speed + 2))
  if fresh:
    add g.trails[t].steps, step
    add g.trails[t].steps, step
  else:
    let count = len(g.trails[t].steps)
    let old = g.trails[t].steps[count - 2]
    let (x, z) = (atX - old.x, atZ - old.z)
    let far = hypot(x, z)
    if far > 2.4 or (far > 0.45 and speed > 0.5 and
        x * wayX + z * wayZ < 0.955 * far * speed):
      if count == TrailSteps: delete g.trails[t].steps, 0
      add g.trails[t].steps, step
    else:
      g.trails[t].steps[count - 1] = step

proc update*(g: var Greenery; r: var Renderer; now, dt, night: float64;
    walkers: openArray[Walker]; blows: openArray[Vec4]) =
  ## Call before `r.begin`. `blows` are the vents' `uBlow`.
  g.now = now
  if g.shock[3] > 0:
    g.shock[2] += dt
    if g.shock[2] > 6: g.shock[3] = 0
  for w in walkers: g.walk(w, dt)

  var feet = newSeq[Vec4](Footsteps)
  var ways = newSeq[Vec4](Footsteps)
  for i in 0..<Footsteps:
    feet[i] = Vec4()
    ways[i] = Vec4()
  var used = 0
  for t in 0..<len(g.trails):
    if now - g.trails[t].seen <= TrailLife and
        used + len(g.trails[t].steps) <= Footsteps:
      while len(g.trails[t].steps) > 2 and
          now - g.trails[t].steps[1].at > TrailLife:
        delete g.trails[t].steps, 0
      for i in 0..<len(g.trails[t].steps):
        let s = g.trails[t].steps[i]
        feet[used] = vec4(float32(s.x), float32(s.z), float32(now - s.at),
          float32(s.weight))
        let starts: float32 = if i == 0: 1 else: 0
        ways[used] = vec4(float32(s.wayX), float32(s.wayZ),
          float32(g.trails[t].reach), starts)
        inc used
  var shared = newSeqOfCap[Vec4](67)
  add shared, vec4(float32(now mod 200), 0, 0, 0)
  for f in feet: add shared, f
  for w in ways: add shared, w
  add shared, vec4(float32(g.shock[0]), float32(g.shock[1]),
    float32(g.shock[2]), float32(g.shock[3]))
  add shared, vec4(float32(used), 0, 0, 0)
  r.share(g.leaves, shared)

  var flying = newSeqOfCap[Vec4](12)
  for b in blows: add flying, b
  var n = 0
  for w in walkers:
    if w.startles and n < len(g.shy):
      let (x, z) = (float64(w.p.x), float64(w.p.z))
      let near = hypot(x - g.shy[n].x, z - g.shy[n].z) < 2
      let speed: float64 = if near: 9 else: 14
      let k = g.shy[n].k.follow(float64(ord(near)), speed, dt)
      if near or k < 0.02:
        g.shy[n].x = x
        g.shy[n].z = z
      add flying, vec4(float32(g.shy[n].x), float32(g.shy[n].z),
        float32(max(0.0, k)), 0)
      inc n
  while len(flying) < 10: add flying, Vec4()
  add flying, vec4(float32(now mod 200), 0, 0, 0)
  add flying, vec4(float32(night), 0, 0, 0)
  r.share(g.life, flying)

proc draw*(g: Greenery; r: var Renderer; sight: Frustum; night: float64;
    share = 1.0) {.raises.} =
  ## `share` is how much of the tall grass to draw.
  for i in 0..<len(g.patches):
    # The renderer leaves out what neither the eye nor the sun can see.
    let p = addr g.patches[i]
    let last =
      if p.thins: floor(float64(p.count) * share + 0.5) else: float64(p.count)
    r.draw(Figure(shape: p.shape, look: g.leaves), [],
      [vec4(float32(p.first) + float32(last), 0, 0, 0)])
  for i in 0..<len(g.swarms):
    let s = addr g.swarms[i]
    let out0 =
      case s.kind
      of Butterfly: night < 0.56
      of Firefly: night > 0.44
      else: true
    if out0 and sight.sees(s.x, 1, s.z, s.r):
      for p in s.places:
        r.draw(Figure(shape: g.lifeShape, look: g.life, place: p,
          shadow: night < 0.5), [], [])
