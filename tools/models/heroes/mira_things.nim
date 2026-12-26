## What Mira throws, the ice bolt and the shard, and the cut glass that both and her
## fan are made of.

import ".."/[forms, meshes, vectors]
import ../../../gfx/shapes

type
  MiraPaint* {.pure.} = enum
    Sky, High, Ground, Night, China, Gold, Hair, Team, Silk

  Gem* = object
    ## A long stone that stands on y: from its foot over its widest place to the tip.
    foot*, widest*, tip*: float64
    footWide*, wide*: float64  ## half its width there
    high*, low*: float64       ## the ridges ahead and behind; without `low` it is flat there
    edge*: float64             ## half the thickness of its rim
    flat*: float64 = 0.6       ## how much of the front ridge is left
    blunt*: float64 = 0.03

  Cut* = object
    ## How a gem is cut, and the light in it.
    round*: float64
    steps*: int
    seed*: int
    glow*: float64             ## a number for the whole gem, added to its sides' own
    bead*: int = -1            ## a small one is this part, and its sides aren't framed

template look*(paint: MiraPaint; part: int): Ink = ink(ord(paint), part)

const
  GlassLook* = look(Sky, 1)
  CrestLook* = look(Sky, 2)
  CuffLook* = look(Team, 18)
  FirstSide = 100              ## while a stone is cut, each side is a part of its own

func axes*(at, y, z: V): Frame = Frame(x: cross(y, z), y: y, z: z, at: at)

func sideOver(a, b, c, inner: V): Side =
  ## The plane through three points, looking away from `inner`.
  let way = unit(cross(b - a, c - a))
  let away = dot(way, a)
  result = if dot(way, inner) > away: side(-way, -away) else: side(way, away)

func sides(g: Gem): seq[Side] =
  let middle: V = [0.0, g.widest, 0.0]
  result = @[side([0.0, 0.0, 1.0], g.edge + g.high * g.flat)]
  for (face, ridge) in [(1.0, g.high), (-1.0, g.low)]:
    if ridge < 1e-4: result.add side([0.0, 0.0, -1.0], max(g.edge, 0.006))
    else:
      let z = g.edge * face
      let top: V = [0.0, g.widest, (g.edge + ridge) * face]
      for s in [1.0, -1.0]:
        let corner: V = [g.wide * s, g.widest, z]
        result.add sideOver([g.footWide * s, g.foot, z], corner, top, middle)
        result.add sideOver(corner, [0.0, g.tip, z], top, middle)
  for s in [1.0, -1.0]:
    let corner: V = [g.wide * s, g.widest, 0.0]
    result.add sideOver([g.footWide * s, g.foot, 0.0], corner, corner + [0.0, 0.0, 1.0], middle)
    result.add sideOver(corner, [0.0, g.tip, 0.0], [0.0, g.tip, 1.0], middle)
  result.add side([0.0, -1.0, 0.0], -g.foot)
  result.add side([0.0, 1.0, 0.0], g.tip - g.blunt)

proc frameSide(m: var Mesh; ids: seq[int]) =
  ## A side as a fan of triangles, whose middle knows how far each edge is.
  var middle: V = [0.0, 0.0, 0.0]
  for i in ids: middle = middle + m.corners[i].p
  middle = middle * (1 / float64(ids.len))
  let first = m.corners[ids[0]]
  for k in 0..<ids.len:
    let (a, b) = (ids[k], ids[(k + 1) mod ids.len])
    let along = unit(m.corners[b].p - m.corners[a].p)
    let far = size(cross(along, middle - m.corners[a].p))
    let tip = m.add(Corner(p: middle, n: first.n, climb: first.climb, h: first.h, seam: far))
    triangle m, tip, a, b

proc cutGlass*(m: var Mesh; gem: Gem; cut: Cut; on = Here; bone = 0) =
  ## Every side shines by itself.
  let all = gem.sides
  let since = mark(m)
  let before = m.look
  var chance = dice(cut.seed)
  var shine: seq[float64] = @[]
  var (grain, looks): (seq[V], seq[Ink]) = (@[], @[])
  for i in 0..<all.len:
    shine.add chance.roll() * 0.98 + 0.01
    let way = unit(all[i].way)
    grain.add cross(way, (if abs(way[1]) > 0.9: [1.0, 0.0, 0.0] else: Up))
    looks.add ink(CrestLook.ink, FirstSide + i)
  m.look = CrestLook
  stone m, all, cut.round, cut.steps, grain, looks, on = on
  m.look = GlassLook
  var faces = newSeq[seq[int]](all.len)
  for i in since.corners..<m.corners.len:
    let face = m.corners[i].look.piece - FirstSide
    if face >= 0:
      faces[face].add i
      m.corners[i].look.piece = if cut.bead < 0: GlassLook.piece else: cut.bead
      m.corners[i].h = cut.glow + shine[face]
      m.corners[i].seam = 0
  if cut.bead < 0:
    var isFace = newSeq[bool](m.corners.len)
    for face in faces:
      for i in face: isFace[i] = true
    var rest: seq[int] = @[]
    for t in since.triangles..<m.triangles.len: rest.add m.triangles[t]
    m.triangles.setLen since.triangles
    for t in 0..<rest.len div 3:
      if not isFace[rest[t * 3]]: triangle m, rest[t * 3], rest[t * 3 + 1], rest[t * 3 + 2]
    for face in faces:
      if face.len > 0: m.frameSide face
  m.regrip since, grip(bone)
  m.look = before

proc miraBolt*(): Shape =
  var m = newMesh()
  cutGlass m, Gem(foot: -0.42, widest: 0.02, tip: 0.6, footWide: 0.03, wide: 0.112, high: 0.066,
    low: 0.066, edge: 0.01, flat: 0.68), Cut(round: 0.005, steps: 2, seed: 5, glow: 8),
    axes([0.0, 0.0, 0.0], [0.0, 0.0, 1.0], Up)
  m.look = CuffLook
  for z in [-0.33, -0.27]:
    band m, ovalTrack(0.056 + (z + 0.33) * 0.19, 0.034 + (z + 0.33) * 0.12), 0.013, 0.03, 32, 10,
      0.7, on = axes([0.0, 0.0, z], [0.0, 0.0, 1.0], Up)
  result = m.shape

proc miraShard*(): Shape =
  var m = newMesh()
  cutGlass m, Gem(foot: -0.6, widest: -0.02, tip: 0.8, footWide: 0.075, wide: 0.215, high: 0.115,
    low: 0.115, edge: 0.016, flat: 0.62), Cut(round: 0.008, steps: 2, seed: 17, glow: 8),
    axes([0.0, 0.0, 0.0], [0.0, 0.0, 1.0], Up)
  m.look = CuffLook
  for z in [-0.5, -0.43, -0.36]:
    band m, ovalTrack(0.108 + (z + 0.5) * 0.24, 0.05 + (z + 0.5) * 0.22), 0.016, 0.034, 40, 12,
      0.7, on = axes([0.0, 0.0, z], [0.0, 0.0, 1.0], Up)
  result = m.shape
