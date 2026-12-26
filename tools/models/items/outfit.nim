## What is worn on feet and hands, and the prints it leaves: the moon boots, the jet
## skates, the lead boots and the glove.

import pieces

type
  MoonPaint {.pure.} = enum
    Quilt, Moon

  SkatePaint {.pure.} = enum
    Steel, Brass, Drum, Nose, Fire

  LeadPaint {.pure.} = enum
    Lead, Rubber, Iron, Brass, Wool, Toe

  GlovePaint {.pure.} = enum
    Leather, Cuff

  Footprint = object
    ## A foot seen from above: a boot's outline, or a plate under it.
    isPlate: bool
    back, front: float64       ## of a plate

  Hand = object
    ## A palm with its fingers, seen from above.

template look(paint: MoonPaint; part: int): Ink = ink(ord(paint), part)
template look(paint: SkatePaint; part: int): Ink = ink(ord(paint), part)
template look(paint: GlovePaint; part: int): Ink = ink(ord(paint), part)
template look(paint: LeadPaint; pattern: Pattern): Ink = ink(ord(paint), pattern)

const
  BootLook = look(Quilt, 1)
  LegLook = look(Quilt, 2)
  CrescentLook = look(Moon, 3)

  FrameLook = look(SkatePaint.Steel, 1)
  WheelLook = look(SkatePaint.Brass, 2)  ## the front one; one more for the other
  JetLook = look(Drum, 4)
  NoseLook = look(Nose, 5)
  FinLook = look(Nose, 6)                ## the first
  JetFlameLook = look(Fire, 9)

  PalmLook = look(GlovePaint.Leather, 1)
  FingerLook = look(GlovePaint.Leather, 2)
  ThumbLook = look(GlovePaint.Leather, 3)
  KnuckleLook = look(GlovePaint.Leather, 4)  ## the first
  CuffLook = look(Cuff, 8)

  PlateLook = look(Iron, Sole)
  UpperLook = look(Rubber, Pack)
  ShaftLook = look(Lead, Flap)
  BootBrassLook = look(LeadPaint.Brass, Plain)
  CapLook = look(Lead, Plain)
  CapInsideLook = look(Rubber, Plain)
  SockLook = look(Wool, Pattern.Sock)
  ToeLook = look(Toe, Plain)

  MoonAhead = 0.12
  MoonLong = 0.8

  JetAside = 0.43
  JetUp = 0.43
  JetTail = -0.42
  WheelWide = 0.14

  LeadWide = 0.205
  LeadHeel = -0.24
  LeadTip = 0.56
  LeadTop = 0.5
  SoleTop = 0.17
  ShaftAhead = -0.07
  TurnedOut = 15.0             ## degrees
  CapAt: V = [0.0, 0.29, 0.2]
  CapAcross = 28
  CapUp = 12
  LeadRound = 44

# -----------------------------------------------------------------------------
# Moon boots

proc moonboots*(): Shape =
  var m = newMesh(BootLook)
  m.tub [ring(0.17, 0.27, 0.15, 0.12), ring(0.215, 0.32, 0.21, 0.13), ring(0.21, 0.31, 0.3, 0.12),
    ring(0.17, 0.25, 0.39, 0.06), ring(0.14, 0.19, 0.43, -0.01)], 14, 0.85
  m.look = LegLook
  m.tub [ring(0.16, 0.17, 0.4, -0.04), ring(0.235, 0.245, 0.49, -0.05),
    ring(0.21, 0.22, 0.57, -0.05), ring(0.1, 0.1, 0.59, -0.05)], 12
  m.moving 1:
    m.look = CrescentLook
    let first = mark(m)
    for r in 0..11:
      let along = float64(r) / 11 * 2 - 1
      let thick = pow(max(0, 1 - pow(abs(along), 3)), 0.7)
      let middle = 0.09 + 0.4 * pow(abs(along), 2.4)
      for i in 0..8:
        let turn = float64(i) / 8 * Tau
        let (s, c) = (sin(turn), cos(turn))
        m.add Corner(p: [0.235 * thick * rounder(s, 0.8) + 0.002 * s, middle + 0.09 * thick * c,
          MoonAhead + along * MoonLong], n: Up, h: along * MoonLong, climb: [0.0, 0, 1], u: turn,
          v: along)
    m.join first.corners, 9, 12, flip = true
    m.relax first
  result = m.shape(partBones([[0.0, 0.13, MoonAhead]]))

proc moonPrint*(): Shape =
  var m = newMesh()
  for (piece, x) in [(1, -0.52), (2, 0.52)]:
    m.look = ink(0, piece)
    plate m, moon(0.46, 0.55, 22).moved(x, 0, -90), 0.05, 0.03, steps = 1,
      on = looking([0.0, 0, 0], Up, [0.0, 0, -1])
  result = m.shape

# -----------------------------------------------------------------------------
# Jet skates

proc jetSkates*(): Shape =
  let jet: V = [JetAside, JetUp, 0.0]
  let nozzle: V = [JetAside, JetUp, JetTail - 0.01]
  var m = newMesh(FrameLook)
  m.tub [ring(0.26, 0.37, 0.06, 0.12), ring(0.27, 0.38, 0.12, 0.12)], 10, 0.75
  for (i, z) in [(0, 0.36), (1, -0.14)]:
    m.look = WheelLook
    m.look.piece += i
    lathe m, @[[0.001, -0.06], [WheelWide, -0.055], [WheelWide, 0.055], [0.001, 0.06]], 12,
      round = 0.03, fine = 0.2, on = standing([0.3, WheelWide, z], [1.0, 0, 0])
  let on = standing(jet, [0.0, 0, 1])
  m.look = JetLook
  lathe m, @[[0.001, JetTail], [0.185, JetTail], [0.185, 0.3]], 11, round = 0.03, fine = 0.2,
    on = on
  m.look = NoseLook
  lathe m, @[[0.225, 0.27], [0.215, 0.33], [0.001, 0.78]], 11, round = 0.025, fine = 0.2, on = on
  for (i, degrees) in [(0, 0.0), (1, 105.0), (2, -105.0)]:
    let turn = radians(degrees)
    let way: V = [sin(turn), cos(turn), 0.0]
    m.look = FinLook
    m.look.piece += i
    plate m, @[@[[JetTail - 0.08, 0.12], [JetTail + 0.32, 0.12], [JetTail + 0.12, 0.38],
      [JetTail - 0.13, 0.41]]], 0.022, 0.012, steps = 1,
      on = looking(jet, [-way[1], way[0], 0.0], way)
  m.moving 1:
    m.look = JetFlameLook
    lathe m, @[[0.001, 0], [0.11, 0], [0.16, 0.22], [0.115, 0.55], [0.001, 1]], 9, fine = 0.35,
      on = standing(nozzle, [0.0, 0, -1])
  result = m.shape(partBones([nozzle]))

proc skateFlame*(): Shape =
  var m = newMesh(ink(0, 7))
  lathe m, @[[0.001, 0], [0.1, 0.02], [0.17, 0.3], [0.12, 0.9], [0.001, 1.7]], 10, fine = 0.35,
    on = standing([0.0, 0, 0], [0.0, 0, -1])
  result = m.shape

# -----------------------------------------------------------------------------
# Lead boots

proc at(f: Footprint; turn, grown: float64): Spot =
  let (s, c) = (sin(turn), cos(turn))
  if f.isPlate:
    let half = (f.front - f.back) / 2
    result = [LeadWide * 1.42 * rounder(s, 0.36) * grown,
      f.back + half + half * rounder(c, 0.36) * grown]
  else:
    let z = if c > 0: LeadTip * pow(c, 0.75) else: LeadHeel * pow(-c, 0.75)
    result = [LeadWide * mix(0.86, 1.08, smooth(LeadHeel, LeadTip * 0.6, z)) * rounder(s, 0.7) *
      grown, z + (grown - 1) * 0.22 * signOf(c) * min(1, abs(c) * 3)]

proc layers(m: var Mesh; f: Footprint; look: Ink; rows: openArray[Spot]) =
  ## Rows of how much the footprint has grown and how high it is there.
  m.look = look
  let since = mark(m)
  for r in 0..<rows.len:
    let (grown, y) = (rows[r][0], rows[r][1])
    for i in 0..LeadRound:
      let p = f.at(float64(i) / float64(LeadRound) * Tau, grown)
      m.add Corner(p: [p[0], y, p[1]], n: Up, h: y, u: p[0], v: p[1],
        open: (if r > 0: 1.0 else: 0.6))
  m.join since.corners, LeadRound + 1, rows.len
  m.relax since

proc toecap(m: var Mesh) =
  ## With an inner side, for when it flips open.
  let long = LeadTip - CapAt[2] + 0.06
  let first = mark(m)
  m.look = CapLook
  for r in 0..<CapUp:
    let up = float64(r) / float64(CapUp - 1) * PI / 2
    let near = pow(cos(up), 0.6)
    for i in 0..<CapAcross:
      let turn = (float64(i) / float64(CapAcross - 1) - 0.5) * PI
      m.add Corner(p: [0.2555 * rounder(sin(turn), 0.75) * near, 0.18 + 0.27 * sin(up),
        CapAt[2] + long * pow(cos(turn), 0.8) * near], n: Up, h: up * 0.3, u: turn, v: up)
  m.join first.corners, CapAcross, CapUp
  m.relax first
  m.look = CapInsideLook
  let inner = m.corners.len
  for i in first.corners..<inner:
    let c = m.corners[i]
    let y = c.p[1] - 0.012
    m.add Corner(p: [c.p[0] * 0.93, y, CapAt[2] + (c.p[2] - CapAt[2]) * 0.93], n: -c.n, h: y,
      open: 0.5)
  m.join inner, CapAcross, CapUp, flip = true
  m.look = BootBrassLook
  bolt m, [0.0, 0.44, CapAt[2] + long * 0.42], [0.0, 1, 0.45], 0.065, n = 16

proc leadBoots*(): Shape =
  let outwards = frame([0.0, 0, 0], [0.0, TurnedOut, 0])
  var m = newMesh()
  m.placed outwards:
    for (back, front) in [(-0.33, 0.19), (0.21, 0.66)]:
      let sole = Footprint(isPlate: true, back: back, front: front)
      m.layers sole, PlateLook, [[0.05, 0], [0.98, 0], [1.0, 0.14], [0.95, SoleTop]]
      m.layers sole, PlateLook, [[0.95, SoleTop], [0.6, SoleTop + 0.004]]
    m.layers Footprint(), UpperLook, [[1.06, SoleTop], [1.04, 0.26], [0.9, 0.36], [0.05, 0.41]]
    m.look = ShaftLook
    lathe m, @[[LeadWide * 0.96, 0.2], [LeadWide * 0.92, LeadTop * 0.8],
      [LeadWide * 0.98, LeadTop]], 36, on = frame([0.0, 0, ShaftAhead])
    m.look = BootBrassLook
    band m, ovalTrack(LeadWide * 0.98), 0.05, 0.042, 36, 10, on = frame([0.0, LeadTop, ShaftAhead])
    for (x, z) in [(1.0, 0.54), (-1.0, 0.54), (1.0, -0.22), (-1.0, -0.22)]:
      bolt m, [x * LeadWide * 1.2, SoleTop, z], Up, 0.055, n = 16
  m.moving 1:
    m.placed outwards: m.toecap
  m.moving 2:
    m.placed outwards:
      m.look = SockLook
      let sock = m.corners.len
      ball m, [0.0, 0.27, CapAt[2] + 0.1], [0.165, 0.12, 0.24], 30, [0.0, 0, 1]
      for i in sock..<m.corners.len: m.corners[i].u = m.corners[i].p[2]
      m.look = ToeLook
      ball m, [0.05, 0.32, LeadTip], [0.1, 0.095, 0.12], 24
  let hinge = outwards * [0.0, 0.0, CapAt[2]]
  result = m.shape(partBones([hinge + [0.0, CapAt[1], 0], hinge + [0.0, SoleTop, 0]]))

# -----------------------------------------------------------------------------
# The glove

proc glove*(): Shape =
  var m = newMesh(PalmLook)
  ball m, [0.02, -0.02, 0.1], [0.27, 0.19, 0.29], 16, [0.0, 0, 1]
  m.look = FingerLook
  tube m, @[[-0.12, 0.0, 0.26], [-0.125, 0.02, 0.58], [-0.11, 0.05, 0.86]], 0.125, 10, 3
  m.look = ThumbLook
  tube m, @[[-0.17, -0.02, 0.02], [-0.34, 0.0, 0.14], [-0.4, 0.03, 0.32]], 0.105, 9, 4
  for (i, x) in [(0, 0.045), (1, 0.165), (2, 0.27)]:
    m.look = KnuckleLook
    m.look.piece += i
    ball m, [x, -0.015, 0.345 - float64(i) * 0.045], [0.085, 0.125, 0.135], 10, [0.0, 0, 1]
  m.look = CuffLook
  band m, ovalTrack(0.19, 0.16), 0.06, 0.065, 14, 6, on = frame([0.02, 0.04, -0.17], [-58.0, 0, 0])
  result = m.shape

proc at(h: Hand; x, y: float64): float64 =
  let palm = toTaper(x, y, [-0.1, -0.12], [0.12, -0.12], 0.3, 0.3)
  let pointing = toTaper(x, y, [-0.22, 0.05], [-0.22, 0.72], 0.125, 0.125)
  let thumb = toTaper(x, y, [-0.22, -0.15], [-0.55, 0.16], 0.12, 0.11)
  var folded = Inf
  for (across, long) in [(0.0, 0.22), (0.17, 0.17), (0.33, 0.12)]:
    folded = min(folded, toTaper(x, y, [across, 0], [across, long], 0.09, 0.09))
  result = joined(joined(folded, palm, 0.04), min(pointing, thumb), 0.05)

proc glovePrint*(): Shape =
  ## With a moon cut out of the palm.
  var m = newMesh(ink(0, 1))
  var outline = traced(Hand(), -0.85, -0.6, 0.6, 1, 0.045)
  outline.add moon(0.15, 0.5, 16).moved(0.02, -0.14, 30)[0]
  plate m, outline, 0.05, 0.03, steps = 1, on = looking([0.0, 0, 0], Up, [0.0, 0, 1])
  result = m.shape
