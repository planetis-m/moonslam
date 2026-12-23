## Digby's measures and temper.

import ../[figure, maths]

let DigbyShape* = FigureShape(
    hips: slot(0.46, -0.02), waist: slot(0.68, -0.02),
    chest: slot(0.96, -0.03), neck: slot(1.2, 0.04), head: slot(1.28, 0.08), top: 2.36, lie: 0.56,
    halfWide: 0.69, halfDeep: 0.63,
    skullAt: slot(1.6, 0.06), skullHalf: vec3(0.52, 0.52, 0.5),
    arms: @[ArmShape(root: 0.18, wide: 0.555, y: 1.05, z: -0.02, upper: 0.26, fore: 0.2, palm: 0.31,
      hand: 0.32, away: 44),
    ArmShape(root: 0.18, wide: 0.555, y: 1.05, z: -0.02, upper: 0.36, fore: 0.26, palm: 1,
      hand: 0.8, away: 66)],
    legs: @[LegPair(wide: 0.33, front: 0.02, phase: 0)],
    leg: LegShape(thigh: 0.13, shin: 0.13, ankle: 0.16, heel: 0.22, ball: 0.19, toe: 0.4,
      wide: 0.195),
    chains: @[ChainShape(first: Tail0, on: Hips, at: vec3(0, 0.41, -0.6),
      dir: vec3(0, 0.02, -1), links: 2, length: 0.34, root: 3.4, tip: 2.6,
      damp: 0.3, curl: 22, weight: 0.3, air: 0.3),
    ChainShape(first: Cord0, on: ForeR, at: vec3(-1.145, 1.09, -0.12),
      dir: vec3(0, 0, -1), links: 2, length: 0.26, root: 0, tip: 0,
      damp: 0.25, weight: 1, air: 0.4)],
    lumps: @[LumpShape(bone: Belly, on: Waist, at: vec3(0, 0.72, 0.25), thick: 0.4, hz: 2.9,
      damp: 0.28, give: vec3(0.05, 0.07, 0.05)),
    LumpShape(bone: Nose, on: Head, at: vec3(0, 1.45, 0.62), thick: 0.12, hz: 5, damp: 0.25,
      give: vec3(0.05, 0.06, 0.03)),
    LumpShape(bone: Card, on: Head, at: vec3(-0.36, 1.98, 0.21), thick: 0.02, hz: 6, damp: 0.2,
      give: vec3(0.03, 0.03, 0.05)),
    LumpShape(bone: Mug, on: Hips, at: vec3(-0.585, 0.6, -0.42), thick: 0.1, hz: 2.4, damp: 0.18,
      give: vec3(0.08, 0.05, 0.08)),
    LumpShape(bone: Cage, on: Hips, at: vec3(0.505, 0.65, 0.535), thick: 0.1, hz: 2, damp: 0.16,
      give: vec3(0.09, 0.05, 0.09))],
    own: @[Extra(bone: Engine, on: ForeR, at: vec3(-1.030044, 0.838497, -0.02)),
    Extra(bone: Drill, on: HandR, at: vec3(-1.368055, 0.688004, -0.02)),
    Extra(bone: Canary, on: Cage, at: vec3(0.53, 0.37, 0.57))])

let DigbyTemper* = Temper(gives: 0.7, narrow: 1.35, blink: 3.1, eyes: 1.3, shows: 1.1)
