## A sheet of paper that the comic's frames are put together on: rendered
## pictures, cut-out figures, flat shapes, speed lines and halftone, printed
## over each other in the order of the calls. Places are pixels.

import std/[colors, math]
import kit/types
import ../core/points

type
  Dye* = object
    r*, g*, b*, a*: float32

  Paper* = object
    width*, height*: int
    inks*: seq[Dye]           ## not multiplied by `a`
    left*: Vec2               ## where on the page its corner is
    mask: seq[float32]        ## what `clipTo` leaves of each pixel
    hasMask: bool
    row: seq[float32]         ## how much of each pixel in a row a shape covers
    crossings: seq[Meeting]

  Meeting = object
    x: float32
    way: int

  Loops* = object
    ## The loops of one shape, filled where they wind around a point.
    points*: seq[Vec2]
    ends*: seq[int]

const Strips = 4              ## in which a row of pixels is filled

func dyeOf*(c: Color; a: float32 = 1): Dye =
  let v = uint32(c)
  Dye(r: float32((v shr 24) and 255) / 255, g: float32((v shr 16) and 255) / 255,
    b: float32((v shr 8) and 255) / 255, a: float32(v and 255) / 255 * a)

proc newPaper*(width, height: int): Paper =
  ## Clear, but the interface's night: at the edges of what is printed it shows
  ## when the picture is made smaller.
  result = Paper(width: width, height: height, inks: newSeq[Dye](width * height),
    mask: newSeq[float32](width * height), row: newSeq[float32](width), crossings: @[])
  for i in 0..<len(result.inks): result.inks[i] = Dye(r: 0.118, g: 0.063, b: 0.208)

proc blend(s: var Paper; i: int; ink: Dye; much: float32) =
  let a = ink.a * much * (if s.hasMask: s.mask[i] else: 1'f32)
  if a > 0:
    let under = s.inks[i]
    let all = a + under.a * (1 - a)
    let k = a / all
    s.inks[i] = Dye(r: under.r + (ink.r - under.r) * k, g: under.g + (ink.g - under.g) * k,
      b: under.b + (ink.b - under.b) * k, a: all)

# Shapes

proc loop*(o: var Loops; points: openArray[Vec2]) =
  for i in 0..<len(points): add o.points, points[i]
  add o.ends, len(o.points)

proc sortCrossings(s: var Paper) =
  for i in 1..<len(s.crossings):
    let one = s.crossings[i]
    var k = i
    while k > 0 and s.crossings[k - 1].x > one.x:
      s.crossings[k] = s.crossings[k - 1]
      dec k
    s.crossings[k] = one

proc cover(s: var Paper; a, b: float32) =
  ## Adds a piece of a strip to the row.
  let a = max(0'f32, a)
  let b = min(float32(s.width), b)
  if b > a:
    let first = int(a)
    let last = min(int(b), s.width - 1)
    const Part = 1'f32 / float32(Strips)
    if first == last: s.row[first] += (b - a) * Part
    else:
      s.row[first] += (float32(first + 1) - a) * Part
      for x in first + 1..<last: s.row[x] += Part
      s.row[last] += (b - float32(last)) * Part

proc scan(s: var Paper; o: Loops; y: int; isEvenOdd = false) =
  for x in 0..<s.width: s.row[x] = 0
  for strip in 0..<Strips:
    let at = s.left.y + float32(y) + (float32(strip) + 0.5) / float32(Strips)
    shrink s.crossings, 0
    var first = 0
    for e in 0..<len(o.ends):
      for i in first..<o.ends[e]:
        let a = o.points[i]
        let b = o.points[if i + 1 < o.ends[e]: i + 1 else: first]
        if (a.y <= at) != (b.y <= at):
          add s.crossings, Meeting(x: a.x - s.left.x + (b.x - a.x) * (at - a.y) / (b.y - a.y),
            way: if b.y > a.y: 1 else: -1)
      first = o.ends[e]
    sortCrossings s
    var winding = 0
    for i in 0..<len(s.crossings):
      let isIn = if isEvenOdd: i mod 2 == 1 else: winding != 0
      if isIn: cover s, s.crossings[i - 1].x, s.crossings[i].x
      winding += s.crossings[i].way

func rows(s: Paper; o: Loops): (int, int) =
  var low: float32 = 1e9
  var high: float32 = -1e9
  for i in 0..<len(o.points):
    low = min(low, o.points[i].y - s.left.y)
    high = max(high, o.points[i].y - s.left.y)
  result = (max(0, int(floor(low))), min(s.height - 1, int(high)))

proc fill*(s: var Paper; o: Loops; ink: Dye; isEvenOdd = false) =
  let (first, last) = s.rows(o)
  for y in first..last:
    scan s, o, y, isEvenOdd
    for x in 0..<s.width:
      if s.row[x] > 0.002: blend s, y * s.width + x, ink, min(1'f32, s.row[x])

proc fill*(s: var Paper; points: openArray[Vec2]; ink: Dye) =
  var o = Loops()
  loop o, points
  fill s, o, ink

proc clipTo*(s: var Paper; points: openArray[Vec2]) =
  ## Until `unclip`, everything stays inside.
  var o = Loops()
  loop o, points
  for i in 0..<len(s.mask): s.mask[i] = 0
  let (first, last) = s.rows(o)
  for y in first..last:
    scan s, o, y
    for x in 0..<s.width: s.mask[y * s.width + x] = min(1'f32, s.row[x])
  s.hasMask = true

proc unclip*(s: var Paper) = s.hasMask = false

func polar(at: Vec2; angle, far: float32): Vec2 =
  Vec2(x: at.x + cos(angle) * far, y: at.y + sin(angle) * far)

proc strokeInto(o: var Loops; a, b: Vec2; half: float32) =
  ## A line with round ends, wound the same way whichever way it goes.
  let angle = arctan2(b.y - a.y, b.x - a.x)
  const Steps = 7
  var points = default(array[2 * Steps + 2, Vec2])
  for i in 0..Steps:
    let t = float32(i) / float32(Steps) * Pi
    points[i] = polar(b, angle - Pi / 2 + t, half)
    points[Steps + 1 + i] = polar(a, angle + Pi / 2 + t, half)
  loop o, points

proc line*(s: var Paper; o: Loops; width: float32; ink: Dye) =
  ## Along the loops of a shape, on both sides of its edge.
  var lines = Loops()
  var first = 0
  for e in 0..<len(o.ends):
    for i in first..<o.ends[e]:
      strokeInto lines, o.points[i], o.points[if i + 1 < o.ends[e]: i + 1 else: first], width / 2
    first = o.ends[e]
  fill s, lines, ink

proc line*(s: var Paper; points: openArray[Vec2]; width: float32; ink: Dye) =
  ## A closed one.
  var o = Loops()
  loop o, points
  line s, o, width, ink

# Comic ink

func lot*(i, seed: int): float32 =
  ## 0 to 1, always the same for the same numbers.
  var x = uint32(i) * 374761393'u32 + uint32(seed) * 668265263'u32
  x = (x xor (x shr 13)) * 1274126177'u32
  result = float32((x xor (x shr 16)) and 0xFFFF'u32) / 65536

proc star*(at: Vec2; near, far: float32; points, seed: int; wide: float32 = 1): seq[Vec2] =
  ## A ragged burst, `wide` times as wide as high.
  result = @[]
  for i in 0..<points * 2:
    let isTip = i mod 2 == 0
    let angle = (float32(i) + (lot(i, seed) - 0.5) * 0.7) * Pi / float32(points)
    let r = if isTip: far * (0.72 + 0.5 * lot(i, seed + 1))
      else: near * (0.85 + 0.3 * lot(i, seed + 2))
    var p = polar(vec2(0, 0), angle, r)
    p.x *= wide
    add result, at + p

proc rays*(s: var Paper; at: Vec2; near, far, width: float32; count, seed: int; ink: Dye;
    first: float32 = 0; last: float32 = 360) =
  ## Speed lines that run to a point: thin there, wide far away.
  var o = Loops()
  for i in 0..<count:
    let angle = (first + (last - first) * (float32(i) + lot(i, seed)) / float32(count)) * Pi / 180
    let start = near * (0.8 + 0.7 * lot(i, seed + 1))
    let half = width * (0.25 + lot(i, seed + 2)) / 2
    let tip = polar(at, angle, start)
    let foot = polar(at, angle, far)
    let side = polar(vec2(0, 0), angle + Pi / 2, half)
    loop o, [tip, foot + side, foot - side]
  fill s, o, ink

proc streaks*(s: var Paper; at, way: Vec2; spread, width: float32; count, seed: int; ink: Dye) =
  ## Speed lines side by side: from `at` they thin out along `way`.
  var o = Loops()
  let long = sqrt(way.x * way.x + way.y * way.y)
  let side = vec2(-way.y / long, way.x / long)
  for i in 0..<count:
    let off = ((float32(i) + lot(i, seed)) / float32(count) - 0.5) * spread
    let half = width * (0.3 + 0.7 * lot(i, seed + 1)) / 2
    let a = at + side * off + way * (0.25 * lot(i, seed + 3))
    let b = a + way * (0.45 + 0.55 * lot(i, seed + 2))
    loop o, [a - side * half, a + side * half, b]
  fill s, o, ink

proc dots*(s: var Paper; a, b: Vec2; cell: float32; ink: Dye) =
  ## Halftone: full at `a`, gone at `b`, in a grid that stands on its corner.
  let way = b - a
  let long = way.x * way.x + way.y * way.y
  let count = int((s.left.x + s.left.y + float32(s.width) + float32(s.height)) / cell) + 2
  for i in -count..count:
    for k in -count..count:
      let at = vec2(float32(i + k) * cell * 0.7071, float32(i - k) * cell * 0.7071)
      let on = at - s.left
      if on.x > -cell and on.y > -cell and on.x < float32(s.width) + cell and
          on.y < float32(s.height) + cell:
        let much = 1 - ((at.x - a.x) * way.x + (at.y - a.y) * way.y) / long
        let r = min(0.72'f32, sqrt(max(0'f32, much)) * 0.62) * cell
        if r > 0.8:
          for y in max(0, int(on.y - r))..min(s.height - 1, int(on.y + r + 1)):
            for x in max(0, int(on.x - r))..min(s.width - 1, int(on.x + r + 1)):
              let dx = float32(x) + 0.5 - on.x
              let dy = float32(y) + 0.5 - on.y
              let inside = r - sqrt(dx * dx + dy * dy) + 0.5
              if inside > 0: blend s, y * s.width + x, ink, min(1'f32, inside)

# Pictures, twice as large as they are printed

func differs(a, b: seq[uint8]; i: int): bool =
  ## Whether the pixel at `i` does; outside of the picture it does.
  i < 0 or i + 2 >= len(a) or a[i] != b[i] or a[i + 1] != b[i + 1] or a[i + 2] != b[i + 2]

proc picture*(s: var Paper; pixels, without: seq[uint8]; width, height, x0, y0: int;
    isBlack = false) =
  ## `without` is the same picture without its figures: only where they differ
  ## it is printed, without the rim that the background shines through. Empty:
  ## all of it is.
  let isCut = len(without) > 0
  for y in 0..<height div 2:
    for x in 0..<width div 2:
      let px = x0 - int(s.left.x) + x
      let py = y0 - int(s.left.y) + y
      if px >= 0 and py >= 0 and px < s.width and py < s.height:
        var sum = Dye()
        var count: float32 = 0
        for k in 0..3:
          let i = ((y * 2 + k div 2) * width + x * 2 + k mod 2) * 4
          if not isCut or (differs(pixels, without, i) and differs(pixels, without, i - 4) and
              differs(pixels, without, i + 4)):
            sum.r += float32(pixels[i]) / 255
            sum.g += float32(pixels[i + 1]) / 255
            sum.b += float32(pixels[i + 2]) / 255
            count += 1
        if count > 0:
          blend s, py * s.width + px,
            (if isBlack: Dye(a: 1) else: Dye(r: sum.r / count, g: sum.g / count,
              b: sum.b / count, a: 1)), count / 4

proc sprite*(s: var Paper; pixels: seq[uint8]; width, height: int; middle, at: Vec2;
    size, turn: float32) =
  ## A picture with clear edges, `size` times as large and turned by `turn`,
  ## with its place `middle` on `at`.
  const
    Samples = 4               ## in a pixel, each way
    Step: float32 = 0.25
  let reach = size * float32(max(width, height))
  let (c, d) = (cos(turn) / size, sin(turn) / size)
  let corner = vec2(at.x - s.left.x, at.y - s.left.y)
  for y in max(0, int(corner.y - reach))..<min(s.height, int(corner.y + reach)):
    for x in max(0, int(corner.x - reach))..<min(s.width, int(corner.x + reach)):
      var sum = Dye()
      for k in 0..<Samples * Samples:
        let p = vec2(float32(x) + (float32(k mod Samples) + 0.5) * Step - corner.x,
          float32(y) + (float32(k div Samples) + 0.5) * Step - corner.y)
        let u = int(floor(middle.x + p.x * c + p.y * d))
        let v = int(floor(middle.y - p.x * d + p.y * c))
        if u >= 0 and v >= 0 and u < width and v < height:
          let i = (v * width + u) * 4
          let a = float32(pixels[i + 3]) / 255
          sum.r += float32(pixels[i]) / 255 * a
          sum.g += float32(pixels[i + 1]) / 255 * a
          sum.b += float32(pixels[i + 2]) / 255 * a
          sum.a += a
      if sum.a > 0:
        blend s, y * s.width + x, Dye(r: sum.r / sum.a, g: sum.g / sum.a, b: sum.b / sum.a, a: 1),
          sum.a * Step * Step

proc rim*(s: var Paper; pixels, without: seq[uint8]; width, height, x0, y0: int; wide: float32;
    ink: Dye) =
  ## A line `wide` around the figures that `picture` prints there, and below
  ## them. Printed first, it cuts them out like a sticker.
  var far = newSeq[float32](s.width * s.height) # to the nearest figure
  for i in 0..<len(far): far[i] = 1e6
  for y in 0..<height div 2:
    for x in 0..<width div 2:
      let px = x0 - int(s.left.x) + x
      let py = y0 - int(s.left.y) + y
      let i = (y * 2 * width + x * 2) * 4
      if px >= 0 and py >= 0 and px < s.width and py < s.height and
          differs(pixels, without, i) and differs(pixels, without, i - 4) and
          differs(pixels, without, i + 4): far[py * s.width + px] = 0
  template nearer(i, dx, dy: int; step: float32) =
    let (qx, qy) = (i mod s.width + dx, i div s.width + dy)
    if qx >= 0 and qx < s.width and qy >= 0 and qy < s.height:
      far[i] = min(far[i], far[qy * s.width + qx] + step)
  for i in 0..<len(far):
    nearer i, -1, 0, 1
    nearer i, 0, -1, 1
    nearer i, -1, -1, 1.4142
    nearer i, 1, -1, 1.4142
  for n in 1..len(far):
    let i = len(far) - n
    nearer i, 1, 0, 1
    nearer i, 0, 1, 1
    nearer i, 1, 1, 1.4142
    nearer i, -1, 1, 1.4142
  for i in 0..<len(far):
    let much = clamp(wide - far[i] + 0.5, 0, 1)
    if much > 0: blend s, i, ink, much

func oval*(at: Vec2; wide, high: float32): seq[Vec2] =
  result = @[]
  for i in 0..<40:
    let turn = float32(i) * Pi / 20
    add result, Vec2(x: at.x + cos(turn) * wide / 2, y: at.y + sin(turn) * high / 2)

proc hatch*(s: var Paper; at: Vec2; wide, high, gap, width: float32; ink: Dye) =
  ## An oval of parallel lines, falling to the right as the arena's shadows do.
  var lines = Loops()
  let half = wide / 2
  let count = int((wide + high) / gap)
  for i in 0..count:
    # Where a line x - y = c meets the oval.
    let c = -(wide + high) / 2 + float32(i) * gap
    let a = 1 / (half * half) + 4 / (high * high)
    let b = -8 * c / (high * high)
    let e = 4 * c * c / (high * high) - 1
    let under = b * b - 4 * a * e
    if under > 0:
      let x1 = (-b - sqrt(under)) / (2 * a)
      let x2 = (-b + sqrt(under)) / (2 * a)
      strokeInto lines, vec2(at.x + x1, at.y + x1 - c), vec2(at.x + x2, at.y + x2 - c), width / 2
  fill s, lines, ink

proc curve*(s: var Paper; points: openArray[Vec2]; width: float32; ink: Dye) =
  ## An open line.
  var lines = Loops()
  for i in 1..<len(points): strokeInto lines, points[i - 1], points[i], width / 2
  fill s, lines, ink

proc bytes*(s: Paper): seq[uint8] =
  result = newSeq[uint8](s.width * s.height * 4)
  for i in 0..<len(s.inks):
    result[i * 4] = uint8(clamp(s.inks[i].r, 0, 1) * 255 + 0.5)
    result[i * 4 + 1] = uint8(clamp(s.inks[i].g, 0, 1) * 255 + 0.5)
    result[i * 4 + 2] = uint8(clamp(s.inks[i].b, 0, 1) * 255 + 0.5)
    result[i * 4 + 3] = uint8(clamp(s.inks[i].a, 0, 1) * 255 + 0.5)
