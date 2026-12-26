## The stands round the stadium: rows and stairs, the gallery on top, scoreboards and bell
## frames on the long sides, piers behind the short ones, towers in the corners.

import ../../../gfx/shapes
import ".."/[forms, meshes, outlines, vectors]
import measures, pieces

type
  Extent = object
    ## From where to where along a side. What isn't cut goes to the next side, and is
    ## longer the farther out it is.
    start, stop: float64
    isStartCut, isStopCut: bool

  Knot = object
    ## A corner of a section: how far out, how high, and its normal in that plane.
    away, y: float64
    n: Spot
    look: Ink
    far, edge, open: float64

  Section = object
    ## A line from the arena outwards that is drawn along a side.
    knots: seq[Knot]
    far: float64

const
  BoardFrameWide = 0.22        ## the brass round a scoreboard
  BoardAhead = 0.42            ## of the slope behind it
  StairBack = 0.03             ## the lowest stair, from the front wall
  TowerUp = 500.0              ## by this the shader knows a tower, and takes it off again

template look(paint: StandInk; part: int): Ink = ink(ord(paint), part)

# -----------------------------------------------------------------------------
# Sections

proc put(s: var Section; away, y: float64; n: Spot; ink: StandInk; piece: int; open = 1.0;
    edge = 0.0) =
  let own = look(ink, piece)
  if s.knots.len > 0:
    var last = s.knots[s.knots.len - 1]
    s.far += size(away - last.away, y - last.y)
    if last.look.ink != own.ink and (last.away != away or last.y != y):
      last.look = own
      s.knots.add last
  s.knots.add Knot(away: away, y: y, n: n, look: own, far: s.far, edge: edge, open: open)

proc rim(s: var Section; away, y: float64; ink: StandInk; piece: int; outer = false;
    r = 0.075) =
  ## A round edge at the top of a wall.
  for i in 0..2:
    let turn = float64(i) / 2 * PI * 0.5
    let (c, d) = (cos(turn), sin(turn))
    if outer: s.put away - r + r * d, y - r + r * c, [d, c], ink, piece, edge = sin(turn * 2)
    else: s.put away + r - r * c, y - r + r * d, [-c, d], ink, piece, edge = sin(turn * 2)

proc gallery(s: var Section; wall: StandInk) =
  ## The walk behind the last row, the roof over it, and the outside down to the rock.
  s.put GalleryTo, GalleryY, [0.0, 1.0], Floor, 41, open = 0.5
  s.put GalleryTo, GalleryY, [-1.0, 0.0], wall, 42, open = 0.6
  s.put GalleryTo, GalleryTop - 0.5, [-1.0, 0.0], wall, 42
  s.put GalleryTo, GalleryTop - 0.5, [-0.5, -0.87], Nose, 43
  s.put GalleryTo - 0.22, GalleryTop - 0.36, [-1.0, 0.0], Nose, 43
  s.rim GalleryTo - 0.22, GalleryTop, Nose, 43, r = 0.08
  s.put GalleryTo - 0.02, GalleryTop, [0.0, 1.0], Nose, 43
  s.put RoofEdge - 0.02, GalleryTop, [0.0, 1.0], Scale, 44
  s.rim RoofEdge + 0.2, GalleryTop, Nose, 45, outer = true, r = 0.08
  s.put RoofEdge + 0.2, GalleryTop - 0.34, [1.0, 0.0], Nose, 45
  s.put RoofEdge, GalleryTop - 0.5, [0.5, -0.87], Nose, 45
  s.put RoofEdge + 0.02, GalleryTop - 0.5, [1.0, 0.0], Wall, 46
  s.put RoofEdge + 0.1, 0, [1.0, 0.0], Wall, 46
  s.put RoofEdge + 0.7, -0.6, [0.7, -0.7], Rock, 47
  s.put RoofEdge - 1.2, -7, [0.9, -0.4], Rock, 47
  s.put RoofEdge - 5, -13, [0.7, -0.7], Rock, 47

proc rows(): Section =
  result = Section(knots: @[])
  result.put 1.9, 0.2, [0.0, 1.0], Wall, 200, open = 0.2
  result.put Front, 0.2, [0.0, 1.0], Wall, 200, open = 0.2
  for row in 0..5:
    let away = Front + float64(row) * RowDeep
    let y = rowY(float64(row))
    let below = if row > 0: rowY(float64(row - 1)) else: 0.2
    let ink = if row > 0: Riser else: Wall
    result.put away, below, [-1.0, 0.0], ink, row * 2, open = 0.3
    result.put away, mix(below, y, 0.4), [-1.0, 0.0], ink, row * 2
    result.rim away, y, Nose, row * 2 + 1
    result.put away + 0.2, y, [0.0, 1.0], Nose, row * 2 + 1
    result.put away + RowDeep * 0.7, y, [0.0, 1.0], Tread, row * 2 + 1
    result.put away + RowDeep, y, [0.0, 1.0], Tread, row * 2 + 1, open = 0.35
  result.put GalleryFrom, rowY(5), [-1.0, 0.0], Riser, 40, open = 0.3
  result.rim GalleryFrom, GalleryY, Nose, 41
  result.put GalleryFrom + 0.2, GalleryY, [0.0, 1.0], Nose, 41
  result.gallery Arches

proc slope(): Section =
  ## Instead of the rows, behind a scoreboard.
  let up: Spot = [-0.67, 0.742]
  result = Section(knots: @[])
  result.put 1.9, 0.2, [0.0, 1.0], Wall, 200, open = 0.2
  result.put Front, 0.2, [-1.0, 0.0], Wall, 0, open = 0.2
  result.rim Front, 2.35, Nose, 1
  result.put 3.2, 2.35, [0.0, 1.0], Nose, 1
  result.put 3.2, 2.35, up, Wall, 3, open = 0.5
  result.put GalleryFrom - 0.3, GalleryY - 0.15, up, Wall, 3
  result.rim GalleryFrom, GalleryY + 0.12, Nose, 41
  result.put GalleryFrom + 0.2, GalleryY + 0.12, [0.0, 1.0], Nose, 41
  result.gallery Wall

proc pier(stop: float64): Section =
  result = Section(knots: @[])
  result.put 1.9, GateFloor, [0.0, 1.0], Steps, 100, open = 0.4
  result.put 3, GateFloor, [0.0, 1.0], Steps, 100
  result.put stop - 0.3, GateFloor, [0.0, 1.0], Steps, 100
  result.rim stop, GateFloor, Nose, 101, outer = true, r = 0.1
  result.put stop, GateFloor - 0.5, [1.0, 0.0], Nose, 101
  result.put stop - 0.1, GateFloor - 0.5, [1.0, 0.0], Rock, 102
  result.put stop - 0.6, GateFloor - 3.4, [0.9, -0.4], Rock, 102

func stairAway(i: int): float64 = Front + StairBack + float64(i + 1) * RowDeep * 0.5 - 0.06
func stairY(i: int): float64 = FirstRow + 0.06 + float64(i + 1) * RowHigh * 0.5
  ## Two stairs to a row.

proc stairs(): Section =
  result = Section(knots: @[])
  for i in 0..11:
    let (away, y) = (stairAway(i), stairY(i))
    let turn = i mod 2
    result.put away, y - RowHigh * 0.5, [-1.0, 0.0], Riser, 60 + turn, open = 0.3
    result.rim away, y, Nose, 62 + turn, r = 0.05
    result.put away + 0.13, y, [0.0, 1.0], Nose, 62 + turn
    result.put away + RowDeep * 0.5, y, [0.0, 1.0], Steps, 62 + turn, open = 0.4

func whole(): Extent = Extent(isStartCut: false, isStopCut: false)
func upTo(stop: float64): Extent = Extent(isStartCut: false, stop: stop, isStopCut: true)
func since(start: float64): Extent = Extent(start: start, isStartCut: true, isStopCut: false)
func between(start, stop: float64): Extent =
  Extent(start: start, stop: stop, isStartCut: true, isStopCut: true)

func ends(e: Extent; s: StandSide; away: float64): (float64, float64) =
  let half = s.half + Slope * away
  result = ((if e.isStartCut: e.start else: -half), (if e.isStopCut: e.stop else: half))

proc draw(m: var Mesh; side: int; section: Section; extent: Extent) =
  let s = StandSides[side]
  let (start, stop) = extent.ends(s, 5)
  let across = if s.kind == Long: 2 else: max(2, nearest((stop - start) / 4.5) + 1)
  let first = m.corners.len
  for k in section.knots:
    let (a, b) = extent.ends(s, k.away)
    m.look = k.look
    for i in 0..<across:
      let along = mix(a, b, float64(i) / float64(across - 1))
      let at = s.place(along, k.away)
      m.add Corner(p: [at[0], k.y, at[1]], n: [s.nx * k.n[0], k.n[1], s.nz * k.n[0]], h: k.far,
        climb: [s.nx * k.n[1], -k.n[0], s.nz * k.n[1]], u: along + 200 * float64(side), v: k.away,
        edge: k.edge, open: k.open)
  m.join first, across, section.knots.len, flip = true

# -----------------------------------------------------------------------------
# What stands on them

func inwards(s: StandSide; along, away, y: float64): Frame =
  ## Upright, and facing the arena.
  let at = s.place(along, away)
  result = looking([at[0], y, at[1]], [-s.nx, 0.0, -s.nz])

proc slab(m: var Mesh; a, b, half: float64; on: Frame; bevel = 0.06) =
  plate m, box(a, b), half, bevel, steps = 1, on = on

proc stairWalls(m: var Mesh; side: int; along: float64) =
  let s = StandSides[side]
  m.look = look(Riser, 66)
  for way in [-1.0, 1.0]:
    for i in 0..11:
      let (near, y) = (stairAway(i), stairY(i))
      let far = near + RowDeep * 0.5
      let low = y - RowHigh * 0.62
      let first = m.corners.len
      for (away, high) in [(near, low), (far, low), (far, y), (near, y)]:
        let at = s.place(along + way * StairsHalf, away)
        m.add Corner(p: [at[0], high, at[1]], n: [s.tx * way, 0.0, s.tz * way], h: high,
          u: along + 200 * float64(side), v: away)
      if way > 0: quad m, first, first + 3, first + 2, first + 1
      else: quad m, first, first + 1, first + 2, first + 3

proc chimney(m: var Mesh; s: StandSide; along: float64) =
  ## On the roof, over each of the stairs.
  let at = s.place(along, (GalleryTo + RoofEdge) / 2)
  let y = GalleryTop
  column m, at[0], at[1], @[[0.44, y - 0.02], [0.44, y + 0.34], [0.38, y + 0.42], [0.27, y + 0.46],
    [0.27, y + 0.92], [0.38, y + 0.98], [0.38, y + 1.14], [0.01, y + 1.2]], 9, @[look(Nose, 71)]

proc cheek(m: var Mesh; s: StandSide; along: float64) =
  ## The wall where the rows end.
  let at = s.place(along, 0)
  let over = 0.55
  m.look = look(Nose, 80)
  plate m, @[@[[2.3, -1.0], [RoofEdge + 0.1, -1.0], [RoofEdge + 0.1, GalleryTop + 0.05],
    [GalleryTo - 0.3, GalleryTop + 0.05], [GalleryTo - 0.5, GalleryY + over + 0.3],
    [GalleryFrom, GalleryY + over], [Front + 0.5, FirstRow + RowHigh * 0.5 + over],
    [2.3, FirstRow + over]]], 0.24, 0.06, grain = 90,
    on = looking([at[0], 0.0, at[1]], [-s.tx, 0.0, -s.tz])

func boardOutline(wide, high, r: float64; notch = 0.5): Loop =
  ## A circle cut off above and below, with a square plate behind it.
  func arc(l: var Loop; start, stop, r: float64) =
    for i in 0..18:
      let turn = mix(start, stop, float64(i) / 18)
      l.add [cos(turn) * r, sin(turn) * r]
  let cut = arcsin(high / r)
  result = @[[wide, -high + notch], [wide, high - notch], [wide - notch, high]]
  result.arc cut, PI - cut, r
  for p in [[-wide + notch, high], [-wide, high - notch], [-wide, -high + notch],
      [-wide + notch, -high]]: result.add p
  result.arc PI + cut, Tau - cut, r
  result.add [wide - notch, -high]

proc scoreboard(m: var Mesh; s: StandSide) =
  let at = s.place(0, SlopeOut)
  let on = looking([at[0], SlopeY, at[1]],
    [-s.nx * cos(SlopeLean), sin(SlopeLean), -s.nz * cos(SlopeLean)])
  let more = BoardFrameWide
  m.look = look(Brass, 110)
  plate m, @[boardOutline(SlopeWide + more, SlopeHigh + more, SlopeR + more)], SlopeThick, 0.07,
    0.12, on = on * frame([0.0, 0.0, BoardAhead])
  m.look = look(Board, 111)
  plate m, @[boardOutline(SlopeWide, SlopeHigh, SlopeR)], 0.05, 0.02, 0.05, steps = 1,
    on = on * frame([0.0, 0.0, BoardAhead + SlopeThick])

func arch(wide, high, foot: float64): Loop =
  result = @[[wide, foot]]
  for i in 0..14:
    let turn = float64(i) / 14 * PI
    result.add [cos(turn) * wide, high - wide + sin(turn) * wide]
  result.add [-wide, foot]

proc bellFrame(m: var Mesh; s: StandSide) =
  m.look = look(Nose, 112)
  plate m, @[arch(BellWide, BellHigh, -0.2),
    backwards(arch(BellWide - 0.72, BellHigh - 0.72, 0.42))], 0.5, 0.08,
    on = s.inwards(0, BellOut, GalleryTop)
  m.look = look(Brass, 113)
  board m, moon(0.62, 0.5, 12), 0.14, 0.05,
    s.inwards(0, BellOut, GalleryTop + BellHigh + 0.66) * turnBy(0, 0, PI / 2), back = true

proc pierRails(m: var Mesh; s: StandSide) =
  let stop = PierTo - 0.4
  for way in [-1.0, 1.0]:
    let along = way * (PierHalf - 0.1)
    let middle = s.place(along, (RoofEdge + 0.6 + stop) / 2)
    m.look = look(Nose, 104)
    m.slab (stop - RoofEdge - 0.6) / 2, 0.34, 0.2,
      looking([middle[0], GateFloor + 0.3, middle[1]], [s.tx, 0.0, s.tz])
    for i in 0..3:
      let at = s.place(along, RoofEdge + 1.4 + float64(i) * 3.4)
      let y = GateFloor
      column m, at[0], at[1], @[[0.34, y], [0.34, y + 0.85], [0.26, y + 0.95], [0.12, y + 1],
        [0.12, y + 1.9], [0.01, y + 1.98]], 8, @[look(Nose, 105)]
      m.look = look(Brass, 106)
      ball m, [at[0], y + 2.25, at[1]], 0.3, 8

proc gateAndPier(m: var Mesh; side: int) =
  let s = StandSides[side]
  m.draw side, pier(RoofEdge + 0.4), between(-StairsShort, StairsShort)
  m.draw side, pier(PierTo), between(-PierHalf, PierHalf)
  m.look = look(Nose, 103)
  for way in [-1.0, 1.0]:
    m.slab 0.86, 1.15, GateHalf + 0.22,
      s.inwards(way * (GateOut - 0.72), GateAt, GateFloor + 0.85), 0.09
  m.pierRails s
  let at = s.place(0, PierAt)
  let y = GateFloor
  let (rock, nose) = (look(Rock, 107), look(Nose, 108))
  column m, at[0], at[1], @[[PierR * 0.5, y - 5.5], [PierR * 0.86, y - 2.4],
    [PierR - 0.1, y - 0.55], [PierR, y - 0.45], [PierR, y - 0.1], [PierR - 0.1, y], [0.01, y]], 40,
    @[rock, rock, nose, nose, nose, look(Steps, 109)]

proc tower(m: var Mesh; s: StandSide) =
  let at = s.cornerPlace(1, TowerOut)
  let (r, top) = (TowerR, TowerY)
  var profile: seq[Spot] = @[]
  for p in [[r + 0.35, -4.0], [r + 0.35, 1.8], [r + 0.25, 1.95], [r, 2.4], [r, 8.35],
      [r + 0.42, 8.76], [r + 0.42, 9.24], [r + 0.16, 9.4], [r + 0.16, top - 0.2],
      [r + 0.3, top - 0.1], [r + 0.3, top]]:
    profile.add [p[0], p[1] + TowerUp]
  let (wall, nose) = (look(Tower, 90), look(Nose, 91))
  column m, at[0], at[1], profile, 32, @[wall, wall, wall, wall, nose]

proc standsShape*(): Shape =
  ## Without the lettering over the scoreboards; that is in `lettering.nim`.
  var m = newMesh()
  let (seats, steps) = (rows(), stairs())
  for side in 0..7:
    let s = StandSides[side]
    let gap = if s.kind == Long: StairsLong else: StairsShort
    if s.kind == Slant: m.draw side, seats, whole()
    else:
      m.draw side, seats, upTo(-gap)
      m.draw side, seats, since(gap)
    for along in s.steps:
      m.draw side, steps, between(along - StairsHalf, along + StairsHalf)
      m.stairWalls side, along
      m.chimney s, along
    if s.kind != Slant:
      for way in [1.0, -1.0]: m.cheek s, way * gap
    case s.kind
    of Long:
      m.draw side, slope(), between(-StairsLong, StairsLong)
      m.scoreboard s
      m.bellFrame s
    of Short: m.gateAndPier side
    of Slant: discard
    m.tower s
  m.dropEmpty
  result = m.shape
