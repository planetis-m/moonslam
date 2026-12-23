## Halley's measures and temper.

import ../[figure, maths]

let HalleyShape* = FigureShape(
    hips: slot(0.66), waist: slot(0.84), chest: slot(1.02),
    neck: slot(1.24), head: slot(1.34, 0.02), top: 2.6, lie: 0.3,
    halfWide: 0.34, halfDeep: 0.27,
    skullAt: slot(1.74, -0.03), skullHalf: vec3(0.49, 0.455, 0.49),
    arms: @[ArmShape(root: 0.12, wide: 0.31, y: 1.09, z: 0, upper: 0.304, fore: 0.247, palm: 0.135,
      hand: 0.14, away: 36),
    ArmShape(root: 0.12, wide: 0.31, y: 1.09, z: 0, upper: 0.304, fore: 0.247, palm: 0.135,
      hand: 0.14, away: 36)],
    legs: @[LegPair(wide: 0.205, front: 0.01, phase: 0)],
    leg: LegShape(thigh: 0.24, shin: 0.21, ankle: 0.17, heel: 0.25, ball: 0.22, toe: 0.42,
      wide: 0.18),
    chains: @[ChainShape(first: Hair0, on: Head, at: vec3(0, 2.02, -0.3),
      dir: vec3(0, 0.1, -1), links: 2, length: 0.76, root: 2.6, tip: 1.7,
      damp: 0.35, weight: 0.2, air: 0.6, flutter: 0.5),
    ChainShape(first: Fringe0, on: Head, at: vec3(0, 2, 0.34),
      dir: vec3(0, -1, 0.35), links: 1, length: 0.3, root: 3.6, tip: 3.6,
      damp: 0.4, weight: 0.2, air: 0.4, flutter: 0.3),
    ChainShape(first: Scarf0, on: Neck, at: vec3(0.13, 1.28, -0.24),
      dir: vec3(0.3, -0.25, -1), links: 15, length: 3.8, root: 0, tip: 0,
      damp: 0.3, weight: 0.4, air: 0.6, flutter: 7, wind: vec3(0.6, 1.8, -4))],
    own: @[Extra(bone: Board, on: Chest, at: vec3(0.02, 1, -0.43))])

let HalleyTemper* = Temper(narrow: 0.9, blink: 2.8, eyes: 1.3, shows: 1.1)
