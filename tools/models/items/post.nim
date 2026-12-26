## What comes with the post: the letter and the bag that sends it back, and the
## eviction notice with its boot.

import pieces

type
  SenderPaint {.pure.} = enum
    Leather, Brass, Paper, Wax, Dark, Lining

  NoticePaint {.pure.} = enum
    Paper, Backing, Board, Post, Brass

  BootPaint {.pure.} = enum
    Leather, Sole, Trim, Lace, Brass

  EnvelopeStrap = object
    side: float64              ## 1 on the left, -1 on the right

  EnvelopeFlap = object

  Sheet = object
    ## The notice's paper, with a corner that curls.

template look(paint: SenderPaint; pattern: Pattern): Ink = ink(ord(paint), pattern)
template look(paint: NoticePaint; part: int): Ink = ink(ord(paint), part)
template look(paint: BootPaint; part: int): Ink = ink(ord(paint), part)

const
  EnvelopeLook = look(SenderPaint.Paper, Lid)
  EnvelopeStrapLook = look(SenderPaint.Leather, Plain)
  EnvelopeBrassLook = look(SenderPaint.Brass, Plain)
  FlapLook = look(SenderPaint.Paper, Plain)
  LiningLook = look(Lining, Plain)
  SealLook = look(Wax, Plain)
  LetterLook = look(SenderPaint.Paper, Letter)

  BoardLook = look(Board, 1)
  PaperLook = look(NoticePaint.Paper, 2)
  BackingLook = look(Backing, 3)
  PinLook = look(NoticePaint.Brass, 4)
  PostLook = look(Post, 5)

  SoleLook = look(BootPaint.Sole, 1)
  FootLook = look(BootPaint.Leather, 2)
  ShaftLook = look(BootPaint.Leather, 3)
  CapLook = look(Trim, 4)
  CollarLook = look(Trim, 5)
  HollowLook = look(BootPaint.Sole, 6)
  TongueLook = look(Trim, 7)
  LaceLook = look(Lace, 8)
  EyeletLook = look(BootPaint.Brass, 9)

  BagWide = 0.4
  BagHigh = 0.28
  BagAt = -0.4
  BagHalf = 0.075
  FlapLong = BagHigh * 1.12
  BagTop = BagAt + BagHigh     ## where the flap is sewn on

  LetterWide = 0.21
  LetterHigh = 0.145

  MarkAt = -0.32
  ArrowStart = 0.92 * Tau
  ArrowTurn = 0.72 * Tau
  ArrowTip = 0.12 * Tau

  Hinge: V = [0.0, 0.44, -0.045]
  BoardUp: V = [0.0, 0.88, -0.47]
  BoardAhead: V = [0.0, 0.47, 0.88]

  Tread: Loop = @[[-0.23, -0.6], [0.23, -0.6], [0.27, -0.34], [0.23, 0.02], [0.33, 0.5],
    [0.3, 0.86], [0.13, 1.06], [-0.13, 1.06], [-0.3, 0.86], [-0.33, 0.5], [-0.23, 0.02],
    [-0.27, -0.34]]
  Heel: Loop = @[[-0.24, -0.61], [0.24, -0.61], [0.27, -0.34], [0.24, -0.1], [-0.24, -0.1],
    [-0.27, -0.34]]
  Eyelets = [-0.34, -0.62, -0.9, -1.16]  ## how high

# -----------------------------------------------------------------------------
# Return to sender

proc spot(s: EnvelopeStrap; u, v: float64): V =
  [s.side * mix(BagWide * 0.86, 0.03, pow(sin(v * PI / 2), 1.4)), mix(BagTop - 0.06, 0.05, v),
    mix(0.09, 0, v) + (u - 0.5) * s.side * 0.11]

proc spot(f: EnvelopeFlap; u, v: float64): V =
  let half = BagWide * 0.985 * (1 - pow(v, 1.15)) + 0.05 * v
  result = [-(u - 0.5) * 2 * half, BagTop - 0.02 - v * FlapLong, 0.192 + 0.03 * sin(v * PI)]

proc sender*(): Shape =
  ## An envelope on two straps.
  var m = newMesh(EnvelopeLook)
  plate m, box(BagWide, BagHigh), BagHalf, BagHalf * 0.75, round = 0.06, steps = 4,
    on = frame([0.0, BagAt, 0.105])
  for s in [-1.0, 1.0]:
    m.look = EnvelopeStrapLook
    fabric m, EnvelopeStrap(side: s), 2, 12, 0.03
    m.look = EnvelopeBrassLook
    bolt m, [s * BagWide * 0.86, BagTop - 0.03, 0.09], [s * 0.3, 1.0, 0], 0.05, n = 16
  m.moving 1:
    m.look = FlapLook
    fabric m, EnvelopeFlap(), 9, 12, 0.03, back = LiningLook, dark = 1
    m.look = SealLook
    bolt m, [0.0, BagTop - FlapLong * 0.86, 0.215], [0.0, 0, 1], 0.1, n = 20
  result = m.shape(partBones([[0.0, BagTop - 0.02, 0.18]]))

proc senderLetter*(): Shape =
  var m = newMesh(LetterLook)
  plate m, box(LetterWide, LetterHigh), 0.018, 0.008, round = 0.012, steps = 1
  for c in mitems(m.corners):
    c.u = c.p[0]
    c.v = c.p[1]
  m.look = SealLook
  bolt m, [0.0, -0.015, 0.014], [0.0, 0, 1], 0.048, n = 16
  result = m.shape

proc wavyWidth(t: float64; k: Kept): float64 = 0.062 * (1 - 0.3 * t)

proc senderMark*(): Shape =
  ## A postmark: a ring with an arrow that turns back, and three waves.
  func onArrow(turn, r: float64): Spot = [MarkAt + r * sin(turn), r * cos(turn)]
  proc stamp(m: var Mesh; outline: seq[Loop]) =
    plate m, outline, 0.02, 0.01, steps = 1, back = false
  var m = newMesh(SealLook)
  m.stamp hoop(0.43, 0.115, 64).moved(MarkAt, 0)
  var arrow: seq[Spot] = @[]
  for i in 0..24: arrow.add onArrow(ArrowStart - float64(i) / 24 * ArrowTurn, 0.2)
  m.stamp stroke(arrow, level(0.05))
  m.stamp @[@[onArrow(ArrowTip - 0.5, 0.2), onArrow(ArrowTip + 0.42, 0.345),
    onArrow(ArrowTip + 0.42, 0.05)]]
  for y in [-0.25, 0.0, 0.25]:
    var wave: seq[Spot] = @[]
    for i in 0..32:
      let t = float64(i) / 32
      wave.add [0.14 + 0.72 * t, y + 0.06 * sin(t * PI * 4)]
    m.stamp stroke(wave, curve(wavyWidth))
  result = m.shape

# -----------------------------------------------------------------------------
# The eviction notice

proc spot(s: Sheet; u, v: float64): V =
  let (x, y) = (u * 2 - 1, v * 2 - 1)
  let curl = max(0, x - y - 0.9)
  result = [x * 0.235, y * 0.265, 0.034 + 0.01 * sin(x * 5 + y * 3) + 0.16 * curl * curl]

proc evictionNotice*(): Shape =
  var m = newMesh()
  m.moving 1:
    m.look = PostLook
    sweep m, boxRim(0.036, 0.036, 0.01), @[[0.0, -0.3, 0.1], Hinge], ends = flatEnds(0.012),
      up = [0.0, 0, 1]
  m.moving 2:
    m.placed looking([0.0, 0.5, -0.07], BoardUp, BoardAhead):
      m.look = BoardLook
      plate m, box(0.215, 0.235), 0.02, 0.01, steps = 1
      m.look = PaperLook
      cloth m, Sheet(), 11, 11, 0.014, along = true, back = BackingLook, inside = 0.7
      m.look = PinLook
      for x in [-0.17, 0.17]: bolt m, [x, 0.215, 0.045], [0.0, 0, 1], 0.024, n = 14
  var bones = partBones([[0.0, 0, 0], Hinge])
  bones[2].parent = 1
  result = m.shape(bones)

proc footWidth(t: float64; k: Kept): float64 = mix(0.285, 0.275, t) + 0.03 * sin(t * 3.1)

proc shaftWidth(t: float64; k: Kept): float64 = mix(0.27, 0.36, smooth(0.15, 1, t))

func instep(y: float64): float64 = -0.09 + mix(0.36, 0.3, smooth(-0.3, -1.3, y)) + 0.02
  ## How far ahead the shaft's front is.

proc laces(m: var Mesh) =
  m.look = LaceLook
  for i in 0..<Eyelets.len - 1:
    let (a, b) = (Eyelets[i], Eyelets[i + 1])
    let middle = (a + b) / 2
    for s in [-1.0, 1.0]:
      tube m, @[[-s * 0.17, a, instep(a) - 0.02], [0.0, middle, instep(middle) + 0.055],
        [s * 0.17, b, instep(b) - 0.02]], 0.03, 9, 8
  let knot = instep(-0.3)
  for s in [-1.0, 1.0]:
    tube m, @[[0.0, -0.3, knot + 0.05], [s * 0.14, -0.22, knot + 0.12],
      [s * 0.26, -0.3, knot + 0.1], [s * 0.18, -0.38, knot + 0.07],
      [0.0, -0.31, knot + 0.06]], 0.028, 9, 18
  m.look = EyeletLook
  for y in Eyelets:
    for s in [-1.0, 1.0]:
      lathe m, @[[0.045, 0], [0.045, 0.02], [0.02, 0.028], [0.001, 0.012]], 14, fine = 0.5,
        on = standing([s * 0.175, y, instep(y) - 0.045], [s * 0.5, 0.0, 1])

proc evictionBoot*(): Shape =
  var m = newMesh(SoleLook)
  plate m, @[Tread], 0.075, 0.03, round = 0.1, on = frame([0.0, -1.9, 0], [90.0, 0, 0])
  plate m, @[Heel], 0.09, 0.02, round = 0.06, on = frame([0.0, -2.04, 0], [90.0, 0, 0])
  m.look = FootLook
  tube m, @[[0.0, -1.58, -0.33], [0.0, -1.55, 0.02], [0.0, -1.64, 0.42], [0.0, -1.68, 0.66]],
    curve(footWidth), 34, 18
  m.look = ShaftLook
  tube m, @[[0.0, -1.56, -0.26], [0.0, -1.12, -0.16], [0.0, -0.58, -0.09], [0.0, -0.08, -0.07]],
    curve(shaftWidth), 34, 18, ends = OpenEnds
  m.look = CapLook
  ball m, [0.0, -1.67, 0.66], [0.315, 0.245, 0.37], 44, [0.0, 0, 1]
  m.look = CollarLook
  band m, ovalTrack(0.365), 0.05, 0.085, 48, 10, 0.6, on = frame([0.0, -0.1, -0.07])
  m.look = HollowLook
  lathe m, @[[0.34, -0.02], [0.3, -0.14], [0.001, -0.18]], 40, fine = 0.5,
    on = frame([0.0, 0, -0.07])
  m.look = TongueLook
  sweep m, boxRim(0.1, 0.02, 0.012), @[[0.0, -1.24, instep(-1.24) - 0.05],
    [0.0, -0.7, instep(-0.7)], [0.0, -0.02, instep(-0.02) + 0.02]], ends = flatEnds(0.01),
    up = [0.0, 0, 1]
  m.laces
  result = m.shape
