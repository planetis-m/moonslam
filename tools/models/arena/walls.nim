## The walls on the floor and the one round it: a base with studs and a brass band, and
## chipped capstones on top.

import ../../../core/stadium
import ".."/[meshes, outlines, vectors]
import measures

type
  Half* {.pure.} = enum
    ## A third of the arena, by x.
    West, Middle, East

  Site = object
    ## Where a wall stands: its middle, and which way it runs.
    x, z: float64
    along, aside: Spot

  Bend = object
    ## A spot of a wall's profile: how far out and how high, and where it looks.
    away, y: float64
    n: Spot

  CourseKind {.pure.} = enum
    Closed, Open, Capped       ## `Capped` is open, with flat ends

const
  CapLow = 2.02
  Capstone = 2.4               ## how high its top is
  EdgeCapstone = 2.38
  Gap = 0.022                  ## half of the one between two capstones
  CapBevel = 0.075
  CourseBevel = 0.03
  Chip = 0.13
  MiddleCap = 1.16             ## half of the capstone in the middle
  StudHalf = 0.085

  Base: seq[Spot] = @[[0.0, 0.0], [0.0, 0.27], [-0.085, 0.36], [-0.085, 2.07]]
  BrassBand: seq[Spot] = @[[-0.1, 0.9850000000000001], [-0.026, 1.02], [0.0, 1.1],
    [-0.026, 1.1800000000000002], [-0.1, 1.215]]
  Stud: seq[Spot] = @[[-0.09, 0.9000000000000001], [-0.03, 0.93], [0.022, 1.02],
    [0.022, 1.1800000000000002], [-0.03, 1.27], [-0.09, 1.3]]

func isIn*(half: Half; x: float64): bool =
  case half
  of West: x < -18
  of Middle: abs(x) <= 18
  of East: x > 18

func site(x, z, alongX, alongZ: float64): Site =
  Site(x: x, z: z, along: [alongX, alongZ], aside: [alongZ, -alongX])

func at(s: Site; p: Spot; y: float64): V =
  [s.x + s.along[0] * p[0] + s.aside[0] * p[1], y, s.z + s.along[1] * p[0] + s.aside[1] * p[1]]

func facing(s: Site; x, z, up: float64): V =
  unit([s.along[0] * x + s.aside[0] * z, up, s.along[1] * x + s.aside[1] * z])

func away(p: RimPoint; far: float64): Spot =
  [p.p[0] + p.n[0] * far, p.p[1] + p.n[1] * far]

# -----------------------------------------------------------------------------
# Capstones and courses

proc capstone(m: var Mesh; on: Site; rim: Rim; high: float64; number: int; lean: Spot) =
  ## `number` moves its hatching, so that no two look the same.
  let n = rim.len
  let first = m.corners.len
  let climb: V = [on.along[0] * 0.8 + on.aside[0] * 0.6, 1.0,
    on.along[1] * 0.8 + on.aside[1] * 0.6]
  let rows = [(0.0, CapLow, 0.0, 0.0), (0.0, high - CapBevel, 0.0, 0.0),
    (-CapBevel * 0.29, high - CapBevel * 0.29, 1.0, 1.0), (-CapBevel, high, 9.0, 0.0)]
  for (inset, y, up, edge) in rows:
    for point in rim:
      let p = point.away(inset)
      let top = if y > CapLow + 1e-6: y + p[0] * lean[0] + p[1] * lean[1] else: y
      m.add Corner(p: on.at(p, top),
        n: (if up > 5: Up else: on.facing(point.n[0], point.n[1], up)),
        h: p[0] * 0.8 + p[1] * 0.6 + top + float64(number) * 50, climb: climb, u: p[0], v: p[1],
        edge: edge)
  for row in 0..<rows.len - 1:
    for i in 0..<n:
      let (a, b) = (first + row * n + i, first + row * n + (i + 1) mod n)
      quad m, a, b, b + n, a + n
  let last = first + (rows.len - 1) * n
  var top: Loop = @[]
  for point in rim: top.add point.away(-CapBevel)
  let faces = triangulated(top, @[])
  for i in 0..<faces.len div 3:
    triangle m, last + faces[i * 3], last + faces[i * 3 + 1], last + faces[i * 3 + 2]

func bends(profile: seq[Spot]; soft: bool): seq[Bend] =
  ## The profile with its corners cut, or with `soft` smooth over them.
  func across(a, b: Spot): Spot =
    let (x, y) = (b[0] - a[0], b[1] - a[1])
    let long = size(x, y)
    [y / long, -x / long]
  func bend(p, n: Spot): Bend = Bend(away: p[0], y: p[1], n: n)
  func towards(a, b: Spot; far, long: float64): Spot =
    [a[0] + (b[0] - a[0]) / long * far, a[1] + (b[1] - a[1]) / long * far]
  result = @[]
  let last = profile.len - 1
  for i in 0..last:
    let p = profile[i]
    if i == 0: result.add bend(p, across(p, profile[1]))
    elif i == last: result.add bend(p, across(profile[i - 1], p))
    else:
      let (before, after) = (profile[i - 1], profile[i + 1])
      let (m, n) = (across(before, p), across(p, after))
      if soft:
        let (x, y) = (m[0] + n[0], m[1] + n[1])
        let long = size(x, y)
        result.add bend(p, [x / long, y / long])
      else:
        let long = size(before[0] - p[0], before[1] - p[1])
        let next = size(after[0] - p[0], after[1] - p[1])
        let cut = min(CourseBevel, min(long * 0.45, next * 0.45))
        result.add bend(towards(p, before, cut, long), m)
        result.add bend(towards(p, after, cut, next), n)

proc course(m: var Mesh; on: Site; rim: Rim; profile: seq[Spot]; kind = CourseKind.Closed;
    soft = false; shaded = false; off = 0.0) =
  ## The profile all along the rim.
  let line = bends(profile, soft)
  let n = rim.len
  let across = if kind == CourseKind.Closed: n + 1 else: n
  let last = rim[n - 1]
  let whole = last.s + size(rim[0].p[0] - last.p[0], rim[0].p[1] - last.p[1])
  let first = m.corners.len
  for b in line:
    for i in 0..<across:
      let point = rim[i mod n]
      let s = if i == n: whole else: point.s
      let climb = on.facing(-point.n[1], point.n[0], 0)
      m.add Corner(p: on.at(point.away(b.away), b.y),
        n: on.facing(point.n[0] * b.n[0], point.n[1] * b.n[0], b.n[1]), h: s * 0.75 + b.y + off,
        climb: [climb[0] * 0.75, 1.0, climb[2] * 0.75], u: s, v: b.y,
        open: (if shaded: min(1, 0.4 + b.y * 1.6) else: 1.0))
  m.join first, across, line.len
  if kind == Capped:
    for (i, way) in [(0, -1.0), (n - 1, 1.0)]:
      let point = rim[i]
      let normal = on.facing(-point.n[1] * way, point.n[0] * way, 0)
      let start = m.corners.len
      for b in line:
        m.add Corner(p: on.at(point.away(b.away), b.y), n: normal, h: b.y + off, u: point.s, v: b.y)
      for k in 1..<line.len - 1:
        if i > 0: triangle m, start, start + k, start + k + 1
        else: triangle m, start, start + k + 1, start + k

# -----------------------------------------------------------------------------
# Outlines

func pill(half, r: float64; n: int): Rim =
  result = @[]
  var far = 0.0
  for way in [1.0, -1.0]:
    for i in 0..n:
      let turn = (float64(i) / float64(n) - 0.5) * way * PI
      let (c, s) = (cos(turn) * way, sin(turn))
      let p: Spot = [half * way + c * r, s * r]
      if result.len > 0:
        let last = result[result.len - 1].p
        far += size(p[0] - last[0], p[1] - last[1])
      result.add RimPoint(p: p, n: [c, s], s: far)

func stretch(rim: Rim; start, stop: float64): Rim =
  ## The two places so far along the rim.
  func place(rim: Rim; far: float64): RimPoint =
    let n = rim.len
    let last = rim[n - 1]
    let whole = last.s + size(rim[0].p[0] - last.p[0], rim[0].p[1] - last.p[1])
    let s = far - floor(far / whole) * whole
    var i = 0
    while i < n - 1 and rim[i + 1].s <= s: inc i
    let (a, b) = (rim[i], rim[(i + 1) mod n])
    let span0 = (if i == n - 1: whole else: b.s) - a.s
    let t = (s - a.s) / (if span0 == 0: 1.0 else: span0)
    let (x, y) = (a.n[0] + (b.n[0] - a.n[0]) * t, a.n[1] + (b.n[1] - a.n[1]) * t)
    let long = size(x, y)
    RimPoint(p: [a.p[0] + (b.p[0] - a.p[0]) * t, a.p[1] + (b.p[1] - a.p[1]) * t],
      n: [x / long, y / long], s: s)
  result = @[place(rim, start), place(rim, stop)]

func chipped(a, b: Spot; chance: var Dice; often: float64): Loop =
  ## The line from `a` towards `b` with chips off it, without `b`.
  let (x, y) = (b[0] - a[0], b[1] - a[1])
  let long = size(x, y)
  let n: Spot = [y / long, -x / long]
  func place(a, n: Spot; x, y, long, far, deep: float64): Spot =
    [a[0] + x * far / long - n[0] * deep, a[1] + y * far / long - n[1] * deep]
  result = @[a]
  var far = 0.22 + chance.roll() * 0.5
  while far < long - 0.42:
    if chance.roll() < often:
      let wide = 0.1 + chance.roll() * 0.2
      let deep = Chip * (0.45 + chance.roll() * 0.55)
      result.add place(a, n, x, y, long, far, 0)
      result.add place(a, n, x, y, long, far + wide * (0.25 + chance.roll() * 0.3), deep)
      let next = far + wide * (0.9 + chance.roll() * 0.3)
      result.add place(a, n, x, y, long, next, deep * (0.35 + chance.roll() * 0.4))
      result.add place(a, n, x, y, long, far + wide * 1.7, 0)
      far += wide * 1.7
    far += 0.5 + chance.roll() * 1.1

func chipped(l: Loop): Rim =
  ## Rounded, without spots on top of each other.
  var own: Loop = @[]
  for i in 0..<l.len:
    let next = l[(i + 1) mod l.len]
    if size(l[i][0] - next[0], l[i][1] - next[1]) > 1e-4: own.add l[i]
  result = rounded(own, 0.045, false, 1.1)

func addAll(l: var Loop; more: Loop; first = 0) =
  for i in first..<more.len: l.add more[i]

func capOutline(start, stop, half: float64; leanStart, leanStop: float64; isFirst, isLast: bool;
    chance: var Dice): Rim =
  ## A capstone from `start` to `stop`. The first and the last one are round at the end.
  func arc(l: var Loop; half, way: float64; chance: var Dice) =
    let steps = 26
    for i in 0..steps:
      let turn = (float64(i) / float64(steps) - 0.5) * PI
      let dent = if i > 1 and i < steps - 1 and chance.roll() < 0.1: 0.07 else: 0.0
      l.add [(half + cos(turn) * (1 - dent)) * way, sin(turn) * (1 - dent) * way]
  let (a0, a1) = (start + Gap - leanStart, start + Gap + leanStart)
  let (b0, b1) = (stop - Gap - leanStop, stop - Gap + leanStop)
  var l: Loop = @[]
  if isFirst:
    l.addAll chipped([-half, -1.0], [b0, -1.0], chance, 0.4), 1
    l.add [b0, -1.0]
    l.addAll chipped([b1, 1.0], [-half, 1.0], chance, 0.4)
    l.arc half, -1, chance
  elif isLast:
    l.addAll chipped([a0, -1.0], [half, -1.0], chance, 0.4)
    l.arc half, 1, chance
    l.addAll chipped([half, 1.0], [a1, 1.0], chance, 0.4), 1
    l.add [a1, 1.0]
  else:
    l.addAll chipped([a0, -1.0], [b0, -1.0], chance, 0.35)
    l.add [b0, -1.0]
    l.addAll chipped([b1, 1.0], [a1, 1.0], chance, 0.35)
    l.add [a1, 1.0]
  result = chipped(l)

# -----------------------------------------------------------------------------
# Walls

proc wall(m: var Mesh; number: int) =
  let w = TheArena.walls[number]
  let (ax, az) = (float64(w.a.x), float64(w.a.z))
  let (bx, bz) = (float64(w.b.x), float64(w.b.z))
  let (x, z) = ((ax + bx) / 2, (az + bz) / 2)
  let long = size(bx - ax, bz - az)
  let (alongX, alongZ) = ((bx - ax) / long, (bz - az) / long)
  let ahead = if x < 0: 1.0 else: -1.0
  let isForward = if abs(alongX) > 0.5: alongX * ahead > 0 else: alongZ > 0
  let way = if isForward: 1.0 else: -1.0
  let on = site(x, z, alongX * way, alongZ * way)
  let half = long / 2
  let isWarm = z > 0
  var chance = dice((11 + number div 2) * 77 + number)
  let rim = pill(half, float64(w.r), 24)
  m.look = look((if isWarm: SideWarm else: SideCool), number)
  course m, on, rim, Base, shaded = true, off = float64(number) * 7
  m.look = look(Brass, number)
  course m, on, rim, BrassBand, soft = true
  let round = rim[rim.len - 1].s + 2 * half
  let studs = nearest(round / 2.6)
  m.look = look(Bronze, number)
  for i in 0..<studs:
    let s = (float64(i) + 0.5) / float64(studs) * round
    course m, on, stretch(rim, s - StudHalf, s + StudHalf), Stud, Capped, soft = true
  let left = half + 1 - MiddleCap
  var cuts = @[-half - 1]
  if left > 3.2 or chance.roll() < 0.5:
    cuts.add -MiddleCap - left * (0.36 + chance.roll() * 0.1)
  cuts.add -MiddleCap
  cuts.add MiddleCap
  if left > 3.2 or chance.roll() < 0.5:
    cuts.add MiddleCap + left * (0.36 + chance.roll() * 0.1)
  cuts.add half + 1
  var leans: seq[float64] = @[]
  for i in 0..<cuts.len:
    let isStraight = i == 0 or i == cuts.len - 1 or abs(abs(cuts[i]) - MiddleCap) < 0.01
    leans.add(if isStraight: 0.0 else: (chance.roll() - 0.5) * 0.3)
  m.look = look((if isWarm: CapWarm else: CapCool), number)
  for i in 0..<cuts.len - 1:
    let outline = capOutline(cuts[i], cuts[i + 1], half, leans[i], leans[i + 1], i == 0,
      i == cuts.len - 2, chance)
    var high = Capstone + 0.03
    var lean: Spot = [0.0, 0.0]
    if cuts[i] != -MiddleCap:
      high = Capstone + (chance.roll() - 0.6) * 0.07
      lean[0] = (chance.roll() - 0.5) * 0.02
      lean[1] = (chance.roll() - 0.5) * 0.02
    capstone m, on, outline, high, i + 1, lean

proc edge(m: var Mesh; number: int; half: Half) =
  ## The wall along one side of the stadium.
  let e = TheArena.edges[number]
  let (ax, az) = (float64(e.a.x), float64(e.a.z))
  let (bx, bz) = (float64(e.b.x), float64(e.b.z))
  let long = size(bx - ax, bz - az)
  let (alongX, alongZ) = ((bx - ax) / long, (bz - az) / long)
  let (nx, nz) = (-alongZ, alongX)
  var chance = dice(900 + number * 13)
  let count = nearest(long / 3.45)
  let own = long / float64(count) / 2
  let piece = FirstEdge + number
  for i in 0..<count:
    let middle = (float64(2 * i) + 1) * own
    let (x, z) = (ax + alongX * middle, az + alongZ * middle)
    if half.isIn(x):
      let on = site(x - nx, z - nz, -nz, nx)
      let isWarm = nz < -0.1 or (abs(nz) < 0.1 and z > 0)
      let s = float64(i) * own * 2
      let rim: Rim = @[RimPoint(p: [own, 1.0], n: [0.0, 1.0], s: s),
        RimPoint(p: [-own, 1.0], n: [0.0, 1.0], s: s + own * 2)]
      m.look = look((if isWarm: SideWarm else: SideCool), piece)
      course m, on, rim, Base, CourseKind.Open, shaded = true, off = float64(number) * 7
      m.look = look(Brass, piece)
      course m, on, rim, BrassBand, CourseKind.Open, soft = true
      m.look = look(Bronze, piece)
      course m, on, @[RimPoint(p: [StudHalf, 1.0], n: [0.0, 1.0], s: 0),
        RimPoint(p: [-StudHalf, 1.0], n: [0.0, 1.0], s: 0.17)], Stud, Capped, soft = true
      var l = chipped([own - Gap, 1.0], [Gap - own, 1.0], chance, 0.35)
      l.add [Gap - own, 1.0]
      l.add [Gap - own - (if i == count - 1: 2 * Slope else: 0.0), -1.0]
      l.add [own - Gap + (if i == 0: 2 * Slope else: 0.0), -1.0]
      m.look = look((if isWarm: CapWarm else: CapCool), piece)
      let high = EdgeCapstone + (chance.roll() - 0.5) * 0.06
      capstone m, on, rounded(l, 0.045, false, 1.1), high, i + 1,
        [(chance.roll() - 0.5) * 0.012, 0.0]

proc walls*(m: var Mesh; half: Half) =
  for i in 0..<TheArena.walls.len:
    let w = TheArena.walls[i]
    if half.isIn((float64(w.a.x) + float64(w.b.x)) / 2): wall m, i
  for i in 0..<TheArena.edges.len: edge m, i, half
