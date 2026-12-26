## The umbrella: open over the head, and what hangs from the belt: closed, broken, and
## its cane.

import kit/geometry
import ../../../gfx/shapes
import pieces

type
  Paint {.pure.} = enum
    Yellow, Cream, Steel, Brass, Ivory, Dark

  Gore = object
    ## The cloth between two ribs of the open umbrella.
    rib: int

  Rag = object
    ## The cloth between two ribs of the broken one.
    rib: int
    torn: float64

template look(paint: Paint; pattern: Pattern): Ink = ink(ord(paint), pattern)

const
  SteelLook = look(Steel, Plain)
  BrassLook = look(Brass, Plain)
  IvoryLook = look(Ivory, Plain)
  BandLook = look(Dark, Plain)
  FurledLook = look(Yellow, Cloth)

  Ribs = 8
  Wide = 1.04
  Deep = 0.5
  Middle = 0.52                ## where a rib bends
  Stick = 1.02
  Hook = 0.15
  Spread = radians(76)
  Slice = radians(45)

  FurledLow = -0.72
  FurledHigh = 0.42
  FurledFolds = 5
  FurledTwist = 0.62
  BandAt = 0.54

  Torn = [0.06, 0.22, 0.1, 0.18, -1.0, 0.3, 0.08, 0.14]  ## how ragged; -1: gone
  BrokenRib = 3

  FurledAt: V = [0.0, 0.12, 0.17]
  BrokenAt: V = [0.0, 0.44, 0.24]
  CaneAt: V = [0.0, 0.16, 0.17]

func paintOf(rib: int): Paint = (if rib mod 2 == 1: Cream else: Yellow)

proc cane(m: var Mesh; top, bottom, hook: float64; thick = 1.0) =
  m.look = SteelLook
  tube m, @[[0.0, top, 0], [0.0, bottom, 0]], 0.03, 12, ends = OpenEnds
  m.look = BrassLook
  band m, ovalTrack(0.044 * thick), 0.022, 0.042, 18, 8, 0.7, on = frame([0.0, bottom + 0.02, 0])
  m.look = IvoryLook
  var path: seq[V] = @[[0.0, bottom + 0.01, 0], [0.0, bottom - 0.07, 0]]
  for i in 0..8:
    let turn = radians(float64(i) / 8 * 205)
    path.add [hook - hook * cos(turn), bottom - 0.12 - hook * sin(turn), 0.0]
  proc handle(t: float64; k: Kept): float64 = (0.054 + 0.014 * smooth(0.75, 1, t)) * k.numbers[0]
  tube m, path, curve(handle, @[thick]), 16, 30

# -----------------------------------------------------------------------------
# Open

proc onCanopy(rib, away: float64): V =
  ## `away` from the stick, 0 to 1; between the ribs the cloth is tight.
  let part = rib - floor(rib)
  let turn = away * Spread
  let tight = cos(radians(22.5)) / cos((part - 0.5) * Slice)
  let wide = Wide * sin(turn) / sin(Spread) * (1 + (tight - 1) * 0.8 * away)
  let down = -Deep * (1 - cos(turn)) / (1 - cos(Spread))
  result = [wide * sin(rib * Slice), down, wide * cos(rib * Slice)]

proc spot(g: Gore; u, v: float64): V =
  let bow = sin(u * PI)
  let away = v * (1 - 0.1 * sin((1 - u) * PI)) + 0.02 * (1 - v)
  let p = onCanopy(float64(g.rib) + min(1 - u, 0.9999), away)
  let sag = 0.05 * bow * away
  result = [p[0] * (1 - sag), p[1] - sag * 0.5, p[2] * (1 - sag)]

proc underRib(rib: int; away: float64): V =
  let p = onCanopy(float64(rib), away)
  result = [p[0] * 0.995, p[1] - 0.028, p[2] * 0.995]

proc openRib(m: var Mesh; rib: int) =
  let bone = 1 + rib * 2
  let next = 1 + (rib + 1) mod Ribs * 2
  let cloth = m.corners.len
  m.look = look(paintOf(rib), Cloth)
  fabric m, Gore(rib: rib), 11, 13, 0.028, {Stop}, back = look(paintOf(rib), Back), dark = 0.6
  let steel = m.corners.len
  for i in cloth..<steel:
    let (u, v) = (m.corners[i].u, m.corners[i].v)
    let far = smooth(Middle - 0.1, Middle + 0.1, v)
    m.corners[i].grip = grip([bone, bone + 1, next, next + 1],
      [u * (1 - far), u * far, (1 - u) * (1 - far), (1 - u) * far])
  m.look = SteelLook
  var path: seq[V] = @[]
  for away in [0.03, 0.2, 0.36, 0.52, 0.68, 0.84, 1.0]: path.add underRib(rib, away)
  tube m, path, 0.022, 8, 14, ends = OpenEnds
  let tip = m.corners.len
  m.look = BrassLook
  ball m, underRib(rib, 1.02), 0.05, 12
  for i in steel..<m.corners.len:
    let away = if i >= tip: 1.0
      else: min(1, size(m.corners[i].p[0], m.corners[i].p[2]) / Wide)
    let far = smooth(0.44, 0.6, away)
    m.corners[i].grip = grip([bone, bone + 1], [1 - far, far])

proc openBones(): seq[ShapeBone] =
  proc place(p: V): Vec3 = vec3(float32(p[0]), float32(p[1]), float32(p[2]))
  result = @[ShapeBone(name: "stick", parent: -1, at: vec3(0, 0, 0))]
  for i in 0..<Ribs:
    result.add ShapeBone(name: "rib" & $i, parent: 0, at: place(onCanopy(float64(i), 0.03)))
    result.add ShapeBone(name: "end" & $i, parent: 1 + i * 2,
      at: place(onCanopy(float64(i), Middle)))

proc openUmbrella*(): Shape =
  var m = newMesh()
  for i in 0..<Ribs: m.openRib i
  m.look = BrassLook
  lathe m, @[[0.07, -0.02], [0.062, 0.035], [0.032, 0.06], [0.022, 0.2], [0.001, 0.22]], 20
  m.cane -0.03, -Stick, Hook
  result = m.shape(openBones())

# -----------------------------------------------------------------------------
# On the belt

func furledWide(t: float64): float64 =
  let tip = within((t - 0.93) / 0.07)
  result = mix(0.07, 0.225, smooth(-0.2, 0.8, t)) *
    (1 - 0.16 * smooth(0.41, BandAt, t) * smooth(0.67, BandAt, t)) * (1 - 0.5 * (tip * tip))

proc furled(m: var Mesh) =
  ## Rolled up, each fold over the next one, with a band round it.
  for fold in 0..<FurledFolds:
    m.look = FurledLook
    let first = m.corners.len
    for r in 0..29:
      let v = float64(r) / 29
      let slope = (furledWide(min(1, v + 0.01)) - furledWide(v - 0.01)) / (0.02 * 1.14)
      let across = furledWide(v) * Tau / float64(FurledFolds)
      for i in 0..9:
        let u = float64(i) / 9
        let turn = ((float64(fold) + u * 1.04) / float64(FurledFolds) + FurledTwist * v) * Tau
        let (s, c) = (sin(turn), cos(turn))
        let away = furledWide(v) * (0.9 + 0.2 * smooth(0, 1, u))
        m.add Corner(p: [away * s, mix(FurledLow, FurledHigh, v), away * c],
          n: unit([s, -slope, c]), h: u * across, climb: [c, 0.0, -s], u: u, v: v,
          seam: min(u, 1 - u) * across, open: mix(0.6, 1, smooth(0, 0.3, u)), pen: 0.4)
    m.join first, 10, 30
  let y = mix(FurledLow, FurledHigh, BandAt)
  let wide = furledWide(BandAt) * 1.08
  m.look = BandLook
  band m, ovalTrack(wide), 0.02, 0.06, 36, 10, 0.6, on = frame([0.0, y, 0])
  m.look = BrassLook
  bolt m, [0.0, y, wide + 0.02], [0.0, 0, 1], 0.065, n = 18
  lathe m, @[[0.001, -1], [0.03, -0.97], [0.045, -0.8], [0.085, -0.75], [0.08, -0.67]], 20

proc onBroken(rib: int; away: float64): V =
  ## One rib is snapped: beyond the break it hangs.
  let which = rib mod Ribs
  let turn = float64(which) * Slice
  let whole = min(away, (if which == BrokenRib: 0.5 else: 1.0))
  let bend = whole * (1.15 + 0.12 * sin(float64(rib) * 2.3))
  let hangs = max(0, away - whole)
  let wide = 0.04 + 0.86 * (1 - cos(bend)) * (1 + 0.16 * sin(float64(rib) * 4.1)) + 0.35 * hangs
  result = [wide * sin(turn), 0.7 * sin(bend) - 0.85 * hangs, wide * cos(turn)]

proc spot(r: Rag; u, v: float64): V =
  let bow = sin(u * PI)
  let ragged = r.torn * (0.5 + 0.5 * abs(sin(u * 9.4 + float64(r.rib)))) * pow(bow, 0.5)
  let away = v * (1 - 0.1 * bow - ragged)
  let p = mix(onBroken(r.rib, away), onBroken(r.rib + 1, away), u)
  let sag = 1 - 0.14 * bow * v
  result = [p[0] * sag, p[1], p[2] * sag]

proc broken(m: var Mesh) =
  ## Blown inside out.
  for rib in 0..<Ribs:
    if Torn[rib] >= 0:
      m.look = look(paintOf(rib), Back)
      fabric m, Rag(rib: rib, torn: Torn[rib]), 9, 9, 0.024, {Stop, Left, Right},
        back = look(paintOf(rib), Cloth), dark = 1
    m.look = SteelLook
    var path: seq[V] = @[]
    for away in [0.0, 0.25, 0.5, 0.75, 1.03]: path.add onBroken(rib, away)
    tube m, path, 0.021, 8, 12, ends = OpenEnds
  m.look = BrassLook
  for rib in [0, BrokenRib, 5]: ball m, onBroken(rib, 1.03), 0.05, 12
  lathe m, @[[0.001, -0.1], [0.07, -0.06], [0.055, 0.05], [0.001, 0.08]], 20

proc umbrella*(): Shape =
  var m = newMesh()
  m.moving 1:
    m.placed frame(FurledAt): m.furled
  m.moving 2:
    m.placed frame(BrokenAt, [10.0, 0, 0], 1.12): m.broken
  m.moving 3:
    m.placed frame(CaneAt, [180.0, 0, 0]): m.cane 0.26, -0.44, 0.185, 1.4
  result = m.shape(partBones([FurledAt, BrokenAt, CaneAt]))
