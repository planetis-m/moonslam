## Pictures of a hero in hero select from all around, for whoever judges a move:
## eight moments beside each other, and below each other how the player sees them,
## then from the front, the right, the back and the left.
##
##   turnaround FILE.png HERO FROM STEP [HIGH TALL]
##   turnaround out.png Halley 3.3 4
##   turnaround feet.png Halley 4 20 0.3 1.3
##
## The first moment is FROM seconds after the hero is chosen, the others STEP
## frames of a 60th second apart; landing and tricks come at their time. A picture
## shows TALL metres around a place HIGH metres above the feet; without them, the
## whole hero.
##
## Run it with SDL_VIDEO_DRIVER=offscreen from the game's folder.

import std/[cmdline, math, paths, syncio]
import kit/[geometry, sdl, types]
import ../core/[kinds, points, pools]
import ../game/defs
import ../gfx
import ../app/[picture, porch]
import staging

const
  Cell = 360                   ## pixels of a picture's side
  Columns = 8
  Rows = 5
  Width = Cell * Columns
  Dt: float32 = 1 / 60
  Fov: float32 = 30
  Raised: float32 = 0.15       ## how far the eye looks down
  Square = Room(width: float32(Cell), height: float32(Cell))

proc heroOf(name: string): HeroKind =
  for hero in HeroKind:
    if $hero == name: return hero
  quit "no such hero: " & name

proc copy(sheet: var seq[uint8]; pixels: seq[uint8]; column, row: int) =
  for y in 0..<Cell:
    let to = ((row * Cell + y) * Width + column * Cell) * 4
    for i in 0..<Cell * 4: sheet[to + i] = pixels[y * Cell * 4 + i]

proc main() {.raises.} =
  if paramCount() != 4 and paramCount() != 6: quit "turnaround FILE.png HERO FROM STEP [HIGH TALL]"
  let hero = heroOf(paramStr(2))
  let first = int(numberOf(paramStr(3)) / Dt + 0.5)
  let step = max(1, int(numberOf(paramStr(4))))
  let whole = heights()[hero]
  let high = if paramCount() == 6: numberOf(paramStr(5)) else: whole / 2
  let tall = if paramCount() == 6: numberOf(paramStr(6)) else: whole * 1.4
  if not SDL_Init(SDL_INIT_VIDEO): raise Failure
  var r = openRenderer(Cell, Cell, path"gfx/shaders/spv")
  apply r, Middling, 1.5, 1
  let p = newPicture(path"art")
  restart p, Nobody, NoTeam, 1, 5
  takeNobody p
  while not p.isOpen: openNext p, r, path"art"
  dry p
  var stand = Stand(isClose: true)
  show stand, hero
  var sheet = newSeq[uint8](Width * Rows * Cell * 4)
  for frame in 0..first + step * (Columns - 1):
    beginStill p, Dt
    p.bodies.isPosing = true
    fill stand, Dt, p.fx.seen
    showOff stand, p.fx[]
    p.fx.eye = stand.look(Dt, whole, true, Square)
    p.fx.focus = PorchFocus
    finish p, r, Middling
    let isTaken = frame >= first and (frame - first) mod step == 0
    let one = p.fx.seen.units[0]
    let ahead = vec3(one.face.x, Raised, one.face.z)
    let right = vec3(-one.face.z, Raised, one.face.x)
    let back = vec3(-one.face.x, Raised, -one.face.z)
    let left = vec3(one.face.z, Raised, -one.face.x)
    let middle = vec3(one.p.x, one.h + high, one.p.z)
    let ways = [normalize(p.fx.eye.at - middle), ahead, right, back, left]
    let away = tall / (2 * tan(Fov * Pi / 360))
    if isTaken:
      for row in 0..<Rows:
        p.fx.eye = lookingAt(middle + ways[row] * away, middle, Fov, 1)
        # once more, for what the renderer smooths from picture to picture
        begin r
        draw p, r
        finish r, p.fx.eye, float64(Dt)
        begin r
        draw p, r
        copy sheet, r.finishAndRead(p.fx.eye, float64(Dt)), (frame - first) div step, row
    else:
      begin r
      draw p, r
      finish r, p.fx.eye, float64(Dt)
  saveSolid paramStr(1), sheet, Width, Rows * Cell
  close r
  SDL_Quit()

try: main()
except ErrorCode as e: quit "turnaround: " & $e & " " & $SDL_GetError()
