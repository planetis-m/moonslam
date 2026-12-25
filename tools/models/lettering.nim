## The name over both scoreboards. The stands' model spells it in square
## capitals; this puts the title's MOONSLAM there, its second O the moon. It does
## so in the model itself, any number of times.

import std/math
import kit/types
import ../../gfx/[drawing, shapes]
import modelling

type
  Spot = object
    ## A corner of a letter, in the title's units: y down, capitals 100 high.
    x, y: float32

  Letter = object
    ## A flat figure of triangles, three corners each. Neighbours share their
    ## corners, so an edge that only one triangle has is on the outside.
    corners: seq[Spot]
    triangles: seq[int]

const
  Brass = 22                   # among the stands' inks
  Dusk = 14
  Name = 114                # the piece that is lettering
  Unit = 0.0142'f32            # metres
  Height = 9.37'f32            # of the letters' middle
  Back = -40.39'f32
  Front = -40.09'f32
  FaceFront = -40.05'f32
  TopM = [[0'f32, 100, 22, 100], [0, 0, 22, 40], [25, 0, 22, 40], [56, 57, 48.5, 88],
    [56, 57, 63.5, 88], [87, 0, 90, 40], [112, 0, 90, 40], [112, 100, 90, 100]]
  TopN = [[0'f32, 100, 22, 100], [0, 0, 22, 35], [24, 0, 22, 35], [68, 65, 66, 100],
    [68, 65, 90, 100], [68, 0, 90, 0]]
  TopL = [[0'f32, 0, 22, 0], [0, 100, 22, 80], [66, 100, 66, 80]]
  TopA = [[0'f32, 100, 24, 100], [8.58, 78, 32, 78], [15.99, 59, 39.5, 59],
    [39, 0, 52, 25], [65, 0, 52, 25], [88.01, 59, 64.5, 59], [95.42, 78, 72, 78],
    [104, 100, 80, 100]]

func corner(l: var Letter; x, y: float32): int =
  ## The corner there, a new one if it has none.
  result = -1
  for i in 0..<l.corners.len:
    if abs(l.corners[i].x - x) < 0.01 and abs(l.corners[i].y - y) < 0.01:
      return i
  result = l.corners.len
  add l.corners, Spot(x: x, y: y)

func triangle(l: var Letter; a, b, c: int) =
  ## Leaves out those without a surface; the others all turn the same way.
  let (p, q, r) = (l.corners[a], l.corners[b], l.corners[c])
  let area = (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x)
  if abs(area) > 0.01:
    let (second, third) = if area < 0: (b, c) else: (c, b)
    add l.triangles, a
    add l.triangles, second
    add l.triangles, third

func strip(l: var Letter; rungs: openArray[array[4, float32]]; left: float32) =
  ## A band between pairs of corners.
  for i in 1..<rungs.len:
    let (p, q) = (rungs[i - 1], rungs[i])
    let a = l.corner(p[0] + left, p[1])
    let b = l.corner(p[2] + left, p[3])
    let c = l.corner(q[2] + left, q[3])
    let d = l.corner(q[0] + left, q[1])
    triangle l, a, b, c
    triangle l, a, c, d

func stroke(l: var Letter; line: openArray[float64]; half, left, top: float32) =
  ## A line `2 * half` thick with butt ends.
  var rungs: seq[array[4, float32]] = @[]
  let last = line.len div 2 - 1
  for i in 0..last:
    let (a, b) = (max(i - 1, 0), min(i + 1, last))
    let (dx, dy) = (float32(line[b * 2] - line[a * 2]),
      float32(line[b * 2 + 1] - line[a * 2 + 1]))
    let k = half / sqrt(dx * dx + dy * dy)
    let (x, y) = (float32(line[i * 2]), float32(line[i * 2 + 1]) + top)
    add rungs, [x - dy * k, y + dx * k, x + dy * k, y - dx * k]
  strip l, rungs, left

func round(l: var Letter; x, y, inner, outer: float32) =
  const Sides = 32
  var rungs: seq[array[4, float32]] = @[]
  for i in 0..Sides:
    let a = float32(i) / float32(Sides) * float32(2 * PI)
    add rungs, [x + sin(a) * outer, y + cos(a) * outer, x + sin(a) * inner,
      y + cos(a) * inner]
  strip l, rungs, 0

proc stand(m: var Modeller; l: Letter; back, front, turn: float32) =
  ## Stands the letter up between `back` and `front`; a `turn` of -1 faces it
  ## the other way.
  proc placed(s: Spot; z, turn: float32): Vec3 =
    vec3((s.x - float32(LogoWidth) / 2) * Unit * turn, Height + (50 - s.y) * Unit, z * turn)
  let first = uint32(m.shape.vertices.len)
  for spot in l.corners:
    let p = placed(spot, front, turn)
    add m, SurfacePoint(p: p, n: vec3(0, 0, turn), h: p.y, seam: 0.3, u: p.x, v: p.y)
  for i in l.triangles: add m.shape.triangles, first + uint32(i)
  let count = l.triangles.len
  for i in 0..<count:
    let (a, b) = (l.triangles[i], l.triangles[if i mod 3 == 2: i - 2 else: i + 1])
    var outside = true
    for j in 0..<count:
      if l.triangles[j] == b and
          l.triangles[if j mod 3 == 2: j - 2 else: j + 1] == a:
        outside = false
    if outside:
      let (p, q) = (l.corners[a], l.corners[b])
      let length = sqrt((q.x - p.x) * (q.x - p.x) + (q.y - p.y) * (q.y - p.y))
      let n = vec3((p.y - q.y) / length * turn, (p.x - q.x) / length, 0)
      let side = uint32(m.shape.vertices.len)
      for (spot, z) in [(p, front), (p, back), (q, back), (q, front)]:
        let at = placed(spot, z, turn)
        add m, SurfacePoint(p: at, n: n, h: at.y, seam: 0.3, u: at.x, v: at.y)
      quad m, side, side + 1, side + 2, side + 3

func isLettering(s: Shape; first: uint32): bool = int(s.vertices[int(first)].part[1]) == Name

func without(s: Shape; list: seq[uint32]; place: seq[uint32]): seq[uint32] =
  ## The triangles that aren't lettering, with the vertices' new places.
  result = newSeqOfCap[uint32](list.len)
  for i in list:
    if not s.isLettering(i): add result, place[int(i)]

proc rename*(stands: var Shape; body, hull: var seq[uint32]) =
  ## Puts the title's lettering over both scoreboards. `body` and `hull` are the
  ## reduced shape's triangles.
  var word = Letter()
  strip word, TopM, 0
  round word, 174, 50, 32, 53
  round word, 291, 50, 0, 56
  strip word, TopN, 357
  stroke word, LogoS, 10.5, 456, 0
  strip word, TopL, 551
  strip word, TopA, 621
  strip word, [[32'f32, 78, 39.5, 59], [72, 78, 64.5, 59]], 621
  strip word, TopM, 733
  var face = Letter()
  for (line, half) in LogoFace: stroke face, line, float32(half), 291, 50

  var kept = default(Shape)
  var place = newSeq[uint32](stands.vertices.len)
  for i in 0..<stands.vertices.len:
    place[i] = uint32(kept.vertices.len)
    if not stands.isLettering(uint32(i)): add kept.vertices, stands.vertices[i]
  kept.triangles = stands.without(stands.triangles, place)
  body = stands.without(body, place)
  hull = stands.without(hull, place)
  let first = kept.triangles.len
  var m = Modeller(piece: Name, shape: kept)
  for turn in [1'f32, -1'f32]:
    m.ink = Brass
    stand m, word, Back, Front, turn
    m.ink = Dusk
    stand m, face, Front, FaceFront, turn
  for i in first..<m.shape.triangles.len:
    add body, m.shape.triangles[i]
    add hull, m.shape.triangles[i]
  stands = m.shape
