## Halley's scarf, which no model has.

{.feature: "staticContracts".}

import std/math
import kit/types
import modelling, shapes

const
  ScarfJoints* = 15

proc scarfShape*(): Shape =
  ## A strip of cloth, 7 by 90, to give `openShape` with `ball` around the
  ## hero: its look lays it along the joints.
  const (Across, Down) = (7, 90)
  var m = Modeller()
  func spot(i, k: int): Vec3 =
    Vec3(x: float32(i) / float32(Across - 1) * 2 - 1,
      y: float32(k) / float32(Down - 1), z: 0)
  proc put(m: var Modeller; p, n: Vec3; pen = 0.5'f32): uint32 =
    add m, SurfacePoint(p: p, n: n, grain: vec3(0, 1, 0), h: p.y,
      u: p.x * 0.5 + 0.5, v: p.y)
  for side in [1'f32, -1'f32]:
    let first = uint32(len(m.shape.vertices))
    for k in 0..<Down:
      for i in 0..<Across: discard m.put(spot(i, k), vec3(0, 0, side))
    m.join(first, Across, Down, flip = side < 0)
  # The rounded hem, half a circle on every side.
  proc hem(m: var Modeller; at: openArray[Vec3]; out0: Vec3; flip: bool) =
    let first = uint32(len(m.shape.vertices))
    for p in at:
      for n in 0..4:
        let a = float32(n) / 4 * float32(PI)
        discard m.put(p, vec3(out0.x * sin(a), out0.y * sin(a), cos(a)))
    m.join(first, 5, len(at), flip = flip)
  var ends: array[2, seq[Vec3]] = [@[], @[]]
  var sides: array[2, seq[Vec3]] = [@[], @[]]
  for i in 0..<Across:
    add ends[0], spot(i, 0)
    add ends[1], spot(i, Down - 1)
  for k in 0..<Down:
    add sides[0], spot(0, k)
    add sides[1], spot(Across - 1, k)
  hem m, ends[0], vec3(0, -1, 0), false
  hem m, ends[1], vec3(0, 1, 0), true
  hem m, sides[0], vec3(-1, 0, 0), true
  hem m, sides[1], vec3(1, 0, 0), false
  result = m.shape
  result.hull = result.triangles

proc scarfNumbers*(joints, wide: openArray[Vec3]): array[32, Vec4] =
  ## What the `Scarf` look reads: where the `ScarfJoints` joints are and which
  ## way the cloth is wide at each.
  result = default(array[32, Vec4])
  for i in 0..<min(len(joints), 15):
    result[i] = vec4(joints[i].x, joints[i].y, joints[i].z, 0)
  for i in 0..<min(len(wide), 15):
    result[15 + i] = vec4(wide[i].x, wide[i].y, wide[i].z, 0)
  result[30] = vec4(0.31, 3.6, 0.6, 0)
  result[31] = vec4(0.007, 0.08, 0.4, 1.12)
