## Bodies from solid pieces that melt together: the skin becomes a mesh, and every
## corner of it learns which bones hold it, how far the next seam is and how hollow
## it is there. Meshes made otherwise go with it.

import std/math
import kit/geometry
import ../../gfx/shapes
import ../../rig/[bones, figure]
import meshes, solids, vectors

export Shape, Skeleton, bones, meshes, solids, vectors

type
  Stuck = object
    ## A finished mesh that belongs to a part.
    mesh: Mesh
    bone: int
    on: int                    ## the part whose pieces hold it, or -1
    isGripped: bool            ## it knows its bones already

  Part = object
    look: Ink
    lines, u, v: Field
    isHatched: bool            ## it says itself what the lines follow
    solid: Solid
    pen, res: float64          ## below 0: as usual
    hidden: bool               ## leaves out what is inside other parts
    stuck: seq[Stuck]

  Clay* = object
    skeleton: Skeleton
    index: array[Bone, int]
    parts: seq[Part]
    res, k, joint: float64
    groups: seq[int]           ## which bones move together, apart from the rest
    groupCount: int
    frame, inner: Frame
    isFramed: bool

  Box = object
    low, high: V

  Shell = object
    ## A mesh as a distance.
    p, n: seq[V]
    bone: int
    low, high: V
    corner: V
    nx, ny, nz: int
    near: seq[int32]           ## some close vertex of each cell
    first, next: seq[int32]    ## lists of the vertices in each cell
    kind: seq[uint8]
    side: float64              ## of an ordinary triangle

  Hold = object
    bone: int
    weight: float64

  Depth = object
    part: int
    away: float64

const
  ArmLoose* = {UpperL..ThumbL, UpperR..ThumbR}
  Fine* = 0.0285               ## the size of the squares that most bodies' skins have
  Cell = 0.045
  Chunk = 6                    ## so many squares each way are left out at once
  Margin = 0.32
  Inside = 0'u8
  Skin = 1'u8
  Outside = 2'u8

proc initClay*(skeleton: Skeleton; res: float64; k = 0.08; joint = 0.06;
    loose: seq[set[Bone]] = @[ArmLoose]): Clay =
  ## `res` is the size of the skin's squares, `k` how softly pieces melt, `joint`
  ## how softly bones share the skin. Bones in the same set of `loose` don't cast
  ## seams or hollows on the others.
  result = Clay(skeleton: skeleton, parts: @[], res: res, k: k, joint: joint, groups: @[],
    groupCount: loose.len + 1, frame: Here, inner: Here)
  for i in 0..<skeleton.order.len:
    let bone = skeleton.order[i]
    result.index[bone] = i
    var group = 0
    for g in countdown(loose.len - 1, 0):
      if bone in loose[g]: group = g + 1
    result.groups.add group

proc initClay*(figure: FigureShape; res: float64; k = 0.08; joint = 0.06;
    loose: seq[set[Bone]] = @[ArmLoose]): Clay =
  initClay(bodyOf(figure, 1).skeleton, res, k, joint, loose)

proc initClay*(res: float64; k = 0.08; joint = 0.06): Clay =
  ## For a thing without bones: all of it is on `Hips`.
  let s = Skeleton(order: @[Hips], has: {Hips})
  result = initClay(s, res, k, joint, @[])

func at*(c: Clay; bone: Bone): int = c.index[bone]

func where*(c: Clay; bone: Bone): V =
  let p = c.skeleton.rest[bone]
  result = [float64(p.x), float64(p.y), float64(p.z)]

func hang*(c: Clay; bone, next: Bone): Frame =
  ## At the bone, with y away from the next one, z ahead and x outwards.
  let at = c.where(bone)
  let y = unit(at - c.where(next))
  let z = unit([0.0, 0.0, 1.0] - y * y[2])
  result = Frame(x: cross(y, z) * (if at[0] < -1e-6: -1.0 else: 1.0), y: y, z: z, at: at)

proc enter*(c: var Clay; f: Frame) =
  c.frame = if c.isFramed: c.frame * f else: f
  c.inner = inverse(c.frame)
  c.isFramed = true

template framed*(c: var Clay; f: Frame; body: untyped) =
  ## What `body` makes is in this frame.
  let before = c
  c.enter f
  body
  c.leave before

proc leave*(c: var Clay; before: Clay) =
  c.frame = before.frame
  c.inner = before.inner
  c.isFramed = before.isFramed

proc height(p: V; k: Kept): float64 = p[1]

proc part*(c: var Clay; look: Ink; lines = noField(); relief = noField(); u = noField();
    v = noField(); pen = -1.0; res = -1.0; hidden = true) =
  ## Begins a part. What follows belongs to it. `lines` is what the hatching follows;
  ## without it, the height. `hidden = false` keeps what other parts cover.
  c.parts.add Part(look: look, isHatched: lines.isSet,
    lines: (if lines.isSet: lines.within(c.inner) else: field(height)), u: u.within(c.inner),
    v: v.within(c.inner), solid: Solid(pieces: @[], relief: relief.within(c.inner)), pen: pen,
    res: res, hidden: hidden, stuck: @[])

func last*(c: Clay): int = c.parts.len - 1

func skin*(c: Clay): Solid = c.parts[c.parts.len - 1].solid
  ## The last part as it is now.

proc add*(c: var Clay; bone: Bone; piece: Piece; k = -1.0; melt = Joins) =
  var e = piece
  e.bone = c.at(bone)
  e.k = max(1e-4, if k < 0: c.k else: k)
  e.melt = melt
  if c.isFramed: e.place c.frame, c.inner
  c.parts[c.parts.len - 1].solid.pieces.add e

proc add(c: var Clay; bone: Bone; piece: Piece; k: float64; melt: Melt; rot: V) =
  var e = piece
  e.turn rot
  c.add bone, e, k, melt

proc ball*(c: var Clay; bone: Bone; at: V; r: float64; k = -1.0; melt = Joins) =
  c.add bone, ballPiece(at, r), k, melt

proc egg*(c: var Clay; bone: Bone; at, half: V; k = -1.0; melt = Joins; rot: V = [0.0, 0.0, 0.0]) =
  c.add bone, eggPiece(at, half), k, melt, rot

proc limb*(c: var Clay; bone: Bone; a, b: V; r0: float64; r1 = -1.0; k = -1.0; melt = Joins) =
  ## `r0` thick at `a` and `r1` at `b`; without `r1` the same all along.
  c.add bone, limbPiece(a, b, r0, (if r1 < 0: r0 else: r1)), k, melt

proc slab*(c: var Clay; bone: Bone; at, half: V; round: float64; k = -1.0; melt = Joins;
    rot: V = [0.0, 0.0, 0.0]) =
  c.add bone, blockPiece(at, half, round), k, melt, rot

proc ring*(c: var Clay; bone: Bone; at: V; r, thick: float64; tall = 1.0; oval = 1.0; k = -1.0;
    melt = Joins; rot: V = [0.0, 0.0, 0.0]) =
  c.add bone, ringPiece(at, r, thick, tall, oval), k, melt, rot

proc can*(c: var Clay; bone: Bone; at: V; half, bottom, top, round: float64; oval = 1.0; k = -1.0;
    melt = Joins; rot: V = [0.0, 0.0, 0.0]) =
  c.add bone, canPiece(at, half, bottom, top, round, oval), k, melt, rot

proc stick(c: var Clay; mesh: Mesh; bone, on: int; isGripped: bool) =
  var own = newMesh()
  if c.isFramed: own.append mesh, c.frame
  else: own = mesh
  c.parts[c.parts.len - 1].stuck.add Stuck(mesh: own, bone: bone, on: on, isGripped: isGripped)

proc exact*(c: var Clay; bone: Bone; mesh: Mesh; on = -1) =
  ## A mesh as it is, on one bone, or held by the bones of the part `on`.
  c.stick mesh, c.at(bone), on, false

proc exact*(c: var Clay; mesh: Mesh) =
  ## A mesh that knows its bones, seams and hollows itself.
  c.stick mesh, 0, -1, true

template fit*(c: var Clay; bone: Bone; body: untyped) =
  ## The mesh `m`, which `body` fills, on one bone.
  block:
    var m {.inject.} = newMesh()
    body
    c.exact bone, m

template fit*(c: var Clay; bone: Bone; on: int; body: untyped) =
  ## Held by the bones of the part `on`.
  block:
    var m {.inject.} = newMesh()
    body
    c.exact bone, m, on

# -----------------------------------------------------------------------------
# Meshes as distances

func cellOf(s: Shell; p: V): int =
  int(floor((p[0] - s.corner[0]) / Cell)) + s.nx * (int(floor((p[1] - s.corner[1]) / Cell)) +
    s.ny * int(floor((p[2] - s.corner[2]) / Cell)))

func squared(a, b: V): float64 =
  let d = a - b
  dot(d, d)

proc shellOf(m: Mesh; bone: int): Shell =
  result = Shell(p: @[], n: @[], bone: bone, low: [1e9, 1e9, 1e9], high: [-1e9, -1e9, -1e9],
    near: @[], first: @[], next: @[], kind: @[])
  for c in m.corners:
    result.p.add c.p
    result.n.add c.n
    for k in 0..<3:
      result.low[k] = min(result.low[k], c.p[k])
      result.high[k] = max(result.high[k], c.p[k])
  let faces = m.triangles.len div 3
  for t in 0..<faces:
    result.side += size(result.p[m.triangles[t * 3]] - result.p[m.triangles[t * 3 + 1]])
  result.side = result.side / float64(max(1, faces))
  result.corner = result.low - [Margin, Margin, Margin]
  result.nx = many((result.high[0] - result.corner[0] + Margin) / Cell) + 1
  result.ny = many((result.high[1] - result.corner[1] + Margin) / Cell) + 1
  result.nz = many((result.high[2] - result.corner[2] + Margin) / Cell) + 1
  let (nx, ny, nz) = (result.nx, result.ny, result.nz)
  let layer = nx * ny
  for i in 0..<layer * nz:
    result.near.add -1'i32
    result.first.add -1'i32
    result.kind.add Inside
  for i in 0..<result.p.len:
    let c = cellOf(result, result.p[i])
    result.next.add result.first[c]
    result.first[c] = int32(i)
    result.near[c] = int32(i)
  # Close vertices spread from cell to cell, once forwards and once backwards.
  for way in [1, -1]:
    for c in 0..<nz:
      for b in 0..<ny:
        for a in 0..<nx:
          let (x, y, z) = if way > 0: (a, b, c) else: (nx - 1 - a, ny - 1 - b, nz - 1 - c)
          let cell = x + nx * y + layer * z
          let middle = result.corner + [(float64(x) + 0.5) * Cell, (float64(y) + 0.5) * Cell,
            (float64(z) + 0.5) * Cell]
          var best = result.near[cell]
          var least = if best < 0: 1e9 else: squared(result.p[best], middle)
          for (some, step) in [(a > 0, way), (b > 0, way * nx), (c > 0, way * layer)]:
            if some:
              let other = result.near[cell - step]
              if other >= 0 and other != best:
                let d = squared(result.p[other], middle)
                if d < least: (least, best) = (d, other)
          result.near[cell] = best
  for t in 0..<faces:
    let (a, b, c) = (result.p[m.triangles[t * 3]], result.p[m.triangles[t * 3 + 1]],
      result.p[m.triangles[t * 3 + 2]])
    let steps = max(1, many(max(size(b - a), max(size(c - a), size(c - b))) / (Cell * 0.5)))
    for i in 0..steps:
      for k in 0..steps - i:
        let (u, v) = (float64(i) / float64(steps), float64(k) / float64(steps))
        let w = 1 - u - v
        result.kind[cellOf(result, [a[0] * w + b[0] * u + c[0] * v,
          a[1] * w + b[1] * u + c[1] * v, a[2] * w + b[2] * u + c[2] * v])] = Skin
  var open = @[0]
  result.kind[0] = Outside
  while open.len > 0:
    let c = open.pop()
    for d in [c - 1, c + 1, c - nx, c + nx, c - layer, c + layer]:
      if d >= 0 and d < result.kind.len:
        if result.kind[d] == Inside:
          result.kind[d] = Outside
          open.add d

proc at(s: Shell; p: V): float64 =
  let (x, y, z) = (int(floor((p[0] - s.corner[0]) / Cell)), int(floor((p[1] - s.corner[1]) / Cell)),
    int(floor((p[2] - s.corner[2]) / Cell)))
  result = 1
  if x >= 0 and y >= 0 and z >= 0 and x < s.nx and y < s.ny and z < s.nz:
    let cell = x + s.nx * (y + s.ny * z)
    var best = s.near[cell]
    if best >= 0:
      var least = squared(s.p[best], p)
      if least < 0.006:
        for c in max(0, z - 1)..min(s.nz - 1, z + 1):
          for b in max(0, y - 1)..min(s.ny - 1, y + 1):
            for a in max(0, x - 1)..min(s.nx - 1, x + 1):
              var i = s.first[a + s.nx * (b + s.ny * c)]
              while i >= 0:
                let d = squared(s.p[i], p)
                if d < least: (least, best) = (d, i)
                i = s.next[i]
      let high = dot(p - s.p[best], s.n[best])
      let aside = sqrt(max(0, least - high * high))
      let isIn = s.kind[cell] == Inside or
        (s.kind[cell] == Skin and high < 0 and (aside < s.side or high * high > 0.5 * least))
      result = (if isIn: -1.0 else: 1.0) * size(high, max(0, aside - s.side))

# -----------------------------------------------------------------------------
# Building

type
  Cast = object
    ## What the parts look like to each other.
    clay: Clay
    parts: seq[int]            ## the ones that hold something
    shells: seq[seq[Shell]]
    boxes: seq[Box]            ## of the pieces
    all: seq[Box]              ## and with the meshes
    picks: seq[seq[seq[int]]]  ## for each group and part its pieces
    isThere: seq[seq[bool]]

proc grow(b: var Box; low, high: V; by: float64) =
  for k in 0..<3:
    b.low[k] = min(b.low[k], low[k] - by)
    b.high[k] = max(b.high[k], high[k] + by)

proc castOf(c: Clay): Cast =
  result = Cast(clay: c, parts: @[], shells: @[], boxes: @[], all: @[], picks: @[], isThere: @[])
  for i in 0..<c.parts.len:
    if c.parts[i].solid.pieces.len > 0 or c.parts[i].stuck.len > 0: result.parts.add i
  for i in result.parts:
    var shells: seq[Shell] = @[]
    for s in c.parts[i].stuck:
      if not s.isGripped: shells.add shellOf(s.mesh, s.bone)
    var box = Box(low: [1e9, 1e9, 1e9], high: [-1e9, -1e9, -1e9])
    for e in c.parts[i].solid.pieces:
      if e.melt == Joins: box.grow e.low, e.high, e.k * 0.3
    result.boxes.add box
    for s in shells: box.grow s.low, s.high, 0
    result.all.add box
    result.shells.add shells
  for g in 0..<c.groupCount:
    var picks: seq[seq[int]] = @[]
    var there: seq[bool] = @[]
    for n in 0..<result.parts.len:
      var own: seq[int] = @[]
      var joins = false
      let i = result.parts[n]
      for k in 0..<c.parts[i].solid.pieces.len:
        template e: untyped = c.parts[i].solid.pieces[k]
        if e.melt != Joins or c.groups[e.bone] == g:
          own.add k
          joins = joins or e.melt == Joins
      if not joins: own = @[]
      var some = joins
      for s in result.shells[n]: some = some or c.groups[s.bone] == g
      picks.add own
      there.add some
    result.picks.add picks
    result.isThere.add there

proc away(c: Cast; group, part: int; p: V): float64 =
  result = 1e3
  if c.picks[group][part].len > 0:
    result = c.clay.parts[c.parts[part]].solid.at(p, c.picks[group][part])
  for i in 0..<c.shells[part].len:
    if c.clay.groups[c.shells[part][i].bone] == group: result = min(result, c.shells[part][i].at(p))

func isFar(c: Cast; part: int; p: V; by: float64): bool =
  result = false
  for k in 0..<3:
    if p[k] < c.all[part].low[k] - by or p[k] > c.all[part].high[k] + by: result = true

proc holds(c: Clay; s: Solid; p: V): seq[Hold] =
  ## Which bones hold this place, the firmest first.
  var away = newSeq[float64](c.groups.len)
  for d in mitems(away): d = 1e3
  for e in s.pieces:
    if e.melt == Joins: away[e.bone] = min(away[e.bone], e.at(p))
  var least = 1e3
  for d in away: least = min(least, d)
  result = @[]
  for bone in 0..<away.len:
    if away[bone] < 900:
      let w = exp(-(away[bone] - least) / c.joint)
      if w > 0.03:
        var i = result.len
        result.add Hold(bone: bone, weight: w)
        while i > 0 and result[i - 1].weight < w:
          result[i] = result[i - 1]
          dec i
        result[i] = Hold(bone: bone, weight: w)
  if result.len > 4: result.setLen 4
  var sum = 0.0
  for h in result: sum += h.weight
  if sum == 0: sum = 1
  for h in mitems(result): h.weight = h.weight / sum

proc closeness(c: Cast; own: int; holds: seq[Hold]; p, n: V;
    covers: var seq[Depth]): (float64, float64) =
  ## How far the next part is, and how open it is there.
  var (seam, hollow) = (9.0, 0.0)
  for g in 0..<c.clay.groupCount:
    var much = 0.0
    for h in holds:
      if c.clay.groups[h.bone] == g: much += h.weight
    if much >= 0.02:
      let more = (1 - much) * 0.3
      let isFirst = c.clay.groups[holds[0].bone] == g
      for i in 0..<c.parts.len:
        if i != own and c.isThere[g][i]:
          if not c.isFar(i, p, 0.3):
            let d = c.away(g, i, p)
            if isFirst and d < -0.012: covers.add Depth(part: i, away: d)
            seam = min(seam, d + more)
      var shade = 0.0
      for (far, weight) in [(0.05, 0.45), (0.13, 0.35), (0.28, 0.25)]:
        let q = p + n * far
        var least = 1e3
        for i in 0..<c.parts.len:
          if c.isThere[g][i]:
            if not c.isFar(i, q, far): least = min(least, c.away(g, i, q))
        shade += weight * within(far - least, 0, far * 1.4) / far
      hollow += much * within(shade)
  result = (seam, 1 - within(hollow))

proc boneAt(c: Cast; part: int; p: V): int =
  ## The bone of what is nearest in the part.
  result = -1
  var least = 1e3
  for e in c.clay.parts[c.parts[part]].solid.pieces:
    if e.melt == Joins:
      let d = e.at(p)
      if d < least: (least, result) = (d, e.bone)
  for s in c.shells[part]:
    let d = s.at(p)
    if d < least: (least, result) = (d, s.bone)

func gripOf(holds: seq[Hold]): Grip =
  result = Grip(bones: [0, 0, 0, 0], weights: [0.0, 0, 0, 0])
  for i in 0..<min(4, holds.len):
    result.bones[i] = holds[i].bone
    result.weights[i] = holds[i].weight

proc skinned(m: var Mesh; c: Cast; own: int) =
  ## The part's pieces as one skin.
  let part = c.clay.parts[c.parts[own]]
  let solid = part.solid
  let res = if part.res < 0: c.clay.res else: part.res
  let count = solid.pieces.len
  var every: seq[int] = @[]
  for i in 0..<count: every.add i
  let low = c.boxes[own].low - [res * 1.5, res * 1.5, res * 1.5]
  let high = c.boxes[own].high
  let nx = many((high[0] - low[0]) / res) + 3
  let ny = many((high[1] - low[1]) / res) + 3
  let nz = many((high[2] - low[2]) / res) + 3
  let layer = nx * ny
  var grid = newSeq[float32](layer * nz)
  let reach = float64(Chunk) * res * 0.5 * 1.7321 * 1.3 + 0.015
  proc near(s: Solid; p: V; reach, soft: float64): seq[int] =
    result = @[]
    for i in 0..<s.pieces.len:
      if s.pieces[i].melt != Joins or s.pieces[i].at(p) < reach + s.pieces[i].k * soft: result.add i
  for z0 in countup(0, nz - 1, Chunk):
    for y0 in countup(0, ny - 1, Chunk):
      for x0 in countup(0, nx - 1, Chunk):
        let middle = low + [(float64(x0) + 2.5) * res, (float64(y0) + 2.5) * res,
          (float64(z0) + 2.5) * res]
        let far = solid.at(middle)
        let empty = abs(far) > reach
        var picks: seq[int] = @[]
        if not empty: picks = near(solid, middle, reach * 2, 1)
        for z in z0..<min(nz, z0 + Chunk):
          for y in y0..<min(ny, y0 + Chunk):
            for x in x0..<min(nx, x0 + Chunk):
              grid[x + nx * y + layer * z] = float32(if empty: far
                else: solid.at(low + [float64(x) * res, float64(y) * res, float64(z) * res], picks))
  # One corner in every cell that the skin goes through.
  var ids = newSeq[int32](layer * nz)
  for i in mitems(ids): i = -1
  var places: seq[V] = @[]
  let around = [0, 1, nx, nx + 1, layer, layer + 1, layer + nx, layer + nx + 1]
  for z in 0..<nz - 1:
    for y in 0..<ny - 1:
      for x in 0..<nx - 1:
        let cell = x + nx * y + layer * z
        var inside = 0
        for a in around:
          if grid[cell + a] < 0: inc inside
        if inside > 0 and inside < 8:
          var sum: V = [0.0, 0.0, 0.0]
          var cuts = 0
          for a in 0..<8:
            for k in 0..<3:
              if (a and (1 shl k)) == 0:
                let u = float64(grid[cell + around[a]])
                let v = float64(grid[cell + around[a or (1 shl k)]])
                if (u < 0) != (v < 0):
                  let t = u / (u - v)
                  sum[0] = sum[0] + (float64(a and 1) + (if k == 0: t else: 0.0))
                  sum[1] = sum[1] + (float64((a shr 1) and 1) + (if k == 1: t else: 0.0))
                  sum[2] = sum[2] + (float64(a shr 2) + (if k == 2: t else: 0.0))
                  inc cuts
          ids[cell] = int32(places.len)
          places.add [low[0] + (float64(x) + sum[0] / float64(cuts)) * res,
            low[1] + (float64(y) + sum[1] / float64(cuts)) * res,
            low[2] + (float64(z) + sum[2] / float64(cuts)) * res]
  let first = m.corners.len
  let d = res * 0.3
  var covered = newSeq[float64](places.len)
  for i in 0..<places.len:
    var p = places[i]
    var picks = near(solid, p, res * 3 + 0.02, 1.2)
    if picks.len == 0: picks = every
    var n: V = [0.0, 1.0, 0.0]
    for turn in 0..<3:
      let away = solid.at(p, picks)
      var slope = default(V)
      for k in 0..<3:
        var (a, b) = (p, p)
        a[k] = p[k] + d
        b[k] = p[k] - d
        slope[k] = solid.at(a, picks) - solid.at(b, picks)
      n = unit(slope)
      if turn < 2: p = p - n * within(away, -res * 0.6, res * 0.6)
    let holds = c.clay.holds(solid, p)
    let bone = if holds.len > 0: holds[0].bone else: 0
    var covers: seq[Depth] = @[]
    let (seam, open) = c.closeness(own, holds, p, n, covers)
    var corner = Corner(p: p, n: n, seam: seam, open: open,
      pen: (if part.pen < 0: 0.5 else: part.pen), grip: gripOf(holds))
    corner.h = part.lines.at(p)
    corner.climb = part.lines.slope(p, 0.01)
    if part.u.isSet: corner.u = part.u.at(p)
    if part.v.isSet: corner.v = part.v.at(p)
    m.add corner
    covered[i] = 9
    if holds.len == 0 or holds[0].weight > 0.93:
      for cover in covers:
        if cover.away < covered[i]:
          if c.boneAt(cover.part, p) == bone: covered[i] = cover.away
  proc face(m: var Mesh; places: seq[V]; covered: seq[float64]; hidden: bool; first: int;
      a, b, c, d: int32; flip: bool) =
    if a >= 0 and b >= 0 and c >= 0 and d >= 0:
      let halves = if squared(places[a], places[c]) < squared(places[b], places[d]):
        [a, b, c, a, c, d] else: [a, b, d, b, c, d]
      for t in 0..<2:
        let (x, y, z) = (int(halves[t * 3]), int(halves[t * 3 + 1]), int(halves[t * 3 + 2]))
        if not hidden or covered[x] > -0.012 or covered[y] > -0.012 or covered[z] > -0.012:
          if flip: triangle m, first + x, first + z, first + y
          else: triangle m, first + x, first + y, first + z
  for z in 1..<nz - 1:
    for y in 1..<ny - 1:
      for x in 1..<nx - 1:
        let cell = x + nx * y + layer * z
        let inside = grid[cell] < 0
        if inside != (grid[cell + 1] < 0):
          m.face places, covered, part.hidden, first, ids[cell - nx - layer], ids[cell - layer],
            ids[cell], ids[cell - nx], not inside
        if inside != (grid[cell + nx] < 0):
          m.face places, covered, part.hidden, first, ids[cell - 1 - layer], ids[cell - 1],
            ids[cell], ids[cell - layer], not inside
        if inside != (grid[cell + layer] < 0):
          m.face places, covered, part.hidden, first, ids[cell - 1 - nx], ids[cell - nx], ids[cell],
            ids[cell - 1], not inside

proc built*(clay: Clay): Mesh =
  ## All parts as one mesh.
  let c = castOf(clay)
  result = newMesh()
  for own in 0..<c.parts.len:
    let part = clay.parts[c.parts[own]]
    result.look = part.look
    for s in part.stuck:
      let first = result.corners.len
      for source in s.mesh.corners:
        var corner = source
        if part.pen >= 0: corner.pen = part.pen
        if not s.isGripped:
          let holds = if s.on >= 0: clay.holds(clay.parts[s.on].solid, source.p)
            else: @[Hold(bone: s.bone, weight: 1)]
          var covers: seq[Depth] = @[]
          (corner.seam, corner.open) = c.closeness(own, holds, source.p, source.n, covers)
          corner.grip = gripOf(holds)
          if part.isHatched:
            corner.h = part.lines.at(source.p)
            corner.climb = part.lines.slope(source.p, 0.004)
        elif source.look.piece != 0: result.look.piece = source.look.piece
        result.add corner
      for i in s.mesh.triangles: result.triangles.add first + i
    if part.solid.pieces.len > 0: result.skinned c, own

proc bonesOf*(clay: Clay): seq[ShapeBone] =
  result = @[]
  for i in 0..<clay.skeleton.order.len:
    let bone = clay.skeleton.order[i]
    var name = $bone
    name[0] = char(ord(name[0]) + 32)
    let parent = clay.skeleton.parent[bone]
    result.add ShapeBone(name: name, parent: (if parent == bone: -1 else: clay.index[parent]),
      at: clay.skeleton.rest[bone])

proc shape*(clay: Clay): Shape = shape(clay.built(), clay.bonesOf)
