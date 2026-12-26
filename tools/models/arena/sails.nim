## What hangs on the stands and flutters: flags on poles, strings with pennants and lamps,
## the cloth along the front, the great banners and the long ones on the towers.

import ../../../gfx/shapes
import ".."/[meshes, outlines, vectors]
import measures

type
  SailPart {.pure.} = enum
    Flag, Swag, Great, Long, Pennant, String, Pole, Bulb

const
  Middle = (GalleryTo + RoofEdge) / 2   ## of the roof, where the poles stand
  PoleFrom = GalleryTop + 1.1
  PoleTo = GalleryTop + 4.7
  StringY = GalleryTop + 2.7
  BulbR = 0.13
  BulbWays: array[6, V] = [[0.0, 1.0, 0.0], [1.0, 0.0, 0.0], [0.0, 0.0, 1.0], [-1.0, 0.0, 0.0],
    [0.0, 0.0, -1.0], [0.0, -1.0, 0.0]]
  LongSign = 500.0
    ## How much too high the long banners are; `looks/sails.glsl` knows them by it.

template look(paint: SailPart; part: int): Ink = ink(ord(paint), part)

func onRoof(s: StandSide; along: float64): V =
  let p = s.place(along, Middle)
  result = [p[0], StringY, p[1]]

func fromTower(tower: Spot; to: V): V =
  ## Where a string to `to` starts on a tower.
  let (x, z) = (to[0] - tower[0], to[2] - tower[1])
  let long = sqrt(x * x + z * z)
  result = [tower[0] + x / long * 3.3, TowerY + 0.5, tower[1] + z / long * 3.3]

proc bulb(m: var Mesh; at: V; t: float64; number: int) =
  let first = m.corners.len
  for way in BulbWays:
    m.add Corner(p: [at[0] + way[0] * BulbR, at[1] - 0.12 + way[1] * BulbR * 1.2,
      at[2] + way[2] * BulbR], n: way, h: float64(number), u: t, edge: sin(t * PI))
  for i in 0..<4:
    let (a, b) = (first + 1 + i, first + 1 + (i + 1) mod 4)
    triangle m, first, b, a
    triangle m, first + 5, a, b

proc bunting(m: var Mesh; a, b: V; piece: int) =
  ## A string from `a` to `b` that sags, with a pennant and a lamp in turn.
  let d = b - a
  let long = sqrt(d[0] * d[0] + d[1] * d[1] + d[2] * d[2])
  let count = max(4, nearest(long / 1.05))
  let aside: V = [d[2] / long, 0.0, -d[0] / long]
  func at(a, b: V; long, t: float64): V =
    let p = mix(a, b, t)
    [p[0], p[1] - 0.075 * long * 4 * t * (1 - t), p[2]]
  m.look = look(String, piece)
  for isFlat in [false, true]:
    let first = m.corners.len
    for v in [-0.5, 0.5]:
      for i in 0..count:
        let t = float64(i) / float64(count)
        let p = at(a, b, long, t)
        m.add Corner(p: p, n: (if isFlat: Up else: aside), h: p[1],
          climb: (if isFlat: aside else: Up), u: t, v: v, edge: sin(t * PI))
    m.join first, count + 1, 2
  for i in 0..<count:
    let t = (float64(i) + 0.5) / float64(count)
    let (before, after) = (t - 0.21 / long, t + 0.21 / long)
    let sway = sin(t * PI)
    m.look.ink = ord(Pennant)
    let first = m.corners.len
    m.add Corner(p: at(a, b, long, before), n: aside, h: float64(i), u: before, edge: sway * 0.6)
    m.add Corner(p: at(a, b, long, t) - [0.0, 0.62, 0.0], n: aside, h: float64(i), u: t, v: 1,
      edge: sway)
    m.add Corner(p: at(a, b, long, after), n: aside, h: float64(i), u: after, edge: sway * 0.6)
    triangle m, first, first + 1, first + 2
    if i < count - 1:
      let next = float64(i + 1) / float64(count)
      m.look.ink = ord(Bulb)
      m.bulb at(a, b, long, next), next, i

proc flag(m: var Mesh; s: StandSide; along: float64; piece: int) =
  let p = s.place(along, Middle)
  m.look = look(Pole, piece)
  let pole = m.corners.len
  for y in [PoleFrom, PoleTo]:
    for i in 0..<6:
      let turn = float64(i) / 6 * Tau
      m.add Corner(p: [p[0] + sin(turn) * 0.075, y, p[1] + cos(turn) * 0.075],
        n: [sin(turn), 0.0, cos(turn)], h: y)
  m.join pole, 6, 2, wrap = true
  m.look = look(Flag, piece)
  let first = m.corners.len
  for r in 0..4:
    let v = float64(r) / 2 - 1
    for i in 0..12:
      let t = float64(i) / 12
      let tail = if i == 12: 0.85 elif i == 11: 0.3 else: 0.0
      let high = 0.7 - 0.16 * t
      let y = PoleTo - 0.75 + v * high
      m.add Corner(p: [p[0], y, p[1]], n: [0.0, 0.0, 1.0], h: y,
        u: t * (3.5 - tail * (1 - abs(v))), v: v * high, edge: t)
  m.join first, 13, 5

proc swags(m: var Mesh; s: StandSide; start, stop: float64; pieces: var int) =
  ## Cloth that hangs in bows along the front.
  let count = nearest((stop - start) / 2.5)
  for k in 0..<count:
    m.look = look(Swag, pieces mod 256)
    inc pieces
    let first = m.corners.len
    for r in 0..2:
      let v = float64(r) / 2
      for i in 0..8:
        let t = float64(i) / 8
        let along = mix(start, stop, (float64(k) + t) / float64(count))
        let p = s.place(along, Front - 0.07 - 0.1 * sin(t * PI) * sin(v * PI * 0.8))
        m.add Corner(p: [p[0], 2.44 - (0.3 + 3.44 * t * (1 - t)) * v, p[1]],
          n: [-s.nx, 0.0, -s.nz], h: float64(k), u: (t - 0.5) * 2, v: v, edge: v * sin(t * PI))
    m.join first, 9, 3

proc greatBanner(m: var Mesh; s: StandSide; side: float64; number, piece: int) =
  ## It lies on the rows.
  let start = Front + float64(GreatFrom) * RowDeep + 0.12
  let stop = Front + float64(GreatTo + 1) * RowDeep + 0.1
  let low = rowY(float64(GreatFrom)) + 1.5
  let high = RowHigh / RowDeep * (stop - start)
  m.look = look(Great, piece)
  let first = m.corners.len
  for r in 0..12:
    let v = float64(r) / 12
    for i in 0..24:
      let u = float64(i) / 24 - 0.5
      let p = s.place(side * GreatAlong + u * 2 * GreatHalf, mix(start, stop, v))
      m.add Corner(p: [p[0], low + high * v, p[1]], n: [-s.nx * 0.66, 0.75, -s.nz * 0.66],
        h: float64(number), u: -u * 2 * GreatHalf,
        v: (v - 0.5) * sqrt(high * high + (stop - start) * (stop - start)),
        edge: 0.75 + 0.25 * max(abs(u), abs(v - 0.5)) * 2)
  m.join first, 25, 13, flip = true

proc longBanner(m: var Mesh; tower: Spot; piece: int) =
  ## Round a tower, on the side of the arena.
  let r = TowerR + 0.1
  let long = 4.7
  let middle = arctan2(-tower[0], -tower[1] * 1.4)
  m.look = look(Long, piece)
  let first = m.corners.len
  for k in 0..10:
    let v = float64(k) / 10
    for i in 0..8:
      let u = float64(i) / 8 - 0.5
      let turn = middle + u * 0.62
      let tip = if k == 10: 0.55 * (1 - abs(u) * 2) else: 0.0
      let y = 8.2 - v * long - tip + LongSign
      m.add Corner(p: [tower[0] + sin(turn) * r, y, tower[1] + cos(turn) * r],
        n: [sin(turn), 0.0, cos(turn)], h: y, u: u * 2, v: v * long + tip, edge: v)
  m.join first, 9, 11, flip = true

proc sails*(): Shape =
  var m = newMesh()
  var flagCount, swagCount, greatCount, stringCount = 0
  proc hang(m: var Mesh; a, b: V; count: var int) =
    m.bunting a, b, count
    inc count
  for number in 0..<StandSides.len:
    let s = StandSides[number]
    for along in s.steps:
      m.flag s, along, flagCount
      inc flagCount
    let half = s.half + Slope * Front
    let door = case s.kind
      of Long: 7.2
      of Short: 4.4
      of Slant: 0.0
    if s.kind == Slant: m.swags s, -half, half, swagCount
    else:
      m.swags s, -half, -door - 0.3, swagCount
      m.swags s, door + 0.3, half, swagCount
    if s.kind == Long:
      for side in [-1.0, 1.0]:
        m.greatBanner s, side, number, greatCount
        inc greatCount
    m.longBanner s.cornerPlace(1, TowerOut), number
    let last = s.steps.len - 1
    if s.kind == Long:
      for i in 1..last:
        if s.steps[i - 1] >= 0 or s.steps[i] <= 0:
          m.hang s.onRoof(s.steps[i - 1]), s.onRoof(s.steps[i]), stringCount
    let (first, final) = (s.onRoof(s.steps[0]), s.onRoof(s.steps[last]))
    m.hang fromTower(s.cornerPlace(-1, TowerOut), first), first, stringCount
    m.hang final, fromTower(s.cornerPlace(1, TowerOut), final), stringCount
  result = shape(m)
