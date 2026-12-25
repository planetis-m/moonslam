## The seven slabs of paving that Digby bursts through: each swings about its
## outer edge, which stays where it is. `heroes/digby` says how far.

{.feature: "staticContracts".}

import std/[colors, math]
import kit/geometry
import ../core/points
import ../gfx/[looks, renderer, shapes]
import heroes/digby
import effects

type
  PavingStones* = object
    tops, unders: array[Slabs, ShapeId]
    honey, slate, earth: LookId

const
  Middle: float32 = 0.15      ## how thick a slab is there …
  Rim: float32 = 0.3          ## … and at its outer edge

func hingeOf(k: int): (Point, Point) =
  ## The middle of a slab's outer edge, and which way the edge runs.
  let (a, b) = (slabCorner(k), slabCorner((k + 1) mod Slabs))
  result = ((a + b) * 0.5, direction(a, b))

proc slabShape(k: int; isUnder: bool): Shape =
  ## The paving with its cut sides, or the earth that clings to it. It lies at
  ## its hinge: x runs along the outer edge, and z away from the middle.
  proc add(places, normals: var seq[Vec3]; triangles: var seq[uint32]; n, a, b, c: Vec3)
      {.nimcall.} =
    for p in [a, b, c]:
      add triangles, uint32(len(places))
      add places, p
      add normals, n
  let (hinge, way) = hingeOf(k)
  let out0 = -perpendicular(way)
  proc on(p, hinge, way, out0: Point; h: float32): Vec3 {.nimcall.} =
    vec3(dot(p - hinge, way), h, dot(p - hinge, out0))
  let (a, b, o) = (slabCorner(k), slabCorner((k + 1) mod Slabs), Point())
  template at(p: Point; h: float32): Vec3 = on(p, hinge, way, out0, h)
  var places, normals: seq[Vec3] = @[]
  var triangles: seq[uint32] = @[]
  if isUnder:
    places.add(normals, triangles, vec3(0, -1, 0), o.at(-Middle), b.at(-Rim), a.at(-Rim))
  else:
    places.add(normals, triangles, vec3(0, 1, 0), o.at(0.004), a.at(0.004), b.at(0.004))
    for (p, q, deepP, deepQ) in [(a, o, Rim, Middle), (o, b, Middle, Rim)]:
      let side = perpendicular(direction(p, q))
      let n = vec3(dot(side, way), 0, dot(side, out0))
      places.add(normals, triangles, n, p.at(0), q.at(0), q.at(-deepQ))
      places.add(normals, triangles, n, p.at(0), q.at(-deepQ), p.at(-deepP))
  result = plainShape(places, normals, triangles)

proc openPavingStones*(r: var Renderer): PavingStones {.raises.} =
  ## Once, while the game loads.
  proc paving(light, shade: uint32): Look {.nimcall.} =
    Look(inks: @[Tones(light: Color(light), shade: Color(shade))], shader: "digbypit",
      plain: true)
  result = PavingStones(tops: default(array[Slabs, ShapeId]),
    unders: default(array[Slabs, ShapeId]),
    honey: r.openLook(paving(0xF0CF98FF'u32, 0x9A6FB4FF'u32)),
    slate: r.openLook(paving(0xB4C3DAFF'u32, 0x4F5DA0FF'u32)),
    earth: r.openLook(lookOf(DigbyPit)))
  for k in 0..<Slabs:
    result.tops[k] = r.openShape(slabShape(k, isUnder = false))
    result.unders[k] = r.openShape(slabShape(k, isUnder = true), lines = false)
  for look in [result.honey, result.slate, result.earth]: r.prepare(look, skinned = false)

proc draw*(r: var Renderer; stones: PavingStones; paving: Paving) {.raises.} =
  for k in 0..<Slabs:
    let (hinge, edge) = hingeOf(k)
    let at = paving.p + rotated(hinge, paving.turn)
    let way = rotated(edge, paving.turn)
    let away = -perpendicular(way)
    let c = cos(paving.tilts[k])
    let s = sin(paving.tilts[k])
    let place = Mat4(m: [[way.x, 0, way.z, 0], [away.x * s, c, away.z * s, 0],
      [away.x * c, -s, away.z * c, 0], [at.x, 0, at.z, 1]])
    draw r, Figure(shape: stones.tops[k], look: if paving.p.z < 0: stones.slate else: stones.honey,
      place: place)
    draw r, Figure(shape: stones.unders[k], look: stones.earth, place: place)
