## An unknown enemy stays unknown: what a player may know of the match, and that
## no picture tells of hidden enemies.

import ../[checks, field]
import ../../core/[points, pools]
import ../../game/[combat, defs, spawn, state, step]
import ../../picture/[draw, effects, kept, seen]
import watch

const
  Foe3: UnitId = 3
  Foe4: UnitId = 4

proc newField(): World = newFight([Thump, Thump, Thump, Thump]).w

proc sees(w: World): Snapshot =
  ## What hero 0 sees of the present tick.
  var v = Views()
  v.take w, Player, 0
  result = v.now

func sameEyes(a, b: Snapshot): bool =
  result = a.eyes.len == b.eyes.len
  for i in 0..<a.eyes.len:
    if a.eyes.items[i].p != b.eyes.items[i].p or a.eyes.items[i].v != b.eyes.items[i].v or
        a.eyes.items[i].face != b.eyes.items[i].face or a.eyes.items[i].h != b.eyes.items[i].h:
      result = false

func sameUnits(a, b: Snapshot): bool =
  result = true
  for u in 0..<MaxUnits:
    let x = a.units[u]
    let y = b.units[u]
    if x.kind != y.kind or x.team != y.team or x.hero != y.hero or x.isSeen != y.isSeen or
        x.alive != y.alive or x.where != y.where or x.prop != y.prop or x.owner != y.owner or
        x.p != y.p or x.v != y.v or x.face != y.face or x.h != y.h or x.rise != y.rise or
        x.r != y.r or x.size != y.size or x.hp != y.hp or x.maxHp != y.maxHp or
        x.shield != y.shield or x.flags != y.flags or x.items != y.items or x.act != y.act or
        x.age != y.age or x.actFor != y.actFor:
      result = false
    for k in 0..3:
      if x.look[k] != y.look[k]: result = false

func sameField(a, b: Snapshot): bool =
  result = a.events.len == b.events.len and a.waves.len == b.waves.len and
    a.zones.len == b.zones.len and a.shots.len == b.shots.len
  if result:
    for i in 0..<a.events.len:
      let x = a.events.items[i]
      let y = b.events.items[i]
      if x.kind != y.kind or x.fx != y.fx or x.unit != y.unit or x.other != y.other or
          x.at != y.at or x.amount != y.amount:
        result = false
    for i in 0..<a.waves.len:
      if a.waves.items[i].by != b.waves.items[i].by or a.waves.items[i].p != b.waves.items[i].p:
        result = false
    for i in 0..<a.zones.len:
      if a.zones.items[i].by != b.zones.items[i].by or a.zones.items[i].p != b.zones.items[i].p:
        result = false
    for i in 0..<a.shots.len:
      if a.shots.items[i].by != b.shots.items[i].by or
          a.shots.items[i].homing != b.shots.items[i].homing:
        result = false

proc hide(w: var World; who, rest: UnitId) =
  ## `who` stands in the dark as eyes only and does things; `rest` is elsewhere.
  w.units[who].p = point(9, 1)
  w.units[who].prev = point(8.9, 1)
  w.units[who].face = point(-1, 0)
  w.units[who].hp = 100 * float32(who)
  w.units[who].look[0] = float32(who)
  w.units[who].stats.size = float32(who)
  w.units[who].r = float32(who) * 0.3
  w.units[who].act = if who == Foe3: CastQ else: Attack
  w.heroes[who].has = if who == Foe3: {Straw} else: {Cactus, Soup}
  w.units[rest].p = point(12, -6)
  w.units[rest].prev = point(12, -6)
  w.units[rest].face = point(-1, 0)
  for u in [who, rest]:
    w.sight[0][u] = Eyes
    w.known[0].excl u
    w.units[u].revealUntil = Never
  let origin = Origin(unit: who, slot: Q, press: 7)
  w.lights.add Light(kind: Sputnik, owner: who, unit: who, r: 5)
  w.events.len = 0
  w.tell Event(kind: HasCast, unit: int8(who), slot: Q, at: Point())
  w.tell Event(kind: Attacked, unit: int8(who), other: int8(Player))
  w.tell Event(kind: Healed, unit: int8(who), other: int8(who), amount: float32(who))
  w.tell Event(kind: HitBlocked, unit: int8(Player), other: int8(who))
  w.tell Event(kind: MoonHit, unit: int8(who), at: Point())
  w.tell Event(kind: UnitHit, unit: int8(Player), other: int8(who), at: point(9, 1), amount: 10)
  w.show ThumpFist, point(9, 1), by = who
  w.show ThumpLand, point(-9, 1), by = who
  w.wave Wave(kind: ThumpBass, origin: origin, p: point(9, 1), speed: 19, reach: 16)
  w.wave Wave(kind: ThumpTour, origin: origin, p: point(9, 1), speed: 24, reach: 60,
    startAt: w.tick + 30)
  w.zone Zone(kind: ThumpFlop, origin: origin, p: point(2, 1), r: 4, armAt: w.tick + 30)
  w.shoot Shot(kind: ThumpRipple, origin: origin, p: point(9, 1), dir: point(-1, 0),
    speed: 26, banks: true, homing: who)

proc testSnapshot() =
  var a = newField()
  a.step
  var b = a
  a.hide Foe3, Foe4
  b.hide Foe4, Foe3
  let x = a.sees
  let y = b.sees
  check x.eyes.len == 2, "both are only eyes"
  check not x.units[Foe3].isSeen and not x.units[Foe4].isSeen, "nobody made them out"
  check sameEyes(x, y), "the eyes tell who it is"
  check sameUnits(x, y), "a unit tells who hides"
  check sameField(x, y), "an event, wave, zone or shot tells who hides"
  check x.lights.len == 0 and y.lights.len == 0, "a light tells who hides"
  check x.events.len == 3, "the kick, the own hit and the far landing"
  for i in 0..<x.events.len:
    check x.events.items[i].unit in {int8(Nobody), int8(Player)}, "a name is told"
    check x.events.items[i].other == int8(Nobody), "a victim is told"
  check x.waves.len == 1, "the tour would tell where a hidden Thump walks"

  a.known[0].incl Foe3
  let known = a.sees
  check known.units[Foe3].isSeen and known.units[Foe3].hp == 300, "it is known"
  check known.lights.len == 1 and known.lights.items[0].p == point(9, 1), "with his light"
  check known.eyes.len == 1, "the other one is still eyes"
  check known.waves.len == 2 and known.waves.items[0].by == int8(Foe3), "and so are his waves"
  a.sight[0][Foe3] = Unseen
  a.known[0].excl Foe3
  a.units[Foe3].p = point(40, 0)
  let gone = a.sees
  check not gone.units[Foe3].isSeen and gone.eyes.len == 1, "out of sight"

  var v = Views()
  v.take a, Nobody, NoTeam
  check v.now.units[Foe3].isSeen and v.now.units[Foe4].isSeen, "a spectator sees all"

proc testNoticed() =
  ## The player learns that a foe sees them where they hide, and only there.
  const Patch = point(-15, -7.2)
  for spot in [Patch, point(-15, 0)]:
    for foeAt in [point(-15, -9.2), point(0, -7.2)]:
      var f = watch(newField())
      let me = 0
      f.w.units[me].p = spot
      f.w.units[me].prev = spot
      for u in 3..<MaxHeroes:
        f.w.units[u].p = foeAt
        f.w.units[u].prev = foeAt
      for i in 0..<8: f.w.step
      f.views.take f.w, me, 0
      let sees = f.w.sight[1][me] == Seen
      check f.views.now.isNoticed == (sees and f.w.units[me].grass >= 0)
      if spot == Patch: check f.views.now.isNoticed == (foeAt.x < -10), "only from close by"
      for i in 0..<30: f.look
      let isDashed = f.fx.hits.signs[me].shown[Sneaking] == 1
      check isDashed == (spot == Patch and not sees), "the ring shows who is hidden"
      f.views.take f.w, Nobody, NoTeam
      check not f.views.now.isNoticed

proc testCopy() =
  ## A foe's cardboard copy is a hero, and only a stiff pose gives it away.
  var w = newField()
  w.heroes[Foe3].has = {Straw, Cardboard}
  w.prop Prop(kind: ItemCardboard, owner: Foe3, until: w.tick + 600, isSolid: true,
      isTarget: true, isDecoy: true),
    Unit(p: point(2, 1), hp: 700, r: 0.6, stats: w.units[Foe3].stats)
  w.known[0].incl FirstProp
  w.sight[0][FirstProp] = Seen
  let foe = w.sees.units[FirstProp]
  check foe.isSeen and foe.isPaper and foe.kind == HeroUnit, "a hero to its foes"
  check foe.hero == Thump and foe.items == {Straw, Cardboard}, "dressed like its owner"
  check foe.owner == int8(Nobody) and foe.hp == 700, "but its owner isn't told"
  var v = Views()
  v.take w, Foe3, 1
  check v.now.units[FirstProp].kind == PropUnit and not v.now.units[FirstProp].isPaper and
    v.now.units[FirstProp].owner == int8(Foe3), "its own side sees the board"

# Pictures

proc act(w: var World; tick, side: int) =
  ## The hidden one stands and carries what `side` says, and does everything.
  w.sight[0][Rival] = Unseen
  w.known[0].excl Rival
  w.units[Rival].revealUntil = Never
  w.units[Rival].flags = if side == 0: {Stun, Slow} else: {Fast}
  w.events.len = 0
  if tick mod 20 == 0:
    let p = w.units[Rival].p
    w.tell Event(kind: HasCast, unit: int8(Rival), slot: Q, at: w.units[Player].p, amount: 0.3)
    for fx in Fx:
      if fx != CoreImpact and (side == 0 or tick mod 40 == 0): w.show fx, p, by = Rival, dir = point(1, 0)
    w.tell Event(kind: HitBlocked, unit: int8(Player + 1), other: int8(Rival))
    w.tell Event(kind: Healed, unit: int8(Rival), other: int8(Rival), at: p, amount: 80)

proc testHiddenPicture() =
  # Not Mira: her image, which is in sight, mirrors her way.
  let a = newFight([Halley, Moss, Newt, Halley])
  let b = newFight([Halley, Moss, Newt, Halley])
  a.w.put Rival, point(26, 8)
  b.w.put Rival, point(26, -8)
  a.w.heroes[Rival].has = {Umbrella, Superball}
  b.w.heroes[Rival].has = {Glove}
  for tick in 0..<300:
    a.w.step
    b.w.step
    a.w.act tick, 0
    b.w.act tick, 1
    a.look
    b.look
    check not a.fx.seen.units[Rival].isSeen, "they are hidden"
    let told = sameFrame(a.fx, b.fx)
    check a.fx.shook == b.fx.shook and a.fx.focus == b.fx.focus, "the camera tells of them"
    check told == "", "tells of a hidden enemy: " & told

proc hunt(p: Point): Fight =
  ## A hidden Nox at `p`. She turns day to night and attacks, but doesn't leap:
  ## enemies are warned of where she lands.
  result = newFight([Moss, Mira, Nox, Moss])
  result.w.units[Rival].p = p
  result.w.units[Rival].prev = p

proc testHiddenNox() =
  let a = hunt(point(24, 5))
  let b = hunt(point(27, -6))
  var hadNight = false
  for tick in 0..<720:
    for f in [a, b]:
      f.w.heroes[Rival].input = Input(aim: point(40, 0), attack: tick > 200 and tick < 260)
      if tick == 5: f.w.heroes[Rival].input.casts = {R}
      f.w.step
      f.w.sight[0][Rival] = Unseen
      f.w.known[0].excl Rival
      f.w.units[Rival].revealUntil = Never
      f.look
    check not a.fx.seen.units[Rival].isSeen, "she is hidden"
    let told = sameFrame(a.fx, b.fx)
    check a.fx.shook == b.fx.shook, "it shakes"
    check told == "", "tells where she is: " & told
    if a.fx.seen.isEclipsed: hadNight = true
  check hadNight, "she made it night"

proc testSecrets*() =
  testSnapshot()
  testNoticed()
  testCopy()
  testHiddenPicture()
  testHiddenNox()
