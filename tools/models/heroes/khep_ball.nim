## The ball that Khep pushes: a hot heart, clods of crust, rays, and the things it has
## picked up on its way. Each is on a bone of its own and stands at the origin.

import kit/geometry
import ../../../gfx/shapes
import ".."/[clay, forms, outlines]

type
  Paint {.pure.} = enum
    Crust, Hot, Brass, Ivory, Wood, Steel, Green, Yellow, Cap, Gem, Stone, Dark, Team

  Thing {.pure.} = enum
    ## In the order of their bones.
    Mushroom, Bolt, Key, Bottle, Gear, Fish, Duck, Rosette, Boot, Wheel, Lantern, Crystals,
    Mask, Sign, Crate, Calf, Umbrella, Flag, Column

  Clod = object
    at: V
    big: float64

  Bed = object
    ## Where a clod lies: outwards, along the ground, and where its hatching climbs.
    axis, x, y, climb: V

  Pleats = object
    y, r, folds: float64

  Canopy = object

  Pennant = object

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  HeartLook = look(Hot, 1)
  RayLook = look(Hot, 2)
  StemLook = look(Ivory, 3)
  CapLook = look(Cap, 4)
  BoltLook = look(Brass, 5)
  KeyLook = look(Steel, 6)
  GlassLook = look(Green, 7)
  CorkLook = look(Wood, 8)
  GearLook = look(Brass, 9)
  BoneLook = look(Ivory, 10)
  SkullLook = look(Ivory, 11)
  DuckLook = look(Yellow, 12)
  BeakLook = look(Cap, 13)
  BootLook = look(Wood, 14)
  SoleLook = look(Dark, 15)
  WheelLook = look(Wood, 16)
  TyreLook = look(Steel, 17)
  LampLook = look(Hot, 18)
  CageLook = look(Brass, 19)
  GemLook = look(Gem, 20)
  MaskLook = look(Ivory, 21)
  RimLook = look(Brass, 22)
  HornLook = look(Wood, 23)
  SignpostLook = look(Steel, 24)
  FlagpoleLook = look(Wood, 24)
  BoardLook = look(Ivory, 25)
  LowBoardLook = look(Yellow, 26)
  CrateLook = look(Wood, 27)
  CalfLook = look(Stone, 28)
  ShirtLook = look(Team, 29)
  HoofLook = look(Dark, 30)
  StickLook = look(Wood, 31)
  CanopyLook = look(Yellow, 32)
  FlagLook = look(Team, 33)
  ColumnLook = look(Stone, 34)
  SlabLook = look(Stone, 35)
  PleatsLook = look(Team, 36)
  InnerPleatsLook = look(Ivory, 36)
  BadgeLook = look(Yellow, 37)
  TailsLook = look(Team, 38)
  FirstClod = 100              ## each clod is a part of its own

  ClodCount = 26
  RayCount = 8
  ThingCount = ord(high(Thing)) + 1
  HeartBone = 0
  ClodBone = 1
  ThingBone = ClodBone + ClodCount
  KickBone = ThingBone + ThingCount
  RayBone = KickBone + 1
  BoneCount = RayBone + RayCount

  Around = 40                  ## corners round a clod
  Gap = 0.026                  ## half of what is between two clods
  Bevel = 0.05
  ThingRes = 0.021
  KickLeg = ThighL             ## the calf's second bone, the leg that kicks
  Ahead: V = [0.0, 0.0, 1.0]
  Ribs = [0.1, 0.115, 0.098, 0.07]  ## half of what each of the fish's measures

proc tapering(t: float64; k: Kept): float64 = mix(k.numbers[0], k.numbers[1], pow(t, k.numbers[2]))

proc taper(first, last, late: float64): Curve = curve(tapering, @[first, last, late])

# -----------------------------------------------------------------------------
# The heart, the clods and the rays

func clods(): seq[Clod] =
  var chance = dice(29)
  result = @[]
  for way in spread(ClodCount):
    var at = way
    for k in 0..<3: at[k] = way[k] + (chance.roll() - 0.5) * 0.42
    result.add Clod(at: unit(at), big: 0.2 * pow(chance.roll(), 1.7))

func room(all: seq[Clod]; own: int; p: V): float64 =
  ## How far `p` is from the edge of its clod.
  func apart(a, b: V): float64 = dot(a - b, a - b)
  let q = unit([p[0] + 0.045 * sin(p[1] * 6 + 1), p[1] + 0.045 * sin(p[2] * 6 + 2),
    p[2] + 0.045 * sin(p[0] * 6)])
  let clod = all[own]
  let near = apart(q, clod.at) - clod.big
  result = 9
  for i in 0..<all.len:
    if i != own:
      result = joined(result,
        (apart(q, all[i].at) - all[i].big - near) / (2 * size(clod.at - all[i].at)), 0.08)
  result -= Gap

func share(i: int): float64 = float64(i) / float64(Around) * Tau

func bedOf(clod: Clod; own: int): Bed =
  let axis = clod.at
  let x = unit(cross((if abs(axis[1]) > 0.9: [1.0, 0.0, 0.0] else: Up), axis))
  let y = cross(axis, x)
  let grain = float64(own) * 2.4
  result = Bed(axis: axis, x: x, y: y, climb: x * cos(grain) + y * sin(grain))

func way(b: Bed; round, off: float64): V =
  ## `off` radians from the middle of the clod.
  b.axis * cos(off) + (b.x * cos(round) + b.y * sin(round)) * sin(off)

func crown(off: float64): float64 = 1.03 * (1 + 0.2 * off * off)
  ## How high a clod is there.

proc put(m: var Mesh; b: Bed; way: V; high, seam: float64; worn = 0.0; open = 1.0): int =
  let p = way * high
  m.add Corner(p: p, n: b.axis, h: dot(p, b.climb), climb: b.climb, u: dot(way, b.x),
    v: dot(way, b.y), seam: seam, edge: worn, open: open)

proc clod(m: var Mesh; all: seq[Clod]; own: int) =
  m.look = look(Crust, FirstClod + own)
  let since = mark(m)
  let bed = bedOf(all[own], own)
  var edge: seq[float64] = @[]
  for i in 0..<Around:
    var (low, far) = (0.0, 1.1)
    for turn in 0..<14:
      let middle = (low + far) / 2
      if room(all, own, bed.way(share(i), middle)) > 0: low = middle
      else: far = middle
    edge.add low
  var sum = 0.0
  for e in edge: sum += e
  let top = m.put(bed, bed.axis, crown(0), sum / float64(Around))
  var rows: seq[seq[int]] = @[]
  for part in [0.35, 0.7, 1.0]:
    var row: seq[int] = @[]
    for i in 0..<Around:
      let off = (edge[i] - Bevel) * part
      row.add m.put(bed, bed.way(share(i), off), crown(off), edge[i] - off)
    rows.add row
  for (turn, worn) in [(45.0, 1.0), (90.0, 0.3)]:
    var row: seq[int] = @[]
    for i in 0..<Around:
      let off = edge[i] - Bevel + Bevel * sin(radians(turn))
      row.add m.put(bed, bed.way(share(i), off),
        crown(edge[i] - Bevel) - Bevel * (1 - cos(radians(turn))), edge[i] - off, worn)
    rows.add row
  var foot: seq[int] = @[]
  for i in 0..<Around: foot.add m.put(bed, bed.way(share(i), edge[i]), 0.88, 0, open = 0.6)
  rows.add foot
  let bottom = m.put(bed, bed.axis, 0.9, 0, open = 0.8)
  var under: seq[int] = @[]
  for i in 0..<Around: under.add m.put(bed, bed.way(share(i), edge[i]), 0.88, 0, open = 0.8)
  for i in 0..<Around:
    let j = (i + 1) mod Around
    triangle m, top, rows[0][i], rows[0][j]
    triangle m, bottom, under[j], under[i]
    for r in 0..<rows.len - 1: quad m, rows[r][i], rows[r + 1][i], rows[r + 1][j], rows[r][j]
  m.relax since

proc ray(m: var Mesh) =
  ## A long flame, and a wavy one beside it.
  func beside(x, y: float64): V =
    let turn = PI / float64(RayCount)
    [sin(turn) * y + cos(turn) * x, cos(turn) * y - sin(turn) * x, 0.0]
  m.look = RayLook
  lock m, bezier([0.0, 0.9, 0.0], [0.0, 1.12, 0.0], [0.0, 1.34, 0.0], [0.0, 1.56, 0.0]), 0.15,
    Ahead, spikeLike(), 0.35, nu = 7, nv = 10
  lock m, bezier(beside(0, 0.9), beside(0.15, 1.1), beside(-0.16, 1.24), beside(0.05, 1.42)), 0.115,
    Ahead, hairLike(), 0.35, nu = 7, nv = 16

# -----------------------------------------------------------------------------
# Small things

proc mushroom(m: var Mesh) =
  for at in [frame([-0.03, 0.0, 0.0], [4.0, 0, 10]),
      frame([0.13, -0.02, 0.05], [12.0, 0, -36], 0.58)]:
    m.placed at:
      m.look = StemLook
      lathe m, @[[0.085, -0.1], [0.068, 0.0], [0.052, 0.1], [0.058, 0.2]], 26, up = true
      lathe m, @[[0.05, 0.19], [0.13, 0.17], [0.175, 0.172]], 36, up = true
      m.look = CapLook
      lathe m, @[[0.17, 0.168], [0.192, 0.18], [0.186, 0.225], [0.14, 0.3], [0.066, 0.34],
        [0.001, 0.35]], 40

proc screw(m: var Mesh) =
  m.placed frame([0.0, 0.0, 0.0], [22.0, 0, 14]):
    m.look = BoltLook
    lathe m, @[[0.072, -0.14], [0.072, 0.02], [0.072, 0.17]], 30
    bolt m, [0.0, 0.18, 0.0], Up, 0.16, hex = true, n = 34

proc key(m: var Mesh) =
  m.look = KeyLook
  band m, ovalTrack(0.092), 0.028, 0.032, 44, 10, on = frame([-0.17, 0.02, 0.0])
  tube m, @[[-0.08, 0.02, 0.0], [0.26, 0.012, 0.0]], 0.028, 12
  for (x, long) in [(0.235, 0.12), (0.165, 0.09)]:
    tube m, @[[x, 0.012, 0.0], [x, 0.012, long]], 0.026, 12
  m.look = RimLook
  band m, ovalTrack(0.034), 0.014, 0.02, 24, 6, on = standing([-0.055, 0.02, 0.0], [1.0, 0.0, 0.0])

proc bottle(m: var Mesh) =
  m.placed frame([0.0, 0.0, 0.0], [-28.0, 0, 12]):
    m.look = GlassLook
    lathe m, @[[0.09, -0.12], [0.108, -0.09], [0.11, 0.09], [0.1, 0.145], [0.052, 0.2],
      [0.042, 0.23], [0.042, 0.285], [0.055, 0.29], [0.055, 0.315], [0.035, 0.318]], 36
    m.look = CorkLook
    lathe m, @[[0.034, 0.3], [0.037, 0.35], [0.028, 0.366], [0.001, 0.368]], 20

proc cog(m: var Mesh) =
  m.look = GearLook
  plate m, gear(10, 0.2, 0.045, 0.062), 0.042, 0.014,
    on = looking([0.0, 0.045, 0.0], [0.34, 1.0, 0.16], [0.0, 0.0, 1.0])

proc ribThick(t: float64; k: Kept): float64 = 0.017 * (1 - 0.5 * abs(2 * t - 1))

proc fishbone(m: var Mesh) =
  m.look = BoneLook
  tube m, @[[-0.2, 0.03, 0.0], [0.0, 0.045, 0.012], [0.22, 0.03, -0.01]], 0.019, 10, 10
  for i in 0..<Ribs.len:
    let x = -0.11 + float64(i) * 0.08
    tube m, @[[x + 0.035, 0.018, -Ribs[i]], [x, 0.045, 0.0], [x + 0.035, 0.018, Ribs[i]]],
      curve(ribThick), 10, 10
  for s in [-1.0, 1.0]:
    lock m, bezier([0.2, 0.028, -0.008], [0.245, 0.03, 0.02 * s], [0.285, 0.03, 0.06 * s],
      [0.31, 0.03, 0.1 * s]), 0.032, Up, hairLike(), 0.5, nu = 8, nv = 9
  m.look = SkullLook
  ball m, [-0.25, 0.03, 0.0], [0.088, 0.045, 0.068], 28, [1.0, 0.0, 0.0]

proc duck(m: var Mesh) =
  var c = initClay(ThingRes, 0.05, 0.05)
  c.part DuckLook, towards([0.0, 1.0, 0.2])
  c.egg Hips, [0.0, 0.045, -0.03], [0.13, 0.1, 0.165]
  c.egg Hips, [0.0, 0.115, -0.175], [0.05, 0.035, 0.07], k = 0.07, rot = [32.0, 0, 0]
  c.ball Hips, [0.0, 0.205, 0.07], 0.088, k = 0.04
  c.part BeakLook
  c.egg Hips, [0.0, 0.188, 0.165], [0.05, 0.02, 0.052], rot = [-8.0, 0, 0]
  m.append c.built

# -----------------------------------------------------------------------------
# Middling things

proc spot(s: Pleats; u, v: float64): V =
  let turn = u * Tau
  let away = s.r * (0.3 + 0.7 * v)
  result = [sin(turn) * away, s.y + 0.014 * cos(turn * s.folds) * v - 0.012 * v, cos(turn) * away]

proc rosette(m: var Mesh) =
  m.look = TailsLook
  let tail: Loop = @[[-0.05, -0.34], [0.0, -0.29], [0.05, -0.34], [0.044, 0.0], [-0.044, 0.0]]
  for s in [-1.0, 1.0]:
    plate m, @[tail], 0.012, 0.006,
      on = looking([0.0, 0.045 + 0.012 * s, 0.0], [0.08 * s, 1.0, -0.1], [0.36 * s, 0.0, 1.0])
  m.look = PleatsLook
  cloth m, Pleats(y: 0.062, r: 0.185, folds: 16), 97, 3, 0.012, along = true
  m.look = InnerPleatsLook
  cloth m, Pleats(y: 0.085, r: 0.135, folds: 12), 73, 3, 0.012, along = true
  m.look = BadgeLook
  lathe m, @[[0.088, 0.08], [0.09, 0.1], [0.08, 0.112], [0.001, 0.116]], 36

proc soleWide(t: float64; k: Kept): float64 = 0.082 + 0.032 * smooth(0.35, 0.85, t)

proc boot(m: var Mesh) =
  ## Upside down.
  var c = initClay(ThingRes, 0.08, 0.05)
  c.part BootLook, towards([0.0, 1.0, 0.3])
  c.limb Hips, [0.0, -0.1, -0.1], [0.0, 0.2, -0.12], 0.1, 0.095
  c.egg Hips, [0.0, 0.27, -0.02], [0.092, 0.075, 0.16]
  c.egg Hips, [0.0, 0.262, 0.13], [0.108, 0.086, 0.115]
  m.append c.built
  let on = looking([0.0, 0.352, 0.01], Up, [0.0, 0.0, 1.0])
  m.look = SoleLook
  var line: seq[Spot] = @[]
  for i in 0..<9: line.add [0.0, -0.13 + 0.03625 * float64(i)]
  plate m, stroke(line, curve(soleWide)), 0.02, 0.01, on = on
  plate m, moved(oval(0.082, 36), 0, -0.135), 0.024, 0.01, on = on * frame([0.0, 0.0, 0.038])

proc wheel(m: var Mesh) =
  m.placed frame([0.0, 0.05, 0.0], [72.0, 0, 12]):
    m.look = TyreLook
    band m, ovalTrack(0.372), 0.016, 0.05, 64, 10, 0.6
    m.look = WheelLook
    band m, ovalTrack(0.322), 0.038, 0.042, 60, 10, 0.6
    for i in 0..<8:
      let turn = float64(i) / 8 * Tau
      let way: V = [sin(turn), 0.0, cos(turn)]
      tube m, @[way * 0.05, way * 0.3], taper(0.03, 0.021, 1), 8, 2, ends = OpenEnds
    for s in [1.0, -1.0]:
      lathe m, @[[0.078, -0.01], [0.074, 0.05], [0.06, 0.075], [0.001, 0.08]], 28,
        on = standing([0.0, 0.0, 0.0], [0.0, s, 0.0])

proc lantern(m: var Mesh) =
  m.placed frame([0.0, 0.0, 0.0], [16.0, 0, -20]):
    m.look = CageLook
    lathe m, @[[0.12, -0.06], [0.135, -0.03], [0.135, 0.02], [0.1, 0.045]], 34
    lathe m, @[[0.09, 0.285], [0.135, 0.295], [0.135, 0.315], [0.07, 0.385], [0.034, 0.4],
      [0.034, 0.42], [0.001, 0.425]], 34
    band m, ovalTrack(0.04), 0.012, 0.012, 26, 6, on = frame([0.0, 0.455, 0.0], [90.0, 20, 0])
    for i in 0..<4:
      let turn = (float64(i) / 4 + 0.125) * Tau
      let way: V = [sin(turn), 0.0, cos(turn)]
      tube m, @[way * 0.115 + Up * 0.02, way * 0.135 + Up * 0.15, way * 0.115 + Up * 0.3], 0.013, 8,
        8
    m.look = LampLook
    lathe m, @[[0.085, 0.03], [0.11, 0.11], [0.11, 0.19], [0.085, 0.29]], 30

proc crystals(m: var Mesh) =
  m.look = GemLook
  for (x, z, wide, high, ahead, aside, seed) in [(0.0, 0.0, 0.08, 0.42, 4.0, 6.0, 1),
      (0.1, 0.03, 0.055, 0.29, 14.0, -26.0, 2), (-0.09, 0.05, 0.058, 0.32, 18.0, 24.0, 3),
      (0.02, -0.1, 0.05, 0.24, -30.0, -4.0, 4)]:
    let sides = crystal(seed, wide, high + 0.06)
    var grain: seq[V] = @[]
    for i in 0..<sides.len: grain.add [0.2, 1.0, 0.0]
    stone m, sides, 0.008, grain = grain, on = frame([x, -0.06, z], [ahead, 0.0, aside])

# -----------------------------------------------------------------------------
# Big things

proc mask(m: var Mesh) =
  m.placed frame([0.0, 0.0, 0.0], [9.0, 0, 7]):
    m.look = MaskLook
    lathe m, @[[0.3, 0.02], [0.312, 0.05], [0.29, 0.085], [0.2, 0.13], [0.1, 0.152],
      [0.001, 0.158]], 60
    ball m, [0.0, 0.135, 0.075], [0.105, 0.075, 0.075], 36, [0.0, 0.0, 1.0]
    m.look = RimLook
    band m, ovalTrack(0.3), 0.024, 0.03, 60, 10, on = frame([0.0, 0.02, 0.0])
    m.look = HornLook
    for s in [-1.0, 1.0]:
      tube m, @[[0.17 * s, 0.05, -0.2], [0.29 * s, 0.1, -0.3], [0.3 * s, 0.16, -0.42],
        [0.22 * s, 0.2, -0.5]], taper(0.052, 0.01, 1.3), 14, 16, round = true

proc signpost(m: var Mesh) =
  m.placed frame([0.0, 0.0, 0.0], [6.0, 0, -9]):
    m.look = SignpostLook
    tube m, @[[0.0, -0.12, 0.0], [0.0, 0.82, 0.0]], 0.03, 14
    m.look = RimLook
    ball m, [0.0, 0.83, 0.0], 0.045, 24
    let arrow: Loop = @[[-0.25, -0.088], [0.2, -0.088], [0.31, 0.0], [0.2, 0.088], [-0.25, 0.088],
      [-0.2, 0.0]]
    m.look = BoardLook
    plate m, @[arrow], 0.018, 0.01, on = looking([0.07, 0.68, 0.035], [0.05, 0.0, 1.0])
    m.look = LowBoardLook
    plate m, @[arrow], 0.018, 0.01, on = looking([-0.06, 0.46, -0.035], [0.12, 0.05, -1.0])

proc crate(m: var Mesh) =
  m.look = CrateLook
  let sides = boulder([0.21, 0.21, 0.21], 5, 3, 0.045)
  var grain: seq[V] = @[]
  for side in sides:
    grain.add(if abs(unit(side.way)[1]) > 0.7: [1.0, 0.0, 0.0] else: Up)
  stone m, sides, 0.014, grain = grain, on = frame([0.0, 0.06, 0.0], [34.0, 24, 18])

proc calf(m: var Mesh) =
  ## The back half of one: it dived in.
  let skeleton = Skeleton(order: @[Hips, KickLeg], has: {Hips, KickLeg})
  var c = initClay(skeleton, ThingRes, 0.06, 0.05)
  c.part ShirtLook, towards(Up)
  c.egg Hips, [0.0, -0.05, 0.0], [0.215, 0.13, 0.19]
  c.part CalfLook, towards([0.0, 1.0, 0.2])
  c.egg Hips, [0.0, 0.05, 0.0], [0.19, 0.115, 0.165]
  c.limb Hips, [-0.085, 0.1, 0.01], [-0.105, 0.33, 0.045], 0.074, 0.062, k = 0.05
  c.limb KickLeg, [0.085, 0.1, 0.01], [0.105, 0.33, 0.045], 0.074, 0.062, k = 0.05
  c.limb Hips, [0.0, 0.1, -0.13], [0.02, 0.2, -0.22], 0.022, 0.016, k = 0.03
  c.ball Hips, [0.025, 0.235, -0.24], 0.036, k = 0.02
  c.part HoofLook, towards(Up)
  for (bone, s) in [(KickLeg, 1.0), (Hips, -1.0)]:
    c.can bone, [0.112 * s, 0.4, 0.055], 0.07, 0.082, 0.052, 0.024
  for (bone, s) in [(KickLeg, 1.0), (Hips, -1.0)]:
    c.slab bone, [0.115 * s, 0.47, 0.125], [0.008, 0.07, 0.05], 0.006, k = 0.01, melt = Cuts
  let since = mark(m)
  m.append c.built
  for i in since.corners..<m.corners.len:
    for k in 0..<4:
      if m.corners[i].grip.bones[k] != 0: m.corners[i].grip.bones[k] = KickBone

proc spot(s: Canopy; u, v: float64): V =
  let turn = u * Tau
  let rib = 0.5 - 0.5 * cos(turn * 8)
  let away = 0.42 * v * (1 - 0.05 * rib * v)
  result = [sin(turn) * away, 0.675 - 0.2 * pow(v, 1.7) + 0.028 * rib * v * v * v, cos(turn) * away]

proc umbrella(m: var Mesh) =
  m.placed frame([0.0, 0.0, 0.0], [-7.0, 0, 13]):
    m.look = StickLook
    tube m, @[[0.0, -0.12, 0.0], [0.0, 0.64, 0.0]], 0.022, 12
    m.look = RimLook
    lathe m, @[[0.03, 0.655], [0.026, 0.69], [0.008, 0.74], [0.001, 0.742]], 20
    m.look = CanopyLook
    cloth m, Canopy(), 65, 9, 0.014, along = true

proc spot(s: Pennant; u, v: float64): V =
  [0.022 + 0.52 * u, 0.82 - 0.05 * u + (0.5 - v) * 0.3 * (1 - 0.94 * u),
    0.05 * sin(u * 5.6 + v * 0.8) * smooth(0, 0.35, u)]

proc flag(m: var Mesh) =
  m.placed frame([0.0, 0.0, 0.0], [-5.0, 0, -7]):
    m.look = FlagpoleLook
    tube m, @[[0.0, -0.12, 0.0], [0.0, 1.0, 0.0]], 0.024, 12
    m.look = RimLook
    ball m, [0.0, 1.01, 0.0], 0.042, 24
    m.look = FlagLook
    cloth m, Pennant(), 26, 10, 0.014

proc column(m: var Mesh) =
  m.placed frame([0.0, 0.0, 0.0], [12.0, 0, 10]):
    m.look = ColumnLook
    lathe m, @[[0.15, -0.14], [0.148, 0.1], [0.142, 0.42]], 48, fine = 0.5, up = true
    m.look = RimLook
    band m, ovalTrack(0.148), 0.018, 0.024, 44, 8, on = frame([0.0, 0.42, 0.0])
    m.look = SlabLook
    lathe m, @[[0.142, 0.435], [0.15, 0.46], [0.205, 0.52], [0.21, 0.545], [0.1, 0.55]], 48
    stone m, boulder([0.225, 0.042, 0.225], 8, 5, 0.05), 0.012,
      on = frame([0.0, 0.585, 0.0], [0.0, 18, 0])

# -----------------------------------------------------------------------------
# All of it

proc make(m: var Mesh; thing: Thing) =
  case thing
  of Mushroom: m.mushroom
  of Bolt: m.screw
  of Key: m.key
  of Bottle: m.bottle
  of Gear: m.cog
  of Fish: m.fishbone
  of Duck: m.duck
  of Rosette: m.rosette
  of Boot: m.boot
  of Wheel: m.wheel
  of Lantern: m.lantern
  of Crystals: m.crystals
  of Mask: m.mask
  of Sign: m.signpost
  of Crate: m.crate
  of Calf: m.calf
  of Umbrella: m.umbrella
  of Flag: m.flag
  of Column: m.column

proc hold(m: var Mesh; since: Mark; bone: int) =
  ## The bone for all that has none yet.
  for i in since.corners..<m.corners.len:
    for k in 0..<4:
      if m.corners[i].grip.bones[k] == 0 and m.corners[i].grip.weights[k] != 0:
        m.corners[i].grip.bones[k] = bone

proc khepBall*(): Shape =
  var m = newMesh(HeartLook)
  ball m, [0.0, 0.0, 0.0], 0.955, 56
  m.hold Mark(), HeartBone
  let all = clods()
  for i in 0..<all.len:
    let since = mark(m)
    m.clod all, i
    m.hold since, ClodBone + i
  for thing in low(Thing)..high(Thing):
    let since = mark(m)
    m.make thing
    m.hold since, ThingBone + ord(thing)
  for i in 0..<RayCount:
    let since = mark(m)
    m.ray
    m.hold since, RayBone + i
  var bones: seq[ShapeBone] = @[]
  for i in 0..<BoneCount: bones.add ShapeBone(name: "part" & $i, parent: -1, at: vec3(0, 0, 0))
  result = m.shape(bones)
