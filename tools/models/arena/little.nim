## Small things in the arena: a gong, the slug and the coil it carries, and the petal
## of a vent.

import ../../../gfx/shapes
import ".."/[forms, meshes, outlines, vectors]
import measures

const
  ShellAxis: V = [0.55, 0.84, 0.0]
  ShellR = 0.245
  ShellTurns = 2.6

# -----------------------------------------------------------------------------
# The gong

proc gong*(): Shape =
  let (Foot, Bowl, Skin, Boss) = (0, 1, 2, 3)
  var m = newMesh(ink(Foot, 0))
  lathe m, @[[0.8, 0.0], [0.8, 0.16], [0.7, 0.26], [0.56, 0.3], [0.5, 0.42]], 60, round = 0.03,
    floor = 0
  m.look.ink = Bowl
  lathe m, @[[0.44, 0.4], [0.6, 0.44], [0.84, 0.66], [0.97, 0.92], [1.0, 1.1], [0.985, 1.24],
    [0.95, 1.33]], 84
  lathe m, @[[0.95, 1.33], [0.965, 1.37], [0.94, 1.405], [0.885, 1.4], [0.86, 1.365]], 84,
    round = 0.012, fine = 0.5
  m.look.ink = Skin
  lathe m, @[[0.86, 1.365], [0.84, 1.33], [0.62, 1.27], [0.4, 1.255], [0.34, 1.26]], 84
  m.look.ink = Boss
  lathe m, @[[0.34, 1.255], [0.33, 1.33], [0.24, 1.42], [0.12, 1.46], [0.001, 1.47]], 48
  result = shape(m)

# -----------------------------------------------------------------------------
# The slug and its shell

func coilAway(t: float64): float64 = ShellR * pow(0.4, t * ShellTurns)
  ## How far from the shell's axis.

proc coilWidth(t: float64; k: Kept): float64 = coilAway(t) * 0.6

proc coil*(): Shape =
  let steps = 96
  let axis = unit(ShellAxis)
  let x: V = [0.0, 0.0, 1.0]
  let y = cross(axis, x)
  var path: seq[V] = @[]
  for i in 0..steps:
    let t = float64(i) / float64(steps)
    let turn = 2.5 + t * ShellTurns * Tau
    let r = coilAway(t)
    path.add [-0.05, 0.34, -0.06] + axis * (0.2 * (1 - r / ShellR)) +
      (x * (cos(turn) * r) + y * (sin(turn) * r))
  var m = newMesh(look(Coil, SnailPart))
  tube m, path, curve(coilWidth), 22, steps, round = true
  result = shape(m)

proc slugWidth(t: float64; k: Kept): float64 =
  mix(0.02, 0.15, min(1, t * 2.4)) * (if t > 0.72: mix(1, 0.72, (t - 0.72) / 0.28) else: 1.0) *
    (1 + 0.05 * sin(t * 40))

proc narrowing(t: float64; k: Kept): float64 = mix(k.numbers[0], k.numbers[1], t)

proc slug*(): Shape =
  var m = newMesh(look(Snail, SnailPart))
  tube m, @[[0.0, 0.02, -0.66], [0.0, 0.045, -0.42], [0.0, 0.07, -0.1], [0.0, 0.07, 0.22],
    [0.0, 0.12, 0.42], [0.0, 0.19, 0.55]], curve(slugWidth), 22, 40, 0.62, round = true
  for side in [1.0, -1.0]:
    tube m, @[[side * 0.045, 0.22, 0.56], [side * 0.085, 0.34, 0.63], [side * 0.14, 0.45, 0.66]],
      curve(narrowing, @[0.024, 0.015]), 10, 8, ends = OpenEnds
    ball m, [side * 0.146, 0.465, 0.664], 0.042, 14
    tube m, @[[side * 0.04, 0.17, 0.62], [side * 0.075, 0.16, 0.72]],
      curve(narrowing, @[0.02, 0.012]), 6, 4
  result = shape(m)

# -----------------------------------------------------------------------------
# The petal

func slat(inner, outer, gap: float64; steps: int): Loop =
  ## An eighth of a ring, `gap` smaller on both sides.
  func place(r, gap, share: float64): Spot =
    let turn = share * (PI / 8 - gap / r)
    [sin(turn) * r, -cos(turn) * r]
  result = @[]
  for i in 0..steps: result.add place(outer, gap, float64(i) / float64(steps) * 2 - 1)
  let back = max(1, steps - 2)
  for i in 0..back: result.add place(inner, gap, 1 - float64(i) / float64(back) * 2)

proc petal*(): Shape =
  var m = newMesh()
  plate m, @[slat(0.25, VentR, 0.018, 5), slat(0.41, 0.58, 0.075, 3), slat(0.68, 0.85, 0.075, 4),
    slat(0.95, 1.12, 0.075, 4)], 0.034, 0.014, steps = 1,
    on = frame([0.0, 0.066, 0.0], [-90.0, 0.0, 0.0])
  result = shape(m)
