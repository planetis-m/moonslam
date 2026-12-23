## Thump's measures and temper.

import ../[figure, maths]

let ThumpShape* = FigureShape(
    hips: slot(0.64), waist: slot(0.9), chest: slot(1.22),
    neck: slot(1.78), head: slot(2), top: 2.62, lie: 0.98,
    halfWide: 0.96, halfDeep: 0.96,
    skullAt: slot(2.32), skullHalf: vec3(0.01, 0.01, 1.07),
    face: slot(1.59, 0.83), faceOnChest: true,
    arms: @[ArmShape(root: 0.78, wide: 1.13, y: 1.68, z: 0, upper: 0.52, fore: 0.52, palm: 0.41,
      hand: 0.45, away: 21),
    ArmShape(root: 0.78, wide: 1.13, y: 1.68, z: 0, upper: 0.52, fore: 0.52, palm: 0.41,
      hand: 0.45, away: 21)],
    legs: @[LegPair(wide: 0.43, front: 0.02, phase: 0)],
    leg: LegShape(thigh: 0.2, shin: 0.2, ankle: 0.2, heel: 0.3, ball: 0.24, toe: 0.5, wide: 0.31),
    chains: @[ChainShape(first: EndL0, on: Head, at: vec3(0.692252, 2.02, 0.854861),
      dir: vec3(0.06, -1, 0.06), links: 3, length: 0.6, root: 2.6, tip: 3.4,
      damp: 0.5, weight: 1.6, air: 0.35, flutter: 0.15, clear: 1),
    ChainShape(first: EndR0, on: Head, at: vec3(-0.692252, 2.02, 0.854861),
      dir: vec3(-0.06, -1, 0.06), links: 3, length: 0.6, root: 2.6, tip: 3.4,
      damp: 0.5, weight: 1.6, air: 0.35, flutter: 0.15, clear: 1),
    ChainShape(first: Tail0, on: Head, at: vec3(0, 2.05, -1.12),
      dir: vec3(0, -1, -0.3), links: 4, length: 0.98, root: 1.8, tip: 2.6,
      damp: 0.8, weight: 1.5, air: 0.5, flutter: 0.3, clear: 1.04),
    ChainShape(first: Sprout0, on: Head, at: vec3(-0.800927, 2.52, 0.581907),
      dir: vec3(-0.12, 1, 0.05), links: 2, length: 0.3, root: 6, tip: 7,
      damp: 0.26, weight: 0.1, air: 0.6, flutter: 0.4)],
    own: @[Extra(bone: Hide, on: Head, at: vec3(0, 2.45, 0)),
    Extra(bone: Bird, on: Head, at: vec3(0.790649, 2.56, -0.595797))])

let ThumpTemper* = Temper(gives: 0.42, narrow: 1.5, blink: 4.4, eyes: 0.8)
