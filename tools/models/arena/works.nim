## What turns, swings and opens on and around the stands: the towers' domes with their
## telescopes, the great hoops, bells, gears, and the rings of stones.

import kit/geometry
import ../../../gfx/shapes
import ".."/[forms, meshes, outlines, vectors]
import measures, pieces

type
  Paint {.pure.} = enum
    Brass, Slate, Dark, Stone, Bell, Glass, Enamel

const
  DomeR = 3.2
  DomeTall = 1.02              ## how much higher than round
  SlitHalf = 0.62              ## of the opening for the telescope
  Aim = 0.72                   ## how far up the telescope looks
  Domes = 8
  Hoops = 3
  Bells = 2
  Gears = 4

template look(paint: Paint; part: int): Ink = ink(ord(paint), part)

# -----------------------------------------------------------------------------
# Domes

proc shell(m: var Mesh; side: float64) =
  ## The half of the dome on one side of the opening.
  let (across, down) = (17, 7)
  let first = m.corners.len
  for r in 0..<down:
    let x = mix(SlitHalf, DomeR * 0.999, sin(float64(r) / 6 * PI * 0.5))
    let wide = sqrt(max(0, DomeR * DomeR - x * x))
    for i in 0..<across:
      let turn = float64(i) / 16 * PI
      let p: V = [side * x, wide * sin(turn) * DomeTall, wide * cos(turn)]
      m.add Corner(p: p, n: unit([p[0], p[1] / DomeTall / DomeTall, p[2]]), h: p[1],
        u: arctan2(p[0], p[2]), v: arcsin(min(1, p[1] / DomeTall / DomeR)))
  m.join first, across, down, flip = side > 0

proc slitEdge(m: var Mesh; side: float64) =
  let (across, around) = (15, 6)
  let away = sqrt(DomeR * DomeR - SlitHalf * SlitHalf) + 0.03
  let first = m.corners.len
  for r in 0..<around:
    let round = float64(r) / 5 * Tau
    let far = away + 0.1 * sin(round)
    for i in 0..<across:
      let turn = float64(i) / 14 * PI
      m.add Corner(p: [side * (SlitHalf + 0.1 * cos(round)), far * sin(turn) * DomeTall,
          far * cos(turn)],
        n: [side * cos(round), sin(round) * sin(turn), sin(round) * cos(turn)], h: turn * DomeR,
        climb: [0.0, cos(turn), -sin(turn)])
  m.join first, across, around, flip = side < 0

proc shutter(m: var Mesh) =
  ## Covers the back of the opening.
  let away = 3.22
  let first = m.corners.len
  for x in [-0.66, 0.66]:
    for i in 0..10:
      let turn = mix(0.44, 1, float64(i) / 10) * PI
      let (c, s) = (cos(turn), sin(turn))
      m.add Corner(p: [x, away * s * DomeTall, away * c], n: [0.0, s, c], h: turn * DomeR,
        climb: [0.0, c, -s], u: turn, v: x)
  m.join first, 11, 2, flip = true

proc inside(m: var Mesh) =
  let r = DomeR * 0.86
  let first = m.corners.len
  for row in 0..3:
    let up = float64(row) / 3 * PI * 0.5
    for i in 0..<12:
      let turn = float64(i) / 12 * Tau
      let p: V = [sin(turn) * cos(up) * r, sin(up) * r, cos(turn) * cos(up) * r]
      m.add Corner(p: p, n: unit(p), h: p[1])
  m.join first, 12, 4, wrap = true

proc barrel(m: var Mesh; r0, r1, start, stop: float64) =
  ## A piece of the telescope, between two places along it.
  let ahead: V = [0.0, sin(Aim), cos(Aim)]
  let up: V = [0.0, cos(Aim), -sin(Aim)]
  let first = m.corners.len
  for (r, far) in [(r0, start), (r1, stop)]:
    for i in 0..<14:
      let turn = float64(i) / 14 * Tau
      let n = up * sin(turn) + [cos(turn), 0.0, 0.0]
      m.add Corner(p: n * r + ahead * far + [0.0, 0.5, 0.0], n: n, h: far, climb: ahead, u: turn,
        v: far)
  m.join first, 14, 2, wrap = true, flip = true

proc telescope(m: var Mesh) =
  m.look = look(Brass, 7)
  m.barrel 0.42, 0.42, 1.8, 3.7
  m.look = look(Brass, 8)
  m.barrel 0.42, 0.56, 3.7, 3.74
  m.barrel 0.56, 0.56, 3.74, 4.2
  m.look = look(Brass, 9)
  m.barrel 0.56, 0.44, 4.2, 4.21
  m.look = look(Dark, 9)
  m.barrel 0.44, 0.4, 4.21, 4.05
  m.look = look(Glass, 10)
  m.barrel 0.42, 0, 4.08, 4.12

proc dome(m: var Mesh) =
  m.look = look(Brass, 1)
  band m, ovalTrack(DomeR + 0.1), 0.2, 0.2, 36, 6, 0.5
  for i in 0..1:
    let side = float64(2 * i - 1)
    m.look = look(Slate, 2 + i)
    m.shell side
    m.look = look(Brass, 4)
    m.slitEdge side
  m.look = look(Slate, 5)
  m.shutter
  m.look = look(Dark, 6)
  m.inside
  m.telescope
  m.look = look(Brass, 11)
  ball m, [0.0, DomeR * DomeTall + 0.08, -0.5], 0.26, 10

# -----------------------------------------------------------------------------
# Hoops

func onHoop(i: int; share, y: float64): V =
  let turn = share * Tau
  result = [sin(turn) * HoopR[i], y, cos(turn) * HoopR[i]]

proc hoop(m: var Mesh; i: int) =
  ## Each carries something else: planets with a ring, moons, or drums.
  m.look = look(Brass, 20 + i)
  band m, ovalTrack(HoopR[i]), HoopHalf[i], HoopHigh[i], 150, 8, 0.3
  case i
  of 0:
    for share in [0.13, 0.63]:
      m.look = look(Brass, 30)
      ball m, onHoop(i, share, 0.5), 2, 30
      m.look = look(Enamel, 31)
      band m, ovalTrack(2.9), 0.34, 0.12, 32, 5, 0.5, on = frame(onHoop(i, share, 0))
  of 1:
    m.look = look(Enamel, 32)
    for (share, r, n) in [(0.3, 1.35, 26), (0.36, 0.7, 20), (0.8, 1.35, 26), (0.86, 0.7, 20)]:
      ball m, onHoop(i, share, 0.3), r * 1.12, n
  else:
    m.look = look(Brass, 33)
    for share in [0.02, 0.27, 0.52, 0.77]:
      lathe m, @[[0.01, -1.15], [1.5, -1.15], [2.1, -0.9], [2.1, 0.9], [1.5, 1.15], [0.01, 1.15]],
        26, 0.06, on = frame(onHoop(i, share, 0))

# -----------------------------------------------------------------------------
# Bells, gears and stones

proc bell(m: var Mesh) =
  m.look = look(Bell, 60)
  lathe m, @[[0.62, -1.62], [0.98, -1.7], [1.0, -1.6], [0.8, -1.25], [0.62, -0.75], [0.54, -0.42],
    [0.34, -0.22], [0.01, -0.18]], 24, 0.05
  m.look = look(Dark, 61)
  lathe m, @[[0.01, -1.6], [0.6, -1.62], [0.62, -1.62]], 18, 0.01
  m.look = look(Brass, 62)
  ball m, [0.0, -1.72, 0.0], 0.22, 12
  ball m, [0.0, -0.05, 0.0], 0.2, 12

proc gear(m: var Mesh; isSmall: bool) =
  let teeth = if isSmall: 10 else: 14
  let r = if isSmall: 1.05 else: 1.45
  let step = Tau / float64(teeth)
  var outline: Loop = @[]
  for i in 0..<teeth:
    for (off, away) in [(-0.31, r - 0.26), (-0.17, r), (0.17, r), (0.31, r - 0.26)]:
      let turn = (float64(i) + off) * step
      outline.add [sin(turn) * away, cos(turn) * away]
  m.look = look(Brass, 63)
  board m, @[backwards(outline)], 0.1, 0.03, Here
  m.look = look(Brass, 64)
  lathe m, @[[0.36, 0.0], [0.36, 0.16], [0.26, 0.2], [0.01, 0.2]], 14, 0.03, on = turnX(PI / 2)

proc stone(m: var Mesh; i: int) =
  ## One of a gate's ring. Some stick out.
  let share = Tau / float64(StoneCount)
  let (start, stop) = (float64(i) * share + 0.012, float64(i + 1) * share - 0.012)
  let more = if i == 2 or i == 3: 0.22 elif i mod 3 == 0: 0.1 else: 0.0
  func arc(start, stop, r: float64): Loop =
    result = @[]
    for k in 0..5:
      let turn = mix(start, stop, float64(k) / 5)
      result.add [cos(turn) * r, GateY + sin(turn) * r]
  var outline = arc(start, stop, GateOut + more)
  for p in backwards(arc(start, stop, GateIn)): outline.add p
  m.look = look(Stone, 40 + i)
  board m, @[outline], GateHalf + float64(i mod 2) * 0.05, 0.07, Here, back = true

# -----------------------------------------------------------------------------

template held(m: var Mesh; by: int; body: untyped) =
  let since = mark(m)
  body
  m.regrip since, grip(by)

proc worksShape*(): Shape =
  var m = newMesh()
  for i in 0..<Domes: m.held ord(WorkBone.Dome) + i: m.dome
  for i in 0..<Hoops: m.held ord(WorkBone.Hoop) + i: m.hoop i
  for i in 0..<Bells: m.held ord(WorkBone.Bell) + i: m.bell
  for i in 0..<Gears: m.held ord(WorkBone.Gear) + i: m.gear isSmall = i mod 2 == 1
  for i in 0..<2 * StoneCount: m.held ord(WorkBone.Stone) + i: m.stone i mod StoneCount
  m.dropEmpty
  var bones: seq[ShapeBone] = @[]
  for i in 0..<WorkBones: bones.add ShapeBone(name: $i, parent: -1, at: vec3(0, 0, 0))
  result = m.shape(bones)
