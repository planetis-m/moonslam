## The piano: on the back, on its way down, and the lid that comes off.

import pieces

type
  Paint {.pure.} = enum
    Lacquer, Ivory, Brass, Cord, Wood

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

const
  CaseLook = look(Lacquer, 1)
  LidLook = look(Lacquer, 2)
  KeybedLook = look(Lacquer, 3)
  KeysLook = look(Ivory, 4)
  CordLook = look(Cord, 5)
  WheelLook = look(Brass, 6)
  WheelWoodLook = look(Wood, 6)
  HookLook = look(Brass, 7)
  LegLook = look(Lacquer, 9)
  CastorLook = look(Brass, 9)

  Wing: Loop = @[[-0.42, 0.25], [-0.42, -0.28], [-0.39, -0.39], [-0.3, -0.45], [-0.18, -0.45],
    [-0.08, -0.38], [-0.02, -0.24], [0.1, -0.12], [0.27, -0.07], [0.38, 0], [0.42, 0.1],
    [0.42, 0.25]]              ## a grand piano from above
  WingMiddle = -0.08
  LidGrown = 1.05
  KeysWide = 0.365
  KeysLow = 0.275
  KeysHigh = 0.495
  CordAhead = 0.252
  WheelAt: V = [0.0, 0.2, 0.13]

func lidOutline(middle: float64): seq[Loop] =
  var l: Loop = @[]
  for p in Wing: l.add [p[0] * LidGrown, (p[1] - WingMiddle) * LidGrown + middle]
  result = @[l]

proc grand(m: var Mesh) =
  m.look = CaseLook
  plate m, @[Wing], 0.095, 0.02, round = 0.03, back = false, on = frame([0.0, 0, 0.105])
  m.look = LidLook
  plate m, lidOutline(WingMiddle), 0.017, 0.014, round = 0.03, back = false,
    on = frame([0.0, 0, 0.222])
  m.look = KeybedLook
  sweep m, boxRim(0.13, 0.075, 0.018), @[[-0.43, 0.385, 0.095], [0.43, 0.385, 0.095]],
    ends = flatEnds(0.016), up = [0.0, 0, 1]
  for s in [-1.0, 1.0]:
    sweep m, boxRim(0.125, 0.045, 0.014), @[[s * 0.398 - 0.032, 0.385, 0.195],
      [s * 0.398 + 0.032, 0.385, 0.195]], ends = flatEnds(0.012), up = [0.0, 0, 1]
  m.look = KeysLook
  plate m, box(KeysWide, (KeysHigh - KeysLow) / 2), 0.03, 0.012, steps = 1, back = false,
    on = frame([0.0, (KeysLow + KeysHigh) / 2, 0.185])

proc cords(m: var Mesh) =
  ## Across and along, with a knot where they meet.
  m.look = CordLook
  tube m, @[[-0.46, 0.06, 0.02], [-0.465, 0.05, 0.232], [-0.42, 0.045, CordAhead], [0.0, 0, 0.256],
    [0.42, 0.11, CordAhead], [0.455, 0.12, 0.222], [0.45, 0.12, 0.02]], 0.022, 8, 32, closed = true
  tube m, @[[-0.2, 0.53, 0.03], [-0.195, 0.53, 0.19], [-0.19, 0.27, CordAhead], [-0.17, 0, 0.258],
    [-0.21, -0.44, CordAhead], [-0.215, -0.48, 0.2], [-0.21, -0.47, 0.02]], 0.022, 8, 32,
    closed = true
  lathe m, @[[0.001, 0], [0.05, 0.005], [0.055, 0.03], [0.03, 0.05], [0.001, 0.055]], 14,
    fine = 0.5, on = frame([-0.175, 0.02, CordAhead], [90.0, 0, 0])

proc hookWidth(t: float64; k: Kept): float64 = 0.027 - 0.012 * t * t

proc pulley(m: var Mesh) =
  let on = frame(WheelAt, [90.0, 0, 0])
  m.look = WheelLook
  band m, ovalTrack(0.115), 0.028, 0.034, 32, 8, 0.5, on = on
  m.look = WheelWoodLook
  lathe m, @[[0.001, -0.026], [0.1, -0.026], [0.1, 0.026], [0.001, 0.026]], 32, round = 0.01,
    on = on
  sweep m, boxRim(0.028, 0.014, 0.008), @[[0.0, 0.4, 0.185], [0.0, 0.11, 0.185]],
    ends = flatEnds(0.006), up = [0.0, 0, 1]
  m.look = CordLook
  tube m, @[[-0.12, 0.44, 0.03], [-0.125, 0.22, 0.12], [-0.12, -0.02, 0.1], [-0.1, -0.3, 0.13],
    [-0.13, -0.5, 0.12]], 0.024, 8, 26
  tube m, @[[0.12, 0.2, 0.13], [0.125, 0.0, 0.11], [0.1, -0.14, 0.12]], 0.024, 8, 16
  m.look = HookLook
  tube m, @[[0.1, -0.12, 0.12], [0.1, -0.2, 0.12], [0.145, -0.255, 0.125], [0.115, -0.315, 0.13],
    [0.055, -0.295, 0.13], [0.045, -0.255, 0.13]], curve(hookWidth), 8, 20

proc piano*(): Shape =
  ## Tied up, with the pulley it hangs from.
  var m = newMesh()
  m.moving 1:
    m.grand
    m.cords
  m.moving 2: m.pulley
  result = m.shape(partBones([[0.0, 0, 0], [0.0, 0.42, 0.05]]))

proc fallenPiano*(): Shape =
  ## On its legs, with a stand for the notes.
  var m = newMesh()
  m.grand
  for (x, y) in [(-0.33, 0.3), (0.33, 0.3), (-0.27, -0.33)]:
    m.look = LegLook
    lathe m, @[[0.001, -0.335], [0.026, -0.33], [0.03, -0.29], [0.044, -0.24], [0.036, -0.21],
      [0.066, -0.13], [0.058, -0.05], [0.075, -0.03], [0.075, 0.03], [0.001, 0.03]], 24,
      on = frame([x, y, 0], [90.0, 0, 0])
    m.look = CastorLook
    ball m, [x, y, -0.355], 0.036, 14
  m.look = KeybedLook
  plate m, box(0.2, 0.085), 0.012, 0.01, steps = 1, on = frame([0.0, 0.235, 0.315], [62.0, 0, 0])
  result = m.shape

proc pianoLid*(): Shape =
  var m = newMesh(LidLook)
  plate m, lidOutline(0), 0.019, 0.014, round = 0.03
  m.look = HookLook
  for y in [-0.1, 0.22]:
    tube m, @[[-0.455, y - 0.05, 0.01], [-0.455, y + 0.05, 0.01]], 0.024, 12
  result = m.shape
