## The low cover: a carved face, a stone snail, slabs, a millstone, a basin with lily
## pads, stumps, crystals and mushrooms. Each is as wide as its circle, 1 before it is
## placed.

import ../../../core/stadium
import ".."/[forms, meshes, outlines, vectors]
import measures, walls

type
  Height = proc (x, z: float64): float64

  Groove = object
    ## A soft bump on the face: its middle, its half axes and how high it is.
    x, z, wide, deep, high: float64
    isPair: bool

  Ring = object
    ## One row round a stone: how far out, how high, how much of the dents it has.
    away, y, share: float64

const
  Face = [
    Groove(z: 0.02, wide: 0.085, deep: 0.2, high: 0.15),
    Groove(z: -0.14, wide: 0.13, deep: 0.07, high: 0.07),
    Groove(x: 0.29, z: 0.3, wide: 0.2, deep: 0.055, high: 0.05, isPair: true),
    Groove(x: 0.29, z: 0.13, wide: 0.16, deep: 0.075, high: -0.07, isPair: true),
    Groove(x: 0.29, z: 0.1, wide: 0.12, deep: 0.05, high: 0.045, isPair: true),
    Groove(z: -0.38, wide: 0.17, deep: 0.035, high: 0.045),
    Groove(z: -0.46, wide: 0.14, deep: 0.04, high: 0.05),
    Groove(x: 0.36, z: -0.16, wide: 0.14, deep: 0.14, high: 0.03, isPair: true)]

  Millstone = [
    Ring(away: 0.86, y: 0.19), Ring(away: 0.86, y: -0.05),
    Ring(away: 0.845, y: -0.01, share: 0.7), Ring(away: 0.8, y: 0, share: 1),
    Ring(away: 0.32, y: 0, share: 1), Ring(away: 0.3, y: -0.01, share: 1),
    Ring(away: 0.17, y: -0.02, share: 1), Ring(away: 0.15, y: -0.09, share: 1),
    Ring(away: 0, y: -0.1, share: 1)]

  Slabs = [(1.0, 0.3, 0.0, 0.0), (0.74, 0.24, 0.06, -0.05),
    (0.5, 0.17, -0.05, 0.03)]
  SlabRim: array[6, Spot] = [[0.86, 0.02], [1.0, 0.3], [1.0, 0.62], [0.93, 0.9], [0.8, 1.0],
    [0.0, 1.04]]

  StumpRim: array[7, Spot] = [[1.0, 0.0], [0.9, 0.1], [0.78, 0.26], [0.74, 0.56], [0.745, 0.7],
    [0.72, 0.745], [0.66, 0.75]]
  StumpTop: array[3, float64] = [0.665, 0.6, 0.0]
  LeafSpots = [(0.0, 0.0, 0.0), (0.45, 0.34, 0.24), (0.45, -0.34, 0.24),
    (0.5, 0.0, 0.18), (1.0, 0.0, 0.12)]
  Leaves = [(0.6, 1.1, 0.42), (2.2, 0.9, 0.36), (-0.7, 1.4, 0.34), (3.6, 0.8, 0.26)]
  Toadstools = [(-0.7, 0.52, 0.17), (-0.52, 0.72, 0.12), (-0.86, 0.34, 0.09)]
  Pads = [(0.34, 0.26, 0.24, 40.0), (-0.02, 0.48, 0.16, 200.0),
    (0.52, -0.08, 0.13, 120.0)]

func round(turn, away, y: float64): V = [sin(turn) * away, y, cos(turn) * away]

proc hill(m: var Mesh; height: Height; down, across: int) =
  ## A round heap, from its foot to its middle.
  let since = mark(m)
  for r in 0..down:
    let away = 1 - pow(float64(r) / float64(down), 1.35)
    for i in 0..across:
      let turn = float64(i) / float64(across) * Tau
      let (x, z) = (sin(turn) * away, cos(turn) * away)
      let y = height(x, z)
      m.add Corner(p: [x, y, z], n: Up, h: y + x * 0.3, climb: [0.3, 1.0, 0.0], u: x, v: -z)
  m.join since.corners, across + 1, down + 1
  m.relax since
  m.closeSeam since.corners, across + 1, down + 1

# -----------------------------------------------------------------------------
# The face and the snail

proc faceHeight(x, z0: float64): float64 =
  let z = -z0
  let oval = size(x / 0.66, (z + 0.06) / 0.8)
  let away = size(x, z)
  let ray = 0.5 + 0.5 * cos(arctan2(x, z) * 13 + 5 * away)
  let inner = min(oval, 1)
  let cheek = 0.4 + 0.3 * sqrt(max(0, 1 - inner * inner * 0.92))
  let rays = 0.4 + 0.09 * ray - 0.36 * smooth(0.8, 1, away)
  result = mix(cheek, rays, smooth(0.93, 1.03, oval))
  for g in Face:
    let a = ((if g.isPair: abs(x) else: x) - g.x) / g.wide
    let b = (z - g.z) / g.deep
    result += g.high * exp(-(a * a) - b * b)
  if away > 0.999: result = result * 0.02

proc plinthHeight(x, z: float64): float64 =
  0.2 * (1 - pow(size(x, z), 6)) - 0.02 + 0.05 * (noise(x * 3 + 4, 1, z * 3) - 0.5)

proc snailWidth(t: float64; k: Kept): float64 = 0.045 + 0.3 * pow(t, 1.5)

proc stoneSnail(m: var Mesh) =
  m.hill plinthHeight, 4, 26
  const steps = 90
  var path: seq[V] = @[]
  for i in 0..steps:
    let t = float64(i) / float64(steps)
    path.add round(1.1 - t * 2.35 * Tau, 0.045 + 0.595 * pow(t, 1.45),
      0.16 + 0.05 * (1 - t) + 0.16 * t)
  tube m, path, curve(snailWidth), steps = steps, round = true

# -----------------------------------------------------------------------------
# The millstone, the basin and the slabs

proc millstone(m: var Mesh) =
  lathe m, @[[1.0, 0.0], [1.0, 0.13], [0.93, 0.2], [0.9, 0.2]], 64, round = 0.03, floor = 0
  const across = 112
  let since = mark(m)
  for r in 0..<Millstone.len:
    let ring = Millstone[r]
    for i in 0..across:
      let turn = float64(i mod across) / float64(across) * Tau
      let dent = pow(abs(cos(turn * 16 / 2)), 0.6) * smooth(0.4, 0.8, ring.away)
      let away = ring.away * (1 - 0.075 * dent)
      let (x, z) = (sin(turn) * away, cos(turn) * away)
      let worn = 0.8 - 0.16 * smooth(0.1, 0.9, x * 0.7 + z * 0.5) - 0.03 * noise(x * 5, 2, z * 5)
      m.add Corner(p: [x, (if r > 0: worn + ring.y else: ring.y), z], n: Up, h: turn * 0.8,
        climb: [cos(turn), 0.0, -sin(turn)], u: x, v: -z, edge: (if r == 2: 1.0 else: 0.0))
  m.join since.corners, across + 1, Millstone.len
  m.relax since
  m.closeSeam since.corners, across + 1, Millstone.len

proc basin(m: var Mesh; leaf: Ink) =
  lathe m, @[[0.78, 0.0], [0.8, 0.1], [0.7, 0.2], [0.74, 0.36], [0.93, 0.58], [1.0, 0.7],
    [1.0, 0.76], [0.96, 0.8], [0.86, 0.8], [0.82, 0.76], [0.78, 0.64]], 72, round = 0.03, floor = 0
  m.look.ink = ord(Water)
  let water = m.corners.len
  for away in [0.8, 0.0]:
    for i in 0..36:
      let p = round(float64(i) / 36 * Tau, away, 0.68)
      m.add Corner(p: p, n: Up, h: p[0], climb: [1.0, 0.0, 0.0], u: p[0], v: -p[2])
  m.join water, 37, 2
  m.look = leaf
  for (x, z, r, turn) in Pads:
    let middle = m.add(Corner(p: [x, 0.71, z], n: Up, h: x, climb: [1.0, 0.0, 0.0]))
    let steps = 30
    for i in 0..steps:
      let at = turn / 180 * PI + 0.22 + float64(i) / float64(steps) * (Tau - 0.44)
      let p = round(at, r, 0.72) + [x, 0.0, z]
      m.add Corner(p: p, n: Up, h: p[0], climb: [1.0, 0.0, 0.0])
    for i in 0..<steps: triangle m, middle, middle + 1 + i, middle + 2 + i

proc slabs(m: var Mesh; seed: int) =
  let across = 44
  var chance = dice(seed)
  var y = 0.0
  for (wide, high, x, z) in Slabs:
    var phases: array[6, float64] = default(array[6, float64])
    for i in 0..<6: phases[i] = chance.roll() * Tau
    let since = mark(m)
    for r in 0..<SlabRim.len:
      for i in 0..across:
        let turn = float64(i mod across) / float64(across) * Tau
        let wave = 0.045 * cos(turn * 2 + phases[0]) * (if wide < 1: 1.0 else: 0.6)
        let away = wide * (0.955 + wave + 0.02 * cos(turn * 3 + phases[1]) - 0.02) * SlabRim[r][0]
        let p = round(turn, away, y + SlabRim[r][1] * high)
        m.add Corner(p: p + [x, 0.0, z], n: Up, h: p[1] + p[0] * 0.3, climb: [0.3, 1.0, 0.0],
          u: p[0], v: -p[2], edge: (if r == 3: 0.7 else: 0.0))
    m.join since.corners, across + 1, SlabRim.len
    m.relax since
    m.closeSeam since.corners, across + 1, SlabRim.len
    y += high * 0.99

# -----------------------------------------------------------------------------
# What grows

func stumpAway(turn, away, y: float64): float64 =
  let root0 = max(0, cos(turn * 2.5 + 0.7 * sin(turn) + 0.4))
  let root = root0 * root0
  away * (1 + 0.035 * cos(turn * 9 + 1) + 0.02 * cos(turn * 23)) -
    (1 - root) * 0.22 * (1 - smooth(0, 0.35, y)) * away

proc leaf(m: var Mesh; at: V; turn, lift, long: float64) =
  let (x, z) = (cos(turn), sin(turn))
  let first = m.corners.len
  for (far, aside, up) in LeafSpots:
    m.add Corner(p: at + [(z * far + x * aside) * long, up * long * lift,
      (x * far - z * aside) * long], n: [x * aside * -0.9, 0.9, z * aside * 0.9], h: far * long,
      climb: [z, 0.0, x], u: far, v: aside * 3)
  triangle m, first, first + 3, first + 1
  triangle m, first, first + 2, first + 3
  triangle m, first + 1, first + 3, first + 4
  triangle m, first + 3, first + 2, first + 4

proc stump(m: var Mesh) =
  let across = 90
  m.look.ink = ord(Bark)
  let since = mark(m)
  for r in 0..<StumpRim.len:
    let y = StumpRim[r][1]
    for i in 0..across:
      let turn = float64(i mod across) / float64(across) * Tau
      m.add Corner(p: round(turn, min(1, stumpAway(turn, StumpRim[r][0], y)), y), n: Up,
        h: turn * 0.75, climb: [cos(turn), 0.0, -sin(turn)], u: turn, v: y,
        open: mix(0.5, 1, smooth(0, 0.3, y)), edge: (if r == 5: 1.0 else: 0.0))
  m.join since.corners, across + 1, StumpRim.len
  m.relax since
  m.closeSeam since.corners, across + 1, StumpRim.len
  m.look.ink = ord(Wood)
  let top = m.corners.len
  for r in 0..<StumpTop.len:
    for i in 0..across:
      let turn = float64(i mod across) / float64(across) * Tau
      let away = stumpAway(turn, StumpTop[r], 0.75)
      let p = round(turn, away, 0.75 - (if r > 0: 0.012 else: 0.0))
      m.add Corner(p: p, n: Up, h: away, climb: round(turn, 1, 0), u: p[0], v: -p[2])
  m.join top, across + 1, StumpTop.len
  m.look.ink = ord(LeafWarm)
  for (turn, lift, long) in Leaves: leaf m, [0.36, 0.73, 0.3], turn, lift, long
  for (x, z, r) in Toadstools:
    m.look.ink = ord(Stem)
    lathe m, @[[r * 0.34, 0.0], [r * 0.28, r * 1.2]], 8, on = frame([x, 0.0, z])
    m.look.ink = ord(HatWarm)
    lathe m, @[[r * 0.3, r * 0.95], [r, r], [r * 0.96, r * 1.22], [r * 0.62, r * 1.62],
      [0.001, r * 1.78]], 24, on = frame([x, 0.0, z], [0.0, 0.0, x * 14])

proc crystals(m: var Mesh; seed: int; isWarm: bool) =
  proc shard(m: var Mesh; seed, number: int; x, z, wide, high, lean, turn: float64) =
    m.look.ink = ord(if number mod 3 == 2: Ice else: Gem)
    stone m, crystal(seed * 9 + number, wide, high, wide * 1.35, 5 + number mod 2), round = 0.012,
      steps = 1, on = frame([x, 0.02, z]) * turnBy(0, turn, 0) * turnX(radians(lean))
  var chance = dice(seed)
  m.look.ink = ord(if isWarm: RockWarm else: RockCool)
  stone m, crag(seed, 0.86, 0.2), round = 0.03, floor = 0
  shard m, seed, 0, 0.02, -0.02, 0.25, 0.92, 5, chance.roll() * Tau
  var turn = chance.roll() * Tau
  for i in 1..6:
    turn += Tau / 6 + (chance.roll() - 0.5) * 0.35
    let away = 0.4 + chance.roll() * 0.12
    let wide = 0.14 + chance.roll() * 0.09
    let high = 0.58 + chance.roll() * 0.24
    let lean = 30 + chance.roll() * 12
    shard m, seed, i, sin(turn) * away, cos(turn) * away, wide, high, lean, turn

proc mushroom(m: var Mesh; isWarm: bool) =
  m.look.ink = ord(Stem)
  lathe m, @[[0.4, 0.0], [0.3, 0.1], [0.24, 0.4]], 18, floor = 0
  m.look.ink = ord(if isWarm: HatWarm else: HatCool)
  let first = m.corners.len
  lathe m, @[[0.2, 0.36], [0.62, 0.35], [0.94, 0.3], [1.0, 0.34], [0.99, 0.42], [0.86, 0.6],
    [0.58, 0.75], [0.26, 0.81], [0.001, 0.82]], 72
  for i in first..<m.corners.len:
    m.corners[i].u = m.corners[i].p[0]
    m.corners[i].v = -m.corners[i].p[2]

# -----------------------------------------------------------------------------

proc cover*(m: var Mesh; half: Half) =
  for i in 0..<TheArena.cover.len:
    let c = TheArena.cover[i]
    let (x, z) = (float64(c.p.x), float64(c.p.z))
    if half.isIn(x):
      let pair = i div 2
      let isWarm = z > 0
      let rock = look((if isWarm: RockWarm else: RockCool), FirstCover + pair)
      var own = newMesh(rock)
      var turn = if i mod 2 == 1: 180.0 else: 0.0
      case c.look
      of Crystal: crystals own, 40 + i, isWarm
      of Mushroom: mushroom own, isWarm
      of Stump: stump own
      of Rock:
        if pair != 4: turn += float64(pair) * 37
        case pair
        of 0: stoneSnail own
        of 4: own.hill faceHeight, 26, 78
        of 5: slabs own, 12
        of 6: millstone own
        else: basin own, look((if isWarm: LeafWarm else: LeafCool), FirstCover + pair)
      let r = float64(c.r)
      m.append own, frame([x, 0.0, z], [0.0, turn, 0.0], [r, min(1, 0.8 / 0.82), r])
