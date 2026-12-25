## Flat drawings made of fat strokes, rings and boxes, as the arena's floor and
## stones are engraved with. Angles are in degrees, turning from x to z.

import std/math

type
  PartKind* {.pure.} = enum
    Drop, Ring, Box

  Place* = object
    ## In a drawing: rightwards and up, or on the ground.
    x*, z*: float64

  Part* = object
    ## `Drop`: a stroke from `a` to `b`, `r0` thick at one end and `r1` at the
    ## other. `Ring`: around `a`; `b` is its radius and half its opening, `r0`
    ## its thickness, `r1` its middle direction. `Box`: around `a`, `b` half its
    ## size, `r0` its rounding, `r1` its turn. Opening, direction and turn are
    ## in radians.
    kind*: PartKind
    cut*: bool       ## takes away from the parts before it
    a*, b*: Place
    r0*, r1*: float64

  Bounds* = object
    x0*, z0*, x1*, z1*: float64

const Degree* = PI / 180

func place*(x, z: float64): Place = Place(x: x, z: z)
func `*`(p: Place; k: float64): Place = place(p.x * k, p.z * k)

func add*(d: var seq[Part]; more: seq[Part]) =
  for i in 0..<len(more): add d, more[i]

func all*(drawings: openArray[seq[Part]]): seq[Part] =
  result = @[]
  for i in 0..<len(drawings):
    for p in drawings[i]: add result, p

func drop*(ax, ay, bx, by, r0, r1: float64): seq[Part] =
  @[Part(kind: Drop, cut: false, a: place(ax, ay), b: place(bx, by), r0: r0,
    r1: r1)]

func drop*(ax, ay, bx, by, r: float64): seq[Part] = drop(ax, ay, bx, by, r, r)

func dot*(x, y, r: float64): seq[Part] = drop(x, y, x, y, r)

func taper*(thick, thin: float64; points: openArray[float64]): seq[Part] =
  ## A line through `points`, x and y in turn.
  result = @[]
  let n = len(points) div 2 - 1
  let by = (thin - thick) / float64(n)
  for i in 0..<n:
    add result, drop(points[i * 2], points[i * 2 + 1], points[i * 2 + 2],
      points[i * 2 + 3], thick + by * float64(i), thick + by * float64(i + 1))

func stroke*(r: float64; points: openArray[float64]): seq[Part] =
  taper(r, r, points)

func ring*(x, y, radius, r: float64; start: float64 = 0; stop: float64 = 360):
    seq[Part] =
  @[Part(kind: Ring, cut: false, a: place(x, y),
    b: place(radius, min(PI, abs(stop - start) * Degree / 2)), r0: r,
    r1: (start + stop) / 2 * Degree)]

func box*(x, y, w, h: float64; round: float64 = 0): seq[Part] =
  @[Part(kind: Box, cut: false, a: place(x, y), b: place(w, h), r0: round,
    r1: 0)]

func cut*(drawings: openArray[seq[Part]]): seq[Part] =
  result = all(drawings)
  for i in 0..<len(result): result[i].cut = true

func arc*(x, y, radius, start, stop: float64; count = 7): seq[float64] =
  ## Points on a circle, for `stroke`.
  result = @[]
  for i in 0..<count:
    let a = (start + (stop - start) * float64(i) / float64(count - 1)) * PI /
      180
    add result, x + radius * cos(a)
    add result, y + radius * sin(a)

func rays*(count: int; near, far, r0, r1: float64; turn: float64 = 0):
    seq[Part] =
  result = @[]
  for i in 0..<count:
    let a = (float64(i) / float64(count) * 360 + turn) * PI / 180
    add result, drop(near * cos(a), near * sin(a), far * cos(a), far * sin(a),
      r0, r1)

func moved*(d: seq[Part]; x, y: float64): seq[Part] =
  result = d
  for i in 0..<len(result):
    result[i].a = place(d[i].a.x + x, d[i].a.z + y)
    if d[i].kind == Drop: result[i].b = place(d[i].b.x + x, d[i].b.z + y)

func turnedTo(p: Place; x, z, c, s: float64): Place =
  place(x + p.x * c - p.z * s, z - p.x * s - p.z * c)

func placed*(d: seq[Part]; x, z: float64; turn: float64 = 0;
    size: float64 = 1): seq[Part] =
  ## The drawing on the ground, y up becoming -z.
  let c = cos(turn * Degree) * size
  let s = sin(turn * Degree) * size
  result = d
  for i in 0..<len(d):
    result[i].a = turnedTo(d[i].a, x, z, c, s)
    result[i].r0 = d[i].r0 * size
    case d[i].kind
    of Drop:
      result[i].b = turnedTo(d[i].b, x, z, c, s)
      result[i].r1 = d[i].r1 * size
    of Ring:
      result[i].b.x = d[i].b.x * size
      result[i].r1 = -(d[i].r1 + turn * Degree)
    of Box:
      result[i].b = d[i].b * size
      result[i].r1 = -(d[i].r1 + turn * Degree)

func outlined*(width: float64; d: seq[Part]): seq[Part] =
  ## Only the outer `width` of the drawing.
  var inner = d
  for i in 0..<len(inner):
    inner[i].cut = true
    if d[i].kind == Box:
      inner[i].b = place(d[i].b.x - width, d[i].b.z - width)
      inner[i].r0 = max(0.0, d[i].r0 - width)
    else:
      inner[i].r0 = d[i].r0 - width
      inner[i].r1 = d[i].r1 - width
  result = d & inner

func letterStrokes(letter: char): string =
  ## The letter's lines on a grid 4 wide and 6 high.
  case letter
  of 'A': "002640 1232"
  of 'B': "00063645443303 3342413000"
  of 'C': "4536160501103041"
  of 'D': "00062644422000"
  of 'E': "46060040 0333"
  of 'F': "460600 0333"
  of 'G': "45361605011030414323"
  of 'H': "0006 4046 0343"
  of 'I': "2026"
  of 'J': "4641301001"
  of 'K': "0006 460340"
  of 'L': "060040"
  of 'M': "0006224640"
  of 'N': "00064046"
  of 'O', '0': "100105163645413010"
  of 'P': "00063645443303"
  of 'Q': "100105163645413010 2240"
  of 'R': "00063645443303 2340"
  of 'S': "453616050413334241301001"
  of 'T': "0646 2620"
  of 'U': "060110304146"
  of 'V': "062046"
  of 'W': "0610243046"
  of 'X': "0046 0640"
  of 'Y': "062346 2320"
  of 'Z': "06460040"
  of '1': "152620"
  of '2': "05163645440040"
  of '3': "05163645443323 334241301001"
  of '4': "30360242"
  of '5': "460603334241301001"
  of '6': "453616050110304142331302"
  of '7': "064610"
  of '8': "13040516364544331302011030414233"
  of '9': "011030414536160504133344"
  of '!': "2622 2020"
  of '.': "2020"
  of '-': "1333"
  else: ""

func lettered*(text: string; size, r: float64): seq[Part] =
  ## A line of capitals around the middle, `size` high.
  let unit = size / 6
  result = @[]
  var pen = 0.0
  for letter in text:
    let lines = letterStrokes(letter)
    if len(lines) == 0:
      pen += unit * 3
      continue
    var (left, right) = (Inf, -Inf)
    var i = 0
    while i < len(lines):
      if lines[i] == ' ':
        inc i
        continue
      let x = float64(ord(lines[i]) - ord('0')) * unit
      left = min(left, x)
      right = max(right, x)
      i += 2
    var (last, open) = (place(0, 0), false)
    i = 0
    while i < len(lines):
      if lines[i] == ' ':
        open = false
        inc i
        continue
      let here = place(float64(ord(lines[i]) - ord('0')) * unit - left + pen,
        float64(ord(lines[i + 1]) - ord('0')) * unit - size / 2)
      if open: add result, drop(last.x, last.z, here.x, here.z, r)
      last = here
      open = true
      i += 2
    pen += right - left + r * 2 + unit * 1.1
  let half = (pen - unit * 1.1 - r * 2) / 2
  for i in 0..<len(result):
    result[i].a.x -= half
    result[i].b.x -= half

func lettered*(text: string; size: float64): seq[Part] =
  lettered(text, size, size * 0.07)

func onCircle(p: Place; radius, middle: float64): Place =
  let a = middle * Degree + p.x / radius
  let r = radius - p.z
  place(r * cos(a), r * sin(a))

func letteredRound*(text: string; radius, size, middle: float64): seq[Part] =
  ## The same along a circle, its middle at the angle `middle`.
  result = lettered(text, size)
  for i in 0..<len(result):
    result[i].a = onCircle(result[i].a, radius, middle)
    result[i].b = onCircle(result[i].b, radius, middle)

func distance*(p: Part; x, z: float64): float64 =
  ## From a place to the part's edge, negative inside.
  let dx = x - p.a.x
  let dz = z - p.a.z
  case p.kind
  of Box:
    let (c, s) = (cos(p.r1), sin(p.r1))
    let u = abs(dx * c + dz * s) - p.b.x
    let v = abs(dz * c - dx * s) - p.b.z
    result = if max(u, v) < 0: max(u, v)
      else: hypot(max(u, 0.0), max(v, 0.0))
  of Ring:
    let r = hypot(dx, dz)
    let turn = arctan2(dz, dx) - p.r1 + PI * 5
    if abs(turn - floor(turn / (PI * 2)) * (PI * 2) - PI) <= p.b.z:
      return abs(r - p.b.x) - p.r0
    let (n, a) = (p.r1 + p.b.z, p.r1 - p.b.z)
    result = min(hypot(dx - p.b.x * cos(n), dz - p.b.x * sin(n)),
      hypot(dx - p.b.x * cos(a), dz - p.b.x * sin(a))) - p.r0
  of Drop:
    let (ex, ez) = (p.b.x - p.a.x, p.b.z - p.a.z)
    let size = ex * ex + ez * ez
    let t = max(0.0, min(1.0, (dx * ex + dz * ez) /
      (if size == 0: 1.0 else: size)))
    result = hypot(dx - ex * t, dz - ez * t) - max(p.r0, p.r1)

func bounds*(p: Part): Bounds =
  let far = if p.kind == Drop: p.b else: p.a
  let r =
    case p.kind
    of Ring: p.b.x + p.r0
    of Box: hypot(p.b.x, p.b.z)
    of Drop: max(p.r0, p.r1)
  result = Bounds(x0: min(p.a.x, far.x) - r, z0: min(p.a.z, far.z) - r,
    x1: max(p.a.x, far.x) + r, z1: max(p.a.z, far.z) + r)

# -----------------------------------------------------------------------------
# The title's lettering

type
  LogoLetter* = object
    ## One letter around its own middle, y up; the capitals are 1 high.
    middle*: float64   ## where it stands along the word, from the word's middle
    parts*: seq[Part]

const
  LogoWidth* = 845.0           ## of the title's drawing, its capitals 100 high
  LogoStem = 11.0              # half as thick as a stem
  LogoS* = [70.5, 31.0, 64.0, 17.5, 53.0, 11.5, 42.5, 10.5, 27.0, 12.5, 16.5, 20.5,
    14.5, 29.5, 17.5, 39.0, 26.0, 44.5, 42.5, 49.3, 61.5, 54.5, 71.0, 61.5,
    73.5, 70.5, 70.0, 81.5, 59.0, 88.0, 43.0, 89.5, 27.0, 87.0, 15.5, 80.0,
    11.0, 68.5]
    ## The middle of the S, x and y in turn, y down.
  LogoFace* = [
    (@[-37.0, -14.0, -11.0, -7.0, -11.0, 12.0, -8.0, 17.0, -1.0, 18.0], 4.75),
    (@[37.0, -14.0, 11.0, -7.0], 4.75), (@[-36.0, 4.5, -21.5, 4.5], 3.25),
    (@[36.0, 4.5, 21.0, 4.5], 3.25),
    (@[-17.0, 37.0, -12.0, 34.0, 12.0, 34.0, 17.0, 37.0], 3.75)]
    ## The lines of the moon's face around its middle, and half their width.

func logoLetter(left, width: float64; drawings: openArray[seq[Part]]): LogoLetter =
  ## From the title's units, y down, `left` in the word.
  result = LogoLetter(middle: (left + width / 2 - LogoWidth / 2) / 100, parts: all(drawings))
  for part in mitems(result.parts):
    part.a = place((part.a.x - width / 2) / 100, (50 - part.a.z) / 100)
    case part.kind
    of Drop: part.b = place((part.b.x - width / 2) / 100, (50 - part.b.z) / 100)
    of Ring: part.b.x = part.b.x / 100
    of Box: part.b = part.b * (1 / 100)
    part.r0 = part.r0 / 100
    if part.kind == Drop: part.r1 = part.r1 / 100

func bar(x0, y0, x1, y1: float64): seq[Part] =
  box((x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2, 2.5)

func logoM(left: float64): LogoLetter =
  logoLetter(left, 112, [bar(0, 0, 22, 100), bar(90, 0, 112, 100),
    stroke(LogoStem, [13.0, 11.0, 56.0, 75.0, 99.0, 11.0])])

func logo*(): seq[LogoLetter] =
  ## MOONSLAM as the title has it (`WordLetters` in ui/icondata.nim), its second
  ## O the moon with the face left bare.
  var face: seq[Part] = @[]
  for (line, half) in LogoFace: add face, stroke(half, line)
  face = cut([face])
  result = @[
    logoM(0),
    logoLetter(121, 106, [ring(53, 50, 42.5, 10.5)]),
    logoLetter(235, 112, [dot(56, 50, 56), moved(face, 56, 50)]),
    logoLetter(357, 90, [bar(0, 0, 22, 100), bar(68, 0, 90, 100),
      stroke(LogoStem, [12.0, 11.0, 78.0, 89.0])]),
    logoLetter(456, 86, [stroke(10.5, LogoS)]),
    logoLetter(551, 66, [bar(0, 0, 22, 100), bar(0, 80, 66, 100)]),
    logoLetter(621, 104, [stroke(LogoStem, [8.0, 108.0, 47.0, 11.0]),
      stroke(LogoStem, [57.0, 11.0, 96.0, 108.0]), bar(26, 59, 78, 78),
      cut([box(52, 112, 70, 12)])]),
    logoM(733)]
