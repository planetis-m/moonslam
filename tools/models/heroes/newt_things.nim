## What Newt drops, throws and tears out of the ground: the great apple, the small
## ones, the little planet and a slab of the arena's floor.

import ".."/[clay, forms, outlines]

type
  Paint {.pure.} = enum
    Gold, Bark, Leaf, World, Team

  Apple = object
    ## An apple with a radius of about 1; `size` makes it as big as it is.
    size: float64
    piece: int
    around, rows: int          ## of its skin
    stalk: array[4, V]
    stalkWide, leafWide: float64
    fine: float64              ## fewer corners for stalk and leaves below 1
    leaves: array[2, array[4, V]]

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  StalkLook = look(Bark, 3)
  GlobeLook = look(World, 4)
  RingLook = look(Team, 5)
  MoonLook = look(Gold, 6)
  FirstLeaf = 7                ## each leaf is a part of its own

  Great = Apple(size: 1.2, piece: 1, around: 120, rows: 72,
    stalk: [[0.0, 0.5, 0.0], [0.01, 0.72, 0.0], [0.05, 0.92, 0.01], [0.13, 1.06, 0.02]],
    stalkWide: 0.062, leafWide: 0.23, fine: 1.0,
    leaves: [
      [[0.03, 0.8, 0.0], [0.3, 1.13, -0.08], [0.72, 1.1, -0.2], [1.05, 0.7, -0.24]],
      [[0.03, 0.76, 0.01], [-0.14, 1.08, 0.18], [-0.36, 1.08, 0.42], [-0.56, 0.86, 0.66]]])
  Small = Apple(size: 0.45, piece: 2, around: 72, rows: 44,
    stalk: [[0.0, 0.5, 0.0], [0.0, 0.85, 0.0], [0.04, 1.15, 0.01], [0.13, 1.42, 0.02]],
    stalkWide: 0.075, leafWide: 0.26, fine: 0.8,
    leaves: [
      [[0.02, 0.95, 0.0], [0.34, 1.1, -0.05], [0.66, 1.46, -0.1], [0.72, 1.98, -0.1]],
      [[0.02, 0.9, 0.0], [-0.32, 1.02, 0.08], [-0.6, 1.3, 0.14], [-0.7, 1.74, 0.16]]])

  AppleOutline: array[12, V] = [
    ## Half an apple from the dent below to the one above.
    [0.0, -0.72, 0.0], [0.14, -0.78, 0.0], [0.33, -0.92, 0.0], [0.57, -0.85, 0.0],
    [0.83, -0.5, 0.0], [0.985, 0.04, 0.0], [0.965, 0.48, 0.0], [0.78, 0.84, 0.0],
    [0.53, 0.96, 0.0], [0.29, 0.88, 0.0], [0.12, 0.64, 0.0], [0.0, 0.52, 0.0]]
  OutlineSteps = 120

  SlabTop = 0.16               ## above the slab's middle

# -----------------------------------------------------------------------------
# Apples

func onApple(outline: seq[V]; turn, share: float64): V =
  ## Five bumps below and above, as an apple has.
  let i = min(OutlineSteps - 1, int(floor(share * float64(OutlineSteps))))
  let along = share * float64(OutlineSteps) - float64(i)
  let p = outline[i] * (1 - along) + outline[i + 1] * along
  let bumps = cos(turn * 5)
  let low = smooth(-0.25, -0.85, p[1]) * smooth(0.08, 0.35, p[0])
  let high = smooth(0.25, 0.9, p[1]) * smooth(0.12, 0.45, p[0])
  let r = p[0] * (1 + 0.035 * bumps * low + 0.03 * bumps * high +
    0.02 * cos(turn + 0.7) * smooth(0.3, 0.9, p[0]))
  result = [r * sin(turn), p[1] - 0.055 * bumps * low + 0.04 * bumps * high, r * cos(turn)]

proc stalkWidth(t: float64; k: Kept): float64 = k.numbers[0] * mix(0.8, 1.35, smooth(0.45, 1, t))

proc appleSkin(m: var Mesh; a: Apple) =
  let tiny = 0.004
  let first = m.corners.len
  let outline = spline(@AppleOutline, OutlineSteps)
  var far = 0.0
  for r in 0..<a.rows:
    let share = float64(r) / float64(a.rows - 1)
    if r > 0:
      far += size(onApple(outline, 0, share) -
        onApple(outline, 0, float64(r - 1) / float64(a.rows - 1))) * a.size
    for i in 0..a.around:
      let turn = float64(i) / float64(a.around) * Tau
      let p = onApple(outline, turn, share)
      let climb = onApple(outline, turn, min(1, share + tiny)) -
        onApple(outline, turn, max(0, share - tiny))
      let n = if r == 0: -Up
        elif r == a.rows - 1: Up
        else: unit(cross(onApple(outline, turn + 0.01, share) -
          onApple(outline, turn - 0.01, share), climb))
      let outside = size(p[0], p[2]) * 1.6 + (if p[1] < 0.4: 1.0 else: 0.0)
      m.add Corner(p: p * a.size, n: n, h: far, climb: unit(climb), u: turn, v: far,
        open: mix(0.45, 1, smooth(0.62, 0.95, outside)))
  m.join first, a.around + 1, a.rows

proc apple(a: Apple): Shape =
  var m = newMesh(look(Gold, a.piece))
  m.appleSkin a
  m.look = StalkLook
  var stalk: seq[V] = @[]
  for p in a.stalk: stalk.add p * a.size
  tube m, stalk, curve(stalkWidth, @[a.stalkWide * a.size]), nearest(16 * a.fine),
    nearest(18 * a.fine)
  for i in 0..<a.leaves.len:
    let l = a.leaves[i]
    m.look = look(Leaf, FirstLeaf + i)
    lock m, bezier(l[0] * a.size, l[1] * a.size, l[2] * a.size, l[3] * a.size), a.leafWide * a.size,
      Up, leafLike(), thick = 0.12, fold = 0.3, slant = 0.7, nu = nearest(12 * a.fine),
      nv = nearest(26 * a.fine), root = 0.7
  result = m.shape

proc newtApple*(): Shape = apple(Great)

proc newtFall*(): Shape = apple(Small)

# -----------------------------------------------------------------------------
# The planet and the slab

proc newtPellet*(): Shape =
  var m = newMesh(GlobeLook)
  ball m, [0.0, 0.0, 0.0], [0.265, 0.25, 0.265], 60
  m.look = RingLook
  band m, ovalTrack(0.425), 0.08, 0.016, 96, 12, 0.45
  m.look = MoonLook
  ball m, [0.44, 0.2, 0.3], 0.062, 28
  result = m.shape

proc newtSlab*(): Shape =
  ## The paving is on top, the rest is broken out of the ground.
  var sides = @[side(Up, SlabTop), side(unit([0.12, -1.0, 0.08]), 0.17)]
  var chance = dice(23)
  for i in 0..<7:
    let turn = (float64(i) + 0.6 * chance.roll()) / 7 * Tau
    let way = unit([cos(turn), mix(-0.42, -0.12, chance.roll()), sin(turn)])
    sides.add side(way, mix(0.62, 0.86, chance.roll()))
  chance = dice(7)
  for i in 0..<4:
    let turn = (float64(i) + 0.7 * chance.roll()) / 4 * Tau
    let way = unit([cos(turn) * 0.7, -1.0, sin(turn) * 0.7])
    sides.add side(way, mix(0.38, 0.52, chance.roll()))
  var looks = @[ink(0, 1)]
  for i in 1..<sides.len: looks.add ink(1, 2 + i)
  var m = newMesh()
  stone m, sides, 0.022, 2, looks = looks
  result = m.shape
