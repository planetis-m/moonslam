## Matrices that put things in the arena, and what a point of view can see.

import std/math
import kit/[ddcore, types]
import camera

type
  Frustum* = object
    ## The sides of what an eye sees.
    planes: array[5, Vec4]

func ramp*(a, b, x: float64): float64 =
  ## 0 at `a`, 1 at `b`, and smooth in between.
  let t = clamp((x - a) / (b - a), 0.0, 1.0)
  result = t * t * (3 - 2 * t)

proc at*(x, y, z: float64): Mat4 =
  result = Mat4Identity
  result.m[3] = [float32(x), float32(y), float32(z), 1'f32]

proc turnX*(a: float64): Mat4 =
  let (c, s) = (float32(cos(a)), float32(sin(a)))
  Mat4(m: [[1'f32, 0, 0, 0], [0'f32, c, s, 0], [0'f32, -s, c, 0],
    [0'f32, 0, 0, 1]])

proc turnY*(a: float64): Mat4 =
  let (c, s) = (float32(cos(a)), float32(sin(a)))
  Mat4(m: [[c, 0, -s, 0], [0'f32, 1, 0, 0], [s, 0, c, 0], [0'f32, 0, 0, 1]])

proc turnZ*(a: float64): Mat4 =
  let (c, s) = (float32(cos(a)), float32(sin(a)))
  Mat4(m: [[c, s, 0, 0], [-s, c, 0, 0], [0'f32, 0, 1, 0], [0'f32, 0, 0, 1]])

proc sized*(x, y, z: float64): Mat4 =
  Mat4(m: [[float32(x), 0, 0, 0], [0'f32, float32(y), 0, 0],
    [0'f32, 0, float32(z), 0], [0'f32, 0, 0, 1]])

proc standing*(x, y, z, yaw: float64; size: float64 = 1): Mat4 =
  ## Turned about the upright axis and scaled, then moved.
  let (c, s) = (float32(cos(yaw) * size), float32(sin(yaw) * size))
  Mat4(m: [[c, 0, -s, 0], [0'f32, float32(size), 0, 0], [s, 0, c, 0],
    [float32(x), float32(y), float32(z), 1]])

proc sightOf*(m: Mat4): Frustum =
  ## Left, right, bottom, top and near of a matrix to the screen.
  func row(m: Mat4; i: int): Vec4 {.nimcall.} =
    Vec4(x: m.m[0][i], y: m.m[1][i], z: m.m[2][i], w: m.m[3][i])
  let (x, y, z, w) = (row(m, 0), row(m, 1), row(m, 2), row(m, 3))
  result = Frustum(planes: [w + x, w - x, w + y, w - y, z])
  for i in 0..<5:
    let p = result.planes[i]
    result.planes[i] = p / max(length(vec3(p.x, p.y, p.z)), 1e-9)

proc sightOf*(eye: Eye): Frustum = sightOf(projection(eye) * viewMatrix(eye))

func sees*(s: Frustum; at: Vec3; radius: float32): bool =
  ## Whether any of a ball is in the picture.
  result = true
  for p in s.planes:
    if p.x * at.x + p.y * at.y + p.z * at.z + p.w < -radius: return false

func sees*(s: Frustum; x, y, z, r: float64): bool =
  s.sees(Vec3(x: float32(x), y: float32(y), z: float32(z)), float32(r))
