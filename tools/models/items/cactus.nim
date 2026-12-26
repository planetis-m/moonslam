## The cactus that is worn as a vest, and the spines it shoots.

import pieces

type
  Paint {.pure.} = enum
    Green, Spine, Pink, Heart

  Petal = object
    middle, way, aside, up: V

template look(paint: Paint; pattern: Pattern): Ink = ink(ord(paint), pattern)

const
  SkinLook = look(Green, Vest)
  SpineLook = look(Spine, Plain)
  PetalLook = look(Pink, Plain)
  HeartLook = look(Heart, Plain)
  TipLook = look(Green, Plain)

  Ribs = 12
  VestRound = 96
  VestRows: array[6, Spot] = [[1.0, -0.95], [1.08, -0.7], [1.13, -0.05], [1.1, 0.7], [1.02, 0.98],
    [0.92, 0.9]]               ## how far out and how high
  LeftTurn = 2.45
  LeftHigh = 1.62
  RightTurn = -2.45
  RightHigh = 1.18
  ArmAway = 1.42
  ArmRound = 28
  ArmSteps = 24

proc spine(m: var Mesh; at, way: V; long, r: float64) =
  let ahead = unit(way)
  let x = unit(cross(ahead, (if abs(ahead[1]) > 0.9: [1.0, 0.0, 0.0] else: Up)))
  let y = cross(ahead, x)
  let first = m.corners.len
  for (far, wide) in [(0.0, 1.0), (0.4, 0.8), (1.0, 0.05)]:
    for i in 0..8:
      let turn = float64(i) / 8 * Tau
      let outwards = x * cos(turn) + y * sin(turn)
      m.add Corner(p: at + (ahead * (long * far) + outwards * (r * wide)),
        n: unit(outwards + ahead * 0.12), h: long * far, climb: ahead, pen: 0.3)
  m.join first, 9, 3

proc vest(m: var Mesh) =
  m.look = SkinLook
  let first = mark(m)
  for r in 0..<VestRows.len:
    let row = VestRows[r]
    let deep = if r > 0 and r < VestRows.len - 1: 1.0 else: 0.4
    for i in 0..VestRound:
      let turn = float64(i) / float64(VestRound) * Tau
      let rib = pow(abs(cos(turn * float64(Ribs) / 2)), 0.7)
      let away = row[0] - 0.075 * (1 - rib) * deep
      m.add Corner(p: [away * sin(turn), row[1], away * cos(turn)], n: Up, h: turn,
        climb: [cos(turn), 0.0, -sin(turn)], u: turn * float64(Ribs) / Tau, v: row[1],
        open: mix(0.5, 1, rib))
  m.join first.corners, VestRound + 1, VestRows.len
  m.relax first
  for r in 0..<VestRows.len:
    let a = first.corners + r * (VestRound + 1)
    let b = a + VestRound
    let n = (m.corners[a].n + m.corners[b].n) * 0.5
    m.corners[a].n = n
    m.corners[b].n = n
  m.look = SpineLook
  for i in 0..<Ribs:
    let turn = float64(i) / float64(Ribs) * Tau
    let outwards: V = [sin(turn), 0.0, cos(turn)]
    let aside: V = [cos(turn), 0.0, -sin(turn)]
    let isLow = i mod 2 == 1
    m.spine outwards * 1.08 + [0.0, (if isLow: -0.25 else: 0.55), 0.0],
      outwards + aside * (if isLow: 0.3 else: -0.25) + [0.0, (if isLow: 0.05 else: 0.6), 0.0], 0.38,
      0.07

proc arm(m: var Mesh; turn, high: float64) =
  let outwards: V = [sin(turn), 0.0, cos(turn)]
  let aside: V = [cos(turn), 0.0, -sin(turn)]
  let line = spline(@[[0.96, -0.1, 0], [1.22, -0.12, 0], [1.4, 0.12, 0], [ArmAway, 0.62, 0],
    [ArmAway, high, 0]], ArmSteps)
  let last = line.len - 1
  m.look = SkinLook
  let first = mark(m)
  for row in 0..last + 2:
    # Two more rows close its round end.
    let r = min(last, row)
    let way = unit(line[min(last, r + 1)] - line[max(0, r - 1)])
    let up: V = [-way[1], way[0], 0.0]
    let (wide, beyond) = if row <= last: (1.0, 0.0) elif row == last + 1: (0.72, 0.1)
      else: (0.02, 0.14)
    let middle = line[r] + way * beyond
    for i in 0..ArmRound:
      let round = float64(i) / float64(ArmRound) * Tau
      let (s, c) = (sin(round), cos(round))
      let away = middle[0] + up[0] * 0.125 * wide * c
      let y = middle[1] + up[1] * 0.125 * wide * c
      let side = 0.215 * wide * s
      m.add Corner(p: [outwards[0] * away + aside[0] * side, y,
        outwards[2] * away + aside[2] * side], n: Up, h: round * 0.16,
        climb: [outwards[0] * up[0] * -s + aside[0] * c, 0.0,
          outwards[2] * up[0] * -s + aside[2] * c], u: round / Tau * 8, v: float64(r))
  m.join first.corners, ArmRound + 1, last + 3
  m.relax first
  m.look = SpineLook
  for (y, round) in [(0.35, 0.0), (0.75, 1.9), (high - 0.22, -1.7), (high - 0.05, 0.3)]:
    let way = outwards * cos(round) + aside * sin(round)
    m.spine outwards * (ArmAway + 0.1 * cos(round)) + aside * (0.17 * sin(round)) + [0.0, y, 0.0],
      way + [0.0, 0.35, 0.0], 0.27, 0.05

proc spot(p: Petal; u, v: float64): V =
  let half = 0.115 * sin(PI * pow(0.12 + 0.88 * v, 0.8)) + 0.012
  let x = 2 * u - 1
  result = p.middle + p.way * (0.02 + 0.24 * v) + p.aside * (x * half) +
    p.up * (0.02 + 0.13 * v * v * (1 - 0.35 * v) + 0.03 * (x * x))

proc flower(m: var Mesh; at: V) =
  let up = unit([0.25, 1.0, 0.35])
  let x = unit(cross([0.0, 0, 1], up))
  let y = cross(up, x)
  m.look = PetalLook
  for i in 0..<6:
    let turn = float64(i) / 6 * Tau
    fabric m, Petal(middle: at, way: x * sin(turn) + y * cos(turn),
      aside: x * cos(turn) - y * sin(turn), up: up), 7, 9, 0.028, {Stop, Left, Right}, dark = 0.8
  m.look = HeartLook
  ball m, at + up * 0.06, 0.08, 16

proc cactusVest*(): Shape =
  var m = newMesh()
  m.vest
  m.moving 1:
    m.arm LeftTurn, LeftHigh
    m.flower [sin(LeftTurn) * ArmAway, LeftHigh + 0.12, cos(LeftTurn) * ArmAway]
  m.moving 2: m.arm RightTurn, RightHigh
  result = m.shape(partBones([[0.0, 0, 0], [0.0, 0, 0]]))

proc cactusSpine*(): Shape =
  var m = newMesh(SpineLook)
  lathe m, @[[0.004, 0], [0.034, 0.3], [0.046, 0.56], [0.001, 0.6]], 16
  m.look = TipLook
  ball m, [0.0, 0.58, 0], [0.075, 0.05, 0.075], 16
  result = m.shape
