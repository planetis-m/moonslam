## The two kinds of lighthouse: of slate with crystals in the north, of plaster with
## mushrooms in the south. Each is four drums, a deck and a lamp under a lid.

import pieces

type
  TowerBone {.pure.} = enum
    ## In the order the game counts them.
    Foot = "foot", DrumA = "a", DrumB = "b", DrumC = "c", DrumD = "d", Deck = "deck",
    Head = "head", Lid = "lid", Crest = "crest", Brick0 = "brick0", Brick1 = "brick1",
    Brick2 = "brick2", Brick3 = "brick3", Brick4 = "brick4", Brick5 = "brick5", Brick6 = "brick6",
    Flame = "flame"

  LooseBrick = object
    ## One that falls out: where it is, half its size, and how far from the axis it
    ## sits in either kind.
    turn, up, wide, high, north, south: float64

  DrumShape = object
    low, high, below, above: float64  ## the last two are radii
    turn, bulge: float64

  Shard = object
    turn, away, wide, high, lean: float64

  Toadstool = object
    turn, away, size: float64

  Helmet = object

const
  Eye = 6.6
  Lamp0: V = [0.0, Eye, 0.0]
  Around = 72                  ## corners of what is turned
  LevelUp = [0.5, 1.72, 2.86, 3.94]

  LooseBricks = [
    LooseBrick(turn: 45, up: 1.2, wide: 0.26, high: 0.17, north: 1.16, south: 1.25),
    LooseBrick(turn: -22.5, up: 2.35, wide: 0.27, high: 0.17, north: 1.04, south: 1.16),
    LooseBrick(turn: -22.5, up: 4.42, wide: 0.24, high: 0.15, north: 0.89, south: 0.96),
    LooseBrick(turn: -45, up: 1.06, wide: 0.24, high: 0.16, north: 1.18, south: 1.26),
    LooseBrick(turn: 90, up: 3.3, wide: 0.23, high: 0.15, north: 0.95, south: 1.06),
    LooseBrick(turn: -90, up: 3.42, wide: 0.24, high: 0.16, north: 0.95, south: 1.05),
    LooseBrick(turn: 157.5, up: 2.5, wide: 0.24, high: 0.15, north: 1.03, south: 1.14)]

  SlateDrums = [
    DrumShape(low: 0.5, high: 1.72, below: 1.2, above: 1.1, turn: 0),
    DrumShape(low: 1.72, high: 2.86, below: 1.08, above: 1, turn: 22.5),
    DrumShape(low: 2.86, high: 3.94, below: 0.98, above: 0.9, turn: 0),
    DrumShape(low: 3.94, high: 4.9, below: 0.9, above: 0.84, turn: 22.5)]

  PlasterDrums = [
    DrumShape(low: 0.5, high: 1.72, below: 1.27, above: 1.22, bulge: 0.06),
    DrumShape(low: 1.72, high: 2.86, below: 1.17, above: 1.11, bulge: 0.05),
    DrumShape(low: 2.86, high: 3.94, below: 1.06, above: 1, bulge: 0.05),
    DrumShape(low: 3.94, high: 4.9, below: 0.95, above: 0.92, bulge: 0.03)]

  Shards = [
    Shard(turn: 34, away: 1.42, wide: 0.17, high: 0.95, lean: 24),
    Shard(turn: 50, away: 1.5, wide: 0.12, high: 0.6, lean: 38),
    Shard(turn: 20, away: 1.5, wide: 0.1, high: 0.45, lean: 40),
    Shard(turn: 150, away: 1.42, wide: 0.14, high: 0.7, lean: 28),
    Shard(turn: 214, away: 1.42, wide: 0.18, high: 1.05, lean: 20),
    Shard(turn: 232, away: 1.52, wide: 0.11, high: 0.55, lean: 40),
    Shard(turn: 196, away: 1.5, wide: 0.1, high: 0.5, lean: 42),
    Shard(turn: 310, away: 1.44, wide: 0.15, high: 0.8, lean: 26),
    Shard(turn: 324, away: 1.54, wide: 0.09, high: 0.42, lean: 44)]

  CrestShards = [                ## `turn` is in radians here, from the brow back
    Shard(turn: 1.16, wide: 0.13, high: 0.62), Shard(turn: 1.62, wide: 0.15, high: 0.78),
    Shard(turn: 2.1, wide: 0.14, high: 0.68), Shard(turn: 2.56, wide: 0.12, high: 0.54),
    Shard(turn: 2.98, wide: 0.09, high: 0.4)]

  Toadstools = [
    Toadstool(turn: 28, away: 1.42, size: 1), Toadstool(turn: 44, away: 1.5, size: 0.7),
    Toadstool(turn: 160, away: 1.46, size: 0.85), Toadstool(turn: 205, away: 1.44, size: 1.1),
    Toadstool(turn: 222, away: 1.52, size: 0.65), Toadstool(turn: 300, away: 1.46, size: 0.9)]

  CapSpots: array[10, V] = [     ## round the cap, how far down it, how big
    [0.3, 0.8, 0.27], [2.3, 0.72, 0.22], [4.2, 0.78, 0.25], [1.25, 0.46, 0.25], [3.15, 0.4, 0.27],
    [5.15, 0.46, 0.21], [0.2, 0.36, 0.2], [2.25, 0.33, 0.16], [4.2, 0.36, 0.2], [5.9, 0.24, 0.13]]

# -----------------------------------------------------------------------------
# What both kinds have

func placeOf(b: TowerBone): V =
  case b
  of Foot: result = [0.0, 0.0, 0.0]
  of DrumA..DrumD: result = [0.0, LevelUp[ord(b) - ord(DrumA)], 0.0]
  of Deck: result = [0.0, 4.9, 0.0]
  of Head, Lid, Crest: result = Lamp0
  of Brick0..Brick6:
    let brick = LooseBricks[ord(b) - ord(Brick0)]
    result = around(brick.turn, brick.up, 1.1)
  of Flame: result = [0.0, 1.32, 0.0]

func pointed(half, high: float64): Loop =
  @[[-half, 0.0], [half, 0.0], [half, high], [0.0, high + half * 1.25], [-half, high]]

func arched(half, high: float64): Loop =
  result = @[[-half, 0.0], [half, 0.0]]
  for i in 0..<7:
    let turn = float64(i) / 6 * PI
    result.add [cos(turn) * half, high + sin(turn) * half]

proc door(m: var Mesh; leaf, jamb: Loop; half: float64; wall: Paint; on: Frame) =
  m.look = look(Wood, Door)
  plate m, @[leaf], half, 0.02, back = false, on = on
  m.look = look(wall, Jamb)
  var path: seq[V] = @[]
  for i in 1..jamb.len: path.add [jamb[i mod jamb.len][0], jamb[i mod jamb.len][1], 0.0]
  sweep m, boxRim(0.07, 0.11, 0.02), path, ends = OpenEnds, up = [0.0, 0.0, 1.0], on = on

proc window(m: var Mesh; pane, jamb: Loop; drop: float64; wall: Paint; on: Frame) =
  ## The jamb sits `drop` lower.
  m.look = look(Lamp, Pane)
  plate m, @[pane], 0.04, 0.01, back = false, on = on
  m.look = look(wall, Jamb)
  var path: seq[V] = @[]
  for p in jamb: path.add [p[0], p[1] - drop, 0.0]
  sweep m, boxRim(0.05, 0.09, 0.02), path, closed = true, up = [0.0, 0.0, 1.0], on = on

proc flag(m: var Mesh; outline: Loop; faces: openArray[array[3, int]]; half: float64; on: Frame) =
  ## Flat cloth, seen from both sides.
  m.placed on:
    for s in [1.0, -1.0]:
      let first = m.corners.len
      for p in outline:
        m.add Corner(p: [p[0], p[1], half * s], n: [0.0, 0.0, s], h: p[0], climb: [1.0, 0.0, 0.0],
          u: p[0], v: p[1])
      for f in faces:
        if s > 0: triangle m, first + f[0], first + f[1], first + f[2]
        else: triangle m, first + f[0], first + f[2], first + f[1]

proc porthole(m: var Mesh; on: Frame; r, high: float64; n = 16) =
  lathe m, @[[r, -high * 0.5], [r * 0.93, high * 0.45], [r * 0.6, high * 0.86], [r * 0.002, high]],
    n, on = on

proc looseBricks(m: var Mesh; paint: Paint; isNorth: bool) =
  for i in 0..<LooseBricks.len:
    let b = LooseBricks[i]
    m.heldBy ord(Brick0) + i:
      m.look = look(paint, Brick, i)
      brick m, b.turn, b.up, (if isNorth: b.north else: b.south), [b.wide, b.high, 0.11], i + 3,
        float64((i mod 3) * 5 - 5)

proc remains(m: var Mesh; paint: Paint; away, wide, deep: float64) =
  ## What still stands after a tower has fallen: a ring of stones and a candle.
  m.heldBy ord(TowerBone.Foot):
    m.look = look(paint, Stump)
    for i in 0..<6:
      let high = float64(i mod 3)
      brick m, float64(i * 60 + 9), 0.62 + high * 0.07, away, [wide, 0.16 + high * 0.08, deep],
        i + 20, float64((i mod 4) * 6 - 9), 1
    m.look = look(Cream, Candle)
    spun m, @[[0.31, 0.5], [0.27, 1.5], [0.001, 1.47]], 18, 0.06, up = true
  m.heldBy ord(TowerBone.Flame):
    flame m, @[[0.001, 1.52], [0.19, 1.8], [0.1, 2.16], [0.001, 2.48]], 12

proc tower(m: Mesh): Shape =
  var bones: seq[ShapeBone] = @[]
  for b in TowerBone: bones.add bone($b, placeOf(b))
  result = m.shape(bones)

# -----------------------------------------------------------------------------
# The north

proc octagon(m: var Mesh; d: DrumShape; round = 0.05) =
  ## A drum with eight sides.
  let lean = (d.below - d.above) / (d.high - d.low)
  var sides = @[side(Up, d.high), side(-Up, -d.low)]
  for i in 0..<8:
    let edge = around(d.turn + float64(i * 45), 0, 1)
    let way = unit(edge + Up * lean)
    sides.add side(way, dot(way, edge * d.below + Up * d.low))
  var grain: seq[V] = @[]
  for s in sides: grain.add(if abs(s.way[1]) > 0.8: [1.0, 0.0, 0.0] else: Up)
  stone m, sides, round, grain = grain

proc octagon(m: var Mesh; low, high, below, above, turn, round: float64) =
  m.octagon DrumShape(low: low, high: high, below: below, above: above, turn: turn), round

proc shard(m: var Mesh; seed: int; at, way: V; wide, high: float64) =
  m.look = look(Violet, Crest, seed mod 4)
  let sides = crystal(seed + 2, wide, high, wide * 2.1, 5)
  var grain: seq[V] = @[]
  for s in sides: grain.add [0.25, 1.0, 0.0]
  stone m, sides, 0.014, 1, grain, on = standing(at, way)

proc slateFoot(m: var Mesh) =
  m.look = look(DarkSlate, Base)
  m.octagon 0, 0.26, 1.42, 1.4, 0, 0.05
  m.octagon 0.24, 0.5, 1.28, 1.26, 22.5, 0.05
  for i in 0..<Shards.len:
    let s = Shards[i]
    let lean = radians(s.lean)
    m.shard i, around(s.turn, 0, s.away), around(s.turn, 0, 1) * sin(lean) + Up * cos(lean), s.wide,
      s.high

proc slateWindow(m: var Mesh; turn, up, away: float64) =
  m.window pointed(0.15, 0.3), pointed(0.19, 0.3), 0.03, PaleSlate, outwards(turn, up, away)

proc slateDrum(m: var Mesh; level: int) =
  m.look = look(Slate, Drum, level)
  m.octagon SlateDrums[level]
  case level
  of 0: m.door pointed(0.32, 0.58), pointed(0.38, 0.6), 0.08, PaleSlate, outwards(0, 0.52, 1.17)
  of 1:
    m.slateWindow 202.5, 2, 1.075
    m.shard 21, around(112.5, 2, 0.98), [0.8, 0.7, -0.33], 0.12, 0.7
    m.shard 22, around(125, 1.92, 1), [0.75, 0.35, -0.5], 0.08, 0.45
  of 2: m.slateWindow 0, 3.05, 0.975
  else: discard

proc slateDeck(m: var Mesh) =
  m.look = look(DarkSlate, Part.Deck)
  m.octagon 4.9, 5.12, 0.86, 1.12, 0, 0.03
  m.octagon 5.1, 5.36, 1.27, 1.29, 0, 0.04
  for i in 0..<8:
    m.look = look(PaleSlate, (if i mod 2 == 1: Stump else: Rail))
    let slant = float64(i mod 3)
    var merlon = blockOf([0.26, 0.2, 0.1])
    merlon.add side(unit([slant - 1, 1.0, 0.4]), 0.27 + slant * 0.03)
    stone m, merlon, 0.035, 1, on = outwards(float64(i * 45), 5.54, 1.17)
  m.look = look(Team, Flag, 4)
  for i in 0..<4:
    let (wide, long) = (0.3, 1.25)
    m.flag @[[-wide, 0.0], [0.0, 0.0], [wide, 0.0], [wide, -long], [0.0, wide * 0.75 - long],
      [-wide, -long]], [[0, 5, 4], [0, 4, 1], [1, 4, 2], [2, 4, 3]], 0.01,
      outwards(float64(i * 90), 5.2, 1.31)
  m.look = look(Steel, Neck)
  spun m, @[[0.62, 5.34], [0.6, 5.46], [0.4, 5.52], [0.4, 5.7], [0.6, 5.84], [0.3, 5.9]], 24,
    0.03, 1

proc spot(h: Helmet; u, v: float64): V =
  ## With a dent down the middle, and wide cheeks.
  let aside = u * 2 - 1
  let turn = aside * 1.36
  let brow = 1.12 - 0.34 * pow(1 - abs(aside), 1.5)
  let up = brow + v * (3.95 - brow)
  let dent = turn / 0.16
  let r = 0.99 + 0.1 * exp(-(dent * dent)) +
    0.34 * smooth(0.25, 1, v) * cos(turn) * cos(turn) * (1 - 0.35 * smooth(0.75, 1, v)) +
    0.05 * (1 - smooth(0, 0.12, v))
  result = [sin(turn) * r, Eye + cos(turn) * sin(up) * r, cos(turn) * cos(up) * r]

proc helmet(m: var Mesh) =
  let (h, inner) = (Helmet(), look(Steel, Gills))
  m.look = look(Team, Part.Lid)
  cloth m, h, 25, 15, 0.08, along = true, back = inner, rim = inner
  m.look = look(Lamp, Port)
  for s in [-1.0, 1.0]:
    for i in 0..<3:
      let nth = float64(i)
      let (u, v) = (0.5 + s * (0.17 + 0.015 * nth), 0.42 + nth * 0.17)
      let p = h.spot(u, v)
      let n = unit(cross(h.spot(u + 0.01, v) - p, h.spot(u, v + 0.01) - p))
      m.porthole standing(p + n * 0.03, n), 0.19 - nth * 0.025, 0.07, 14

proc crest(m: var Mesh) =
  for i in 0..<CrestShards.len:
    let s = CrestShards[i]
    let away = 1 + 0.2 * smooth(1.6, 2.6, s.turn)
    m.shard 30 + i, [0.0, Eye + sin(s.turn) * away, cos(s.turn) * away],
      [0.0, sin(s.turn - 0.25), cos(s.turn - 0.25)], s.wide, s.high

proc northLighthouse*(): Shape =
  var m = newMesh()
  m.heldBy ord(TowerBone.Foot): m.slateFoot
  for level in 0..<4:
    m.heldBy ord(DrumA) + level: m.slateDrum level
  m.heldBy ord(TowerBone.Deck): m.slateDeck
  m.heldBy ord(Head): lamp m, Eye, 1, 0.22, Steel, hex = true
  m.heldBy ord(TowerBone.Lid): m.helmet
  m.heldBy ord(TowerBone.Crest): m.crest
  m.looseBricks PaleSlate, isNorth = true
  m.remains Slate, 0.86, 0.4, 0.15
  result = m.tower

# -----------------------------------------------------------------------------
# The south

proc toadstool(m: var Mesh; at, way: V; size: float64) =
  let on = standing(at, way) * frame([0.0, 0.0, 0.0], [0.0, 0.0, 0.0], size)
  m.look = look(Cream, Stem)
  lathe m, @[[0.2, -0.3], [0.15, 0.62]], 8, up = true, on = on
  m.look = look(Mustard, Cap)
  lathe m, @[[0.15, 0.6], [0.5, 0.54], [0.54, 0.64], [0.3, 0.96], [0.001, 1.02]], 14, on = on

proc plasterFoot(m: var Mesh) =
  m.look = look(DarkHoney, Base)
  spun m, @[[1.5, 0.0], [1.5, 0.24], [1.37, 0.27], [1.34, 0.5], [0.001, 0.5]], Around, 0.06
  for t in Toadstools:
    m.toadstool around(t.turn, 0.2, t.away), around(t.turn, 1, 0.25), t.size * 0.42

proc plasterWindow(m: var Mesh; turn, up, away: float64) =
  m.window arched(0.17, 0.26), arched(0.205, 0.27), 0, Pale, outwards(turn, up, away)

proc plasterDrum(m: var Mesh; level: int) =
  let d = PlasterDrums[level]
  m.look = look(Honey, Drum, level)
  var profile: seq[Spot] = @[[0.001, d.low], [d.below, d.low]]
  for t in [0.25, 0.5, 0.75]:
    profile.add [mix(d.below, d.above, t) + d.bulge * sin(t * PI), mix(d.low, d.high, t)]
  profile.add [d.above, d.high]
  profile.add [0.001, d.high]
  spun m, profile, Around, 0.07
  case level
  of 0:
    m.door arched(0.33, 0.52), arched(0.38, 0.52), 0.09, Pale, outwards(0, 0.52, 1.24)
    m.look = look(Brass, Rail)
    bolt m, around(9, 0.95, 1.36), around(9, 0, 1), 0.05, n = 8
  of 1:
    m.plasterWindow 200, 2.02, 1.18
    m.toadstool around(118, 2.2, 1.12), [0.9, 0.5, -0.4], 0.5
    m.toadstool around(108, 2, 1.13), [0.95, 0.4, -0.2], 0.34
  of 2: m.plasterWindow 20, 3.08, 1.07
  else: discard

proc plasterDeck(m: var Mesh) =
  m.look = look(Terracotta, Part.Deck)
  spun m, @[[0.001, 4.9], [0.9, 4.9], [1.0, 5.0], [1.34, 5.16], [1.38, 5.3], [1.3, 5.38],
    [0.001, 5.38]], Around, 0.04
  m.look = look(Brass, Rail)
  band m, ovalTrack(1.26), 0.05, 0.05, Around, 6, on = frame([0.0, 5.84, 0.0])
  for i in 0..<12:
    let turn = float64(i * 30 + 15)
    tube m, @[around(turn, 5.34, 1.26), around(turn, 5.84, 1.26)], 0.035, 7, ends = OpenEnds
  for i in 0..<12:
    m.look = look(Team, Flag, i mod 4)
    m.flag @[[-0.27, 0.0], [0.27, 0.0], [0.0, -0.38]], [[0, 2, 1]], 0.008,
      outwards(float64(i * 30), 5.8, 1.3)
  m.look = look(Brass, Neck)
  spun m, @[[0.62, 5.36], [0.6, 5.5], [0.42, 5.56], [0.42, 5.7], [0.62, 5.84], [0.3, 5.9]], 24,
    0.03, 1

func onCap(rim: Rim; way: V; turn, share: float64): Frame =
  ## A place on the turned cap, standing up from it; `share` of the rim's length.
  let far = rim[rim.len - 1].s * share
  var i = 1
  while i < rim.len - 1 and rim[i].s < far: inc i
  let (a, b) = (rim[i - 1], rim[i])
  let t = (far - a.s) / (b.s - a.s)
  let on = standing(Lamp0, way)
  let side = on.x * sin(turn) + on.z * cos(turn)
  let n = unit([mix(a.n[0], b.n[0], t), mix(a.n[1], b.n[1], t), 0.0])
  result = standing(
    Lamp0 + (side * mix(a.p[0], b.p[0], t) + way * mix(a.p[1], b.p[1], t)),
    side * n[0] + way * n[1])

proc mushroomCap(m: var Mesh) =
  let way: V = [0.0, sin(2.5), cos(2.5)]
  let on = standing(Lamp0, way)
  let profile: seq[Spot] = @[[1.29, 0.1], [1.37, 0.18], [1.2, 0.64], [0.8, 1.02], [0.36, 1.17],
    [0.001, 1.2]]
  m.look = look(Team, Part.Lid)
  lathe m, profile, Around, on = on
  m.look = look(Cream, Gills)
  lathe m, @[[0.96, 0.2], [1.1, 0.12], [1.3, 0.1]], Around, up = true, on = on
  m.look = look(Lamp, Port)
  let rim = curved(profile)
  for s in CapSpots: m.porthole onCap(rim, way, s[0], s[1]), s[2], 0.07

proc southLighthouse*(): Shape =
  var m = newMesh()
  m.heldBy ord(TowerBone.Foot): m.plasterFoot
  for level in 0..<4:
    m.heldBy ord(DrumA) + level: m.plasterDrum level
  m.heldBy ord(TowerBone.Deck): m.plasterDeck
  m.heldBy ord(Head): lamp m, Eye, 0.98, 0.2, Brass
  m.heldBy ord(TowerBone.Lid): m.mushroomCap
  m.looseBricks Pale, isNorth = false
  m.remains Honey, 0.92, 0.42, 0.16
  result = m.tower
