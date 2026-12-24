## The stadium's shape: its edge, walls, gongs, low cover, grass and vents. The
## rules play in it, and the floor is drawn from it. It never changes.

{.feature: "staticContracts".}

import kinds, points

type
  Edge* = object
    ## One side of the stadium: inside is `p.dot(normal) + d >= 0`.
    normal*, a*, b*: Point
    d*: float32

  SolidKind* {.pure.} = enum
    Wall, Gong, Cover, Building, MoonBall, Hedge

  Solid* = object
    ## A post at `a`, or with `isLong` a rounded bar from `a` to `b`.
    kind*: SolidKind
    a*, b*: Point
    r*: float32
    middle*: Point            ## of the arena's own, a circle around all of it
    span*: float32
    isLong*: bool
    isTall*: bool             ## stops shots and units in the air
    owner*: MaybeUnit = Nobody   ## who has put it up

  CoverLook* {.pure.} = enum
    Rock, Stump, Crystal, Mushroom

  Cover* = object
    p*: Point
    r*: float32
    look*: CoverLook

  Patch* = object
    p*: Point
    r*: float32

  VentSpot* = object
    p*, dir*: Point
    dist*: float32

  Arena* = object
    ## Everything twice, once for each side.
    edges*: array[8, Edge]
    walls*: array[16, Solid]
    gongs*: array[8, Solid]
    cover*: array[16, Cover]
    grass*: array[10, Patch]
    vents*: array[4, VentSpot]

const
  Cores*: array[2, Point] = [Point(x: -45, z: 0), Point(x: 45, z: 0)]
  Lighthouses*: array[2, array[2, Point]] = [
    [Point(x: -25, z: 15.5), Point(x: -25, z: -15.5)],
    [Point(x: 25, z: 15.5), Point(x: 25, z: -15.5)]]

func turned(solid: Solid): Solid =
  ## The same on the other side.
  result = solid
  result.a = -solid.a
  result.b = -solid.b

func opposite(look: CoverLook): CoverLook =
  case look
  of Rock: Rock
  of Stump, Mushroom: Crystal
  of Crystal: Mushroom

proc buildEdges(): array[8, Edge] =
  const corners: array[8, Point] = [
    Point(x: -41, z: -30), Point(x: 41, z: -30), Point(x: 54, z: -17), Point(x: 54, z: 17),
    Point(x: 41, z: 30), Point(x: -41, z: 30), Point(x: -54, z: 17), Point(x: -54, z: -17)]
  result = default(array[8, Edge])
  for i in 0..<8:
    let a = corners[i]
    let b = corners[(i + 1) mod 8]
    let normal = -perpendicular(direction(a, b))
    result[i] = Edge(normal: normal, a: a, b: b, d: -normal.dot(a))

proc buildArena(): Arena =
  const bars: array[8, array[2, Point]] = [
    [Point(x: -34.5, z: -9.5), Point(x: -28.5, z: -9.5)],
    [Point(x: -34.5, z: 9.5), Point(x: -28.5, z: 9.5)],
    [Point(x: -20, z: -9.5), Point(x: -12.5, z: -13.5)],
    [Point(x: -20, z: 9.5), Point(x: -12.5, z: 13.5)],
    [Point(x: -17.5, z: -25), Point(x: -11.5, z: -25)],
    [Point(x: -17.5, z: 25), Point(x: -11.5, z: 25)],
    [Point(x: -31.5, z: -24.5), Point(x: -31.5, z: -30)],
    [Point(x: -31.5, z: 24.5), Point(x: -31.5, z: 30)]]
  const posts: array[4, Patch] = [
    Patch(p: Point(x: 0, z: -14.5), r: 1.3), Patch(p: Point(x: -24.5, z: 0), r: 1.3),
    Patch(p: Point(x: -10.6, z: -9.3), r: 1.1), Patch(p: Point(x: -10.6, z: 9.3), r: 1.1)]
  const cover: array[8, Cover] = [
    Cover(p: Point(x: -21.5, z: -10.3), r: 0.9, look: Rock),
    Cover(p: Point(x: -21.5, z: 10.3), r: 0.9, look: Mushroom),
    Cover(p: Point(x: -8.4, z: -16.6), r: 0.9, look: Crystal),
    Cover(p: Point(x: -8.4, z: 16.6), r: 0.9, look: Stump),
    Cover(p: Point(x: -41, z: -13.5), r: 1, look: Rock),
    Cover(p: Point(x: -41, z: 13.5), r: 1, look: Rock),
    Cover(p: Point(x: -34, z: -5.2), r: 0.8, look: Rock),
    Cover(p: Point(x: -34, z: 5.2), r: 0.8, look: Rock)]
  const grass: array[5, Patch] = [
    Patch(p: Point(x: -8, z: -26), r: 3.2), Patch(p: Point(x: -22, z: -26), r: 2.8),
    Patch(p: Point(x: -22, z: 26), r: 2.8), Patch(p: Point(x: -15, z: -7.2), r: 2.4),
    Patch(p: Point(x: -15, z: 7.2), r: 2.4)]

  result = Arena(edges: buildEdges())
  for i in 0..<8:
    let wall = Solid(kind: Wall, a: bars[i][0], b: bars[i][1], r: 1, isLong: true, isTall: true)
    result.walls[2 * i] = wall
    result.walls[2 * i + 1] = turned(wall)
  for i in 0..<4:
    let gong = Solid(kind: Gong, a: posts[i].p, b: posts[i].p, r: posts[i].r, isTall: true)
    result.gongs[2 * i] = gong
    result.gongs[2 * i + 1] = turned(gong)
  for i in 0..<8:
    let one = cover[i]
    result.cover[2 * i] = one
    result.cover[2 * i + 1] = Cover(p: -one.p, r: one.r, look: opposite(one.look))
  for i in 0..<5:
    result.grass[2 * i] = grass[i]
    result.grass[2 * i + 1] = Patch(p: -grass[i].p, r: grass[i].r)
  for i in 0..1:
    let side: float32 = if i == 0: 1 else: -1
    let p = point(-26, -25.5 * side)
    let dir = direction(p, point(-5, -5 * side))
    result.vents[2 * i] = VentSpot(p: p, dir: dir, dist: 27)
    result.vents[2 * i + 1] = VentSpot(p: -p, dir: -dir, dist: 27)

let TheArena*: Arena = buildArena()
