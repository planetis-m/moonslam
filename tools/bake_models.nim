## Makes the models that come from code: the plants, what the crowd holds, what flies, Halley's
## scarf, a lump of stone, the coarsest spectator and the heroes on cardboard, all
## in `art/baked`. The scoreboards' lettering goes into the stands' own model. Run
## it from the repository's root after a change to `models/`, to the arena, to a hero's body or to
## how it stands for its picture (`Front`). A new or changed file in `art/models`
## needs `tools/reduce` first.

import std/[dirs, files, paths, syncio]
import kit/[errors, sdl]
import ../core/kinds
import ../gfx/[plants, shapes]
import ../picture/[boards, creases]
import ../rig/[character, clips]
import models/[cutting, lettering, modelling, planting, trinkets, writing]
import reduce

const Art = path"art"

proc save(name, bytes: string) {.raises.} =
  writeFile(Art / path("baked/" & name & ".glb"), bytes)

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
    let body = readBody(Art, hero, models[hero].body)
    for torn in [false, true]:
      let b = cutBoard(hero, models[hero], body, torn)
      if abs(b.height - heightOf(hero)) > 0.001:
        quit "bake_models: set " & $hero & " to " & $b.height & " in `BoardHeights`"
      let name = boardName(hero, torn)
      save name & "_print", glb(b.print, b.printPen)
      save name & "_card", glb(b.card, b.cardPen)

proc main() {.raises.} =
  createDir Art / path"baked"
  let props = propShapes()
  for i, name in ["flag", "hoof", "lantern", "cup", "rest"]: save "crowd_" & name, glb(props[i])
  save planted(), Art / path"baked/arena.plants"
  save "life", glb(lifeShape())
  save "scarf", glb(scarfShape())
  save "lump", glb(lumpShape())
  var spectator = readModel(Art, "render_arena_crowd.shape")
  # From afar a body is 25 pixels tall; its hatching isn't seen any more.
  let few = reduce(spectator, spectator.triangles,
    Limits(few: 140, fine: 0.003, rough: 0.07, turn: 0.3))
  keepOnly spectator, few, few
  save "crowd_far", glb(spectator)
  bakeStands()
  bakeBoards()

try: main()
except ErrorCode as e: quit "bake_models: " & $e & ": " & $SDL_GetError()
