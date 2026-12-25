## Every item of game, against numbers worked out by hand. The
## heroes here are Laikas, whose own rules don't matter, unless a test says so.

import ../[checks, field]
import ../../core/[points, pools]
import ../../game/[combat, defs, moon, motion, passives, rules, spawn, state, step,
  turn]

const
  East = Point(x: 1, z: 0)
  Me: MaybeUnit = 0
  Friend: MaybeUnit = 1
  Foe: MaybeUnit = 3
  Other: MaybeUnit = 4

# A field to try things on

proc newField(kind = Laika): World =
  ## No day, no moon, no crab. `kind` faces the others from the west.
  result = newWorld(2)
  result.isSandbox = true
  addHero result, Me, kind, 0
  addHero result, Friend, Laika, 0
  addHero result, Foe, Laika, 1
  addHero result, Other, Laika, 1
  put result, Me, point(-20, 5)
  put result, Friend, point(-20, 25)
  put result, Foe, point(-14, 5)
  put result, Other, point(20, -20)

proc give(w: var World; h: HeroId; item: ItemKind) =
  w.heroes[h].hand.len = 0
  add w.heroes[h].hand, item
  takeItem w, h, item
  check item in w.heroes[h].has
  w.units[h].hp = w.units[h].stats.maxHp

proc runUntil(w: var World; fx: Fx; most: int32): bool =
  ## Until the tick that shows it.
  result = false
  for i in 0..<most:
    step w
    if w.shown(fx) > 0: return true

func through(w: World; u: UnitId; damage: float32): float32 =
  ## What the armor lets through.
  damage * 100 / (100 + w.units[u].stats.armor)

func restOf(w: World; h: UnitId; item: ItemKind): int32 =
  w.heroes[h].itemState.readyAt[item] - w.tick

func blow(by, target: UnitId; damage: float32; press: int32 = 1; slot = Q): Hit =
  Hit(origin: Origin(unit: by, slot: slot, press: press), target: target, damage: damage)

func punch(by, target: UnitId; damage: float32): Hit =
  Hit(origin: Origin(unit: by), target: target, kind: Basic, isMelee: true,
    damage: damage)

proc strike(w: var World; hit: Hit): bool {.discardable.} =
  ## With all that it causes.
  result = w.hurt(hit)
  settle w

func propOf(w: World; kind: PropKind): int =
  result = -1
  for i in 0..<w.props.top:
    if w.props.place[i] in {New, Used} and w.props.items[i].kind == kind: return i

func zoneOf(w: World; kind: ZoneKind): int =
  result = -1
  for i in 0..<w.zones.top:
    if w.zones.place[i] in {New, Used} and w.zones.items[i].kind == kind: return i

proc bankShot(w: var World; p, dir: Point; slot = Q; damage: float32 = 0) =
  add w, Shot(kind: HalleyComet, origin: Origin(unit: Me, slot: slot, press: 1), p: p,
    dir: dir, speed: BankSpeed, damage: damage, banks: true)

# Numbers

proc testMods() =
  for item in ItemKind:
    var w = newField()
    let was = w.units[Me].stats
    give w, Me, item
    let now = w.units[Me].stats
    let mods = Items[item].mods
    check near(now.power, was.power + mods.power)
    check near(now.maxHp, was.maxHp + mods.maxHp) and w.units[Me].hp == now.maxHp
    check near(now.armor, was.armor + mods.armor) and near(now.haste, mods.haste)
    check near(now.speed, was.speed * (1 + mods.speed)) and near(now.space, 1 + mods.space)
    check near(now.size, 1 + mods.size)
    check (now.lifesteal > 0) == (item == Straw)
  var w = newField()
  give w, Me, BigLunch
  give w, Me, Cactus
  give w, Me, Sender
  check near(w.units[Me].stats.armor, 96), "they add up"
  check near(w.units[Me].r, 0.96)

# Attack

proc testBackfire() =
  # Nobody's rules but the turn's: the effect stands for the second cast.
  var w = newField()
  give w, Me, Backfire
  w.heroes[Me].input = Input(aim: point(-12, 5), casts: {Q})
  check w.runUntil(ItemBackfire, 20)
  w.heroes[Me].input = Input(aim: point(-12, 5), casts: {Space})
  check not w.runUntil(ItemBackfire, 20)

proc testSuperball() =
  var w = newField()
  give w, Me, Superball
  put w, Me, point(4, -20)
  put w, Foe, point(4, -14)
  bankShot w, point(4, -20), point(0, -1), damage = 100
  check w.runUntil(ItemSuperball, 60)
  run w, 40
  # One bounce: 0.2 for any bank shot, and 0.2 more.
  check near(w.lost(Foe), w.through(Foe, 140), 0.1)
  var hit = blow(Me, Foe, 100)
  hit.shot = w.shots.keep(Shot(banks: true, bounces: 4))
  itemsBeforeHit w, Me, hit
  check near(hit.bonus, 0.6), "only three count"

proc testHotTrail() =
  var w = newField()
  give w, Me, HotTrail
  put w, Foe, point(-20, 25)
  bankShot w, point(-20, 5), East
  run w, 20
  check w.tracks.top == 1 and w.tracks.items[0].kind == ItemHotTrail
  check near(w.tracks.items[0].half, 0.9)
  # A quarter of a second's fire: (20 + 0.15 * 107.6) / 4.
  let burn = w.through(Foe, 9.035)
  put w, Foe, point(-16, 5)
  run w, 15
  check near(w.lost(Foe), burn) and Burning in w.units[Foe].flags
  run w, 45
  check near(w.lost(Foe), burn * 4), "four times a second"
  put w, Foe, point(-20, 25)
  run w, 30
  check w.lost(Foe) == 0 and Burning notin w.units[Foe].flags
  run w, 600
  check w.tracks.top == 0
  bankShot w, point(-20, 5), East, slot = R
  run w, 5
  check w.tracks.top == 0, "other keys leave nothing"

proc testHotTrailCorner() =
  # On the corner of two pieces one burns no more than on one.
  var w = newField()
  give w, Me, HotTrail
  bankShot w, point(4, -20), point(0, -1)
  run w, 40
  check w.tracks.top == 2
  put w, Foe, w.tracks.items[1].p + point(0, 1)
  var most: float32 = 0
  for i in 0..<90:
    let before = w.lost(Foe)
    step w
    most = max(most, w.lost(Foe) - before)
  check w.lost(Foe) > 0 and near(most, w.through(Foe, 9.035))

proc testHotTrailSentBack() =
  var w = newField()
  give w, Me, HotTrail
  give w, Foe, Sender
  bankShot w, point(-20, 5), East
  check w.runUntil(ItemSender, 30)
  run w, 3
  for i in 0..<w.tracks.top:
    check w.tracks.items[i].shot == Handle(), "a shot of the enemy's draws no more"

proc testPiano() =
  var w = newField()
  give w, Me, Piano
  run w, 2
  strike w, blow(Me, Foe, 10)
  check w.zoneOf(ItemPiano) < 0
  strike w, Hit(origin: Origin(unit: Me, slot: R, press: 2), target: Foe, damage: 10,
    airFor: 42)
  check Air in w.units[Foe].flags and w.zoneOf(ItemPiano) < 0, "the throw itself isn't enough"
  run w, 2
  strike w, blow(Me, Foe, 10, 3)
  strike w, blow(Me, Foe, 10, 4)
  check w.zoneOf(ItemPiano) >= 0 and w.zones.top == 1 and w.restOf(Me, Piano) == 360
  let before = w.lost(Foe)
  let crash = w.through(Foe, 188.16) # 120 + 0.6 * 113.6
  run w, 32
  check near(w.lost(Foe), before)
  check w.runUntil(ItemPianoCrash, 2)
  check near(w.lost(Foe) - before, crash)

proc testPianoOfTheFallen() =
  var w = newField()
  give w, Me, Piano
  run w, 2
  discard w.throwUp(Foe, 42, Origin(unit: Me, slot: Q, press: 1))
  run w, 2
  strike w, blow(Me, Foe, 10)
  check w.zoneOf(ItemPiano) >= 0
  fell w, Me, Hit()
  fell w, Foe, Hit()
  settle w
  run w, 60
  check w.zoneOf(ItemPiano) < 0 and w.heroes[Foe].score.deaths == 1

proc testDoubleTap() =
  var w = newField()
  give w, Me, DoubleTap
  put w, Foe, point(-15, 5)
  w.heroes[Me].input = Input(aim: point(-15, 5), attack: true)
  while w.heroes[Me].strikes < 3: step w
  let press = w.heroes[Me].press[Slot.Basic]
  w.heroes[Me].input.attack = false
  check w.runUntil(ItemDoubleTapHit, 30)
  run w, 30
  check w.heroes[Me].strikes == 4 and w.heroes[Me].press[Slot.Basic] == press
  check w.heroes[Me].itemState.taps == 0
  check near(w.lost(Foe), w.through(Foe, 462.4), 0.1), "three strikes of 115.6 and one more"

proc testDoubleTapStunned() =
  var w = newField()
  give w, Me, DoubleTap
  put w, Foe, point(-15, 5)
  w.heroes[Me].input = Input(aim: point(-15, 5), attack: true)
  while w.heroes[Me].strikes < 4: step w
  discard w.stun(Me, 40, Origin(unit: Foe, slot: Q, press: 1))
  check not w.runUntil(ItemDoubleTapHit, 20), "the stunned don't strike again"

proc testEviction() =
  var w = newField()
  give w, Me, Eviction
  run w, 2
  w.units[Foe].hp = 115
  shield w, Foe, 60, 300
  strike w, blow(Me, Foe, 13.6)
  check w.heroes[Foe].where == Ground, "the shield counts"
  strike w, blow(Me, Foe, 100)
  check w.heroes[Foe].where == Sky and w.heroes[Me].score.kills == 1
  check w.knockOuts[Foe].cause == ByEviction and w.shown(ItemEviction) == 1
  w.units[Other].hp = 120
  var soft = blow(Me, Other, 20)
  soft.secondary = true
  strike w, soft
  check w.heroes[Other].where == Sky and w.heroes[Other].score.deaths == 1

proc testEvictionAndParachute() =
  var w = newField()
  give w, Me, Eviction
  give w, Foe, Parachute
  run w, 2
  w.units[Foe].hp = 100
  strike w, blow(Me, Foe, 10)
  check w.heroes[Foe].where == Ground and w.heroes[Me].score.kills == 0
  check near(w.units[Foe].hp, 539.7, 0.1), "35 % of 1542"

proc testStraw() =
  var w = newField()
  give w, Me, Straw
  check near(w.units[Me].stats.lifesteal, 0.15)
  run w, 2
  w.units[Me].hp = 500
  strike w, blow(Me, Foe, 136)
  check near(w.units[Me].hp, 515) and w.shown(ItemStraw) == 1
  strike w, blow(Me, Foe, 136, 2)
  check near(w.units[Me].hp, 530) and w.shown(ItemStraw) == 1, "shown twice a second"
  darken w, 0, 600
  step w
  check near(w.units[Me].stats.lifesteal, 0.25), "more at night"

# Guard

proc testSender() =
  var w = newField()
  give w, Foe, Sender
  let shot = Shot(kind: LaikaRay, origin: Origin(unit: Me, slot: Q, press: 1),
    p: point(-19, 5), dir: East, speed: 30, range: 12, damage: 100)
  add w, shot
  check w.runUntil(ItemSender, 30)
  check w.restOf(Foe, Sender) == 480
  run w, 30
  check near(w.lost(Me), w.through(Me, 100)) and w.lost(Foe) == 0
  add w, shot
  run w, 30
  check near(w.lost(Foe), w.through(Foe, 100)), "it rests"

proc testUmbrella() =
  var w = newField()
  give w, Foe, Umbrella
  run w, 2
  check UmbrellaUp in w.units[Foe].flags
  check w.strike(punch(Me, Foe, 50)), "attacks get through"
  check not w.strike(blow(Me, Foe, 100, 7)) and w.shown(ItemUmbrella) == 1
  check w.restOf(Foe, Umbrella) == 1080 and UmbrellaUp notin w.units[Foe].flags
  run w, 10
  check UmbrellaUp notin w.units[Foe].flags
  check not w.strike(blow(Me, Foe, 100, 7)), "all of one press"
  check not w.stun(Foe, 30, Origin(unit: Me, slot: Q, press: 7))
  check w.strike(blow(Me, Foe, 100, 8)), "but not of the next"
  check w.stun(Foe, 30, Origin(unit: Me, slot: Q, press: 8))

proc testCactus() =
  var w = newField()
  give w, Foe, Cactus
  run w, 2
  strike w, blow(Me, Foe, 100)
  check w.lost(Me) == 0
  let prick = w.through(Me, 40)
  strike w, punch(Me, Foe, 10)
  check near(w.lost(Me), prick) and near(w.units[Me].stats.speed, 4.8)
  strike w, punch(Me, Foe, 10)
  check near(w.lost(Me), prick), "once a second"
  run w, 61
  strike w, punch(Me, Foe, 10)
  check near(w.lost(Me), prick * 2) and w.heroes[Foe].score.kills == 0

proc testCactusKills() =
  var w = newField()
  give w, Foe, Cactus
  run w, 2
  w.units[Me].hp = 10
  strike w, punch(Me, Foe, 10)
  check w.heroes[Me].where == Sky and w.knockOuts[Me].cause == ByCactus
  check w.heroes[Foe].score.kills == 1

proc testParachute() =
  var w = newField()
  give w, Foe, Parachute
  run w, 2
  discard w.stun(Foe, 40, Origin(unit: Me, slot: Q, press: 1))
  strike w, blow(Me, Foe, 5000, 2)
  check w.heroes[Foe].where == Ground and w.heroes[Foe].score.deaths == 0
  check near(w.units[Foe].hp, 539.7, 0.1), "35 % of 1542"
  check Untouchable in w.units[Foe].flags and Stun notin w.units[Foe].flags
  w.heroes[Foe].input = Input(walk: To, way: point(-14, 8), aim: point(-14, 8))
  step w
  check w.units[Foe].motion.kind == Leap and near(w.units[Foe].motion.goal, point(-14, 8))
  check w.units[Foe].motion.until - w.tick >= 90 and w.zoneOf(ItemParachuteSpot) >= 0
  while w.units[Foe].motion.kind == Leap:
    check not w.strike(blow(Me, Foe, 100, 3)), "untouchable all the way down"
    step w
  check near(w.units[Foe].p, point(-14, 8), 0.1)
  run w, 2
  check w.units[Foe].motion.kind == Free and Untouchable notin w.units[Foe].flags
  strike w, blow(Me, Foe, 5000, 4)
  check w.heroes[Foe].where == Sky and w.heroes[Me].score.kills == 1

proc testLeadBoots() =
  var w = newField()
  give w, Foe, LeadBoots
  run w, 2
  let origin = Origin(unit: Me, slot: Q, press: 1)
  check not w.throwUp(Foe, 30, origin) and not w.shove(Foe, East * 3, 12, origin)
  check w.shown(ItemLeadBoots) == 1 and w.stun(Foe, 30, origin)

# Trick

proc testMoonboots() =
  var w = newField()
  give w, Me, Moonboots
  w.heroes[Me].input = Input(aim: point(-12, 5), casts: {Space})
  step w
  check w.shown(ItemMoonboots) == 1
  check w.heroes[Me].cooldown[Space] == 630, "14 seconds, a quarter less"
  check w.heroes[Me].readyAt[Space] - w.tick == 630

proc testSkates() =
  var w = newField()
  give w, Me, Skates
  put w, Me, point(-30, -14)
  put w, Foe, point(20, 25)
  w.heroes[Me].input = Input(walk: Along, way: East, aim: point(30, -14))
  run w, 61
  let ran = w.heroes[Me].itemState.skatesFor
  check ran > 55 and ran <= 61
  check near(w.units[Me].stats.speed, 6.36 + 0.008 * float32(ran - 1), 0.02)
  w.heroes[Me].input.walk = Stand
  run w, 30
  check w.heroes[Me].itemState.skatesFor == 0
  # At full speed, into somebody.
  put w, Me, point(-20, 5)
  put w, Foe, point(-12, 5)
  w.heroes[Me].itemState.skatesFor = 299
  w.heroes[Me].itemState.stillFor = 0
  w.heroes[Me].input = Input(walk: Along, way: East, aim: point(30, 5))
  run w, 12
  check Rocket in w.units[Me].flags and near(w.units[Me].stats.speed, 8.76)
  check w.runUntil(ItemSkatesBump, 120)
  check near(w.lost(Foe), w.through(Foe, 72.24)) and Air in w.units[Foe].flags
  check w.units[Foe].motion.goal.x > w.units[Foe].p.x + 4
  check w.heroes[Me].itemState.skatesFor == 0
  w.heroes[Me].itemState.skatesFor = 200
  discard w.stun(Me, 30, Origin(unit: Foe, slot: Q, press: 1))
  step w
  check w.heroes[Me].itemState.skatesFor == 0, "a stun ends the run"

proc testSkatesAtAWall() =
  var w = newField()
  give w, Me, Skates
  w.heroes[Me].input = Input(walk: Along, way: point(0, 1), aim: point(-20, 30))
  run w, 90
  let p = w.units[Me].p
  run w, 60
  check near(w.units[Me].p, p, 0.1), "a wall is in the way"
  check w.heroes[Me].itemState.skatesFor == 0, "whoever gets nowhere isn't running"

proc testCardboard() =
  var w = newField()
  give w, Me, Cardboard
  w.heroes[Me].input = Input(walk: Along, way: East, aim: point(0, 5), casts: {Space})
  step w
  let i = w.propOf(ItemCardboard)
  let u = asUnit(FirstProp + i)
  check i >= 0 and w.restOf(Me, Cardboard) == 900
  check w.props.items[i].isDecoy and w.units[u].hp == 1222 and w.units[u].team == 0
  w.heroes[Me].input = Input(aim: point(0, 5))
  put w, Foe, point(20, 20)
  run w, 6
  let start = w.units[u].p
  run w, 30
  check near(w.units[u].p.x - start.x, 3, 0.35) and near(w.units[u].p.z, start.z)
  # Paper: a hit counts four times.
  strike w, blow(Foe, u, 136)
  check near(w.units[u].hp, 822, 0.5) and w.units[u].alive
  strike w, blow(Foe, u, 300, 2)
  check not w.units[u].alive and w.shown(ItemCardboardGone) == 1
  step w
  check w.props.top == 0
  w.heroes[Me].readyAt[Space] = w.tick
  w.heroes[Me].input.casts = {Space}
  run w, 2
  check w.props.top == 0, "it rests"

proc testCardboardTurns() =
  var w = newField()
  give w, Me, Cardboard
  w.heroes[Me].input = Input(walk: Along, way: point(0, 1), aim: point(-20, 9), casts: {Space})
  step w
  w.heroes[Me].input = Input(aim: point(-20, 9))
  let u = asUnit(FirstProp + w.propOf(ItemCardboard))
  # A bar at z 9.5 stops it, so it turns around.
  run w, 25
  check w.units[u].p.z > 6.5
  run w, 60
  check w.units[u].face.z < 0 and w.units[u].alive
  run w, 274
  check w.units[u].alive
  check w.runUntil(ItemCardboardGone, 3) and w.props.top == 0

proc testFrailCopy() =
  # Of a hero with a tenth of their health, a copy with a quarter.
  var w = newField()
  give w, Me, Cardboard
  w.units[Me].hp = 122.2
  w.heroes[Me].input = Input(aim: point(0, 5), casts: {Space})
  step w
  let u = asUnit(FirstProp + w.propOf(ItemCardboard))
  check w.units[u].hp < 123
  strike w, blow(Foe, u, 272)
  check w.units[u].alive, "200 of 305"
  strike w, blow(Foe, u, 163, 2)
  check not w.units[u].alive

proc testCopyOfTheFallen() =
  var w = newField()
  give w, Me, Cardboard
  w.heroes[Me].input = Input(aim: point(0, 5), casts: {Space})
  step w
  fell w, Me, Hit()
  settle w
  check w.runUntil(ItemCardboardGone, 2)
  check w.propOf(ItemCardboard) < 0

proc testCopyHides() =
  var w = newField(Nox)
  give w, Me, Cardboard
  put w, Me, point(-3, 5) # out of the lighthouses' light
  darken w, 1, 600
  w.heroes[Me].input = Input(aim: point(0, 5), casts: {Space})
  step w
  let u = asUnit(FirstProp + w.propOf(ItemCardboard))
  run w, 10
  check Invisible notin w.units[u].flags
  run w, 15
  check Invisible in w.units[u].flags
  reveal w, u, 30
  run w, 3
  check Invisible notin w.units[u].flags

proc testGlove() =
  var w = newField()
  w.units[MoonPlace].p = point(-14, 0)
  w.heroes[Me].aim = point(-14, 20)
  check near(w.gloveDir(Me, East), East)
  give w, Me, Glove
  check near(w.gloveDir(Me, East), point(0, 1))

proc testSoup() =
  var w = newField()
  give w, Me, Soup
  run w, 2
  put w, Friend, point(-16, 5)
  for h in [Me, Friend]:
    w.units[h].hurtAt = w.tick
    w.units[h].hp = 500
  step w
  check w.units[Me].hp == 500
  w.units[Me].hp = 490 # 40 % of 1242 is 496.8
  step w
  check w.shown(ItemSoup) == 1 and w.restOf(Me, Soup) == 1500
  check near(w.units[Me].hp, 719.04), "80 and 12 %"
  check near(w.units[Friend].hp, 714.64)
  w.units[Me].hp = 100
  step w
  check near(w.units[Me].hp, 100)

# Cut off

proc giveAll(w: var World; h: HeroId; first: int) =
  for n in 0..<ItemSlots: give w, h, ItemKind((first + n) mod 18)

proc testRests() =
  # Dawn readies everything, a knock-out nothing.
  var w = newField()
  w.isSandbox = false
  give w, Me, Umbrella
  give w, Me, Parachute
  run w, 2
  strike w, blow(Foe, Me, 10)
  strike w, blow(Foe, Me, 5000, 2)
  check w.restOf(Me, Umbrella) > 0 and w.restOf(Me, Parachute) > 0
  run w, 120
  strike w, blow(Foe, Me, 5000, 3)
  check w.heroes[Me].where == Sky and w.restOf(Me, Umbrella) > 0
  w.moon = Moon(phase: Slam, since: w.tick, until: w.tick + 130)
  while w.dawnAt == 0: step w
  check w.heroes[Me].isDawn and w.isReady(Me, Umbrella) and w.isReady(Me, Parachute)

proc testCutOffAnywhere() =
  # All items at work, and a death, a stun or a dawn in the middle:
  # health stays in bounds, and nothing overflows.
  for first in 0..<18:
    for cut in [Held, Felled, Dawn]:
      var w = newField(Digby)
      w.isSandbox = cut != Dawn
      giveAll w, Me, first
      giveAll w, Foe, first + 5
      for i in 0..<240:
        for h in [Me, Foe]:
          let foe = if h == Me: Foe else: Me
          let at = w.units[foe].p
          w.heroes[h].input = Input(walk: To, way: at, aim: at, attack: true)
          if (i + h * 7) mod 30 == 0: w.heroes[h].input.casts = {Q, Space}
        if i == 50 + first * 3:
          if cut == Held: discard w.stun(Me, 40, Origin(unit: Foe, slot: R, press: 9999))
          elif cut == Felled: fell w, Me, Hit()
          else: w.moon = Moon(phase: Slam, since: w.tick - 66, until: w.tick + 10)
        step w
        for h in 0..<MaxHeroes:
          check w.units[h].hp >= 0 and w.units[h].hp <= w.units[h].stats.maxHp
          check w.units[h].buffs.missed == 0
      check w.missed == 0

proc testItems*() =
  testMods()
  testBackfire()
  testSuperball()
  testHotTrail()
  testHotTrailCorner()
  testHotTrailSentBack()
  testPiano()
  testPianoOfTheFallen()
  testDoubleTap()
  testDoubleTapStunned()
  testEviction()
  testEvictionAndParachute()
  testStraw()
  testSender()
  testUmbrella()
  testCactus()
  testCactusKills()
  testParachute()
  testLeadBoots()
  testMoonboots()
  testSkates()
  testSkatesAtAWall()
  testCardboard()
  testCardboardTurns()
  testFrailCopy()
  testCopyOfTheFallen()
  testCopyHides()
  testGlove()
  testSoup()
  testRests()
  testCutOffAnywhere()
