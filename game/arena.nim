## What a circle or a shot meets in the stadium, and the ways around its walls.
## What heroes build and the moon come on top, in `motion`.

{.feature: "staticContracts".}

import std/math
import ../core/[points, pools, stadium]
import defs

export stadium

type
  RayHit* = object
    hit*: bool
    d*: float32               ## how far the way is free
    normal*: Point
    onSolid*: bool            ## false for the stadium's edge
    solid*: Solid

const
  TallSolids* = 30

proc buildSolids(): List[48, Solid] =
  result = List[48, Solid]()
  for i in 0..<16: add result, TheArena.walls[i]
  for i in 0..<8: add result, TheArena.gongs[i]
  for team in 0..1:
    let core = FirstBuilding + team * BuildingsEach
    add result, Solid(kind: Building, a: Cores[team], b: Cores[team], r: CoreRadius, isTall: true,
      owner: core)
    for i in 0..1:
      add result, Solid(kind: Building, a: Lighthouses[team][i], b: Lighthouses[team][i],
        r: LighthouseRadius, isTall: true, owner: core + 1 + i)
  for i in 0..<16:
    let one = TheArena.cover[i]
    add result, Solid(kind: Cover, a: one.p, b: one.p, r: one.r)
  for i in 0..<result.len:
    let a = result.items[i].a
    let b = result.items[i].b
    result.items[i].middle = lerp(a, b, 0.5)
    result.items[i].span = distance(a, b) / 2 + result.items[i].r

let Solids*: List[48, Solid] = buildSolids()
  ## `TallSolids` walls, gongs and buildings, then cover.

# A map of the arena with a cell a meter

const
  MapW = 109
  MapH = 61
  Cells = MapW * MapH

type Cell = range[0..Cells - 1]

func cellPoint(i: Cell): Point = point(float32(i mod MapW - 54), float32(i div MapW - 30))

func cellAt(p: Point): Cell =
  let x = clamp(int(p.x + 54.5), 0, MapW - 1)
  let z = clamp(int(p.z + 30.5), 0, MapH - 1)
  {.assume: 0 <= x and x < MapW and 0 <= z and z < MapH.}  # clamped
  result = z * MapW + x

# Which solids are near, so that nobody has to ask them all

const
  NearFor: float32 = 3        ## the largest circle that the lists are made for
  HalfCell: float32 = 0.72    ## from the middle of a cell to its corners
  NearItems = 24000

type
  SolidId* = range[0'i8..47'i8] ## a place in `Solids`

  NearMap = object
    ## Of cell `i` the solids `items[first[i]..<first[i + 1]]`, low ones last.
    ## After the last cell there is a list of all.
    first: array[Cells + 2, range[0'i32..NearItems.int32]]
    items: List[NearItems, SolidId]

  Near* = object
    ## The places `first..<past` in `nearSolid`.
    first*, past*: range[0..NearItems]

func nearest*(solid: Solid; p: Point): Point =
  ## The point of its middle line that is closest to `p`.
  if solid.isLong: nearestOnSegment(solid.a, solid.b, p) else: solid.a

proc mapNear(): NearMap =
  result = NearMap()
  for c in 0..Cells:
    result.first[c] = int32(result.items.len)
    for i in 0..<Solids.len:
      if c == Cells or within(nearest(Solids.items[i], cellPoint(c)), cellPoint(c),
          Solids.items[i].r + NearFor + HalfCell):
        add result.items, SolidId(i)
  result.first[Cells + 1] = int32(result.items.len)

let TheNear: NearMap = mapNear()

func near*(p: Point; r: float32): Near =
  ## The solids that a circle at `p` may touch, and some more.
  var c: range[0..Cells] = Cells
  if r <= NearFor: c = cellAt(p)
  result = Near(first: int(TheNear.first[c]), past: int(TheNear.first[c + 1]))

func nearSolid*(i: range[0..NearItems - 1]): SolidId = TheNear.items.items[i]

# Rays and room

func inside(edge: Edge; p: Point): float32 = p.dot(edge.normal) + edge.d
  ## How far `p` is from one side of the stadium.

func wayTo(edge: Edge; p, dir: Point; r: float32): float32 =
  ## How far a circle gets along `dir` before that side.
  let toward = -dir.dot(edge.normal)
  result = Far
  if toward > 1e-6:
    let gap = edge.inside(p) - r
    result = if gap > 0: gap / toward else: 0

func rayTip(p, dir, tip: Point; reach: float32; hit: var RayHit) =
  let d = rayCircle(p, dir, tip, reach)
  if d < hit.d:
    hit.hit = true
    hit.d = d
    hit.normal = direction(tip, offset(p, dir, d), -dir)

func rayBar(p, dir: Point; bar: Solid; reach: float32; hit: var RayHit) =
  ## First the flank that `p` faces, then the round ends.
  let along = direction(bar.a, bar.b)
  let flank = perpendicular(along)
  let side = (p - bar.a).dot(flank)
  let normal = if side >= 0: flank else: -flank
  let toward = -dir.dot(normal)
  if toward > 1e-6:
    let gap = abs(side) - reach
    let d: float32 = if gap > 0: gap / toward else: 0
    let at = (offset(p, dir, d) - bar.a).dot(along)
    if at >= 0 and at <= distance(bar.a, bar.b):
      if d < hit.d:
        hit.hit = true
        hit.d = d
        hit.normal = normal
      return
  rayTip(p, dir, bar.a, reach, hit)
  rayTip(p, dir, bar.b, reach, hit)

func raySolid(p, dir: Point; solid: Solid; r: float32; hit: var RayHit) =
  if solid.isLong: rayBar(p, dir, solid, solid.r + r, hit)
  else: rayTip(p, dir, solid.a, solid.r + r, hit)

func meets*(solid: Solid; p, dir: Point; far, r: float32): RayHit =
  ## A circle of radius `r` going `far` along `dir`.
  result = RayHit(d: far)
  raySolid(p, dir, solid, r, result)
  if result.hit:
    result.onSolid = true
    result.solid = solid

func firstHit*(p, dir: Point; far, r: float32): RayHit =
  ## The first tall solid of the arena, or its edge.
  result = RayHit(d: far)
  for i in 0..<8:
    let d = TheArena.edges[i].wayTo(p, dir, r)
    if d < result.d:
      result.hit = true
      result.d = d
      result.normal = TheArena.edges[i].normal
  var struck: range[-1..47] = -1
  for i in 0..<TallSolids:
    # Most are nowhere near the way.
    let middle = Solids.items[i].middle
    let closest = offset(p, dir, clamp((middle - p).dot(dir), 0, result.d))
    if within(closest, middle, Solids.items[i].span + r):
      let before = result.d
      raySolid(p, dir, Solids.items[i], r, result)
      if result.d < before: struck = i
  if struck >= 0:
    result.onSolid = true
    result.solid = Solids.items[struck]

func insideBy*(p: Point): float32 =
  ## How far `p` is from the stadium's edge; negative outside.
  result = Far
  for i in 0..<8:
    let d = TheArena.edges[i].inside(p)
    if d < result: result = d

func edgeDistance*(p, dir: Point; r: float32): float32 =
  ## How far a circle gets along `dir` before the stadium's edge.
  result = Far
  for i in 0..<8:
    let d = TheArena.edges[i].wayTo(p, dir, r)
    if d < result: result = d

func edgeNormal*(p: Point): Point =
  ## Of the side that `p` is closest to.
  var best = Far
  result = Forward
  for i in 0..<8:
    let d = TheArena.edges[i].inside(p)
    if d < best:
      best = d
      result = TheArena.edges[i].normal

func putInside*(p: Point; r: float32): Point =
  result = p
  for pass in 0..1:
    for i in 0..<8:
      let d = TheArena.edges[i].inside(result) - r
      if d < 0: result -= TheArena.edges[i].normal * d

func hasRoom*(p: Point; r: float32; overCover = false): bool =
  ## Whether a circle fits between the solids; `overCover` ignores the low ones.
  result = insideBy(p) >= r
  if result:
    let some = near(p, r)
    for n in some.first..<some.past:
      let i = nearSolid(n)
      if overCover and i >= TallSolids: break
      let away = p - nearest(Solids.items[i], p)
      let reach = Solids.items[i].r + r
      if away.dot(away) < reach * reach: return false

func grassAt*(p: Point): int8 =
  ## The patch of tall grass at `p`, or -1.
  result = -1
  for i in 0..<10:
    if within(TheArena.grass[i].p, p, TheArena.grass[i].r): return int8(i)

func canArrive*(p: Point; team: int8): bool {.requires: 0 <= team and team <= 1.} =
  ## Nobody lands or comes out of a hole close to the enemy's core.
  not within(Cores[1 - team], p, LandingFromCore)

# The crab's lane

const Lane: array[11, Point] = [
  Point(x: -45, z: 0), Point(x: -28.5, z: 0), Point(x: -26.5, z: -3.3),
  Point(x: -22.5, z: -3.3), Point(x: -19, z: 0), Point(x: 0, z: 0), Point(x: 19, z: 0),
  Point(x: 22.5, z: 3.3), Point(x: 26.5, z: 3.3), Point(x: 28.5, z: 0), Point(x: 45, z: 0)]

func laneProgress*(p: Point): float32 =
  ## How far along the lane its nearest point to `p` is.
  var best = Far
  var before: float32 = 0
  result = 0
  for i in 1..10:
    let q = nearestOnSegment(Lane[i - 1], Lane[i], p)
    let d = distance(p, q)
    if d < best:
      best = d
      result = before + distance(Lane[i - 1], q)
    before += distance(Lane[i - 1], Lane[i])

func lanePoint*(at: float32): Point =
  var left = at
  result = Lane[0]
  for i in 1..10:
    if left <= 0: return
    let piece = distance(Lane[i - 1], Lane[i])
    if left < piece: return offset(Lane[i - 1], direction(Lane[i - 1], Lane[i]), left)
    left -= piece
    result = Lane[i]

# The moon's ways around the walls, looked up in maps with a cell a meter. Each
# goal has a map of the steps to it, from which a map of directions is made.

const
  Unreached: float32 = 1e6

type
  Steps = array[Cells, float32]
  Ways = array[Cells, Point] ## zero where the straight way will do

func isGoal(p: Point; goal: range[0'i8..2'i8]): bool =
  ## The cores, or for `NoTeam` the strip along the middle.
  if goal == NoTeam: abs(p.z) <= 4.5
  else: within(p, Cores[goal], CoreRadius + MoonRadius + 1.5)

proc countSteps(goal: range[0'i8..2'i8]): Steps =
  result = default(Steps)
  var open = default(array[Cells, bool])
  var front: seq[Cell] = @[]
  for i in 0..<Cells:
    open[i] = hasRoom(cellPoint(i), MoonRadius * 0.9, true)
    result[i] = Unreached
    if (open[i] or goal != NoTeam) and isGoal(cellPoint(i), goal):
      # A core is a solid itself, so its cells are goals though not open.
      result[i] = 0
      add front, i
  while len(front) > 0:
    var next: seq[Cell] = @[]
    for i in 0..<len(front):
      let c = front[i]
      for dz in -1..1:
        for dx in -1..1:
          let x = c mod MapW + dx
          let z = c div MapW + dz
          if x >= 0 and z >= 0 and x < MapW and z < MapH:
            let n = z * MapW + x
            let step: float32 = if dx != 0 and dz != 0: 1.4142 else: 1
            if open[n] and result[n] > result[c] + step + 0.001:
              result[n] = result[c] + step
              add next, n
    front = next

func downhill(steps: Steps; cell: Cell): Point =
  ## The way to fewer steps: the mean of all that lead there within two cells,
  ## and the best of them. Zero when none does.
  let cx = cell mod MapW
  let cz = cell div MapW
  let here = min(steps[cell], 1000)
  var sum = Point()
  var best = Point()
  var most: float32 = 0
  for dz in -2..2:
    for dx in -2..2:
      let x = cx + dx
      let z = cz + dz
      if x >= 0 and z >= 0 and x < MapW and z < MapH and (dx != 0 or dz != 0):
        let there = steps[z * MapW + x]
        # A cell two away counts only when the one between is open.
        let mx = cx + dx div 2
        let mz = cz + dz div 2
        {.assume: 0 <= mx and mx < MapW and 0 <= mz and mz < MapH.}  # between two that are
        let isBarred = here < 1000 and steps[mz * MapW + mx] == Unreached
        if there < here and not isBarred:
          let way = point(float32(dx), float32(dz))
          let pull = (here - there) / way.length
          sum += way * pull
          if pull > most:
            most = pull
            best = way * pull
  sum += best * 4
  result = normalized(sum, Point())

proc mapWays(goal: range[0'i8..2'i8]): Ways =
  result = default(Ways)
  let steps = countSteps(goal)
  for i in 0..<Cells:
    let p = cellPoint(i)
    var isStraight = false
    if goal != NoTeam:
      # Half a cell wider than the moon, so that it holds in the whole cell.
      let core = Cores[goal]
      let far = distance(p, core) - CoreRadius - MoonRadius - 0.6
      isStraight = far <= 0 or not firstHit(p, direction(p, core), far, MoonRadius + 0.5).hit
    if not isStraight: result[i] = downhill(steps, i)

proc mapRoomy(): array[Cells, bool] =
  ## Where nothing touches the moon anywhere in the cell.
  result = default(array[Cells, bool])
  for i in 0..<Cells: result[i] = hasRoom(cellPoint(i), MoonRadius + HalfCell, true)

let
  MiddleWays: Ways = mapWays(NoTeam)
  CoreWays: array[2, Ways] = [mapWays(0), mapWays(1)]
  Roomy: array[Cells, bool] = mapRoomy()

func isRoomy*(p: Point): bool = Roomy[cellAt(p)]
  ## Whether the moon can't touch a wall or the edge here.

func towardMiddle*(p: Point): Point =
  ## Zero in the middle strip.
  if abs(p.z) <= 4.5: result = Point()
  else:
    result = MiddleWays[cellAt(p)]
    if result == Point(): result = point(0, if p.z > 0: -1'f32 else: 1'f32)

func towardCore*(p: Point; team: int8): Point {.requires: 0 <= team and team <= 1.} =
  result = CoreWays[team][cellAt(p)]
  if result == Point(): result = direction(p, Cores[team])
