## What floats around the stadium: the great face, the dome with the telescope, the
## aqueduct, the lighthouse, the small rocks, the ferry and its oars.

import kit/geometry
import ../../../gfx/shapes
import ".."/[forms, meshes, outlines, vectors]
import pieces

type
  Paint {.pure.} = enum
    Rock, Turf, Stone, Face, Water, Foam, Brass, Slate, Night, Wood, Leaf, Glow, Roof, Cloth, Deck,
    Dark, Lip

  Island = object
    ## Its outline: how far out it goes, and how that waves.
    r: float64
    phases: V

  Bump = object
    ## A soft bump on the great face: its middle, its half axes and how high it is.
    x, y, wide, tall, high: float64
    isPair: bool

template look(paint: Paint; part = 0): Ink = ink(ord(paint), part)

const
  Rocks = 6
  Angler = 1                   ## the rock where somebody fishes
  Oars = 8

  FoamPart = 200
  ShellPart = 50
  FacePart = 60
  HutPart = 95
  HullPart = 100
  OarPart = 120

  Ways = [1.0, -1.0]
  Sides = [-1.0, 1.0]

  FaceR = 6.6
  Bumps = [
    Bump(y: 0.3, wide: 0.62, tall: 2, high: 1.05),
    Bump(y: -1.05, wide: 0.95, tall: 0.62, high: 0.75),
    Bump(x: 2.4, y: 1, wide: 1.45, tall: 0.85, high: 0.75, isPair: true),
    Bump(x: 2.3, y: 2.55, wide: 2.1, tall: 0.42, high: 0.42, isPair: true),
    Bump(x: 3.2, y: -1.7, wide: 1.6, tall: 1.3, high: 0.5, isPair: true),
    Bump(y: -2.85, wide: 1.7, tall: 0.34, high: 0.5),
    Bump(y: -3.6, wide: 1.25, tall: 0.36, high: 0.42),
    Bump(y: -5, wide: 1.3, tall: 0.7, high: 0.45),
    Bump(x: 2.2, y: -0.15, wide: 1.7, tall: 0.4, high: -0.4, isPair: true)]
  Broken: array[10, Spot] = [[-9.0, 1.0], [0.2, 1.0], [0.27, 0.8], [0.5, 0.75], [0.58, 0.6],
    [0.84, 0.57], [0.95, 0.7], [1.16, 0.77], [1.23, 1.0], [9.0, 1.0]]
                               ## how much of the face is left, by the angle

  Crowns = [(0.0, 3.6, -0.2, 1.55), (-1.2, 2.95, 0.35, 1.1), (1.15, 2.85, 0.3, 1.15),
    (0.1, 2.6, 1.0, 1.0)]

  BoatHalf = 6.2
  BoatWide = 1.95
  DeckY = 0.1
  BoatEnd = 0.93               ## how far the inside goes, as a share
  Benches: array[5, float64] = [-1.5, -0.35, 0.8, 1.95, 3.1]

  ArchesFrom = -16.2
  ArchesTo = 20.300000000000004
  Pillar = 1.9
  Arch = 4.4                   ## how wide one is
  ArchesTop = 12.0
  PillarFeet: array[6, float64] = [0.0, 5.6, 3.1, 6.4, -0.2, 4.9]

# -----------------------------------------------------------------------------
# Islands and what is on them

func edge(o: Island; turn: float64): float64 =
  o.r * (1 + 0.1 * sin(2 * turn + o.phases[0]) + 0.08 * sin(3 * turn + o.phases[1]) +
    0.04 * sin(7 * turn + o.phases[2]))

proc facet(m: var Mesh; a, b, c: V; r, chance: float64) =
  let n = unit(cross(b - a, c - a))
  func corner(p, n: V; r, chance, seam: float64): Corner =
    Corner(p: p, n: n, h: p[1] + p[0] * 0.18, u: arctan2(p[0], p[2]) * r, v: chance, seam: seam)
  let first = m.add corner(a, n, r, chance, 0)
  m.add corner(b, n, r, chance, 0)
  m.add corner(c, n, r, chance, 9)
  triangle m, first, first + 1, first + 2

proc island(m: var Mesh; r, deep: float64; seed, across: int): Island =
  ## Rock that hangs down `deep`, with turf on top.
  var chance = dice(seed)
  result = Island(r: r, phases: [0.0, 0.0, 0.0])
  for i in 0..<3: result.phases[i] = chance.roll() * 6
  let lip = min(0.9, deep * 0.12)
  let profile: array[6, Spot] = [[0.98, -lip * 0.4], [0.96, -0.17 * deep], [0.8, -0.36 * deep],
    [0.54, -0.6 * deep], [0.27, -0.83 * deep], [0.0, -deep]]
  var rows: seq[seq[V]] = @[]
  for k in 0..<profile.len:
    let (away, y) = (profile[k][0], profile[k][1])
    var row: seq[V] = @[]
    for i in 0..<across:
      let turn = (float64(i) + float64(k mod 2) * 0.5) / float64(across) * Tau
      let far = edge(result, turn) * away * (1 + (if k > 0: 0.26 else: 0.0) * (chance.roll() - 0.5))
      let high = y * (1 + (if k > 0 and away > 0: 0.24 else: 0.0) * (chance.roll() - 0.5))
      row.add [sin(turn) * far, high, cos(turn) * far]
    rows.add row
  m.look = look(Rock, m.look.piece + 1)
  for k in 0..<rows.len - 1:
    for i in 0..<across:
      let j = (i + 1) mod across
      let (a, b) = (rows[k][i], rows[k][j])
      let (c, d) = (rows[k + 1][i], rows[k + 1][j])
      if k mod 2 == 1:
        facet m, a, c, d, r, chance.roll()
        facet m, d, b, a, r, chance.roll()
      else:
        facet m, a, c, b, r, chance.roll()
        facet m, d, b, c, r, chance.roll()
  func rim(o: Island; i, n: int; share: float64): Spot =
    let turn = float64(i) / float64(n) * Tau
    let far = edge(o, turn) * share
    [sin(turn) * far, cos(turn) * far]
  let n = across * 2
  m.look = look(Turf, m.look.piece + 1)
  let since = mark(m)
  for (share, y) in [(1.05, -0.14), (0.99, 0.03), (0.6, 0.02 * r), (0.01, 0.03 * r)]:
    for i in 0..<n:
      let p = rim(result, i, n, share)
      m.add Corner(p: [p[0], y, p[1]], n: Up, h: p[0] * 0.8 + p[1] * 0.6, climb: [0.8, 0.0, 0.6],
        u: p[0], v: p[1])
  m.join since.corners, n, 4, wrap = true
  m.relax since
  m.look.ink = ord(Lip)
  let first = m.corners.len
  for (share, y, v) in [(1.0, -0.13 - lip * 1.35, 1.0), (1.05, -0.13, 0.0)]:
    for i in 0..n:
      let p = rim(result, i, n, share)
      let far = size(p[0], p[1])
      let along = float64(i) / float64(n)
      m.add Corner(p: [p[0], y, p[1]], n: [p[0] / far, 0.15, p[1] / far], h: along * Tau * r,
        climb: [p[1] / far, 0.0, -p[0] / far], u: along * float64(nearest(Tau * r)), v: v, pen: 0)
  m.join first, n + 1, 2

proc trunk(t: float64; k: Kept): V =
  k.points[0] + [k.numbers[0] * t * t * k.numbers[1], 3.1 * k.numbers[1] * t, 0.0]

proc trunkWidth(t: float64; k: Kept): float64 = (0.36 - 0.2 * t) * k.numbers[0]

proc tree(m: var Mesh; x, y, z, size: float64; seed: int) =
  var chance = dice(seed)
  let lean = (chance.roll() - 0.5) * 1.6
  inc m.look.piece
  m.pipe trail(trunk, @[lean, size], @[[x, y, z]]), curve(trunkWidth, @[size]), 7, 5, ord(Wood)
  for (aside, up, ahead, r) in Crowns:
    inc m.look.piece
    m.lump [x + (aside + lean) * size, y + up * size, z + ahead * size],
      [r * size, r * size * 0.86, r * size], 10, 7, ord(Leaf)

proc lamp(m: var Mesh; x, y, z: float64; high = 2.0) =
  m.column x, z, @[[0.3, y], [0.3, y + 0.4], [0.1, y + 0.5], [0.1, y + high],
    [0.01, y + high + 0.02]], 6, @[look(Stone, 90)]
  m.look.piece = 91
  m.lump [x, y + high + 0.32, z], [0.4, 0.4, 0.4], 11, 7, ord(Glow)

proc hut(m: var Mesh; at: V; turn, wide, deep, high: float64) =
  ## `wide` and `deep` are half of it.
  proc side(m: var Mesh; paint: Paint; corners: openArray[V]) =
    let (a, b, c) = (corners[0], corners[1], corners[2])
    let n = unit(cross(b - a, c - a))
    let long = size(b - a)
    let us = [0.0, long, (if corners.len > 3: long else: long / 2), 0.0]
    m.look.ink = ord(paint)
    let first = m.corners.len
    for i in 0..<corners.len:
      m.add Corner(p: corners[i], n: n, h: corners[i][1], u: us[i], v: corners[i][1])
    if corners.len > 3: quad m, first, first + 1, first + 2, first + 3
    else: triangle m, first, first + 1, first + 2
  const eaves = 0.28
  const foot = -0.4
  let top = high + wide * 0.85
  let old = m.look
  m.placed turnBy(0, turn, 0).moved(at):
    m.look = look(Stone, HutPart)
    side m, Stone, [[-wide, foot, deep], [wide, foot, deep], [wide, high, deep],
      [-wide, high, deep]]
    side m, Stone, [[wide, foot, -deep], [-wide, foot, -deep], [-wide, high, -deep],
      [wide, high, -deep]]
    side m, Stone, [[wide, foot, deep], [wide, foot, -deep], [wide, high, -deep],
      [wide, high, deep]]
    side m, Stone, [[-wide, foot, -deep], [-wide, foot, deep], [-wide, high, deep],
      [-wide, high, -deep]]
    side m, Stone, [[-wide, high, deep], [wide, high, deep], [0.0, top, deep]]
    side m, Stone, [[wide, high, -deep], [-wide, high, -deep], [0.0, top, -deep]]
    m.look.piece = HutPart + 1
    for way in Ways:
      let a: V = [way * (wide + eaves), high - eaves * 0.85, deep + eaves]
      let b: V = [a[0], a[1], -deep - eaves]
      let c: V = [0.0, top + 0.12, deep + eaves]
      let d: V = [0.0, top + 0.12, -deep - eaves]
      if way > 0:
        side m, Roof, [a, b, d, c]
        side m, Dark, [b, a, c, d]
      else:
        side m, Roof, [b, a, c, d]
        side m, Dark, [a, b, d, c]
  m.look = old

# -----------------------------------------------------------------------------
# Water that falls

proc widening(t: float64; k: Kept): float64 =
  k.numbers[0] + k.numbers[1] * smooth(k.numbers[2], k.numbers[3], t)

proc trickle(t: float64; k: Kept): float64 = 0.26 + 0.34 * t

proc turning(t: float64; k: Kept): V =
  let turn = smooth(0.36, 0.52, t) * PI * 0.5
  [sin(turn), 0.0, -cos(turn)]

proc fall(m: var Mesh; points: seq[V]; wide: Curve; side: Trail; steps: int) =
  let line = spline(points, steps)
  m.look = look(Water, m.look.piece + 1)
  let first = m.corners.len
  var far = 0.0
  for r in 0..steps:
    let t = float64(r) / float64(steps)
    let way = unit(line[min(steps, r + 1)] - line[max(0, r - 1)])
    let across = unit(side.at(t))
    let n = unit(cross(way, across))
    if r > 0: far += size(line[r] - line[r - 1])
    for i in 0..<5:
      let u = float64(i) / 2 - 1
      m.add Corner(p: line[r] + across * (u * wide.at(t)) + n * (0.1 * (1 - u * u)),
        n: unit(n + across * (u * 0.4)), h: u, climb: across, u: u, v: far)
  m.join first, 5, steps + 1, flip = true

func overEdge(o: Island; x, y, z, deep: float64): seq[V] =
  ## From a place on the island over its edge and down.
  var far = -Inf
  for off in [-1.6, -0.8, 0.0, 0.8, 1.6]:
    let r = edge(o, arctan2(x + off, z))
    far = max(far, sqrt(max(1, r * r - (x + off) * (x + off))))
  result = @[[x, y, z], [x, 0.36, mix(z, far, 0.6)], [x, 0.34, far * 0.99], [x, -0.1, far * 1.085],
    [x, -1.2, far * 1.13], [x, -5.0, far * 1.17], [x, -deep * 0.6, far * 1.19],
    [x, -deep, far * 1.2]]

proc foam(m: var Mesh; at: V; wide: float64; seed: int) =
  const count = 7
  var chance = dice(seed)
  m.look.piece = FoamPart
  for i in 0..<count:
    let r = (0.7 + 0.6 * chance.roll()) * wide
    let aside = (float64(i) + 0.5) / float64(count) * 2 - 1
    let y = (chance.roll() - 0.5) * 1.6 - (1 - aside * aside) * 0.9
    let z = 0.7 + chance.roll() * 0.9
    m.lump at + [aside * wide, y, z], [r * 0.36, r * 0.32, r * 0.36], 9, 6, ord(Foam)

# -----------------------------------------------------------------------------
# The great face

func relief(x, y: float64): float64 =
  result = 2.5 * sqrt(max(0, 1 - (x * x + y * y) / FaceR / FaceR * 0.985))
  for b in Bumps:
    let s = ((if b.isPair: abs(x) else: x) - b.x) / b.wide
    let t = (y - b.y) / b.tall
    result += b.high * exp(-(s * s) - t * t)

proc greatFace(m: var Mesh; on: Frame) =
  const across = 52
  func spot(i: int; share: float64): Spot =
    let turn = float64(i) / float64(across) * Tau
    let own = if turn > 5: turn - Tau else: turn
    var k = 1
    while Broken[k][0] <= own: inc k
    let (a, b) = (Broken[k - 1], Broken[k])
    let far = mix(a[1], b[1], (own - a[0]) / (b[0] - a[0])) * FaceR * share
    [cos(turn) * far, sin(turn) * far]
  let piece = m.look.piece
  m.placed on:
    m.look = look(Face, FacePart)
    var first = m.corners.len
    const tiny = 0.05
    for r in 0..12:
      for i in 0..across:
        let p = spot(i, float64(r) / 12)
        let (x, y) = (p[0], p[1])
        let z = relief(x, y)
        m.add Corner(p: [x, y, z], n: unit([relief(x - tiny, y) - relief(x + tiny, y),
          relief(x, y - tiny) - relief(x, y + tiny), 2 * tiny]), h: y + z * 0.5,
          climb: [0.0, 1.0, 0.5], u: x, v: y)
    m.join first, across + 1, 13, flip = true
    m.look = look(Stone, FacePart + 1)
    first = m.corners.len
    for r in 0..1:
      for i in 0..across:
        let p = spot(i, 1)
        let turn = float64(i) / float64(across) * Tau
        let z = if r > 0: -1.6 else: relief(p[0], p[1])
        m.add Corner(p: [p[0], p[1], z], n: [cos(turn), sin(turn), 0.0], h: z,
          climb: [0.0, 0.0, 1.0], u: turn * FaceR, v: float64(r))
    m.join first, across + 1, 2, flip = true
  m.look = look(Stone, piece)

func sheared(p: V; turn, up: float64; k: Kept): V = [p[0] + p[1] * 0.5, p[1], p[2]]

proc faceIsland(m: var Mesh) =
  let land = m.island(11.5, 15, 3, 18)
  let on = turnX(-0.8).moved([0.0, 4.3, -1.4])
  func onFace(on: Frame; x, y: float64): V = on * [x, y, relief(x, y) + 0.06]
  m.lump [0.0, 0.6, -4.2], [6.2, 4.6, 4.4], 14, 8, ord(Rock)
  m.greatFace on
  let aside = always([1.0, 0.0, 0.0])
  m.fall @[onFace(on, -2.1, 0.35), onFace(on, -2.6, -0.8), onFace(on, -2.9, -2.2),
    onFace(on, -2.5, -3.9), onFace(on, -1.9, -5.3), [-1.6, 0.35, 4.9], [-1.5, 0.3, 6.5]],
    curve(trickle), aside, 26
  m.column -1.5, 6.9, @[[2.7, 0.0], [2.7, 0.38], [2.55, 0.5], [2.1, 0.5], [2.05, 0.36]], 24,
    @[look(Stone, 62)]
  m.look = look(Water, 63)
  let pool = m.corners.len
  for r in [2.08, 0.01]:
    for i in 0..24:
      let turn = float64(i) / 24 * Tau
      m.add Corner(p: [-1.5 + sin(turn) * r, 0.4, 6.9 + cos(turn) * r], n: Up, h: r,
        climb: [sin(turn), 0.0, cos(turn)], v: r)
  m.join pool, 25, 2
  let down = overEdge(land, -1.5, 0.46, 8.6, 24)
  m.fall down, curve(widening, @[0.85, 0.95, 0.1, 0.7]), aside, 20
  m.foam down[7], 2.6, 1
  m.look.piece = 64
  m.lump [6.6, 0.5, 4.2], [1.9, 1.0, 1.5], 9, 5, ord(Stone), sheared
  m.tree 7.6, 0.2, -2.2, 0.95, 7
  m.tree -8.4, 0.2, 0.6, 0.75, 8
  m.lamp -5.6, 0.1, 6.6
  m.lamp 2.9, 0.1, 8.2

# -----------------------------------------------------------------------------
# The dome with the telescope

proc brokenDome(m: var Mesh; r, y: float64) =
  const across = 34
  const thick = 0.4
  var chance = dice(5)
  var cracks: array[across + 1, float64] = default(array[across + 1, float64])
  for i in 0..across: cracks[i] = chance.roll()
  func top(cracks: array[across + 1, float64]; i: int): float64 =
    ## How far down from the top or up from the rim it still stands.
    let ahead = cos(float64(i) / float64(across) * Tau - 0.35)
    mix(PI / 2, 0.24 + 0.55 * cracks[i mod across] * (1 - 0.5 * smooth(0.5, 1, ahead)),
      smooth(-0.35, 0.35, ahead))
  func onBall(turn, up: float64): V = [cos(up) * sin(turn), sin(up), cos(up) * cos(turn)]
  for (paint, piece, r, way) in [(Slate, ShellPart, r, 1.0),
      (Night, ShellPart + 1, r - thick, -1.0)]:
    m.look = look(paint, piece)
    let first = m.corners.len
    for k in 0..<8:
      for i in 0..across:
        let turn = float64(i) / float64(across) * Tau
        let up = top(cracks, i) * (float64(k) / 7)
        let d = onBall(turn, up)
        m.add Corner(p: d * r + [0.0, y, 0.0], n: d * way, h: d[1] * r,
          climb: [-sin(up) * sin(turn), cos(up), -sin(up) * cos(turn)], u: turn, v: up)
    m.join first, across + 1, 8, flip = way < 0
  m.look = look(Stone, ShellPart + 2)
  let first = m.corners.len
  for row in 0..1:
    let own = if row > 0: r - thick else: r
    for i in 0..across:
      let turn = float64(i) / float64(across) * Tau
      let up = top(cracks, i)
      m.add Corner(p: onBall(turn, up) * own + [0.0, y, 0.0],
        n: unit([-sin(up) * sin(turn), cos(up), -sin(up) * cos(turn)]), h: turn * r,
        climb: [cos(turn), 0.0, -sin(turn)], u: turn * r, v: float64(row))
  m.join first, across + 1, 2

proc domeIsland(m: var Mesh) =
  let land = m.island(10.5, 16, 12, 17)
  m.column 0, -0.5, @[[7.6, -0.3], [7.6, 0.8], [7.45, 0.95], [6.7, 0.95], [6.7, 1.5],
    [6.55, 1.65], [0.01, 1.65]], 36,
    @[look(Stone, 54), look(Stone, 54), look(Stone, 54), look(Stone, 55)]
  let old = m.look
  m.placed frame([0.0, 0.0, -0.5]):
    m.column 0, 0, @[[5.95, 1.6], [5.95, 2.5], [5.8, 2.65], [5.2, 2.65]], 34, @[look(Stone, 56)]
    m.brokenDome 5.7, 2.6
    let telescope = standing([0.4, 3.4, -0.2], [-0.42, 0.72, 0.62])
    m.look = look(Brass, 57)
    lathe m, @[[0.72, -3.4], [0.72, 1.2], [0.92, 1.3], [0.92, 5.0], [1.22, 5.1], [1.22, 6.1],
      [1.0, 6.16], [0.98, 5.7]], 18, round = 0.05, fine = 0.5, on = telescope
    m.look = look(Glow, 58)
    lathe m, @[[0.98, 5.72], [0.01, 5.86]], 18, round = 0.01, on = telescope
    m.column 0.4, -0.2, @[[1.5, 1.6], [1.5, 2.0], [0.9, 2.2], [0.7, 3.2]], 14, @[look(Stone, 59)]
  m.look = old
  m.tree 5.4, 1.4, -4.8, 1.5, 3
  m.tree -8, 0.2, 2.9, 0.8, 4
  let down = overEdge(land, 2.6, 1, 7, 25)
  var line: seq[V] = @[[2.6, 1.72, 4.9], [2.6, 1.7, 6.2]]
  for p in down: line.add p
  m.fall line, curve(widening, @[0.75, 1.05, 0.15, 0.7]), always([1.0, 0.0, 0.0]), 26
  m.foam down[7], 2.5, 2
  m.lamp -5.8, 0.95, 4
  m.lamp 6.2, 0.95, 3.4
  m.lamp -2.2, 0.95, 6.3

# -----------------------------------------------------------------------------
# The aqueduct

func arches(): Loop =
  result = @[]
  for i in 0..<PillarFeet.len:
    let (foot, x) = (PillarFeet[i], ArchesFrom + float64(i) * (Arch + Pillar))
    result.add [x, foot + float64(i mod 2) * 0.7]
    result.add [x + Pillar * 0.55, foot - 0.3]
    result.add [x + Pillar, foot + 0.4 * float64((i + 1) mod 2)]
    if i < PillarFeet.len - 1:
      for k in 0..14:
        let turn = PI - float64(k) / 14 * PI
        result.add [x + Pillar + Arch / 2 + cos(turn) * Arch * 0.5, 8.2 + sin(turn) * Arch * 0.5]
  result.add [18.700000000000003, 7.0]
  result.add [19.300000000000004, 9.2]
  result.add [ArchesTo, 10.6]
  result.add [ArchesTo, ArchesTop]
  result.add [ArchesFrom, ArchesTop]

proc chainAbove(t: float64; k: Kept): V = [k.numbers[0], 8.75 + 1.8 * t, 0.0]

proc aqueduct(m: var Mesh) =
  m.look = ink(0, 0)
  m.placed frame([-16.5, 0.0, 0.0]):
    discard m.island(7.4, 12, 21, 13)
    m.column -1, 0, @[[2.6, -0.2], [2.6, 13.6], [3.0, 13.9], [3.0, 14.6], [2.5, 14.7], [2.5, 14.2]],
      22, @[look(Stone, 70), look(Stone, 70), look(Stone, 71)]
    m.tree 4.2, 0.2, 2.6, 1.1, 5
    m.tree -4.6, 0.2, 2.2, 0.8, 6
  m.look = ink(0, 0)
  m.placed frame([9.9, 0.0, 0.0]):
    discard m.island(4.6, 8, 31, 11)
    m.lamp 2.4, 0.1, 1.8
  m.look = look(Stone, 72)
  m.board @[arches()], 1.35, 0.14, Here, back = true
  m.look = look(Stone, 73)
  for side in Sides:
    let first = m.corners.len
    for y in [0.0, 1.0]:
      for t in [0.0, 1.0]:
        m.add Corner(p: [mix(ArchesFrom, ArchesTo, t), ArchesTop + y * 0.55, side * 1.2],
          n: [0.0, 0.0, side], h: ArchesTop + y, u: t * 40, v: ArchesTop + y)
    m.join first, 2, 2, flip = side < 0
  let sea: V = [21.6, -22.0, 0.0]
  m.fall @[[-16.8, 14.0, 0.0], [-15.0, 12.7, 0.0], [-10.2, 12.3, 0.0],
    [3.8000000000000007, 12.3, 0.0], [19.400000000000002, 12.3, 0.0],
    [20.700000000000003, 11.6, 0.0], [21.300000000000004, 7.0, 0.0],
    [21.500000000000004, -4.0, 0.0], sea], curve(widening, @[1.0, 0.9, 0.45, 0.9]),
    trail(turning), 38
  m.foam sea, 2.8, 3
  for i in 0..<5:
    let x = ArchesFrom + float64(i) * (Arch + Pillar) + Pillar + Arch / 2
    m.look.piece = 92
    m.lump [x, 8.2, 0.0], [0.5, 0.6, 0.5], 11, 7, ord(Glow)
    m.look.piece = 97
    m.pipe trail(chainAbove, @[x]), level(0.05), 4, 2, ord(Dark)

# -----------------------------------------------------------------------------
# The lighthouse and the small rocks

proc lighthouse(m: var Mesh) =
  const (x, z) = (-0.6, -0.6)
  discard m.island(6.4, 12, 41, 14)
  m.column x, z, @[[2.7, -0.2], [2.6, 1.3], [2.3, 1.5], [1.55, 11.6], [2.2, 12.1], [2.3, 12.3],
    [2.3, 12.8], [1.1, 12.85]], 22,
    @[look(Stone, 80), look(Stone, 81), look(Stone, 81), look(Stone, 82)]
  m.column x, z, @[[1.15, 12.8], [1.15, 14.9]], 14, @[look(Glow, 83)]
  m.column x, z, @[[1.0, 14.82], [1.65, 14.8], [1.65, 15.05], [1.1, 16.0], [0.3, 16.6],
    [0.01, 16.7]], 24, @[look(Roof, 84)]
  m.look = look(Brass, 85)
  m.board moon(0.8, 0.55, 14), 0.12, 0.05, turnBy(0, -0.7, 0).moved([x, 17.6, z]), back = true
  m.hut [3.3, 0.15, 1.2], -0.5, 1.15, 1.5, 1.5
  m.hut [-3.9, 0.15, 2.0], 0.6, 0.9, 1.2, 1.2
  m.tree 2.2, 0.1, -3.4, 0.9, 9
  m.lamp 0.8, 0.1, 4.6

proc rod(t: float64; k: Kept): V = [0.35 + 0.1 * t, 1 + 2.3 * t, 1.2 + 2.6 * t - 0.5 * t * t]
proc rodWidth(t: float64; k: Kept): float64 = 0.05 - 0.03 * t
proc fishingLine(t: float64; k: Kept): V = [0.45, 3.3 - 9.5 * t, 3.3]

proc rock(m: var Mesh; i: int) =
  let r = [3.0, 2.2, 1.7, 2.6, 1.9, 3.4][i]
  discard m.island(r, r * (1.5 + float64(i mod 3) * 0.3), 60 + i * 3, 8)
  case i mod 3
  of 0: m.tree r * 0.25, 0.05, -r * 0.2, 0.42 + r * 0.12, 20 + i
  of 1:
    m.column 0.2, -0.3, @[[0.62, 0.0], [0.62, 0.3], [0.42, 0.4], [0.4, 2.5]], 11, @[look(Stone, 93)]
    m.look.piece = 94
    m.lump [0.2, 2.5, -0.3], [0.4, 0.18, 0.4], 11, 4, ord(Stone)
  else: m.lamp r * 0.3, 0.05, 0, 1.6
  if i == Angler:
    m.look.piece = 97
    m.pipe trail(rod), curve(rodWidth), 5, 6, ord(Wood)
    m.pipe trail(fishingLine), level(0.018), 4, 2, ord(Foam)
    m.lump [0.45, -6.4, 3.3], [0.22, 0.26, 0.22], 7, 5, ord(Brass)

# -----------------------------------------------------------------------------
# The ferry. Along it from -1 to 1.

func railY(t: float64): float64 = 0.95 + 3.1 * pow(abs(t), 2.7)
func keelY(t: float64): float64 = -1.25 + 4.7 * pow(abs(t), 2.35)
func boatHalf(t: float64): float64 = BoatWide * pow(max(0, 1 - pow(abs(t), 2.6)), 0.8) + 0.05
func boatZ(t: float64): float64 = BoatHalf * t * (1 - 0.05 * t * t)
func deckY(t: float64): float64 = max(DeckY, keelY(t) + 0.35)

func inside(t, y: float64): float64 =
  ## Half of how wide it is within the planks at a height.
  pow((y - keelY(t)) / (railY(t) - keelY(t)), 0.62 / 1.9) * boatHalf(t) - 0.05

func hull(along, across: float64): V =
  [signOf(across) * pow(abs(across), 0.62) * boatHalf(along),
    mix(keelY(along), railY(along), pow(abs(across), 1.9)), boatZ(along)]

proc gunwale(t: float64; k: Kept): V =
  let along = t * 2 - 1
  [k.numbers[0] * boatHalf(along), railY(along) + 0.04, boatZ(along)]

proc mast(t: float64; k: Kept): V = [0.0, 0.1 + 6.1 * t, -2.6]
proc mastWidth(t: float64; k: Kept): float64 = 0.13 - 0.04 * t
proc post(t: float64; k: Kept): V = [k.numbers[0] * 1.62, 0.5 + 1.6 * t, k.numbers[1]]

proc planks(m: var Mesh) =
  m.look = look(Wood, HullPart)
  let since = mark(m)
  for r in 0..10:
    let across = 1 - float64(r) / 10 * 2
    for i in 0..26:
      let along = float64(i) / 26 * 2 - 1
      m.add Corner(p: hull(along, across), n: Up, h: abs(across) * 2, u: across, v: boatZ(along))
  m.join since.corners, 27, 11
  m.relax since
  m.look.piece = HullPart + 1
  for side in Sides:
    let first = m.corners.len
    for r in 0..2:
      for i in 0..22:
        let along = (float64(i) / 22 * 2 - 1) * BoatEnd
        let y = mix(deckY(along), railY(along), float64(r) / 2)
        m.add Corner(p: [side * inside(along, y), y, boatZ(along)], n: [-side, 0.1, 0.0], h: y,
          u: side, v: boatZ(along))
    m.join first, 23, 3, flip = side < 0
  m.look = look(Deck, HullPart + 2)
  let first = m.corners.len
  for r in 0..22:
    let along = BoatEnd - float64(r) / 22 * 1.86
    let half = inside(along, deckY(along))
    for x in [-half, half]:
      m.add Corner(p: [x, deckY(along), boatZ(along)], n: Up, h: boatZ(along),
        climb: [0.0, 0.0, 1.0], u: x, v: boatZ(along))
  m.join first, 2, 23

proc bench(m: var Mesh; z: float64) =
  let half = boatHalf(z / BoatHalf) - 0.15
  for isFront in [false, true]:
    let first = m.corners.len
    for r in 0..1:
      for i in 0..1:
        let p: V = if isFront: [0.0, (if r > 0: 0.58 else: 0.1), z + 0.26]
          else: [0.0, 0.58, z + 0.26 - float64(r) * 0.52]
        m.add Corner(p: p + [(float64(i) * 2 - 1) * half, 0.0, 0.0],
          n: (if isFront: [0.0, 0.0, 1.0] else: Up), h: float64(i) * 2 * half,
          climb: [1.0, 0.0, 0.0], u: float64(i), v: z)
    m.join first, 2, 2

proc ferry(m: var Mesh) =
  planks m
  m.look.piece = 103
  for side in Sides: m.pipe trail(gunwale, @[side]), level(0.12), 6, 25, ord(Brass)
  m.look = look(Brass, 104)
  for side in Sides: ball m, [0.0, railY(1) + 0.3, side * boatZ(1)], 0.38, 14
  m.look = look(Wood, 105)
  for z in Benches: m.bench z
  m.look.piece = 106
  m.pipe trail(mast), curve(mastWidth), 7, 3, ord(Brass)
  m.look = look(Glow, 107)
  m.board moon(0.95, 0.62, 14), 0.16, 0.06,
    turnBy(0, PI / 2, 0).moved([0.0, 7.15, -2.6]) * turnBy(0, 0, PI / 2), back = true
  m.look = look(Cloth, 108)
  for way in Ways:
    let first = m.corners.len
    for r in 0..6:
      for i in 0..10:
        let turn = float64(i) / 10 * PI
        let scallop = if i == 0 or i == 10: -0.12 + float64(r mod 2) * 0.12 else: 0.0
        let v = float64(r) / 6
        m.add Corner(p: [-cos(turn) * 1.72, 2.05 + 0.85 * sin(turn) + scallop, -5 + v * 3],
          n: unit([-cos(turn) * 0.6 * way, sin(turn) * way + 0.001, 0.0]), h: turn,
          climb: [1.0, 0.0, 0.0], u: turn, v: v)
    m.join first, 11, 7, flip = way > 0
  m.look.piece = 109
  for side in Sides:
    for z in [-4.8, -2.2]: m.pipe trail(post, @[side, z]), level(0.07), 5, 2, ord(Wood)

proc shaft(t: float64; k: Kept): V = [mix(-0.5, 2.9, t), 0.0, 0.0]

proc oar(m: var Mesh) =
  ## With a fan of cloth instead of a blade.
  func rib(i: int; far: float64): V =
    let turn = (float64(i) / 6 - 0.5) * 2 * 0.72
    [2 + cos(turn) * far, (if i mod 2 == 1: 0.1 else: -0.1) * far, sin(turn) * far]
  m.look.piece = OarPart
  m.pipe trail(shaft), level(0.075), 5, 2, ord(Wood)
  m.look = look(Cloth, OarPart + 1)
  for i in 0..<6:
    let corners = [(rib(i, 0.12), 0.12), (rib(i, 1.7), 1.7), (rib(i + 1, 1.7), 1.7),
      (rib(i + 1, 0.12), 0.12)]
    let n = unit(cross(corners[1][0] - corners[0][0], corners[2][0] - corners[0][0]))
    for way in Ways:
      let a = m.corners.len
      for (p, far) in corners:
        m.add Corner(p: p, n: n * way, h: far, climb: [1.0, 0.0, 0.0], u: float64(i), v: far)
      if way > 0: quad m, a, a + 1, a + 2, a + 3
      else: quad m, a, a + 3, a + 2, a + 1

# -----------------------------------------------------------------------------

proc around*(): Shape =
  ## Each thing floats on a bone of its own.
  var m = newMesh()
  var bones: seq[ShapeBone] = @[]
  template part(body: untyped) =
    let since = mark(m)
    body
    m.regrip since, grip(bones.len)
    bones.add ShapeBone(name: $bones.len, parent: -1, at: vec3(0, 0, 0))
  part: faceIsland m
  part: domeIsland m
  part: aqueduct m
  part: lighthouse m
  for i in 0..<Rocks:
    part: m.rock i
  part: ferry m
  for i in 0..<Oars:
    part: oar m
  dropEmpty m
  result = shape(m, bones)
