## Halley's scarf.

{.feature: "staticContracts".}

import kit/types

const
  ScarfJoints* = 15

proc scarfNumbers*(joints, wide: openArray[Vec3]): array[32, Vec4] =
  ## What the `Scarf` look reads: where the `ScarfJoints` joints are and which
  ## way the cloth is wide at each.
  result = default(array[32, Vec4])
  for i in 0..<min(joints.len, 15):
    result[i] = vec4(joints[i].x, joints[i].y, joints[i].z, 0)
  for i in 0..<min(wide.len, 15):
    result[15 + i] = vec4(wide[i].x, wide[i].y, wide[i].z, 0)
  result[30] = vec4(0.31, 3.6, 0.6, 0)
  result[31] = vec4(0.007, 0.08, 0.4, 1.12)
