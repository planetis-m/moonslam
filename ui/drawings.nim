## Icons, digits, letters and faces: read once from `drawings.txt`, where they
## are SVG paths, and kept as loops of points that the renderer fills.

import std/[files, math, paths, syncio]
import kit/[errors, types]
import ../game/defs

type
  Drawing* {.pure.} = enum
    ## In the order of `drawings.txt`.
    Star, Core, Crab,
    HalleyMark, ThumpMark, MossMark, DigbyMark, KhepMark, LaikaMark, NoxMark, MiraMark, NewtMark,
    HalleyQ, HalleySpace, HalleyR, ThumpQ, ThumpSpace, ThumpR, MossQ, MossSpace, MossR,
    DigbyQ, DigbySpace, DigbyR, KhepQ, KhepSpace, KhepR, LaikaQ, LaikaSpace, LaikaR,
    NoxQ, NoxSpace, NoxR, MiraQ, MiraSpace, MiraR, NewtQ, NewtSpace, NewtR,
    BackfireItem, SuperballItem, HotTrailItem, PianoItem, DoubleTapItem, EvictionItem, StrawItem,
    SenderItem, UmbrellaItem, CactusItem, ParachuteItem, LeadBootsItem, BigLunchItem,
    MoonbootsItem, SkatesItem, CardboardItem, GloveItem, SoupItem,
    Digit0, Digit1, Digit2, Digit3, Digit4, Digit5, Digit6, Digit7, Digit8, Digit9,
    LetterN, LetterS, LetterL, LetterW, LetterT,
    Grumpy, Glad

  Span* = object
    ## Where a drawing's points and the ends of its loops stand.
    first*, count*, firstEnd*, ends*: int

  Drawings* = object
    points*: seq[Vec2]
    ends*: seq[int]           ## of each loop, counted from the drawing's first point
    spans*: array[Drawing, Span]

  Reader = object
    text: string
    at: int

const
  Curve = 8                   ## lines in a curve, before those too many are dropped
  RoundEnd = 6

func markOf*(hero: HeroKind): Drawing = Drawing(ord(HalleyMark) + ord(hero))
func iconOf*(hero: HeroKind; slot: Slot): Drawing =
  ## Of an ability; `Basic` has none.
  Drawing(ord(HalleyQ) + ord(hero) * 3 + ord(slot) - ord(Q))
func iconOf*(item: ItemKind): Drawing = Drawing(ord(BackfireItem) + ord(item))
func digit*(n: int): Drawing = Drawing(ord(Digit0) + n)

func isLetter*(d: Drawing): bool = d >= Digit0
  ## Drawn 100 high; the others in a box of 24 by 24.

# Reading numbers

proc skip(r: var Reader) =
  while r.at < len(r.text) and r.text[r.at] in {' ', ','}: inc r.at

proc number(r: var Reader): float32 =
  ## "1.5.5-2" holds three: 1.5, .5 and -2.
  skip r
  let isMinus = r.at < len(r.text) and r.text[r.at] == '-'
  if isMinus: inc r.at
  result = 0
  var step: float32 = 0
  while r.at < len(r.text) and (r.text[r.at] in {'0'..'9'} or
      (r.text[r.at] == '.' and step == 0)):
    if r.text[r.at] == '.': step = 1
    else:
      let n = float32(ord(r.text[r.at]) - ord('0'))
      if step == 0: result = result * 10 + n
      else:
        step *= 0.1
        result += n * step
    inc r.at
  if isMinus: result = -result

proc pair(r: var Reader; base: Vec2): Vec2 =
  let x = r.number
  let y = r.number
  result = Vec2(x: base.x + x, y: base.y + y)

proc flag(r: var Reader): bool =
  ## An arc's flag: a single digit that needs no gap after it.
  skip r
  result = r.at < len(r.text) and r.text[r.at] == '1'
  inc r.at

# Points. One drawing at a time, so that its ends count from its first point.

proc close(d: var Drawings) =
  let first = if len(d.ends) > 0: d.ends[len(d.ends) - 1] else: 0
  if len(d.points) > first: add d.ends, len(d.points)

proc addCurve(d: var Drawings; a, b, c, e: Vec2) =
  for i in 1..Curve:
    let t = float32(i) / float32(Curve)
    let u = 1 - t
    add d.points, a * (u * u * u) + b * (3 * u * u * t) + c * (3 * u * t * t) + e * (t * t * t)

proc addArc(d: var Drawings; a, b: Vec2; rx, ry: float32; isLarge, isRight: bool) =
  ## The SVG arc, never tilted. SVG specification, appendix B.2.4.
  let x1 = (a.x - b.x) / 2
  let y1 = (a.y - b.y) / 2
  let over = sqrt(max(1'f32, x1 * x1 / (rx * rx) + y1 * y1 / (ry * ry)))
  let rx = rx * over
  let ry = ry * over
  let under = rx * rx * y1 * y1 + ry * ry * x1 * x1
  var k = if under > 0: sqrt(max(0'f32, (rx * rx * ry * ry - under) / under)) else: 0'f32
  if isLarge == isRight: k = -k
  let cx = k * rx * y1 / ry
  let cy = -k * ry * x1 / rx
  let start = arctan2((y1 - cy) / ry, (x1 - cx) / rx)
  var turn = arctan2((-y1 - cy) / ry, (-x1 - cx) / rx) - start
  if isRight and turn < 0: turn += float32(2 * PI)
  elif not isRight and turn > 0: turn -= float32(2 * PI)
  let count = max(2, int(abs(turn) * 5))
  for i in 1..count:
    let t = start + turn * float32(i) / float32(count)
    add d.points, Vec2(x: cx + (a.x + b.x) / 2 + rx * cos(t), y: cy + (a.y + b.y) / 2 + ry * sin(t))

proc addPath(d: var Drawings; r: var Reader) =
  ## Until the next part, `|`. Loops left open count as closed, as in SVG.
  var command = 'M'
  var pen = Vec2(x: 0, y: 0)
  var first = pen
  var control = pen
  var last = ' '
  skip r
  while r.at < len(r.text) and r.text[r.at] != '|':
    if r.text[r.at] in {'a'..'z', 'A'..'Z'}:
      command = r.text[r.at]
      inc r.at
    elif command in {'Z', 'z'}: inc r.at # not a path
    let base = if command in {'a'..'z'}: pen else: Vec2(x: 0, y: 0)
    let before = last
    if before == 'Z' and command notin {'M', 'm', 'Z', 'z'}: add d.points, pen
    last = 'L'
    case command
    of 'M', 'm':
      close d
      pen = r.pair(base)
      first = pen
      add d.points, pen
      command = if command == 'm': 'l' else: 'L' # more pairs are lines
    of 'L', 'l':
      pen = r.pair(base)
      add d.points, pen
    of 'H', 'h':
      pen.x = base.x + r.number
      add d.points, pen
    of 'V', 'v':
      pen.y = base.y + r.number
      add d.points, pen
    of 'C', 'c', 'S', 's':
      var a = pen
      if command in {'C', 'c'}: a = r.pair(base)
      elif before == 'C': a = pen * 2 - control
      let b = r.pair(base)
      let to = r.pair(base)
      d.addCurve(pen, a, b, to)
      control = b
      pen = to
      last = 'C'
    of 'Q', 'q':
      let a = r.pair(base)
      let to = r.pair(base)
      d.addCurve(pen, pen + (a - pen) * (2'f32 / 3), to + (a - to) * (2'f32 / 3), to)
      pen = to
    of 'A', 'a':
      let rx = r.number
      let ry = r.number
      discard r.number
      let isLarge = r.flag
      let isRight = r.flag
      let to = r.pair(base)
      d.addArc(pen, to, rx, ry, isLarge, isRight)
      pen = to
    of 'Z', 'z':
      close d
      pen = first
      last = 'Z'
    else: discard
    skip r

func areaOf(points: openArray[Vec2]): float32 =
  result = 0
  for i in 0..<len(points):
    let a = points[i]
    let b = points[if i + 1 < len(points): i + 1 else: 0]
    result += a.x * b.y - b.x * a.y

proc turnLoop(d: var Drawings; first, stop: int; isHole: bool) =
  ## Holes run the other way round, so that parts may lie over each other.
  if (areaOf(d.points.toOpenArray(first, stop - 1)) < 0) != isHole:
    var a = first
    var b = stop - 1
    while a < b:
      let p = d.points[a]
      d.points[a] = d.points[b]
      d.points[b] = p
      inc a
      dec b

func long(v: Vec2): float32 = max(1e-4'f32, sqrt(v.x * v.x + v.y * v.y))

proc addBand(d: var Drawings; line: seq[Vec2]; wide: float32; isRound: bool) =
  ## A line as one loop, forward on one side and back on the other: separate
  ## pieces would leave wedges at the joints of large ones.
  let last = len(line) - 1
  for pass in 0..1:
    let way: float32 = if pass == 0: 1 else: -1
    for n in 0..last:
      let i = if pass == 0: n else: last - n
      var a = line[i] - line[max(i - 1, 0)]
      var b = line[min(i + 1, last)] - line[i]
      if i == 0: a = b
      if i == last: b = a
      a = a / a.long
      b = b / b.long
      let across = Vec2(x: -(a.y + b.y), y: a.x + b.x)
      # A corner reaches further out, at most twice as far.
      let side = across * (way * wide / 2 / across.long * min(2'f32, 2 / across.long))
      add d.points, line[i] + side
      if isRound and n == last:
        for k in 1..<RoundEnd:
          let t = float32(PI) * float32(k) / float32(RoundEnd)
          add d.points, line[i] + side * cos(t) + b * (way * sin(t) * wide / 2)

proc addPart(d: var Drawings; r: var Reader) =
  ## A letter's part: + filled, - and ~ lines, o a ring.
  let kind = r.text[r.at]
  inc r.at
  var first = len(d.points)
  let firstEnd = len(d.ends)
  case kind
  of 'o':
    let middle = r.pair(Vec2(x: 0, y: 0))
    let radius = r.number
    for hole in 0..1:
      let far = radius + (if hole == 0: 10.5'f32 else: -10.5'f32)
      for i in 0..<40:
        let t = float32(2 * PI) * float32(i) / 40
        add d.points, Vec2(x: middle.x + far * cos(t), y: middle.y + far * sin(t))
      close d
  of '-', '~':
    let wide = r.number
    addPath d, r
    var line: seq[Vec2] = @[]
    for i in first..<len(d.points): add line, d.points[i]
    shrink d.points, first
    d.addBand(line, wide, kind == '~')
    close d
  else:
    addPath d, r
    close d
  for i in firstEnd..<len(d.ends):
    d.turnLoop(first, d.ends[i], isHole = i > firstEnd)
    first = d.ends[i]

proc thin(d: var Drawings; off: float32) =
  ## Drops the points that lie on the line between their neighbours, nearly.
  var made = 0
  var from0 = 0
  for e in 0..<len(d.ends):
    let stop = d.ends[e]
    let first = made
    for i in from0..<stop:
      let p = d.points[i]
      var keeps = true
      if made > first and i + 1 < stop:
        let a = d.points[made - 1]
        let way = d.points[i + 1] - a
        keeps = abs((p.x - a.x) * way.y - (p.y - a.y) * way.x) > off * way.long
      if keeps:
        d.points[made] = p
        inc made
    from0 = stop
    d.ends[e] = made
  shrink d.points, made

proc readNeeded*(file: Path): string {.raises.} =
  ## The whole file. The error's message names it.
  result = ""
  try: result = readFile(file)
  except ErrorCode as e: fail(e, "can't read " & $file)

proc readDrawings*(file: Path): Drawings {.raises.} =
  let all = readNeeded(file)
  result = Drawings()
  var next = 0
  var first = 0
  while first < len(all) and next <= ord(high(Drawing)):
    var stop = first
    while stop < len(all) and all[stop] != '\n': inc stop
    if stop > first and all[first] != '#':
      let which = Drawing(next)
      var r = Reader(text: all.substr(first, stop - 1))
      while r.at < len(r.text) and r.text[r.at] != ' ': inc r.at
      let name = r.text.substr(0, r.at - 1)
      if name != $which:
        fail ValueError, $file & " has " & name & " where this program expects " & $which &
          "; copy them from one version"
      inc r.at
      var one = Drawings()
      if which.isLetter:
        while r.at < len(r.text):
          addPart one, r
          inc r.at
      else:
        addPath one, r
        close one
      one.thin(if which.isLetter: 0.12'f32 else: 0.03'f32)
      result.spans[which] = Span(first: len(result.points), count: len(one.points),
        firstEnd: len(result.ends), ends: len(one.ends))
      for p in one.points: add result.points, p
      for e in one.ends: add result.ends, e
      inc next
    first = stop + 1
  if next <= ord(high(Drawing)):
    fail ValueError, $file & " ends before " & $Drawing(next) & ""
