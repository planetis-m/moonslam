## The parachute: the pack with all that comes out of it, the open canopy and the
## handle of the rip cord.

import pieces

type
  Paint {.pure.} = enum
    Canvas, Cream, Plum, Leather, Brass, Dark, Mustard, Sage

  PackFlap = object
    turn: float64              ## degrees round the opening
    at: V
    half, long, bow, lift: float64
    narrower: float64          ## at its end

  FlapStrap = object
    flap: PackFlap
    aside: float64

  PilotChute = object

  Streamer = object
    ## One half of the long strip, the left or the right one.
    isRight: bool

  Gore = object
    ## The cloth between two lines of the canopy.
    number: int

template look(paint: Paint; pattern: Pattern): Ink = ink(ord(paint), pattern)

const
  PackLook = look(Canvas, Pack)
  HollowLook = look(Dark, Plain)
  FlapLook = look(Canvas, Flap)
  FlapBackLook = look(Cream, Gingham)
  StrapLook = look(Leather, Plain)
  BrassLook = look(Brass, Plain)
  LinesLook = look(Cream, Plain)
  PilotLook = look(Cream, Gores)
  StripesLook = look(Mustard, Stripes)

  PackWide = 0.34
  PackHigh = 0.38
  PackDeep = 0.28
  PackRound = 40
  PackEdge = PackDeep + 0.01

  Flaps = [
    PackFlap(turn: 180, at: [0.0, PackHigh, PackDeep], half: PackWide * 0.98, long: 0.56, bow: 0.1,
      lift: 0.035, narrower: 0.1),
    PackFlap(turn: 0, at: [0.0, -PackHigh, PackDeep], half: PackWide * 0.98, long: 0.32, bow: 0.05,
      lift: 0.018, narrower: 0.26),
    PackFlap(turn: 90, at: [PackWide, 0.0, PackDeep], half: PackHigh * 0.9, long: 0.3, bow: 0.03,
      lift: 0, narrower: 0.26),
    PackFlap(turn: -90, at: [-PackWide, 0.0, PackDeep], half: PackHigh * 0.9, long: 0.3, bow: 0.03,
      lift: 0.006, narrower: 0.26)]

  StreamerWide = 0.62
  StreamerLong = 2.5

  GoreLooks = [look(Cream, Gingham), look(Mustard, Dots), look(Sage, Stripes), look(Cream, Cloth),
    look(Plum, Dots), look(Cream, Gingham), look(Mustard, Stripes), look(Sage, Patch)]
  CanopyWide = 1.5
  CanopyHem = 3.0
  CanopyHigh = 0.95
  CanopyTop = 0.09             ## where the cloth starts, in radians from the middle
  RiserAside = 0.2

# -----------------------------------------------------------------------------
# The handle

proc handle(m: var Mesh) =
  m.look = StrapLook
  lathe m, @[[0.001, -0.3], [0.07, -0.27], [0.095, -0.17], [0.06, -0.05], [0.07, 0.03],
    [0.001, 0.06]], 24
  m.look = LinesLook
  tube m, @[[0.0, 0.05, 0], [-0.02, 0.15, -0.02], [-0.05, 0.2, -0.06]], 0.024, 8, 6, ends = OpenEnds
  m.look = BrassLook
  band m, ovalTrack(0.05), 0.018, 0.018, 24, 8, on = frame([0.0, 0.09, 0], [90.0, 0, 0])

proc parachuteHandle*(): Shape =
  var m = newMesh()
  m.handle
  result = m.shape

# -----------------------------------------------------------------------------
# The pack

func onPack(turn, wide: float64): Spot =
  [PackWide * wide * rounder(sin(turn), 0.4), PackHigh * wide * rounder(cos(turn), 0.4)]

proc pack(m: var Mesh) =
  m.look = PackLook
  let outside = mark(m)
  for (wide, z, open) in [(0.88, 0.0, 0.7), (1.0, 0.07, 1.0), (1.03, PackDeep * 0.6, 1.0),
      (0.98, PackDeep, 1.0), (0.9, PackEdge, 1.0)]:
    for i in 0..PackRound:
      let turn = float64(i) / float64(PackRound) * Tau
      let p = onPack(turn, wide)
      m.add Corner(p: [p[0], p[1], z], n: [0.0, 0, 1], h: z, climb: [0.0, 0, 1], u: turn, v: z,
        open: open)
  m.join outside.corners, PackRound + 1, 5, flip = true
  m.relax outside
  m.look = HollowLook
  let inside = mark(m)
  for (wide, z) in [(0.9, PackEdge), (0.82, PackDeep * 0.35), (0.01, PackDeep * 0.35)]:
    for i in 0..PackRound:
      let p = onPack(float64(i) / float64(PackRound) * Tau, wide)
      m.add Corner(p: [p[0], p[1], z], n: [0.0, 0, 1], h: wide, climb: [1.0, 0, 0], open: 0.5)
  m.join inside.corners, PackRound + 1, 3, flip = true
  m.relax inside

proc spot(f: PackFlap; u, v: float64): V =
  let x = 2 * u - 1
  result = [x * f.half * (1 - f.narrower * v * v), v * f.long,
    f.lift + f.bow * sin(min(1, v * 1.15) * PI * 0.62) - 0.03 * (x * x) * v]

func raised(f: PackFlap; by: float64): PackFlap =
  result = f
  result.lift += by

proc spot(s: FlapStrap; u, v: float64): V =
  let p = s.flap.spot(0.5 + s.aside, v * 0.98 + 0.06)
  result = [s.aside + (u - 0.5) * 0.1, p[1], p[2]]

proc flap(m: var Mesh; f: PackFlap; hasStraps: bool) =
  m.look = FlapLook
  fabric m, f, 11, 11, 0.03, {Stop, Left, Right}, back = FlapBackLook, dark = 1, wide = f.half * 2,
    long = f.long
  if hasStraps:
    for x in [-0.19, 0.19]:
      m.look = StrapLook
      fabric m, FlapStrap(flap: f.raised(0.03), aside: x), 2, 11, 0.03, {Stop, Left, Right}
      m.look = BrassLook
      let p = f.raised(0.05).spot(0.5 + x, 0.8)
      bolt m, [x, p[1], p[2]], [0.0, 0.1, 1], 0.065, n = 18

proc spot(c: PilotChute; u, v: float64): V =
  let down = 0.04 + v * 1.6
  let turn = -u * Tau
  let wide = 0.36 * sin(min(down, PI / 2)) * (1 + 0.07 * abs(sin(u * PI * 6)) * v)
  result = [wide * sin(turn), 0.8 + 0.3 * cos(down), 0.14 + wide * cos(turn)]

proc pilotChute(m: var Mesh) =
  ## The small one that pulls the big one out.
  m.look = PilotLook
  fabric m, PilotChute(), 36, 12, 0.03, {Stop}, back = LinesLook, dark = 0.5, long = 0.55,
    closed = true
  m.look = LinesLook
  for i in 0..<3:
    tube m, @[PilotChute().spot(float64(i) / 3 + 0.08, 0.98), [0.0, 0.36, 0.14]], 0.018, 6,
      ends = OpenEnds
  m.look = BrassLook
  ball m, [0.0, 1.12, 0.14], 0.045, 12

proc spot(s: Streamer; u, v: float64): V =
  let across = if s.isRight: 2 - u else: -u
  let round = if s.isRight: u + 1 else: u
  result = [across * -0.5 * StreamerWide * (0.8 + 0.3 * v),
    -v * StreamerLong * (1 - 0.15 * abs(sin(round * PI * 1.5 + 0.5)) * v), 0.0]

proc streamer(m: var Mesh) =
  for (isRight, look) in [(false, FlapBackLook), (true, StripesLook)]:
    m.look = look
    fabric m, Streamer(isRight: isRight), 9, 30, 0.028, {Stop, Left}, dark = 0.9,
      wide = StreamerWide * 0.5, long = StreamerLong
  m.look = LinesLook
  for (x, share, sway) in [(-0.24, 0.8, 0.07), (0.25, 0.68, -0.08)]:
    var path: seq[V] = @[]
    for i in 0..5:
      path.add [x + sway * sin(float64(i) * 1.9), -share * StreamerLong * float64(i) / 5, 0.05]
    tube m, path, 0.03, 8, 22

proc parachutePack*(): Shape =
  var m = newMesh()
  m.pack
  var places: seq[V] = @[]
  for i in 0..<Flaps.len:
    let f = Flaps[i]
    places.add f.at
    m.moving i + 1:
      m.placed frame(f.at, [0.0, 0.0, f.turn]): m.flap f, hasStraps = i == 0
  places.add [0.0, PackHigh, 0.14]
  m.moving 5: m.pilotChute
  places.add [0.0, 0, 0]
  m.moving 6: m.streamer
  places.add [PackWide * 0.9, 0.18, 0.38]
  m.moving 7:
    m.placed frame([PackWide * 0.9, -0.02, 0.44], [0.0, 0, 12]): m.handle
  result = m.shape(partBones(places))

# -----------------------------------------------------------------------------
# The canopy

proc onCanopy(line, v: float64; grown = 1.0): V =
  let down = mix(CanopyTop, 1.72, v)
  let turn = line / float64(GoreLooks.len) * Tau
  let wide = CanopyWide * (if down < PI / 2: sin(down) else: 1 - 0.55 * (down - PI / 2)) * grown
  result = [wide * sin(turn), CanopyHem + 0.12 + CanopyHigh * cos(down), wide * cos(turn)]

proc spot(g: Gore; u, v: float64): V =
  let bow = sin(u * PI)
  result = onCanopy(float64(g.number + 1) - u, v * (1 - 0.075 * bow),
    1 + 0.1 * bow * pow(sin(min(1, v * 1.1) * PI), 0.7))

proc parachuteCanopy*(): Shape =
  ## Eight gores, each from another cloth.
  var m = newMesh()
  for i in 0..<GoreLooks.len:
    let first = m.corners.len
    m.look = GoreLooks[i]
    fabric m, Gore(number: i), 13, 20, 0.04, {Stop}, back = ink(GoreLooks[i].ink, Back), dark = 0.45
    for k in first..<m.corners.len:
      let (u, v) = (m.corners[k].u, m.corners[k].v)
      m.corners[k].u = (u - 0.5) * 1.12 * mix(0.5, 1, v) + 0.6 + float64(i)
      m.corners[k].v = v * 1.9
  m.look = BrassLook
  band m, ovalTrack(CanopyWide * 0.1), 0.03, 0.03, 28, 8,
    on = frame([0.0, CanopyHem + 0.12 + CanopyHigh * cos(CanopyTop), 0])
  m.look = LinesLook
  for i in 0..<GoreLooks.len:
    let p = onCanopy(float64(i), 1)
    let isLeft = p[0] > 0.01 or (p[0] > -0.01 and p[2] > 0)
    let riser = if isLeft: RiserAside else: -RiserAside
    tube m, @[p, [mix(p[0], riser, 0.5), mix(p[1], 0.5, 0.5), p[2] * 0.48], [riser, 0.5, 0.02]],
      0.024, 8, 10, ends = OpenEnds
  m.look = StrapLook
  for x in [-RiserAside, RiserAside]:
    tube m, @[[x, 0.52, 0.02], [x, 0.02, 0.0]], 0.05, 10, flat = 0.5, ends = OpenEnds
  result = m.shape
