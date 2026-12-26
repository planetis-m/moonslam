## Makes every model that comes from code. In `art/models` those are the heroes and
## what they throw, the items, the arena, the buildings, the crab and the moon, each with its
## coarser meshes in `art/cuts`; in `art/baked` the plants, what the crowd holds,
## what flies, Halley's scarf, a lump of stone, the coarsest spectator and the heroes
## on cardboard. Run it from the repository's root after a change to `models/`, to the arena, to a
## hero's body or to how it stands for its picture (`Front`).

import std/[dirs, files, paths, syncio]
import kit/[errors, sdl]
import ../core/kinds
import ../gfx/[plants, shapes]
import ../picture/[boards, creases]
import ../rig/[character, clips]
import models/[cutting, lettering, modelling, planting, trinkets, writing]
import models/arena/[around, crowd, field, little, moon, sails, stands, works]
import models/buildings/[core, lighthouses]
import models/creatures/crab
import models/heroes/[digby, digby_things, halley, khep, khep_ball, laika, laika_sputnik, mira,
  mira_things, moss, moss_things, newt, newt_things, nox, thump]
import models/items/[cactus, food, gadgets, outfit, parachute, piano, post, umbrella]
import reduce

const Art = path"art"

proc save(name, bytes: string) {.raises.} =
  writeFile(Art / path("baked/" & name & ".glb"), bytes)

proc bake(name: string; shape: Shape) {.raises.} =
  writeFile(Art / path("models/" & name & ".glb"), glb(shape))
  writeFile(Art / path("cuts/" & name & ".cut"), cutOf(shape, name))

proc bakeHeroes() {.raises.} =
  bake "heroes_digby.body", digbyBody()
  bake "heroes_digby.bit.shape", digbyBit()
  bake "heroes_digby.mound.shape", digbyMound()
  bake "heroes_halley.body", halleyBody()
  bake "heroes_khep.body", khepBody()
  bake "heroes_khep.ball.shape", khepBall()
  bake "heroes_laika.body", laikaBody()
  bake "heroes_laika.sputnik.shape", laikaSputnik()
  bake "heroes_mira.body", miraBody()
  bake "heroes_mira.bolt.shape", miraBolt()
  bake "heroes_mira.shard.shape", miraShard()
  bake "heroes_moss.body", mossBody()
  bake "heroes_moss.acorn.shape", mossAcorn()
  bake "heroes_moss.bird.shape", mossBird()
  bake "heroes_moss.bramble.shape", mossBramble()
  bake "heroes_moss.flower.shape", mossFlower()
  bake "heroes_moss.hedge.shape", mossHedge()
  bake "heroes_moss.oak.shape", mossOak()
  bake "heroes_moss.seed.shape", mossSeed()
  bake "heroes_newt.body", newtBody()
  bake "heroes_newt.apple.shape", newtApple()
  bake "heroes_newt.fall.shape", newtFall()
  bake "heroes_newt.pellet.shape", newtPellet()
  bake "heroes_newt.slab.shape", newtSlab()
  bake "heroes_nox.body", noxBody()
  bake "heroes_nox.crescent.shape", crescent()
  bake "heroes_thump.body", thumpBody()

proc bakeItems() {.raises.} =
  bake "items_backfire.shape", backfire()
  bake "items_biglunch.shape", bigLunch()
  bake "items_cactus.shape", cactusVest()
  bake "items_cactus.spine.shape", cactusSpine()
  bake "items_cardboard.shape", cardboardArmour()
  bake "items_doubletap.shape", doubleTap()
  bake "items_eviction.shape", evictionNotice()
  bake "items_eviction.boot.shape", evictionBoot()
  bake "items_glove.shape", glove()
  bake "items_glove.print.shape", glovePrint()
  bake "items_hottrail.shape", hotTrail()
  bake "items_leadboots.shape", leadBoots()
  bake "items_moonboots.shape", moonboots()
  bake "items_moonboots.print.shape", moonPrint()
  bake "items_parachute.shape", parachutePack()
  bake "items_parachute.canopy.shape", parachuteCanopy()
  bake "items_parachute.handle.shape", parachuteHandle()
  bake "items_piano.shape", piano()
  bake "items_piano.fall.shape", fallenPiano()
  bake "items_piano.lid.shape", pianoLid()
  bake "items_sender.shape", sender()
  bake "items_sender.letter.shape", senderLetter()
  bake "items_sender.mark.shape", senderMark()
  bake "items_skates.shape", jetSkates()
  bake "items_skates.flame.shape", skateFlame()
  bake "items_soup.shape", soupPot()
  bake "items_soup.bowl.shape", soupBowl()
  bake "items_straw.shape", straw()
  bake "items_superball.shape", superball()
  bake "items_superball.ball.shape", bouncingBall()
  bake "items_umbrella.shape", umbrella()
  bake "items_umbrella.open.shape", openUmbrella()

proc bakeScenery() {.raises.} =
  bake "render_arena_around.shape", around()
  bake "render_arena_coil.shape", coil()
  bake "render_arena_crowd.shape", spectator()
  bake "render_arena_east.shape", eastField()
  bake "render_arena_gong.shape", gong()
  bake "render_arena_guest.shape", guest()
  bake "render_arena_middle.shape", middleField()
  bake "render_arena_owl.shape", owl()
  bake "render_arena_petal.shape", petal()
  bake "render_arena_sails.shape", sails()
  bake "render_arena_slug.shape", slug()
  bake "render_arena_west.shape", westField()
  bake "render_arena_works.shape", worksShape()
  bake "render_buildings_core.shape", coreTower()
  bake "render_buildings_north.shape", northLighthouse()
  bake "render_buildings_south.shape", southLighthouse()
  bake "render_creatures_crab.shape", crab()
  bake "render_moon_moon.shape", moonShape()

proc bakeStands() {.raises.} =
  const Name = "render_arena_stands.shape"
  var stands = standsShape()
  var (body, hull) = parseCut(cutOf(stands, Name), stands.vertices.len)
  letter stands, body, hull
  writeFile(Art / path("models/" & Name & ".glb"), glb(stands))
  writeFile(Art / path("cuts/" & Name & ".cut"), cutBytes(body, hull))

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
  for folder in ["models", "cuts", "baked"]: createDir Art / path(folder)
  bakeHeroes()
  bakeItems()
  bakeScenery()
  bakeStands()
  let props = propShapes()
  for i, name in ["flag", "hoof", "lantern", "cup", "rest"]: save "crowd_" & name, glb(props[i])
  save planted(), Art / path"baked/arena.plants"
  save "life", glb(lifeShape())
  save "scarf", glb(scarfShape())
  save "lump", glb(lumpShape())
  var farthest = readModel(Art, "render_arena_crowd.shape")
  # From afar a body is 25 pixels tall; its hatching isn't seen any more.
  let few = reduce(farthest, farthest.triangles,
    Limits(few: 140, fine: 0.003, rough: 0.07, turn: 0.3))
  keepOnly farthest, few, few
  save "crowd_far", glb(farthest)
  bakeBoards()

try: main()
except ErrorCode as e: quit "bake_models: " & $e & ": " & $SDL_GetError()
