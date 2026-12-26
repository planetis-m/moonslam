## The drill's bit, which Digby holds and which flies on its own, and the mound
## over a tunnel.

import ".."/[forms, meshes, outlines, solids, vectors]
import ../../../gfx/shapes

export Shape

type
  Paint* {.pure.} = enum
    Fur, Pale, Skin, Enamel, Team, Cream, Steel, Brass, Leather, Canvas, Boot, Welly, Rubber, Iron,
    Claw, Lens, Lamp, Feather

  Ground {.pure.} = enum
    Soil, Loam, Slab, Broken, Worm

  Groove = object
    ## A corner across one of the bit's two blades.
    turn, deep, worn: float64

template look*(paint: Paint; part: int): Ink = ink(ord(paint), part)

template look(ground: Ground; part: int): Ink = ink(ord(ground), part)

const
  CollarLook* = look(Brass, 54)
  BoltLook* = look(Iron, 55)
  BoreLook* = look(Steel, 56)
  ShaftLook = look(Iron, 47)
  HeapLook = look(Soil, 1)
  WormLook = look(Worm, 2)
  FirstClod = 10               ## each clod, slab and crumb is a part of its own
  FirstSlab = 40
  FirstCrumb = 60

  Collar* = 0.28               ## how far below the engine the bore begins
  BoreLong = 1.7
  BoreWide = 0.46
  Ridges = 7.0
  Flange = BoreWide * 1.06
  BoreRows = 132

  Grooves = [
    Groove(turn: 0, deep: 1), Groove(turn: 0.13, deep: 0.9), Groove(turn: 0.24, deep: 0.52),
    Groove(turn: 0.32, deep: 0.13), Groove(turn: 0.36, deep: 0.02, worn: 0.5),
    Groove(turn: 0.385, worn: 1), Groove(turn: 0.41, worn: 0.1), Groove(turn: 0.6),
    Groove(turn: 0.775, worn: 0.1), Groove(turn: 0.8, worn: 1),
    Groove(turn: 0.825, deep: 0.05, worn: 0.5), Groove(turn: 0.855, deep: 0.5),
    Groove(turn: 0.9, deep: 0.93), Groove(turn: 1, deep: 1)]

  Cell = 3.0                   ## the shader moves each loose thing out of its own cell
  Loose = 2                    ## the first cell after the worm's
  Around = 80
  HeapRows = 22
  HeapWide = 0.94
  HeapBack = 1.18
  HeapHigh = 0.5
  Clods = 20
  Slabs = 10
  Crumbs = 9
  ClodSizes = [0.24, 0.16, 0.2, 0.13, 0.18]
  WormLine: array[5, V] = [[0.0, -0.14, 0.0], [0.01, 0.0, -0.01], [0.03, 0.1, 0.03],
    [-0.02, 0.19, -0.015], [0.0, 0.28, 0.02]]

# -----------------------------------------------------------------------------
# The bit

func onBore(blade: int; groove: Groove; along: float64): V =
  ## `along` goes from 0 at the collar to 1 at the tip.
  let twist = Ridges * along * (0.68 + 0.32 * along) / 2
  let turn = Tau * ((float64(blade) + groove.turn) / 2 - twist)
  let wide = BoreWide * pow(max(0, 1 - along), 0.86) * (1 - 0.05 * smooth(0.1, 0, along)) + 0.004
  let r = wide * (1 - groove.deep * 0.38 * smooth(1, 0.9, along))
  result = [sin(turn) * r, -along * BoreLong, cos(turn) * r]

proc bore*(m: var Mesh) =
  ## The screw, down from 0.
  let since = mark(m)
  let across = 2 * Grooves.len
  for r in 0..<BoreRows:
    let along = 1 - pow(1 - float64(r) / float64(BoreRows - 1), 1.12)
    for blade in 0..1:
      for groove in Grooves:
        let p = onBore(blade, groove, along)
        let way = unit(onBore(blade, groove, within(along + 0.004)) -
          onBore(blade, groove, within(along - 0.004)))
        let outwards = unit([p[0], 0.0, p[2]])
        let ridge = BoreLong / (Ridges * (0.68 + 0.64 * along))
        m.add Corner(p: p, n: outwards, h: groove.turn * ridge,
          climb: unit(cross(way, outwards)), u: along, v: groove.turn,
          edge: groove.worn * smooth(1, 0.94, along), open: 1 - 0.62 * groove.deep)
  m.join since.corners, across, BoreRows, wrap = true, flip = true
  m.relax since
  # Where one blade ends the other begins at the same place.
  for r in 0..<BoreRows:
    let row = since.corners + r * across
    for (a, b) in [(Grooves.len - 1, Grooves.len), (across - 1, 0)]:
      let n = unit(m.corners[row + a].n + m.corners[row + b].n)
      m.corners[row + a].n = n
      m.corners[row + b].n = n

proc chuck*(m: var Mesh; n: int) =
  ## The turned collar that holds the bore.
  let r = BoreWide
  lathe m, @[[r * 0.75, -Collar - 0.03], [r * 1.025, -Collar - 0.026], [Flange, -Collar],
    [Flange, 0.052 - Collar], [r * 0.88, 0.068 - Collar], [r * 0.87, 0.112 - Collar],
    [r * 0.92, 0.124 - Collar], [r * 0.92, 0.174 - Collar], [0.29, 0.214 - Collar],
    [0.25, 0.25 - Collar], [0.2, 0.31 - Collar]], n, round = 0.01

proc bolts*(m: var Mesh; n: int) =
  ## Round the collar.
  for i in 0..<8:
    let turn = (float64(i) + 0.5) / 8 * Tau
    let way: V = [sin(turn), 0.0, cos(turn)]
    bolt m, way * Flange + [0.0, 0.026 - Collar, 0.0], way, 0.039, hex = true, n = n

proc digbyBit*(): Shape =
  var m = newMesh(BoreLook)
  m.placed frame([0.0, -Collar, 0.0]): bore m
  m.look = CollarLook
  chuck m, 76
  m.look = BoltLook
  bolts m, 14
  m.look = ShaftLook
  lathe m, @[[0.13, 0.0], [0.13, 0.2], [0.11, 0.22], [0.001, 0.22]], 48, round = 0.015
  var ahead = newMesh()
  ahead.append m, turnX(-PI / 2).moved([0.0, 0.0, -0.85])
  result = ahead.shape

# -----------------------------------------------------------------------------
# The mound

proc heap(m: var Mesh) =
  let since = mark(m)
  for r in 0..<HeapRows:
    let away = min(1, float64(r) / float64(HeapRows - 3))
    let skirt = float64(max(0, r - HeapRows + 3)) / 2    # the last two rows go into the ground
    for i in 0..<Around:
      let turn = float64(i) / float64(Around) * Tau
      let (s, c) = (sin(turn), cos(turn))
      let wide = (away - 0.045 * skirt * skirt) *
        (1 + (0.05 * sin(turn * 5 + 1) + 0.035 * sin(turn * 9)) * away)
      let x = s * wide * HeapWide
      let z = c * wide * (if c > 0: HeapWide else: HeapBack)
      let bumps = 0.17 * (noise(x * 3.6 + 9, 0.5, z * 3.6 + 9) - 0.5) +
        0.07 * (noise(x * 8 + 3, 0.5, z * 8) - 0.5)
      let y = HeapHigh * pow(1 - away * away, 2) + bumps * smooth(1, 0.75, away) + 0.045 -
        0.045 * skirt
      m.add Corner(p: [x, y, z], n: Up, h: away, climb: [s, 0.0, c], open: 1 - 0.4 * pow(away, 4))
  m.join since.corners, Around, HeapRows, wrap = true, flip = true
  m.relax since

proc wormWide(t: float64; k: Kept): float64 = 0.036 - 0.004 * t

func clod(seed: int; size: float64; count: int): seq[Side] =
  var chance = dice(seed)
  result = @[]
  for way in spread(count):
    var off = default(V)
    for k in 0..<3: off[k] = 0.6 * (chance.roll() - 0.5)
    result.add side(unit(way + off), size * mix(0.72, 1, chance.roll()))

func cell(i: int): Frame = frame([Cell * float64(i), 0.0, 0.0])

proc digbyMound*(): Shape =
  var m = newMesh(HeapLook)
  heap m
  m.look = WormLook
  var line: seq[V] = @[]
  for p in WormLine: line.add p + cell(1).at
  tube m, line, curve(wormWide), n = 14, steps = 22
  for i in 0..<Clods:
    m.look = look(if i mod 3 == 1: Loam else: Soil, FirstClod + i)
    stone m, clod(i + 3, ClodSizes[i mod 5], 14), 0.032, on = cell(Loose + i)
  var chance = dice(5)
  for i in 0..<Slabs:
    m.look = look(Slab, FirstSlab + i)
    let wide = mix(0.17, 0.27, chance.roll())
    let deep = mix(0.13, 0.2, chance.roll())
    stone m, boulder([wide, 0.045, deep], i * 3 + 2, 5, 0.12), 0.016, on = cell(Loose + Clods + i)
  for i in 0..<Crumbs:
    m.look = look(if i mod 3 == 0: Slab else: Soil, FirstCrumb + i)
    stone m, clod(i + 40, 0.062 + 0.03 * chance.roll(), 7), 0.012, 1,
      on = cell(Loose + Clods + Slabs + i)
  result = m.shape
