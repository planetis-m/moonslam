## The small shapes: what the crowd holds, what flies, Halley's scarf and a lump
## of stone.

import std/math
import kit/geometry
import ../../gfx/[crowd, greenery, shapes]
from ../../rig/maths import unit
import modelling

# What the crowd holds

proc propShapes*(): array[5, Shape] =
  ## Heights are shifted by 4 m for each part of the body that carries them.
  ## The inks are those of the look `Guest`.
  const Wood = 0
  var flag = Modeller()
  flag.tube(24, vec3(0, -0.35, 0), vec3(0, 1.5, 0), 0.032, Wood)
  flag.ink = 1
  let cloth = uint32(flag.shape.vertices.len)
  for v in 0..<3:
    for u in 0..<8:
      add flag, corner(vec3(0, 1.46 - float32(v) * 0.34 + 24, 0), vec3(0, 0, 1),
        0, float32(u) / 7, float32(v) / 2)
  flag.join(cloth, 8, 3)

  var hoof = Modeller()
  hoof.slab(24, [(-0.16'f32, 0'f32), (0.16'f32, 0'f32), (0.22'f32, 0.3'f32),
    (0.38'f32, 0.52'f32), (0.4'f32, 0.92'f32), (0.28'f32, 1.14'f32),
    (0.14'f32, 1.1'f32), (0.05'f32, 0.86'f32), (0'f32, 0.7'f32),
    (-0.05'f32, 0.86'f32), (-0.14'f32, 1.1'f32), (-0.28'f32, 1.14'f32),
    (-0.4'f32, 0.92'f32), (-0.38'f32, 0.52'f32), (-0.22'f32, 0.3'f32)], 0.11, 2,
    vec3(0, -0.12, 0.02))

  var lantern = Modeller()
  lantern.tube(24, vec3(0, -0.1, 0.02), vec3(0.05, 0.62, 0.08), 0.024, Wood, 4)
  lantern.tube(24, vec3(0.05, 0.62, 0.08), vec3(0.26, 0.6, 0.16), 0.02, Wood, 4)
  lantern.ball(24, vec3(0.26, 0.25, 0.16), vec3(0.25, 0.23, 0.25), 10, 7, 3,
    0.1, 0.9)
  lantern.ball(24, vec3(0.26, 0.49, 0.16), vec3(0.11, 0.05, 0.11), 7, 3, 4,
    0.3, 1)
  lantern.ball(24, vec3(0.26, 0.02, 0.16), vec3(0.1, 0.04, 0.1), 7, 3, 4, 0,
    0.7)

  var cup = Modeller()
  cup.tube(24, vec3(0.02, -0.02, 0.1), vec3(0.03, 0.24, 0.1), 0.095, 10, 7)
  cup.tube(24, vec3(0.03, 0.22, 0.1), vec3(0.09, 0.46, 0.13), 0.014, Wood, 3)

  var rest = Modeller(piece: ord(Sign))
  rest.slab(28, [(-0.98'f32, -0.5'f32), (0.98'f32, -0.52'f32), (1'f32, 0.5'f32),
    (-0.96'f32, 0.53'f32)], 0.03, 5, vec3(0, 0.22, 0))
  for t in [-1'f32, 1'f32]:
    rest.tube(28, vec3(t * 0.42, -0.62, -0.03), vec3(t * 0.44, 0.5, -0.05),
      0.03, Wood, 4)
  rest.piece = ord(Drum)
  rest.ink = 7
  let tub = uint32(rest.shape.vertices.len)
  for v in 0..1:
    for i in 0..<12:
      let a = float32(i) / 12 * float32(2 * PI)
      let y: float32 = if v == 1: 0.26 else: -0.24
      add rest, corner(vec3(sin(a) * 0.46, y + 32, cos(a) * 0.46),
        vec3(sin(a), 0, cos(a)), float32(v), a, float32(v))
  rest.join(tub, 12, 2, wrap = true)
  rest.ball(32, vec3(0, 0.255, 0), vec3(0.47, 0.03, 0.47), 12, 3, 6, 0.5, 1)
  rest.piece = ord(Book)
  for t in [-1'f32, 1'f32]:
    rest.ink = 8
    let page = uint32(rest.shape.vertices.len)
    for v in 0..1:
      for i in 0..<4:
        let r = float32(i) / 3 * 0.34
        add rest, corner(vec3(t * r,
          0.07 * sin(float32(i) / 3 * float32(PI) * 0.8) + 32,
          (float32(v) - 0.5) * 0.46), vec3(0, 1, 0), r, t * r,
          float32(v) - 0.5)
    rest.join(page, 4, 2, flip = t > 0)
  rest.piece = ord(Tray)
  rest.ball(32, vec3(0, 0.06, 0.1), vec3(0.62, 0.05, 0.42), 14, 5, 9)
  for (x, z) in [(-0.36'f32, 0.08'f32), (-0.12'f32, 0.26'f32),
      (0.14'f32, 0.26'f32), (0.38'f32, 0.08'f32), (-0.12'f32, -0.04'f32),
      (0.14'f32, -0.04'f32)]:
    rest.tube(32, vec3(x, 0.08, z), vec3(x, 0.32, z), 0.085, 10, 6)
  rest.piece = ord(Asleep)
  rest.ink = 11
  for t in 0..<3:
    let z = uint32(rest.shape.vertices.len)
    for v in 0..1:
      for u in 0..1:
        add rest, corner(vec3(0, 36, 0), vec3(0, 0, 1), float32(t),
          float32(u) - 0.5, float32(v) - 0.5)
    rest.join(z, 2, 2)
  result = [flag.finished, hoof.finished, lantern.finished, cup.finished,
    rest.finished]

# What flies

proc fan(m: var Modeller; outline: openArray[(float32, float32)];
    middle: (float32, float32); wing: float32) =
  for side in [1'f32, -1'f32]:
    let n = vec3(0, 1, 0)
    let o = m.add corner(vec3(middle[0] * side, 0, middle[1]), n, 0, wing, 0)
    for (x, z) in outline:
      add m, corner(vec3(x * side, 0, z), n, 0, wing, 1)
    for i in 1'u32..uint32(outline.len - 1):
      if side > 0: triangle m, o, o + i, o + i + 1
      else: triangle m, o, o + i + 1, o + i

proc sliver(m: var Modeller; turn, near, far, half: float32) =
  let (x, y) = (sin(turn), cos(turn))
  proc spot(m: var Modeller; x, y, t, n: float32): uint32 {.nimcall.} =
    add m, corner(vec3(x * t + y * n, y * t - x * n, 0), vec3(0, 0, 1),
      y * t - x * n)
  let a = m.spot(x, y, near, 0)
  let b = m.spot(x, y, (near + far) / 2, -half)
  let c = m.spot(x, y, far, 0)
  let d = m.spot(x, y, (near + far) / 2, half)
  triangle m, a, d, c
  triangle m, a, c, b

proc lifeShape*(): Shape =
  ## The four kinds in one shape, told apart by their place.
  var m = Modeller(piece: ord(Butterfly))
  m.fan([(0.012'f32, -0.02'f32), (0.012'f32, 0.1'f32), (0.1'f32, 0.22'f32),
    (0.25'f32, 0.3'f32), (0.36'f32, 0.26'f32), (0.36'f32, 0.14'f32),
    (0.28'f32, 0.02'f32), (0.13'f32, -0.03'f32), (0.012'f32, -0.02'f32)],
    (0.15'f32, 0.13'f32), 0)
  m.fan([(0.012'f32, -0.02'f32), (0.13'f32, -0.03'f32), (0.25'f32, -0.06'f32),
    (0.28'f32, -0.16'f32), (0.22'f32, -0.27'f32), (0.12'f32, -0.28'f32),
    (0.05'f32, -0.16'f32), (0.012'f32, -0.02'f32)], (0.14'f32, -0.13'f32), 1)
  m.ink = 1
  let body = uint32(m.shape.vertices.len)
  for (z, r) in [(0.17'f32, 0.004'f32), (0.11'f32, 0.03'f32),
      (0'f32, 0.024'f32), (-0.13'f32, 0.03'f32), (-0.22'f32, 0.004'f32)]:
    for i in 0..<6:
      let a = float32(i) / 6 * float32(2 * PI)
      add m, corner(vec3(sin(a) * r, cos(a) * r + 0.012, z),
        vec3(sin(a), cos(a), 0), cos(a) * r + 0.012)
  m.join(body, 6, 5, wrap = true)
  for side in [1'f32, -1'f32]:
    let n = vec3(0, 1, 0)
    let a = m.add corner(vec3(side * 0.008, 0.02, 0.14), n, 0.02)
    let b = m.add corner(vec3(side * 0.022, 0.02, 0.14), n, 0.02)
    let c = m.add corner(vec3(side * 0.075, 0.06, 0.27), n, 0.06)
    if side > 0: triangle m, a, c, b
    else: triangle m, a, b, c
  m.piece = ord(Firefly)
  m.ink = 3
  let middle = m.add corner(vec3(0, 0, 0), vec3(0, 0, 1))
  for i in 0..<12:
    let a = float32(i) / 12 * float32(2 * PI)
    add m, corner(vec3(sin(a) * 0.062, cos(a) * 0.062, 0), vec3(0, 0, 1),
      cos(a) * 0.062)
  for i in 0'u32..<12'u32:
    triangle m, middle, middle + 1 + (i + 1) mod 12, middle + 1 + i
  for i in 0..<4:
    let far: float32 = if i mod 2 == 1: 0.17 else: 0.26
    m.sliver(float32(i) / 4 * float32(2 * PI), 0.03, far, 0.018)
  m.piece = ord(Flyer.Seed)
  m.ink = 2
  for i in -3..3:
    m.sliver(float32(i) * 0.42, 0.02, 0.21 - abs(float32(i)) * 0.012, 0.013)
  m.sliver(float32(PI), 0, 0.17, 0.011)
  m.ink = 4
  m.sliver(float32(PI), 0.13, 0.25, 0.024)
  m.piece = ord(Flyer.Air)
  m.ink = 5
  let air = uint32(m.shape.vertices.len)
  for t in 0..20:
    for side in [-1'f32, 1'f32]:
      add m, corner(vec3(side, float32(t) / 20, 0), vec3(0, 0, 1),
        float32(t) / 20)
  for t in 0'u32..<20'u32:
    let n = air + t * 2
    quad m, n, n + 1, n + 3, n + 2
  for i in 0..<m.shape.vertices.len:
    let part = m.shape.vertices[i].part
    m.shape.vertices[i].position.z += float32(part[1]) * 10
    if part[0] == 1: m.shape.vertices[i].position.x += 5
  result = m.finished

# Halley's scarf

proc scarfShape*(): Shape =
  ## A strip of cloth, 7 by 90. Its look lays it along the joints.
  const (Across, Down) = (7, 90)
  var m = Modeller()
  func spot(i, k: int): Vec3 =
    Vec3(x: float32(i) / float32(Across - 1) * 2 - 1,
      y: float32(k) / float32(Down - 1), z: 0)
  proc put(m: var Modeller; p, n: Vec3; pen = 0.5'f32): uint32 =
    add m, SurfacePoint(p: p, n: n, grain: vec3(0, 1, 0), h: p.y,
      u: p.x * 0.5 + 0.5, v: p.y)
  for side in [1'f32, -1'f32]:
    let first = uint32(m.shape.vertices.len)
    for k in 0..<Down:
      for i in 0..<Across: discard m.put(spot(i, k), vec3(0, 0, side))
    m.join(first, Across, Down, flip = side < 0)
  # The rounded hem, half a circle on every side.
  proc hem(m: var Modeller; at: openArray[Vec3]; out0: Vec3; flip: bool) =
    let first = uint32(m.shape.vertices.len)
    for p in at:
      for n in 0..4:
        let a = float32(n) / 4 * float32(PI)
        discard m.put(p, vec3(out0.x * sin(a), out0.y * sin(a), cos(a)))
    m.join(first, 5, at.len, flip = flip)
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

# A lump of stone

proc lumpShape*(): Plain =
  ## An uneven stone with twenty flat sides.
  const Faces = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10,
    2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6,
    2, 10, 8, 6, 7, 9, 8, 1]
  const G: float32 = 1.618034
  let corners = [vec3(-1, G, 0), vec3(1, G, 0), vec3(-1, -G, 0), vec3(1, -G, 0),
    vec3(0, -1, G), vec3(0, 1, G), vec3(0, -1, -G), vec3(0, 1, -G), vec3(G, 0, -1),
    vec3(G, 0, 1), vec3(-G, 0, -1), vec3(-G, 0, 1)]
  proc uneven(p: Vec3): Vec3 {.nimcall.} =
    let q = unit(p) * 0.5
    func whole(x: float32): float32 {.nimcall.} = floor(x * 50 + 0.5)
    result = q * (0.86 + 0.3 * abs(sin(whole(q.x) * 12.9 + whole(q.y) * 78.2 +
      whole(q.z) * 37.7)))
  result = Plain()
  for i in 0..<Faces.len div 3:
    let side = [uneven(corners[Faces[i * 3]]), uneven(corners[Faces[i * 3 + 1]]),
      uneven(corners[Faces[i * 3 + 2]])]
    let normal = unit(cross(side[1] - side[0], side[2] - side[0]))
    for k in 0..2:
      add result.triangles, uint32(result.places.len)
      add result.places, side[k]
      add result.normals, normal
