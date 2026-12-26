## Mira's body: a doll of china with golden joints, a dress of cut glass, a fan of ice
## on the back, and ribbons that fly.

import mira_things
import ../../../rig/heroes/mira_figure
import ".."/[clay, forms]

type
  Bodice = object
  Yoke = object                ## the stiff top of the skirt
  Briefs = object
  Tulle = object
    layer: float64

  Flow = object
    ## How a ribbon flies: half its width, how far it waves, where it turns over.
    half, wave, turn: float64

const
  HeadLook = look(China, 4)
  CapLook = look(Hair, 5)
  KnotLook = look(Hair, 6)
  StrandLook = look(Hair, 7)
  MaskLook = look(Sky, 3)
  NeckLook = look(China, 8)
  ChestLook = look(China, 9)
  SashLook = look(Team, 10)
  BowLook = look(Team, 11)
  TulleLook = look(Team, 12)
  LiningLook = look(Silk, 12)
  ThighLook = look(China, 13)
  ShinLook = look(China, 14)
  ShoeLook = look(Team, 15)
  UpperLook = look(China, 16)
  ForeLook = look(China, 17)
  HandLook = look(China, 19)
  RingLook = look(Gold, 20)
  JointLook = look(Gold, 21)
  HubLook = look(Gold, 22)
  SocketLook = look(Gold, 23)
  RibbonLook = look(Team, 24)
  TailLook = look(Team, 25)
  Bead = 26

  HeadAt: V = [0.0, 1.71, 0.0]
  HeadSize = 1.32              ## the head is made small and grows at the end
  Stout = 1.35                 ## so much thicker are the arms and legs than they were drawn

  FanAt: V = [0.0, 1.49, -0.18]
  FanStep = 28.0               ## degrees from one blade to the next
  BladeLong = [1.3, 1.25, 1.14, 1.0]  ## from the middle one outwards

  CapAt: V = [0.0, 1.895, -0.03]
  CapHalf: V = [0.158, 0.2, 0.2]
  CapLocks = 16.0              ## combed back to the knot
  CapAround = 160
  CapRows = 30
  MaskAt: V = [0.0, 1.878, 0.055]
  MaskWide = 0.146
  MaskHigh = 0.218
  MaskDeep = 0.17
  MaskRidge = 0.026
  MaskDown = 40
  MaskAcross = 16
  HemIn = [0.0, 0.0, 0.012, 0.35]     ## how the mask's rim folds back
  HemBack = [0.0, 0.006, 0.018, 0.018]

  YokeRings = [0.066, 0.13, 0.205, 0.292]
  Pendants = 16

  LegWide = 0.085
  Knee = 0.64
  Elbow = -0.3                 ## down from the shoulder
  Wrist = Elbow - 0.27
  HandSize = 1.35

  Silks = Flow(half: 0.09, wave: 0.055, turn: 0.56)
  Sashes = Flow(half: 0.066, wave: 0.03, turn: 0.7)

func share(i, n: int): float64 = float64(i) / float64(n)

# -----------------------------------------------------------------------------
# Glass in facets

proc putFacet(m: var Mesh; chance: var Dice; a, b, c: V; bone: int; gap: float64) =
  ## A triangle that is tilted a little and slopes at its edges.
  let straight = unit(cross(b - a, c - a))
  let x = chance.roll() * 0.3 - 0.15
  let y = chance.roll() * 0.3 - 0.15
  let z = chance.roll() * 0.3 - 0.15
  let n = unit(straight + [x, y, z])
  let shine = chance.roll() * 0.98 + 0.01
  let middle = (a + (b + c)) * (1.0 / 3)
  let across = unit(b - a)
  let up = unit(cross(n, across))
  let rim = [a, b, c]
  var near = Inf
  for p in rim: near = min(near, size(p - middle))
  let first = m.corners.len
  for ring in 0..1:
    for i in 0..<3:
      var p = rim[i]
      if ring == 1:
        let (one, other) = (unit(rim[(i + 1) mod 3] - p), unit(rim[(i + 2) mod 3] - p))
        let half = sqrt(max(0.02, (1 - dot(one, other)) / 2))
        p = p + unit(one + other) * (gap / half)
      let off = p - middle
      m.add Corner(p: p, n: n, h: shine, climb: across, u: dot(off, across), v: dot(off, up),
        seam: near * 0.5, edge: (if ring == 0: 1.0 else: 0.0), grip: grip(bone))
  triangle m, first + 3, first + 4, first + 5
  for i in 0..<3:
    let next = (i + 1) mod 3
    quad m, first + i, first + next, first + 3 + next, first + 3 + i

proc facets[S: Surface](m: var Mesh; s: S; bone, around, rows: int; gap: float64; seed: int) =
  ## A closed surface in triangles, over a lining that is a bit further in.
  proc knot(s: S; i, row, around, rows: int): V =
    let turn = (float64(i) + float64(row mod 2) * 0.5) / float64(around)
    s.spot(turn - floor(turn), share(row, rows))
  var chance = dice(seed)
  m.look = GlassLook
  for row in 0..<rows:
    for i in 0..<around:
      let (a, b) = (knot(s, i, row, around, rows), knot(s, i + 1, row, around, rows))
      let (c, d) = (knot(s, i, row + 1, around, rows), knot(s, i + 1, row + 1, around, rows))
      if row mod 2 == 1:
        m.putFacet chance, a, b, d, bone, gap
        m.putFacet chance, a, d, c, bone, gap
      else:
        m.putFacet chance, a, b, c, bone, gap
        m.putFacet chance, b, d, c, bone, gap
  let since = mark(m)
  let across = around * 2
  m.look = CrestLook
  for row in 0..rows:
    for i in 0..<across:
      let p = s.spot(share(i, across), share(row, rows))
      m.add Corner(p: p, n: Up, h: p[1], grip: grip(bone))
  m.join since.corners, across, rows + 1, wrap = true
  m.relax since
  for i in since.corners..<m.corners.len:
    m.corners[i].p = m.corners[i].p - m.corners[i].n * 0.01

# -----------------------------------------------------------------------------
# The fan

func bladeFrame(blade: int): Frame =
  let aside = float64(blade - 3)
  result = Here.moved(FanAt) * turnX(radians(-90)) * turnBy(0, 0, radians(-aside * FanStep)) *
    turnX(radians(6)) * turnBy(0, radians(-9 * signOf(aside)), 0) *
    Here.moved([0.0, 0.0, (if blade mod 2 == 1: -0.008 else: 0.008)])

proc fan(c: var Clay) =
  c.part CrestLook, pen = 0.42
  var glass = newMesh()
  for blade in 0..6:
    let aside = abs(blade - 3)
    let long = BladeLong[aside]
    cutGlass glass, Gem(foot: 0.14, widest: 0.62 * long, tip: long, footWide: 0.034,
      wide: 0.182 - 0.014 * float64(aside), high: 0.08, low: 0.04, edge: 0.013, flat: 0.62),
      Cut(round: 0.007, steps: 2, seed: 31 + aside * 7 + (if blade > 3: 100 else: 0),
        glow: float64(blade + 1)), bladeFrame(blade), c.at(Fan0 + blade)
  c.exact glass
  for blade in 0..6:
    c.part SocketLook
    c.fit Fan0 + blade:
      lathe m, @[[0.0, 0.07], [0.022, 0.075], [0.03, 0.09], [0.034, 0.13], [0.04, 0.155],
        [0.036, 0.168], [0.0, 0.17]], 24, on = bladeFrame(blade).scaled([1.0, 1.0, 0.8])
  c.part HubLook
  c.fit Fan:
    lathe m, @[[0.0, -0.05], [0.06, -0.045], [0.088, -0.02], [0.092, 0.004], [0.08, 0.022],
      [0.055, 0.024], [0.045, 0.04], [0.0, 0.052]], 40, on = frame(FanAt)
  c.part RingLook
  c.fit Chest: tube m, @[[0.0, 1.46, -0.05], [0.0, 1.48, -0.16]], 0.024, 20

# -----------------------------------------------------------------------------
# The head

func capAxis(): V = unit([0.0, 0.8, -0.6])
  ## From the middle of the cap to the knot.

proc cap(m: var Mesh) =
  let since = mark(m)
  let axis = capAxis()
  let x: V = [1.0, 0.0, 0.0]
  let y = cross(axis, x)
  for r in 0..<CapRows:
    for i in 0..CapAround:
      let turn = share(i, CapAround) * Tau
      let down = share(r, CapRows - 1)
      let lean = radians(mix(10, 122, down))
      let way = axis * cos(lean) + (x * cos(turn) + y * sin(turn)) * sin(lean)
      let along = share(i, CapAround) * CapLocks
      let u = (along - floor(along)) * 2 - 1
      let swell = pow(max(0, 1 - u * u), 0.6)
      let away = 1 / size(way[0] / CapHalf[0], way[1] / CapHalf[1], way[2] / CapHalf[2])
      m.add Corner(p: CapAt + way * (away * (0.97 + 0.07 * swell * sin(lean) -
          0.1 * smooth(0.92, 1, down))), n: way, h: turn * 0.19,
        climb: unit(x * (-sin(turn)) + y * cos(turn)), u: u, v: down, open: 0.55 + 0.45 * swell)
  m.join since.corners, CapAround + 1, CapRows, flip = true
  m.relax since
  m.closeSeam since.corners, CapAround + 1, CapRows

func onMask(turn, out0: float64): V =
  ## `out0` is 0 in the middle and 1 at the rim.
  let up = cos(turn) * out0
  let wide = MaskWide * (1 - 0.2 * smooth(0.2, -1.1, up))
  let x = sin(turn) * out0 * wide
  result = MaskAt + [x, up * MaskHigh, MaskDeep * sqrt(max(0, 1 - 0.86 * out0 * out0)) +
    MaskRidge * (1 - pow(abs(x) / MaskWide, 0.8)) * (1 - pow(out0, 4) * 0.55)]

proc mask(m: var Mesh) =
  for side in [1.0, -1.0]:
    let since = mark(m)
    for r in 0..<MaskAcross + 4:
      for i in 0..MaskDown:
        let turn = share(i, MaskDown) * PI * side
        let hem = max(0, r - MaskAcross)
        let out0 = min(1, share(r, MaskAcross))
        var p = onMask(turn, out0)
        if hem > 0:
          let folded = onMask(turn, 1 - HemIn[hem])
          p = [folded[0], folded[1], p[2] - HemBack[hem]]
        m.add Corner(p: p, n: [0.0, 0.0, 1.0], h: out0, climb: Up, u: turn, v: out0)
    m.join since.corners, MaskDown + 1, MaskAcross + 4, flip = side < 0
    m.relax since

proc neckWidth(t: float64; k: Kept): float64 = mix(0.05, 0.044, smooth(0, 0.6, t))

proc head(c: var Clay) =
  c.part HeadLook, towards(Up), res = Fine * 0.75
  c.egg Head, [0.0, 1.875, -0.02], [0.128, 0.17, 0.14]
  c.egg Head, [0.0, 1.745, 0.05], [0.082, 0.09, 0.085], k = 0.07
  c.part CapLook, pen = 0.45
  c.fit Head: m.cap
  let knot = turnX(radians(-36.9)).moved(CapAt + capAxis() * 0.212)
  c.part KnotLook
  c.fit Knot:
    lathe m, @[[0.0, -0.05], [0.066, -0.045], [0.106, -0.005], [0.102, 0.045], [0.072, 0.085],
      [0.03, 0.102], [0.0, 0.104]], 48, on = knot
  c.part RingLook
  c.fit Knot:
    band m, ovalTrack(0.092), 0.011, 0.013, 48, 12, on = knot * frame([0.0, -0.022, 0.0])
  c.part StrandLook
  for s in [1.0, -1.0]:
    c.fit Head:
      lock m, bezier([0.14 * s, 1.98, 0.03], [0.185 * s, 1.86, 0.085], [0.16 * s, 1.72, 0.1],
        [0.128 * s, 1.56, 0.105]), 0.017, [s, 0.0, 0.3], thick = 0.85, nu = 14, nv = 26
  c.part MaskLook, pen = 0.6
  c.fit Mask: m.mask
  c.part NeckLook, towards(Up)
  c.fit Neck:
    tube m, @[[0.0, 1.49, -0.014], [0.0, 1.6, -0.014], [0.0, 1.75, 0.0]], curve(neckWidth), 32, 14,
      round = true
  c.part RingLook
  c.fit Neck:
    band m, ovalTrack(0.049), 0.009, 0.012, 48, 10, on = frame([0.0, 1.566, -0.013], [6.0, 0, 0])

# -----------------------------------------------------------------------------
# The dress

proc spot(b: Bodice; u, v: float64): V =
  let turn = u * Tau
  let (s, c) = (sin(turn), cos(turn))
  let dip = s / 0.22
  let top = mix(1.385, 1.462 - 0.024 * exp(-(dip * dip)), smooth(-0.6, 0.5, c))
  let y = mix(1.262, top, v)
  let up = (y - 1.24) / 0.23
  let flare = smooth(0.12, -0.35, up)
  let wide = mix(0.068, 0.118, smooth(0, 1, up)) + 0.012 * flare + 0.006
  let deep = mix(0.058, 0.084, smooth(0, 1, up)) + 0.008 * flare + 0.006
  let (aside, high) = ((turn - 0.62) / 0.42, (y - 1.425) / 0.042)
  let bust = 0.03 * exp(-(aside * aside)) * exp(-(high * high))
  result = [s * (wide + bust * 0.5), y, c * (deep + bust)]

func skirtAt(r: float64): float64 = 1.226 - 0.1 * r * r
  ## How high the skirt is so far from the middle.

proc spot(y: Yoke; u, v: float64): V =
  let turn = -u * Tau
  let ring = min(2, int(floor(v * 3 + 1e-6)))
  let r = mix(YokeRings[ring], YokeRings[ring + 1], v * 3 - float64(ring))
  result = [sin(turn) * r, skirtAt(r) + 0.014 + 0.003 * v, cos(turn) * r]

proc spot(b: Briefs; u, v: float64): V =
  let turn = u * Tau
  let wide = smooth(0, 0.55, v)
  result = [sin(turn) * 0.112 * mix(0.25, 1, wide),
    mix(1.03, 1.2, v) - 0.02 * (1 - v) * cos(turn * 2), cos(turn) * 0.092 * mix(0.55, 1, wide)]

proc spot(t: Tulle; u, v: float64): V =
  let turn = -u * Tau
  let r = mix(0.2, 0.548 - 0.03 * t.layer, v)
  result = [sin(turn) * r, skirtAt(r) - 0.05 * t.layer * (1 + r) +
    0.021 * smooth(0, 0.75, v) * cos(turn * 32 + t.layer * PI), cos(turn) * r]

proc bodice(c: var Clay) =
  c.part ChestLook, towards([0.0, 1.0, 0.1]), res = Fine * 0.7
  c.egg Chest, [0.0, 1.42, -0.004], [0.108, 0.12, 0.078]
  for (shoulder, s) in [(ShoulderL, 1.0), (ShoulderR, -1.0)]:
    c.limb Chest, [0.035 * s, 1.518, -0.012], [0.145 * s, 1.503, -0.006], 0.034, 0.034, k = 0.06
    c.ball shoulder, [0.16 * s, 1.501, -0.005], 0.038, k = 0.03
  c.part GlassLook, pen = 0.4
  var glass = newMesh()
  facets glass, Bodice(), c.at(Chest), 14, 6, 0.0028, 5
  c.exact glass
  c.part SashLook, towards(Up)
  c.fit Waist:
    band m, ovalTrack(0.069, 0.06), 0.014, 0.03, 56, 14, 0.6, on = frame([0.0, 1.268, 0.0])
  c.part BowLook
  for s in [1.0, -1.0]:
    c.fit Waist:
      lock m, bezier([0.0, 1.27, -0.07], [0.09 * s, 1.33, -0.115], [0.17 * s, 1.34, -0.145],
        [0.215 * s, 1.265, -0.155]), 0.046, [0.0, 0.3, -1.0], petalLike(), 0.34, nu = 14, nv = 20
  c.fit Waist: ball m, [0.0, 1.27, -0.083], [0.028, 0.03, 0.022], 20

proc skirt(c: var Clay) =
  c.part GlassLook, pen = 0.4
  var yoke = newMesh()
  facets yoke, Yoke(), c.at(Hips), 16, 3, 0.0035, 7
  c.exact yoke
  c.part RingLook, pen = 0.3
  c.fit Hips:
    band m, ovalTrack(0.293), 0.006, 0.006, 96, 10, on = frame([0.0, skirtAt(0.292) + 0.017, 0.0])
  for layer in 0..1:
    c.part (if layer == 0: TulleLook else: LiningLook), pen = 0.36
    c.fit Hips:
      cloth m, Tulle(layer: float64(layer)), 192, 6, 0.012, closed = true, inside = 0.6
  c.part CrestLook, pen = 0.4
  var pendants = newMesh()
  for i in 0..<Pendants:
    let turn = share(i, Pendants) * Tau
    let (s, k) = (sin(turn), cos(turn))
    let outwards = unit([s, -0.1, k])
    cutGlass pendants, Gem(foot: -0.054, widest: -0.006, tip: 0.082, footWide: 0.009, wide: 0.031,
      high: 0.018, low: 0, edge: 0.004, flat: 0.9, blunt: 0.013),
      Cut(round: 0.003, steps: 1, seed: 211 + i * 3, bead: Bead),
      axes([s * 0.462, skirtAt(0.462) + 0.024, k * 0.462], outwards, cross(outwards, [k, 0.0, -s])),
      c.at(Hips)
  c.exact pendants
  c.part GlassLook, pen = 0.4
  var briefs = newMesh()
  facets briefs, Briefs(), c.at(Hips), 12, 5, 0.0028, 9
  c.exact briefs

# -----------------------------------------------------------------------------
# Arms and legs

proc thighWidth(t: float64; k: Kept): float64 =
  mix(0.076, 0.036 * Stout, smooth(0.05, 1, t)) + 0.014 * sin(min(1, t * 1.15) * PI)

proc shinWidth(t: float64; k: Kept): float64 =
  let calf = (t - 0.3) / 0.2
  result = Stout * (mix(0.034, 0.0195, smooth(0.3, 1, t)) + 0.017 * exp(-(calf * calf)))

proc upperWidth(t: float64; k: Kept): float64 =
  Stout * (mix(0.035, 0.027, smooth(0, 1, t)) + 0.005 * sin(t * PI))

proc foreWidth(t: float64; k: Kept): float64 =
  Stout * (mix(0.029, 0.019, smooth(0.2, 1, t)) + 0.006 * sin(min(1, t * 1.6) * PI))

proc leg(c: var Clay; thigh: Bone; s: float64) =
  let (shin, foot) = (thigh + 1, thigh + 2)
  let x = LegWide * s
  c.part ThighLook, pen = 0.45
  c.fit thigh:
    tube m, @[[x - 0.004 * s, 1.12, 0.0], [x + 0.004 * s, 0.97, 0.006], [x, 0.8, 0.012],
      [x, Knee + 0.026, 0.004]], curve(thighWidth), 36, 24, round = true
  c.part JointLook, pen = 0.36
  c.fit shin: ball m, [x, Knee, 0.003], 0.033 * Stout, 28
  c.part RingLook, pen = 0.36
  c.fit thigh:
    band m, ovalTrack(0.036 * Stout), 0.0065, 0.0085, 36, 10, on = frame([x, Knee + 0.028, 0.004])
  c.fit shin:
    band m, ovalTrack(0.034 * Stout), 0.0065, 0.0085, 36, 10, on = frame([x, Knee - 0.028, 0.001])
  c.part ShinLook, pen = 0.42
  c.fit shin:
    tube m, @[[x, Knee - 0.026, 0.0], [x + 0.004 * s, 0.5, -0.02], [x, 0.35, -0.014],
      [x, 0.205, 0.002]], curve(shinWidth), 32, 28, round = true
  c.part ShoeLook, towards(Up), pen = 0.55, res = Fine * 0.45
  c.limb foot, [x, 0.228, 0.001], [x, 0.15, 0.012], 0.0235 * Stout, 0.029 * Stout
  c.ball foot, [x, 0.176, -0.016], 0.021 * Stout, k = 0.03
  c.limb foot, [x, 0.15, 0.014], [x, 0.02 * Stout, 0.013], 0.029 * Stout, 0.0185 * Stout, k = 0.03

func inHand(x, y, z: float64): V = [x * HandSize, Wrist + y * HandSize, z * HandSize]

proc finger(c: var Clay; bone: Bone; a, b, tip: V; r: float64) =
  let thick = r * HandSize
  c.limb bone, a, b, thick, thick * 0.92, k = 0.01
  c.limb bone, b, tip, thick * 0.92, thick * 0.62, k = 0.008

proc hand(c: var Clay; hand: Bone) =
  let (mitt, thumb) = (hand + 1, hand + 2)
  c.part HandLook, towards(Up), pen = 0.32, res = 0.007
  c.egg hand, inHand(-0.002, -0.046, 0.002), [0.018 * HandSize, 0.052 * HandSize, 0.032 * HandSize]
  c.egg hand, inHand(-0.003, -0.084, 0), [0.015 * HandSize, 0.026 * HandSize, 0.036 * HandSize],
    k = 0.02
  c.finger mitt, inHand(-0.002, -0.09, 0.026), inHand(-0.007, -0.146, 0.034),
    inHand(-0.018, -0.198, 0.034), 0.0124
  c.finger mitt, inHand(-0.003, -0.095, 0.008), inHand(-0.015, -0.155, 0.01),
    inHand(-0.037, -0.198, 0.008), 0.0124
  c.finger mitt, inHand(-0.003, -0.095, -0.011), inHand(-0.016, -0.148, -0.01),
    inHand(-0.038, -0.187, -0.007), 0.0118
  c.finger mitt, inHand(-0.002, -0.088, -0.027), inHand(-0.008, -0.132, -0.036),
    inHand(-0.021, -0.166, -0.041), 0.0104
  c.finger thumb, inHand(-0.006, -0.034, 0.024), inHand(-0.02, -0.078, 0.048),
    inHand(-0.031, -0.118, 0.05), 0.0132

proc arm(c: var Clay; upper: Bone) =
  let fore = upper + 1
  c.framed c.hang(upper, fore):
    c.part JointLook, pen = 0.36
    c.fit upper: ball m, [0.0, 0.0, 0.0], 0.0468, 28
    c.part UpperLook, pen = 0.36
    c.fit upper:
      tube m, @[[0.0, -0.026, 0.0], [0.003, -0.13, 0.0], [0.0, -0.27, 0.0]], curve(upperWidth), 28,
        16, round = true
    c.part RingLook, pen = 0.34
    c.fit upper:
      band m, ovalTrack(0.036 * Stout), 0.0065, 0.009, 32, 10, on = frame([0.0, -0.03, 0.0])
      band m, ovalTrack(0.027 * Stout), 0.006, 0.008, 32, 10, on = frame([0.0, -0.272, 0.0])
    c.part JointLook, pen = 0.34
    c.fit fore: ball m, [0.0, Elbow, 0.0], 0.026 * Stout, 24
    c.part ForeLook, pen = 0.36
    c.fit fore:
      tube m, @[[0.0, Elbow - 0.024, 0.0], [0.002, Elbow - 0.12, 0.0], [0.0, Wrist + 0.012, 0.0]],
        curve(foreWidth), 28, 16, round = true
    c.part CuffLook
    c.fit fore:
      band m, ovalTrack(0.025 * Stout), 0.012, 0.034, 36, 12, 0.6,
        on = frame([0.0, Wrist + 0.036, 0.0])
      ball m, [0.028 * Stout, Wrist + 0.034, -0.018], 0.022, 18
    c.hand upper + 2

# -----------------------------------------------------------------------------
# Ribbons

proc along(line: seq[V]; share: float64): V =
  let last = line.len - 1
  let far = within(share) * float64(last)
  let i = min(last - 1, int(floor(far)))
  result = mix(line[i], line[i + 1], far - float64(i))

proc wayAt(line: seq[V]; share: float64): V =
  unit(along(line, share + 0.02) - along(line, share - 0.02))

proc ribbonSide(t: float64; k: Kept): V =
  ## It turns over once, the left one one way and the right one the other.
  let (turnsAt, side) = (k.numbers[0], k.numbers[1])
  let way = wayAt(k.points, t)
  let aside = unit(cross(way, Up))
  let turn = side * (0.5 * sin(t * 5.2 + 0.6) + PI * smooth(turnsAt - 0.16, turnsAt + 0.16, t))
  result = cross(aside, way) * cos(turn) + aside * sin(turn)

proc ribbonWidth(t: float64; k: Kept): float64 =
  k.numbers[0] * mix(0.45, 1, smooth(0, 0.14, t)) * mix(1, 1.12, t)

proc flyingRibbon(m: var Mesh; c: Clay; first: Bone; links: int; flow: Flow; side: float64) =
  ## On the bones of a chain, with a swallow's tail.
  var joints: seq[V] = @[]
  for i in 0..<links: joints.add c.where(first + i)
  let last = joints[links - 1]
  joints.add last + (last - joints[links - 2])
  let line = spline(joints, 60)
  var path: seq[V] = @[]
  for i in 0..24:
    let t = share(i, 24)
    let way = wayAt(line, t)
    let aside = unit(cross(way, Up))
    let wave = flow.wave * smooth(0, 0.25, t)
    path.add along(line, t) + (cross(aside, way) * (wave * sin(t * 9.5)) +
      aside * (side * wave * 0.9 * sin(t * 7 + 1)))
  let since = m.corners.len
  ribbon m, path, curve(ribbonWidth, @[flow.half]), trail(ribbonSide, @[flow.turn, side], line),
    0.012, nu = 7, nv = 72, inside = 1, along = false
  let onwards = unit(along(line, 1) - along(line, 0.96))
  for i in since..<m.corners.len:
    let (u, v) = (m.corners[i].u, m.corners[i].v)
    let far = v * float64(links) - 0.5
    let link = max(0, int(floor(far)))
    if link >= links - 1: m.corners[i].grip = grip(c.at(first + (links - 1)))
    else:
      let next = if far < 0: 0.0 else: smooth(0, 1, far - float64(link))
      m.corners[i].grip = grip([c.at(first + link), c.at(first + (link + 1))], [1 - next, next])
    m.corners[i].p = m.corners[i].p -
      onwards * (0.11 * (1 - abs(u * 2 - 1)) * smooth(0.86, 1, v))

proc ribbons(c: var Clay) =
  c.part RibbonLook, pen = 0.5
  var silks = newMesh()
  silks.flyingRibbon c, SilkL0, 6, Silks, 1
  silks.flyingRibbon c, SilkR0, 6, Silks, -1
  c.exact silks
  c.part TailLook, pen = 0.5
  var tails = newMesh()
  tails.flyingRibbon c, SashL0, 4, Sashes, 1
  tails.flyingRibbon c, SashR0, 4, Sashes, -1
  c.exact tails

proc miraBody*(): Shape =
  var c = initClay(MiraShape, Fine, 0.05, 0.035)
  c.fan
  c.head
  c.bodice
  c.skirt
  c.leg ThighL, 1
  c.leg ThighR, -1
  c.arm UpperL
  c.arm UpperR
  c.ribbons
  var m = c.built
  for corner in mitems(m.corners):
    if corner.grip.bones[0] in [c.at(Head), c.at(Mask), c.at(Knot)]:
      corner.p = HeadAt + (corner.p - HeadAt) * HeadSize
  result = shape(m, c.bonesOf)
