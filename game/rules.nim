## Every `case` from a kind to the proc that knows what it does. The systems in
## `field`, `turn`, `day` and `step` call these at the moments their names say;
## what the kinds have in common has happened by then.
##
## Pools are given by place: `i` is an index into `w.shots`, `w.zones`, ...

import heroes/[digby, halley, khep, laika, mira, moss, newt, nox, thump]
import defs, items, spawn, state

# Heroes

proc enters*(w: var World; h: HeroId) =
  ## A hero joins.
  if w.heroes[h].kind == Digby: enterDigby w, h

proc cancel*(w: var World; h: HeroId; cut: Cut) =
  ## Cleans up after what the hero was doing. When `Held`, the throw, shove, vent or
  ## hole has already begun: only end a motion that is still the hero's own `Carried`.
  case w.heroes[h].kind
  of Halley: w.cancelHalley(h, cut)
  of Thump: w.cancelThump(h, cut)
  of Moss: cancelMoss w, h
  of Digby: w.cancelDigby(h, cut)
  of Khep: w.cancelKhep(h, cut)
  of Laika: w.cancelLaika(h, cut)
  of Nox: w.cancelNox(h, cut)
  of Mira: w.cancelMira(h, cut)
  of Newt: w.cancelNewt(h, cut)

proc cancelStopped(w: var World; h: HeroId) =
  ## If `interrupt` has stopped the hero.
  if h in w.stopped:
    excl w.stopped, h
    cancel w, h, Held

proc ticks*(w: var World; h: HeroId) =
  ## At the start of the hero's turn, also in the sky.
  cancelStopped w, h # before a new cast begins
  case w.heroes[h].kind
  of Halley: tickHalley w, h
  of Thump: tickThump w, h
  of Moss: tickMoss w, h
  of Digby: tickDigby w, h
  of Khep: tickKhep w, h
  of Laika: tickLaika w, h
  of Nox: tickNox w, h
  of Mira: tickMira w, h
  of Newt: tickNewt w, h
  itemsTick w, h

func canUse*(w: World; h: HeroId; slot: Slot; aim: Point): bool =
  ## What an ability needs besides being ready.
  result = true
  if w.heroes[h].kind == Digby:
    case slot
    of Q: result = w.canDrill h
    of R: result = w.canGrab(h, aim)
    of Basic, Space: discard

proc windsUp*(w: var World; h: HeroId; slot: Slot; aim: Point; origin: Origin) =
  case w.heroes[h].kind
  of Thump:
    if slot == R: w.startTour(h, origin)
  of Moss:
    if slot == R: w.startHedge(h, aim)
  of Digby:
    if slot == R: w.startGrab(h, aim, origin)
  of Khep:
    if slot == Q: w.startKick(h, aim)
  of Halley, Laika, Nox, Mira, Newt: discard

proc strikes*(w: var World; h: HeroId; target: MaybeUnit; at: Point; origin: Origin) =
  ## A basic attack, at `at` or at a target.
  case w.heroes[h].kind
  of Halley: w.strikeHalley(h, target, at, origin)
  of Thump: w.strikeThump(h, target, at, origin)
  of Mira: w.strikeMira(h, target, at, origin)
  of Newt: w.strikeNewt(h, target, at, origin)
  of Moss, Digby, Khep, Laika, Nox: w.swing(h, target, at, origin)

proc uses*(w: var World; h: HeroId; slot: Slot; aim: Point; origin: Origin) =
  ## An ability after its windup, or an item's copy of one.
  case w.heroes[h].kind
  of Halley:
    case slot
    of Q: w.castComet(h, aim, origin)
    of Space: w.catchRide(h, aim)
    of R: startShower w, h
    of Basic: discard
  of Thump:
    case slot
    of Q: w.castBass(h, aim, origin)
    of Space: w.castFlop(h, aim, origin)
    of R: castTour w, h
    of Basic: discard
  of Moss:
    case slot
    of Q: w.castSeed(h, aim, origin)
    of Space: w.castSpin(h, aim, origin)
    of R: castHedge w, h
    of Basic: discard
  of Digby:
    case slot
    of Q: w.castDrill(h, aim, origin)
    of Space: castDig w, h
    of R: w.castGrab(h, aim, origin)
    of Basic: discard
  of Khep:
    case slot
    of Q: w.kickBall(h, aim, origin)
    of Space: hopOn w, h
    of R: w.ignite(h, origin)
    of Basic: discard
  of Laika:
    case slot
    of Q: w.castSputnik(h, aim, origin)
    of Space: w.castJet(h, aim, origin)
    of R: w.castHome(h, aim, origin)
    of Basic: discard
  of Nox:
    case slot
    of Q: w.castCrescent(h, aim, origin)
    of Space: w.castPounce(h, aim, origin)
    of R: castEclipse w, h
    of Basic: discard
  of Mira:
    case slot
    of Q: w.castShards(h, aim, origin)
    of Space: w.castTrade(h, aim, origin)
    of R: w.castFlip(h, origin)
    of Basic: discard
  of Newt:
    case slot
    of Q: w.rollApple(h, aim, origin)
    of Space: startFloat w, h
    of R: w.letGoOfAll(h, aim, origin)
    of Basic: discard

proc usesAgain*(w: var World; h: HeroId; again: Again; aim: Point) =
  ## The second press of a key.
  case again
  of Nothing: discard
  of HalleyBend: w.bendComets(h, aim)
  of HalleyJumpOff: leaveRide w, h
  of DigbyRise: rise w, h
  of KhepCallBack: callBack w, h
  of KhepHopOff: w.hopOff(h, aim)
  of MiraTradeBack: tradeBack w, h
  of NewtLight: lightApples w, h

proc lands*(w: var World; u: UnitId; landing: Landing; origin: Origin) =
  ## A flight has come to its end. `FromSky` belongs to `turn`.
  case landing
  of Nothing, FromSky: discard
  of IntoHole: popOut w, u
  of ThumpFlop: w.flopLands(asHero(u), origin)
  of DigbyTrip: w.tripLands(u, origin)
  of NoxPounce: pounceLands w, asHero(u)

# Shots

proc shotStarts*(w: var World; i: ShotId) =
  ## In the tick after it was shot, before it flies.
  itemsOnShot w, i

proc shotFlies*(w: var World; i: ShotId) =
  ## Each tick before it moves.
  case w.shots.items[i].kind
  of ThumpRipple, DigbyBit: letHop w, i
  of KhepBall: ballFlies w, i
  of LaikaRay: rayFlies w, i
  of NewtPellet: pelletFlies w, i
  of NewtApple: appleFlies w, i
  of HalleyBolt, HalleyComet, MossAcorn, MossSeed, NoxCrescent, MiraBolt, MiraShard: discard

proc shotHits*(w: var World; i: ShotId; u: UnitId) =
  ## After its damage has landed, with the slow or hold it carries. It then ends
  ## unless it `pierces`.
  case w.shots.items[i].kind
  of MossSeed: w.seedHits(i, u)
  of DigbyBit: w.drillHits(i, u)
  of KhepBall: w.ballHits(i, u)
  of NoxCrescent: w.crescentHits(i, u)
  of MiraShard: w.shardHits(i, u)
  of HalleyBolt, HalleyComet, ThumpRipple, MossAcorn, LaikaRay, MiraBolt, NewtPellet,
      NewtApple: discard

func meetsFriends*(kind: ShotKind): bool = kind == MossSeed

proc shotMeets*(w: var World; i: ShotId; friend: UnitId) =
  if w.shots.items[i].kind == MossSeed: w.seedMeets(i, friend)

proc shotBounces*(w: var World; i: ShotId) =
  case w.shots.items[i].kind
  of KhepBall: ballBounces w, i
  of NewtApple: appleBounces w, i
  of HalleyBolt, HalleyComet, ThumpRipple, MossAcorn, MossSeed, DigbyBit, LaikaRay,
      NoxCrescent, MiraBolt, MiraShard, NewtPellet: discard
  itemsOnBounce w, i

proc shotEnds*(w: var World; i: ShotId; fate: ShotFate) =
  case w.shots.items[i].kind
  of HalleyComet: cometEnds w, i
  of KhepBall: w.ballEnds(i, fate)
  of NewtApple: appleEnds w, i
  of HalleyBolt, ThumpRipple, MossAcorn, MossSeed, DigbyBit, LaikaRay, NoxCrescent,
      MiraBolt, MiraShard, NewtPellet: discard

# Waves

proc waveRuns*(w: var World; i: WaveId) =
  ## Each tick after its front has moved.
  if w.waves.items[i].kind == ThumpBass: bassRuns w, i

proc waveHits*(w: var World; i: WaveId; u: UnitId) =
  case w.waves.items[i].kind
  of ThumpBass: w.bassHits(i, u)
  of ThumpRing: w.ringHits(i, u)
  of ThumpFlop: w.flopHits(i, u)
  of ThumpTour: w.tourHits(i, u)

# Zones and tracks

proc zoneArms*(w: var World; i: ZoneId; inside: Bits) =
  case w.zones.items[i].kind
  of LaikaCrash: w.crashes(i, inside)
  of NoxPounce: w.pounceArms(i, inside)
  of MiraFlip: flipArms w, i
  of NewtBoom: w.fuseArms(i, inside)
  of NewtLetGo: w.liftArms(i, inside)
  of NewtFall: w.fallArms(i, inside)
  of ItemPiano: w.pianoArms(i, inside)
  of CoreLanding, CoreShadow, CoreHole, ThumpFlop, MossFlower, DigbyUp, DigbyGrab,
      KhepSun, ItemParachuteSpot: discard

proc zoneTicks*(w: var World; i: ZoneId; inside: Bits) =
  case w.zones.items[i].kind
  of CoreHole: w.holeTicks(i, inside)
  of MossFlower: w.flowerTicks(i, inside)
  of KhepSun: w.sunTicks(i, inside)
  of LaikaCrash: w.crashes(i, inside)
  of NewtLetGo: w.liftTicks(i, inside)
  of CoreLanding, CoreShadow, ThumpFlop, DigbyUp, DigbyGrab, NoxPounce, MiraFlip, NewtBoom,
      NewtFall, ItemPiano, ItemParachuteSpot: discard

proc trackTicks*(w: var World; i: TrackId; on: Bits) =
  case w.tracks.items[i].kind
  of HalleyTrail: w.trailTicks(i, on)
  of LaikaScorch: w.scorchTicks(i, on)
  of ItemHotTrail: w.hotTrailTicks(i, on)
  of DigbyRidge: discard

# Props

proc propTicks*(w: var World; i: PropId) =
  case w.props.items[i].kind
  of DigbyBeam: lampTicks w, i
  of KhepBall: ballRolls w, i
  of KhepStar: starRolls w, i
  of LaikaSputnik, LaikaEcho: satelliteTicks w, i
  of MiraSelf: imageTicks w, i
  of ItemCardboard: copyTicks w, i

proc propHurt(w: var World; i: PropId; hit: Hit) =
  case w.props.items[i].kind
  of MiraSelf: w.imageHurt(i, hit)
  of ItemCardboard: w.copyHurt(i, hit)
  of DigbyBeam, KhepBall, KhepStar, LaikaSputnik, LaikaEcho: discard

proc propEnds*(w: var World; i: PropId; isTorn: bool) =
  ## Its time is up or, `isTorn`, somebody has destroyed it.
  if w.props.items[i].kind == ItemCardboard: w.copyEnds(i, isTorn)

# What hits cause

proc takesDown(w: var World; h: HeroId) =
  if w.heroes[h].kind == Nox: rearm w, h

proc afterHit(w: var World; hit: Hit) =
  let u = hit.target
  case w.units[u].kind
  of HeroUnit:
    if hit.felled:
      let h = asHero(u)
      w.cancel(h, Felled)
      let killer = w.knockOuts[h].killer
      let helpers = w.knockOuts[h].helpers
      if killer.isHero: takesDown w, killer
      for friend in helpers: takesDown w, asHero(friend)
  of PropUnit:
    let i = asProp(u)
    w.propHurt(i, hit)
    if hit.felled: w.propEnds(i, true)
  of MoonUnit, LighthouseUnit, CoreUnit, CrabUnit: discard
  let by = hit.origin.unit
  if by.isHero and not hit.secondary:
    case w.heroes[by].kind
    of Digby: w.countJab(by, hit)
    of Nox: w.spendAmbush(by, hit)
    of Halley, Thump, Moss, Khep, Laika, Mira, Newt: discard
  itemsAfterHit w, hit

proc settle*(w: var World) =
  ## What interruptions cause, then what hits do, in the order they landed. The
  ## hits this adds have their turn too; `World.hits` being full ends any chain.
  for h in 0..<MaxHeroes: cancelStopped w, h
  while w.settled < w.hits.len:
    let hit = w.hits.items[w.settled]
    inc w.settled
    afterHit w, hit
