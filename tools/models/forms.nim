## Things made of sheets: balls, turned pieces, bands, tubes, plates, straps,
## ropes, stones, cloth and locks of hair.

import std/tables
import meshes, outlines, solids, vectors

type
  Track* = concept
    ## A closed line on the floor, once round from 0 to 1: a spot, and the
    ## direction outwards.
    proc at(t: Self; turn: float64): (Spot, Spot)

  OvalTrack* = object
    a, b: float64

  BoxTrack* = object
    wide, deep, round: float64

  Surface* = concept
    ## Places for `u` and `v` from 0 to 1.
    proc spot(s: Self; u, v: float64): V

  Skinned* = concept
    ## Something solid: how far a place is from its skin, below 0 inside.
    proc at(s: Self; p: V): float64

  EndKind* {.pure.} = enum
    Round, Flat, Open

  Ends* = object
    ## How a tube ends.
    kind*: EndKind
    bevel*: float64            ## of a flat one

  Bend* = object
    ## How a plate is bent: for each height how far it is pushed ahead and how
    ## steep it is there.
    isBent: bool
    formula: proc (y: float64): Spot

  Side* = object
    ## A flat side of a stone: where it looks and how far it is from the middle.
    way*: V
    away*: float64

const
  RoundEnds* = Ends(kind: Round)
  OpenEnds* = Ends(kind: Open)
  NoInk* = Ink(ink: -1, piece: -1)

func flatEnds*(bevel: float64): Ends = Ends(kind: Flat, bevel: bevel)

proc unbent(y: float64): Spot = [0.0, 0.0]

proc straight*(): Bend = Bend(isBent: false, formula: unbent)

proc bent*(formula: proc (y: float64): Spot): Bend = Bend(isBent: true, formula: formula)

func ovalTrack*(a, b: float64): OvalTrack = OvalTrack(a: a, b: b)
func ovalTrack*(a: float64): OvalTrack = OvalTrack(a: a, b: a)

proc at*(t: OvalTrack; turn: float64): (Spot, Spot) =
  let (s, c) = (sin(turn * Tau), cos(turn * Tau))
  let (x, y) = (s / t.a, c / t.b)
  let long = size(x, y)
  result = ([t.a * s, t.b * c], [x / long, y / long])

func boxTrack*(wide, deep, round: float64): BoxTrack =
  BoxTrack(wide: wide, deep: deep, round: round)

proc at*(t: BoxTrack; turn: float64): (Spot, Spot) =
  let r = t.round
  let (a, b) = (t.wide - r, t.deep - r)
  let arc = PI / 2 * r
  var left = turn - floor(turn)
  left = left * (4 * (a + b) + 4 * arc)
  result = ([a + r, b], [1.0, 0.0])
  let sides = [[a, b, 0.0, -1.0], [a, -b, -1.0, 0.0], [-a, -b, 0.0, 1.0], [-a, b, 1.0, 0.0]]
  for i in 0..<4:
    let long = if i mod 2 == 0: 2 * b else: 2 * a
    let side = sides[i]
    let start = float64(i) * PI / 2
    if left < long:
      let (x, y) = (cos(start), -sin(start))
      return ([side[0] + x * r + side[2] * left, side[1] + y * r + side[3] * left], [x, y])
    left -= long
    if left < arc:
      let at = start + left / r
      let x = if i == 0 or i == 3: a else: -a
      let y = if i < 2: -b else: b
      return ([x + cos(at) * r, y - sin(at) * r], [cos(at), -sin(at)])
    left -= arc

func shaded(y, floor: float64): float64 = mix(0.35, 1, smooth(0, 0.3, y - floor))
  ## Darker near the floor it stands on.

func share(i, n: int): float64 = float64(i) / float64(n)

# -----------------------------------------------------------------------------
# Round things

proc ball*(m: var Mesh; at, size: V; n = 40; axis = Up; on = Here) =
  let down = max(6, nearest(float64(n) * 0.6))
  let way = unit(axis)
  m.placed on:
    let first = m.corners.len
    for r in 0..<down:
      for i in 0..n:
        let turn = share(i, n) * Tau
        let up = share(r, down - 1) * PI
        let d: V = [sin(up) * sin(turn), -cos(up), sin(up) * cos(turn)]
        let p: V = [d[0] * size[0], d[1] * size[1], d[2] * size[2]]
        m.add Corner(p: at + p, n: unit([d[0] / size[0], d[1] / size[1], d[2] / size[2]]),
          h: dot(p, way), climb: way, u: turn, v: up)
    m.join first, n + 1, down

proc ball*(m: var Mesh; at: V; r: float64; n = 40; axis = Up; on = Here) =
  ball m, at, [r, r, r], n, axis, on

proc turnedRim(m: var Mesh; rim: Rim; most, least: float64; n: int; up: bool; floor: float64) =
  let first = m.corners.len
  for point in rim:
    for i in 0..n:
      let turn = share(i, n) * Tau
      let (s, c) = (sin(turn), cos(turn))
      let (r, y) = (point.p[0], point.p[1])
      let (a, b) = (point.n[0], point.n[1])
      m.add Corner(p: [r * s, y, r * c], n: [a * s, b, a * c],
        h: (if up: turn * least else: point.s),
        climb: (if up: [c, 0.0, -s] * min(1, least / max(r, 1e-6)) else: [-b * s, a, -b * c]),
        u: turn, v: point.s, open: shaded(y, floor))
  m.join first, n + 1, rim.len

proc lathe*(m: var Mesh; profile: seq[Spot]; n = 48; round = -1.0; fine = 1.0; up = false;
    floor = -Inf; on = Here) =
  ## Turned round y. A profile is pairs of radius and height, from below. It is a
  ## smooth curve, or with `round` straight with corners that round.
  ## `up`: the hatching goes round instead of up.
  let rim = if round < 0: curved(profile, within(float64(n) / 6, 3, 9) * fine)
    else: rounded(profile, round, true, 0.45 / fine)
  var most = -Inf
  for p in profile: most = max(most, p[0])
  var least = Inf
  for p in profile:
    if p[0] > most * 0.25: least = min(least, p[0])
  m.placed on: m.turnedRim rim, most, least, n, up, floor

proc band*[T: Track](m: var Mesh; track: T; a, b: float64; nu: int; nv = 12; e = 1.0;
    start = 0.0; stop = 1.0; on = Here) =
  ## A ring along the track, `a` thick outwards and `b` up; `e` below 1 makes it
  ## square. From `start` to `stop` only, if it isn't closed.
  func power(x, e: float64): float64 = signOf(x) * pow(abs(x), e)
  let closed = stop - start > 0.999
  let down = if closed: nu + 1 else: nu
  m.placed on:
    let first = m.corners.len
    var far = 0.0
    var last: Spot = [0.0, 0.0]
    for r in 0..<down:
      let along = start + (stop - start) * (if closed: share(r, nu) else: share(r, nu - 1))
      let (f, p) = track.at(along - floor(along))
      if r > 0: far += size(f[0] - last[0], f[1] - last[1])
      last = f
      let k = if not closed and (r == 0 or r == nu - 1): 0.02 else: 1.0
      for i in 0..nv:
        let turn = share(i, nv) * Tau
        let (c, s) = (cos(turn), sin(turn))
        let (x, y) = (a * power(c, e), b * power(s, e))
        let (nx, ny) = (power(c, 2 - e) / a, power(s, 2 - e) / b)
        let long0 = size(nx, ny)
        let long = if long0 == 0: 1.0 else: long0
        m.add Corner(p: [f[0] + p[0] * x * k, y * k, f[1] + p[1] * x * k],
          n: [p[0] * nx / long, ny / long, p[1] * nx / long], h: far,
          climb: [p[1], 0.0, -p[0]], u: far, v: y)
    m.join first, nv + 1, down, flip = true

# -----------------------------------------------------------------------------
# Tubes

func ovalRim*(a: float64; b = -1.0; n = 16): Rim =
  let high = if b < 0: a else: b
  result = @[]
  for i in 0..<n:
    let turn = share(i, n) * Tau
    let (c, s) = (cos(turn), sin(turn))
    let long = size(c / a, s / high)
    result.add RimPoint(p: [a * c, high * s], n: [c / a / long, s / high / long],
      s: turn * sqrt((a * a + high * high) / 2))

func boxRim*(a, b, round: float64; step = 0.8): Rim = rounded(box(a, b)[0], round, false, step)

func boxRim*(a, b: float64): Rim = boxRim(a, b, min(a, b) * 0.4)

func reach(rim: Rim): float64 =
  result = 0
  for p in rim: result = max(result, size(p.p[0], p.p[1]))

proc fill*(m: var Mesh; outline: Loop; ids: seq[int]; holes: seq[(Loop, seq[int])] = @[];
    flip = false) =
  ## Triangles between corners that lie flat, without holes.
  func distinct0(l: Loop; ids: seq[int]): (Loop, seq[int]) =
    result = (@[], @[])
    for i in 0..<l.len:
      let q = l[(i + 1) mod l.len]
      if size(l[i][0] - q[0], l[i][1] - q[1]) > 1e-7:
        result[0].add l[i]
        result[1].add ids[i]
  var (rim, all) = distinct0(outline, ids)
  var inner: seq[Loop] = @[]
  for (l, own) in holes:
    let (spots, more) = distinct0(l, own)
    inner.add spots
    for i in more: all.add i
  let t = triangulated(rim, inner)
  for i in 0..<t.len div 3:
    let (a, b, c) = (all[t[i * 3]], all[t[i * 3 + 1]], all[t[i * 3 + 2]])
    if flip: triangle m, a, c, b
    else: triangle m, a, b, c

type
  Station = object
    ## One ring of a tube.
    c, x, y, t, cut: V         ## its middle and axes; the plane it is cut at
    isCut: bool
    k, s, lean, inwards: float64

proc sweep*(m: var Mesh; rim: Rim; path: seq[V]; sizes = level(1); closed = false;
    ends = RoundEnds; along = false; up: V = [0.0, 0.0, 0.0]; twist = 0.0; on = Here) =
  ## The rim along the path, `sizes` times as big. `along`: the hatching goes
  ## round instead of along. `up` keeps the rim upright.
  let (n, count) = (path.len, rim.len)
  let top = max(1, n - 1)
  let hasUp = up != [0.0, 0.0, 0.0]
  let round = rim[count - 1].s + size(rim[0].p[0] - rim[count - 1].p[0],
    rim[0].p[1] - rim[count - 1].p[1])
  var least = Inf
  for i in 0..<n: least = min(least, sizes.at(share(i, top)))
  least = max(0.25, least)
  var (ways, sides): (seq[V], seq[V]) = (@[], @[])
  var far = @[0.0]
  for i in 0..<n:
    ways.add unit(if closed: path[(i + 1) mod n] - path[(i + n - 1) mod n]
      else: path[min(n - 1, i + 1)] - path[max(0, i - 1)])
  for i in 0..<n:
    let t = ways[i]
    let guide = if hasUp: up elif abs(t[1]) > 0.9: [0.0, 0.0, 1.0] else: Up
    sides.add(if hasUp or i == 0: unit(cross(t, guide)) else: unit(square(sides[i - 1], t)))
    if i > 0: far.add far[i - 1] + size(path[i] - path[i - 1])
  var stations: seq[Station] = @[]
  for i in 0..<n:
    let at = share(i, top)
    let turn = twist * at * PI / 180
    let (d, side) = (sides[i], cross(sides[i], ways[i]))
    let tiny = 0.001
    let whole = if far[n - 1] == 0: 1.0 else: far[n - 1]
    let lean = -(sizes.at(min(1, at + tiny)) - sizes.at(max(0, at - tiny))) /
      ((min(1, at + tiny) - max(0, at - tiny)) * whole)
    let one = Station(c: path[i], x: d * cos(turn) + side * sin(turn),
      y: side * cos(turn) - d * sin(turn), t: ways[i], k: sizes.at(at), s: far[i], lean: lean)
    var corner = false
    if closed or (i > 0 and i < n - 1):
      let before = path[i] - path[(i + n - 1) mod n]
      let after = path[(i + 1) mod n] - path[i]
      let (a, b) = (unit(before), unit(after))
      if dot(a, b) <= 0.94:
        corner = true
        let back = min(0.014, min(size(before) * 0.2, size(after) * 0.2))
        func turnedTo(v, t, n: V): V = v - (t + n) * (dot(v, n) / (1 + dot(t, n)))
        for (way, step) in [(a, -back), (b, back)]:
          var s = one
          s.c = path[i] + way * step
          s.x = turnedTo(one.x, ways[i], way)
          s.y = turnedTo(one.y, ways[i], way)
          s.t = way
          s.cut = ways[i]
          s.isCut = true
          stations.add s
    if not corner: stations.add one
  let last = stations.len - 1
  let bevel = if ends.kind == Flat: ends.bevel else: 0.0
  if closed:
    var s = stations[0]
    s.s = far[n - 1] + size(path[0] - path[n - 1])
    stations.add s
  elif ends.kind != Open:
    let wide = reach(rim)
    proc cap(one: Station; way, wide, bevel: float64): seq[Station] =
      result = @[]
      let steps = if bevel != 0: 2 else: 5
      for i in 0..<steps:
        let turn = share(i + 1, steps) * PI * 0.5
        let r = if bevel != 0: bevel else: wide * one.k
        var s = one
        s.c = one.c + one.t * (way * (r * sin(turn) - bevel))
        s.k = if bevel != 0: one.k else: one.k * max(cos(turn), 0.004)
        s.lean = way * tan(min(turn, 1.569)) / wide
        s.inwards = bevel * (1 - cos(turn))
        s.s = one.s + way * r * sin(turn)
        result.add s
    let head = cap(stations[0], -1, wide, bevel)
    let tail = cap(stations[last], 1, wide, bevel)
    if bevel != 0:
      stations[0].c = stations[0].c + stations[0].t * bevel
      stations[last].c = stations[last].c - stations[last].t * bevel
    var all: seq[Station] = @[]
    for i in countdown(head.len - 1, 0): all.add head[i]
    for s in stations: all.add s
    for s in tail: all.add s
    stations = all
  let wide = reach(rim)
  m.placed on:
    let first = m.corners.len
    for a in stations:
      for i in 0..count:
        let n = rim[i mod count]
        let s = if i == count: round else: n.s
        let u = n.p[0] - n.n[0] * a.inwards / a.k
        let d = n.p[1] - n.n[1] * a.inwards / a.k
        let leans = a.lean * (if bevel != 0: wide else: u * n.n[0] + d * n.n[1])
        let f = a.x * n.n[0] + a.y * n.n[1] + a.t * leans
        let around = a.x * (-n.n[1]) + a.y * n.n[0]
        var g = (a.x * u + a.y * d) * a.k
        if a.isCut: g = g - a.t * (dot(g, a.cut) / dot(a.t, a.cut))
        m.add Corner(p: a.c + g, n: unit(f), h: (if along: least * s else: a.s),
          climb: (if along: around * min(1, least / a.k) else: a.t), u: a.s, v: s)
    m.join first, count + 1, stations.len, flip = true
    if not closed and bevel != 0:
      for (row, way) in [(0, -1.0), (stations.len - 1, 1.0)]:
        let a = stations[row]
        var ids: seq[int] = @[]
        var flat: Loop = @[]
        for i in 0..<count:
          flat.add rim[i].p
          ids.add m.add(Corner(p: m.corners[first + row * (count + 1) + i].p, n: a.t * way,
            h: rim[i].p[1], climb: a.y, u: rim[i].p[0], v: rim[i].p[1]))
        m.fill flat, ids, flip = way > 0

proc sweep*(m: var Mesh; outline: Loop; path: seq[V]; round = 0.015; sizes = level(1);
    closed = false; ends = RoundEnds; along = false; up: V = [0.0, 0.0, 0.0]; twist = 0.0;
    on = Here) =
  sweep m, rounded(nested(@[outline])[0].loop, round), path, sizes, closed, ends, along, up, twist,
    on

proc tube*(m: var Mesh; path: seq[V]; r: float64; n = 16; steps = 0; flat = 1.0; closed = false;
    ends = RoundEnds; round = false; up: V = [0.0, 0.0, 0.0]; twist = 0.0; on = Here) =
  ## A smooth pipe through the places. `round`: the hatching goes along.
  let line = if path.len <= 2 and not closed: path
    elif steps > 0: spline(path, steps, closed)
    else: spline(path, (path.len - 1) * 8, closed)
  sweep m, ovalRim(r, r * flat, n), line, level(1), closed, ends, not round, up, twist, on

proc tube*(m: var Mesh; path: seq[V]; r: Curve; n = 16; steps = 0; flat = 1.0; closed = false;
    ends = RoundEnds; round = false; up: V = [0.0, 0.0, 0.0]; twist = 0.0; on = Here) =
  ## As thick as `r` says for each share of the way.
  let line = if steps > 0: spline(path, steps, closed)
    elif path.len > 2 or closed: spline(path, (path.len - 1) * 8, closed)
    else: spline(path, 10)
  var most = 1e-4
  for t in [0.0, 0.25, 0.5, 0.75, 1.0]: most = max(most, r.at(t))
  sweep m, ovalRim(most, most * flat, n), line, r.shareOf(most, 1e-4), closed, ends, not round, up,
    twist, on

type
  Turn = object
    way, side, up: V

proc rope*(m: var Mesh; path: seq[V]; r: float64; strands = 3; turns = -1.0; steps = 0; n = 0;
    closed = false; bone = -1) =
  ## Twisted from strands; `turns` for each unit of length.
  var long = 0.0
  for i in 1..<path.len: long += size(path[i] - path[i - 1])
  let twist = if turns < 0: 0.16 / r else: turns
  let line = spline(path, (if steps > 0: steps else: max(8, many(long * twist * 10))), closed)
  let around = if n > 0: n else: strands * 7
  let count = line.len
  let since = mark(m)
  var far = @[0.0]
  for i in 1..<count: far.add far[i - 1] + size(line[i] - line[i - 1])
  var turnsAt: seq[Turn] = @[]
  for i in 0..<count:
    let way = unit(line[if closed: (i + 1) mod count else: min(count - 1, i + 1)] -
      line[if closed: (i + count - 1) mod count else: max(0, i - 1)])
    let guide = if i > 0: turnsAt[i - 1].side
      else: cross(way, (if abs(way[1]) > 0.9: [1.0, 0.0, 0.0] else: Up))
    let side = unit(square(guide, way))
    turnsAt.add Turn(way: way, side: side, up: cross(side, way))
  let slant = twist * Tau * r
  let steep = size(1, slant)
  for t in 0..<count:
    let a = turnsAt[t]
    let k = if t == 0 or (t == count - 1 and not closed): 0.2 else: 1.0
    for i in 0..around:
      let turn = share(i, around) * Tau
      let u = turn - far[t] * twist * Tau
      let bump = abs(sin(u * float64(strands) / 2 + PI / 2))
      let d = 1 - 0.2 * (bump * bump * bump)
      let n = a.side * cos(turn) + a.up * sin(turn)
      let on = a.up * cos(turn) + a.side * (-sin(turn))
      let v = u * float64(strands) / Tau
      m.add Corner(p: line[t] + n * (r * d * k), n: n, h: u * r / steep,
        climb: unit(on - a.way * slant), u: far[t], v: v - trunc(v),
        open: 0.55 + 0.45 * ((d - 0.8) / 0.2), grip: grip(max(0, bone)))
  m.join since.corners, around + 1, count, flip = true
  m.relax since
  m.closeSeam since.corners, around + 1, count

proc chain*(m: var Mesh; path: seq[V]; long, wide, r: float64; n = 10) =
  ## Links along the path: `long` and `wide` are half a link's, `r` its wire's.
  let line = spline(path, 200)
  var far = @[0.0]
  for i in 1..<line.len: far.add far[i - 1] + size(line[i] - line[i - 1])
  let all = far[far.len - 1]
  let links = max(1, nearest(all / (2 * (long - r))))
  func at(line: seq[V]; far: seq[float64]; s: float64): V =
    var i = 1
    while i < line.len - 1 and far[i] < s: inc i
    let span = far[i] - far[i - 1]
    mix(line[i - 1], line[i], (s - far[i - 1]) / (if span == 0: 1.0 else: span))
  var side: V = [0.0, 0.0, 1.0]
  for link in 0..<links:
    let s = (float64(link) + 0.5) / float64(links) * all
    let middle = at(line, far, s)
    let way = unit(at(line, far, min(all, s + long)) - at(line, far, max(0, s - long)))
    side = unit(square(side, way))
    let across = if link mod 2 == 1: cross(side, way) else: side
    let third = cross(across, way)
    let first = m.corners.len
    for k in 0..24:
      let turn = float64((2 * k + 1) mod 48) / 48 * Tau
      let (c, d) = (cos(turn), sin(turn))
      let (x, y) = (c * wide, d * wide + (if d > 0: long - wide else: wide - long))
      let outwards = across * c + way * d
      for i in 0..n:
        let round = share(i, n) * Tau
        let normal = outwards * cos(round) + third * sin(round)
        m.add Corner(p: middle + (across * x + way * y) + normal * r, n: normal, h: round * r,
          climb: outwards * (-sin(round)) + third * cos(round), u: float64(link),
          v: float64(k) / 24)
    m.join first, n + 1, 25, flip = true

# -----------------------------------------------------------------------------
# Locks of hair, leaves and feathers

proc hairWidth(e: float64; k: Kept): float64 =
  if e < 0.32: mix(0.6, 1, smooth(0, 0.32, e)) else: pow(max(0, 1 - (e - 0.32) / 0.68), 0.72)
proc leafWidth(e: float64; k: Kept): float64 = pow(sin(PI * pow(within(e), 0.75)), 0.85)
proc featherWidth(e: float64; k: Kept): float64 =
  smooth(-0.05, 0.22, e) * pow(max(0, 1 - pow(e, 4)), 0.5)
proc petalWidth(e: float64; k: Kept): float64 =
  (0.25 + 0.75 * smooth(0, 0.6, e)) * pow(max(0, 1 - pow(e, 5)), 0.5)
proc spikeWidth(e: float64; k: Kept): float64 = pow(max(0, 1 - e), 0.8)

proc hairLike*(): Curve = curve(hairWidth)
proc leafLike*(): Curve = curve(leafWidth)
proc featherLike*(): Curve = curve(featherWidth)
proc petalLike*(): Curve = curve(petalWidth)
proc spikeLike*(): Curve = curve(spikeWidth)

type
  Hang* = object
    ## How a lock hangs from bones: the first holds its root, and each further one
    ## takes over between two shares of the way. Without `reach` evenly.
    bones*: seq[int]
    reach*: seq[(float64, float64)]

func hang*(bones: seq[int]; reach: seq[(float64, float64)] = @[]): Hang =
  Hang(bones: bones, reach: reach)

func held(h: Hang; share: float64): Grip =
  let n = h.bones.len
  if n == 0: result = grip(0)
  else:
    var weights = newSeq[float64](n)
    var left = 1.0
    for i in countdown(n - 1, 1):
      let (a, b) = if i <= h.reach.len: h.reach[i - 1]
        else: (float64(i - 1) / float64(n - 1), float64(i) / float64(n - 1))
      weights[i] = smooth(a, b, share) * left
      left -= weights[i]
    weights[0] = left
    result = grip(h.bones, weights)

proc strand(m: var Mesh; path: Trail; w: float64; up: Trail; keepsUp: bool; width: Curve; thick,
    under: float64; nu, nv: int; root, pen, slant, fold, twist: float64; hang: Hang) =
  let since = mark(m)
  var long = 0.0
  for i in 1..8: long += size(path.at(float64(i) / 8) - path.at(float64(i - 1) / 8))
  var side: V = [0.0, 0.0, 0.0]
  for r in 0..<nv:
    let s = 1 - pow(1 - share(r, nv - 1), 1.25)
    let way = unit(path.at(min(1, s + 0.01)) - path.at(max(0, s - 0.01)))
    let guide = if keepsUp or r == 0: cross(way, up.at(s)) else: side
    side = unit(square(guide, way))
    let turn = twist * s * PI / 180
    let back = cross(side, way)
    let x = side * cos(turn) + back * sin(turn)
    let y = back * cos(turn) - side * sin(turn)
    let middle = path.at(s)
    let half = w * width.at(s) + 0.0015
    for i in 0..nu:
      let round = share(i, nu) * Tau
      let (c, d) = (cos(round), sin(round))
      let rim = sqrt(max(0, 1 - c * c))
      let rise = (if d > 0: d * (1 - 0.12 * cos(round * 2)) else: d * under) * half * thick +
        (if fold != 0: fold * half * (1 - abs(c)) else: 0.0)
      m.add Corner(p: middle + (x * (c * half) + y * rise), n: y,
        h: (if slant != 0: s * long - abs(c) * half * slant else: c * w),
        climb: (if slant != 0: way else: x), u: s, v: c,
        open: mix(root, 1, smooth(0, 0.3, s)) * (if d < -0.01: 0.75 else: 1.0), pen: pen,
        edge: (if rim < 0.3: 1 - rim / 0.3 else: 0.0), grip: hang.held(s))
  m.join since.corners, nu + 1, nv, flip = true
  m.relax since
  m.closeSeam since.corners, nu + 1, nv

proc lock*(m: var Mesh; path: Trail; w: float64; up: V; width = hairLike(); thick = 0.6;
    under = 0.6; nu = 16; nv = 24; root = 0.55; pen = 0.46; slant = 0.0; fold = 0.0; twist = 0.0;
    hang = Hang()) =
  ## A lock along the path, `w` wide at its widest. Its back starts near `up`.
  ## `under`: how thick the lower side is beside the upper one.
  strand m, path, w, always(up), false, width, thick, under, nu, nv, root, pen, slant, fold, twist,
    hang

proc lock*(m: var Mesh; path: Trail; w: float64; up: Trail; width = hairLike(); thick = 0.6;
    under = 0.6; nu = 16; nv = 24; root = 0.55; pen = 0.46; slant = 0.0; fold = 0.0; twist = 0.0;
    hang = Hang()) =
  ## Its back stays near `up`, which may change on the way.
  strand m, path, w, up, true, width, thick, under, nu, nv, root, pen, slant, fold, twist, hang

func spread*(n: int; lowest = -1.0): seq[V] =
  ## Directions all over a ball, or over the part of it above `lowest`.
  result = @[]
  for i in 0..<n:
    let y = 1 - (float64(i) + 0.5) / float64(n) * (1 - lowest)
    let r = sqrt(max(0, 1 - y * y))
    let turn = float64(i) * 2.399963
    result.add [cos(turn) * r, y, sin(turn) * r]

# -----------------------------------------------------------------------------
# Cloth

type
  Weave = object
    p, n, a, b: V              ## its place and normal; how it changes with u and v
    u, v: float64

proc cloth*[S: Surface](m: var Mesh; s: S; nu, nv: int; thick: float64; along = false;
    closed = false; square = false; corners = false; back = NoInk; rim = NoInk; inside = 0.8) =
  ## A surface with two sides and a round hem. The hatching climbs with `u`, or
  ## `along` with `v`. `closed`: u comes back to its start.
  let tiny = 0.001
  let half = thick / 2
  let own = m.look
  let across = if closed: nu + 1 else: nu
  func bound(u: float64; closed: bool): float64 = (if closed: u - floor(u) else: within(u))
  proc spotAt(s: S; u, v: float64; closed: bool): V = s.spot(bound(u, closed), within(v))
  var all: seq[Weave] = @[]
  for r in 0..<nv:
    for i in 0..<across:
      let (u, v) = (share(i, across - 1), share(r, nv - 1))
      let a = (spotAt(s, u + tiny, v, closed) - spotAt(s, u - tiny, v, closed)) *
        (1 / (if closed: 2 * tiny else: min(1, u + tiny) - max(0, u - tiny)))
      let b = (spotAt(s, u, v + tiny, closed) - spotAt(s, u, v - tiny, closed)) *
        (1 / (min(1, v + tiny) - max(0, v - tiny)))
      all.add Weave(p: spotAt(s, u, v, closed), n: unit(cross(a, b)), a: a, b: b, u: u, v: v)
  var (sum, least) = (0.0, Inf)
  for w in all:
    let long = size(if along: w.b else: w.a)
    sum += long
    least = min(least, long)
  let step = max(least, sum / float64(all.len) * 0.3)
  proc put(m: var Mesh; w: Weave; n: V; open, edge, half, step: float64; along: bool): int =
    let way = if along: w.b else: w.a
    let long0 = size(way)
    let long = if long0 == 0: 1.0 else: long0
    m.add Corner(p: w.p + n * half, n: n, h: (if along: w.v else: w.u) * step,
      climb: way * (min(1, step / long) / long), u: w.u, v: w.v, open: open, edge: edge)
  for side in [1.0, -1.0]:
    if side < 0 and back != NoInk: m.look = back
    let first = m.corners.len
    for w in all:
      discard put(m, w, w.n * side, (if side < 0: inside else: 1.0), 0, half, step, along)
    m.join first, across, nv, flip = side < 0
  m.look = if rim != NoInk: rim else: own
  proc outwards(w: Weave; t, straight: V; square: bool): V =
    let d = dot(straight, straight)
    let own = if square: t - straight * (dot(t, straight) / (if d == 0: 1.0 else: d)) else: t
    unit(own - w.n * dot(own, w.n))
  proc hem(m: var Mesh; w: Weave; way: V; half, step: float64; along: bool): array[5, int] =
    result = default(array[5, int])
    for k in 0..4:
      let turn = float64(k) / 4 * PI
      result[k] = put(m, w, w.n * cos(turn) + way * sin(turn), 1, sin(turn), half, step, along)
  proc sew(m: var Mesh; a, b: array[5, int]; flip: bool) =
    for k in 0..<4:
      if flip: quad m, a[k], b[k], b[k + 1], a[k + 1]
      else: quad m, a[k], a[k + 1], b[k + 1], b[k]
  for side in 0..<(if closed: 2 else: 4):
    let isRow = side < 2
    let way = if side mod 2 == 0: -1.0 else: 1.0
    var last = default(array[5, int])
    for i in 0..<(if isRow: across else: nv):
      let w = all[if side == 0: i elif side == 1: i + across * (nv - 1) elif side == 2: i * across
        else: i * across + across - 1]
      let to =
        if isRow: outwards(w, w.b * way, w.a, square)
        else: outwards(w, w.a * way, w.b, square)
      let ids = hem(m, w, to, half, step, along)
      if i > 0: sew m, last, ids, flip = side == 1 or side == 2
      last = ids
  if corners and not closed:
    for r in [0, nv - 1]:
      for i in [0, across - 1]:
        let w = all[r * across + i]
        let x = outwards(w, w.a * (if i > 0: 1.0 else: -1.0), w.b, square)
        let y = outwards(w, w.b * (if r > 0: 1.0 else: -1.0), w.a, square)
        var last = default(array[5, int])
        for k in 0..<4:
          let ids = hem(m, w, unit(x * (1 - float64(k) / 3) + y * (float64(k) / 3)), half, step,
            along)
          if k > 0: sew m, last, ids, flip = (r > 0) == (i == 0)
          last = ids
  m.look = own

type
  Strip = object
    line: seq[V]
    wide: Curve
    side: Trail
    bow: float64

proc spot(s: Strip; u, v: float64): V =
  proc at(line: seq[V]; t: float64): V =
    let last = line.len - 1
    let along = min(float64(last) - 1e-6, t * float64(last))
    let i = int(floor(along))
    mix(line[i], line[i + 1], along - float64(i))
  let way = unit(at(s.line, min(1, v + 0.02)) - at(s.line, max(0, v - 0.02)))
  let across = unit(cross(way, s.side.at(v)))
  let wide = s.wide.at(v)
  let x = u * 2 - 1
  result = at(s.line, v) + (across * (x * wide) + cross(across, way) * (s.bow * wide * (1 - x * x)))

proc ribbon*(m: var Mesh; path: seq[V]; wide: Curve; side: Trail; thick: float64; bow = 0.0;
    nu = 7; nv = 40; closed = false; square = false; corners = false; back = NoInk; rim = NoInk;
    inside = 0.8; along = true) =
  ## A strip of cloth along the path; `side` is what it faces. The hatching goes
  ## `along` it or across.
  cloth m, Strip(line: spline(path, 60), wide: wide, side: side, bow: bow), nu, nv, thick, along,
    closed, square, corners, back, rim, inside

# -----------------------------------------------------------------------------
# On the skin of something solid

proc lifted*[S: Skinned](s: S; at, way: V; start = 0.4): float64 =
  ## How far to go that way until the skin.
  result = start
  for i in 0..<12: result -= s.at(at + way * result) * 0.92

proc strap*[S: Skinned](m: var Mesh; s: S; at, axis: V; half, thick: float64; nu: int; nv = 12;
    lift = 0.0; slant = 0.2; start = 0.4) =
  ## A belt tight round the solid, square to `axis`.
  func root(x: float64): float64 = signOf(x) * sqrt(abs(x))
  let way = unit(axis)
  let x = unit(cross(way, [0.0, 0.0, 1.0]))
  let y = cross(way, x)
  let since = mark(m)
  for r in 0..nu:
    let turn = share(r, nu) * Tau
    let n = x * cos(turn) + y * sin(turn)
    for i in 0..nv:
      let round = share(i, nv) * Tau
      let middle = at + way * (half * root(sin(round)))
      let away = lifted(s, middle, n, start) + lift + thick * root(cos(round))
      let p = middle + n * away
      let high = dot(p - at, way)
      m.add Corner(p: p, n: n, h: turn * 0.25 + high * slant,
        climb: cross(way, n) * (0.25 / away) + way * slant, u: turn * away, v: high)
  m.join since.corners, nv + 1, nu + 1, flip = true
  m.relax since

proc buckle*(m: var Mesh; on: Frame; wide, deep: float64; r = -1.0; n = 40) =
  let thick = if r < 0: min(wide, deep) * 0.24 else: r
  band m, boxTrack(wide, deep, min(wide, deep) * 0.36), thick, thick * 1.3, n, 12, 0.8, on = on
  band m, boxTrack(wide * 0.92, thick * 0.32, thick * 0.3), thick * 0.55, thick * 1.1, 14, 8,
    on = on

# -----------------------------------------------------------------------------
# Plates

type
  Edge = object
    ## A rim, and how far the bevel may go in at each of its spots.
    rim: Rim
    deep: seq[float64]

proc edges(rims: seq[Rim]; bevel: float64; outwards = false): seq[Edge] =
  proc room(rim: Rim; near: Loop; bevel: float64; outwards: bool): seq[float64] =
    result = @[]
    for e in rim:
      var r = bevel
      for a in near:
        let (x, y) = (a[0] - e.p[0], a[1] - e.p[1])
        let s = (x * e.n[0] + y * e.n[1]) * (if outwards: 1.0 else: -1.0)
        let c = x * x + y * y
        if s > 1e-7 and c < 4 * bevel * bevel: r = min(r, c / (2 * s) * 0.88)
      result.add r
  let enough = bevel * 0.87
  var near: Loop = @[]
  for rim in rims:
    for i in 0..<rim.len:
      let (a, b) = (rim[i].p, rim[(i + 1) mod rim.len].p)
      let n = max(1, nearest(size(b[0] - a[0], b[1] - a[1]) / (bevel * 0.7)))
      for k in 0..<n: near.add [mix(a[0], b[0], share(k, n)), mix(a[1], b[1], share(k, n))]
  result = @[]
  for rim in rims:
    let deep = room(rim, near, bevel, outwards)
    var fits = true
    for d in deep:
      if d <= enough: fits = false
    if fits: result.add Edge(rim: rim, deep: deep)
    else:
      var finer: Rim = @[]
      for i in 0..<rim.len:
        let j = (i + 1) mod rim.len
        let (a, b) = (rim[i], rim[j])
        let long = size(b.p[0] - a.p[0], b.p[1] - a.p[1])
        let n = if min(deep[i], deep[j]) > enough: 1 else: many(long / (bevel * 0.7))
        finer.add a
        for k in 1..<max(1, n):
          let t = share(k, n)
          let (x, y) = (mix(a.n[0], b.n[0], t), mix(a.n[1], b.n[1], t))
          let whole0 = size(x, y)
          let whole = if whole0 == 0: 1.0 else: whole0
          finer.add RimPoint(p: [mix(a.p[0], b.p[0], t), mix(a.p[1], b.p[1], t)],
            n: [x / whole, y / whole], s: a.s + long * t)
      result.add Edge(rim: finer, deep: room(finer, near, bevel, outwards))

proc plate*(m: var Mesh; outline: seq[Loop]; half: float64; bevel = -1.0; round = 0.0; steps = 2;
    grain = 0.0; step = 1e9; bend = straight(); back = true; rim = NoInk; on = Here) =
  ## A flat piece `2 * half` thick with these outlines. `rim` is the ink of its
  ## edges, `grain` where the hatching climbs, in degrees. Without `back` nobody
  ## sees it from behind.
  let r = min((if bevel < 0: half * 0.35 else: bevel), half)
  let turn = grain * PI / 180
  let way: V = [cos(turn), sin(turn), 0.0]
  let own = m.look
  var loops: seq[Loop] = @[]
  for l in outline: loops.add(if bend.isBent: divided(l, step) else: l)
  let parts = nested(loops)
  var rims: seq[Rim] = @[]
  for p in parts: rims.add rounded(p.loop, max(round, r), false, 0.5)
  let all = edges(rims, r)
  proc put(m: var Mesh; bend: Bend; x, y, z: float64; n: V; h: float64; climb: V;
      edge: float64): int =
    let b: Spot = if bend.isBent: bend.formula(y) else: [0.0, 0.0]
    m.add Corner(p: [x, y, z + b[0]], n: unit([n[0], n[1] - b[1] * n[2], n[2]]), h: h, climb: climb,
      u: x, v: y, edge: edge)
  let sides = if back: 2 else: 1
  m.placed on:
    var flat: array[2, seq[(Loop, seq[int])]] = [@[], @[]]
    for e in all:
      let n = e.rim.len
      var rows: seq[Spot] = @[]    # how far round the edge, on which side
      for i in 0..steps: rows.add [share(i, steps) * PI * 0.5, 1.0]
      if half > r + 1e-6:
        for i in 0..(if back: steps else: 0): rows.add [PI * 0.5 - share(i, steps) * PI * 0.5, -1.0]
      else:
        for i in 1..steps: rows.add [PI * 0.5 - share(i, steps) * PI * 0.5, -1.0]
      if rim != NoInk: m.look = rim
      let first = m.corners.len
      for row in rows:
        let (s, c, way) = (sin(row[0]), cos(row[0]), row[1])
        let z = way * (half - r + r * c)
        for i in 0..<n:
          let point = e.rim[i]
          let inner = e.deep[i] * (1 - s)
          discard put(m, bend, point.p[0] - point.n[0] * inner, point.p[1] - point.n[1] * inner, z,
            [point.n[0] * s, point.n[1] * s, way * c], z + way * inner * -1,
            [point.n[0] * c * way, point.n[1] * c * way, -s], s)
      for k in 0..<rows.len - 1:
        for i in 0..<n:
          let j = (i + 1) mod n
          let (a, b) = (first + k * n, first + (k + 1) * n)
          quad m, a + i, b + i, b + j, a + j
      m.look = own
      for side in 0..<sides:
        let up = if side == 0: 1.0 else: -1.0
        var l: Loop = @[]
        for i in 0..<n:
          let point = e.rim[i]
          l.add [point.p[0] - point.n[0] * e.deep[i], point.p[1] - point.n[1] * e.deep[i]]
        var ids: seq[int] = @[]
        for p in l:
          ids.add put(m, bend, p[0], p[1], up * half, [0.0, 0.0, up], p[0] * way[0] + p[1] * way[1],
            way, 0)
        flat[side].add (l, ids)
    for i in 0..<parts.len:
      if not parts[i].isHole:
        for side in 0..<sides:
          let up = if side == 0: 1.0 else: -1.0
          var holes: seq[(Loop, seq[int])] = @[]
          for k in parts[i].inside: holes.add flat[side][k]
          let first = m.triangles.len
          m.fill flat[side][i][0], flat[side][i][1], holes, flip = up < 0
          if bend.isBent:
            # Finer from below to above, so that it can bend.
            let most = step * 1.5
            var rest: seq[int] = @[]
            for t in first..<m.triangles.len: rest.add m.triangles[t]
            m.triangles.setLen first
            var middles = initTable[(int, int), int]()
            while rest.len > 0:
              let c = rest.pop()
              let b = rest.pop()
              let a = rest.pop()
              template v(i: int): float64 = m.corners[i].v
              let long = [abs(v(a) - v(b)), abs(v(b) - v(c)), abs(v(c) - v(a))]
              let top = max(long[0], max(long[1], long[2]))
              if top <= most: triangle m, a, b, c
              else:
                let (p, q, o) = if long[0] == top: (a, b, c) elif long[1] == top: (b, c, a)
                  else: (c, a, b)
                let key = (min(p, q), max(p, q))
                var middle = middles.getOrDefault(key, -1)
                if middle < 0:
                  let (e, f) = (m.corners[p], m.corners[q])
                  let (x, y) = ((e.u + f.u) / 2, (e.v + f.v) / 2)
                  middle = put(m, bend, x, y, up * half, [0.0, 0.0, up], x * way[0] + y * way[1],
                    way, 0)
                  middles[key] = middle
                for i in [p, middle, o, middle, q, o]: rest.add i

proc panel*(m: var Mesh; outline: Loop; cuts: seq[Loop]; deep = 0.05; bevel = 0.014; grain = 70.0;
    cutGrain = 20.0; wall = NoInk; floor = NoInk; on = Here) =
  ## A flat face with shapes sunk into it.
  let r = min(bevel, deep * 0.6)
  let parts = nested(cuts)
  var rims: seq[Rim] = @[]
  for p in parts: rims.add rounded(p.loop, r * 1.05, false, 0.6)
  let all = edges(rims, r, outwards = true)
  let own = m.look
  let face: V = [cos(grain * PI / 180), sin(grain * PI / 180), 0.0]
  let bottom: V = [cos(cutGrain * PI / 180), sin(cutGrain * PI / 180), 0.0]
  proc flat(m: var Mesh; l: Loop; z: float64; way: V; open: float64): seq[int] =
    result = @[]
    for p in l:
      result.add m.add(Corner(p: [p[0], p[1], z], n: [0.0, 0.0, 1.0],
        h: p[0] * way[0] + p[1] * way[1], climb: way, u: p[0], v: p[1], open: open))
  m.placed on:
    let sheet = nested(@[outline])[0].loop
    let ids = flat(m, sheet, 0, face, 1)
    var tops, lows: seq[(Loop, seq[int])] = @[]
    for e in all:
      let n = e.rim.len
      if wall != NoInk: m.look = wall
      let first = m.corners.len
      for k in 0..2:
        let turn = float64(k) / 2 * PI * 0.5
        let (s, c) = (sin(turn), cos(turn))
        for i in 0..<n:
          let t = e.rim[i]
          let out0 = e.deep[i] * (1 - s)
          m.add Corner(p: [t.p[0] + t.n[0] * out0, t.p[1] + t.n[1] * out0, -r * (1 - c)],
            n: [-t.n[0] * s, -t.n[1] * s, c], h: -r * (1 - c) - out0,
            climb: [-t.n[0] * c, -t.n[1] * c, -s], u: t.p[0], v: t.p[1], edge: sin(turn * 2))
      for t in e.rim:
        m.add Corner(p: [t.p[0], t.p[1], -deep], n: [-t.n[0], -t.n[1], 0.0], h: -deep,
          climb: [0.0, 0.0, 1.0], u: t.p[0], v: t.p[1], open: 0.55)
      for k in 0..2:
        for i in 0..<n:
          let j = (i + 1) mod n
          let (a, b) = (first + k * n, first + (k + 1) * n)
          quad m, a + i, a + j, b + j, b + i
      m.look = own
      var (top, low): (Loop, Loop) = (@[], @[])
      for i in 0..<n:
        let t = e.rim[i]
        top.add [t.p[0] + t.n[0] * e.deep[i], t.p[1] + t.n[1] * e.deep[i]]
        low.add t.p
      tops.add (top, flat(m, top, 0, face, 1))
      if floor != NoInk: m.look = floor
      lows.add (low, flat(m, low, -deep, bottom, (if deep > 0.02: 0.72 else: 1.0)))
      m.look = own
    var isInner = newSeq[bool](parts.len)
    for i in 0..<parts.len:
      let level = if parts[i].isHole: tops else: lows
      var holes: seq[(Loop, seq[int])] = @[]
      for k in parts[i].inside:
        holes.add level[k]
        isInner[k] = true
      m.fill level[i][0], level[i][1], holes
    var holes: seq[(Loop, seq[int])] = @[]
    for i in 0..<parts.len:
      if not isInner[i]: holes.add tops[i]
    m.fill sheet, ids, holes

proc bolt*(m: var Mesh; at, up: V; r: float64; hex = false; n = 20) =
  ## A round head, or one with six sides.
  let on = standing(at, up)
  if not hex:
    lathe m, @[[r, -r * 0.2], [r, r * 0.12], [r * 0.92, r * 0.34], [r * 0.62, r * 0.6],
      [r * 0.28, r * 0.7], [r * 0.002, r * 0.715]], n, on = on
  else:
    lathe m, @[[r, -r * 0.1], [r, r * 0.22], [r * 0.7, r * 0.22]], n, round = r * 0.08, on = on
    plate m, oval(r * 0.72, 6), r * 0.36, bevel = r * 0.09, round = r * 0.09,
      on = on * turnX(-PI / 2) * frame([0.0, 0.0, r * 0.4])

# -----------------------------------------------------------------------------
# Stones

type
  Bend3 = object
    p: V
    by: int                    ## the side beyond the line to the next one

  Facet = object
    n: V
    corners: seq[Bend3]

proc stone*(m: var Mesh; sides: seq[Side]; round = 0.03; steps = 2; grain: seq[V] = @[];
    looks: seq[Ink] = @[]; floor = -Inf; on = Here) =
  ## What all the flat sides leave, with round edges. `grain` and `looks`: for each
  ## side where its hatching climbs and its ink, else by chance and as the rest.
  let own = m.look
  var facets: seq[Facet] = @[]
  for i in 0..<sides.len:
    let n = unit(sides[i].way)
    let x = unit(cross(n, (if abs(n[1]) > 0.9: [1.0, 0.0, 0.0] else: Up)))
    let y = cross(n, x)
    let c = n * (sides[i].away - round)
    var l: seq[Bend3] = @[]
    for (a, b) in [(-60.0, -60.0), (60.0, -60.0), (60.0, 60.0), (-60.0, 60.0)]:
      l.add Bend3(p: c + (x * a + y * b), by: -1)
    for j in 0..<sides.len:
      if j != i and l.len > 0:
        let other = unit(sides[j].way)
        var cut: seq[Bend3] = @[]
        for k in 0..<l.len:
          let next = l[(k + 1) mod l.len]
          let d = dot(other, l[k].p) - (sides[j].away - round)
          let e = dot(other, next.p) - (sides[j].away - round)
          if d <= 1e-7: cut.add l[k]
          if (d <= 1e-7) != (e <= 1e-7):
            cut.add Bend3(p: l[k].p + (next.p - l[k].p) * (d / (d - e)),
              by: (if d <= 1e-7: j else: l[k].by))
        l = cut
    facets.add Facet(n: n, corners: l)
  func between(a, b: V; t: float64): V =
    let turn = arccos(within(dot(a, b), -1, 1))
    result = if turn < 1e-4: a else: unit(a * sin(turn * (1 - t)) + b * sin(turn * t))
  m.placed on:
    var chance = dice(own.piece * 7 + 3)
    for i in 0..<facets.len:
      let turn = chance.roll() * PI
      let (n, count) = (facets[i].n, facets[i].corners.len)
      if count >= 3:
        let x = unit(cross(n, (if abs(n[1]) > 0.9: [1.0, 0.0, 0.0] else: Up)))
        let y = cross(n, x)
        let way = if grain.len > 0: unit(square(grain[i], n)) else: x * cos(turn) + y * sin(turn)
        var middle: V = [0.0, 0.0, 0.0]
        for c in facets[i].corners: middle = middle + c.p
        middle = middle * (1 / float64(count))
        m.look = if looks.len > 0: looks[i] else: own
        let first = m.corners.len
        for c in facets[i].corners:
          let p = c.p + n * round
          m.add Corner(p: p, n: n, h: dot(p, way), climb: way, u: dot(c.p - middle, x),
            v: dot(c.p - middle, y), open: shaded(p[1], floor))
        for k in 1..<count - 1: triangle m, first, first + k, first + k + 1
    m.look = own
    for i in 0..<facets.len:
      let l = facets[i].corners
      for k in 0..<l.len:
        if l[k].by > i:
          let (a, b) = (l[k].p, l[(k + 1) mod l.len].p)
          let first = m.corners.len
          for s in 0..steps:
            let n = between(facets[i].n, facets[l[k].by].n, share(s, steps))
            for p in [a, b]:
              let at = p + n * round
              m.add Corner(p: at, n: n, h: share(s, steps) * round * 1.5,
                climb: unit(cross(n, b - a)), edge: 1 - abs(share(s, steps) * 2 - 1),
                open: shaded(at[1], floor))
          for s in 0..<steps:
            let c = first + s * 2
            quad m, c, c + 2, c + 3, c + 1
    var seen: seq[seq[bool]] = @[]
    for f in facets: seen.add newSeq[bool](f.corners.len)
    for i in 0..<facets.len:
      for k in 0..<facets[i].corners.len:
        if not seen[i][k]:
          # Round this corner from side to side.
          var normals: seq[V] = @[]
          var (f, c, whole) = (i, k, true)
          for turn in 0..<24:
            seen[f][c] = true
            normals.add facets[f].n
            let by = facets[f].corners[c].by
            var next = -1
            if by >= 0:
              let l = facets[by].corners
              for e in countdown(l.len - 1, 0):
                if l[(e + l.len - 1) mod l.len].by == f: next = e
            if next < 0:
              whole = false
              break
            if by == i and next == k: break
            f = by
            c = next
          if whole:
            let p = facets[i].corners[k].p
            var sum: V = [0.0, 0.0, 0.0]
            for n in normals: sum = sum + n
            let top = unit(sum)
            var ring: seq[V] = @[]
            for a in 0..<normals.len:
              for s in 0..<steps:
                ring.add between(normals[a], normals[(a + 1) mod normals.len], share(s, steps))
            proc put(m: var Mesh; p, n: V; round, floor: float64): int =
              let at = p + n * round
              m.add Corner(p: at, n: n, h: at[1], edge: 1, open: shaded(at[1], floor))
            var last: seq[int] = @[]
            for n in ring: last.add put(m, p, n, round, floor)
            for s in countdown(steps - 1, 1):
              var ids: seq[int] = @[]
              let t = share(s, steps)
              for n in ring: ids.add put(m, p, unit(top * (1 - t) + n * t), round, floor)
              for a in 0..<ids.len:
                let b = (a + 1) mod ids.len
                quad m, last[a], ids[a], ids[b], last[b]
              last = ids
            let tip = put(m, p, top, round, floor)
            for a in 0..<last.len: triangle m, last[a], tip, last[(a + 1) mod last.len]

func side*(way: V; away: float64): Side = Side(way: way, away: away)

func boulder*(half: V; seed: int; chips = 4; chip = -1.0): seq[Side] =
  ## A box with corners and edges broken off.
  var c = dice(seed)
  let most = if chip < 0: min(half[0], min(half[1], half[2])) * 0.35 else: chip
  result = @[side([1.0, 0, 0], half[0]), side([-1.0, 0, 0], half[0]), side([0.0, 1, 0], half[1]),
    side([0.0, -1, 0], half[1]), side([0.0, 0, 1], half[2]), side([0.0, 0, -1], half[2])]
  for i in 0..<chips:
    var way = default(V)
    for k in 0..<3: way[k] = if c.roll() < 0.5: -1.0 else: 1.0
    let flat = int(floor(c.roll() * 3))
    for k in 0..<3: way[k] = way[k] * mix(0.35, 1, c.roll())
    way = unit(way)
    if c.roll() < 0.45:
      way[flat] = way[flat] * 0.08
      way = unit(way)
    let (x, y, z) = (abs(way[0]), abs(way[1]), abs(way[2]))
    result.add side(way, x * half[0] + y * half[1] + z * half[2] -
      most * mix(0.3, 1, c.roll()) * (x + y + z) * 0.6)

func crag*(seed: int; wide, high: float64): seq[Side] =
  ## A rock that stands on the ground.
  var c = dice(seed)
  let start = c.roll() * 6
  let x = 0.16 * (c.roll() - 0.5)
  let z = 0.16 * (c.roll() - 0.5) + 0.08
  result = @[side(unit([x, 1.0, z]), high), side([0.0, -1, 0], 0.1)]
  for i in 0..<5:
    let turn = start + float64(i) / 5 * Tau + (c.roll() - 0.5) * 0.5
    let up = 0.1 + 0.35 * c.roll()
    result.add side(unit([cos(turn), up, sin(turn)]), wide * (0.72 + 0.26 * c.roll()))
  for i in 0..<4:
    let turn = start + 0.6 + float64(i) / 4 * Tau + (c.roll() - 0.5) * 0.6
    let up = 0.95 + 0.5 * c.roll()
    result.add side(unit([cos(turn), up, sin(turn)]),
      (wide * 0.42 + high * 0.6) * (0.92 + 0.16 * c.roll()))

func crystal*(seed: int; wide, high, steep: float64; sides = 6): seq[Side] =
  var c = dice(seed)
  result = @[side([0.0, -1, 0], 0.1)]
  for i in 0..<sides:
    let turn = (float64(i) + c.roll() * 0.35) / float64(sides) * Tau
    let away = wide * mix(0.8, 1, c.roll())
    let lean = steep * mix(0.75, 1.25, c.roll())
    let top = unit([cos(turn) * lean, wide, sin(turn) * lean])
    result.add side([cos(turn), 0.0, sin(turn)], away)
    result.add side(top, top[1] * high)

func crystal*(seed: int; wide, high: float64): seq[Side] = crystal(seed, wide, high, wide * 1.6)
