## Typefaces and how wide their text is. Needs no renderer, so screens can be
## laid out without one.

import std/[paths, tables, unicode]
import kit/[font, sdl, types]
import kit/ffi/ttf
import bindings

type
  Face* = distinct int
    ## A typeface in `Faces`.

  Metrics = object
    ascent, height: float32   ## of letters one point high
    advances: Table[uint32, float32]
    kerns: Table[uint64, float32]

  Faces* = ref object
    fonts: seq[Font]
    metrics: seq[Metrics]

const
  Reference = 1000            ## the size letters are measured at

proc newFaces*(): Faces = Faces(fonts: @[], metrics: @[])

proc rest(font: Font) =
  font.size = float32(Reference)
  font.outline = 0

proc openFace*(faces: Faces; files: openArray[Path]): Face {.raises.} =
  ## Opens a font; later files fill in letters that the first one lacks. Each
  ## weight is a file of its own.
  let font = openFont(files, float32(Reference))
  # Letters keep their shape and their width, as in browsers.
  font.hinting = Hinting.None
  result = Face(faces.fonts.len)
  faces.fonts.add font
  faces.metrics.add Metrics(
    ascent: float32(TTF_GetFontAscent(handle(font))) / float32(Reference),
    height: float32(TTF_GetFontHeight(handle(font))) / float32(Reference),
    advances: initTable[uint32, float32](), kerns: initTable[uint64, float32]())

proc close*(faces: Faces) =
  for i in 0..<faces.fonts.len: close(faces.fonts[i])
  faces.fonts.shrink 0
  faces.metrics.shrink 0

proc ascent*(faces: Faces; face: Face): float32 =
  ## From a line's top to its baseline, for letters one point high.
  faces.metrics[int(face)].ascent

proc height*(faces: Faces; face: Face): float32 =
  ## From line to line, for letters one point high.
  faces.metrics[int(face)].height

proc advance*(faces: Faces; face: Face; letter: Rune): float32 =
  ## How far the pen moves for a letter one point high.
  let i = int(face)
  if faces.metrics[i].advances.hasKey(uint32(letter)):
    result = faces.metrics[i].advances.getOrDefault(uint32(letter), 0'f32)
  else:
    var left, right, low, high, advance = cint(0)
    discard TTF_GetGlyphMetrics(handle(faces.fonts[i]), uint32(letter),
      addr left, addr right, addr low, addr high, addr advance)
    result = float32(advance) / float32(Reference)
    faces.metrics[i].advances[uint32(letter)] = result

proc shapedWidth(font: Font; text: string): int =
  var w, h = cint(0)
  var text = text
  discard TTF_GetStringSize(handle(font), toCString(text), csize_t(0), addr w,
    addr h)
  result = int(w)

proc kern*(faces: Faces; face: Face; a, b: Rune): float32 =
  ## What the pen moves more, or less, between two letters one point high.
  let i = int(face)
  let key = (uint64(a) shl 32) or uint64(b)
  if faces.metrics[i].kerns.hasKey(key):
    result = faces.metrics[i].kerns.getOrDefault(key, 0'f32)
  else:
    # The font keeps its kerning where only shaping finds it, so compare
    # words; the upright sides of H keep the ends out of it.
    let font = faces.fonts[i]
    result = float32(shapedWidth(font, "H" & $a & $b & "H") -
      shapedWidth(font, "H" & $a & "H") - shapedWidth(font, "H" & $b & "H") +
      shapedWidth(font, "HH")) / float32(Reference)
    faces.metrics[i].kerns[key] = result

proc measure*(faces: Faces; face: Face; text: string; size: float32;
    spacing: float32 = 0): float32 =
  ## The width of one line of text. `spacing` is extra room between letters.
  result = 0
  var last = Rune(0)
  var isFirst = true
  for letter in runes(text):
    if not isFirst:
      result += faces.kern(face, last, letter) * size + spacing
    result += faces.advance(face, letter) * size
    last = letter
    isFirst = false

proc bakeAt*(faces: Faces; face: Face; size: float32; outline: int;
    letter: Rune; ascent, left: var int): nil ptr SDL_Surface =
  ## A letter in white, `size` pixels high; nil for a blank. Its pen starts
  ## `left` pixels from the picture's left edge and its baseline is `ascent`
  ## below the top.
  let font = faces.fonts[int(face)]
  font.size = size
  var l, right, low, high, advance = cint(0)
  discard TTF_GetGlyphMetrics(handle(font), uint32(letter), addr l, addr right,
    addr low, addr high, addr advance)
  # Before the outline, which SDL_ttf would count twice.
  ascent = int(TTF_GetFontAscent(handle(font))) + outline
  font.outline = outline
  result = if right > l: font.bake($letter) else: nil
  # SDL_ttf starts the picture at the pen, or further left for a letter that
  # reaches behind it, and puts the outline around that.
  left = outline - min(0, int(l))
  font.rest()
