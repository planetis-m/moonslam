## Khep's measures and temper.

import ../[figure, maths]

let KhepShape* = FigureShape(
    hips: slot(0.66, -0.06), waist: slot(0.86, -0.08),
    chest: slot(1.08, -0.02), neck: slot(1.36, 0.2), head: slot(1.5, 0.34), top: 3.05, lie: 0.95,
    halfWide: 0.46, halfDeep: 0.36,
    skullAt: slot(1.74, 0.33), skullHalf: vec3(0.41, 0.43, 0.42),
    arms: @[ArmShape(root: 0.2, wide: 0.58, y: 1.34, z: 0.1, upper: 0.42, fore: 0.4, palm: 0.15,
      hand: 0.17, away: 33),
    ArmShape(root: 0.2, wide: 0.58, y: 1.34, z: 0.1, upper: 0.42, fore: 0.4, palm: 0.15,
      hand: 0.17, away: 33),
    ArmShape(root: 0.1, wide: 0.4, y: 0.96, z: 0.18, upper: 0.25, fore: 0.23, palm: 0.075,
      hand: 0.085, away: 30),
    ArmShape(root: 0.1, wide: 0.4, y: 0.96, z: 0.18, upper: 0.25, fore: 0.23, palm: 0.075,
      hand: 0.085, away: 30)],
    legs: @[LegPair(wide: 0.23, front: -0.02, phase: 0)],
    leg: LegShape(thigh: 0.23, shin: 0.21, ankle: 0.16, heel: 0.2, ball: 0.15, toe: 0.38,
      wide: 0.16),
    chains: @[ChainShape(first: FeelerL0, on: Head, at: vec3(0.04, 1.46, 0.76),
      dir: vec3(1, 0.05, -0.35), links: 3, length: 0.54, root: 7, tip: 8,
      damp: 0.26, weight: 0.1, air: 0.4, flutter: 0.2),
    ChainShape(first: FeelerR0, on: Head, at: vec3(-0.04, 1.46, 0.76),
      dir: vec3(-1, 0.05, -0.35), links: 3, length: 0.54, root: 7, tip: 8,
      damp: 0.26, weight: 0.1, air: 0.4, flutter: 0.2),
    ChainShape(first: Beard0, on: Head, at: vec3(0, 1.17, 0.66),
      dir: vec3(0, -1, 0.12), links: 2, length: 0.36, root: 4.5, tip: 5.5,
      damp: 0.35, weight: 0.2, air: 0.3, flutter: 0.1),
    ChainShape(first: Sash0, on: Hips, at: vec3(0, 0.7, 0.24),
      dir: vec3(0, -1, 0.1), links: 2, length: 0.4, root: 1.2, tip: 0,
      damp: 0.4, weight: 0.8, air: 0.6, flutter: 0.5)],
    lumps: @[LumpShape(bone: Charm, on: Hips, at: vec3(0.33, 0.7, 0.16), thick: 0.05, hz: 2,
      damp: 0.25, give: vec3(0.06, 0.03, 0.06))],
    own: @[Extra(bone: CaseL, on: Chest, at: vec3(0.3, 1.5, -0.2)),
    Extra(bone: CaseR, on: Chest, at: vec3(-0.3, 1.5, -0.2)),
    Extra(bone: WingL, on: Chest, at: vec3(0.14, 1.4, -0.33)),
    Extra(bone: WingR, on: Chest, at: vec3(-0.14, 1.4, -0.33)),
    Extra(bone: Disc, on: Head, at: vec3(0, 2.62, 0.52))])

let KhepTemper* = Temper(gives: 0.55, narrow: 1.1, blink: 5.2, eyes: 0.7, shows: 0.9)
