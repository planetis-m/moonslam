## How the run cycle weighs in, and the springs' ordinary tuning.

import std/math
import ../../rig/[figure, maths]
import bank, channels, cycle, moveset, script, state

type
  Pull = object
    pace, damp, follow: float32

const
  Pulls: array[Feel, Pull] = [
    Pull(pace: 1.7, damp: 0.9, follow: 2.6), Pull(pace: 1.7, damp: 0.9, follow: 2.6),
    Pull(pace: 2.1, damp: 0.9, follow: 2.6), Pull(pace: 3.3, damp: 0.88, follow: 2.5),
    Pull(pace: 5.2, damp: 0.96, follow: 2.2), Pull(pace: 5.6, damp: 0.48, follow: 2.2),
    Pull(pace: 3.2, damp: 0.97, follow: 1.3)]
  SpeedShare: float32 = 0.4
  Shoved* = [HipLean, HipTilt, ChestLean, ChestTilt, HeadNod, HeadTilt, Squash]
    ## the channels a blow shoves

proc base*(p: var Puppet; e: int) =
  ## Gives a channel back its own way of moving.
  let own = e >= PaceX and e < HangAt
  let pace = ownPace(e) * (if own: 1'f32 else: p.model.bearing.quick)
  let loose = (1 - Tunings[e].damp) * (if own: 1'f32 else: p.model.bearing.loose)
  tune p.springs, e, pace, 1 - min(0.96'f32, loose), 2.4 * pace

proc tune*(p: var Puppet; e: int; feel: Feel; span: float32) =
  ## Tunes a channel to get somewhere in `span` seconds with that feel.
  let pull = Pulls[feel]
  var wants = pull.pace
  if feel in {Slam, Bite}: wants += 0.17 * max(0'f32, 5 - Tunings[e].lag)
  var pace = max(wants / span, abs(p.springs.v[e]) * SpeedShare)
  pace = clamp(pace, 1.6, 90)
  tune p.springs, e, pace,
    max(min(0.58'f32, pace / 75), 1 - min(0.94'f32, (1 - pull.damp) * p.model.bearing.loose)),
    max(12'f32, pull.follow * pace)

func stepRate(pace, legs, cadence: float32): float32 =
  ## How fast the strides follow each other.
  cadence * (1.3 + sqrt(min(1.4'f32, pace))) * sqrt(sqrt(0.65 / legs))

func pushOff(pace, legs, cadence: float32): float32 =
  ## How much of a stride a foot is on the ground.
  let rate = stepRate(pace, legs, cadence)
  result = softCap(2 * (0.66 * legs + 0.02) * rate / (pace * 7 + 0.001), 0.6)

func strideOf*(m: MoveSet; x: Lane; phase, rate: float32): Stride =
  ## Where in the stride a body with these channels is and how much of it shows.
  let legs = len(m.body.legs)
  let long = m.body.legLength
  let pace = length(x[PaceX], x[PaceZ]) / 7
  let runs = min(1.2'f32, pace * pace / (pace + 0.12) * 1.12)
  let (s, c) = (sin(x[HipYaw]), cos(x[HipYaw]))
  let shows = (1 - clamp(x[InAir], 0, 1)) * clamp(x[Gait], 0, 1.1)
  let ahead = clamp((x[PaceX] * s + x[PaceZ] * c) / 7, -1.15, 1.15) * shows
  let aside = (x[PaceX] * c - x[PaceZ] * s) / 7 * shows
  let free = 1 - 0.5 * clamp(x[Busy], 0, 1)
  let cadence = m.bearing.cadence
  let own = stepRate(pace, long, cadence)
  let beat = if legs > 0: x[Cadence] / own else: 0'f32
  let calm = 1 / softMax(1, beat * beat / 1.44, 0.1)   # a hurried stride shows less
  let bounce = min(1.1'f32, runs) * shows * free * calm * (if legs > 2: 0.6'f32 else: 1)
  let twist = ahead * free * calm
  let off = if legs > 0: 1 - pushOff(softMax(pace, 0.62, 0.08), long, cadence) * m.bearing.ground
    else: 0'f32
  result = Stride(pace: pace, still: 1 / (1 + 9 * runs * runs), at: fraction(phase - off),
    lag: 0.013 * m.bearing.drag * rate)
  for e in [HipAhead, HipUp, Squash]: result.weights[e] = bounce * m.bearing.bounce
  for e in [HipSide, HipTilt, ChestTilt, HeadTilt]: result.weights[e] = bounce * m.bearing.sway
  for e in [HipTurn, ChestTurn]: result.weights[e] = twist * m.bearing.twist
  for e in [HipLean, ChestLean, HeadNod]: result.weights[e] = bounce
  result.weights[HeadTurn] = twist
  for i in 0..<len(m.body.arms):
    let swing = (ahead + 0.3 * aside) * calm * m.bearing.swing * m.body.arms[i].nimble *
      x[FreeAt + i] * (1 - x[TenseAt + i])
    for part in 0..<ArmParts: result.weights[ArmAt[i] + part] = swing

func bob*(p: Puppet; soon: float32): float32 =
  ## How much higher the run will hold the hips `soon` seconds from now.
  let much = p.going.weights[HipUp]
  result = if much == 0: 0'f32
    else: (p.model.run.value(HipUp, p.going.at + p.feet.rate * soon) -
      p.model.run.value(HipUp, p.going.at)) * much

func bounce*(p: Puppet): float32 =
  ## How hard the run lifts the hips now.
  let much = p.going.weights[HipUp]
  result = if much == 0: 0'f32
    else: p.model.run.bend(HipUp, p.going.at) * p.feet.rate * p.feet.rate * much
