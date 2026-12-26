## What stands on the arena's floor, in three pieces: walls, cover, the vents and the scarf
## that somebody lost.

import ../../../core/stadium
import ../../../gfx/shapes
import ".."/[forms, meshes, outlines, vectors]
import cover, measures, walls

const
  LostAt = -37.4               ## its x
  Lying: seq[V] = @[[-1.25, 0.03, 0.3], [-0.75, 0.05, 0.42], [-0.25, 0.07, 0.1],
    [0.12, 0.09, -0.34], [0.55, 0.06, -0.38], [0.74, 0.07, 0.02], [0.42, 0.1, 0.34],
    [-0.06, 0.2, 0.16], [-0.42, 0.17, -0.2], [-0.8, 0.05, -0.48]]

func rim(spots: openArray[array[4, float64]]): Rim =
  ## From places and the directions they look in.
  result = @[]
  for i in 0..<spots.len:
    let (x, y, nx, ny) = (spots[i][0], spots[i][1], spots[i][2], spots[i][3])
    let long = size(nx, ny)
    result.add RimPoint(p: [x, y], n: [nx / long, ny / long], s: float64(i) * 0.1)

proc vents(m: var Mesh; half: Half) =
  for i in 0..<TheArena.vents.len:
    let p = TheArena.vents[i].p
    if half.isIn(float64(p.x)):
      let on = frame([float64(p.x), 0.0, float64(p.z)])
      m.look = look(Paint.Brass, FirstVent + i)
      lathe m, @[[VentR + 0.165, 0.0], [VentR + 0.16, 0.075], [VentR + 0.115, 0.115],
        [VentR + 0.05, 0.115], [VentR + 0.005, 0.085], [VentR + 0.005, 0.0]], 96, round = 0.02,
        fine = 0.5, on = on
      lathe m, @[[0.265, 0.02], [0.265, 0.1], [0.2, 0.15], [0.1, 0.165], [0.08, 0.2],
        [0.001, 0.21]], 32, round = 0.02, fine = 0.5, on = on

proc lostScarf(m: var Mesh) =
  let on = frame([LostAt, 0.0, 26.4], [0.0, 24.0, 0.0], 1.25)
  let wool = rim([[-0.15, -0.016, -0.3, -1.0], [0.15, -0.016, 0.3, -1.0], [0.172, 0.003, 1.0, 0.0],
    [0.15, 0.022, 0.25, 1.0], [-0.15, 0.022, -0.25, 1.0], [-0.172, 0.003, -1.0, 0.0]])
  let fringe = rim([[-0.018, -0.008, -0.7, -0.5], [0.018, -0.008, 0.7, -0.5],
    [0.0, 0.012, 0.0, 1.0]])
  let line = spline(Lying, 48)
  var path: seq[V] = @[]
  for i in 0..<line.len: path.add line[i] + [0.0, 0.007 * sin(float64(i) * 1.35), 0.0]
  m.look = look(Cloth, LostPart)
  sweep m, wool, path, up = Up, ends = flatEnds(0.01), on = on
  for (i, before) in [(0, 1), (line.len - 1, line.len - 2)]:
    let (p, q) = (line[i], line[before])
    let long = size(p[0] - q[0], p[2] - q[2])
    let (x, z) = ((p[0] - q[0]) / long, (p[2] - q[2]) / long)
    for k in -2..2:
      let at: V = [p[0] - z * float64(k) * 0.07, 0.0, p[2] + x * float64(k) * 0.07]
      let aside = 0.03 * sin(float64(k * 5 + i))
      sweep m, fringe, @[at + [0.0, 0.035, 0.0],
        at + [x * 0.09 - z * aside, 0.03, z * 0.09 + x * aside],
        at + [x * 0.19, 0.015, z * 0.19]], up = Up, ends = flatEnds(0.004), on = on

proc field(half: Half): Shape =
  var m = newMesh()
  walls m, half
  cover m, half
  vents m, half
  if half.isIn(LostAt): lostScarf m
  result = shape(m)

proc westField*(): Shape = field(West)
proc middleField*(): Shape = field(Middle)
proc eastField*(): Shape = field(East)
