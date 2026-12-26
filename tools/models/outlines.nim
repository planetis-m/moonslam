## Flat outlines: loops of spots, rounded, nested, traced from a formula, cut
## into triangles.

import std/tables
import triangulating, vectors

export triangulating

type
  Loop* = seq[Spot]

  RimPoint* = object
    ## A spot of an outline that has been rounded.
    p*, n*: Spot
    s*: float64                ## how far along

  Rim* = seq[RimPoint]

  Nested* = object
    ## An outline that runs the right way round for what it is.
    loop*: Loop
    isHole*: bool
    inside*: seq[int]          ## the ones directly in it

  Drawing* = concept
    ## Below 0 inside.
    proc at(d: Self; x, y: float64): float64

# -----------------------------------------------------------------------------
# Loops

func area*(l: Loop): float64 =
  result = 0
  for i in 0..<l.len:
    let (a, b) = (l[i], l[(i + 1) mod l.len])
    result += a[0] * b[1] - b[0] * a[1]
  result = result / 2

func holds*(l: Loop; x, y: float64): bool =
  result = false
  var j = l.len - 1
  for i in 0..<l.len:
    let (a, b) = (l[i], l[j])
    if (a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]:
      result = not result
    j = i

func backwards*(l: Loop): Loop =
  result = @[]
  for i in countdown(l.len - 1, 0): result.add l[i]

func moved*(loops: seq[Loop]; x, y: float64; turn = 0.0; size = 1.0): seq[Loop] =
  ## `turn` in degrees.
  let (c, s) = (cos(turn * PI / 180) * size, sin(turn * PI / 180) * size)
  result = @[]
  for l in loops:
    var own: Loop = @[]
    for p in l: own.add [x + p[0] * c - p[1] * s, y + p[0] * s + p[1] * c]
    result.add own

func oval*(a: float64; n = 48; b = -1.0): seq[Loop] =
  let high = if b < 0: a else: b
  var l: Loop = @[]
  for i in 0..<n:
    let turn = float64(i) / float64(n) * Tau
    l.add [a * cos(turn), high * sin(turn)]
  result = @[l]

func hoop*(r, wide: float64; n = 48): seq[Loop] =
  result = oval(r + wide / 2, n)
  result.add oval(r - wide / 2, n)[0]

func box*(a, b: float64): seq[Loop] = @[@[[-a, -b], [a, -b], [a, b], [-a, b]]]

func star*(points: int; r: float64; inner = 0.42): seq[Loop] =
  var l: Loop = @[]
  for i in 0..<points * 2:
    let turn = PI / 2 + float64(i) / float64(points) * PI
    let away = if i mod 2 == 1: r * inner else: r
    l.add [away * cos(turn), away * sin(turn)]
  result = @[l]

func moon*(r: float64; full = 0.55; n = 40): seq[Loop] =
  ## A crescent.
  let away = r * mix(0.9, 0.12, full)
  let bite = r * mix(0.72, 0.97, full)
  let x = (away * away + r * r - bite * bite) / (2 * away)
  let y = sqrt(max(1e-6, r * r - x * x))
  let (a, b) = (arctan2(y, x), arctan2(y, x - away))
  var l: Loop = @[]
  for i in 0..n:
    let turn = mix(a, Tau - a, float64(i) / float64(n))
    l.add [r * cos(turn), r * sin(turn)]
  for i in 0..<n - 1:
    let turn = mix(Tau - b, b, float64(i + 1) / float64(n))
    l.add [away + bite * cos(turn), bite * sin(turn)]
  result = @[l]

func gear*(teeth: int; r, deep, hole: float64): seq[Loop] =
  var l: Loop = @[]
  let step = Tau / float64(teeth)
  for i in 0..<teeth:
    let turn = float64(i) * step
    let low = r - deep
    for (at, away) in [(turn - step * 0.3, low), (turn - step * 0.18, r), (turn, r),
        (turn + step * 0.18, r), (turn + step * 0.3, low), (turn + step * 0.5, low)]:
      l.add [away * cos(at), away * sin(at)]
  result = @[l]
  if hole > 0: result.add oval(hole)[0]

func gear*(teeth: int; r: float64): seq[Loop] = gear(teeth, r, r * 0.16, r * 0.3)

proc stroke*(line: seq[Spot]; wide: Curve): seq[Loop] =
  ## A line with round ends; `wide` is half its width.
  let n = line.len
  var (left, right, normals): (Loop, Loop, Loop) = (@[], @[], @[])
  for i in 0..<n:
    let (a, b) = (line[max(0, i - 1)], line[min(n - 1, i + 1)])
    let (x, y) = (b[0] - a[0], b[1] - a[1])
    let long = size(x, y)
    let whole = if long == 0: 1.0 else: long
    normals.add [-y / whole, x / whole]
  for i in 0..<n:
    let w = wide.at(float64(i) / float64(n - 1))
    let (p, m) = (line[i], normals[i])
    left.add [p[0] + m[0] * w, p[1] + m[1] * w]
    right.add [p[0] - m[0] * w, p[1] - m[1] * w]
  proc cap(line: seq[Spot]; normals: Loop; wide: Curve; i: int; way: float64): Loop =
    let (m, p) = (normals[i], line[i])
    let w = wide.at(float64(i) / float64(line.len - 1))
    result = @[]
    if w >= 0.004:
      for k in 0..<9:
        let turn = float64(k + 1) / 10 * PI
        let (c, s) = (cos(turn) * w * way, sin(turn) * w * way)
        result.add [p[0] - m[0] * c + m[1] * s, p[1] - m[1] * c - m[0] * s]
  var l = right
  for p in cap(line, normals, wide, n - 1, 1): l.add p
  for i in countdown(n - 1, 0): l.add left[i]
  for p in cap(line, normals, wide, 0, -1): l.add p
  result = @[l]

func nested*(loops: seq[Loop]): seq[Nested] =
  var around: seq[seq[int]] = @[]
  for i in 0..<loops.len:
    var own: seq[int] = @[]
    for j in 0..<loops.len:
      if i != j and loops[j].holds(loops[i][0][0], loops[i][0][1]): own.add j
    around.add own
  result = @[]
  for i in 0..<loops.len:
    let hole = around[i].len mod 2 == 1
    var l = loops[i]
    if (area(l) > 0) == hole: l = backwards(l)
    var inside: seq[int] = @[]
    for j in 0..<loops.len:
      if i in around[j] and around[j].len == around[i].len + 1: inside.add j
    result.add Nested(loop: l, isHole: hole, inside: inside)

func divided*(l: Loop; step: float64): Loop =
  ## With no side longer than `step`.
  result = @[]
  for i in 0..<l.len:
    let (p, q) = (l[i], l[(i + 1) mod l.len])
    let (x, y) = (q[0] - p[0], q[1] - p[1])
    let n = max(1, many(size(x, y) / step))
    for k in 0..<n:
      let t = float64(k) / float64(n)
      let off = t * (1 - t) * 0.001
      result.add [p[0] + x * t - y * off, p[1] + y * t + x * off]

func away*(p, a, b: Spot): float64 =
  ## How far `p` is from the line between the others.
  let (x, y) = (p[0] - a[0], p[1] - a[1])
  let (dx, dy) = (b[0] - a[0], b[1] - a[1])
  let long = dx * dx + dy * dy
  let t = within((x * dx + y * dy) / (if long == 0: 1.0 else: long))
  result = size(x - dx * t, y - dy * t)

func toTaper*(x, y: float64; a, b: Spot; r0, r1: float64): float64 =
  ## The distance to a stroke whose half width goes from `r0` to `r1`.
  let (px, py) = (x - a[0], y - a[1])
  let (dx, dy) = (b[0] - a[0], b[1] - a[1])
  let t = within((px * dx + py * dy) / (dx * dx + dy * dy))
  result = size(px - dx * t, py - dy * t) - mix(r0, r1, t)

func joined*(a, b, soft: float64): float64 =
  ## The smaller distance, with a soft corner.
  let k = max(soft - abs(a - b), 0) / soft
  result = min(a, b) - k * k * soft * 0.25

# -----------------------------------------------------------------------------
# Rounding

func rounded*(l: Loop; radii: openArray[float64]; open = false; step = 0.45): Rim =
  ## One radius for all corners, or one for each.
  result = @[]
  var far = 0.0
  let n = l.len
  template put(at, normal: Spot) =
    if result.len > 0:
      let last = result[result.len - 1].p
      far += size(at[0] - last[0], at[1] - last[1])
    result.add RimPoint(p: at, n: normal, s: far)
  for i in 0..<n:
    let p = l[i]
    let (first, last) = (open and i == 0, open and i == n - 1)
    let (a, b) = (l[(i + n - 1) mod n], l[(i + 1) mod n])
    let after0: Spot = [b[0] - p[0], b[1] - p[1]]
    let before: Spot = if first: after0 else: [p[0] - a[0], p[1] - a[1]]
    let after = if last: before else: after0
    var (f, g) = (size(before[0], before[1]), size(after[0], after[1]))
    if f == 0: f = 1e-9
    if g == 0: g = 1e-9
    let m: Spot = [before[1] / f, -before[0] / f]
    let h: Spot = [after[1] / g, -after[0] / g]
    let turn = arctan2(before[0] * after[1] - before[1] * after[0],
      before[0] * after[0] + before[1] * after[1])
    let bend = abs(turn)
    var (x, y) = (m[0] + h[0], m[1] + h[1])
    let long = size(x, y)
    if long != 0: (x, y) = (x / long, y / long)
    if bend < 0.3: put p, [x, y]
    else:
      let half = min(bend, 3) / 2
      let steep = tan(half)
      let r = min((if radii.len == 1: radii[0] else: radii[i]), 0.45 * min(f, g) / steep)
      let steps = max(2, many(bend / step))
      let way = if turn > 0: 1.0 else: -1.0
      let middle: Spot = [p[0] - x * way * r / cos(half), p[1] - y * way * r / cos(half)]
      let start = arctan2(m[1], m[0])
      for k in 0..steps:
        let at = start + turn * float64(k) / float64(steps)
        let n: Spot = [cos(at), sin(at)]
        put [middle[0] + n[0] * way * r, middle[1] + n[1] * way * r], n

func rounded*(l: Loop; r: float64; open = false; step = 0.45): Rim = rounded(l, [r], open, step)

func curved*(line: seq[Spot]; detail = 9.0): Rim =
  ## A smooth line through all of them, with more spots where it bends.
  var sides: seq[V] = @[]          # direction, length
  for i in 0..<line.len - 1:
    let (x, y) = (line[i + 1][0] - line[i][0], line[i + 1][1] - line[i][1])
    let long0 = size(x, y)
    let long = if long0 == 0: 1e-6 else: long0
    sides.add [x / long, y / long, long]
  var ways: Loop = @[]
  for i in 0..<line.len:
    let (r, s) = (sides[max(0, i - 1)], sides[min(sides.len - 1, i)])
    let (x, y) = (r[0] / r[2] + s[0] / s[2], r[1] / r[2] + s[1] / s[2])
    let long0 = size(x, y)
    let long = if long0 == 0: 1.0 else: long0
    ways.add [x / long, y / long]
  result = @[]
  var far = 0.0
  for i in 0..<sides.len:
    let (dx, dy, long) = (sides[i][0], sides[i][1], sides[i][2])
    let (a, b, f, g) = (line[i], line[i + 1], ways[i], ways[i + 1])
    let bend = arccos(within(f[0] * dx + f[1] * dy, -1, 1)) +
      arccos(within(g[0] * dx + g[1] * dy, -1, 1))
    let steps = int(within(ceil(bend * detail), 1, 7))
    for k in 0..<(if i == sides.len - 1: steps + 1 else: steps):
      let t = float64(k) / float64(steps)
      let n = 1 - t
      let (ka, kf) = ((1 + 2 * t) * n * n, t * n * n * long)
      let (kb, kg) = (t * t * (3 - 2 * t), -t * t * n * long)
      let slope = 6 * t * n / long
      let p: Spot = [a[0] * ka + f[0] * kf + b[0] * kb + g[0] * kg,
        a[1] * ka + f[1] * kf + b[1] * kb + g[1] * kg]
      let x = (b[0] - a[0]) * slope + f[0] * n * (1 - 3 * t) + g[0] * t * (3 * t - 2)
      let y = (b[1] - a[1]) * slope + f[1] * n * (1 - 3 * t) + g[1] * t * (3 * t - 2)
      let whole0 = size(x, y)
      let whole = if whole0 == 0: 1.0 else: whole0
      if result.len > 0:
        let last = result[result.len - 1].p
        far += size(p[0] - last[0], p[1] - last[1])
      result.add RimPoint(p: p, n: [y / whole, -x / whole], s: far)

# -----------------------------------------------------------------------------
# Tracing

func simpler*(l: Loop; off: float64): Loop =
  ## Without the spots that are less than `off` away from the line without them.
  func thin(l: Loop; i, o: int; off: float64; kept: var seq[int]) =
    var (best, far) = (-1, off)
    for k in i + 1..<o:
      let d = away(l[k mod l.len], l[i mod l.len], l[o mod l.len])
      if d > far: (best, far) = (k, d)
    if best < 0: kept.add i
    else:
      thin l, i, best, off, kept
      thin l, best, o, off, kept
  var far = 0
  for i in 0..<l.len:
    if size(l[i][0] - l[0][0], l[i][1] - l[0][1]) >
        size(l[far][0] - l[0][0], l[far][1] - l[0][1]): far = i
  var kept: seq[int] = @[]
  thin l, 0, far, off, kept
  thin l, far, l.len, off, kept
  result = @[]
  for i in kept: result.add l[i]

proc traced*[D: Drawing](d: D; x0, y0, x1, y1, step: float64): seq[Loop] =
  ## The outlines of what is below 0.
  let across = many((x1 - x0) / step) + 1
  let down = many((y1 - y0) / step) + 1
  var grid = newSeq[float64](across * down)
  for r in 0..<down:
    for i in 0..<across:
      grid[i + r * across] = d.at(x0 + float64(i) * step, y0 + float64(r) * step)
  let tiny = step * 0.001
  var spots = initTable[int, Spot]()
  var ways = initTable[int, seq[int]]()
  var order: seq[int] = @[]
  template isIn(x, y: int): bool = grid[x + y * across] < 0
  template cell(cx, cy: int) =
    let (i, r) = (cx, cy)
    let key = i + r * across
    if not spots.hasKey(key):
      let corners = [(i, r), (i + 1, r), (i + 1, r + 1), (i, r + 1)]
      var found: seq[Spot] = @[]
      for e in 0..<4:
        let (ax, ay) = corners[e]
        let (bx, by) = corners[(e + 1) mod 4]
        if isIn(ax, ay) != isIn(bx, by):
          let (px, py) = (x0 + float64(ax) * step, y0 + float64(ay) * step)
          let (qx, qy) = (x0 + float64(bx) * step, y0 + float64(by) * step)
          var (low, high) = (0.0, 1.0)
          let start = d.at(px, py) < 0
          for turn in 0..<18:
            let middle = (low + high) / 2
            if (d.at(mix(px, qx, middle), mix(py, qy, middle)) < 0) == start: low = middle
            else: high = middle
          found.add [mix(px, qx, low), mix(py, qy, low)]
      var (mx, my) = (0.0, 0.0)
      for p in found: mx += p[0]
      for p in found: my += p[1]
      mx = mx / float64(found.len)
      my = my / float64(found.len)
      var (g, h, v, y, b) = (0.001, 0.0, 0.001, 0.0, 0.0)
      for p in found:
        let dx = d.at(p[0] + tiny, p[1]) - d.at(p[0] - tiny, p[1])
        let dy = d.at(p[0], p[1] + tiny) - d.at(p[0], p[1] - tiny)
        let long = size(dx, dy)
        let whole = if long == 0: 1.0 else: long
        let (o, s) = (dx / whole, dy / whole)
        let c = o * (p[0] - mx) + s * (p[1] - my)
        g += o * o
        h += o * s
        v += s * s
        y += o * c
        b += s * c
      let det = g * v - h * h
      let spot: Spot = [
        within(mx + (v * y - h * b) / det, x0 + (float64(i) - 0.2) * step,
          x0 + (float64(i) + 1.2) * step),
        within(my + (g * b - h * y) / det, y0 + (float64(r) - 0.2) * step,
          y0 + (float64(r) + 1.2) * step)]
      spots[key] = spot
  template way(a, b: int) =
    if not ways.hasKey(a):
      ways[a] = @[]
      order.add a
    ways.mgetOrPut(a, @[]).add b
  for r in 1..<down - 1:
    for i in 1..<across - 1:
      let inside = isIn(i, r)
      if inside != isIn(i + 1, r):
        cell(i, r - 1)
        cell(i, r)
        let (a, b) = (i + (r - 1) * across, i + r * across)
        if inside: way a, b
        else: way b, a
      if inside != isIn(i, r + 1):
        cell(i - 1, r)
        cell(i, r)
        let (a, b) = (i - 1 + r * across, i + r * across)
        if inside: way b, a
        else: way a, b
  result = @[]
  for start in order:
    while ways.getOrDefault(start, @[]).len > 0:
      var l: Loop = @[]
      var at = start
      while true:
        var left = ways.getOrDefault(at, @[])
        if left.len == 0: break
        let next = left.pop()
        ways[at] = left
        l.add spots.getOrDefault(at, [0.0, 0.0])
        at = next
        if at == start: break
      if l.len > 3: result.add simpler(l, step * 0.012)
