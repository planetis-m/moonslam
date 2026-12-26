## Cuts a flat outline with holes into triangles, by clipping ears; after Mapbox's
## earcut (ISC licence).

type
  Spot* = array[2, float64]

  Node = object
    i: int               ## of its spot, in the order they were given
    x, y: float64
    next, prev: int
    z: int32             ## on a curve that keeps near spots together
    nextZ, prevZ: int    ## -1 at the ends
    alone: bool

  Clip = object
    nodes: seq[Node]
    left, low, scale: float64
    triangles: seq[int]

const Nothing = -1

template at(c: Clip; i: int): untyped = c.nodes[i]

func area(a, b, c: Node): float64 = (b.y - a.y) * (c.x - b.x) - (b.x - a.x) * (c.y - b.y)

func same(a, b: Node): bool = a.x == b.x and a.y == b.y

func inside(ax, ay, bx, by, cx, cy, px, py: float64): bool =
  (cx - px) * (ay - py) >= (ax - px) * (cy - py) and
    (ax - px) * (by - py) >= (bx - px) * (ay - py) and
    (bx - px) * (cy - py) >= (cx - px) * (by - py)

func insideNotFirst(ax, ay, bx, by, cx, cy, px, py: float64): bool =
  (ax != px or ay != py) and inside(ax, ay, bx, by, cx, cy, px, py)

func sign(x: float64): int = (if x > 0: 1 elif x < 0: -1 else: 0)

func onLine(a, b, c: Node): bool =
  b.x <= max(a.x, c.x) and b.x >= min(a.x, c.x) and b.y <= max(a.y, c.y) and b.y >= min(a.y, c.y)

func crosses(a, b, c, d: Node): bool =
  let (e, f, g, h) = (sign(area(a, b, c)), sign(area(a, b, d)), sign(area(c, d, a)),
    sign(area(c, d, b)))
  result = (e != f and g != h) or (e == 0 and onLine(a, c, b)) or (f == 0 and onLine(a, d, b)) or
    (g == 0 and onLine(c, a, d)) or (h == 0 and onLine(c, b, d))

proc insert(c: var Clip; i: int; p: Spot; last: int): int =
  result = c.nodes.len
  c.nodes.add Node(i: i, x: p[0], y: p[1], next: result, prev: result, nextZ: Nothing,
    prevZ: Nothing)
  if last != Nothing:
    let next = c.at(last).next
    c.at(result).next = next
    c.at(result).prev = last
    c.at(next).prev = result
    c.at(last).next = result

proc remove(c: var Clip; p: int) =
  let n = c.at(p)
  c.at(n.next).prev = n.prev
  c.at(n.prev).next = n.next
  if n.prevZ != Nothing: c.at(n.prevZ).nextZ = n.nextZ
  if n.nextZ != Nothing: c.at(n.nextZ).prevZ = n.prevZ

proc ring(c: var Clip; spots: seq[Spot]; first: int; clockwise: bool): int =
  var sum = 0.0
  var j = spots.len - 1
  for i in 0..<spots.len:
    sum += (spots[j][0] - spots[i][0]) * (spots[i][1] + spots[j][1])
    j = i
  result = Nothing
  if clockwise == (sum > 0):
    for i in 0..<spots.len: result = c.insert(first + i, spots[i], result)
  else:
    for i in countdown(spots.len - 1, 0): result = c.insert(first + i, spots[i], result)
  if result != Nothing and same(c.at(result), c.at(c.at(result).next)):
    let next = c.at(result).next
    c.remove result
    result = next

proc cleaned(c: var Clip; start: int; stop = Nothing): int =
  ## Without spots that are double or on a straight line.
  var last = if stop == Nothing: start else: stop
  var p = start
  var again = true
  while again or p != last:
    again = false
    let n = c.at(p)
    if not n.alone and (same(n, c.at(n.next)) or area(c.at(n.prev), n, c.at(n.next)) == 0):
      c.remove p
      p = n.prev
      last = p
      if p == c.at(p).next: break
      again = true
    else: p = n.next
  result = last

func order(c: Clip; x, y: float64): int32 =
  func spread(v: int32): int32 =
    result = (v or (v shl 8)) and 0x00FF00FF'i32
    result = (result or (result shl 4)) and 0x0F0F0F0F'i32
    result = (result or (result shl 2)) and 0x33333333'i32
    result = (result or (result shl 1)) and 0x55555555'i32
  let a = int32(int((x - c.left) * c.scale))
  let b = int32(int((y - c.low) * c.scale))
  result = spread(a) or (spread(b) shl 1)

proc sortByOrder(c: var Clip; start: int) =
  var list = start
  var size = 1
  var merges = 2
  while merges > 1:
    var p = list
    list = Nothing
    var tail = Nothing
    merges = 0
    while p != Nothing:
      inc merges
      var q = p
      var ps = 0
      for i in 0..<size:
        inc ps
        q = c.at(q).nextZ
        if q == Nothing: break
      var qs = size
      while ps > 0 or (qs > 0 and q != Nothing):
        var e = Nothing
        if ps != 0 and (qs == 0 or q == Nothing or c.at(p).z <= c.at(q).z):
          e = p
          p = c.at(p).nextZ
          dec ps
        else:
          e = q
          q = c.at(q).nextZ
          dec qs
        if tail != Nothing: c.at(tail).nextZ = e
        else: list = e
        c.at(e).prevZ = tail
        tail = e
      p = q
    c.at(tail).nextZ = Nothing
    size *= 2

proc index(c: var Clip; start: int) =
  var p = start
  while true:
    if c.at(p).z == 0: c.at(p).z = c.order(c.at(p).x, c.at(p).y)
    c.at(p).prevZ = c.at(p).prev
    c.at(p).nextZ = c.at(p).next
    p = c.at(p).next
    if p == start: break
  c.at(c.at(p).prevZ).nextZ = Nothing
  c.at(p).prevZ = Nothing
  c.sortByOrder p

func isEar(c: Clip; ear: int): bool =
  let b = c.at(ear)
  let (before, after) = (b.prev, b.next)
  let (a, d) = (c.at(before), c.at(after))
  result = false
  if area(a, b, d) < 0:
    let (x0, y0) = (min(a.x, min(b.x, d.x)), min(a.y, min(b.y, d.y)))
    let (x1, y1) = (max(a.x, max(b.x, d.x)), max(a.y, max(b.y, d.y)))
    template blocks(i: int): bool =
      let p = c.at(i)
      p.x >= x0 and p.x <= x1 and p.y >= y0 and p.y <= y1 and
        insideNotFirst(a.x, a.y, b.x, b.y, d.x, d.y, p.x, p.y) and
        area(c.at(p.prev), p, c.at(p.next)) >= 0
    result = true
    if c.scale == 0:
      var p = d.next
      while p != before and result:
        if blocks(p): result = false
        p = c.at(p).next
    else:
      let (low, high) = (c.order(x0, y0), c.order(x1, y1))
      var p = b.prevZ
      while p != Nothing and c.at(p).z >= low and result:
        if p != before and p != after and blocks(p): result = false
        p = c.at(p).prevZ
      var n = b.nextZ
      while n != Nothing and c.at(n).z <= high and result:
        if n != before and n != after and blocks(n): result = false
        n = c.at(n).nextZ

func looksInside(c: Clip; a, b: int): bool =
  let (n, m) = (c.at(a), c.at(b))
  let (prev, next) = (c.at(n.prev), c.at(n.next))
  result = if area(prev, n, next) < 0: area(n, m, next) >= 0 and area(n, prev, m) >= 0
    else: area(n, m, prev) < 0 or area(n, next, m) < 0

proc emit(c: var Clip; a, b, d: int) =
  for i in [a, b, d]: c.triangles.add c.at(i).i

proc uncrossed(c: var Clip; first: int): int =
  ## Cuts off corners where two sides next to each other cross.
  var start = first
  var p = start
  while true:
    let a = c.at(p).prev
    let next = c.at(p).next
    let b = c.at(next).next
    if not same(c.at(a), c.at(b)) and crosses(c.at(a), c.at(p), c.at(next), c.at(b)) and
        c.looksInside(a, b) and c.looksInside(b, a):
      c.emit a, p, b
      c.remove p
      c.remove next
      p = b
      start = b
    p = c.at(p).next
    if p == start: break
  result = c.cleaned(p)

proc split(c: var Clip; a, b: int): int =
  ## Joins two spots of a ring, which makes two rings, or of two, which makes one.
  let (an, bp) = (c.at(a).next, c.at(b).prev)
  let a2 = c.nodes.len
  c.nodes.add Node(i: c.at(a).i, x: c.at(a).x, y: c.at(a).y, next: an, prev: a2 + 1,
    nextZ: Nothing, prevZ: Nothing)
  let b2 = c.nodes.len
  c.nodes.add Node(i: c.at(b).i, x: c.at(b).x, y: c.at(b).y, next: a2, prev: bp,
    nextZ: Nothing, prevZ: Nothing)
  c.at(a).next = b
  c.at(b).prev = a
  c.at(an).prev = a2
  c.at(bp).next = b2
  result = b2

func meets(c: Clip; a, b: int): bool =
  ## Whether the line between them crosses a side.
  result = false
  let (from0, to) = (c.at(a), c.at(b))
  var p = a
  while true:
    let n = c.at(p)
    let m = c.at(n.next)
    if n.i != from0.i and m.i != from0.i and n.i != to.i and m.i != to.i and
        crosses(n, m, from0, to): return true
    p = n.next
    if p == a: break

func middleInside(c: Clip; a, b: int): bool =
  result = false
  let x = (c.at(a).x + c.at(b).x) / 2
  let y = (c.at(a).y + c.at(b).y) / 2
  var p = a
  while true:
    let n = c.at(p)
    let m = c.at(n.next)
    if (n.y > y) != (m.y > y) and m.y != n.y and x < (m.x - n.x) * (y - n.y) / (m.y - n.y) + n.x:
      result = not result
    p = n.next
    if p == a: break

func canJoin(c: Clip; a, b: int): bool =
  let (n, m) = (c.at(a), c.at(b))
  let (np, nn, mp, mn) = (c.at(n.prev), c.at(n.next), c.at(m.prev), c.at(m.next))
  result = nn.i != m.i and np.i != m.i and not c.meets(a, b) and
    ((c.looksInside(a, b) and c.looksInside(b, a) and c.middleInside(a, b) and
      (area(np, n, mp) != 0 or area(n, mp, m) != 0)) or
      (same(n, m) and area(np, n, nn) > 0 and area(mp, m, mn) > 0))

proc clip(c: var Clip; first, pass: int)

proc clipHalves(c: var Clip; first: int) =
  var a = first
  while true:
    var b = c.at(c.at(a).next).next
    while b != c.at(a).prev:
      if c.at(a).i != c.at(b).i and c.canJoin(a, b):
        var other = c.split(a, b)
        a = c.cleaned(a, c.at(a).next)
        other = c.cleaned(other, c.at(other).next)
        c.clip a, 0
        c.clip other, 0
        return
      b = c.at(b).next
    a = c.at(a).next
    if a == first: break

proc clip(c: var Clip; first, pass: int) =
  if first != Nothing:
    if pass == 0 and c.scale != 0: c.index first
    var ear = first
    var stop = ear
    while c.at(ear).prev != c.at(ear).next:
      let (prev, next) = (c.at(ear).prev, c.at(ear).next)
      if c.isEar(ear):
        c.emit prev, ear, next
        c.remove ear
        ear = c.at(next).next
        stop = ear
      else:
        ear = next
        if ear == stop:
          case pass
          of 0: c.clip c.cleaned(ear), 1
          of 1: c.clip c.uncrossed(c.cleaned(ear)), 2
          else: c.clipHalves ear
          break

func leftmost(c: Clip; start: int): int =
  result = start
  var p = start
  while true:
    let (n, best) = (c.at(p), c.at(result))
    if n.x < best.x or (n.x == best.x and n.y < best.y): result = p
    p = n.next
    if p == start: break

func holdsCorner(c: Clip; a, b: int): bool =
  let (n, m) = (c.at(a), c.at(b))
  result = area(c.at(n.prev), n, c.at(m.prev)) < 0 and area(c.at(m.next), n, c.at(n.next)) < 0

func bridge(c: Clip; hole, outer: int): int =
  ## The outer spot that a hole can be joined to.
  let (hx, hy) = (c.at(hole).x, c.at(hole).y)
  var qx = -Inf
  result = Nothing
  if same(c.at(hole), c.at(outer)): return outer
  var p = outer
  while true:
    let n = c.at(p)
    let m = c.at(n.next)
    if same(c.at(hole), m): return n.next
    if hy <= n.y and hy >= m.y and m.y != n.y:
      let x = n.x + (hy - n.y) * (m.x - n.x) / (m.y - n.y)
      if x <= hx and x > qx:
        qx = x
        result = if n.x < m.x: p else: n.next
        if x == hx: return result
    p = n.next
    if p == outer: break
  if result != Nothing:
    let stop = result
    let (mx, my) = (c.at(result).x, c.at(result).y)
    var least = Inf
    p = result
    while true:
      let n = c.at(p)
      if hx >= n.x and n.x >= mx and hx != n.x and
          inside((if hy < my: hx else: qx), hy, mx, my, (if hy < my: qx else: hx), hy, n.x, n.y):
        let steep = abs(hy - n.y) / (hx - n.x)
        let best = c.at(result)
        if c.looksInside(p, hole) and (steep < least or (steep == least and
            (n.x > best.x or (n.x == best.x and c.holdsCorner(result, p))))):
          result = p
          least = steep
      p = n.next
      if p == stop: break

func before(c: Clip; a, b: int): bool =
  let (n, m) = (c.at(a), c.at(b))
  if n.x != m.x: n.x < m.x
  elif n.y != m.y: n.y < m.y
  else:
    let (nn, mn) = (c.at(n.next), c.at(m.next))
    (nn.y - n.y) / (nn.x - n.x) < (mn.y - m.y) / (mn.x - m.x)

proc triangulated*(outline: seq[Spot]; holes: seq[seq[Spot]] = @[]): seq[int] =
  ## Three numbers a triangle: the spots of the outline and then of the holes, in
  ## the order they were given.
  func open(spots: seq[Spot]): seq[Spot] =
    result = spots
    if spots.len > 2 and spots[0] == spots[spots.len - 1]: result.setLen spots.len - 1
  let rim = open(outline)
  var c = Clip(nodes: @[], triangles: @[])
  var outer = c.ring(rim, 0, true)
  if outer != Nothing and c.at(outer).next != c.at(outer).prev:
    var count = rim.len
    var starts: seq[int] = @[]
    for h in holes:
      let hole = open(h)
      let start = c.ring(hole, count, false)
      count += hole.len
      if start != Nothing:
        if start == c.at(start).next: c.at(start).alone = true
        let left = c.leftmost(start)
        var i = starts.len
        starts.add left
        while i > 0 and c.before(left, starts[i - 1]):
          starts[i] = starts[i - 1]
          dec i
        starts[i] = left
    for hole in starts:
      let to = c.bridge(hole, outer)
      if to != Nothing:
        let other = c.split(to, hole)
        discard c.cleaned(other, c.at(other).next)
        outer = c.cleaned(to, c.at(to).next)
    if count > 80:
      var (right, high) = (rim[0][0], rim[0][1])
      c.left = right
      c.low = high
      for p in rim:
        c.left = min(c.left, p[0])
        c.low = min(c.low, p[1])
        right = max(right, p[0])
        high = max(high, p[1])
      let wide = max(right - c.left, high - c.low)
      c.scale = if wide == 0: 0.0 else: 32767 / wide
    c.clip outer, 0
  result = c.triangles
