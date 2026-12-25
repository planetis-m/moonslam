## Plants the arena: moss cushions, ivy, flowers and tall grass.

import std/math
import kit/geometry
import ../../core/[points, stadium]
import ../../gfx/[placing, plan, plants]

type
  V = array[3, float64]

  LeafKind {.pure.} = enum
    Blade, Unused, Ivy, Bush, Strap, Petal, Star

  Sprig = object
    ## A leaf before it is packed.
    kind: LeafKind
    x, y, z, at: V        ## its axes and its root

  Garden = object
    leaves: seq[Sprig]
    dice: Dice

const
  Tau = 2 * PI
  IvyTop = 2.43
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

# Planting. The order matters: every roll of the dice counts

func among(g: var Garden; a, b: float64): float64 =
  a + (b - a) * g.dice.roll()

func put(g: var Garden; kind: LeafKind; at, way, up: V; size: float64) =
  let z = unit(way)
  let x = unit(cross(up, z))
  add g.leaves, Sprig(kind: kind, x: x * size, y: cross(z, x) * size,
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

proc plantBeds(): seq[Sprig] =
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
    add result, Sprig(kind: l.kind, x: across(l.x), y: across(l.y),
      z: across(l.z), at: across(l.at))

proc around(x, z, r: float64): Vec4 =
  vec4(float32(x), 0.8, float32(z), float32(r + 2))

proc packed(s: Sprig; d: var Dice): Leaf =
  result = Leaf(kind: float32(float64(ord(s.kind)) + d.roll() * 0.98))
  for k in 0..2:
    result.rows[k] = vec4(float32(s.x[k]), float32(s.y[k]), float32(s.z[k]), float32(s.at[k]))

proc plantGrass(at: V; r: float64; d: var Dice): Plants =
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
  for e in countdown(blades.len - 1, 1):
    let t = int(floor(d.roll() * float64(e + 1)))
    let kept = blades[e]
    blades[e] = blades[t]
    blades[t] = kept
  result = Plants(ball: around(at[0], at[2], r + 2.4), thins: true)
  for b in blades:
    let (c, s) = (cos(b[3]), sin(b[3]))
    let blade = Sprig(kind: Blade, x: [c, 0.0, -s], y: Up, z: [s, 0.0, c],
      at: [b[0], b[1], b[2]])
    add result.leaves, blade.packed(d)

proc planted*(): seq[Plants] =
  ## Everything that grows, in groups: the tall grass, then the beds and the ivy
  ## by the square that they are in.
  var d = dice(11)
  result = @[]
  for g in TheArena.grass: add result, plantGrass(flat(g.p), float64(g.r), d)
  var squares: seq[(int, int)] = @[]
  var groups: seq[seq[Sprig]] = @[]
  for l in plantBeds():
    let square = (int(floor(l.at[0] / 11)), int(floor(l.at[2] / 11)))
    var i = 0
    while i < squares.len and squares[i] != square: inc i
    if i == squares.len:
      add squares, square
      add groups, @[]
    add groups[i], l
  for group in groups:
    var (x, z) = (0.0, 0.0)
    for l in group:
      x += l.at[0]
      z += l.at[2]
    x = x / float64(group.len)
    z = z / float64(group.len)
    var far = 0.0
    for l in group: far = max(far, hypot(l.at[0] - x, l.at[2] - z))
    var plants = Plants(ball: around(x, z, far + 2.2))
    for l in group: add plants.leaves, l.packed(d)
    add result, plants
