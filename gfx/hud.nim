## The flat layer over the scene: boxes, pictures, shapes and text, in points
## from the window's top left. Letters are baked once into one picture, so a
## screen of text is one draw call.

import std/[colors, math, paths, tables, unicode]
import kit/[sdl, types]
import faces, palette, renderer
export faces

type
  TextStyle* = object
    face*: Face
    size*: float32 = 13.5
    color*: Color = colWhite
    stroke*: float32          ## width of an outline drawn behind the letters
    strokeColor*: Color = Color(0x08080CFF)
    spacing*: float32         ## extra room between letters

  Border* = object
    width*: float32
    color*: Color

  Pose* = object
    ## Turns, in radians clockwise, and scales what is drawn, about a point.
    about*: Vec2
    turn*: float32
    zoom*: float32 = 1

  Rule* {.pure.} = enum
    ## What is inside where outlines cross.
    NonZero, EvenOdd

  Way* {.pure.} = enum
    ## How two colours run.
    Down, Across

  Glyph = object
    x, y, w, h: int           ## in the letters' picture
    left, top: int            ## in pixels, from the pen on the baseline

  Hud* = object
    letters: PictureId
    faces*: Faces
    glyphs: Table[uint64, Glyph]
    shelfX, shelfY, shelfHeight: int
    clip*: Rect               ## nothing is drawn outside it; empty for all
    opacity*: float32 = 1
    pose*: Pose               ## for what follows, but not for clips
    cutFirst, cutCount: int   ## the free clip's edges
    cutRule: Rule

const
  SheetSize = 2048
  Steps = 4                   ## places within a pixel where a letter can start
  FineMost = 256              ## quarter pixels; larger letters are baked as is

proc openHud*(r: var Renderer; faces: Faces): Hud {.raises.} =
  ## With typefaces that are open already.
  var empty = newSeq[uint32](SheetSize * SheetSize)
  result = Hud(letters: r.openPicture(SheetSize, SheetSize, addr empty[0]),
    faces: faces, glyphs: initTable[uint64, Glyph]())

proc openHud*(r: var Renderer): Hud {.raises.} = openHud(r, newFaces())

proc openFace*(hud: var Hud; files: openArray[Path]): Face {.raises.} =
  ## Opens a font; later files fill in letters that the first one lacks. Each
  ## weight is a file of its own.
  hud.faces.openFace(files)

proc close*(hud: var Hud) =
  ## Closes the fonts. The picture belongs to the renderer.
  hud.faces.close()

# -----------------------------------------------------------------------------
# Letters

proc makeRoom(hud: var Hud; w, h: int) =
  if hud.shelfX + w + 2 > SheetSize:
    hud.shelfX = 0
    hud.shelfY += hud.shelfHeight
    hud.shelfHeight = 0
  if hud.shelfY + h + 2 > SheetSize:
    # Full, after many sizes: start over. Boxes added earlier in this frame
    # show wrong letters for that one frame.
    hud.glyphs = initTable[uint64, Glyph]()
    hud.shelfX = 0
    hud.shelfY = 0
    hud.shelfHeight = 0

proc bakeGlyph(r: var Renderer; hud: var Hud; face: Face; size, stroke,
    step: int; letter: Rune): Glyph {.raises.} =
  ## `size` and `stroke` in quarter pixels. The letter is drawn four times as
  ## large and averaged, which puts it at any quarter of a pixel.
  let fine = if size <= FineMost: Steps else: 1
  var pen, ascent = 0
  let baked = hud.faces.bakeAt(face, float32(size * fine) / 4,
    if fine == Steps: stroke else: (stroke + 2) div 4, letter, ascent, pen)
  result = Glyph()
  if baked == nil: return
  let image = SDL_ConvertSurface(baked, SDL_PIXELFORMAT_RGBA32)
  SDL_DestroySurface(baked)
  if image == nil: raise Failure
  defer: SDL_DestroySurface(image)
  let (w, h) = (int(image.w), int(image.h))
  let row = int(image.pitch) div 4
  let pixels = cast[ptr UncheckedArray[uint32]](image.pixels)
  # Pixel (x, y) falls into ((x + right) div fine, (y + down) div fine).
  let penAt = (pen + fine - 1) div fine
  let baseAt = (ascent + fine - 1) div fine
  let right = penAt * fine - pen + step
  let down = baseAt * fine - ascent
  let (wide, high) = ((w + right + fine - 1) div fine,
    (h + down + fine - 1) div fine)
  var sums = newSeq[uint32](wide * high)
  var (x0, y0, x1, y1) = (wide, high, -1, -1)
  for y in 0..<h:
    for x in 0..<w:
      let a = pixels[y * row + x] shr 24
      if a > 0:
        let (i, k) = ((x + right) div fine, (y + down) div fine)
        sums[k * wide + i] += a
        x0 = min(x0, i)
        x1 = max(x1, i)
        y0 = min(y0, k)
        y1 = max(y1, k)
  if x1 < 0: return
  result.w = x1 - x0 + 1
  result.h = y1 - y0 + 1
  result.left = x0 - penAt
  result.top = y0 - baseAt
  let share = uint32(fine * fine)
  var made = newSeq[uint32](result.w * result.h)
  for y in 0..<result.h:
    for x in 0..<result.w:
      let a = (sums[(y + y0) * wide + x + x0] + share div 2) div share
      made[y * result.w + x] = (a shl 24) or 0xFFFFFF'u32
  hud.makeRoom(result.w, result.h)
  result.x = hud.shelfX + 1
  result.y = hud.shelfY + 1
  r.updatePicture(hud.letters, result.x, result.y, result.w, result.h,
    addr made[0], result.w)
  hud.shelfX += result.w + 2
  hud.shelfHeight = max(hud.shelfHeight, result.h + 2)

proc glyphOf(r: var Renderer; hud: var Hud; face: Face; size, stroke,
    step: int; letter: Rune): Glyph {.raises.} =
  # 21 bits hold any letter; strokes and sizes stay below 4096.
  let key = (uint64(int(face)) shl 47) or (uint64(step) shl 45) or
    (uint64(stroke) shl 33) or (uint64(size) shl 21) or uint64(letter)
  if hud.glyphs.hasKey(key):
    result = hud.glyphs.getOrDefault(key, default(Glyph))
  else:
    result = bakeGlyph(r, hud, face, size, stroke, step, letter)
    hud.glyphs[key] = result

proc measure*(r: var Renderer; hud: var Hud; text: string; style: TextStyle):
    float32 {.raises.} =
  ## The width of one line of text, in points. `hud.faces.measure` does the
  ## same without a renderer.
  hud.faces.measure(style.face, text, style.size, style.spacing)

func moved(pose: Pose; x, y: float32): Vec2 =
  let dx = (x - pose.about.x) * pose.zoom
  let dy = (y - pose.about.y) * pose.zoom
  let (c, s) = (cos(pose.turn), sin(pose.turn))
  result = Vec2(x: pose.about.x + c * dx - s * dy,
    y: pose.about.y + s * dx + c * dy)

func isPlain(pose: Pose): bool = pose.turn == 0 and pose.zoom == 1

func cutOf(hud: Hud): Vec4 =
  Vec4(x: float32(hud.cutFirst), y: float32(hud.cutCount),
    z: float32(ord(hud.cutRule)), w: 0)

proc addPosed(r: var Renderer; hud: Hud; picture: PictureId; box: Rect;
    uv, a, b, c, how: Vec4) =
  ## A box where the pose puts it.
  var (box, how) = (box, how)
  if not hud.pose.isPlain:
    let zoom = hud.pose.zoom
    let middle = hud.pose.moved(box.x + box.w * 0.5, box.y + box.h * 0.5)
    box = rect(middle.x - box.w * zoom * 0.5, middle.y - box.h * zoom * 0.5,
      box.w * zoom, box.h * zoom)
    how.x *= zoom
    how.y *= zoom
    how.z += hud.pose.turn
  r.addBox(picture, hud.clip, [vec4(box.x, box.y, box.w, box.h), uv, a, b, c,
    how, hud.cutOf])

proc addLetters(r: var Renderer; hud: var Hud; text: string; x, y: float32;
    style: TextStyle; stroke: float32; color: Color) {.raises.} =
  let k = r.pixelsPerPoint
  let still = hud.pose.isPlain
  # Text that turns or grows takes the next of a few sizes and is fitted, so
  # that it isn't baked anew for every frame.
  var pixels = style.size * k * hud.pose.zoom
  if not still:
    var fair = 8'f32
    while fair < pixels: fair *= 1.25
    pixels = fair
  let size = clamp(int(pixels * 4 + 0.5), 4, 4095)
  let fit = if still: 1'f32 else: style.size * k * 4 / float32(size)
  let line = min(4095, int(stroke * k / fit * 4 + 0.5))
  var ink = vec(color)
  ink.w *= hud.opacity
  # Whole pixels keep the baseline sharp.
  let ascent = hud.faces.ascent(style.face) * style.size * k
  let base = if still: floor(y * k + 0.5) + ceil(ascent) else: y * k + ascent
  var pen = x * k
  var last = Rune(0)
  var isFirst = true
  for letter in runes(text):
    if not isFirst:
      pen += hud.faces.kern(style.face, last, letter) * style.size * k +
        style.spacing * k
    var whole = pen
    var step = 0
    if still:
      if size <= FineMost:
        whole = floor(pen)
        step = int((pen - whole) * float32(Steps) + 0.5)
        if step == Steps:
          step = 0
          whole += 1
      else: whole = floor(pen + 0.5)
    let g = glyphOf(r, hud, style.face, size, line, step, letter)
    if g.w > 0:
      let s: float32 = 1 / float32(SheetSize)
      r.addPosed(hud, hud.letters, rect((whole + float32(g.left) * fit) / k,
        (base + float32(g.top) * fit) / k, float32(g.w) * fit / k,
        float32(g.h) * fit / k),
        vec4(float32(g.x) * s, float32(g.y) * s, float32(g.x + g.w) * s,
        float32(g.y + g.h) * s), ink, ink, vec4(0, 0, 0, 0), vec4(0, 0, 0, 1))
    pen += hud.faces.advance(style.face, letter) * style.size * k
    last = letter
    isFirst = false

proc addText*(r: var Renderer; hud: var Hud; text: string; x, y: float32;
    style: TextStyle) {.raises.} =
  ## One line of text; `x` and `y` are its top left corner.
  if style.stroke > 0:
    addLetters(r, hud, text, x, y, style, style.stroke * 0.5,
      style.strokeColor)
  addLetters(r, hud, text, x, y, style, 0, style.color)

# -----------------------------------------------------------------------------
# Boxes and pictures

func faded(hud: Hud; color: Color): Vec4 =
  result = vec(color)
  result.w *= hud.opacity

proc addRect*(r: var Renderer; hud: Hud; box: Rect; top, bottom: Color;
    radius: float32 = 0; border = Border(); turn: float32 = 0;
    way = Down) =
  ## A rectangle that blends from `top` to `bottom`, or `Across` from left to
  ## right, with rounded corners and a border inside its edge. `turn` is in
  ## radians, about its middle.
  let across: float32 = if way == Across: 1 else: 0
  r.addPosed(hud, hud.letters, box, vec4(across, 0, 0, 0), hud.faded(top),
    hud.faded(bottom), hud.faded(border.color),
    vec4(radius, border.width, turn, 0))

proc addRect*(r: var Renderer; hud: Hud; box: Rect; color: Color;
    radius: float32 = 0; border = Border()) =
  r.addRect(hud, box, color, color, radius, border)

proc addPicture*(r: var Renderer; hud: Hud; picture: PictureId; box: Rect;
    uv = Vec4(x: 0, y: 0, z: 1, w: 1); tint: Color = colWhite;
    radius: float32 = 0; border = Border(); turn: float32 = 0) =
  ## Part `uv` (left, top, right, bottom in 0..1) of a picture.
  let ink = hud.faded(tint)
  r.addPosed(hud, picture, box, uv, ink, ink, hud.faded(border.color),
    vec4(radius, border.width, turn, 2))

proc addArc*(r: var Renderer; hud: Hud; middle: Vec2; inner, outer: float32;
    start, stop: float32; color: Color) =
  ## Part of a ring, or of a disc if `inner` is 0, clockwise from `start` to
  ## `stop` in turns from the top.
  if stop <= start or outer <= 0: return
  let ink = hud.faded(color)
  let around = min(1'f32, stop - start)
  # The box is turned to the arc's middle; `around * PI` lies to each side.
  r.addPosed(hud, hud.letters, rect(middle.x - outer, middle.y - outer,
    outer * 2, outer * 2), vec4(around * float32(PI), 0, 0, 0), ink, ink,
    vec4(0, 0, 0, 0), vec4(outer, outer - max(0'f32, inner),
    (start + around * 0.5) * float32(2 * PI), 3))

# -----------------------------------------------------------------------------
# Free shapes

proc addEdges(r: var Renderer; hud: Hud; points: openArray[Vec2];
    ends: openArray[int]; posed: bool; low, high: var Vec2) =
  ## Sends outlines, and says where they reach, in pixels.
  let k = r.pixelsPerPoint
  shrink r.outlined, 0
  for p in points:
    let q = if posed: hud.pose.moved(p.x, p.y) else: p
    add r.outlined, vec2(q.x * k, q.y * k)
  low = r.outlined[0]
  high = r.outlined[0]
  for p in r.outlined:
    low = vec2(min(low.x, p.x), min(low.y, p.y))
    high = vec2(max(high.x, p.x), max(high.y, p.y))
  var first = 0
  for n in 0..max(0, len(ends) - 1):
    let stop = if len(ends) > 0: ends[n] else: len(r.outlined)
    for i in first..<stop:
      let p = r.outlined[i]
      let q = r.outlined[if i + 1 < stop: i + 1 else: first]
      r.addHudEdge(vec4(p.x, p.y, q.x, q.y))
    first = stop

proc addShape*(r: var Renderer; hud: Hud; points: openArray[Vec2];
    color, other: Color; way = Down; ends: openArray[int] = [];
    rule = NonZero) =
  ## Fills outlines with smooth edges, blending from `color` to `other`.
  ## `ends` says after how many points each outline ends; empty for a single
  ## one. Every pixel in the shape's box looks at every edge, which is fine
  ## for hundreds of edges and not for thousands.
  if len(points) < 3: return
  var low, high = vec2(0, 0)
  let first = r.hudEdges
  r.addEdges(hud, points, ends, true, low, high)
  let count = r.hudEdges - first
  let k = r.pixelsPerPoint
  let across: float32 = if way == Across: 1 else: 0
  # A pixel more on each side has room for the soft edge.
  r.addBox(hud.letters, hud.clip, [vec4((low.x - 1) / k, (low.y - 1) / k,
    (high.x - low.x + 2) / k, (high.y - low.y + 2) / k),
    vec4(across, float32(first), float32(count), float32(ord(rule))),
    hud.faded(color), hud.faded(other), vec4(0, 0, 0, 0), vec4(0, 0, 0, 4),
    hud.cutOf])

proc addShape*(r: var Renderer; hud: Hud; points: openArray[Vec2];
    color: Color; ends: openArray[int] = []; rule = NonZero) =
  r.addShape(hud, points, color, color, Down, ends, rule)

proc addTriangle*(r: var Renderer; hud: Hud; a, b, c: Vec2; color: Color) =
  r.addShape(hud, [a, b, c], color)

proc clipTo*(r: var Renderer; hud: var Hud; points: openArray[Vec2];
    ends: openArray[int] = []; rule = NonZero) =
  ## Until `clipToAll`, draws only inside the outlines, with smooth edges, and
  ## inside `hud.clip`. Must end before the frame does; `hud.pose` doesn't
  ## move it.
  if len(points) < 3: return
  var low, high = vec2(0, 0)
  hud.cutFirst = r.hudEdges
  r.addEdges(hud, points, ends, false, low, high)
  hud.cutCount = r.hudEdges - hud.cutFirst
  hud.cutRule = rule

proc clipTo*(r: var Renderer; hud: var Hud; box: Rect; radius: float32) =
  ## The same, for a box with rounded corners.
  let radius = min(radius, min(box.w, box.h) * 0.5)
  let steps = clamp(int(sqrt(radius * r.pixelsPerPoint) * 2), 2, 24)
  var points: seq[Vec2] = @[]
  for corner in 0..3:
    let x = if corner == 0 or corner == 3: box.x + box.w - radius
      else: box.x + radius
    let y = if corner < 2: box.y + box.h - radius else: box.y + radius
    for i in 0..steps:
      let a = (float32(corner) + float32(i) / float32(steps)) *
        float32(PI / 2)
      add points, vec2(x + cos(a) * radius, y + sin(a) * radius)
  r.clipTo(hud, points)

proc clipToAll*(hud: var Hud) =
  ## Ends `clipTo`.
  hud.cutCount = 0
