## Newt's body: a salamander with feathery gills and glasses, a coat with tails, and
## a pack that an apple tree grows out of. A pebble, a cup and an apple core float
## around.

import ../../../rig/heroes/newt_figure
import ".."/[clay, forms, outlines]

type
  Paint {.pure.} = enum
    Skin, Mustard, Wool, Leaf, Leather, Bark, Brass, Gill, Paper, Glass, Dark, Apple, Stone, Team

  Feather = object
    path: array[4, V]
    wide: float64

  Pen = object
    along, long, r: float64    ## where in the pocket, and how far it looks out
    paint: Paint

  Lapel = object
    coat: Solid
    s: float64

  CoatTail = object
    line: seq[V]
    s: float64

  Fin = object
    line, wide: seq[V]         ## of the tail it stands on

  Flap = object
    line: seq[V]

  PackStrap = object
    coat: Solid
    line: seq[V]
    s: float64

  Pocket = object
    coat: Solid

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  FaceLook = look(Skin, 1)
  NeckLook = look(Skin, 2)
  BellyLook = look(Mustard, 3)
  HandLook = look(Skin, 4)
  FootLook = look(Skin, 5)
  TailLook = look(Skin, 6)
  FinLook = look(Gill, 7)
  GillLook = look(Gill, 8)
  CoatLook = look(Wool, 10)
  SleeveLook = look(Wool, 11)
  CuffLook = look(Team, 12)
  LapelLook = look(Team, 13)
  CoatTailLook = look(Team, 14)
  ButtonLook = look(Leather, 15)
  PenPiece = 16
  LipLook = look(Leather, 17)
  EarthLook = look(Bark, 18)
  PocketLook = look(Wool, 19)
  PackLook = look(Leather, 20)
  FlapLook = look(Leather, 21)
  StrapLook = look(Leather, 22)
  ClaspLook = look(Brass, 23)
  PaperLook = look(Paper, 24)
  ScopeLook = look(Brass, 25)
  BobLook = look(Brass, 26)
  BarkLook = look(Bark, 27)
  RootLook = look(Bark, 28)
  BushLook = look(Leaf, 29)
  AppleLook = look(Apple, 30)
  BittenLook = look(Apple, 31)
  StemLook = look(Bark, 32)
  RimLook = look(Brass, 33)
  GlassLooks = [look(Glass, 34), look(Glass, 35)]
  PencilLook = look(Mustard, 36)
  PebbleLook = look(Stone, 37)
  CupLook = look(Paper, 38)
  TeaLook = look(Leather, 39)
  CoreLook = look(Apple, 40)
  FirstLeaf = 100              ## each leaf is a part of its own
  FirstFruitLeaf = FirstLeaf + 140
  FirstTopLeaf = FirstLeaf + 150

  Sides = [1.0, -1.0]
  Elbow = -0.26                ## down from the shoulder
  Wrist = Elbow - 0.235
  LegWide = 0.18
  LineSteps = 60

  TailLine: array[7, V] = [[0.0, 0.47, -0.1], [-0.03, 0.37, -0.38], [-0.15, 0.29, -0.66],
    [-0.22, 0.27, -0.96], [-0.06, 0.32, -1.25], [0.17, 0.42, -1.5], [0.24, 0.6, -1.71]]
  TailWide: array[7, V] = [[0.18, 0.0, 0.0], [0.172, 0.0, 0.0], [0.155, 0.0, 0.0],
    [0.131, 0.0, 0.0], [0.101, 0.0, 0.0], [0.067, 0.0, 0.0], [0.028, 0.0, 0.0]]
  TailLimbs = 24
  FinStart = 0.17              ## of the tail
  FinStop = 0.985

  Gills = [
    Feather(path: [[0.35, 1.34, 0.09], [0.47, 1.52, 0.12], [0.61, 1.7, 0.05],
      [0.79, 1.83, -0.11]], wide: 0.112),
    Feather(path: [[0.41, 1.25, 0.09], [0.63, 1.31, 0.14], [0.85, 1.44, 0.07],
      [1.06, 1.49, -0.1]], wide: 0.122),
    Feather(path: [[0.4, 1.15, 0.1], [0.59, 1.13, 0.15], [0.77, 1.16, 0.1],
      [0.95, 1.08, -0.01]], wide: 0.102)]

  LensWide = 0.18
  PencilTip: V = [-0.415, 1.5, 0.34]
  PencilEnd: V = [-0.475, 1.8, -0.07]

  FlapLine: array[6, V] = [[0.0, 1.115, -0.5], [0.0, 1.15, -0.585], [0.0, 1.065, -0.652],
    [0.0, 0.94, -0.672], [0.0, 0.81, -0.672], [0.0, 0.71, -0.645]]
  StrapLine: array[9, V] = [[0.165, 1.02, -0.26], [0.18, 1.09, -0.08], [0.2, 1.05, 0.12],
    [0.225, 0.95, 0.25], [0.245, 0.83, 0.28], [0.28, 0.725, 0.22], [0.325, 0.665, 0.05],
    [0.31, 0.665, -0.14], [0.21, 0.71, -0.27]]
  Rolls: array[3, array[2, V]] = [    ## where each paper stands and which way it leans
    [[0.12, 1.05, -0.4], [0.46, 1.0, 0.12]],
    [[0.12, 1.04, -0.5], [0.36, 1.0, -0.44]],
    [[-0.03, 1.04, -0.53], [-0.1, 1.0, -0.6]]]
  Pens = [
    Pen(along: 0.22, long: 0.034, r: 0.0125, paint: Brass),
    Pen(along: 0.5, long: 0.062, r: 0.0145, paint: Paper),
    Pen(along: 0.76, long: 0.046, r: 0.0125, paint: Leather)]

  Trunk: array[5, V] = [[0.0, 1.04, -0.45], [0.0, 1.16, -0.46], [-0.1, 1.36, -0.57],
    [0.03, 1.6, -0.77], [0.04, 1.98, -0.86]]
  TrunkWide = [0.115, 0.088, 0.07, 0.06, 0.05]
  Roots: array[2, array[6, V]] = [
    [[0.06, 1.14, -0.46], [0.15, 1.185, -0.49], [0.232, 1.13, -0.53], [0.27, 0.99, -0.55],
      [0.245, 0.87, -0.6], [0.268, 0.74, -0.57]],
    [[-0.06, 1.14, -0.44], [-0.16, 1.185, -0.45], [-0.25, 1.12, -0.47], [-0.29, 0.98, -0.5],
      [-0.262, 0.86, -0.58], [-0.29, 0.75, -0.53]]]
  RootFree = 9                 ## so many of its places lie on the earth, not on the pack
  Crown: V = [0.04, 2.1, -0.86]
  Tufts: array[5, (V, float64)] = [([0.0, 0.11, 0.0], 0.335), ([0.23, -0.04, 0.04], 0.24),
    ([-0.24, -0.05, -0.02], 0.24), ([0.01, -0.06, -0.23], 0.23), ([-0.02, -0.07, 0.22], 0.225)]
  Leaves = 96

  Apples = [AppleA0, AppleB0, AppleC0, AppleD0, AppleE0, AppleG0]
  Bitten = 3
  Topmost = 5
  AppleWide = 0.165
  AppleOutline: array[11, Spot] = [[0.002, -0.8], [0.13, -0.88], [0.34, -0.94], [0.64, -0.7],
    [0.9, -0.2], [1.0, 0.26], [0.95, 0.62], [0.74, 0.9], [0.46, 0.95], [0.2, 0.78], [0.002, 0.5]]

# -----------------------------------------------------------------------------
# Lines, and what lies on a skin

proc lineOf(points: openArray[V]): seq[V] =
  var all: seq[V] = @[]
  for p in points: all.add p
  result = spline(all, LineSteps)

func on(line: seq[V]; share: float64): V =
  let along = within(share * float64(LineSteps), 0, float64(LineSteps) - 0.001)
  let i = int(floor(along))
  result = line[i] * (1 - (along - float64(i))) + line[i + 1] * (along - float64(i))

func wayOf(line: seq[V]; share, step: float64): V =
  unit(line.on(share + step) - line.on(share - step))

func mirrored(p: V; s: float64): V = [p[0] * s, p[1], p[2]]

proc onto(s: Solid; p: V; away = 0.0): (V, V) =
  ## The place on the skin near `p`, lifted by `away`, and the normal there.
  let d = 0.004
  var at = p
  var n = Up
  for turn in 0..<5:
    let (x, y, z) = (at[0], at[1], at[2])
    let far = s.at(at)
    n = unit([s.at([x + d, y, z]) - s.at([x - d, y, z]), s.at([x, y + d, z]) - s.at([x, y - d, z]),
      s.at([x, y, z + d]) - s.at([x, y, z - d])])
    at = at - n * far
  result = (at + n * away, n)

proc thin(m: var Mesh; since: Mark; by: float64; share: Curve) =
  ## Cloth gets thinner by `share` for each `v`.
  for i in since.corners..<m.corners.len:
    let less = by * share.at(m.corners[i].v)
    m.corners[i].p = m.corners[i].p - m.corners[i].n * less

template heldBy(m: var Mesh; bone: int; body: untyped) =
  let since = mark(m)
  body
  m.regrip since, grip(bone)

# -----------------------------------------------------------------------------
# The head

proc head(c: var Clay) =
  c.part FaceLook, towards([0.15, 1.0, 0.35]), pen = 0.62
  c.egg Head, [0.0, 1.285, 0.19], [0.5, 0.235, 0.4]
  c.egg Head, [0.0, 1.185, 0.43], [0.445, 0.15, 0.3], k = 0.14
  c.egg Head, [0.0, 1.1, 0.34], [0.35, 0.1, 0.31], k = 0.1
  for s in Sides:
    c.ball Head, [0.235 * s, 1.5, 0.27], 0.19, k = 0.1
    c.ball Head, [0.455 * s, 1.225, 0.13], 0.1, k = 0.08
  c.part NeckLook
  c.limb Neck, [0.0, 0.95, 0.02], [0.0, 1.12, 0.14], 0.19, 0.17

proc gillWidth(t: float64; k: Kept): float64 =
  (0.36 + 0.64 * smooth(0, 0.42, t)) * sqrt(max(0, 1 - pow(t, 4))) *
    (1 - 0.14 * pow(abs(cos(t * PI * 4)), 3))

proc gills(c: var Clay) =
  c.part GillLook
  var m = newMesh()
  for (s, root) in [(1.0, GillL0), (-1.0, GillR0)]:
    let hang = hang(@[c.at(Head), c.at(root), c.at(root + 1)], @[(0.05, 0.3), (0.35, 0.6)])
    for g in Gills:
      lock m, bezier(mirrored(g.path[0], s), mirrored(g.path[1], s), mirrored(g.path[2], s),
        mirrored(g.path[3], s)), g.wide, [0.0, 0.8, 0.6], curve(gillWidth), thick = 0.44, nu = 12,
        nv = 34, root = 0.7, slant = 0.6, hang = hang
  c.exact m

func lens(s: float64): Frame =
  ## Its y axis looks ahead.
  let (back, aside) = (radians(30), radians(9))
  standing([0.222 * s, 1.425, 0.605],
    [sin(aside) * cos(back) * s, sin(back), cos(aside) * cos(back)])

proc glasses(c: var Clay) =
  let bone = c.at(Glasses)
  c.part RimLook
  var rims = newMesh()
  rims.heldBy bone:
    for s in Sides:
      let eye = lens(s)
      band rims, ovalTrack(LensWide), 0.021, 0.026, 72, 14, on = eye
      let hinge = eye * [(LensWide + 0.012) * s, 0.0, -0.045]
      tube rims, @[hinge, hinge + [0.055 * s, 0.01, -0.06], [0.515 * s, 1.43, 0.29],
        [0.53 * s, 1.385, 0.08], [0.475 * s, 1.31, -0.03]], 0.0135, 10, 28
    let left = lens(1) * [-LensWide, 0.0, -0.03]
    let right = lens(-1) * [LensWide, 0.0, -0.03]
    tube rims, @[left, [0.0, left[1] + 0.035, left[2] + 0.02], right], 0.018, 12, 14
  c.exact rims
  for side in 0..1:
    c.part GlassLooks[side]
    let eye = lens(Sides[side])
    var glass = newMesh()
    glass.heldBy bone:
      let since = mark(glass)
      for r in 0..<8:
        let away = float64(r) / 7
        for i in 0..56:
          let turn = float64(i) / 56 * Tau
          let (x, y) = (sin(turn) * away, cos(turn) * away)
          let p = eye * [x * LensWide, 0.018 * (1 - away * away), y * LensWide]
          glass.add Corner(p: p, n: Up, h: p[1], u: x, v: -y)
      glass.join since.corners, 57, 8, flip = true
      glass.relax since
    c.exact glass

proc pencil(c: var Clay) =
  c.part PencilLook
  c.fit Head:
    tube m, @[PencilEnd, PencilTip], 0.029, 6, ends = flatEnds(0.003)
    lathe m, @[[0.029, 0.0], [0.004, 0.085], [0.001, 0.09]], 16, round = 0.001,
      on = standing(PencilTip, unit(PencilTip - PencilEnd))

# -----------------------------------------------------------------------------
# The coat

func openingAt(y: float64): float64 =
  ## Half as wide as the coat stands open there.
  mix(0.226, 0.088, smooth(0.56, 0.85, y)) + 0.075 * smooth(0.86, 1.02, y)

proc opening(p: V; k: Kept): float64 = max(abs(p[0]) - openingAt(p[1]), -p[2]) * 0.9

proc coatFolds(p: V; k: Kept): float64 =
  0.007 * sin(arctan2(p[0], p[2]) * 9 + 1) * smooth(0.62, 0.4, p[1])

proc coat(c: var Clay): Solid =
  ## What it is like before it is cut open.
  c.part BellyLook, rings([0.0, 0.66, 0.5])
  c.egg Waist, [0.0, 0.625, 0.045], [0.265, 0.25, 0.268]
  c.egg Chest, [0.0, 0.87, 0.015], [0.24, 0.19, 0.238], k = 0.12
  c.part CoatLook, staves([0.0, 0.0, 0.0], Up, 0.3), field(coatFolds), pen = 0.62
  c.egg Chest, [0.0, 0.86, -0.01], [0.33, 0.21, 0.268]
  c.egg Waist, [0.0, 0.66, 0.0], [0.322, 0.2, 0.28], k = 0.12
  c.can Hips, [0.0, 0.46, -0.005], 0.115, 0.375, 0.305, 0.03, k = 0.08, oval = 0.92
  c.ring Chest, [0.0, 1.0, -0.01], 0.175, 0.055, k = 0.04
  for (thigh, s) in [(ThighL, 1.0), (ThighR, -1.0)]:
    c.egg thigh, [0.2 * s, 0.42, 0.05], [0.15, 0.08, 0.2], k = 0.08
  result = c.skin
  c.add Waist, ownPiece(field(opening), [-0.3, 0.2, 0.0], [0.3, 1.1, 0.5]), k = 0.03, melt = Cuts
  c.slab Hips, [0.0, 0.2, 0.0], [0.6, 0.145, 0.6], 0.01, k = 0.02, melt = Cuts

func lapelShare(v: float64): float64 = 1 - pow(1 - v, 1.8)

proc spot(l: Lapel; u, v: float64): V =
  let down = lapelShare(v)
  let y = 1.045 - 0.375 * down
  let wide = 0.135 * smooth(-0.35, 0.3, down) * sqrt(max(0, 1 - pow(down, 3))) + 0.003
  let x = openingAt(y) - 0.012 + wide * u
  result = l.coat.onto([l.s * x, y + 0.03 * u * smooth(0.45, 0.2, down), 0.3], 0.018)[0]

proc lapelThins(v: float64; k: Kept): float64 = 0.85 * smooth(0.75, 1, lapelShare(v))

proc lapels(c: var Clay; whole: Solid; cloth: int) =
  c.part LapelLook, towards([0.3, 1.0, 0.0]), pen = 0.55
  c.fit Chest, cloth:
    for s in Sides:
      let since = mark(m)
      cloth m, Lapel(coat: whole, s: s), 9, 34, 0.024
      m.thin since, 0.012, curve(lapelThins)

func coatTailShare(v: float64): float64 =
  ## Closer rows towards the tip.
  func bow(t: float64): float64 = sin(mix(0.35, 1.45, t))
  (bow(v) - bow(0)) / (bow(1) - bow(0))

func coatTailWidth(t: float64): float64 =
  (0.115 + 0.1 * smooth(0, 0.5, t)) * (1 - pow(max(0, t - 0.42) / 0.58, 1.9)) + 0.003

proc spot(t: CoatTail; u, v: float64): V =
  let s = t.s
  let down = coatTailShare(v)
  let way = t.line.wayOf(down, 0.02)
  let slant = 0.42 * down + 0.4 * (1 - smooth(0, 0.3, down))
  let across = unit(square(unit([1.0, -0.32 * s, s * slant]), way))
  let back = cross(across, way)
  let x = u * 2 - 1
  let wide = coatTailWidth(down)
  let loose = smooth(0, 0.35, down)
  let aside = x * min(1, wide / 0.16)
  let wave = 0.032 * sin(down * 7.5 + aside * 1.6 * s + 0.6 * s) * loose -
    0.045 * aside * aside * loose
  result = t.line.on(down) + across * (x * wide + 0.13 * s * pow(smooth(0.4, 1, down), 1.4)) +
    back * ((if back[1] > 0: 1.0 else: -1.0) * wave)

proc coatTailThins(v: float64; k: Kept): float64 = 0.85 * smooth(0.6, 1, coatTailShare(v))

func coatTailGrip(hips, first: int; down: float64): Grip =
  let along = within(down * 3.4 - 0.45, 0, 2.999)
  let link = int(floor(along))
  let next = smooth(0.15, 0.85, along - float64(link))
  let top = 1 - smooth(0, 0.14, down)
  result = if link >= 2: grip([hips, first + 2], [top, 1 - top])
    else: grip([hips, first + link, first + link + 1],
      [top, (1 - top) * (1 - next), (1 - top) * next])

proc coatTails(c: var Clay) =
  c.part CoatTailLook, pen = 0.62
  var m = newMesh()
  for (s, root) in [(1.0, CoatL0), (-1.0, CoatR0)]:
    let line = lineOf([[0.12 * s, 0.68, -0.222], c.where(root), c.where(root + 1),
      c.where(root + 2), [0.485 * s, 0.46, -0.88]])
    let since = mark(m)
    cloth m, CoatTail(line: line, s: s), 15, 40, 0.026, corners = true, inside = 0.9
    m.thin since, 0.013, curve(coatTailThins)
    for i in since.corners..<m.corners.len:
      let down = coatTailShare(m.corners[i].v)
      m.corners[i].grip = coatTailGrip(c.at(Hips), c.at(root), down)
      m.corners[i].u = (m.corners[i].u * 2 - 1) * coatTailWidth(down)
      m.corners[i].v = down
  c.exact m

proc pocketAt(coat: Solid; u, v, away: float64): V =
  let turn = 1.13 - (u - 0.5) * 0.44 * (1 - 0.5 * pow(max(0, v - 0.6) / 0.4, 3))
  result = coat.onto([sin(turn) * 0.36, mix(0.56, 0.418, v), cos(turn) * 0.36], away)[0]

proc spot(p: Pocket; u, v: float64): V =
  p.coat.pocketAt(u, v, 0.014 + 0.036 * pow(sin(u * PI), 0.6) * pow(1 - v, 1.4))

proc pocket(c: var Clay; coat: Solid; cloth: int) =
  c.part PocketLook, pen = 0.55
  c.fit Waist, cloth:
    cloth m, Pocket(coat: coat), 14, 16, 0.016, square = true, corners = true
  for i in 0..<Pens.len:
    let pen = Pens[i]
    c.part look(pen.paint, PenPiece)
    c.fit Waist, cloth:
      let low = coat.pocketAt(pen.along, 0.2, 0.004)
      let high = coat.pocketAt(pen.along, 0, 0.018)
      let lean = float64(i - 1)
      let way = unit(high - low + [0.01 * lean, 0.0, -0.006 * lean])
      tube m, @[low, high, high + way * pen.long], pen.r, 12, 6
  c.part ButtonLook
  c.fit Waist, cloth:
    for y in [0.53, 0.436]:
      let (at, n) = coat.onto([-openingAt(y) - 0.055, y, 0.3], 0.001)
      lathe m, @[[0.025, -0.006], [0.026, 0.005], [0.021, 0.01], [0.014, 0.007], [0.001, 0.007]],
        24, round = 0.002, on = standing(at, n)

# -----------------------------------------------------------------------------
# Arms, legs and the tail

proc sleeveFolds(p: V; k: Kept): float64 =
  let y = p[1]
  result = 0.012 * (1 - abs(sin(-y / 0.115 * PI + 0.6 + p[0] * 5))) * smooth(-0.1, -0.2, y) *
    smooth(Wrist - 0.02, Wrist + 0.06, y)

proc arm(c: var Clay; upper: Bone) =
  ## From the bone of the upper arm the others count on.
  let (shoulder, fore, hand) = (upper + -1, upper + 1, upper + 2)
  let (mitt, thumb) = (upper + 3, upper + 4)
  let (thick, slim, thin) = (0.035 * 1.12, 0.028 * 1.12, 0.026 * 1.12)
  c.framed c.hang(upper, fore):
    c.part SleeveLook, towards([0.0, -1.0, 0.0]), field(sleeveFolds), pen = 0.62
    c.ball shoulder, [-0.045, 0.0, 0.0], 0.132, k = 0.05
    c.limb upper, [0.0, 0.0, 0.0], [0.0, Elbow, 0.0], 0.112, 0.116
    c.limb fore, [0.0, Elbow, 0.0], [0.0, Wrist + 0.04, 0.0], 0.116, 0.142, k = 0.05
    c.slab fore, [0.0, Wrist - 0.27, 0.0], [0.3, 0.25, 0.3], 0.005, k = 0.01, melt = Cuts
    c.part CuffLook, pen = 0.55
    c.fit fore:
      band m, ovalTrack(0.134), 0.035, 0.06, 48, 14, 0.8, on = frame([0.0, Wrist - 0.002, 0.0])
    c.part HandLook, towards(Up), pen = 0.5, res = Fine * 0.68
    c.limb hand, [0.0, Wrist + 0.02, 0.0], [0.0, Wrist - 0.09, 0.0], 0.064, 0.07
    c.egg hand, [-0.008, Wrist - 0.135, 0.0], [0.064, 0.095, 0.102], k = 0.04
    for f in [1.0, 0.0, -1.0]:
      let y = Wrist - (if f == 0: 0.026 else: 0.0)
      let knuckle: V = [-0.01, y - 0.3, f * 0.106]
      c.limb mitt, [-0.004, Wrist - 0.18, f * 0.064], knuckle, thick, slim, k = 0.025
      c.limb mitt, knuckle, [-0.04, y - 0.385, f * 0.126], slim, thin, k = 0.01
      c.ball mitt, [-0.044, y - 0.402, f * 0.13], 0.05, k = 0.016
    c.limb thumb, [-0.02, Wrist - 0.115, 0.075], [-0.05, Wrist - 0.19, 0.16], thick, slim, k = 0.03
    c.ball thumb, [-0.058, Wrist - 0.212, 0.18], 0.049, k = 0.016

proc leg(c: var Clay; thigh: Bone; s: float64) =
  let (shin, foot, toe) = (thigh + 1, thigh + 2, thigh + 3)
  let x = LegWide * s
  c.part FootLook, towards([0.0, 1.0, 0.3]), pen = 0.55, res = Fine * 0.85
  c.limb thigh, [0.14 * s, 0.46, 0.0], [x, 0.28, 0.03], 0.12, 0.095
  c.limb shin, [x, 0.28, 0.03], [x, 0.11, 0.02], 0.086, 0.07, k = 0.03
  c.ball foot, [x, 0.072, -0.03], 0.08, k = 0.05
  c.egg foot, [x + 0.012 * s, 0.055, 0.11], [0.105, 0.062, 0.15], k = 0.06
  for t in [-1.0, 0.0, 1.0]:
    let tip: V = [x + (0.028 + 0.115 * t) * s, 0.044, 0.335 - 0.04 * abs(t)]
    c.limb toe, [x + (0.012 + 0.06 * t) * s, 0.044, 0.19], tip, 0.045, 0.036, k = 0.03
    c.ball toe, [tip[0], 0.052, tip[2]], 0.06, k = 0.018
  c.slab foot, [x, -0.1, 0.1], [0.5, 0.1, 0.6], 0.004, k = 0.015, melt = Cuts

func finShare(v: float64): float64 = mix(FinStart, FinStop, v)

proc spot(f: Fin; u, v: float64): V =
  let along = finShare(v)
  let way = unit(f.line.on(min(1, along + 0.02)) - f.line.on(along - 0.02))
  let up = unit(square(Up, way))
  let r = f.wide.on(along)[0]
  let high = (0.045 + 0.105 * sin(PI * pow(along, 0.8))) *
    (0.8 + 0.2 * abs(sin(along * PI * 6.5))) * smooth(0.16, 0.28, along)
  result = f.line.on(along) + up * (r * 0.8 + u * (r * 0.2 + high) * (1 - smooth(0.86, 1, v)))

proc finThins(v: float64; k: Kept): float64 = 0.9 * smooth(0.55, 1, v)

proc tail(c: var Clay) =
  let (line, wide) = (lineOf(TailLine), lineOf(TailWide))
  c.part TailLook, alongLimb(@TailLine), pen = 0.62, res = Fine * 0.75
  for i in 0..<TailLimbs:
    let (a, b) = (float64(i) / float64(TailLimbs), float64(i + 1) / float64(TailLimbs))
    c.limb Tail0 + i div 4, line.on(a), line.on(b), wide.on(a)[0], wide.on(b)[0], k = 0.035
  c.part FinLook, pen = 0.5
  var m = newMesh()
  cloth m, Fin(line: line, wide: wide), 5, 66, 0.022, along = true, corners = true
  m.thin Mark(), 0.011, curve(finThins)
  for corner in mitems(m.corners):
    let along = finShare(corner.v) * 6
    let joint = int(within(float64(nearest(along)), 1, 5))
    let next = smooth(-0.2, 0.2, along - float64(joint))
    corner.grip = grip([c.at(Tail0 + (joint - 1)), c.at(Tail0 + joint)], [1 - next, next])
  c.exact m

# -----------------------------------------------------------------------------
# The pack

proc packFolds(p: V; k: Kept): float64 = 0.005 * sin(p[1] * 34 + p[0] * 9)

proc spot(f: Flap; u, v: float64): V =
  let down = sin(v * PI * 0.47) / sin(PI * 0.47)
  let x = (u * 2 - 1) * (0.175 + 0.022 * smooth(0, 0.6, down)) *
    pow(max(0, 1 - pow(max(0, down - 0.6) / 0.4, 3)), 0.5)
  let p = f.line.on(down)
  result = [x, p[1], p[2] + 1.25 * x * x]

proc spot(s: PackStrap; u, v: float64): V =
  let at = mirrored(s.line.on(v), s.s)
  let way = unit(mirrored(s.line.on(v + 0.05), s.s) - mirrored(s.line.on(v - 0.05), s.s))
  let across = unit(cross(way, s.coat.onto(at)[1]))
  result = s.coat.onto(at + across * ((u * 2 - 1) * 0.036), 0.027)[0]

proc pack(c: var Clay): (Solid, int) =
  ## Its skin and which part it is.
  c.part PackLook, towards([0.1, 1.0, 0.0]), field(packFolds), pen = 0.62
  c.egg Pack, [0.0, 0.84, -0.45], [0.285, 0.255, 0.19]
  c.slab Pack, [0.0, 0.95, -0.43], [0.225, 0.16, 0.14], 0.09, k = 0.09
  for s in Sides: c.egg Pack, [0.295 * s, 0.79, -0.41], [0.078, 0.115, 0.11], k = 0.018
  result = (c.skin, c.last)

proc packTrim(c: var Clay; whole: Solid; cloth, leather: int) =
  c.part LipLook, pen = 0.6
  c.fit Pack:
    band m, ovalTrack(0.208, 0.14), 0.03, 0.036, 52, 12,
      on = frame([0.0, 1.095, -0.435], [-5.0, 0, 0])
  c.part EarthLook
  c.fit Pack: ball m, [0.0, 1.075, -0.435], [0.195, 0.055, 0.128], 28
  c.part FlapLook, towards([1.0, 0.1, 0.0]), pen = 0.6
  c.fit Pack, leather: cloth m, Flap(line: lineOf(FlapLine)), 16, 30, 0.03
  c.part ClaspLook
  c.fit Pack:
    lathe m, @[[0.03, -0.01], [0.03, 0.008], [0.02, 0.017], [0.001, 0.02]], 24,
      on = standing([0.0, 0.752, -0.674], [0.0, -0.2, -1.0])
  c.part StrapLook, towards([1.0, 0.0, 0.0]), pen = 0.55
  c.fit Chest, cloth:
    for s in Sides:
      cloth m, PackStrap(coat: whole, line: lineOf(StrapLine), s: s), 6, 48, 0.024

proc luggage(c: var Clay) =
  c.part PaperLook
  c.fit Pack:
    let r = 0.056
    for roll in Rolls:
      lathe m, @[[r * 0.4, 0.0], [r, 0.01], [r, 0.44], [r * 0.8, 0.44], [r * 0.78, 0.35],
        [0.002, 0.35]], 24, round = 0.003, fine = 0.7, on = standing(roll[0], roll[1])
  c.part ScopeLook
  c.fit Pack:
    var outline: seq[Spot] = @[]
    for (r, y) in [(0.03, 0.0), (0.036, 0.02), (0.036, 0.2), (0.052, 0.205), (0.052, 0.225),
        (0.047, 0.23), (0.047, 0.38), (0.066, 0.385), (0.066, 0.41), (0.058, 0.415), (0.06, 0.53),
        (0.075, 0.54), (0.075, 0.575), (0.054, 0.575), (0.052, 0.55), (0.002, 0.55)]:
      outline.add [r * 1.12, y]
    lathe m, outline, 28, round = 0.004, fine = 0.6,
      on = standing([-0.13, 1.03, -0.42], [-0.62, 1.0, -0.1])
  c.part BobLook
  let at = c.where(Bob0)
  let (x, y, z) = (at[0], at[1], at[2])
  var m = newMesh()
  m.heldBy c.at(Pack):
    tube m, @[[0.19, 1.09, z], [0.25, 1.175, z], [0.35, 1.185, z], [x, 1.135, z],
      [x, y - 0.012, z]], 0.0135, 10, 22
  m.heldBy c.at(Bob0):
    tube m, @[[x, y + 0.008, z], [x, y - 0.19, z]], 0.0062, 8
    lathe m, @[[0.001, -0.355], [0.016, -0.325], [0.062, -0.275], [0.074, -0.235], [0.06, -0.195],
      [0.024, -0.172], [0.018, -0.155], [0.001, -0.15]], 28, fine = 0.8, on = frame(at)
  c.exact m

# -----------------------------------------------------------------------------
# The tree

proc barkFolds(p: V; k: Kept): float64 =
  0.006 * sin(arctan2(p[0], p[2] + 0.46 + 0.42 * smooth(1.16, 1.98, p[1])) * 7 + p[1] * 9)

proc rootWidth(t: float64; k: Kept): float64 = mix(0.042, 0.016, t)

proc trunk(c: var Clay; pack: Solid; leather: int) =
  c.part BarkLook, alongLimb(@Trunk), field(barkFolds)
  c.limb Pack, Trunk[0], Trunk[1], TrunkWide[0], TrunkWide[1]
  for i in 1..<Trunk.len - 1:
    c.limb Tree, Trunk[i], Trunk[i + 1], TrunkWide[i], TrunkWide[i + 1], k = 0.03
  c.limb Tree, [0.02, 1.57, -0.75], [0.25, 1.96, -0.81], 0.044, 0.03, k = 0.04
  c.limb Tree, [-0.06, 1.45, -0.65], [-0.21, 1.94, -0.88], 0.042, 0.028, k = 0.04
  c.limb Tree, [-0.075, 1.41, -0.6], [-0.24, 1.53, -0.62], 0.024, 0.014, k = 0.03
  c.part RootLook, towards(Up), pen = 0.5
  c.fit Pack, leather:
    for root in Roots:
      var line = spline(@root, 28)
      for i in RootFree..<line.len: line[i] = pack.onto(line[i], 0.016)[0]
      tube m, line, curve(rootWidth), 12, 28

proc bush(c: var Clay) =
  c.part BushLook, res = Fine * 1.5
  for (at, r) in Tufts: c.ball Tree, Crown + at, r, k = 0.08
  let skin = c.skin
  let hang = hang(@[c.at(Tree)])
  var chance = dice(11)
  var m = newMesh()
  let ways = spread(Leaves, -0.86)
  c.part look(Leaf, FirstLeaf)
  for i in 0..<ways.len:
    let n = ways[i]
    var away = 0.2
    for turn in 0..<14: away -= skin.at(Crown + n * away) * 0.9
    let aside = (chance.roll() - 0.5) * 1.5
    let long0 = size(n[0], n[2])
    let long = if long0 == 0: 1.0 else: long0
    let level: V = [n[0] / long, 0.0, n[2] / long]
    let down = if n[1] > -0.2: unit(square(level, n)) else: unit(square(-Up, n))
    let way = unit(down * cos(aside) + [-level[2], 0.0, level[0]] * sin(aside))
    let size = 0.255 * (0.85 + 0.4 * chance.roll())
    func at(n, way: V; high, far: float64): V = Crown + (n * high + way * far)
    m.look.piece = FirstLeaf + i
    lock m, bezier(at(n, way, away - 0.03, 0), at(n, way, away + 0.055, 0.22 * size),
      at(n, way, away + 0.075, 0.66 * size), at(n, way, away - 0.005, 1.06 * size)), size * 0.36,
      unit(n + unit(cross(way, n)) * ((chance.roll() - 0.5) * 1.3)), leafLike(), thick = 0.12,
      nu = 8, nv = 10, root = 0.5, pen = 0.4, slant = 0.7, fold = 0.22, hang = hang
  c.exact m
  m = newMesh()
  c.part look(Leaf, FirstLeaf)
  for i in 0..<7:
    let turn = float64(i) * 2.4 + 0.4
    let near = 0.06 + 0.012 * float64(i)
    func at(turn, far, high: float64): V = Crown + [cos(turn) * far, 0.42 + high, sin(turn) * far]
    m.look.piece = FirstTopLeaf + i mod 5
    lock m, bezier(at(turn, -0.05, -0.02), at(turn, near, 0.045 + 0.008 * float64(i)),
      at(turn, near + 0.1, 0.06), at(turn, near + 0.2, -0.02)), 0.08, Up, leafLike(), thick = 0.12,
      nu = 8, nv = 10, root = 0.7, pen = 0.4, slant = 0.7, fold = 0.22, hang = hang
  c.exact m

proc bitten(c: var Clay) =
  let bone = Apples[Bitten]
  let middle = c.where(bone) - [0.0, AppleWide, 0.0]
  let way = unit([-0.45, 0.42, -0.8])
  let across = unit(cross(way, Up))
  let up = cross(across, way)
  c.part BittenLook, res = Fine * 0.55
  c.ball bone, middle, AppleWide
  c.ball bone, middle + [0.0, AppleWide * 1.2, 0.0], AppleWide * 0.42, k = 0.05, melt = Cuts
  c.ball bone, middle + way * (AppleWide * 1.02), AppleWide * 0.56, k = 0.01, melt = Cuts
  for tooth in [-75.0, -25.0, 25.0, 75.0, 130.0, 180.0, 230.0]:
    let turn = radians(tooth)
    c.ball bone, middle + (way * (AppleWide * 0.92) + (across * (AppleWide * 0.47 * sin(turn)) +
      up * (AppleWide * 0.47 * cos(turn)))), AppleWide * 0.24, k = 0.006, melt = Cuts

proc apples(c: var Clay) =
  var outline: seq[Spot] = @[]
  for p in AppleOutline: outline.add [p[0] * AppleWide, p[1] * AppleWide]
  c.part AppleLook
  var m = newMesh()
  for i in 0..<Apples.len:
    if i != Bitten:
      m.heldBy c.at(Apples[i]):
        lathe m, outline, 32, fine = 0.6, on = frame(c.where(Apples[i]) - [0.0, AppleWide, 0.0],
          [float64((i * 37) mod 24 - 12), 0.0, float64((i * 53) mod 26 - 13)])
  c.exact m
  m = newMesh()
  c.part look(Leaf, FirstLeaf)
  for i in 0..<Apples.len:
    let p = c.where(Apples[i])
    let turn = if i == Topmost: -2.6
      else: arctan2(p[0] - Crown[0], p[2] - Crown[2]) + (if i mod 2 == 1: 0.75 else: -0.75)
    let long = 0.19
    func at(p: V; turn, far, high: float64): V =
      p + [0.004 + sin(turn) * far, -0.022 + high, cos(turn) * far]
    m.look.piece = FirstFruitLeaf + i
    lock m, bezier(at(p, turn, 0, 0), at(p, turn, long * 0.35, 0.04),
      at(p, turn, long * 0.7, 0.034), at(p, turn, long, -0.004)), 0.053, Up, leafLike(),
      thick = 0.14, nu = 8, nv = 9, root = 0.8, slant = 0.7,
      fold = 0.25, hang = hang(@[c.at(Apples[i])])
  c.exact m
  c.bitten
  c.part StemLook
  m = newMesh()
  for i in 0..<Apples.len:
    let p = c.where(Apples[i])
    m.heldBy c.at(Apples[i]):
      tube m, @[p - [0.0, AppleWide * 0.5, 0.0], p + [0.008, -0.03, 0.0], p + [0.0, 0.005, 0.0]],
        0.0095, 8, 6
    let twig = Crown + (p - Crown) * (if i == Topmost: 0.55 else: 0.72)
    m.heldBy c.at(Tree):
      tube m, @[twig, (twig + p) * 0.5 + [0.0, 0.05, 0.0], p + [0.0, 0.004, 0.0]], 0.012, 8, 8
  c.exact m

# -----------------------------------------------------------------------------
# What floats around

proc floating(c: var Clay) =
  let pebble = c.where(Pebble)
  c.part PebbleLook, towards([0.3, 1.0, 0.2]), res = Fine * 0.7
  c.egg Pebble, pebble, [0.082, 0.056, 0.068], rot = [10.0, 30, 18]
  c.ball Pebble, pebble + [0.03, 0.012, 0.02], 0.048, k = 0.03
  c.framed standing(c.where(Cup), [0.35, 1.0, 0.25]):
    c.part CupLook
    c.fit Cup:
      lathe m, @[[0.001, -0.055], [0.04, -0.055], [0.044, -0.045], [0.066, -0.015], [0.086, 0.03],
        [0.092, 0.065], [0.083, 0.065], [0.074, 0.03], [0.052, -0.005], [0.001, -0.02]], 36
      tube m, @[[0.08, 0.045, 0.0], [0.128, 0.04, 0.0], [0.13, -0.005, 0.0], [0.07, -0.012, 0.0]],
        0.0115, 10, 18
    c.part TeaLook
    c.fit Cup:
      ball m, [0.0, 0.04, 0.0], [0.074, 0.032, 0.074], 28
      ball m, [0.02, 0.112, 0.01], 0.024, 18
      ball m, [-0.022, 0.155, -0.01], 0.013, 14
  c.framed standing(c.where(Core), [-0.5, 1.0, 0.3]):
    c.part CoreLook
    c.fit Core:
      lathe m, @[[0.002, -0.085], [0.034, -0.09], [0.05, -0.068], [0.026, -0.03], [0.021, 0.0],
        [0.028, 0.035], [0.054, 0.066], [0.036, 0.09], [0.012, 0.078], [0.002, 0.074]], 26
      tube m, @[[0.0, 0.072, 0.0], [0.006, 0.11, 0.0], [0.022, 0.135, 0.0]], 0.0065, 8, 8

proc newtBody*(): Shape =
  var c = initClay(NewtShape, Fine, 0.07, 0.045, @[ArmLoose, {Tree}, {Pebble, Cup, Core}])
  c.head
  let whole = c.coat
  let (coat, cloth) = (c.skin, c.last)
  c.lapels whole, cloth
  c.coatTails
  c.arm UpperL
  c.arm UpperR
  c.leg ThighL, 1
  c.leg ThighR, -1
  c.tail
  c.gills
  c.glasses
  c.pencil
  let (pack, leather) = c.pack
  c.packTrim whole, cloth, leather
  c.trunk pack, leather
  c.luggage
  c.bush
  c.apples
  c.pocket coat, cloth
  c.floating
  result = c.shape
