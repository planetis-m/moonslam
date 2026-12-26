## The audience: a calf in a scarf, coarse for the many and fine for a few, and the owls
## on the wall.

import ../../../gfx/shapes
import ".."/[meshes, outlines, vectors]
import pieces

type
  CalfPart {.pure.} = enum
    Fur, Mask, Shirt, Scarf, Horn, Nose, Hoof, Pompon

  OwlPart {.pure.} = enum
    Body, Head, Beak, Tail, Wing

const
  Apart = 4.0
    ## Parts that move on their own are this much above each other; `looks/crowd.glsl`
    ## knows them by it. First the body, then the head, two ears and two arms.
  Sides = [-1.0, 1.0]

# -----------------------------------------------------------------------------
# The calf

proc chest(p: V; turn, up: float64; k: Kept): V =
  let narrow = 1 - 0.3 * pow(max(0, p[1] / 0.42), 1.5)
  [p[0] * narrow, p[1], p[2] * narrow]

proc muzzle(p: V; turn, up: float64; k: Kept): V =
  [p[0] * (1 - 0.7 * p[1]), p[1], p[2] * (1 - 0.8 * p[1])]

proc ear(p: V; turn, up: float64; k: Kept): V =
  [p[0], p[1] * (1 - 0.45 * max(0, p[0] * k.numbers[0] / 0.23)), p[2]]

proc sleeve(p: V; turn, up: float64; k: Kept): V =
  let wide = mix(1.5, 0.8, smooth(0, 1, (p[1] + 0.13) / 0.12))
  [p[0] * wide, p[1], p[2] * wide]

proc scarfEnd(t: float64; k: Kept): V =
  let i = k.numbers[0]
  [0.1 + i * 0.12 + t * 0.03, 0.7 - t * (0.34 - i * 0.1), 0.39 + 0.05 * sin(t * PI) - t * 0.02]

proc scarfEndWidth(t: float64; k: Kept): float64 =
  mix(0.05, 0.085, t) * (if t > 0.99: 0.4 else: 1.0)

proc horn(t: float64; k: Kept): V =
  let turn = -0.85 + t * 1.75
  [k.numbers[0] * (0.19 + 0.19 * cos(turn) * sqrt(t + 0.02)),
    Apart + 0.56 + 0.32 * t + 0.03 * sin(t * PI), 0.02 + 0.03 * t]

proc hornWidth(t: float64; k: Kept): float64 = 0.085 * pow(1 - t, 0.6) + 0.005

proc calf(isFine: bool): Shape =
  func many(isFine: bool; fine, coarse: int): int = (if isFine: fine else: coarse)
  template n(fine, coarse: int): int = many(isFine, fine, coarse)
  var m = newMesh()
  m.lump [0.0, 0.4, 0.0], [0.45, 0.42, 0.42], n(20, 9), n(10, 5), ord(Shirt), chest
  for side in Sides:
    m.lump [side * 0.19, 0.1, 0.38], [0.12, 0.1, 0.17], n(10, 5), n(6, 3), ord(Hoof)
  let (across, down) = (n(20, 8), n(6, 3))
  m.look = ink(ord(Scarf), m.look.piece + 1)
  let first = m.corners.len
  for r in 0..down:
    let up = float64(r) / float64(down) * Tau
    for i in 0..<across:
      let turn = float64(i) / float64(across) * Tau
      let away = 0.31 + 0.115 * cos(up)
      m.add Corner(p: [sin(turn) * away, 0.73 + 0.1 * sin(up) - 0.03 * cos(turn), cos(turn) * away],
        n: [sin(turn) * cos(up), sin(up), cos(turn) * cos(up)], h: up,
        climb: [cos(turn), 0.0, -sin(turn)], u: turn, v: up)
  m.join first, across, down + 1, wrap = true
  for i in 0..1:
    m.pipe trail(scarfEnd, @[float64(i)]), curve(scarfEndWidth), n(6, 3), n(5, 3), ord(Scarf)
  m.lump [0.0, Apart + 0.32, 0.03], [0.44, 0.38, 0.4], n(28, 12), n(14, 7), ord(Fur)
  m.lump [0.0, Apart + 0.155, 0.345], [0.195, 0.125, 0.165], n(16, 8), n(9, 4), ord(Nose), muzzle
  for side in Sides:
    m.pipe trail(horn, @[side]), curve(hornWidth), n(8, 4), n(8, 4), ord(Horn)
  m.lump [0.0, Apart + 0.76, -0.06], [0.125, 0.115, 0.125], n(13, 6), n(8, 4), ord(Pompon)
  for (side, number) in [(-1.0, 2.0), (1.0, 3.0)]:
    m.lump [side * 0.2, Apart * number, 0.0], [0.23, 0.12, 0.05], n(10, 5), n(6, 3), ord(Fur), ear,
      Kept(numbers: @[side], points: @[])
  for number in [4.0, 5.0]:
    m.lump [0.0, Apart * number - 0.17, 0.0], [0.105, 0.24, 0.105], n(14, 6), n(13, 5), ord(Shirt),
      sleeve
  dropEmpty m
  result = shape(m)

proc guest*(): Shape = calf(isFine = true)
  ## For those who are seen from near.

proc spectator*(): Shape = calf(isFine = false)

# -----------------------------------------------------------------------------
# The owl

proc belly(p: V; turn, up: float64; k: Kept): V =
  let low = smooth(-0.05, -0.31, p[1])
  [p[0] * (1 - 0.45 * low), p[1], p[2] * (1 - 0.35 * low) - 0.05 * low]

proc tufts(p: V; turn, up: float64; k: Kept): V =
  let high = max(0, p[1] / 0.175)
  let aside = abs(sin(turn))
  [p[0], p[1] + 0.17 * high * high * (1 - high * high * high * high) * (aside * aside * aside),
    p[2] * (if p[2] > 0: 0.86 else: 1.0)]

proc owl*(): Shape =
  var m = newMesh(ink(0, -1))
  m.placed turnX(PI / 2).moved([0.0, 0.3, 0.0]):
    m.lump [0.0, 0.0, 0.0], [0.19, 0.31, 0.18], 10, 7, ord(Body), belly
  m.lump [0.0, 0.36, 0.27], [0.2, 0.175, 0.17], 12, 9, ord(Head), tufts
  m.look = ink(ord(Beak), 3)
  let tip: V = [0.0, 0.315, 0.485]
  func onBeak(i: int): V =
    let turn = float64(i mod 5) / 5 * Tau
    [sin(turn) * 0.035, 0.362 + cos(turn) * 0.04, 0.4]
  for i in 0..<5:
    let (a, b) = (onBeak(i), onBeak(i + 1))
    let n = unit([a[0] + b[0], (a[1] + b[1]) / 2 - 0.362, 0.02])
    let first = m.corners.len
    for p in [a, b, tip]: m.add Corner(p: p, n: n, h: p[1])
    triangle m, first, first + 1, first + 2
  m.look = ink(ord(Tail), 4)
  let tail = m.corners.len
  for r in 0..2:
    let v = float64(r) / 2
    for u in [-1.0, 0.0, 1.0]:
      m.add Corner(p: [u * mix(0.09, 0.19, v), 0.36 - 0.02 * v, -0.2 - 0.3 * v], n: Up, h: v,
        climb: [0.0, 0.0, 1.0], u: u, v: v)
  m.join tail, 3, 3, flip = true
  for side in Sides:
    m.look = ink(ord(Wing), (if side > 0: 6 else: 5))
    let first = m.corners.len
    for r in 0..3:
      let v = float64(r) / 3
      for i in 0..8:
        let u = float64(i) / 8
        m.add Corner(p: [side * (0.12 + u * 0.72), 0.4,
          0.1 + 0.07 * sin(u * PI) - 0.16 * u * u - v * mix(0.34, 0.24, u)], n: Up, h: v,
          climb: [side, 0.0, 0.0], u: u, v: v)
    m.join first, 9, 4, flip = side > 0
  dropEmpty m
  result = shape(m)
