## Which look draws what, every `case` from a kind to its hero's proc, and the
## frame's order. The looks themselves are in `heroes/`; what they are made of
## is in `effects`. A kind that nobody draws doesn't compile.
##
## ```nim
## # after each tick; `buildings` and `announcer` hear next
## views.take world, me, team; fx.hear views
## # once a frame
## views.between t, fx.seen
## camera.follow fx, views, dt, cursor
## fx.begin now, dt
## buildings.update fx
## fx.draw
## stadium.update stage, renderer, fx
## painter.paint r, fx                           # between the renderer's `begin` and `finish`
## ```

import std/[math, paths]
import kit/[ddcore, types]
import ../core/points
import ../game/[arena, defs, state]
import ../gfx/[lighting, looks, modelling, renderer, shapes]
import heroes/[digby, halley, khep, laika, mira, moss, newt, nox, thump]
import brushes, finale, hits, items, moonfx, paving, threats

type
  Painter* = object
    area, pop, bit, stroke, stain: EffectId
    prints: array[Print, EffectId]
    shapes: array[Model, ShapeId]
    looks: array[Model, LookId]
    joints: array[Model, int] ## bones, which nobody moves
    lump: ShapeId
    lumpLook: LookId
    stones: PavingStones

# From a kind to its look

proc show(fx: var Effects; e: Event) =
  case e.fx
  of CoreFallIn: fx.coreFallIn e
  of CoreImpact: fx.coreImpact e
  of CoreMoonDrop: fx.coreMoonDrop e
  of CorePopOut: fx.corePopOut e
  of CoreReturn:
    if not fx.itemSent(e): fx.coreReturn e
  of CoreSlam: fx.coreSlam e
  of CoreVent: fx.coreVent e
  of HalleyBend: fx.halleyBend e
  of HalleyDash: fx.halleyDash e
  of HalleyMount: fx.halleyMount e
  of HalleyShower: fx.halleyShower e
  of ThumpDunk: fx.thumpDunk e
  of ThumpFist: fx.thumpFist e
  of ThumpLand: fx.thumpLand e
  of MossAlarm: fx.mossAlarm e
  of MossBloom: fx.mossBloom e
  of MossBonk: fx.mossBonk e
  of MossBramble: fx.mossBramble e
  of MossHedge: fx.mossHedge e
  of MossMend: fx.mossMend e
  of MossSave: fx.mossSave e
  of MossSpin: fx.mossSpin e
  of MossTrample: fx.mossTrample e
  of DigbyBurst: fx.digbyBurst e
  of DigbyDive: fx.digbyDive e
  of DigbyDrill: fx.digbyDrill e
  of DigbyJab: fx.digbyJab e
  of DigbyOut: fx.digbyOut e
  of DigbyPop: fx.digbyPop e
  of KhepBump: fx.khepBump e
  of KhepBurst: fx.khepBurst e
  of KhepFlat: fx.khepFlat e
  of KhepGrow: fx.khepGrow e
  of KhepIgnite: fx.khepIgnite e
  of KhepKick: fx.khepKick e
  of KhepMerge: fx.khepMerge e
  of KhepMount: fx.khepMount e
  of KhepOff: fx.khepOff e
  of KhepShove: fx.khepShove e
  of KhepTurn: fx.khepTurn e
  of LaikaBoom: fx.laikaBoom e
  of LaikaFetch: fx.laikaFetch e
  of LaikaJet: fx.laikaJet e
  of LaikaLaunch: fx.laikaLaunch e
  of LaikaTow: fx.laikaTow e
  of LaikaZap: fx.laikaZap e
  of NoxClaw: fx.noxClaw e
  of NoxEclipse: fx.noxEclipse e
  of NoxLand: fx.noxLand e
  of NoxMark: fx.noxMark e
  of MiraCrack: fx.miraCrack e
  of MiraGlide: fx.miraGlide e
  of MiraShatter: fx.miraShatter e
  of MiraSwap: fx.miraSwap e
  of MiraTurn: discard # `miraFlip` has turned it already
  of NewtBonk: fx.newtBonk e
  of NewtBurst: fx.newtBurst e
  of NewtFloat: fx.newtFloat e
  of NewtLand: fx.newtLand e
  of NewtSlam: fx.newtSlam e
  of ItemBackfire: fx.itemBackfire e
  of ItemCactus: fx.itemCactus e
  of ItemCardboard: fx.itemCardboard e
  of ItemCardboardGone: fx.itemCardboardGone e
  of ItemDoubleTap: fx.itemDoubleTap e
  of ItemDoubleTapHit: fx.itemDoubleTapHit e
  of ItemEviction: fx.itemEviction e
  of ItemLeadBoots: fx.itemLeadBoots e
  of ItemMoonboots: fx.itemMoonboots e
  of ItemParachute: fx.itemParachute e
  of ItemPianoCrash: fx.itemPianoCrash e
  of ItemSender: fx.itemSender e
  of ItemSkatesBump: fx.itemSkatesBump e
  of ItemSoup: fx.itemSoup e
  of ItemStraw: fx.itemStraw e
  of ItemSuperball: fx.itemSuperball e
  of ItemUmbrella: fx.itemUmbrella e

proc showCast(fx: var Effects; e: Event) =
  if e.unit < 0: return
  case fx.seen.units[e.unit].hero
  of Halley: fx.halleyCast e
  of Thump: fx.thumpCast e
  of Moss: fx.mossCast e
  of Digby: fx.digbyCast e
  of Khep: fx.khepCast e
  of Laika: discard
  of Nox: fx.noxCast e
  of Mira: fx.miraCast e
  of Newt: fx.newtCast e

proc draw(fx: var Effects; wave: WaveSeen; gone: float32) =
  case wave.kind
  of ThumpBass, ThumpRing, ThumpFlop, ThumpTour: fx.thumpWave wave, gone

proc draw(fx: var Effects; zone: ZoneSeen; gone: float32) =
  case zone.kind
  of ThumpFlop: fx.thumpFlop zone, gone
  of CoreLanding: fx.coreLanding zone, gone
  of CoreShadow: fx.coreShadow zone, gone
  of CoreHole: fx.coreHole zone, gone
  of MossFlower: fx.mossFlower zone, gone
  of DigbyUp: fx.digbyUp zone, gone
  of DigbyGrab: fx.digbyGrab zone, gone
  of KhepSun: fx.khepSun zone, gone
  of LaikaCrash: fx.laikaCrash zone, gone
  of NoxPounce: fx.noxPounce zone, gone
  of MiraFlip: fx.miraFlip zone, gone
  of NewtBoom: fx.newtBoom zone, gone
  of NewtLetGo: fx.newtLetGo zone, gone
  of NewtFall: fx.newtFall zone, gone
  of ItemPiano: fx.itemPiano zone, gone
  of ItemParachuteSpot: fx.itemParachuteSpot zone, gone

proc draw(fx: var Effects; shot: ShotSeen; gone: float32) =
  case shot.kind
  of ThumpRipple: fx.thumpRipple shot, gone
  of HalleyBolt: fx.halleyBolt shot, gone
  of HalleyComet: fx.halleyComet shot, gone
  of MossAcorn: fx.mossAcorn shot, gone
  of MossSeed: fx.mossSeed shot, gone
  of DigbyBit: fx.digbyBit shot, gone
  of KhepBall: fx.khepBall shot, gone
  of LaikaRay: fx.laikaRay shot, gone
  of NoxCrescent: fx.noxCrescent shot, gone
  of MiraBolt: fx.miraBolt shot, gone
  of MiraShard: fx.miraShard shot, gone
  of NewtPellet: fx.newtPellet shot, gone
  of NewtApple: fx.newtApple shot, gone

proc draw(fx: var Effects; track: TrackSeen; gone: float32) =
  case track.kind
  of HalleyTrail: fx.halleyTrail track, gone
  of DigbyRidge: fx.digbyRidge track, gone
  of LaikaScorch: fx.laikaScorch track, gone
  of ItemHotTrail: fx.itemHotTrail track, gone

proc draw(fx: var Effects; wall: WallSeen; gone: float32) =
  case wall.kind
  of MossHedge: fx.mossHedge wall, gone

proc drawProp(fx: var Effects; prop: UnitSeen; gone: float32) =
  case prop.prop
  of DigbyBeam: fx.digbyBeam prop, gone
  of KhepBall: fx.khepBall prop, gone
  of LaikaSputnik: fx.laikaSputnik prop, gone
  of LaikaEcho: fx.laikaEcho prop, gone
  of MiraSelf: fx.miraSelf prop, gone
  of KhepStar, ItemCardboard: discard # `poses` draws them

proc draw(fx: var Effects; m: Moment; age: float32) =
  case m.kind
  of CoreSpikes: fx.drawSpikes m, age
  of CoreRocket: fx.coreRocket m, age
  of HalleyDash: fx.halleyDash m, age
  of HalleyShower: fx.halleyShower m, age
  of ThumpWindUp: fx.thumpWindUp m, age
  of ThumpLand: fx.thumpLand m, age
  of ThumpDunk: fx.thumpDunk m, age
  of MossWindUp: fx.mossWindUp m, age
  of MossBird: fx.mossBird m, age
  of MossHedge: fx.mossHedge m, age
  of MossBramble: fx.mossBramble m, age
  of DigbyJab: fx.digbyJab m, age
  of DigbyBit: fx.digbyBit m, age
  of DigbyPop: fx.digbyPop m, age
  of DigbyDive: fx.digbyDive m, age
  of DigbyUp: fx.digbyUp m, age
  of DigbyBurst: fx.digbyBurst m, age
  of DigbyWhirl: fx.digbyWhirl m, age
  of DigbyTunnel: fx.digbyTunnel m, age
  of DigbyDrill: fx.digbyDrill m, age
  of DigbyOut: fx.digbyOut m, age
  of KhepWindUp: fx.khepWindUp m, age
  of KhepPrint: fx.khepPrint m, age
  of KhepShove: fx.khepShove m, age
  of KhepBump: fx.khepBump m, age
  of KhepTurn: fx.khepTurn m, age
  of KhepSize: fx.khepSize m, age
  of KhepFlat: fx.khepFlat m, age
  of KhepIgnite: fx.khepIgnite m, age
  of LaikaLaunch: fx.laikaLaunch m, age
  of LaikaFetch: fx.laikaFetch m, age
  of LaikaZap: fx.laikaZap m, age
  of LaikaTow: fx.laikaTow m, age
  of LaikaCrash: fx.laikaCrash m, age
  of NoxWindUp: fx.noxWindUp m, age
  of NoxClaw: fx.noxClaw m, age
  of NoxLand: fx.noxLand m, age
  of NoxMark: fx.noxMark m, age
  of NoxEclipse: fx.noxEclipse m, age
  of MiraApart: fx.miraApart m, age
  of MiraCrack: fx.miraCrack m, age
  of MiraShatter: fx.miraShatter m, age
  of MiraSwap: fx.miraSwap m, age
  of MiraGlide: fx.miraGlide m, age
  of MiraTurn: fx.miraTurn m, age
  of NewtBonk: fx.newtBonk m, age
  of NewtLetGo: fx.newtLetGo m, age
  of ItemBackfire: fx.itemBackfire m, age
  of ItemPianoCrash: fx.itemPianoCrash m, age
  of ItemEviction: fx.itemEviction m, age
  of ItemStraw: fx.itemStraw m, age
  of ItemUmbrella: fx.itemUmbrella m, age
  of ItemParachute: fx.itemParachute m, age
  of ItemRipCord: fx.itemRipCord m, age
  of ItemSender: fx.itemSender m, age
  of ItemSent: fx.itemSent m, age
  of ItemCactus: fx.itemCactus m, age
  of ItemMoonboots: fx.itemMoonboots m, age
  of ItemSoup: fx.itemSoup m, age
  of ItemGlovePrint: fx.itemGlovePrint m, age
  of HitFall: fx.hitFall m, age

proc drawSelf(fx: var Effects; u: UnitId) =
  case fx.seen.units[u].hero
  of Thump: discard
  of Halley: fx.halleySelf u
  of Moss: fx.mossSelf u
  of Digby: fx.digbySelf u
  of Khep: fx.khepSelf u
  of Laika: fx.laikaSelf u
  of Nox: fx.noxSelf u
  of Mira: fx.miraSelf u
  of Newt: fx.newtSelf u

proc forget(fx: var Effects; u: UnitId) =
  ## A hero out of sight leaves nothing that could tell on them.
  case fx.seen.units[u].hero
  of Thump: discard
  of Halley: fx.halley[u] = HalleyKept()
  of Moss: fx.moss[u] = MossKept()
  of Digby: fx.digby[u] = DigbyKept()
  of Khep: fx.khep[u] = KhepKept()
  of Laika: fx.laika[u] = LaikaKept()
  of Nox: fx.nox[u] = NoxKept()
  of Mira: discard
  of Newt: fx.newt[u] = NewtKept()

# The frame's order

proc hear*(fx: var Effects; v: Views) =
  ## After each tick: starts what has happened, and keeps what has ended.
  fx.seen.me = v.now.me
  fx.seen.team = v.now.team
  for u in 0..<MaxUnits:
    fx.seen.units[u].team = v.now.units[u].team
    fx.seen.units[u].hero = v.now.units[u].hero
  let ends = fx.now + EndFor
  for i in 0..<v.was.waves.len:
    if find(v.now.waves, v.was.waves.items[i].handle) < 0:
      fx.goneWaves.add Gone[WaveSeen](it: v.was.waves.items[i], since: fx.now), ends
  for i in 0..<v.was.zones.len:
    if find(v.now.zones, v.was.zones.items[i].handle) < 0:
      fx.goneZones.add Gone[ZoneSeen](it: v.was.zones.items[i], since: fx.now), ends
  for i in 0..<v.was.shots.len:
    if find(v.now.shots, v.was.shots.items[i].handle) < 0:
      fx.goneShots.add Gone[ShotSeen](it: v.was.shots.items[i], since: fx.now), ends
  for i in 0..<v.was.tracks.len:
    if find(v.now.tracks, v.was.tracks.items[i].handle) < 0:
      fx.goneTracks.add Gone[TrackSeen](it: v.was.tracks.items[i], since: fx.now), ends
  for i in 0..<v.was.walls.len:
    if find(v.now.walls, v.was.walls.items[i].handle) < 0:
      fx.goneWalls.add Gone[WallSeen](it: v.was.walls.items[i], since: fx.now), ends
  for u in FirstProp..<MaxUnits:
    if v.was.units[u].isSeen and (not v.now.units[u].isSeen or
        v.now.units[u].handle != v.was.units[u].handle):
      fx.goneProps.add Gone[UnitSeen](it: v.was.units[u], since: fx.now), ends
  for i in 0..<v.now.events.len:
    let e = v.now.events.items[i]
    case e.kind
    of FxShown: fx.show e
    of HasCast: fx.showCast e
    of CastStopped: fx.dropCharge UnitId(e.unit)
    of ShotBounced: fx.bounced e
    of ShotEnded: fx.ended e
    of MoonSoon, MoonTurned, MoonHit, MoonFlipped, MoonThudded, MoonFedUp, GoalSaved,
        PostRung, CoreSlammed, CrabsTurned, RopeTaken: fx.moonHears e
    of DawnBroke, MatchOver:
      fx.moonHears e
      fx.hitsHear e
    of UnitHit, HitBlocked, Healed, ShotBanked, CastRefused, Attacked, Airborne, Teleported,
        WaveCleared, Hopped, HeroFalling, HeroKilled, CardTaken, Squeezed: fx.hitsHear e
    fx.threatsHear e
    fx.hearItems e

proc drawGone(fx: var Effects) =
  for i in 0..<fx.goneWaves.len:
    if fx.now < fx.goneWaves.ends[i]:
      let gone = fx.goneWaves.items[i]
      fx.draw gone.it, (fx.now - gone.since) / EndFor
  for i in 0..<fx.goneZones.len:
    if fx.now < fx.goneZones.ends[i]:
      let gone = fx.goneZones.items[i]
      fx.draw gone.it, (fx.now - gone.since) / EndFor
  for i in 0..<fx.goneShots.len:
    if fx.now < fx.goneShots.ends[i]:
      let gone = fx.goneShots.items[i]
      fx.draw gone.it, (fx.now - gone.since) / EndFor
  for i in 0..<fx.goneTracks.len:
    if fx.now < fx.goneTracks.ends[i]:
      let gone = fx.goneTracks.items[i]
      fx.draw gone.it, (fx.now - gone.since) / EndFor
  for i in 0..<fx.goneWalls.len:
    if fx.now < fx.goneWalls.ends[i]:
      let gone = fx.goneWalls.items[i]
      fx.draw gone.it, (fx.now - gone.since) / EndFor
  for i in 0..<fx.goneProps.len:
    if fx.now < fx.goneProps.ends[i]:
      let gone = fx.goneProps.items[i]
      if not gone.it.isPaper: fx.drawProp gone.it, (fx.now - gone.since) / EndFor

proc draw*(fx: var Effects) =
  ## Fills `frame`. Bodies are posed already, so that a hand's place is known.
  for i in 0..<fx.seen.zones.len:
    let zone = fx.seen.zones.items[i]
    fx.draw zone, 0
  for i in 0..<fx.seen.waves.len:
    let wave = fx.seen.waves.items[i]
    fx.draw wave, 0
  for i in 0..<fx.seen.shots.len:
    let shot = fx.seen.shots.items[i]
    fx.draw shot, 0
  for i in 0..<fx.seen.tracks.len:
    let track = fx.seen.tracks.items[i]
    fx.draw track, 0
  for i in 0..<fx.seen.walls.len:
    let wall = fx.seen.walls.items[i]
    fx.draw wall, 0
  for u in FirstProp..<MaxUnits:
    if fx.seen.units[u].isSeen and not fx.seen.units[u].isPaper:
      let prop = fx.seen.units[u]
      fx.drawProp prop, 0
  for u in 0..<MaxHeroes:
    if fx.seen.units[u].isSeen and fx.seen.units[u].alive: fx.drawSelf u
    else: fx.forget u
  fx.drawItems
  fx.drawGone
  fx.moonSelf
  fx.celebrate
  fx.drawSigns
  fx.drawThreats
  for i in 0..<fx.moments.len:
    if fx.now < fx.moments.ends[i]:
      let m = fx.moments.items[i]
      fx.draw m, fx.now - m.born
  fx.drawLasting
  for i in 0..<fx.ribbons.len:
    if fx.ribbons[i].len > 1: fx.drawRibbon i
  for i in 0..<fx.lights.len:
    if fx.now < fx.lights.ends[i]:
      let light = fx.lights.items[i]
      let t = (fx.now - light.born) / light.dur
      fx.glow light.at, light.reach * (0.7 + 0.3 * min(1'f32, t * 6)), light.color,
        light.power * (1 - t * t)

# Lumps of stone

proc lumpShape(): Shape =
  ## An uneven stone with twenty flat sides.
  const Faces = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10,
    2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6,
    2, 10, 8, 6, 7, 9, 8, 1]
  const G: float32 = 1.618034
  let corners = [vec3(-1, G, 0), vec3(1, G, 0), vec3(-1, -G, 0), vec3(1, -G, 0),
    vec3(0, -1, G), vec3(0, 1, G), vec3(0, -1, -G), vec3(0, 1, -G), vec3(G, 0, -1),
    vec3(G, 0, 1), vec3(-G, 0, -1), vec3(-G, 0, 1)]
  proc uneven(p: Vec3): Vec3 {.nimcall.} =
    let q = upright(p) * 0.5
    func whole(x: float32): float32 {.nimcall.} = floor(x * 50 + 0.5)
    result = q * (0.86 + 0.3 * abs(sin(whole(q.x) * 12.9 + whole(q.y) * 78.2 +
      whole(q.z) * 37.7)))
  var places, normals: seq[Vec3] = @[]
  var triangles: seq[uint32] = @[]
  for i in 0..<Faces.len div 3:
    let side = [uneven(corners[Faces[i * 3]]), uneven(corners[Faces[i * 3 + 1]]),
      uneven(corners[Faces[i * 3 + 2]])]
    let normal = upright(cross(side[1] - side[0], side[2] - side[0]))
    for k in 0..2:
      triangles.add uint32(places.len)
      places.add side[k]
      normals.add normal
  result = plainShape(places, normals, triangles)

proc placeOf(lump: Lump; age, left: float32): Mat4 =
  ## Thrown, turned about its axis, and shrinking at the end.
  var j = 3
  while j > 0 and lump.legs[j].since > age: dec j
  let leg = lump.legs[j]
  let t = if j == 3: 0'f32 else: age - leg.since
  let angle = if j == 3: 0'f32 else: leg.turn + leg.spin * t - lump.legs[3].turn
  let size = lump.size * min(1'f32, 0.4 + age * 14) * smooth(left / 0.3)
  let c = cos(angle)
  let s = sin(angle)
  proc turned(v, axis: Vec3; c, s: float32): Vec3 {.nimcall.} =
    let along = (v.x * axis.x + v.y * axis.y + v.z * axis.z) * (1 - c)
    result = v * c + cross(axis, v) * s + axis * along
  let x = turned(vec3(cos(lump.rest), 0, -sin(lump.rest)), lump.axis, c, s) * size
  let y = turned(vec3(0, 1, 0), lump.axis, c, s) * (size * 0.78)
  let z = turned(vec3(sin(lump.rest), 0, cos(lump.rest)), lump.axis, c, s) * (size * 0.86)
  let p = leg.p + leg.v * t
  result = Mat4(m: [[x.x, x.y, x.z, 0], [y.x, y.y, y.z, 0], [z.x, z.y, z.z, 0],
    [p.x, p.y - 3.5 * t * t, p.z, 1]])

# To the renderer

func materialOf(model: Model): Material =
  case model
  of DigbyBit: result = Bit
  of DigbyMound: result = Mound
  of Model.KhepBall: result = KhepBall
  of Model.LaikaSputnik: result = Sputnik
  of Model.MiraShard, Model.MiraBolt: result = Shard
  of Model.MossAcorn: result = Acorn
  of Model.MossBird: result = Bird
  of Model.MossBramble: result = Bramble
  of Model.MossFlower: result = Flower
  of Model.MossHedge: result = Hedge
  of MossOak: result = Oak
  of Model.MossSeed: result = Seed
  of Model.NewtApple, Model.NewtFall, Model.NewtPellet: result = Apple
  of NewtSlab: result = Pebble
  of Model.NoxCrescent: result = Crescent
  of SuperballBall: result = BouncyBall
  of PianoFall: result = FallenPiano
  of PianoLid: result = FallenLid
  of EvictionPaper: result = Notice
  of EvictionBoot: result = KickBoot
  of SenderLetter: result = FlyingLetter
  of SenderMark: result = LetterSeal
  of UmbrellaOpen: result = OpenUmbrella
  of ParachuteCanopy: result = Canopy
  of ParachuteHandle: result = RipCord
  of CactusSpine: result = FlyingSpine
  of MoonbootsPrint: result = GoldenPrint
  of Model.GlovePrint: result = PalmPrint
  of SoupBowl: result = FlyingBowl
  of SkatesFlame: result = JetFlame

proc standWalls(r: var Renderer) =
  ## What figures can stand behind for good, a little lower than it is.
  proc add(r: var Renderer; a, b: Point; radius: float32; height: float64) {.nimcall.} =
    r.walls.add Blocker(a: a, b: b, radius: float64(radius), height: height)
  r.walls.shrink 0
  for i in 0..<TheArena.walls.len:
    let wall = TheArena.walls[i]
    r.add wall.a, wall.b, wall.r, 2.6
  for i in 0..<TheArena.gongs.len:
    let gong = TheArena.gongs[i]
    r.add gong.a, gong.a, gong.r, 2.9
  for i in 0..<TheArena.edges.len:
    let edge = TheArena.edges[i]
    r.add edge.a - edge.normal, edge.b - edge.normal, 1, 2.6
  for team in 0..1:
    r.add Cores[team], Cores[team], CoreRadius + 0.2, 9
    for i in 0..1: r.add Lighthouses[team][i], Lighthouses[team][i], LighthouseRadius + 0.2, 9

proc openPainter*(r: var Renderer; art: Path): Painter {.raises.} =
  ## Once, while the game loads. `art` holds `models` and `cuts`.
  r.standWalls
  result = Painter(area: r.openEffect("area", 6), stroke: r.openEffect("stroke", 7),
    pop: r.openEffect("pop", 6), bit: r.openEffect("bit", 5), stain: r.openEffect("decal", 4),
    lump: r.openShape(lumpShape()),
    lumpLook: r.openLook(lookOf(Lump)), prints: default(array[Print, EffectId]),
    shapes: default(array[Model, ShapeId]), looks: default(array[Model, LookId]),
    joints: default(array[Model, int]), stones: r.openPavingStones)
  r.prepare result.lumpLook, skinned = false
  for print in Print:
    result.prints[print] = r.openEffect($print, rowsOf(print))
  for model in Model:
    let shape = readShape(art / path("models/" & $model & ".shape.glb"),
      art / path("cuts/" & $model & ".shape.cut"))
    result.joints[model] = shape.bones.len
    result.shapes[model] = r.openShape(shape)
    result.looks[model] = r.openLook(lookOf(materialOf(model)))
    r.prepare result.looks[model], skinned = shape.skinning.len > 0

proc paintThings(p: Painter; r: var Renderer; fx: Effects) {.raises.} =
  const Resting: array[17, Mat4] = [Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity,
    Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity,
    Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity,
    Mat4Identity]
  for i in 0..<fx.frame.things.len:
    let thing = fx.frame.things.items[i]
    r.draw Figure(shape: p.shapes[thing.model], look: p.looks[thing.model], place: thing.place,
      team: thing.team, shadow: thing.shadow, flash: thing.flash, drawn: thing.drawn),
      Resting.toOpenArray(0, p.joints[thing.model] - 1),
      thing.numbers.toOpenArray(0, thing.count - 1)
  for i in 0..<fx.frame.pavings.len: r.draw p.stones, fx.frame.pavings.items[i]
  for i in 0..<fx.lumps.len:
    if fx.now < fx.lumps.ends[i]:
      let place = placeOf(fx.lumps.items[i], fx.now - fx.lumps.items[i].born,
        fx.lumps.ends[i] - fx.now)
      r.draw Figure(shape: p.lump, look: p.lumpLook, place: place), [],
        [vec(fx.lumps.items[i].light), vec(fx.lumps.items[i].shade)]

proc paintPrint(p: Painter; r: var Renderer; fx: Effects; print: Print) =
  let layer = if print in AirPrints: EffectLayer.Air else: Ground
  r.addEffects layer, p.prints[print], fx.frame.prints[print],
    fx.frame.prints[print].len div rowsOf(print)

proc paint*(p: Painter; r: var Renderer; fx: Effects) {.raises.} =
  ## Adds this frame's effects, later ones over earlier ones. Call it before
  ## the light is worked out: effects shine too.
  for i in 0..<fx.frame.glows.len:
    r.lighting.glow fx.frame.glows.items[i].at, fx.frame.glows.items[i].radius,
      fx.frame.glows.items[i].color, fx.frame.glows.items[i].strength
  for i in 0..<fx.frame.holes.len:
    let hole = fx.frame.holes.items[i]
    if hole.half > 0: r.openFloor hole.p, hole.dir, hole.start, hole.finish, hole.half
    else: r.openFloor hole.p, hole.r
  for i in 0..<fx.seen.walls.len:
    let wall = fx.seen.walls.items[i]
    if wall.wait <= 0:
      r.hide Blocker(a: wall.a, b: wall.b, radius: float64(wall.half),
        height: if fx.isFoe(wall.team): 2.5 else: 1.4) # friends' are cut low
  if fx.frame.sweep.isOn:
    r.lighting.sweepFrom fx.frame.sweep.p, float64(fx.frame.sweep.r)
  p.paintThings r, fx
  for i in 0..<fx.frame.stains.len: r.addEffect Ground, p.stain, fx.frame.stains.items[i]
  for rank in Rank:
    for i in 0..<fx.frame.areas[rank].len:
      r.addEffect Ground, p.area, fx.frame.areas[rank].items[i]
  for print in Print:
    if print notin AirPrints: p.paintPrint r, fx, print
  for i in 0..<fx.frame.strokes.len:
    r.addEffect Air, p.stroke, fx.frame.strokes.items[i]
  for i in 0..<fx.bursts.len:
    if fx.now < fx.bursts.ends[i]: r.addEffect Air, p.pop, fx.bursts.items[i]
  for i in 0..<fx.frame.held.len: r.addEffect Air, p.pop, fx.frame.held.items[i]
  for i in 0..<fx.bits.len:
    if fx.now < fx.bits.ends[i]: r.addEffect Air, p.bit, fx.bits.items[i]
  for print in AirPrints: p.paintPrint r, fx, print
