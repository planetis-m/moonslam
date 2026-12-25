## How bots find their way: how far the nearest solid is, straight lines that are
## free to walk, and paths around walls and the moon.

{.feature: "staticContracts".}

import std/math
import ../core/[points, pools, ticks]
import ../game/[arena, defs, motion, state]

const
  # A map of the distance to the nearest solid, every half meter
  FineStep: float32 = 0.5
  FineW = 217
  FineH = 121
  # The cells that paths are made of
  CellSize: float32 = 1.5
  CellsW = 73
  CellsH = 41
  Cells = CellsW * CellsH
  BesideWall: float32 = 1.35  ## what a cell close to a wall costs; others cost 1
  SearchFar = 4               ## rings around a blocked cell
  WayKept = 16                ## points of a path; it is made anew before they run out
  LookFar = 9                 ## of them are tried for a short cut
  WayFor = ticks(1.2)
  GoalMoves: float32 = 1.5    ## then the path is made anew too
  Slim: float32 = 0.75        ## half as wide as what walks a straight line
  Beside: float32 = 0.95      ## how close to a wall one can walk

type
  Way* = List[WayKept, Point]

  Feet* = object
    ## Walks somebody to a goal, with a new path when it is needed.
    way: Way
    goal: Point
    madeAt: int32 = Never

  Cell = range[0..Cells - 1]

  SmallCell = range[0'i16..int16(Cells - 1)]

  Open = object
    cost: float32             ## with a guess of what is left
    cell: SmallCell

  Search = object
    ## Of one path. `sums` counts from the start, 0 for a cell not reached yet.
    sums: array[Cells, float32]
    before: array[Cells, SmallCell]
    isClosed: array[Cells, bool]
    heap: List[Cells, Open]

# Distances

proc measure(): array[FineW * FineH, float32] =
  result = default(array[FineW * FineH, float32])
  for row in 0..<FineH:
    for column in 0..<FineW:
      let p = point(float32(column - 108) * FineStep, float32(row - 60) * FineStep)
      var room = insideBy(p)
      for i in 0..<Solids.len:
        let solid = Solids.items[i]
        room = min(room, distance(p, nearest(solid, p)) - solid.r)
      result[row * FineW + column] = room

let Rooms: array[FineW * FineH, float32] = measure()

func openness*(p: Point): float32 =
  ## How far the nearest solid or the edge is; -1 outside. Knows neither the
  ## heroes' walls nor the moon.
  let column = p.x / FineStep + 108
  let row = p.z / FineStep + 60
  if not (column >= 0 and row >= 0 and column < float32(FineW - 1) and
      row < float32(FineH - 1)):
    return -1
  let c = int(column)
  let r = int(row)
  {.assume: 0 <= c and c < FineW - 1 and 0 <= r and r < FineH - 1.}  # like the floats
  let i = r * FineW + c
  let x = column - float32(c)
  let z = row - float32(r)
  result = (Rooms[i] * (1 - x) + Rooms[i + 1] * x) * (1 - z) +
    (Rooms[i + FineW] * (1 - x) + Rooms[i + FineW + 1] * x) * z

func openAhead*(p, dir: Point; far, r: float32): float32 =
  ## How much of `far` a circle can walk along `dir`.
  result = 0
  while result < far:
    let room = openness(offset(p, dir, result)) - r
    if room < 0 and result > 0.3: return
    result += max(0.3'f32, room)
  result = far

func meetsWall*(w: World; a, b: Point; team: int8; r: float32): bool =
  ## Whether a hero's wall stands between the two points.
  result = false
  for i in 0..<w.walls.top:
    if w.stands(i) and w.walls.items[i].stops(team):
      let c = w.walls.items[i].a
      let d = w.walls.items[i].b
      let reach = w.walls.items[i].half + r
      if segmentsCross(a, b, c, d) or segmentDistance(a, c, d) < reach or
          segmentDistance(b, c, d) < reach or segmentDistance(c, a, b) < reach or
          segmentDistance(d, a, b) < reach:
        return true

func isBarred*(w: World; a, b: Point; team: int8; r: float32): bool =
  ## By a hero's wall, or by a moon that one doesn't stand at already.
  let ball = w.units[MoonPlace].p
  result = w.moonBlocks and distance(ball, a) > MoonRadius + r and
    segmentDistance(ball, a, b) < MoonRadius + r
  if not result: result = w.meetsWall(a, b, team, r)

# Paths

func cellPoint(i: Cell): Point =
  point(float32(i mod CellsW - 36) * CellSize, float32(i div CellsW - 20) * CellSize)

func cellAt(p: Point): Cell =
  let x = clamp(int(p.x / CellSize + 36.5), 0, CellsW - 1)
  let z = clamp(int(p.z / CellSize + 20.5), 0, CellsH - 1)
  {.assume: 0 <= x and x < CellsW and 0 <= z and z < CellsH.}  # clamped
  result = z * CellsW + x

proc priceCells(): array[Cells, float32] =
  result = default(array[Cells, float32])
  for i in 0..<Cells:
    let room = openness(cellPoint(i))
    result[i] = if room < Beside: 0'f32 elif room < 1.6: BesideWall else: 1'f32

let Prices: array[Cells, float32] = priceCells() ## 0 is blocked

func openCell(p: Point): range[-1..Cells - 1] =
  ## The nearest cell to walk in, or -1.
  let here = cellAt(p)
  if Prices[here] > 0: return here
  result = -1
  var best = Far
  for ring in 1..SearchFar:
    for dz in -ring..ring:
      for dx in -ring..ring:
        let x = here mod CellsW + dx
        let z = here div CellsW + dz
        if x >= 0 and z >= 0 and x < CellsW and z < CellsH:
          let cell = z * CellsW + x
          let far = distance(p, cellPoint(cell))
          if Prices[cell] > 0 and far < best:
            best = far
            result = cell
    if result >= 0: return

func add(heap: var List[Cells, Open]; open: Open) =
  if heap.len < Cells:
    var i: Cell = heap.len
    inc heap.len
    while i > 0 and heap.items[(i - 1) div 2].cost > open.cost:
      heap.items[i] = heap.items[(i - 1) div 2]
      i = (i - 1) div 2
    heap.items[i] = open

func takeFirst(heap: var List[Cells, Open]): Cell {.requires: heap.len > 0.} =
  result = Cell(heap.items[0].cell)
  let last = heap.items[heap.len - 1]
  dec heap.len
  var i: Cell = 0
  while true:
    var next = i * 2 + 1
    if next >= heap.len: break
    if next + 1 < heap.len and heap.items[next + 1].cost < heap.items[next].cost: inc next
    if heap.items[next].cost >= last.cost: break
    heap.items[i] = heap.items[next]
    i = next
  heap.items[i] = last

func guess(a, goal: Cell): float32 =
  let dx = float32(abs(a mod CellsW - goal mod CellsW))
  let dz = float32(abs(a div CellsW - goal div CellsW))
  result = max(dx, dz) + 0.4142'f32 * min(dx, dz)

func close(s: var Search; bar: Solid; start: Cell; reach: float32) =
  ## Shuts the cells within `reach` of it, but for the one where one starts.
  let half = distance(bar.a, bar.b) / 2 + reach
  let middle = lerp(bar.a, bar.b, 0.5)
  let low = cellAt(middle - point(half, half))
  let high = cellAt(middle + point(half, half))
  for z in low div CellsW..high div CellsW:
    for x in low mod CellsW..high mod CellsW:
      let cell = z * CellsW + x
      if cell != start and segmentDistance(cellPoint(cell), bar.a, bar.b) < reach:
        s.isClosed[cell] = true

func closeBarred(s: var Search; w: World; start, goal: Cell; team: int8) =
  ## Cells at the moon and at the enemy's walls.
  let ball = w.units[MoonPlace].p
  if w.moonBlocks: close s, Solid(a: ball, b: ball), start, MoonRadius + 1.1
  for i in 0..<w.walls.top:
    if w.stands(i) and w.walls.items[i].stops(team):
      let wall = w.walls.items[i]
      close s, Solid(a: wall.a, b: wall.b), start, wall.half + Beside
  s.isClosed[goal] = false

func widen(s: var Search; cell, goal: Cell) =
  ## Looks at the eight cells around.
  let column = cell mod CellsW
  let row = cell div CellsW
  for dz in -1..1:
    for dx in -1..1:
      let x = column + dx
      let z = row + dz
      if (dx != 0 or dz != 0) and x >= 0 and z >= 0 and x < CellsW and z < CellsH:
        let next = z * CellsW + x
        let isAcross = dx != 0 and dz != 0
        # Not between two corners.
        let isCut = isAcross and
          (Prices[row * CellsW + x] == 0 or Prices[z * CellsW + column] == 0)
        if not s.isClosed[next] and not isCut:
          let cost = Prices[next]
          if cost > 0:
            let sum = s.sums[cell] + cost * (if isAcross: 1.4142'f32 else: 1'f32)
            if s.sums[next] == 0 or sum < s.sums[next]:
              s.sums[next] = sum
              s.before[next] = SmallCell(cell)
              add s.heap, Open(cost: sum + guess(next, goal), cell: SmallCell(next))

func findWay(w: World; a, b: Point; team: int8): Way =
  ## The first points to walk through from `a` to `b`; none when there is no way.
  result = Way()
  let start = openCell(a)
  let goal = openCell(b)
  if start < 0 or goal < 0: return
  if start == goal:
    add result, b
    return
  var s = Search()
  # From the goal, so that the way can be read off forward.
  closeBarred s, w, start, goal, team
  add s.heap, Open(cost: guess(goal, start), cell: SmallCell(goal))
  s.sums[goal] = 0.0001
  while s.heap.len > 0 and not s.isClosed[start]:
    let cell = s.heap.takeFirst
    if not s.isClosed[cell]:
      s.isClosed[cell] = true
      if cell != start: widen s, cell, start
  if s.isClosed[start]:
    var cell = Cell(s.before[start])
    while cell != goal and result.len < WayKept:
      add result, cellPoint(cell)
      cell = Cell(s.before[cell])
    if result.len < WayKept: add result, b

func isStraight(w: World; p, q: Point; team: int8; slack, r: float32): bool =
  let far = distance(p, q)
  result = openAhead(p, direction(p, q), far, r) >= far - slack and
    not w.isBarred(p, q, team, Beside)

func shortCut(way: var Way; w: World; p: Point; team: int8) =
  ## Drops the points that needn't be walked through.
  var skip: range[0..WayKept] = 0
  for i in countdown(LookFar - 1, 1):
    if i < way.len and w.isStraight(p, way.items[i], team, 0.3, 0.8):
      skip = i
      break
  if skip + 1 < way.len and within(p, way.items[skip], 0.7): inc skip
  if skip > 0:
    let all = way
    way.len = 0
    for i in skip..<all.len: add way, all.items[i]

func forget*(feet: var Feet) = feet.way.len = 0

func toward*(feet: var Feet; w: World; p, goal: Point; team: int8; near: float32): Point =
  ## The direction to walk in now; zero within `near` of the goal, or at a wall
  ## that leaves no way.
  result = Point()
  if within(p, goal, near): feet.forget
  else:
    result = direction(p, goal)
    if w.isStraight(p, goal, team, 0.6, Slim): feet.forget
    else:
      if feet.way.len == 0 or not within(feet.goal, goal, GoalMoves) or
          w.tick - feet.madeAt > WayFor:
        feet.way = w.findWay(p, goal, team)
        feet.goal = goal
        feet.madeAt = w.tick
      if feet.way.len > 0:
        shortCut feet.way, w, p, team
        result = direction(p, feet.way.items[0], result)
      elif w.meetsWall(p, offset(p, result, 0.5), team, Beside): result = Point()
