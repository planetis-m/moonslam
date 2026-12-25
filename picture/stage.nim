## The stadium around the game: floor, stones, greenery, stands with their
## crowd, the works on the wall, what floats outside, gongs, vents and a snail.
## `announcer` says what happens in it.
##
## ```nim
## stage.update r, fx, watched, walkers, board   # once a frame, after `fx.draw`
## stage.draw r                                  # between the renderer's `begin` and `finish`
## ```

import std/[colors, math, paths]
import kit/geometry
import ../core/[points, pools]
import ../game/[arena, defs, state]
import ../rig/[maths, springs]
import ../gfx/[camera, crowd, floorturns, greenery, looks, placing, plan, plants, renderer, shapes, stands]
import brushes

type
  BuildingModel* {.pure.} = enum
    Core, South, North        ## `South` stands where z is positive

  Model = object
    shape: ShapeId
    look: LookId
    bones: seq[Mat4]          ## none if it is stiff

  Scoreboard* = object
    ## What the scoreboards tell, as the player's team sees it. In seconds.
    fall*, total*: float32    ## left of the moon's fall, and of how many; 0 when it isn't falling
    homeward*: float32 = -1   ## until the moon gets home; -1 if it isn't seen rolling there
    left*: float32            ## of what the moon does
    isFriendly*: bool         ## it rolls towards the foes
    isWarned*, isDropping*: bool
    isWatching*: bool         ## for neither team
    health*: array[2, float32] = [1, 1] ## share left of the player's own core, and of the other

  Display = object
    ## The scoreboard's moving numbers.
    health: array[2, Ease]
    full, arc, counts, wakes, whose: Ease
    isOn: bool
    says, off: float32
    shown: array[3, Vec4]

  Latch = object
    ## The rings swing shut before the moon falls and open slowly.
    x, since, start: float32
    isShut: bool
    open: Ease

  Wound = object
    ## A place where the floor is broken, for `stay` seconds.
    p: Point
    r, seed, age, stay: float32
    isHot, isOpen: bool

  Snail = object
    shy: Ease
    way, matches: int
    side: float32 = 1
    since: float32
    at, face: Point

  Stage* = object
    detail*: float32 = 1      ## 0 to 1, thins the grass and the far crowd
    crowd*: Crowd
    greenery: Greenery
    pieces: FloorPieces
    turns: seq[FloorTurn]     ## what Mira turns over in this frame
    floor, works, around, stands, sails, gong, petal, coil, slug: Model
    stones: array[3, Model]   ## west, middle, east
    buildings: array[BuildingModel, Model]
    mirror: float32 = 1       ## -1 for the team that looks from the other side
    now, night, bow: float32
    eye: Eye
    sight: Frustum
    standsShow: bool
    domes: array[8, Ease]
    latch: Latch
    display: Display
    snail: Snail
    wounds: array[12, Wound]  ## three craters, one at each core, seven scars
    falls, wounded: int
    shockAt: Point            ## a blow spreads from here and lets the gongs hum
    shockR: float32 = Far
    shockHard: float32
    tremors, tremorWays: array[8, Vec4]
    # As the shaders read them, with the seconds since then in z.
    rings: array[8, Vec4]     ## the last blow at each gong: from where, how hard
    hits: array[8, Vec4]      ## where something bounced, how hard
    hitOn: array[8, float32]  ## and off which wall
    thuds: array[3, Vec4]     ## where someone was thrown, against which wall
    nextHit, nextThud: int
    vents: array[4, Vec4]     ## seconds since each blew, and since the time before; its swirl
    emblems: array[24, Vec4]  ## which way the emblem on each wall stands

  Floats = object
    ## What hovers around the stadium.
    x, y, z, yaw, size, sway, period: float32

  SnailWay = object
    ## A circle of radius `r` around (x, z), from an angle, one way or the other.
    x, z, r, start, turn: float32

const
  RingSizes: array[3, float32] = [69.5, 74.2, 78.2]
  # The bones of the works on the wall: 8 domes, then these.
  FirstHoop = 8
  FirstBell = 11
  FirstGear = 13
  FirstGate = 17
  GateStones = 12
  # The bones around: 4 islands, 6 rocks, then these.
  FirstRock = 4
  Ferry = 10
  FirstOar = 11
  Oars = 8
  Hovering: array[10, Floats] = [
    Floats(x: -90, y: -9, z: -65, yaw: 0.62, size: 1, sway: 0.9, period: 19),
    Floats(x: 92, y: -10, z: -64, yaw: -0.62, size: 1, sway: 0.8, period: 23),
    Floats(x: -34, y: 21, z: -158, yaw: -0.12, size: 1.5, sway: 1.2, period: 29),
    Floats(x: 138, y: 15, z: -74, yaw: 0.3, size: 1.6, sway: 1, period: 26),
    Floats(x: -73, y: 1.5, z: -61, yaw: 1, size: 1, sway: 0.7, period: 11),
    Floats(x: 77, y: 3, z: -56, yaw: 2, size: 0.9, sway: 0.6, period: 9),
    Floats(x: -104, y: 6, z: -38, yaw: 3, size: 1.1, sway: 0.8, period: 13),
    Floats(x: 104, y: 9, z: -92, yaw: 4, size: 1.4, sway: 0.9, period: 12),
    Floats(x: 40, y: 30, z: -128, yaw: 5, size: 1.2, sway: 1, period: 15),
    Floats(x: -96, y: 27, z: -118, yaw: 0, size: 1.6, sway: 1.1, period: 17)]
  AroundSizes: array[11, float32] = [27, 28, 62, 42, 9, 9, 9, 9, 9, 9, 10]
  SnailWays: array[12, SnailWay] = [
    SnailWay(x: -45.2, z: 25.4, r: 6.1, start: 93, turn: 1),
    SnailWay(x: -47.5, z: -14.7, r: 1.7, start: 283, turn: 1),
    SnailWay(x: -37.8, z: 18.3, r: 5.6, start: 270, turn: 1),
    SnailWay(x: -48.1, z: -19.4, r: 4.1, start: 344, turn: 1),
    SnailWay(x: -50.3, z: 18, r: 5, start: 70, turn: 1),
    SnailWay(x: -44.7, z: -21.6, r: 5.1, start: 51, turn: -1),
    SnailWay(x: -49.9, z: 13.2, r: 2.4, start: 335, turn: 1),
    SnailWay(x: -39.3, z: -16.4, r: 6.2, start: 222, turn: 1),
    SnailWay(x: -34.1, z: 20.1, r: 5.8, start: 347, turn: -1),
    SnailWay(x: -43.5, z: -12.7, r: 5.8, start: 268, turn: -1),
    SnailWay(x: -37.5, z: 28.1, r: 6.1, start: 232, turn: -1),
    SnailWay(x: -41.8, z: 23.3, r: 3.1, start: 223, turn: -1)]

func sees(s: Stage; p: Vec3; r: float32): bool = s.sight.sees(p, r)

func bowOf(s: Stage; z: float32): float64 =
  ## How far the stands at `z` bow.
  bowAt(float64(z), float64(s.mirror), float64(s.bow))

func bowed(y: float32; bow: float64): float32 = float32(bowedHeight(float64(y), bow))

proc moved*(m: Mat4; x, y, z: float32): Mat4 =
  ## Along its own axes.
  result = m
  for i in 0..2: result.m[3][i] += m.m[0][i] * x + m.m[1][i] * y + m.m[2][i] * z

proc mirrored(m: Mat4; mirror: float32): Mat4 =
  ## Half a turn around the arena's middle if `mirror` is -1.
  result = m
  for i in 0..3:
    result.m[i][0] *= mirror
    result.m[i][2] *= mirror

# Loading

func hash(x: float64): float64 =
  ## 0 to 1. In `float64`, or others sit there than before.
  let t = sin(x * 91.7 + 17.3) * 43758.5453
  result = t - floor(t)

proc seatRiders(): seq[Rider] =
  ## The ferry's passengers, its ferryman, and three who sit on islands.
  const Benches: array[5, float64] = [-1.5, -0.35, 0.8, 1.95, 3.1]
  result = @[]
  for n in 0..4:
    let seats = if n < 4: 3 else: 2
    for k in 0..<seats:
      let i = float64(n * 5 + k)
      let dice = hash(i)
      var hold = Hold.Nothing
      if dice < 0.2: hold = Hold.Flag
      elif dice < 0.3: hold = Hoof
      elif dice > 0.9: hold = Cup
      elif dice > 0.7 and dice < 0.84: hold = Hold.Flag
      let across = if n < 4: float64(k - 1) else: float64(k) - 0.5
      add result, Rider(bone: Ferry, x: across * 1.05, y: 0.56, z: Benches[n] + 0.02,
        yaw: -0.75 + (hash(i + 0.5) - 0.5) * 0.9, size: 0.9 + 0.2 * hash(i + 0.3),
        side: if dice < 0.42: 0 elif dice < 0.84: 1 else: 2, hold: hold,
        warm: 0.75 - float64(n) * 0.07, lampZ: -2.6)
  add result, Rider(bone: Ferry, y: 0.62, z: -4.1, size: 1.12, side: 2)
  add result, Rider(bone: FirstRock + 1, x: 0.2, y: 0.12, z: 0.95, size: 1.05, side: 2,
    hold: Lantern, warm: 1, lampX: 2, lampZ: 2)
  add result, Rider(x: 2.6, y: 7, z: -2.3, yaw: 0.1, size: 1.15, hold: Flag)
  add result, Rider(x: 3.75, y: 6.4, z: -1.6, yaw: -0.1, size: 1.1)

let Riders: seq[Rider] = seatRiders()

proc floorShape(): Shape =
  var positions: seq[Vec3] = @[]
  var normals: seq[Vec3] = @[]
  for i in 0..<TheArena.edges.len:
    add positions, TheArena.edges[i].a.at
    add normals, vec3(0, 1, 0)
  var triangles: seq[uint32] = @[]
  for i in 1'u32..6'u32:
    add triangles, 0'u32
    add triangles, i + 1
    add triangles, i
  result = plainShape(positions, normals, triangles)

func emblemsOf(arena: Arena): array[24, Vec4] =
  ## The emblem's upright, half the wall's length, and its turn.
  result = default(array[24, Vec4])
  for i in 0..<arena.walls.len:
    let a = arena.walls[i].a
    let dir = direction(a, arena.walls[i].b)
    let isWest = a.x < 0
    let isAlong = abs(dir.x) > 0.5
    let isUpright = if isAlong: (dir.x > 0) == isWest else: dir.z > 0
    let up = if isUpright: dir else: -dir
    let turn: float32 = if isAlong: 0 elif isWest: 1 else: -1
    result[i] = vec(up.x, up.z, distance(a, arena.walls[i].b) / 2, turn)
  for i in 0..<arena.edges.len:
    let normal = arena.edges[i].normal
    result[arena.walls.len + i] = vec(-normal.z, normal.x, 999, 0)

proc readScenery(art: Path; name: string; isNear = false): Shape {.raises.} =
  readModel(art, "render_" & name & ".shape", isNear)

proc open(r: var Renderer; shape: Shape; look: LookId): Model {.raises.} =
  result = Model(shape: r.openShape(shape), look: look, bones: @[])
  if shape.skinning.len > 0:
    for i in 0..<shape.bones.len: add result.bones, Mat4Identity
  r.prepare(look, skinned = shape.skinning.len > 0)

proc open(r: var Renderer; art: Path; name: string; look: LookId): Model {.raises.} =
  r.open(readScenery(art, name), look)

proc open(r: var Renderer; art: Path; name: string; m: Material): Model {.raises.} =
  r.open(readScenery(art, name), r.openLook(lookOf(m)))

proc rest*(s: var Stage; night: float32; seed = 0)

proc openStage*(r: var Renderer; art: Path): Stage {.raises.} =
  ## Reads the models from `models`, `cuts` and `baked` in `art`, engraves the floor and
  ## plants the greenery.
  let stone = r.open(art, "arena_west", Stone)
  let tower = r.open(art, "buildings_south", Tower)
  result = Stage(
    floor: Model(shape: r.openShape(floorShape(), lines = false),
      look: r.openLook(lookOf(Floor)), bones: @[]),
    pieces: openFloorPieces(r), turns: @[],
    stones: [stone, r.open(art, "arena_middle", stone.look), r.open(art, "arena_east", stone.look)],
    works: r.open(art, "arena_works", Works),
    around: r.open(art, "arena_around", Around),
    stands: r.open(art, "arena_stands", Stands),
    sails: r.open(art, "arena_sails", Sails),
    gong: r.open(art, "arena_gong", Gong),
    petal: r.open(art, "arena_petal", Petal),
    coil: r.open(art, "arena_coil", Coil),
    slug: r.open(art, "arena_slug", Material.Snail),
    buildings: [r.open(art, "buildings_core", Core), tower,
      r.open(art, "buildings_north", tower.look)],
    crowd: openCrowd(r, [readScenery(art, "arena_guest", true), readScenery(art, "arena_guest")],
      [readScenery(art, "arena_crowd", true), readScenery(art, "arena_crowd"),
        readBaked(art, "crowd_far")],
      [readBaked(art, "crowd_flag"), readBaked(art, "crowd_hoof"),
        readBaked(art, "crowd_lantern"), readBaked(art, "crowd_cup"),
        readBaked(art, "crowd_rest")], readScenery(art, "arena_owl"), Riders),
    greenery: openGreenery(r, loadPlants(art / path"baked/arena.plants"), readBaked(art, "life")), emblems: emblemsOf(TheArena))
  r.prepare(result.floor.look, skinned = false)
  r.fix([result.floor.look, result.pieces.floor, stone.look, result.coil.look, result.slug.look],
    planRows())
  for i in 0..<8:
    result.domes[i] = startAt(float32(arctan2(-StandSides[i].nx, -StandSides[i].nz)) +
      float32(i mod 3) * 0.5 - 0.5)
  rest result, 0

proc rest*(s: var Stage; night: float32; seed = 0) =
  ## Before a new match: no cracks or tracks. `seed` picks where the snail starts.
  rest s.crowd, float64(night)
  s.greenery.rest()
  for i in 0..<s.rings.len: s.rings[i] = vec(0, 1, 99, 0)
  for i in 0..<s.vents.len: s.vents[i] = vec(99, 99, s.vents[i].z, 0)
  for i in 0..<s.hits.len:
    s.hits[i] = vec(0, 0, 99, 0)
    s.hitOn[i] = -1
  for i in 0..<s.thuds.len: s.thuds[i] = vec(0, 0, 99, -1)
  for i in 0..<s.wounds.len: s.wounds[i].isOpen = false
  s.shockR = Far
  s.falls = 0
  s.wounded = 0
  s.display = Display()
  s.latch = Latch()
  inc s.snail.matches
  s.snail.way = (seed + s.snail.matches * 5) mod SnailWays.len
  s.snail.side = if (seed div 8 + s.snail.matches) mod 2 == 1: 1 else: -1
  s.snail.since = 0

# What happens

func wallAt(p: Point): float32 =
  ## The wall, or after the walls the edge, that something met at `p`, or -1.
  result = -1
  var near: float32 = 0.9
  for i in 0..<TheArena.walls.len:
    let d = abs(distance(p, nearest(TheArena.walls[i], p)) - TheArena.walls[i].r)
    if d < near:
      near = d
      result = float32(i)
  for i in 0..<TheArena.edges.len:
    let d = abs(p.dot(TheArena.edges[i].normal) + TheArena.edges[i].d)
    if d < near:
      near = d
      result = float32(TheArena.walls.len + i)

proc ringGong(s: var Stage; p: Point; hard: float32): bool =
  ## Whether a gong is at `p`.
  result = false
  for i in 0..<TheArena.gongs.len:
    let gong = TheArena.gongs[i].a
    if not result and within(gong, p, TheArena.gongs[i].r + 0.6) and gong != p:
      let dir = direction(p, gong)
      s.rings[i] = vec(dir.x, dir.z, 0, hard)
      result = true

proc bounce*(s: var Stage; p: Point; times: int) =
  ## A shot bounced at `p` for the `times`th time.
  if not s.ringGong(p, min(1.4'f32, 0.7 + 0.2 * float32(times))):
    s.hits[s.nextHit] = vec(p.x, p.z, 0, min(2'f32, 0.9 + 0.3 * float32(times)))
    s.hitOn[s.nextHit] = wallAt(p)
    s.nextHit = (s.nextHit + 1) mod s.hits.len
  react s.crowd, Bounce, true, p
  scare s.crowd, p, 3.6

proc thud*(s: var Stage; p: Point; hard: float32) =
  ## The moon ran into a stone, which cracks.
  if not s.ringGong(p, min(1.7'f32, 0.5 + hard * 0.09)):
    let wall = wallAt(p)
    if wall >= 0:
      s.thuds[s.nextThud] = vec(p.x, p.z, 0, wall)
      s.nextThud = (s.nextThud + 1) mod s.thuds.len
  react s.crowd, Thud, true, p, float64(hard)
  scare s.crowd, p, 6

proc post*(s: var Stage; half: int; moon: Point) =
  ## The moon hit the post of the half with x below (0) or above (1) zero.
  for i in 0..<TheArena.gongs.len:
    let gong = TheArena.gongs[i].a
    if abs(gong.z) <= 1 and ord(gong.x > 0) == half:
      let dir = direction(moon, gong)
      s.rings[i] = vec(dir.x, dir.z, 0, 1.9)

proc blow*(s: var Stage; p: Point) =
  ## The vent at `p` blows.
  for i in 0..<TheArena.vents.len:
    if within(TheArena.vents[i].p, p, 1):
      s.vents[i].y = s.vents[i].x
      s.vents[i].x = 0

proc shock*(s: var Stage; p: Point; hard: float32) =
  ## A blow that spreads through the grass and lets the gongs hum.
  shake s.greenery, p, float64(hard)
  s.shockAt = p
  s.shockR = 0
  s.shockHard = hard * 0.45

proc wound(s: var Stage; i: int; p: Point; r, stay: float32; isHot = false) =
  s.wounds[i] = Wound(p: p, r: r, stay: stay, isHot: isHot, isOpen: true,
    seed: fraction(float32(s.wounded) * 0.618034 + 0.31))
  inc s.wounded

proc scar*(s: var Stage; p: Point; r, stay: float32; isHot = false) =
  ## The floor breaks; it heals after `stay` seconds. When all places are taken,
  ## the one that would heal first begins to.
  var place = -1
  var soonest = 5
  for i in countdown(high(s.wounds), 5):
    if not s.wounds[i].isOpen: place = i
    if s.wounds[i].stay - s.wounds[i].age <= s.wounds[soonest].stay - s.wounds[soonest].age:
      soonest = i
  if place >= 0: wound s, place, p, r, stay, isHot
  else: s.wounds[soonest].stay = min(s.wounds[soonest].stay, s.wounds[soonest].age)

proc moonFell*(s: var Stage; p: Point) =
  ## A crater for the rest of the match, and a shock.
  wound s, s.falls mod 3, p, 5.6, Far
  inc s.falls
  shock s, p, 1

proc moonSlammed*(s: var Stage; p: Point) =
  ## Into a core. The hole there grows each time.
  let i = if p.x > 0: 4 else: 3
  let r = if s.wounds[i].isOpen: s.wounds[i].r else: 4.2'f32
  wound s, i, p, min(8'f32, r + 1.2), Far
  shock s, p, 1.2
  scare s.crowd, p, 200, 1

# Moving parts

proc update(l: var Latch; dt: float32; isShut: bool) =
  const Whole: float32 = 3.6  ## seconds
  if isShut != l.isShut:
    l.isShut = isShut
    l.since = 0
    l.start = l.x
    l.open = startAt(l.x)
  l.since += dt
  let r = l.since / Whole
  if not l.isShut:
    follow l.open, 0, 0.7, dt
    l.x = l.open.x
  elif r < 1: l.x = l.start + (1 - l.start) * r * r * (1.3 - 0.3 * r)
  else:
    # It snaps shut, and trembles.
    let t = l.since - Whole
    l.x = 1 + (1 - l.start) * 1.7 / Whole / 31 * exp(-4.2 * t) * sin(31 * t)

proc moveDomes(s: var Stage; dt: float32) =
  ## They look where the crowd looks.
  let ball = s.crowd.watching
  for i in 0..<8:
    let p = StandSides[i].corner(TowerOut)
    let goal = heading(ball - p) + 0.18 * sin(s.now * 0.21 + float32(i) * 1.7)
    follow s.domes[i], s.domes[i].x + angleDelta(s.domes[i].x, goal),
      0.55 + float32(i mod 4) * 0.07, dt
    s.works.bones[i] = placed(p.at(bowed(10.4, s.bowOf(p.z)) + 0.02), headingDir(s.domes[i].x))

proc moveHoops(s: var Stage; dt: float32) =
  update s.latch, dt, s.crowd.shut
  let t = s.now
  let shut = s.latch.x
  let leans: array[3, float32] = [0.32 + 0.07 * sin(t * 0.071), 0.52 + 0.1 * sin(t * 0.053 + 2),
    0.21 + 0.04 * sin(t * 0.061 + 4)]
  let rolls: array[3, float32] = [0.08 * sin(t * 0.047 + 1), -0.11 * sin(t * 0.041),
    0.035 * sin(t * 0.037 + 3)]
  const Speeds: array[3, float32] = [0.021, -0.034, 0.013]
  for i in 0..2:
    s.works.bones[FirstHoop + i] = placed(vec3(0, 1.5, 0), point(0, s.mirror))
      .turned(leans[i] + (0.36 - leans[i]) * shut, 0, 0)
      .turned(0, t * Speeds[i] + float32(i), rolls[i] * (1 - shut))

proc moveClocks(s: var Stage) =
  ## Bells and gears stand over the long sides, gates in the short ones. The
  ## gears turn with the scoreboard's seconds.
  let clock = -s.display.shown[0].y
  var side = 0
  var gate = 0
  for i in 0..<8:
    let inward = point(float32(-StandSides[i].nx), float32(-StandSides[i].nz))
    case StandSides[i].kind
    of Long:
      let p = StandSides[i].spot(0, 10.98)
      let bow = s.bowOf(p.z)
      let left = 1 - float32(bow * (1 - FlatShare))
      s.works.bones[FirstBell + side] = placed(p.at(bowed(14.05, bow)), inward)
      var low = Mat4Identity.scaled(1, left, 1)
      low.m[3][1] = float32(Low) * (1 - left)
      let dial = low * placed(StandSides[i].spot(0, 6.05).at(5.62), inward)
        .turned(-0.84, 0, 0)
      let gear = FirstGear + side * 2
      s.works.bones[gear] = dial.moved(-3.95, 2.5, 0.24).turned(0, 0, clock * 2 * Pi / 14)
      s.works.bones[gear + 1] = dial.moved(5.9, 2.72, 0.24).turned(0, 0, -clock * 2 * Pi / 10)
      inc side
    of Short:
      let place = placed(StandSides[i].spot(0, 5.2).at, inward)
      for k in 0..<GateStones: s.works.bones[FirstGate + gate * GateStones + k] = place
      inc gate
    of Slant: discard

func ferryWay(share: float32): Vec3 =
  ## From one landing to the other, around the back of the stadium.
  let angle = Pi - 0.1 - share * (Pi - 0.2)
  let high = smoother((sin(angle) - 0.72) / 0.28)
  result = Vec3(x: 86.8 * cos(angle), y: 0.75 + 15 * high, z: -71 * sin(angle))

func gone(t, over: float32): float32 =
  ## How far at a speed that rises to 1 within `over`.
  if t <= 0: result = 0
  elif t >= over: result = t - over / 2
  else:
    let n = t / over
    result = over * n * n * n * (1 - n / 2)

proc moveFerry(s: var Stage; t: float32) =
  ## 38 s there, 8 s of rest, and back again.
  let trip = (t / 46) mod 2
  let since = min(38'f32, (trip mod 1) * 46)
  let near = min(since, 38 - since)
  let isBack = trip >= 1
  var share = gone(near, 7) / 31
  if isBack == (since < 19): share = 1 - share
  let rowing = smooth(near / 7)
  let p = ferryWay(share)
  let way = ferryWay(share + 0.001) - ferryWay(share - 0.001)
  let level = way.ground
  let ship = placed(p + vec3(0, 0.12 * sin(t * 2.1), 0), direction(Point(), level))
    .turned(0.02 * sin(t * 2.1 + 0.9) - 0.8 * arctan2(way.y, level.length), 0, 0)
    .turned(0, 0, 0.045 * sin(t * 0.83) + 0.06 * rowing).mirrored(s.mirror)
  s.around.bones[Ferry] = ship
  for i in 0..<Oars:
    let isLeft = i mod 2 == 1
    let side: float32 = if isLeft: 1 else: -1
    let row = float32(i div 2)
    let z = -2.55 + row * 1.72
    let far = abs(z / 6.2)
    let stroke = (if isBack: -2.6'f32 else: 2.6'f32) * t - row * 0.55
    s.around.bones[FirstOar + i] = ship
      .moved(-side * 1.95 * pow(1 - pow(far, 2.6'f32), 0.8'f32), 1 + 3.1 * pow(far, 2.7'f32), z)
      .turned(0, (if isLeft: Pi else: 0'f32) + side * 0.5 * cos(stroke) * rowing, 0)
      .turned(-side * (0.55 + 0.5 * sin(stroke)) * rowing, 0,
        0.12 - 0.34 * sin(stroke) * rowing + 1.3 * (1 - smooth(rowing * 2.5)))

proc moveAround(s: var Stage) =
  let t = s.now + 11
  for i in 0..<Hovering.len:
    let it = Hovering[i]
    # Islands and rocks each count from 0.
    let phase = t / it.period * 2 * Pi + float32(i)
    s.around.bones[i] = placed(vec3(it.x, it.y + it.sway * sin(phase), it.z),
      headingDir(it.yaw + 0.05 * sin(phase * 0.31)), it.size)
      .turned(0.02 * sin(phase * 0.7 + 1), 0, 0).turned(0, 0, 0.024 * sin(phase * 0.53))
      .mirrored(s.mirror)
  moveFerry s, t
  for i in 0..<Riders.len: place s.crowd, Riders[i], i, s.around.bones[Riders[i].bone]

func crept(s: Snail): float32 = 0.026 * s.since / (1 + 0.0017 * s.since)
  ## Metres since the match began: it tires.

proc moveSnail(s: var Stage; fx: Effects) =
  ## It creeps on and hides from heroes.
  let way = SnailWays[s.snail.way]
  let turn = degrees(way.start) + way.turn * s.snail.crept / way.r +
    (if s.snail.side < 0: Pi else: 0'f32)
  s.snail.at = point(way.x, way.z) * s.snail.side + headingDir(turn) * way.r
  s.snail.face = point(way.turn * cos(turn), -way.turn * sin(turn))
  var isNear = false
  for u in 0..<MaxHeroes:
    if fx.heroAt(u) and within(fx.seen.units[u].p, s.snail.at, 3.4): isNear = true
  follow s.snail.shy, if isNear: 1'f32 else: 0'f32, if isNear: 13'f32 else: 2.2'f32, fx.dt
  s.snail.since += fx.dt * (1 - min(1'f32, s.snail.shy.x * 1.5))

func ticking(t: float32): float32 =
  ## Whole seconds, with a quick step in between.
  let whole = ceil(t)
  result = whole - smoother((whole - t - 0.7) / 0.3)

func shown(e: var Ease; goal, pace, dt: float32): float32 =
  follow e, goal, pace, dt
  result = e.x

proc update(d: var Display; b: Scoreboard; dt: float32) =
  const Windows: float32 = float32(CoreWindows)
  let isFalling = b.fall > 0
  let isHomeward = b.homeward >= 0
  let says = ticking(if isFalling: b.fall else: clamp(b.homeward, 0, 99))
  if d.isOn and abs(says - d.says) > 1.5: d.off += d.says - says
  d.isOn = true
  d.says = says
  d.off *= exp(-5 * dt)
  let number = max(0'f32, says + d.off)
  let tens = floor(number / 10)
  let full: float32 = if isFalling: max(0'f32, 1 - b.fall / max(1'f32, b.total)) else: 1
  var arc: float32 = 0
  if isFalling: arc = 1 - full
  elif isHomeward: arc = min(1'f32, b.homeward / 60)
  let whose: float32 = if not isHomeward: 0 elif b.isFriendly: -1 else: 1
  let blink = 0.5 + 0.5 * cos((b.left mod 1) * 2 * Pi)
  let alarm: float32 =
    if b.isWarned: 0.25 + 0.75 * blink * blink elif b.isDropping: 1 else: 0
  let wakes = isHomeward or b.isDropping or b.isWarned
  d.shown[0] = vec(tens + max(0'f32, number - tens * 10 - 9), number,
    d.counts.shown(if isFalling or isHomeward: 1'f32 else: 0'f32, 9, dt), d.arc.shown(arc, 6, dt))
  d.shown[1] = vec(d.health[0].shown(max(0'f32, b.health[0]) * Windows, 5, dt),
    d.health[1].shown(max(0'f32, b.health[1]) * Windows, 5, dt), d.full.shown(full, 6, dt),
    d.wakes.shown(if wakes: 1'f32 else: 0'f32, 8, dt))
  d.shown[2] = vec(alarm, if b.isWatching: 1'f32 else: 0'f32, d.whose.shown(whose, 8, dt), 0)

func nearestTremors(fx: Effects): List[8, Tremor] =
  ## The floor shows no more than 8: those nearest to the player.
  result = List[8, Tremor]()
  var used = Bits(0)
  for n in 0..<min(8, fx.frame.tremors.len):
    var best = -1
    var least: float32 = Far
    for i in 0..<fx.frame.tremors.len:
      let one = fx.frame.tremors.items[i]
      let far = abs(distance(one.p, fx.ears) - one.front)
      if i notin used and far < least:
        best = i
        least = far
    if best >= 0:
      incl used, best
      add result, fx.frame.tremors.items[best]

proc moveFloor(s: var Stage; fx: Effects) =
  ## The waves that run through it, and the discs that Mira turns over.
  let tremors = fx.nearestTremors
  for i in 0..<s.tremors.len:
    s.tremors[i] = Vec4()
    s.tremorWays[i] = Vec4()
    if i < tremors.len:
      let one = tremors.items[i]
      if one.high >= 0.01 and one.front > 0:
        s.tremors[i] = vec(one.p.x, one.p.z, one.front, one.high)
        s.tremorWays[i] = vec(one.dir.x, one.dir.z, one.half, one.wide)
  shrink s.turns, 0
  for i in 0..<fx.frame.discs.len:
    let disc = fx.frame.discs.items[i]
    add s.turns, FloorTurn(p: disc.p, r: disc.r, inner: disc.inner,
      angle: disc.angle, over: disc.isOver, color: disc.color)
  for i in 0..<s.wounds.len:
    if s.wounds[i].isOpen:
      s.wounds[i].age += fx.dt
      if s.wounds[i].age - s.wounds[i].stay >= 7: s.wounds[i].isOpen = false

proc moveShock(s: var Stage; dt: float32) =
  if s.shockR < 80:
    let before = s.shockR
    s.shockR += dt * 26
    for i in 0..<TheArena.gongs.len:
      let way = TheArena.gongs[i].a - s.shockAt
      let far = way.length
      let hums = s.rings[i].w * exp(-s.rings[i].z)
      if far > before and far <= s.shockR and hums < s.shockHard:
        s.rings[i] = vec(way.x / far, way.z / far, 0, s.shockHard)

proc ageMarks(s: var Stage; dt: float32) =
  for i in 0..<s.rings.len:
    s.rings[i].z += dt
    if s.rings[i].z > 5: s.rings[i].w = 0
  for i in 0..<s.hits.len:
    s.hits[i].z += dt
    if s.hits[i].z > 2.2: s.hits[i].w = 0
  for i in 0..<s.thuds.len:
    s.thuds[i].z += dt
    if s.thuds[i].z > 24: s.thuds[i].w = -1
  for i in 0..<s.vents.len:
    let vent = s.vents[i]
    s.vents[i] = vec(vent.x + dt, vent.y + dt,
      (vent.z + dt * (0.55 + 9 * exp(-1.1 * vent.x))) mod (2 * Pi), 0)

func anyStandShows(s: Stage): bool =
  result = false
  for i in 0..<8:
    let half = StandSides[i].half
    let count = int(ceil(half / 4))
    for k in 0..<count:
      let along = ((float64(k) + 0.5) / float64(count) - 0.5) * half * 2
      if s.sees(StandSides[i].spot(along, 8).at(5), 8.6): result = true
    if s.sees(StandSides[i].corner(8).at(5), 8.6): result = true

proc update*(s: var Stage; r: var Renderer; fx: Effects; watched: Watched;
    walkers: openArray[Walker]; board: Scoreboard) =
  ## Moves everything on by `fx.dt`. `watched` is what the crowd sees, `walkers`
  ## those who part the grass.
  let dt = fx.dt
  s.mirror = if fx.seen.team == 1: -1 else: 1
  s.now = fx.now
  s.night = fx.night
  s.eye = fx.eye
  s.sight = sightOf(fx.eye)
  # The near stand bows when the camera comes close to it.
  s.bow = smoother((fx.eye.at.z * s.mirror - 28.5) / 8)
  s.standsShow = s.anyStandShows
  update s.display, board, dt
  moveAround s
  update s.crowd, r, watched, float64(s.bow)
  moveDomes s, dt
  moveHoops s, dt
  moveClocks s
  moveSnail s, fx
  moveFloor s, fx
  moveShock s, dt
  ageMarks s, dt
  update s.greenery, r, float64(s.now), float64(dt), float64(s.night), walkers, s.vents
  share r, s.petal.look, [s.vents[0], s.vents[1], s.vents[2], s.vents[3],
    vec(s.now mod 200, 0, 0, 0)]

# Drawing

func floorNumbers(s: Stage): array[35, Vec4] =
  ## What the floor's shader reads: waves, cracks, vents, the snail's slime, the
  ## moon dial.
  result = default(array[35, Vec4])
  for i in 0..7:
    result[i] = s.tremors[i]
    result[8 + i] = s.tremorWays[i]
  var next = 16
  for i in 0..<s.wounds.len:
    if s.wounds[i].isOpen:
      let wound = s.wounds[i]
      let left = 1 - unit((wound.age - wound.stay) / 7)
      result[next] = vec(wound.p.x, wound.p.z,
        wound.r * arrived(wound.age / 0.2) * (if wound.isHot: -1'f32 else: 1'f32),
        floor(left * 100) + wound.seed * 0.99)
      inc next
  for i in 0..3: result[28 + i] = s.vents[i]
  let way = SnailWays[s.snail.way]
  result[32] = vec(s.snail.side * way.x, s.snail.side * way.z, way.r, way.turn)
  result[33] = vec(degrees(way.start) + (if s.snail.side < 0: Pi else: 0'f32),
    s.snail.crept + 0.3, 0, 0)
  result[34] = vec(s.display.shown[1].z, 0, 0, 0)

func stoneNumbers(s: Stage): array[37, Vec4] =
  result = default(array[37, Vec4])
  for i in 0..23: result[i] = s.emblems[i]
  for i in 0..7: result[24 + i] = s.hits[i]
  for i in 0..2: result[32 + i] = s.thuds[i]
  result[35] = vec(s.hitOn[0], s.hitOn[1], s.hitOn[2], s.hitOn[3])
  result[36] = vec(s.hitOn[4], s.hitOn[5], s.hitOn[6], s.hitOn[7])

func isInView(s: Stage; x0: float32): bool =
  ## Whether one of the three parts the stones come in is.
  result = false
  for i in 0..2:
    for k in 0..3:
      if s.sees(Vec3(x: x0 + float32(i - 1) * 12, y: 1, z: float32(k) * 16 - 24), 12.6):
        result = true

proc anyHoopShows(s: Stage): bool =
  ## They are thin and far: looks for them all around.
  result = false
  for i in 0..2:
    for k in 0..<20:
      let p = headingDir(float32(k) * 0.31416) * RingSizes[i]
      let rim = s.works.bones[FirstHoop + i].moved(p.x, 0, p.z)
      if s.sees(vec3(rim.m[3][0], rim.m[3][1], rim.m[3][2]), 12.6): return true

func anyIslandShows(s: Stage): bool =
  result = false
  for i in 0..<AroundSizes.len:
    let p = s.around.bones[i].m[3]
    let below: float32 = if AroundSizes[i] > 20: 7 else: 0
    if s.sees(Vec3(x: p[0], y: p[1] - below, z: p[2]), AroundSizes[i]): result = true

proc drawStands(s: Stage; r: var Renderer; bend, lamps: Vec4) {.raises.} =
  let beat = vec(float32(s.crowd.beats), 0, 0, 0)
  draw r, Figure(shape: s.stands.shape, look: s.stands.look, shadow: false), s.stands.bones,
    [bend, lamps, s.display.shown[0], s.display.shown[1], s.display.shown[2]]
  draw r, Figure(shape: s.sails.shape, look: s.sails.look, shadow: false), s.sails.bones,
    [bend, beat, vec(max(0'f32, float32(s.crowd.shake[0].x)),
      max(0'f32, float32(s.crowd.shake[1].x)), 0, 0), lamps, beat]

proc drawSnail(s: Stage; r: var Renderer; stones: openArray[Vec4]) {.raises.} =
  let p = s.snail.at
  let face = s.snail.face
  if s.sees(p.at(0.5), 1.5):
    let shy = s.snail.shy.x
    let crawl = s.snail.since * 2.6
    draw r, Figure(shape: s.slug.shape, look: s.slug.look, shadow: false,
      place: placed(p.at, face).scaled(1 - 0.15 * shy, 1 - 0.35 * shy,
        (1 + 0.06 * sin(crawl)) * (1 - 0.6 * shy))), s.slug.bones, stones
    draw r, Figure(shape: s.coil.shape, look: s.coil.look,
      place: placed(offset(p, face, 0.035 * sin(crawl - 1)).at(-0.07 * shy), face)),
      s.coil.bones, stones

proc draw*(s: var Stage; r: var Renderer) {.raises.} =
  ## Adds it all to the frame, but for the buildings.
  let lamps = vec(float32(s.crowd.lamps), 0, 0, 0)
  let floorNumbers = s.floorNumbers
  let stones = s.stoneNumbers
  draw r, Figure(shape: s.floor.shape, look: s.floor.look, shadow: false), [], floorNumbers
  draw r, s.pieces, s.turns, floorNumbers
  for i in 0..2:
    if s.isInView(float32(i - 1) * 36):
      draw r, Figure(shape: s.stones[i].shape, look: s.stones[i].look), [], stones
  if s.standsShow: drawStands s, r, vec(s.mirror, s.bow, 0, 0), lamps
  if s.standsShow or s.anyHoopShows:
    draw r, Figure(shape: s.works.shape, look: s.works.look, shadow: false), s.works.bones, [lamps]
  if s.anyIslandShows:
    draw r, Figure(shape: s.around.shape, look: s.around.look, shadow: false), s.around.bones,
      [lamps]
  for i in 0..<TheArena.gongs.len:
    let gong = TheArena.gongs[i]
    draw r, Figure(shape: s.gong.shape, look: s.gong.look,
      place: placed(gong.a.at, point(0, 1)).scaled(gong.r, 1, gong.r)), [], [s.rings[i]]
  for i in 0..<TheArena.vents.len:
    for k in 0..7:
      draw r, Figure(shape: s.petal.shape, look: s.petal.look,
        place: placed(TheArena.vents[i].p.at, headingDir((float32(k) + 0.5) * Pi / 4)))
  draw s.greenery, r, s.sight, float64(s.night), float64(min(1'f32, 0.4 + 0.6 * s.detail))
  drawSnail s, r, stones
  let coarser = if s.detail > 0.9: 0 elif s.detail > 0.5: 1 else: 2
  draw s.crowd, r, s.eye, s.sight, float64(s.bow), s.standsShow, r.pictureHeight, coarser

proc draw*(s: Stage; r: var Renderer; what: BuildingModel; p: Point; color: Color;
    bones: openArray[Mat4]; numbers: openArray[Vec4]; flash: float32 = 0) {.raises.} =
  ## A building, turned as the player's team looks at the stadium.
  draw r, Figure(shape: s.buildings[what].shape, look: s.buildings[what].look,
    place: placed(p.at, point(0, s.mirror)), clear: Lamp, team: color, flash: flash),
    bones, numbers

# Opening

func wetAt(age, start: float32; middle: Point): Vec4 =
  ## `Figure.wet` of what begins to dry at `start`.
  let t = (age - start) / 1.05
  result = Dry
  if t < 1:
    result = vec(clamp(age / 0.42, 0.01, 1),
      if t > 0: 2.6 * t * (0.35 + 0.65 * t) else: -9'f32, middle.x, middle.z)

proc paintIn*(s: Stage; r: var Renderer; age: float32): bool =
  ## Paints the stadium in: first lines on bare paper, then colour that spreads
  ## from the middle, the sky and what is large before the rest. `age` is in
  ## seconds since it was first drawn; false once everything is dry. Call it
  ## before each `draw` until then.
  let at = s.eye.onScreen(vec3(0, 0, 0))
  let middle = point((at.x * 0.5 + 0.5) * s.eye.aspect, at.y * 0.5 + 0.5)
  var looks = @[s.around.look, s.floor.look, s.works.look, s.stands.look, s.stones[0].look,
    s.buildings[BuildingModel.Core].look, s.buildings[BuildingModel.South].look, s.gong.look,
    s.sails.look]
  let leaves = s.greenery.looks
  let people = s.crowd.looks
  for i in 0..<leaves.len: add looks, leaves[i]
  for i in 0..<people.len: add looks, people[i]
  add looks, s.petal.look
  add looks, s.coil.look
  add looks, s.slug.look
  paintSkyIn r, wetAt(age, 0.42, middle)
  result = false
  for i in 0..<looks.len:
    let wet = wetAt(age, 0.42 + 0.1 * float32(i + 1), middle)
    if wet.y < 9: result = true
    paintIn r, looks[i], wet, clamp(age / 0.7, 0, 1)
