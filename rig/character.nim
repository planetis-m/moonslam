## One character of the game, posed anew every frame:
##
## ```nim
## let drum = heroModel(Thump)           # once; everyone who plays it shares it
## drum.loadMoves Thump, art             # before anybody is posed
## var c = initCharacter(Thump, drum, unit.id)
## if c.update(actor, bones):            # one matrix a bone, in the world
##   r.draw(figure, bones, c.performer.numbers)
## ```

import std/[paths, strutils, syncio]
import kit/geometry
import ../core/kinds
import heroes/[digby, halley, khep, laika, mira, moss, newt, nox, thump]
import actor, clips, figure, maths, model, moves, performer, pose, rigging

export kinds, moves, actor, performer, geometry, model
export khep_star

type
  HeroModels* = array[HeroKind, Model]

  Character* = object
    performer*: Performer
    case hero*: HeroKind       ## with what each hero's own code keeps
    of Digby: digby*: DigbyParts
    of Halley: halley*: HalleyParts
    of Khep: khep*: KhepParts
    of Laika: laika*: LaikaParts
    of Mira: mira*: MiraParts
    of Moss: moss*: MossParts
    of Newt: newt*: NewtParts
    of Nox: nox*: NoxParts
    of Thump: thump*: ThumpParts

proc shapeOf*(hero: HeroKind): FigureShape =
  case hero
  of Digby: DigbyShape
  of Halley: HalleyShape
  of Khep: KhepShape
  of Laika: LaikaShape
  of Mira: MiraShape
  of Moss: MossShape
  of Newt: NewtShape
  of Nox: NoxShape
  of Thump: ThumpShape

proc temperOf*(hero: HeroKind): Temper =
  case hero
  of Digby: DigbyTemper
  of Halley: HalleyTemper
  of Khep: KhepTemper
  of Laika: LaikaTemper
  of Mira: MiraTemper
  of Moss: MossTemper
  of Newt: NewtTemper
  of Nox: NoxTemper
  of Thump: ThumpTemper

func fileName*(hero: HeroKind): string = toLowerAscii($hero)
  ## Its name in files and for the tools.

proc clipFile*(hero: HeroKind; art: Path): Path = art / path"clips" / path(hero.fileName & ".clips")

proc heroModel*(hero: HeroKind): Model =
  ## The figure, which can't move yet.
  newModel(hero.shapeOf, hero.temperOf, ClipSet())

proc heroModels*(): HeroModels =
  [heroModel(Halley), heroModel(Thump), heroModel(Moss), heroModel(Digby), heroModel(Khep),
    heroModel(Laika), heroModel(Nox), heroModel(Mira), heroModel(Newt)]

proc loadMoves*(m: Model; hero: HeroKind; art: Path) {.raises.} =
  ## Reads the clips that `tools/bake_moves` made.
  m.clips = loadClips(hero.clipFile(art))

proc initCharacter*(hero: HeroKind; model: Model; seed: int): Character =
  ## `seed` tells apart those who play the same hero: the unit's id.
  let p = initPerformer(model, seed)
  case hero
  of Digby: Character(performer: p, hero: Digby, digby: initDigby())
  of Halley: Character(performer: p, hero: Halley, halley: initHalley())
  of Khep: Character(performer: p, hero: Khep, khep: initKhep())
  of Laika: Character(performer: p, hero: Laika, laika: initLaika(seed))
  of Mira: Character(performer: p, hero: Mira, mira: initMira())
  of Moss: Character(performer: p, hero: Moss, moss: initMoss(seed))
  of Newt: Character(performer: p, hero: Newt, newt: initNewt(seed))
  of Nox: Character(performer: p, hero: Nox, nox: initNox(seed))
  of Thump: Character(performer: p, hero: Thump, thump: initThump())

func bones*(c: Character): int = len(c.performer.puppet.rig.skeleton.order)

proc rule(c: var Character): (bool, Move) =
  case c.hero
  of Digby: result = c.performer.digbyRule(c.digby)
  of Halley: result = c.performer.halleyRule
  of Khep: result = c.performer.khepRule(c.khep)
  of Laika: result = c.performer.laikaRule(c.laika)
  of Mira: result = c.performer.miraRule(c.mira)
  of Moss: result = (false, None)
  of Newt: result = c.performer.newtRule(c.newt)
  of Nox: result = c.performer.noxRule(c.nox)
  of Thump: result = c.performer.thumpRule

proc bend(c: var Character) =
  case c.hero
  of Digby: digbyParts c.performer, c.digby
  of Halley: halleyParts c.performer, c.halley
  of Khep: khepParts c.performer, c.khep
  of Laika: laikaParts c.performer, c.laika
  of Mira: miraParts c.performer, c.mira
  of Moss: mossParts c.performer, c.moss
  of Newt: newtParts c.performer, c.newt
  of Nox: noxParts c.performer, c.nox
  of Thump: thumpParts c.performer, c.thump

func staysAs(c: Character; actor: Actor): bool = actor.dt == 0 and c.performer.isShown
  ## No time has passed: it is drawn once more as it was.

proc pose(c: var Character; actor: Actor): bool =
  var e = actor
  e.dt = min(e.dt, 0.1)
  result = c.performer.rises(e)
  c.performer.isShown = result
  if result:
    var (stands, floor) = (false, 0'f32)
    if c.hero == Khep: (stands, floor) = c.khep.khepFloor(e, c.performer.t + e.dt)
    elif c.hero == Newt and Hero1 in e.flags: (stands, floor) = (true, e.at.y)
    goes c.performer, e, stands, floor
    begins c.performer
    let (ruled, own) = c.rule
    does c.performer, ruled, own
    poses c.performer
    bend c

proc finish(c: var Character; bones: var openArray[Mat4]) =
  looks c.performer
  if c.hero == Thump: thumpNumbers c.performer
  else: plainNumbers c.performer
  squash c.performer
  write c.performer.puppet.rig, bones

proc update*(c: var Character; actor: Actor; bones: var openArray[Mat4]): bool =
  ## Goes on by `actor.dt` seconds and writes the bones, in the order of the
  ## model's file. Returns false when there is nothing to draw.
  if c.staysAs(actor):
    write c.performer.puppet.rig, bones
    return true
  result = c.pose(actor)
  if result: finish c, bones

# -----------------------------------------------------------------------------
# Mira's mirror image

proc initReflection*(owner: Character): Character =
  ## To be made when it appears.
  result = initCharacter(Mira, owner.performer.puppet.model, owner.performer.puppet.seedling)
  result.performer.now.time = owner.performer.now.time - 1 - min(0.1, owner.performer.actor.dt)

proc updateReflection*(c: var Character; owner: Character; actor: Actor; there: bool;
    bones: var openArray[Mat4]): bool =
  ## Like `update`, after the owner's. While the owner is `there`, on the
  ## pitch and to be seen, `actor` is hers with place, speed and facing
  ## turned round (see `mirrored`).
  if c.staysAs(actor):
    write c.performer.puppet.rig, bones
    return true
  result = c.pose(actor)
  if result:
    reflect c.performer, c.mira, owner.performer, owner.mira, there
    finish c, bones

proc mirrored*(owner: Actor): Actor =
  ## The same, half round the centre of the pitch.
  proc round(v: Vec3): Vec3 {.nimcall.} = vec3(-v.x, v.y, -v.z)
  result = owner
  result.at = round(owner.at)
  result.v = round(owner.v)
  result.face = round(owner.face)

proc jump*(c, twin: var Character; to: Vec3) =
  ## Before their updates: if Mira now stands where her image was, the two
  ## change bodies, so that neither flies across the pitch.
  if tradesPlaces(c.mira, twin.mira, to):
    trade c.performer, twin.performer
    swapPlaces c.mira, twin.mira
