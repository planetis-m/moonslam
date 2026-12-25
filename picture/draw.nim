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
import kit/geometry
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
  of CoreFallIn: coreFallIn fx, e
  of CoreImpact: coreImpact fx, e
  of CoreMoonDrop: coreMoonDrop fx, e
  of CorePopOut: corePopOut fx, e
  of CoreReturn:
    if not fx.itemSent(e): coreReturn fx, e
  of CoreSlam: coreSlam fx, e
  of CoreVent: coreVent fx, e
  of HalleyBend: halleyBend fx, e
  of HalleyDash: halleyDash fx, e
  of HalleyMount: halleyMount fx, e
  of HalleyShower: halleyShower fx, e
  of ThumpDunk: thumpDunk fx, e
  of ThumpFist: thumpFist fx, e
  of ThumpLand: thumpLand fx, e
  of MossAlarm: mossAlarm fx, e
  of MossBloom: mossBloom fx, e
  of MossBonk: mossBonk fx, e
  of MossBramble: mossBramble fx, e
  of MossHedge: mossHedge fx, e
  of MossMend: mossMend fx, e
  of MossSave: mossSave fx, e
  of MossSpin: mossSpin fx, e
  of MossTrample: mossTrample fx, e
  of DigbyBurst: digbyBurst fx, e
  of DigbyDive: digbyDive fx, e
  of DigbyDrill: digbyDrill fx, e
  of DigbyJab: digbyJab fx, e
  of DigbyOut: digbyOut fx, e
  of DigbyPop: digbyPop fx, e
  of KhepBump: khepBump fx, e
  of KhepBurst: khepBurst fx, e
  of KhepFlat: khepFlat fx, e
  of KhepGrow: khepGrow fx, e
  of KhepIgnite: khepIgnite fx, e
  of KhepKick: khepKick fx, e
  of KhepMerge: khepMerge fx, e
  of KhepMount: khepMount fx, e
  of KhepOff: khepOff fx, e
  of KhepShove: khepShove fx, e
  of KhepTurn: khepTurn fx, e
  of LaikaBoom: laikaBoom fx, e
  of LaikaFetch: laikaFetch fx, e
  of LaikaJet: laikaJet fx, e
  of LaikaLaunch: laikaLaunch fx, e
  of LaikaTow: laikaTow fx, e
  of LaikaZap: laikaZap fx, e
  of NoxClaw: noxClaw fx, e
  of NoxEclipse: noxEclipse fx, e
  of NoxLand: noxLand fx, e
  of NoxMark: noxMark fx, e
  of MiraCrack: miraCrack fx, e
  of MiraGlide: miraGlide fx, e
  of MiraShatter: miraShatter fx, e
  of MiraSwap: miraSwap fx, e
  of MiraTurn: discard # `miraFlip` has turned it already
  of NewtBonk: newtBonk fx, e
  of NewtBurst: newtBurst fx, e
  of NewtFloat: newtFloat fx, e
  of NewtLand: newtLand fx, e
  of NewtSlam: newtSlam fx, e
  of ItemBackfire: itemBackfire fx, e
  of ItemCactus: itemCactus fx, e
  of ItemCardboard: itemCardboard fx, e
  of ItemCardboardGone: itemCardboardGone fx, e
  of ItemDoubleTap: itemDoubleTap fx, e
  of ItemDoubleTapHit: itemDoubleTapHit fx, e
  of ItemEviction: itemEviction fx, e
  of ItemLeadBoots: itemLeadBoots fx, e
  of ItemMoonboots: itemMoonboots fx, e
  of ItemParachute: itemParachute fx, e
  of ItemPianoCrash: itemPianoCrash fx, e
  of ItemSender: itemSender fx, e
  of ItemSkatesBump: itemSkatesBump fx, e
  of ItemSoup: itemSoup fx, e
  of ItemStraw: itemStraw fx, e
  of ItemSuperball: itemSuperball fx, e
  of ItemUmbrella: itemUmbrella fx, e

proc showCast(fx: var Effects; e: Event) =
  if e.unit < 0: return
  case fx.seen.units[e.unit].hero
  of Halley: halleyCast fx, e
  of Thump: thumpCast fx, e
  of Moss: mossCast fx, e
  of Digby: digbyCast fx, e
  of Khep: khepCast fx, e
  of Laika: discard
  of Nox: noxCast fx, e
  of Mira: miraCast fx, e
  of Newt: newtCast fx, e

proc draw(fx: var Effects; wave: WaveSeen; gone: float32) =
  case wave.kind
  of ThumpBass, ThumpRing, ThumpFlop, ThumpTour: thumpWave fx, wave, gone

proc draw(fx: var Effects; zone: ZoneSeen; gone: float32) =
  case zone.kind
  of ThumpFlop: thumpFlop fx, zone, gone
  of CoreLanding: coreLanding fx, zone, gone
  of CoreShadow: coreShadow fx, zone, gone
  of CoreHole: coreHole fx, zone, gone
  of MossFlower: mossFlower fx, zone, gone
  of DigbyUp: digbyUp fx, zone, gone
  of DigbyGrab: digbyGrab fx, zone, gone
  of KhepSun: khepSun fx, zone, gone
  of LaikaCrash: laikaCrash fx, zone, gone
  of NoxPounce: noxPounce fx, zone, gone
  of MiraFlip: miraFlip fx, zone, gone
  of NewtBoom: newtBoom fx, zone, gone
  of NewtLetGo: newtLetGo fx, zone, gone
  of NewtFall: newtFall fx, zone, gone
  of ItemPiano: itemPiano fx, zone, gone
  of ItemParachuteSpot: itemParachuteSpot fx, zone, gone

proc draw(fx: var Effects; shot: ShotSeen; gone: float32) =
  case shot.kind
  of ThumpRipple: thumpRipple fx, shot, gone
  of HalleyBolt: halleyBolt fx, shot, gone
  of HalleyComet: halleyComet fx, shot, gone
  of MossAcorn: mossAcorn fx, shot, gone
  of MossSeed: mossSeed fx, shot, gone
  of DigbyBit: digbyBit fx, shot, gone
  of KhepBall: khepBall fx, shot, gone
  of LaikaRay: laikaRay fx, shot, gone
  of NoxCrescent: noxCrescent fx, shot, gone
  of MiraBolt: miraBolt fx, shot, gone
  of MiraShard: miraShard fx, shot, gone
  of NewtPellet: newtPellet fx, shot, gone
  of NewtApple: newtApple fx, shot, gone

proc draw(fx: var Effects; track: TrackSeen; gone: float32) =
  case track.kind
  of HalleyTrail: halleyTrail fx, track, gone
  of DigbyRidge: digbyRidge fx, track, gone
  of LaikaScorch: laikaScorch fx, track, gone
  of ItemHotTrail: itemHotTrail fx, track, gone

proc draw(fx: var Effects; wall: WallSeen; gone: float32) =
  case wall.kind
  of MossHedge: mossHedge fx, wall, gone

proc drawProp(fx: var Effects; prop: UnitSeen; gone: float32) =
  case prop.prop
  of DigbyBeam: digbyBeam fx, prop, gone
  of KhepBall: khepBall fx, prop, gone
  of LaikaSputnik: laikaSputnik fx, prop, gone
  of LaikaEcho: laikaEcho fx, prop, gone
  of MiraSelf: miraSelf fx, prop, gone
  of KhepStar, ItemCardboard: discard # `poses` draws them

proc draw(fx: var Effects; m: Moment; age: float32) =
  case m.kind
  of CoreSpikes: drawSpikes fx, m, age
  of CoreRocket: coreRocket fx, m, age
  of HalleyDash: halleyDash fx, m, age
  of HalleyShower: halleyShower fx, m, age
  of ThumpWindUp: thumpWindUp fx, m, age
  of ThumpLand: thumpLand fx, m, age
  of ThumpDunk: thumpDunk fx, m, age
  of MossWindUp: mossWindUp fx, m, age
  of MossBird: mossBird fx, m, age
  of MossHedge: mossHedge fx, m, age
  of MossBramble: mossBramble fx, m, age
  of DigbyJab: digbyJab fx, m, age
  of DigbyBit: digbyBit fx, m, age
  of DigbyPop: digbyPop fx, m, age
  of DigbyDive: digbyDive fx, m, age
  of DigbyUp: digbyUp fx, m, age
  of DigbyBurst: digbyBurst fx, m, age
  of DigbyWhirl: digbyWhirl fx, m, age
  of DigbyTunnel: digbyTunnel fx, m, age
  of DigbyDrill: digbyDrill fx, m, age
  of DigbyOut: digbyOut fx, m, age
  of KhepWindUp: khepWindUp fx, m, age
  of KhepPrint: khepPrint fx, m, age
  of KhepShove: khepShove fx, m, age
  of KhepBump: khepBump fx, m, age
  of KhepTurn: khepTurn fx, m, age
  of KhepSize: khepSize fx, m, age
  of KhepFlat: khepFlat fx, m, age
  of KhepIgnite: khepIgnite fx, m, age
  of LaikaLaunch: laikaLaunch fx, m, age
  of LaikaFetch: laikaFetch fx, m, age
  of LaikaZap: laikaZap fx, m, age
  of LaikaTow: laikaTow fx, m, age
  of LaikaCrash: laikaCrash fx, m, age
  of NoxWindUp: noxWindUp fx, m, age
  of NoxClaw: noxClaw fx, m, age
  of NoxLand: noxLand fx, m, age
  of NoxMark: noxMark fx, m, age
  of NoxEclipse: noxEclipse fx, m, age
  of MiraApart: miraApart fx, m, age
  of MiraCrack: miraCrack fx, m, age
  of MiraShatter: miraShatter fx, m, age
  of MiraSwap: miraSwap fx, m, age
  of MiraGlide: miraGlide fx, m, age
  of MiraTurn: miraTurn fx, m, age
  of NewtBonk: newtBonk fx, m, age
  of NewtLetGo: newtLetGo fx, m, age
  of ItemBackfire: itemBackfire fx, m, age
  of ItemPianoCrash: itemPianoCrash fx, m, age
  of ItemEviction: itemEviction fx, m, age
  of ItemStraw: itemStraw fx, m, age
  of ItemUmbrella: itemUmbrella fx, m, age
  of ItemParachute: itemParachute fx, m, age
  of ItemRipCord: itemRipCord fx, m, age
  of ItemSender: itemSender fx, m, age
  of ItemSent: itemSent fx, m, age
  of ItemCactus: itemCactus fx, m, age
  of ItemMoonboots: itemMoonboots fx, m, age
  of ItemSoup: itemSoup fx, m, age
  of ItemGlovePrint: itemGlovePrint fx, m, age
  of HitFall: hitFall fx, m, age

proc drawSelf(fx: var Effects; u: UnitId) =
  case fx.seen.units[u].hero
  of Thump: discard
  of Halley: halleySelf fx, u
  of Moss: mossSelf fx, u
  of Digby: digbySelf fx, u
  of Khep: khepSelf fx, u
  of Laika: laikaSelf fx, u
  of Nox: noxSelf fx, u
  of Mira: miraSelf fx, u
  of Newt: newtSelf fx, u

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
      add fx.goneWaves, Gone[WaveSeen](it: v.was.waves.items[i], since: fx.now), ends
  for i in 0..<v.was.zones.len:
    if find(v.now.zones, v.was.zones.items[i].handle) < 0:
      add fx.goneZones, Gone[ZoneSeen](it: v.was.zones.items[i], since: fx.now), ends
  for i in 0..<v.was.shots.len:
    if find(v.now.shots, v.was.shots.items[i].handle) < 0:
      add fx.goneShots, Gone[ShotSeen](it: v.was.shots.items[i], since: fx.now), ends
  for i in 0..<v.was.tracks.len:
    if find(v.now.tracks, v.was.tracks.items[i].handle) < 0:
      add fx.goneTracks, Gone[TrackSeen](it: v.was.tracks.items[i], since: fx.now), ends
  for i in 0..<v.was.walls.len:
    if find(v.now.walls, v.was.walls.items[i].handle) < 0:
      add fx.goneWalls, Gone[WallSeen](it: v.was.walls.items[i], since: fx.now), ends
  for u in FirstProp..MaxUnits - 1:
    if v.was.units[u].isSeen and (not v.now.units[u].isSeen or
        v.now.units[u].handle != v.was.units[u].handle):
      add fx.goneProps, Gone[UnitSeen](it: v.was.units[u], since: fx.now), ends
  for i in 0..<v.now.events.len:
    let e = v.now.events.items[i]
    case e.kind
    of FxShown: show fx, e
    of HasCast: showCast fx, e
    of CastStopped: dropCharge fx, e.unit
    of ShotBounced: bounced fx, e
    of ShotEnded: ended fx, e
    of MoonSoon, MoonTurned, MoonHit, MoonFlipped, MoonThudded, MoonFedUp, GoalSaved,
        PostRung, CoreSlammed, CrabsTurned, RopeTaken: moonHears fx, e
    of DawnBroke, MatchOver:
      moonHears fx, e
      hitsHear fx, e
    of UnitHit, HitBlocked, Healed, ShotBanked, CastRefused, Attacked, Airborne, Teleported,
        WaveCleared, Hopped, HeroFalling, HeroKilled, CardTaken, Squeezed: hitsHear fx, e
    threatsHear fx, e
    hearItems fx, e

proc drawGone(fx: var Effects) =
  for i in 0..<fx.goneWaves.len:
    if fx.now < fx.goneWaves.ends[i]:
      let gone = fx.goneWaves.items[i]
      draw fx, gone.it, (fx.now - gone.since) / EndFor
  for i in 0..<fx.goneZones.len:
    if fx.now < fx.goneZones.ends[i]:
      let gone = fx.goneZones.items[i]
      draw fx, gone.it, (fx.now - gone.since) / EndFor
  for i in 0..<fx.goneShots.len:
    if fx.now < fx.goneShots.ends[i]:
      let gone = fx.goneShots.items[i]
      draw fx, gone.it, (fx.now - gone.since) / EndFor
  for i in 0..<fx.goneTracks.len:
    if fx.now < fx.goneTracks.ends[i]:
      let gone = fx.goneTracks.items[i]
      draw fx, gone.it, (fx.now - gone.since) / EndFor
  for i in 0..<fx.goneWalls.len:
    if fx.now < fx.goneWalls.ends[i]:
      let gone = fx.goneWalls.items[i]
      draw fx, gone.it, (fx.now - gone.since) / EndFor
  for i in 0..<fx.goneProps.len:
    if fx.now < fx.goneProps.ends[i]:
      let gone = fx.goneProps.items[i]
      if not gone.it.isPaper: drawProp fx, gone.it, (fx.now - gone.since) / EndFor

proc draw*(fx: var Effects) =
  ## Fills `frame`. Bodies are posed already, so that a hand's place is known.
  for i in 0..<fx.seen.zones.len:
    let zone = fx.seen.zones.items[i]
    draw fx, zone, 0
  for i in 0..<fx.seen.waves.len:
    let wave = fx.seen.waves.items[i]
    draw fx, wave, 0
  for i in 0..<fx.seen.shots.len:
    let shot = fx.seen.shots.items[i]
    draw fx, shot, 0
  for i in 0..<fx.seen.tracks.len:
    let track = fx.seen.tracks.items[i]
    draw fx, track, 0
  for i in 0..<fx.seen.walls.len:
    let wall = fx.seen.walls.items[i]
    draw fx, wall, 0
  for u in FirstProp..MaxUnits - 1:
    if fx.seen.units[u].isSeen and not fx.seen.units[u].isPaper:
      let prop = fx.seen.units[u]
      drawProp fx, prop, 0
  for u in 0..<MaxHeroes:
    if fx.seen.units[u].isSeen and fx.seen.units[u].alive: drawSelf fx, u
    else: forget fx, u
  drawItems fx
  drawGone fx
  moonSelf fx
  celebrate fx
  drawSigns fx
  drawThreats fx
  for i in 0..<fx.moments.len:
    if fx.now < fx.moments.ends[i]:
      let m = fx.moments.items[i]
      draw fx, m, fx.now - m.born
  drawLasting fx
  for i in 0..<len(fx.ribbons):
    if fx.ribbons[i].len > 1: drawRibbon fx, i
  for i in 0..<fx.lights.len:
    if fx.now < fx.lights.ends[i]:
      let light = fx.lights.items[i]
      let t = (fx.now - light.born) / light.dur
      glow fx, light.at, light.reach * (0.7 + 0.3 * min(1'f32, t * 6)), light.color,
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
  for i in 0..<len(Faces) div 3:
    let side = [uneven(corners[Faces[i * 3]]), uneven(corners[Faces[i * 3 + 1]]),
      uneven(corners[Faces[i * 3 + 2]])]
    let normal = upright(cross(side[1] - side[0], side[2] - side[0]))
    for k in 0..2:
      add triangles, uint32(len(places))
      add places, side[k]
      add normals, normal
  result = plainShape(places, normals, triangles)

proc placeOf(lump: Lump; age, left: float32): Mat4 =
  ## Thrown, turned about its axis, and shrinking at the end.
  var j = 3
  while j > 0 and lump.legs[j].since > age: dec j
  let leg = lump.legs[j]
  let t = if j == 3: 0'f32 else: age - leg.since
  let angle = if j == 3: 0'f32 else: leg.turn + leg.spin * t - lump.legs[3].turn
  let size = lump.size * min(1'f32, 0.4 + age * 14) * smooth(left / 0.3)
  let turn = rotation(lump.axis, angle)
  let x = turn * vec3(cos(lump.rest), 0, -sin(lump.rest)) * size
  let y = turn * vec3(0, 1, 0) * (size * 0.78)
  let z = turn * vec3(sin(lump.rest), 0, cos(lump.rest)) * (size * 0.86)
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
    add r.walls, Blocker(a: a, b: b, radius: float64(radius), height: height)
  shrink r.walls, 0
  for i in 0..<len(TheArena.walls):
    let wall = TheArena.walls[i]
    add r, wall.a, wall.b, wall.r, 2.6
  for i in 0..<len(TheArena.gongs):
    let gong = TheArena.gongs[i]
    add r, gong.a, gong.a, gong.r, 2.9
  for i in 0..<len(TheArena.edges):
    let edge = TheArena.edges[i]
    add r, edge.a - edge.normal, edge.b - edge.normal, 1, 2.6
  for team in 0..1:
    add r, Cores[team], Cores[team], CoreRadius + 0.2, 9
    for i in 0..1: add r, Lighthouses[team][i], Lighthouses[team][i], LighthouseRadius + 0.2, 9

proc openPainter*(r: var Renderer; art: Path): Painter {.raises.} =
  ## Once, while the game loads. `art` holds `models` and `cuts`.
  standWalls r
  result = Painter(area: r.openEffect("area", 6), stroke: r.openEffect("stroke", 7),
    pop: r.openEffect("pop", 6), bit: r.openEffect("bit", 5), stain: r.openEffect("decal", 4),
    lump: r.openShape(lumpShape()),
    lumpLook: r.openLook(lookOf(Lump)), prints: default(array[Print, EffectId]),
    shapes: default(array[Model, ShapeId]), looks: default(array[Model, LookId]),
    joints: default(array[Model, int]), stones: r.openPavingStones)
  prepare r, result.lumpLook, skinned = false
  for print in Print:
    result.prints[print] = r.openEffect($print, rowsOf(print))
  for model in Model:
    let shape = readShape(art / path("models/" & $model & ".shape.glb"),
      art / path("cuts/" & $model & ".shape.cut"))
    result.joints[model] = len(shape.bones)
    result.shapes[model] = r.openShape(shape)
    result.looks[model] = r.openLook(lookOf(materialOf(model)))
    prepare r, result.looks[model], skinned = len(shape.skinning) > 0

proc paintThings(p: Painter; r: var Renderer; fx: Effects) {.raises.} =
  const Resting: array[17, Mat4] = [Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity,
    Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity,
    Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity, Mat4Identity,
    Mat4Identity]
  for i in 0..<fx.frame.things.len:
    let thing = fx.frame.things.items[i]
    draw r, Figure(shape: p.shapes[thing.model], look: p.looks[thing.model], place: thing.place,
      team: thing.team, shadow: thing.shadow, flash: thing.flash, drawn: thing.drawn),
      Resting.toOpenArray(0, p.joints[thing.model] - 1),
      thing.numbers.toOpenArray(0, thing.count - 1)
  for i in 0..<fx.frame.pavings.len: draw r, p.stones, fx.frame.pavings.items[i]
  for i in 0..<fx.lumps.len:
    if fx.now < fx.lumps.ends[i]:
      let place = placeOf(fx.lumps.items[i], fx.now - fx.lumps.items[i].born,
        fx.lumps.ends[i] - fx.now)
      draw r, Figure(shape: p.lump, look: p.lumpLook, place: place), [],
        [vec(fx.lumps.items[i].light), vec(fx.lumps.items[i].shade)]

proc paintPrint(p: Painter; r: var Renderer; fx: Effects; print: Print) =
  let layer = if print in AirPrints: EffectLayer.Air else: Ground
  addEffects r, layer, p.prints[print], fx.frame.prints[print],
    len(fx.frame.prints[print]) div rowsOf(print)

proc paint*(p: Painter; r: var Renderer; fx: Effects) {.raises.} =
  ## Adds this frame's effects, later ones over earlier ones. Call it before
  ## the light is worked out: effects shine too.
  for i in 0..<fx.frame.glows.len:
    glow r.lighting, fx.frame.glows.items[i].at, fx.frame.glows.items[i].radius,
      fx.frame.glows.items[i].color, fx.frame.glows.items[i].strength
  for i in 0..<fx.frame.holes.len:
    let hole = fx.frame.holes.items[i]
    if hole.half > 0: openFloor r, hole.p, hole.dir, hole.start, hole.finish, hole.half
    else: openFloor r, hole.p, hole.r
  for i in 0..<fx.seen.walls.len:
    let wall = fx.seen.walls.items[i]
    if wall.wait <= 0:
      hide r, Blocker(a: wall.a, b: wall.b, radius: float64(wall.half),
        height: if fx.isFoe(wall.team): 2.5 else: 1.4) # friends' are cut low
  if fx.frame.sweep.isOn:
    sweepFrom r.lighting, fx.frame.sweep.p, float64(fx.frame.sweep.r)
  paintThings p, r, fx
  for i in 0..<fx.frame.stains.len: addEffect r, Ground, p.stain, fx.frame.stains.items[i]
  for rank in Rank:
    for i in 0..<fx.frame.areas[rank].len:
      addEffect r, Ground, p.area, fx.frame.areas[rank].items[i]
  for print in Print:
    if print notin AirPrints: paintPrint p, r, fx, print
  for i in 0..<fx.frame.strokes.len:
    addEffect r, Air, p.stroke, fx.frame.strokes.items[i]
  for i in 0..<fx.bursts.len:
    if fx.now < fx.bursts.ends[i]: addEffect r, Air, p.pop, fx.bursts.items[i]
  for i in 0..<fx.frame.held.len: addEffect r, Air, p.pop, fx.frame.held.items[i]
  for i in 0..<fx.bits.len:
    if fx.now < fx.bits.ends[i]: addEffect r, Air, p.bit, fx.bits.items[i]
  for print in AirPrints: paintPrint p, r, fx, print
