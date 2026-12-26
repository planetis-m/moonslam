## The mouse pointers: an arrow to press things with, a ring to aim with. The
## system moves them, so they never lag behind the hand. `tools/bake_pointers`
## draws them.

import std/paths
import kit/sdl

const
  Sharpest* = 3               ## pixels in a point, in the largest picture

type
  PointerKind* {.pure.} = enum
    Arrow, Ring

  Pointer* = object
    kind*: PointerKind        ## the one that shows
    cursors*: array[PointerKind, nil ptr SDL_Cursor] ## `SDL_Quit` frees them

const
  Spots: array[PointerKind, cint] = [3, 16] ## where they point, from the left and the top

func fileOf*(kind: PointerKind; scale: int): string =
  "art/pointers/" & $kind & $scale & ".png"

proc load(folder: Path; kind: PointerKind; scale: int): nil ptr SDL_Surface =
  var file = $(folder / path(fileOf(kind, scale)))
  result = SDL_LoadPNG(file.toCString)

proc openPointer*(folder: Path): Pointer =
  ## Shows the arrow. Without its picture the system's own one stays.
  result = Pointer(kind: Arrow)
  for kind in PointerKind:
    let picture = load(folder, kind, 1)
    for scale in 2..Sharpest:
      let larger = load(folder, kind, scale)
      discard SDL_AddSurfaceAlternateImage(picture, larger)
      SDL_DestroySurface larger
    result.cursors[kind] = SDL_CreateColorCursor(picture, Spots[kind], Spots[kind])
    SDL_DestroySurface picture
  discard SDL_SetCursor(result.cursors[Arrow])

proc show*(p: var Pointer; kind: PointerKind) =
  if kind != p.kind: discard SDL_SetCursor(p.cursors[kind])
  p.kind = kind
