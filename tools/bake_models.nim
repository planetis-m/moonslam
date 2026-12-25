## Makes the models that come from code: what the crowd holds, what flies, Halley's
## scarf, a lump of stone, the coarsest spectator and the heroes on cardboard, all
## in `art/baked`. The scoreboards' lettering goes into the stands' own model. Run
## it from the repository's root after a change to `models/`, to a hero's body or to
## how it stands for its picture (`Front`); it takes a second or two.

import std/[dirs, files, paths, syncio]
import kit/[errors, sdl]
import ../core/kinds
import ../gfx/shapes
import ../picture/[boards, creases]
import ../rig/[character, clips]
import models/[cutting, lettering, modelling, trinkets, writing]
import reduce

const Art = path"art"

proc save(name, bytes: string) {.raises.} =
  writeFile(Art / path("baked/" & name & ".glb"), bytes)

proc read(name: string): Shape {.raises.} =
  readShape(Art / path("models/" & name & ".glb"), Art / path("cuts/" & name & ".cut"))

proc bakeStands() {.raises.} =
  let model = Art / path"models/render_arena_stands.shape.glb"
  let cut = Art / path"cuts/render_arena_stands.shape.cut"
  var stands = readShape(model)
  var (body, hull) = parseCut(readFile(cut), stands.vertices.len)
  rename stands, body, hull
  writeFile(model, glb(stands))
  writeFile(cut, cutBytes(body, hull))

proc bakeBoards() {.raises.} =
  var models = heroModels()
  for hero in HeroKind:
    loadMoves models[hero], hero, Art
    var body = read("heroes_" & hero.fileName & ".body")
    crease body, models[hero].body
    for torn in [false, true]:
      let b = cutBoard(hero, models[hero], body, torn)
      let name = "board_" & hero.fileName & (if torn: "_torn" else: "")
      save name & "_print", glb(b.print, b.printPen)
      save name & "_card", glb(b.card, b.cardPen)
      if not torn: echo hero, "'s picture is ", b.height, " m high, in `BoardHeights` ", heightOf(hero)

proc main() {.raises.} =
  createDir Art / path"baked"
  let props = propShapes()
  for i, name in ["flag", "hoof", "lantern", "cup", "rest"]: save "crowd_" & name, glb(props[i])
  save "life", glb(lifeShape())
  save "scarf", glb(scarfShape())
  save "lump", glb(lumpShape())
  var spectator = read("render_arena_crowd.shape")
  # From afar a body is 25 pixels tall; its hatching isn't seen any more.
  let few = reduce(spectator, spectator.triangles,
    Limits(few: 140, fine: 0.003, rough: 0.07, turn: 0.3))
  keepOnly spectator, few, few
  save "crowd_far", glb(spectator)
  bakeStands()
  bakeBoards()

try: main()
except ErrorCode as e: quit "bake_models: " & $e & ": " & $SDL_GetError()
