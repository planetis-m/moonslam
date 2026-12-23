## What the interface draws into: a list of boxes, shapes and texts, in points
## from the window's top left. `painter` hands the list to the renderer. All
## lists keep their room from frame to frame.

import std/[colors, math, paths]
import kit/types
import ../game/defs
import ../gfx/faces
import drawings, style
export colors, style, drawings

type
  Weight* {.pure.} = enum
    ## Instrument Sans has these four, each in a file: 480, 560, 620, 700.
    Book, Medium, Bold, Heavy

  Align* {.pure.} = enum
    Left, Center, Right

  CommandKind* {.pure.} = enum
    Box, Arc, Shape, Text, Face, Picture, Card

  ComicFrame* {.pure.} = enum
    ## The pictures of "How it works": files in `art/comic`.
    Crab = "crab", Slam = "slam", Cards = "cards"

  Command* = object
    kind*: CommandKind
    weight*: Weight
    hero*: HeroKind           ## of a `Face`
    frame*: ComicFrame        ## of a `Picture`
    item*: ItemKind           ## of a `Card`
    isEvenOdd*: bool          ## of a `Shape`
    box*: Rect                ## of a `Text` its left end, middle line and size
    color*, edge*: Color      ## `edge` of a box's border, or of a line around letters
    radius*, line*, turn*: float32 ## `line` is the width of that border or line
    start*, stop*: float32    ## of an `Arc`
    lean*: float32            ## turns a `Text`, `Face` or `Card` about `about`, in radians
    about*: Vec2
    zoom*: float32            ## of a `Text`, about its left end: `box` has it already
    opacity*: float32
    clip*: Rect
    first*, count*, firstEnd*, ends*: int ## of a `Shape`, in `points` and `ends`
    text*: string

  Canvas* = object
    width*, height*: float32
    commands*: seq[Command]
    points*: seq[Vec2]
    ends*: seq[int]           ## of loops, counted from their shape's first point
    faces*: Faces
    weights*: array[Weight, Face]
    drawings*: Drawings
    opacity*: float32 = 1
    clip*: Rect               ## empty for all
    x*, y*: float32           ## moves what is drawn next
    zoom*: float32 = 1        ## and scales it, about its own 0, 0
    lean*: float32            ## and turns texts, shapes, faces and cards about `axis`
    axis*: Vec2
    first, firstEnd: int      ## of the shape being made

const
  WeightNames: array[Weight, string] = ["480", "560", "620", "700"]
  Middle*: float32 = 0.355    ## from a line's middle down to its baseline

proc openCanvas*(art, drawings: Path): Canvas {.raises.} =
  result = Canvas(faces: newFaces(), drawings: readDrawings(drawings),
    commands: newSeqOfCap[Command](256),
    points: newSeqOfCap[Vec2](4096), ends: newSeqOfCap[int](256)) # more than a full frame
  for weight in Weight:
    let name = "instrument-sans-" & WeightNames[weight]
    result.weights[weight] = result.faces.openFace([art / path("fonts") / path(name & ".ttf"),
      art / path("fonts") / path(name & "-ext.ttf")])

proc begin*(c: var Canvas; width, height: float32) =
  ## Empties the canvas for a new frame.
  c.width = width
  c.height = height
  c.commands.shrink 0
  c.points.shrink 0
  c.ends.shrink 0
  c.opacity = 1
  c.clip = Rect()
  c.x = 0
  c.y = 0
  c.zoom = 1
  c.lean = 0

# Places

func contains*(r: Rect; p: Vec2): bool =
  p.x >= r.x and p.y >= r.y and p.x < r.x + r.w and p.y < r.y + r.h

func placed*(c: Canvas; box: Rect): Rect =
  ## Where `box` ends up in the window.
  Rect(x: c.x + box.x * c.zoom, y: c.y + box.y * c.zoom, w: box.w * c.zoom, h: box.h * c.zoom)

proc turned*(p, axis: Vec2; lean: float32): Vec2 =
  ## `p` after a turn about `axis`, in radians clockwise.
  result = p
  if lean != 0:
    let way = p - axis
    result = axis + vec2(way.x * cos(lean) - way.y * sin(lean), way.x * sin(lean) +
      way.y * cos(lean))

func overlap*(a, b: Rect): Rect =
  ## What two clips leave; an empty one means all.
  if a.w <= 0: result = b
  elif b.w <= 0: result = a
  else:
    let x = max(a.x, b.x)
    let y = max(a.y, b.y)
    # Never empty: that would mean all.
    result = Rect(x: x, y: y, w: max(0.01'f32, min(a.x + a.w, b.x + b.w) - x),
      h: max(0.01'f32, min(a.y + a.h, b.y + b.h) - y))

proc about*(c: var Canvas; x, y, zoom: float32) =
  ## Scales what is drawn next about a point, until `plain`.
  c.x = x * (1 - zoom)
  c.y = y * (1 - zoom)
  c.zoom = zoom

proc plain*(c: var Canvas) =
  c.x = 0
  c.y = 0
  c.zoom = 1
  c.lean = 0

proc add(c: var Canvas; command: sink Command) =
  if c.opacity > 0.003:
    command.opacity = c.opacity
    command.clip = c.clip
    command.lean = c.lean
    command.about = c.axis
    c.commands.add command

# Boxes and discs

proc fill*(c: var Canvas; box: Rect; color: Color; radius: float32 = 0) =
  if box.w > 0 and box.h > 0:
    c.add Command(kind: Box, box: c.placed(box), color: color, radius: radius * c.zoom)

proc frame*(c: var Canvas; box: Rect; color: Color; line: float32; radius: float32 = 0) =
  ## A border inside the edge of `box`.
  if box.w > 0 and box.h > 0:
    c.add Command(kind: Box, box: c.placed(box), color: NoColor, edge: color,
      radius: radius * c.zoom, line: line * c.zoom)

proc line*(c: var Canvas; a, b: Vec2; color: Color; width: float32) =
  let way = b - a
  let long = sqrt(way.x * way.x + way.y * way.y)
  if long > 0:
    c.add Command(kind: Box, color: color, turn: arctan2(way.y, way.x),
      box: c.placed(rect((a.x + b.x - long) / 2, (a.y + b.y - width) / 2, long, width)))

proc disc*(c: var Canvas; at: Vec2; r: float32; color: Color) =
  c.fill(rect(at.x - r, at.y - r, r * 2, r * 2), color, r)

proc arc*(c: var Canvas; at: Vec2; inner, outer, start, stop: float32; color: Color) =
  ## Part of a ring, or of a disc if `inner` is 0; `start` and `stop` in turns
  ## clockwise from the top.
  if stop > start and outer > 0:
    c.add Command(kind: Arc, box: c.placed(rect(at.x, at.y, inner, outer)), color: color,
      start: start, stop: stop)

proc ring*(c: var Canvas; at: Vec2; r, width: float32; color: Color) =
  ## `r` is its outer edge.
  c.frame(rect(at.x - r, at.y - r, r * 2, r * 2), color, width, r)

# Free shapes: `start`, the points, `fillShape`. At most a few dozen points for
# a large one, as each pixel of its box looks at every edge.

proc start*(c: var Canvas) =
  c.first = c.points.len
  c.firstEnd = c.ends.len

proc point*(c: var Canvas; x, y: float32) =
  c.points.add vec2(c.x + x * c.zoom, c.y + y * c.zoom).turned(c.axis, c.lean)

proc closeLoop(c: var Canvas) = c.ends.add c.points.len - c.first

proc fillShape*(c: var Canvas; color: Color; isEvenOdd = false) =
  if c.ends.len == c.firstEnd: c.closeLoop
  c.add Command(kind: Shape, color: color, isEvenOdd: isEvenOdd, first: c.first,
    count: c.points.len - c.first, firstEnd: c.firstEnd, ends: c.ends.len - c.firstEnd)

proc polygon*(c: var Canvas; points: openArray[Vec2]; color: Color) =
  c.start
  for p in points: c.point(p.x, p.y)
  c.fillShape color

proc diamond*(c: var Canvas; at: Vec2; r: float32; color: Color) =
  c.polygon([vec2(at.x, at.y - r), vec2(at.x + r, at.y), vec2(at.x, at.y + r),
    vec2(at.x - r, at.y)], color)

proc drawAt(c: var Canvas; which: Drawing; x, y, k: float32; color: Color) =
  let span = c.drawings.spans[which]
  c.start
  for i in span.first..<span.first + span.count:
    let p = c.drawings.points[i]
    c.point(x + p.x * k, y + p.y * k)
  for i in span.firstEnd..<span.firstEnd + span.ends: c.ends.add c.drawings.ends[i]
  c.fillShape(color, isEvenOdd = not which.isLetter)

proc icon*(c: var Canvas; which: Drawing; at: Vec2; size: float32; color: Color) =
  c.drawAt(which, at.x - size / 2, at.y - size / 2, size / 24, color)

# The title's letters

const
  DigitWide: float32 = 0.84  ## of the height, for every digit
  Wides: array[10, float32] = [78'f32, 44, 77, 72, 82, 76, 78, 74, 76, 78]

func digitsIn(n: int): int =
  result = 1
  var rest = n div 10
  while rest > 0:
    inc result
    rest = rest div 10

func numberWidth*(n: int; high: float32): float32 =
  (float32(digitsIn(n)) * DigitWide - 0.06) * high

proc number*(c: var Canvas; n: int; x, y, high: float32; color: Color; align = Left) =
  ## Around the height `y`; `high` is that of a capital.
  let k = high / 100
  let count = digitsIn(n)
  var right = x + float32(count) * DigitWide * high
  case align
  of Left: discard
  of Center: right -= numberWidth(n, high) / 2
  of Right: right -= numberWidth(n, high)
  var rest = max(0, n)
  for i in 1..count:
    let d = rest mod 10
    rest = rest div 10
    c.drawAt(digit(d), right - float32(i) * DigitWide * high + (78 - Wides[d]) / 2 * k,
      y - high / 2, k, color)

proc face*(c: var Canvas; which: Drawing; at: Vec2; r: float32; color, lines: Color) =
  ## The moon's.
  c.disc(at, r, color)
  c.drawAt(which, at.x, at.y, r / 56, lines)

# Text

proc wide*(c: Canvas; text: string; size: float32; weight = Medium): float32 =
  c.faces.measure(c.weights[weight], text, size)

proc text*(c: var Canvas; text: string; x, y, size: float32; color: Color;
    align = Left; weight = Medium; line: float32 = 0; edge = Night) =
  ## One line around the height `y`; `x` is its left end, middle or right end.
  ## `line` is the width of a dark one around the letters.
  if text.len > 0:
    var left = x
    case align
    of Left: discard
    of Center: left -= c.wide(text, size, weight) / 2
    of Right: left -= c.wide(text, size, weight)
    c.add Command(kind: Text, box: c.placed(rect(left, y, 0'f32, size)), text: text,
      color: color, weight: weight, line: line * 2 * c.zoom, edge: edge, zoom: c.zoom)

# Portraits and pictures

proc portrait*(c: var Canvas; hero: HeroKind; box: Rect; radius: float32 = 0; tint = Paper) =
  ## As much of it as fits a box that isn't square, from the top.
  c.add Command(kind: Face, hero: hero, box: c.placed(box), color: tint,
    radius: radius * c.zoom)

proc picture*(c: var Canvas; which: ComicFrame; box: Rect) =
  c.add Command(kind: Picture, frame: which, box: c.placed(box), color: Paper)

proc card*(c: var Canvas; item: ItemKind; box: Rect) =
  ## The picture of a whole card, without its words.
  c.add Command(kind: Card, item: item, box: c.placed(box), color: Paper)

proc faceDisc*(c: var Canvas; hero: HeroKind; at: Vec2; r: float32; color: Color;
    width: float32) =
  ## A hero's face in a ring.
  c.disc(at, r + width + 1, Night)
  c.disc(at, r, half(Heroes[hero].color))
  c.portrait(hero, rect(at.x - r, at.y - r, r * 2, r * 2), r)
  c.ring(at, r + width, width, color)

func shows*(c: Canvas; text: string): bool =
  ## Whether some line of text says exactly this. For tests.
  result = false
  for i in 0..<c.commands.len:
    if c.commands[i].kind == Text and c.commands[i].text == text: return true
