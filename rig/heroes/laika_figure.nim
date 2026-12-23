## Laika's measures and temper.

import ../[figure, maths]

let LaikaShape* = FigureShape(big: 1.12,
    hips: slot(0.6, -0.02), waist: slot(0.75), chest: slot(0.9), neck: slot(1.13), head: slot(1.69),
    top: 2.36, lie: 0.3,
    halfWide: 0.34, halfDeep: 0.28,
    skullAt: slot(1.69), skullHalf: vec3(0.637, 0.637, 0.637),
    arms: @[ArmShape(root: 0.22, wide: 0.41, y: 0.93, z: 0, upper: 0.27, fore: 0.25, palm: 0.15,
      hand: 0.17, away: 24),
    ArmShape(root: 0.22, wide: 0.41, y: 0.93, z: 0, upper: 0.27, fore: 0.25, palm: 0.15,
      hand: 0.17, away: 24)],
    legs: @[LegPair(wide: 0.19, front: 0, phase: 0)],
    leg: LegShape(thigh: 0.185, shin: 0.185, ankle: 0.21, heel: 0.14, ball: 0.2, toe: 0.39,
      wide: 0.17),
    chains: @[ChainShape(first: EarL0, on: Head, at: vec3(0.1595, 1.855, -0.0495),
      dir: vec3(0.5, 0.86, -0.05), links: 3, length: 0.495, root: 1.7, tip: 1.2,
      damp: 0.22, curl: -75, weight: 0.1, air: 0, flutter: 0,
      inside: Bowl(at: vec3(0, 1.69, 0), r: 0.56, head: 0.34)),
    ChainShape(first: EarR0, on: Head, at: vec3(-0.3685, 1.8275, -0.055),
      dir: vec3(-0.16, -1, 0.08), links: 3, length: 0.484, root: 1.6, tip: 1.1,
      damp: 0.22, weight: 0.1, air: 0, flutter: 0,
      inside: Bowl(at: vec3(0, 1.69, 0), r: 0.56, head: 0.34)),
    ChainShape(first: Tail0, on: Hips, at: vec3(0, 0.62, -0.25),
      dir: vec3(0, 0.27, -1), links: 5, length: 1.15, root: 6, tip: 4,
      damp: 1, curl: 10, weight: 0.1, air: 0.12, flutter: 0)],
    lumps: @[LumpShape(bone: Tanks, on: Chest, at: vec3(0, 0.8, -0.32), thick: 0.2, hz: 5.5,
      damp: 0.4, give: vec3(0.03, 0.04, 0.03)),
    LumpShape(bone: Tag, on: Neck, at: vec3(0, 1.085, 0.517), thick: 0.02, hz: 3.2, damp: 0.16,
      give: vec3(0.03, 0.02, 0.05)),
    LumpShape(bone: BallPouch, on: Hips, at: vec3(0.3, 0.66, 0.14), thick: 0.09, hz: 2.6, damp: 0.2,
      give: vec3(0.04, 0.03, 0.04))],
    own: @[Extra(bone: Gun, on: HandR, at: vec3(-0.661, 0.309, 0))])

let LaikaTemper* = Temper(gives: 1.1, narrow: 1.5, blink: 2.8, eyes: 1.5, shows: 1.2)
