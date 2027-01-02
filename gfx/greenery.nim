## What grows and flies in the arena: moss cushions, ivy, flowers and tall
## grass, which bends under feet; butterflies, fireflies and what the vents
## blow about. The plants are a few big shapes with the leaves' places on the
## GPU; `tools/models/planting` says where they grow.

import std/math
import kit/[geometry, springs]
import ../core/[points, pools, stadium]
import camera, looks, placing, plants, renderer, shapes

const
  TrailLife = 1.7
  TrailSteps = 7
  Footsteps = 32
  Vents = 4
  ShyOnes = 6
  # Where the numbers are that `looks/leaves.glsl` shares.
  FeetAt = 1
  WaysAt = FeetAt + Footsteps
  ShockAt = WaysAt + Footsteps
  UsedAt = ShockAt + 1
  # And those of `looks/life.glsl`.
  ShyAt = Vents
  AirAt = ShyAt + ShyOnes
  NightAt = AirAt + 1
  LeafHeights: array[6, float32] = [0, 0.27, 0.5, 0.7, 0.87, 1]  ## of a leaf's corners
  Homes = [(-31.5, 27.5), (-47.5, 17.0), (-15.8, 16.6), (-44.0, -18.5),
    (-24.6, -8.8), (-14.6, -22.8), (-48.5, 10.5), (-9.0, 22.4), (-37.5, 11.6),
    (-3.2, -18.2)]  ## of butterflies and fireflies, on one half

type
  Patch = object
    ## Plants that are drawn together.
    shape: ShapeId
    first, count: int
    thins: bool          ## tall grass, in random order

  Flyer* {.pure.} = enum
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
    steps: List[TrailSteps, Step]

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
    shy: array[ShyOnes, Shy]
    shock: array[4, float64]
    now: float64

proc leafShape(leaves: seq[Leaf]; first: int): Shape =
  ## Eleven corners a leaf; the shader bends them. The hull has the three
  ## triangles that serve for shadows.
  result = Shape()
  for i in 0..<leaves.len:
    let base = uint32(result.vertices.len)
    for h in 0..<LeafHeights.len:
      for side in [-1'f32, 1'f32]:
        if h < LeafHeights.len - 1 or side < 0:
          let u: float32 = if h == LeafHeights.len - 1: 0 else: side
          add result.vertices, Vertex(position: vec3(u, LeafHeights[h], 0),
            normal: [0'i16, 32767'i16, 0'i16, 0'i16],
            climb: [0'i8, 127'i8, 0'i8, 127'i8],
            ink: vec4(float32(first + i), leaves[i].kind, u, LeafHeights[h]),
            part: [0'u8, 0'u8, 127'u8, 0'u8])
    for h in 0'u32..3'u32:
      let a = base + h * 2
      for k in [a, a + 1, a + 3, a, a + 3, a + 2]: add result.triangles, k
    for k in [8'u32, 9'u32, 10'u32]: add result.triangles, base + k
    for k in [0'u32, 1'u32, 5'u32, 0'u32, 5'u32, 4'u32, 4'u32, 5'u32, 10'u32]:
      add result.hull, base + k

# -----------------------------------------------------------------------------
# What flies

proc swarms(): seq[Swarm] =
  result = @[]
  proc put(all: var seq[Swarm]; kind: Flyer; r: float64; places: seq[Mat4]) =
    let first = places[0]
    add all, Swarm(kind: kind, x: float64(first.m[3][0]),
      z: float64(first.m[3][2]), r: r, places: places)
  for i in 0..<Homes.len:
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
  for v in 0..<TheArena.vents.len:
    let vent = TheArena.vents[v]
    let (x, z) = (float64(vent.p.x), float64(vent.p.z))
    var some: seq[Mat4] = @[]
    for i in 0..<16:
      let kind = if i < 9: ord(Flyer.Seed) else: ord(Flyer.Air)
      add some, standing(x + float64(i mod 4) / 64,
        float64(kind + v * 10),
        z + float64(i div 4) / 64, float64(heading(vent.dir)))
    result.put(Seed, 9, some)

# -----------------------------------------------------------------------------

func looks*(g: Greenery): seq[LookId] =
  ## For painting them in.
  @[g.leaves, g.life]

proc openGreenery*(r: var Renderer; plants: seq[Plants]; life: Shape): Greenery {.raises.} =
  result = Greenery(swarms: swarms(),
    leaves: r.openLook(lookOf(Leaves)), life: r.openLook(lookOf(Life)),
    shock: [0.0, 0.0, 99.0, 0.0])
  var rows: seq[Vec4] = @[]
  var first = 0
  for p in plants:
    add result.patches, Patch(shape: r.openShape(leafShape(p.leaves, first), lines = false,
      ball = p.ball), first: first, count: p.leaves.len, thins: p.thins)
    for leaf in p.leaves:
      for row in leaf.rows: add rows, row
    first += p.leaves.len
  r.fix([result.leaves], rows)
  result.lifeShape = r.openShape(life,
    ball = vec4(0, 1.5, 0, 60))
  r.prepare(result.leaves, skinned = false)
  r.prepare(result.life, skinned = false)

proc shake*(g: var Greenery; p: Point; strength: float64) =
  ## A blow sends a wave through the grass.
  g.shock = [float64(p.x), float64(p.z), 0.0, strength]

proc rest*(g: var Greenery) =
  ## Forgets every trail.
  for i in 0..<g.trails.len:
    g.trails[i].seen = -99
    g.trails[i].steps.len = 0
  g.shock[3] = 0

func isInGrass(p: Point; reach: float32): bool =
  result = false
  for g in TheArena.grass:
    if within(p, g.p, g.r + reach + 1): return true

func removeFirst(steps: var List[TrailSteps, Step]) =
  for i in 1..<steps.len: steps.items[i - 1] = steps.items[i]
  if steps.len > 0: dec steps.len

proc walk(g: var Greenery; w: Walker; dt: float64) =
  if isInGrass(w.p, float32(w.reach)):
    let (atX, atZ) = (float64(w.p.x), float64(w.p.z))
    let (wayX, wayZ) = (float64(w.v.x), float64(w.v.z))
    let speed = hypot(wayX, wayZ)
    var t = -1
    for i in 0..<g.trails.len:
      if t < 0 and g.trails[i].id == w.id and g.now - g.trails[i].seen < 0.25 and
          g.trails[i].steps.len > 0:
        t = i
    if t >= 0:
      let last = g.trails[t].steps.items[g.trails[t].steps.len - 1]
      if hypot(atX - last.x, atZ - last.z) > 0.8 + speed * dt * 3: t = -1
    let fresh = t < 0
    if fresh:
      for i in countdown(g.trails.len - 1, 0):
        if g.now - g.trails[i].seen > TrailLife: t = i
      if t >= 0:
        g.trails[t].id = w.id
        g.trails[t].weight = startAt(0)
        g.trails[t].steps.len = 0
    if t >= 0:
      g.trails[t].seen = g.now
      g.trails[t].reach = w.reach
      let weight = float64(g.trails[t].weight.follow(
        float32(max(0.0, 1 - max(0.0, w.height) / 1.2)), 16, float32(dt)))
      let step = Step(x: atX, z: atZ, at: g.now, weight: weight,
        wayX: wayX / (speed + 2), wayZ: wayZ / (speed + 2))
      if fresh:
        add g.trails[t].steps, step
        add g.trails[t].steps, step
      else:
        let count = g.trails[t].steps.len
        let old = g.trails[t].steps.items[count - 2]
        let (x, z) = (atX - old.x, atZ - old.z)
        let far = hypot(x, z)
        if far > 2.4 or (far > 0.45 and speed > 0.5 and
            x * wayX + z * wayZ < 0.955 * far * speed):
          if count == TrailSteps: removeFirst g.trails[t].steps
          add g.trails[t].steps, step
        else:
          g.trails[t].steps.items[count - 1] = step

proc update*(g: var Greenery; r: var Renderer; now, dt, night: float64;
    walkers: openArray[Walker]; blows: array[Vents, Vec4]) =
  ## Call before `r.begin`. `blows` are the vents' `uBlow`.
  g.now = now
  if g.shock[3] > 0:
    g.shock[2] += dt
    if g.shock[2] > 6: g.shock[3] = 0
  for w in walkers: g.walk(w, dt)

  var shared = default(array[UsedAt + 1, Vec4])
  shared[0] = vec4(float32(now mod 200), 0, 0, 0)
  var used = 0
  for t in 0..<g.trails.len:
    if now - g.trails[t].seen <= TrailLife and
        used + g.trails[t].steps.len <= Footsteps:
      while g.trails[t].steps.len > 2 and
          now - g.trails[t].steps.items[1].at > TrailLife:
        removeFirst g.trails[t].steps
      for i in 0..<g.trails[t].steps.len:
        let s = g.trails[t].steps.items[i]
        shared[FeetAt + used] = vec4(float32(s.x), float32(s.z), float32(now - s.at),
          float32(s.weight))
        let starts: float32 = if i == 0: 1 else: 0
        shared[WaysAt + used] = vec4(float32(s.wayX), float32(s.wayZ),
          float32(g.trails[t].reach), starts)
        inc used
  shared[ShockAt] = vec4(float32(g.shock[0]), float32(g.shock[1]),
    float32(g.shock[2]), float32(g.shock[3]))
  shared[UsedAt] = vec4(float32(used), 0, 0, 0)
  r.share(g.leaves, shared)

  var flying = default(array[NightAt + 1, Vec4])
  for i in 0..<blows.len: flying[i] = blows[i]
  var n = 0
  for w in walkers:
    if w.startles and n < g.shy.len:
      let (x, z) = (float64(w.p.x), float64(w.p.z))
      let near = hypot(x - g.shy[n].x, z - g.shy[n].z) < 2
      let pace: float32 = if near: 9 else: 14
      let k = g.shy[n].k.follow(float32(ord(near)), pace, float32(dt))
      if near or k < 0.02:
        g.shy[n].x = x
        g.shy[n].z = z
      flying[ShyAt + n] = vec4(float32(g.shy[n].x), float32(g.shy[n].z),
        max(0'f32, k), 0)
      inc n
  flying[AirAt] = vec4(float32(now mod 200), 0, 0, 0)
  flying[NightAt] = vec4(float32(night), 0, 0, 0)
  r.share(g.life, flying)

proc draw*(g: Greenery; r: var Renderer; sight: Frustum; night: float64;
    share = 1.0) {.raises.} =
  ## `share` is how much of the tall grass to draw.
  for i in 0..<g.patches.len:
    # The renderer leaves out what neither the eye nor the sun can see.
    let p = addr g.patches[i]
    let last =
      if p.thins: floor(float64(p.count) * share + 0.5) else: float64(p.count)
    r.draw(Figure(shape: p.shape, look: g.leaves), [],
      [vec4(float32(p.first) + float32(last), 0, 0, 0)])
  for i in 0..<g.swarms.len:
    let s = addr g.swarms[i]
    let isOut =
      case s.kind
      of Butterfly: night < 0.56
      of Firefly: night > 0.44
      else: true
    if isOut and sight.sees(s.x, 1, s.z, s.r):
      for p in s.places:
        r.draw(Figure(shape: g.lifeShape, look: g.life, place: p,
          shadow: night < 0.5), [], [])
