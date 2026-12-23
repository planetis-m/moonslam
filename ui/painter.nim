## Shows a `Canvas` with the renderer's flat layer, and holds the portraits.

import std/[math, paths, syncio]
import kit/[image, types]
import ../game/defs
import ../gfx/[hud, renderer]
import ../gfx/decoding
import canvas

const
  Sizes = 3                   ## 192, 96 and 48 pixels
  Frames = ord(high(ComicFrame)) + 1

type
  Painter* = object
    hud: Hud
    portraits: array[HeroKind, array[Sizes, PictureId]]
    art: Path
    comic: array[ComicFrame, array[2, PictureId]] ## whole, and half as large
    comicSizes: array[ComicFrame, float32] ## their widths
    cardSize: float32
    cards: array[ItemKind, array[2, PictureId]] ## the same
    opened: int               ## how many of the comic's frames and the cards there are

proc halve(pixels: var seq[uint32]; width, height: int) =
  ## In place: a pixel is read before anything is written over it.
  let half = width div 2
  for y in 0..<height div 2:
    for x in 0..<half:
      var sum = [0'u32, 0'u32, 0'u32]
      var alpha: uint32 = 0
      for k in 0..3:
        let p = pixels[(y * 2 + k div 2) * width + x * 2 + k mod 2]
        let a = p shr 24
        for i in 0..2: sum[i] += ((p shr uint32(i * 8)) and 0xFF) * a
        alpha += a
      # Weighted by opacity, so that clear pixels don't darken the edge.
      var made = (alpha div 4) shl 24
      if alpha > 0:
        for i in 0..2: made = made or ((sum[i] div alpha) shl uint32(i * 8))
      pixels[y * half + x] = made

proc openPortrait(p: var Painter; r: var Renderer; hero: HeroKind; file: Path) {.raises.} =
  var picture = decodeImage(readNeeded(file))
  var size = picture.width
  if picture.height == size and size mod 4 == 0:
    var pixels = newSeq[uint32](size * size)
    copyMem(addr pixels[0], picture.pixels, size * size * 4)
    for i in 0..<Sizes:
      p.portraits[hero][i] = r.openPicture(size, size, addr pixels[0])
      pixels.halve size, size
      size = size div 2
  close(picture)

proc openHalved(r: var Renderer; file: Path; wide: var float32): array[2, PictureId] {.raises.} =
  ## A picture whole and half as large, and its width.
  var picture = decodeImage(readNeeded(file))
  let width = picture.width
  let height = picture.height
  var pixels = newSeq[uint32](width * height)
  copyMem(addr pixels[0], picture.pixels, width * height * 4)
  close(picture)
  wide = float32(width)
  result = default(array[2, PictureId])
  result[0] = r.openPicture(width, height, addr pixels[0])
  pixels.halve width, height
  result[1] = r.openPicture(width div 2, height div 2, addr pixels[0])

proc openNext(p: var Painter; r: var Renderer) {.raises.} =
  ## Opens one more picture of the comic, or of the cards after it.
  if p.opened < Frames:
    let frame = ComicFrame(p.opened)
    p.comic[frame] = r.openHalved(p.art / path("comic") / path($frame & ".png"),
      p.comicSizes[frame])
  else:
    let item = ItemKind(p.opened - Frames)
    p.cards[item] = r.openHalved(p.art / path("cards") / path($item & ".png"), p.cardSize)
  inc p.opened

proc openPainter*(r: var Renderer; c: Canvas; art: Path): Painter {.raises.} =
  const Names: array[HeroKind, string] = ["halley", "thump", "moss", "digby", "khep", "laika",
    "nox", "mira", "newt"]
  result = Painter(hud: openHud(r, c.faces), art: art)
  for hero in HeroKind:
    result.openPortrait(r, hero, art / path("faces") / path(Names[hero] & ".png"))

proc close*(p: var Painter) = close(p.hud)

proc showText(p: var Painter; r: var Renderer; c: Canvas; one: Command) {.raises.} =
  # Text that grows is baked at its real size and scaled about its left end.
  let size = one.box.h / one.zoom
  let at = vec2(one.box.x, one.box.y + one.box.h * Middle).turned(one.about, one.lean)
  if one.zoom != 1 or one.lean != 0:
    p.hud.pose = Pose(about: at, turn: one.lean, zoom: one.zoom)
  let face = c.weights[one.weight]
  r.addText(p.hud, one.text, at.x, at.y - c.faces.ascent(face) * size,
    TextStyle(face: face, size: size, color: one.color, stroke: one.line / one.zoom,
    strokeColor: one.edge))
  p.hud.pose = Pose()

proc show*(p: var Painter; r: var Renderer; c: Canvas) {.raises.} =
  ## Adds everything on the canvas to the renderer's frame.
  # One a frame, while the game loads: the window needn't wait for them.
  if p.opened <= Frames + ord(high(ItemKind)): p.openNext r
  let k = r.pixelsPerPoint
  for i in 0..<c.commands.len:
    let kind = c.commands[i].kind
    p.hud.clip = c.commands[i].clip
    p.hud.opacity = c.commands[i].opacity
    let box = c.commands[i].box
    case kind
    of Box:
      var placed = box
      if c.commands[i].turn == 0 and c.commands[i].radius == 0:
        # Whole pixels for straight edges; at least one wide.
        let x = floor(box.x * k + 0.5)
        let y = floor(box.y * k + 0.5)
        placed = rect(x / k, y / k, max(1'f32, floor((box.x + box.w) * k + 0.5) - x) / k,
          max(1'f32, floor((box.y + box.h) * k + 0.5) - y) / k)
      r.addRect(p.hud, placed, c.commands[i].color, c.commands[i].color, c.commands[i].radius,
        Border(width: c.commands[i].line, color: c.commands[i].edge), c.commands[i].turn)
    of Arc:
      r.addArc(p.hud, vec2(box.x, box.y), box.w, box.h, c.commands[i].start, c.commands[i].stop,
        c.commands[i].color)
    of Shape:
      let first = c.commands[i].first
      let firstEnd = c.commands[i].firstEnd
      r.addShape(p.hud, c.points.toOpenArray(first, first + c.commands[i].count - 1),
        c.commands[i].color, c.ends.toOpenArray(firstEnd, firstEnd + c.commands[i].ends - 1),
        if c.commands[i].isEvenOdd: EvenOdd else: NonZero)
    of Text: p.showText(r, c, c.commands[i])
    of Face:
      let hero = c.commands[i].hero
      # Round ones show the face only, without the shoulders.
      let isRound = c.commands[i].radius > 0
      let shown = box.w * k * (if isRound: 1.3'f32 else: 1'f32)
      let size = if shown > 96: 0 elif shown > 48: 1 else: 2
      let long = max(box.w, box.h)
      let part = box.w / long / 2
      p.hud.pose = Pose(about: c.commands[i].about, turn: c.commands[i].lean)
      r.addPicture(p.hud, p.portraits[hero][size], box,
        if isRound: vec4(0.12, 0.06, 0.88, 0.82)
        else: vec4(0.5'f32 - part, 0, 0.5'f32 + part, box.h / long),
        c.commands[i].color, c.commands[i].radius)
      p.hud.pose = Pose()
    of Picture:
      let frame = c.commands[i].frame
      if ord(frame) < p.opened:
        let size = if box.w * k > p.comicSizes[frame] * 0.6: 0 else: 1
        r.addPicture(p.hud, p.comic[frame][size], box, tint = c.commands[i].color)
    of Card:
      let item = c.commands[i].item
      if Frames + ord(item) < p.opened:
        p.hud.pose = Pose(about: c.commands[i].about, turn: c.commands[i].lean)
        let size = if box.w * k > p.cardSize * 0.6: 0 else: 1
        r.addPicture(p.hud, p.cards[item][size], box, tint = c.commands[i].color)
        p.hud.pose = Pose()
  p.hud.clip = Rect()
  p.hud.opacity = 1
