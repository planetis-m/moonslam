## Khep's body: a scarab in bronze and gold with four arms, wing cases that open, and
## the moon's horn and disc over the mask.

import ../../../rig/heroes/khep_figure
import ".."/[clay, forms, outlines]

type
  Paint {.pure.} = enum
    Bronze, Gold, Enamel, Team, Ivory, Dark, Leather, Glass, White

  CaseLine {.pure.} = enum
    ## Lines down a wing case.
    Middle, Inner, Outline

  WingCase = object
    ## The cloth of one: across from the middle to the brim, and down.

  Wing = object

  Saddle = object

  Sash = object

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  TrunkLook = look(Bronze, 1)
  BackLook = look(Dark, 2)
  SaddleLook = look(Bronze, 3)
  TrimLook = look(Gold, 4)
  CaseLook = look(Enamel, 5)
  LiningLook = look(Dark, 6)
  BrimLook = look(Team, 7)
  WireLook = look(Gold, 8)
  WingLook = look(Glass, 9)
  PauldronLook = look(Team, 10)
  PlateLook = look(Bronze, 10)
  JointLook = look(Dark, 11)
  KneeLook = look(Gold, 11)
  GauntletLook = look(Bronze, 12)
  ClawLook = look(Ivory, 13)
  HandLook = look(Bronze, 14)
  ThinArmLook = look(Bronze, 15)
  CuffLook = look(White, 16)
  GloveLook = look(White, 17)
  BeltLook = look(Leather, 18)
  BuckleLook = look(Gold, 19)
  SashLook = look(Team, 20)
  TagLook = look(White, 21)
  MarbleLook = look(Dark, 22)
  ThighLook = look(Bronze, 23)
  ShinLook = look(Bronze, 24)
  HookLook = look(Ivory, 25)
  NeckLook = look(Bronze, 26)
  HoodLook = look(Enamel, 27)
  MaskLook = look(Gold, 28)
  BandLook = look(Gold, 29)
  RayLook = look(Gold, 30)
  HornLook = look(Ivory, 31)
  DiscLook = look(Gold, 32)
  FeelerLook = look(Dark, 33)
  BeardLook = look(Enamel, 34)
  StringLook = look(Dark, 35)
  PencilLook = look(Gold, 36)
  BossLook = look(Gold, 37)

  Mirror = Frame(x: [-1.0, 0.0, 0.0], y: [0.0, 1.0, 0.0], z: [0.0, 0.0, 1.0],
    at: [0.0, 0.0, 0.0])

  CaseWide = 0.88
  CaseLong = 1.42
  BrimWide = 0.17
  CaseLean = 33 * (PI / 180)   ## of its top
  CaseBend = (64 * (PI / 180) - CaseLean) / CaseLong
  CaseAcross = 25
  CaseDown = 44

  SaddleTurn = 80 * (PI / 180)

  Fingers: array[3, array[3, V]] = [
    [[-0.042, -0.285, 0.07], [-0.05, -0.4, 0.086], [-0.1, -0.468, 0.066]],
    [[-0.022, -0.283, -0.03], [-0.032, -0.402, -0.04], [-0.086, -0.475, -0.054]],
    [[-0.026, -0.24, -0.116], [-0.031, -0.336, -0.145], [-0.078, -0.4, -0.151]]]
  Thumb: array[3, V] = [[-0.066, -0.165, 0.096], [-0.134, -0.262, 0.172],
    [-0.148, -0.336, 0.182]]
  PalmAt: V = [-0.018, -0.15, 0.008]
  SmallHand = 0.56             ## of the big one

  MarbleAt: V = [0.445, 0.585, 0.16]

proc tapering(t: float64; k: Kept): float64 = mix(k.numbers[0], k.numbers[1], pow(t, k.numbers[2]))

proc taper(first, last, late: float64): Curve = curve(tapering, @[first, last, late])

proc holdAlong(m: var Mesh; c: Clay; first: Bone; count: int; along: Field) =
  ## Bones that follow one another share the mesh: at 0 the first holds it, at 1 the next.
  for corner in mitems(m.corners):
    let far = within(along.at(corner.p), 0, float64(count - 1))
    let i = min(count - 2, int(floor(far)))
    let next = far - float64(i)
    corner.grip = grip([c.at(first + i), c.at(first + i + 1)], [1 - next, next])

# -----------------------------------------------------------------------------
# The back

func outline(share: float64): float64 =
  ## Half as wide as a wing case is, for a share of its length.
  CaseWide * pow(max(0, 1 - share), 0.62) * (0.66 + 2.0876 * share - 0.7657 * share * share) *
    (1 - 0.16 * exp(-share / 0.045))

func brim(y: float64): float64 = BrimWide * (0.4 + 0.6 * smooth(0, 0.34, y))

func outlineSlope(share: float64): float64 =
  (outline(min(1, share + 0.004)) - outline(share - 0.004)) / (0.008 * CaseLong)

func innerEdge(y: float64): float64 =
  ## Where the brim begins.
  max(0.004, outline(y / CaseLong) - brim(y) * size(1, outlineSlope(y / CaseLong)))

func onCase(x, y: float64; off = 0.0): V =
  ## The left case: `x` from the middle, `y` down it, `off` above its skin.
  let turn = CaseLean + CaseBend * y
  let inside = (outline(y / CaseLong) - x) / size(1, outlineSlope(y / CaseLong))
  let wide = brim(y)
  let dome = within((inside - wide) / 0.52)
  let edge = within((wide - inside) / wide)
  let high = 0.36 * (1 - (1 - dome) * (1 - dome)) * mix(0.35, 1, smooth(0, 0.4, y)) -
    0.16 * x * x - 0.05 * exp(-x / 0.045) * smooth(0, 0.25, dome) + 0.035 * edge * edge + off
  result = [x, 1.5 + (cos(turn) - cos(CaseLean)) / CaseBend + cos(turn) * high,
    -0.08 - (sin(turn) - sin(CaseLean)) / CaseBend - sin(turn) * high]

func down(share: float64; start = 0.0): float64 =
  mix(start, 0.9985 * CaseLong, 1 - pow(1 - share, 1.5))

func caseTop(across: float64): float64 = 0.25 * (1 - smooth(0.15, 0.8, across))
  ## How far down it begins: later near the middle.

func caseAside(across, y: float64): float64 =
  let edge = outline(y / CaseLong)
  let inner = max(innerEdge(y), mix(0.004, edge, 0.35))
  result = if across < 0.7: mix(0.004, inner, across / 0.7)
    else: mix(inner, edge, (across - 0.7) / 0.3)

proc spot(s: WingCase; u, v: float64): V =
  let y = down(v, caseTop(u))
  result = onCase(caseAside(u, y), y)

proc wingCase(m: var Mesh) =
  cloth m, WingCase(), CaseAcross, CaseDown, 0.045, along = true
  let sheet = CaseAcross * CaseDown
  for i in 0..<m.corners.len:
    let across = m.corners[i].u
    let y = down(m.corners[i].v, caseTop(across))
    m.corners[i].u = caseAside(across, y)
    # The shader takes what is beyond 5 for the lower side.
    m.corners[i].v = y + (if i >= sheet and i < 2 * sheet: 10.0 else: 0.0)

proc caseLine(m: var Mesh; line: CaseLine; r, off: float64; start = 0.0) =
  var path: seq[V] = @[]
  for i in 0..40:
    let y = down(0.02 + 0.965 * float64(i) / 40, start)
    let x = case line
      of Middle: 0.0
      of Inner: innerEdge(y)
      of Outline: outline(y / CaseLong)
    path.add onCase(x, y, off)
  tube m, path, r, 8, 64

proc spot(s: Wing; u, v: float64): V =
  let y = 0.26 + 0.87 * v
  let wide = 0.38 * pow(sin(PI * pow(mix(0.05, 0.985, v), 1.35)), 0.6)
  result = onCase(0.035 + 0.05 * (1 - v) + wide * u, y, -0.066 - 0.02 * u)

proc bothSides(c: var Clay; left: Bone; m: Mesh) =
  ## The right one is the left one in a mirror.
  c.exact left, m
  var other = newMesh()
  other.append m, Mirror
  c.exact left + 1, other

proc wings(c: var Clay) =
  c.part CaseLook
  var shell = newMesh()
  wingCase shell
  c.bothSides CaseL, shell
  c.part WireLook
  var wire = newMesh()
  caseLine wire, Inner, 0.019, 0.026
  c.bothSides CaseL, wire
  c.part BrimLook
  var rim = newMesh()
  caseLine rim, Outline, 0.034, 0.002
  c.bothSides CaseL, rim
  c.part LiningLook
  c.fit CaseL: caseLine m, Middle, 0.02, -0.045, caseTop(0)
  c.part WingLook
  var wing = newMesh()
  cloth wing, Wing(), 11, 26, 0.012, along = true, inside = 1
  c.bothSides WingL, wing

# -----------------------------------------------------------------------------
# The trunk

func onSaddle(u, v: float64): V =
  let side = within(u * 2 - 1, -0.998, 0.998)
  let turn = side * SaddleTurn
  let top = (cos(turn) - cos(SaddleTurn)) / (1 - cos(SaddleTurn))
  let x = 0.62 * sin(turn) / sin(SaddleTurn)
  let ends = pow(1 - pow(abs(side), 5), 0.5)
  let nape = x / 0.11
  let front = mix(0.27, 0.05, pow(top, 0.8))
  let back = mix(-0.11, -0.35, pow(top, 0.7)) - 0.13 * exp(-(nape * nape))
  let z = mix(mix(front, back, 0.5), mix(front, back, v), ends)
  let far = z + 0.1
  let bow = 2 * v - 1
  result = [x, mix(1.26, 1.68, pow(top, 0.9)) - (if far > 0: 4.5 else: 1.6) * far * far * top -
    0.05 * bow * bow * (1 - top), z]

proc spot(s: Saddle; u, v: float64): V =
  onSaddle(0.5 - 0.5 * cos(PI * mix(u, 0.5 - 0.5 * cos(PI * u), -0.5)), v)

proc saddle(c: var Clay) =
  c.part SaddleLook
  c.fit Chest: cloth m, Saddle(), 56, 18, 0.05, along = true
  c.part TrimLook
  c.fit Chest:
    var line: seq[V] = @[]
    for i in 0..<64: line.add onSaddle(0.5 - 0.5 * cos(PI * (float64(i) + 0.5) / 64), 1)
    for i in 0..<64: line.add onSaddle(1 - (0.5 - 0.5 * cos(PI * (float64(i) + 0.5) / 64)), 0)
    tube m, line, 0.024, 8, 88, closed = true
  c.part JointLook
  c.fit Chest: ball m, [0.0, 1.36, 0.02], [0.42, 0.2, 0.24], 28

proc trunk(c: var Clay) =
  c.part TrunkLook, towards([0.0, 1.0, 0.25]), res = Fine * 1.15
  c.egg Chest, [0.0, 1.14, 0.02], [0.46, 0.3, 0.33]
  c.egg Waist, [0.0, 0.88, -0.02], [0.42, 0.26, 0.33], k = 0.12
  c.egg Hips, [0.0, 0.66, -0.06], [0.33, 0.17, 0.26], k = 0.1

proc back(c: var Clay) =
  c.part BackLook, towards([0.0, 0.74, 0.67]), res = Fine * 1.5
  c.egg Chest, [0.0, 1.06, -0.3], [0.48, 0.4, 0.28], rot = [42.0, 0, 0]
  c.egg Waist, [0.0, 0.84, -0.42], [0.4, 0.42, 0.24], rot = [48.0, 0, 0], k = 0.12

proc spot(s: Sash; u, v: float64): V =
  let x = 2 * u - 1
  result = [mix(0.1, 0.15, v) * (1 - 2 * u), 0.7 - 0.4 * v, 0.285 + 0.05 * v - 0.02 * x * x]

proc downSash(p: V; k: Kept): float64 = smooth(0.62, 0.42, p[1])

proc beltAndSash(c: var Clay; skin: Solid; trunk: int) =
  c.part BeltLook
  c.fit Hips, trunk:
    strap m, skin, [0.0, 0.76, -0.05], [0.0, 1.0, 0.12], 0.065, 0.02, 80, 14, 0.01
  c.part BuckleLook
  c.fit Hips:
    lathe m, @[[0.105, -0.02], [0.112, 0.0], [0.105, 0.018], [0.085, 0.02], [0.07, 0.03],
      [0.03, 0.045], [0.001, 0.047]], 40, fine = 0.8,
      on = standing([0.0, 0.735, 0.315], [0.0, 0.1, 1.0])
  c.part SashLook
  var sash = newMesh()
  cloth sash, Sash(), 13, 25, 0.024, along = true
  sash.holdAlong c, Sash0, 2, field(downSash)
  c.exact sash

# -----------------------------------------------------------------------------
# Arms and legs

proc fingers(c: var Clay; hand: Bone; palm: V; size: float64; thick: array[6, float64];
    soft: array[4, float64]) =
  ## `thick`: a finger at its three joints, then the thumb. `soft`: how both links of a
  ## finger melt, then those of the thumb.
  let (mitt, thumb) = (hand + 1, hand + 2)
  for f in Fingers:
    let (a, b, tip) = (f[0] * size + palm, f[1] * size + palm, f[2] * size + palm)
    c.limb mitt, a, b, thick[0], thick[1], k = soft[0]
    c.limb mitt, b, tip, thick[1], thick[2], k = soft[1]
  let (a, b, tip) = (Thumb[0] * size + palm, Thumb[1] * size + palm, Thumb[2] * size + palm)
  c.limb thumb, a, b, thick[3], thick[4], k = soft[2]
  c.limb thumb, b, tip, thick[4], thick[5], k = soft[3]

proc arm(c: var Clay; upper: Bone) =
  let (fore, hand) = (upper + 1, upper + 2)
  let elbow = -float64(KhepShape.arms[0].upper)
  let wrist = elbow - float64(KhepShape.arms[0].fore)
  let palm: V = [0.0, wrist, 0.0]
  c.framed c.hang(upper, fore):
    c.part JointLook
    c.fit fore: ball m, [0.0, elbow, 0.0], 0.1, 22
    c.fit upper:
      ball m, [0.0, 0.0, 0.0], 0.2, 26
      lathe m, @[[0.082, elbow], [0.084, elbow + 0.06], [0.084, -0.1]], 24, fine = 0.5
    c.part PauldronLook
    c.fit upper:
      lathe m, @[[0.225, -0.075], [0.236, -0.045], [0.232, 0.03], [0.205, 0.11], [0.145, 0.175],
        [0.07, 0.207], [0.001, 0.214]], 46, fine = 0.75
    c.part PlateLook
    c.fit upper:
      lathe m, @[[0.09, elbow + 0.048], [0.118, elbow + 0.054], [0.126, elbow + 0.1],
        [0.124, -0.15], [0.1, -0.05]], 36, fine = 0.8
    c.part GauntletLook
    c.fit fore:
      lathe m, @[[0.09, wrist + 0.005], [0.122, wrist + 0.01], [0.152, wrist + 0.09],
        [0.168, wrist + 0.2], [0.164, wrist + 0.28], [0.138, elbow - 0.05],
        [0.12, elbow - 0.03], [0.1, elbow - 0.036]], 44, fine = 0.65
    c.part TrimLook
    c.fit upper: band m, ovalTrack(0.226), 0.02, 0.022, 44, 8, on = frame([0.0, -0.07, 0.0])
    c.fit fore:
      band m, ovalTrack(0.118), 0.022, 0.034, 40, 10, 0.8, on = frame([0.0, wrist + 0.02, 0.0])
    c.part ClawLook
    c.fit fore:
      for (y, x, long) in [(elbow - 0.09, 0.13, 0.13), (elbow - 0.165, 0.15, 0.15),
          (elbow - 0.24, 0.135, 0.12)]:
        tube m, @[[x - 0.03, y, -0.01], [x + long * 0.45, y - 0.012, -0.015],
          [x + long, y - 0.06, -0.02]], taper(0.045, 0.006, 1.2), 14, 9
    c.part HandLook, towards(Up), pen = 0.55, res = Fine * 0.9
    c.egg hand, PalmAt + palm, [0.13, 0.165, 0.155], rot = [3.0, 0, -8]
    c.can hand, [0.0, wrist - 0.04, 0.0], 0.05, 0.11, 0.14, 0.02, k = 0.04
    c.fingers hand, palm, 1, [0.067, 0.064, 0.056, 0.067, 0.06, 0.053],
      [0.026, 0.014, 0.035, 0.014]
    c.part BossLook
    c.fit hand:
      lathe m, @[[0.09, -0.04], [0.096, 0.0], [0.09, 0.018], [0.072, 0.022], [0.045, 0.034],
        [0.001, 0.04]], 34, fine = 0.8,
        on = standing(palm + [0.1, -0.15, 0.012], [1.0, 0.06, 0.03])

proc thinArm(c: var Clay; upper: Bone) =
  ## One of the lower two, in white gloves.
  let (fore, hand) = (upper + 1, upper + 2)
  let elbow = -float64(KhepShape.arms[2].upper)
  let wrist = elbow - float64(KhepShape.arms[2].fore)
  let palm: V = [0.0, wrist, 0.0]
  c.framed c.hang(upper, fore):
    c.part ThinArmLook
    c.fit upper:
      ball m, [0.0, 0.0, 0.0], 0.075, 24
      tube m, @[[0.0, -0.03, 0.0], [0.0, elbow, 0.0]], 0.042, 20, round = true
    c.fit fore:
      lathe m, @[[0.034, wrist], [0.036, wrist + 0.03], [0.05, elbow - 0.05],
        [0.046, elbow - 0.02], [0.02, elbow]], 24
    c.part JointLook
    c.fit fore: ball m, [0.0, elbow, 0.0], 0.054, 24
    c.part CuffLook
    c.fit fore:
      band m, ovalTrack(0.046), 0.024, 0.026, 32, 10, on = frame([0.0, wrist + 0.022, 0.0])
    c.part GloveLook, towards(Up), pen = 0.5, res = Fine * 0.62
    c.egg hand, PalmAt * SmallHand + palm, [0.066, 0.085, 0.078], rot = [3.0, 0, -8]
    c.fingers hand, palm, SmallHand, [0.036, 0.034, 0.03, 0.036, 0.032, 0.028],
      [0.014, 0.008, 0.018, 0.008]

proc towardsToe(p: V; k: Kept): float64 = smooth(0.05, 0.2, p[2] - k.numbers[0])

proc leg(c: var Clay; thigh: Bone; s: float64) =
  let (shin, foot) = (thigh + 1, thigh + 2)
  let ankle = float64(KhepShape.leg.ankle)
  let knee = -float64(KhepShape.leg.thigh)
  let low = knee - float64(KhepShape.leg.shin)
  let hip: V = [float64(KhepShape.legs[0].wide) * s, 0.0, float64(KhepShape.legs[0].front)]
  c.framed c.hang(thigh, shin):
    c.part ThighLook
    c.fit thigh:
      lathe m, @[[0.08, knee + 0.01], [0.112, knee + 0.025], [0.142, knee + 0.1], [0.15, -0.03],
        [0.13, 0.05], [0.07, 0.1]], 44, fine = 0.8
    c.part KneeLook
    c.fit shin: ball m, [0.0, knee, 0.0], 0.095, 28
    c.part ShinLook
    c.fit shin:
      lathe m, @[[0.05, low + 0.012], [0.07, low + 0.02], [0.076, low + 0.06],
        [0.098, knee - 0.05], [0.104, knee - 0.02], [0.09, knee - 0.005]], 38, fine = 0.8
    c.part JointLook
    c.fit foot: ball m, [0.0, low, 0.0], 0.06, 20
  c.part HookLook
  let toes: array[3, array[4, V]] = [
    [[0.02, ankle - 0.03, 0.0], [0.075, ankle + 0.01, 0.13], [0.112, 0.11, 0.28],
      [0.1, 0.013, 0.375]],
    [[-0.02, ankle - 0.03, 0.0], [-0.045, ankle, 0.14], [-0.072, 0.1, 0.29], [-0.06, 0.013, 0.38]],
    [[0.0, ankle - 0.04, -0.01], [0.01, ankle - 0.02, -0.11], [0.012, 0.08, -0.2],
      [0.01, 0.013, -0.235]]]
  var hooks = newMesh()
  for toe in toes:
    var line: seq[V] = @[]
    for p in toe: line.add hip + [p[0] * s, p[1], p[2]]
    tube hooks, line, taper(0.056, 0.012, 1.4), 14, 14
  hooks.holdAlong c, foot, 2, field(towardsToe, @[hip[2]])
  c.exact hooks

# -----------------------------------------------------------------------------
# The head

proc neck(c: var Clay) =
  c.part JointLook
  c.fit Neck: tube m, @[[0.0, 1.26, 0.12], [0.0, 1.6, 0.32]], 0.17, 36, round = true
  c.part NeckLook
  c.fit Neck:
    for (y, z, r) in [(1.34, 0.2, 0.235), (1.41, 0.24, 0.215)]:
      band m, ovalTrack(r), 0.03, 0.045, 44, 10, 0.8, on = frame([0.0, y, z], [22.0, 0, 0])

proc face(c: var Clay) =
  c.part HoodLook, towards([1.0, 0.0, 0.0])
  c.egg Head, [0.0, 1.8, 0.28], [0.41, 0.37, 0.41]
  for s in [1.0, -1.0]:
    c.slab Head, [0.34 * s, 1.47, 0.35], [0.085, 0.27, 0.1], 0.07, rot = [4.0, -12 * s, 10 * s],
      k = 0.14
  c.egg Head, [0.0, 1.62, 0.86], [0.315, 0.5, 0.4], k = 0.02, melt = Cuts
  c.part MaskLook, towards([0.1, 1.0, 0.2]), pen = 0.5, res = Fine * 0.85
  c.egg Head, [0.0, 1.67, 0.44], [0.315, 0.41, 0.29]
  c.egg Head, [0.0, 1.32, 0.53], [0.17, 0.19, 0.2], k = 0.16
  for s in [1.0, -1.0]:
    c.ball Head, [0.17 * s, 1.55, 0.56], 0.12, k = 0.12
    c.limb Head, [0.05 * s, 1.81, 0.69], [0.24 * s, 1.84, 0.58], 0.03, 0.03, k = 0.06
  c.limb Head, [0.0, 1.8, 0.7], [0.0, 1.545, 0.825], 0.024, 0.054, k = 0.05
  c.egg Head, [0.0, 1.49, 0.722], [0.075, 0.05, 0.05], k = 0.04

func dome(x, y: float64): float64 = sqrt(max(0, 1 - x * x - y * y))

func onBrow(turn: float64): V =
  ## Where the face is cut out of the hood.
  func hood(x, y: float64): float64 = 0.28 + 0.41 * dome(x / 0.41, (y - 1.8) / 0.37)
  func cut(x, y: float64): float64 = 0.86 - 0.4 * dome(x / 0.315, (y - 1.62) / 0.5)
  var (low, high) = (0.1, 0.52)
  for i in 0..<24:
    let r = (low + high) / 2
    let (x, y) = (sin(turn) * r, 1.66 + cos(turn) * r)
    if hood(x, y) > cut(x, y): low = r
    else: high = r
  let (x, y) = (sin(turn) * low, 1.66 + cos(turn) * low)
  result = [x, y, hood(x, y)]

proc brow(c: var Clay) =
  c.part BandLook
  c.fit Head:
    var line: seq[V] = @[]
    for i in 0..32: line.add onBrow(radians((float64(i) / 32 - 0.5) * 190))
    tube m, line, 0.03, 16, 56
  c.part RayLook
  c.fit Head:
    for i in 0..<6:
      let turn = radians((float64(i) - 2.5) * 21)
      let long = 0.12 + 0.03 * cos(turn * 2)
      lathe m, @[[0.036, -0.02], [0.038, 0.02], [0.031, long * 0.55], [0.018, long * 0.9],
        [0.008, long], [0.001, long + 0.003]], 20,
        on = standing(onBrow(turn), unit([sin(turn), cos(turn), 0.35]))
  c.part PencilLook
  c.fit Head:
    lathe m, @[[0.001, -0.25], [0.027, -0.248], [0.031, -0.226], [0.031, 0.16], [0.007, 0.262],
      [0.001, 0.265]], 18, round = 0.005, on = standing([-0.424, 1.8, 0.4], [0.1, -0.16, 1.0])

func onHorn(share: float64): V =
  ## From one tip of the moon to the other.
  let side = 1 - 2 * share
  let turn = radians(side * 142)
  let r = side * side
  result = [0.8 * sin(turn), 2.53 - 0.41 * cos(turn), 0.2 + 0.26 * r + 0.4 * r * r]

proc hornThick(t: float64; k: Kept): float64 = 0.01 + 0.112 * pow(max(0, sin(PI * t)), 0.75)

proc hornAndDisc(c: var Clay) =
  let disc = c.where(Disc)
  c.part HornLook
  c.fit Head:
    var line: seq[V] = @[]
    for i in 0..24: line.add onHorn(float64(i) / 24)
    tube m, line, curve(hornThick), 26, 60, round = true
  c.part BandLook
  c.fit Head:
    band m, ovalTrack(0.12), 0.026, 0.075, 48, 12, 0.7, on = standing(onHorn(0.5), [1.0, 0.0, 0.0])
    tube m, @[onHorn(0.5), disc - [0.0, 0.03, 0.0]], 0.02, 12
  c.part DiscLook
  c.fit Disc:
    lathe m, @[[0.001, -0.034], [0.196, -0.034], [0.236, -0.041], [0.262, -0.034], [0.276, 0.0],
      [0.262, 0.034], [0.236, 0.041], [0.207, 0.03], [0.104, 0.039], [0.001, 0.041]], 50,
      fine = 0.75, on = standing(disc, [0.0, sin(PI / 3), cos(PI / 3)])

proc feelerThick(t: float64; k: Kept): float64 =
  mix(0.03, 0.038, smooth(0, 0.25, t)) * mix(1, 0.36, smooth(0.2, 1, t))

proc alongFeeler(p: V; k: Kept): float64 = (abs(p[0]) - 0.1) / 0.18

proc feelers(c: var Clay) =
  c.part FeelerLook
  for (first, s) in [(FeelerL0, 1.0), (FeelerR0, -1.0)]:
    let line = spline(@[[0.018 * s, 1.462, 0.762], [0.11 * s, 1.418, 0.762],
      [0.25 * s, 1.405, 0.71], [0.4 * s, 1.475, 0.64], [0.5 * s, 1.6, 0.58]], 24)
    let tip = line[24]
    var feeler = newMesh()
    tube feeler, line, curve(feelerThick), 14, 34
    for turn in [-30.0, 0.0, 30.0]:
      let way = unit([0.3 * s + sin(radians(turn)) * 0.6 * s, 1.0, -0.1])
      lock feeler, bezier(tip, tip + way * 0.055, tip + way * 0.11, tip + way * 0.17), 0.035,
        [0.0, 0.0, 1.0], petalLike(), 0.5, nu = 10, nv = 9
    feeler.holdAlong c, first, 3, field(alongFeeler)
    c.exact feeler

proc downBeard(p: V; k: Kept): float64 = smooth(1.1, 0.98, p[1])

proc beard(c: var Clay) =
  c.part BeardLook
  var beard = newMesh()
  tube beard, @[[0.0, 1.2, 0.665], [0.0, 1.09, 0.7], [0.0, 0.98, 0.725], [0.0, 0.89, 0.775]],
    taper(0.038, 0.056, 1), 24, 32, round = true
  beard.holdAlong c, Beard0, 2, field(downBeard)
  c.exact beard

# -----------------------------------------------------------------------------
# What hangs from the belt

proc charm(c: var Clay) =
  c.part StringLook
  c.fit Charm:
    tube m, @[[0.33, 0.77, 0.2], [0.365, 0.7, 0.245], [0.405, 0.6, 0.28]], 0.008, 6, 10
    tube m, @[[0.36, 0.77, 0.13], [0.41, 0.7, 0.16], [0.435, 0.645, 0.165]], 0.008, 6, 10
  c.part TagLook
  c.fit Charm:
    let tag: Loop = @[[-0.072, -0.115], [0.072, -0.115], [0.072, 0.075], [0.032, 0.118],
      [-0.032, 0.118], [-0.072, 0.075]]
    plate m, @[tag, moved(oval(0.013, 12), 0, 0.085)[0]], 0.009, 0.006,
      on = looking([0.4, 0.51, 0.27], [0.62, 0.08, 1.0], [0.12, 1.0, 0.0])
  c.part MarbleLook
  c.fit Charm: ball m, MarbleAt, 0.062, 28
  c.part WireLook
  c.fit Charm:
    for turn in [0.0, 90.0]:
      band m, ovalTrack(0.063), 0.007, 0.008, 28, 6, on = frame(MarbleAt, [90.0, turn, 0])

proc khepBody*(): Shape =
  var c = initClay(KhepShape, Fine, 0.07, 0.05, @[{UpperL..ThumbL, UpperR..ThumbR},
    {UpperL2..ThumbL2, UpperR2..ThumbR2}, {CaseL, CaseR}, {WingL, WingR},
    {FeelerL0..Sash1, Charm}])
  c.trunk
  let (skin, trunk) = (c.skin, c.last)
  c.back
  c.saddle
  c.wings
  c.arm UpperL
  c.arm UpperR
  c.thinArm UpperL2
  c.thinArm UpperR2
  c.leg ThighL, 1
  c.leg ThighR, -1
  c.beltAndSash skin, trunk
  c.neck
  c.face
  c.brow
  c.hornAndDisc
  c.feelers
  c.beard
  c.charm
  result = c.shape
