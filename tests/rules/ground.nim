## The systems of `game`: the arena, moving, the moon, hurting and
## holding, what is on the field, sight, a hero's turn and the day.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, moon, motion, passives, sight, spawn, state,
  step, turn]

const East = Point(x: 1, z: 0)

# A field to try things on

proc newField(): World =
  ## Laikas, without day, moon and crab. Heroes 0 and 1 are west's, 3 and 4 are east's.
  result = newWorld(2)
  result.isSandbox = true
  const seats: array[4, HeroId] = [0, 1, 3, 4]
  for i in 0..3:
    let h = seats[i]
    addHero result, h, Laika, (if h < 3: 0'i8 else: 1'i8)
    put result, h, point(if h < 3: -20'f32 else: 20'f32, float32(i) * 3 - 4.5)

proc aim(w: var World; h: UnitId; at: Point) = w.heroes[h].input.aim = at

func blow(by, target: UnitId; damage: float32; press: int32 = 1; slot = Q): Hit =
  Hit(origin: Origin(unit: by, slot: slot, press: press), target: target, damage: damage)

# The arena

proc testArena() =
  let ray = firstHit(Point(), point(0, -1), 40, 0.35)
  check ray.hit and near(ray.d, 12.85, 0.01), "the gong stands at z -14.5"
  check ray.onSolid and ray.solid.kind == Gong
  for x in -30..30:
    for z in -18..18:
      let p = putInside(point(float32(x) * 1.4, float32(z) * 1.4), 1)
      if hasRoom(p, 1):
        check hasRoom(p, 0.5)
      if isRoomy(p):
        check hasRoom(p, MoonRadius, true), "nothing is near a roomy place"
  # It leaves out what is far away, and must still find the first.
  for i in 0..<2000:
    let p = putInside(point(float32(i mod 83) - 41, float32(i mod 37) - 18), 1)
    let dir = headingDir(float32(i) * 0.37)
    let ray = firstHit(p, dir, 60, 0.4)
    for j in 0..<TallSolids:
      let one = Solids.items[j].meets(p, dir, 60, 0.4)
      check not one.hit or one.d >= ray.d - 0.0001
    var isFree = insideBy(p) >= 1
    for j in 0..<Solids.len:
      if distance(p, nearest(Solids.items[j], p)) < Solids.items[j].r + 1:
        isFree = false
    check hasRoom(p, 1) == isFree
  check not canArrive(Cores[1], 0) and canArrive(Cores[1], 1)
  check near(towardMiddle(Point()), Point())
  for team in 0..1:
    let way = towardCore(Point(), int8(team))
    check near(way.length, 1) and way.dot(Cores[team]) > 0

# Moving

proc testFlights() =
  var w = newField()
  leap w, 0, w.units[0].p + point(6, 0), 30, 4
  let goal = w.units[0].motion.goal
  check not near(goal, w.units[0].p, 1)
  run w, 15
  check w.units[0].h > 3, "at its peak halfway"
  check near(w.placeIn(0, 15), goal, 0.01)
  run w, 15
  check w.units[0].motion.kind == Free and near(w.units[0].p, goal, 0.02)
  check w.units[0].h == 0

proc testWalk() =
  var w = newField()
  let start = w.units[0].p
  w.heroes[0].input = Input(walk: Along, way: East, aim: point(30, 0))
  run w, 60
  let went = distance(start, w.units[0].p)
  check went > 5.5 and went < 6.1, "at a speed of 6"
  w.heroes[0].input = Input(walk: To, way: start, aim: point(30, 0))
  run w, 120
  check within(w.units[0].p, start, 0.2)

proc testWallsStop() =
  var w = newField()
  let p = point(-10, 4)
  put w, 0, p
  put w, 3, point(-16, 4)
  wall w, Wall(kind: MossHedge, owner: 0, a: point(-13, 0), b: point(-13, 8),
    solidAt: w.tick, until: w.tick + 200)
  w.step
  check not w.isClear(point(-16, 4), p, 1) and w.isClear(point(-16, 4), p, 0)
  w.heroes[3].input = Input(walk: Along, way: East, aim: p)
  run w, 60
  check w.units[3].p.x < -13, "a hedge stops the enemy"
  w.heroes[0].input = Input(walk: Along, way: -East, aim: p)
  run w, 60
  check w.units[0].p.x < -13, "and lets friends through"
  run w, 120
  check w.walls.top == 0

# The moon

proc testKicks() =
  var w = newField()
  rollIn w, Point(), naps = false
  check near(w.kicked(0, East, 6.5), point(6.5, 0))
  w.units[MoonPlace].v = point(8, 0)
  check near(w.kicked(0, East, 6.5), point(11.25, 0))
  w.units[MoonPlace].v = point(21, 0)
  check w.kicked(0, East, 40).length <= MoonTop + 0.001
  w.units[MoonPlace].v = Point()
  check near(w.kicked(0, -East, 6.5), Point()), "nobody scores an own goal"
  w.units[MoonPlace].v = point(-8, 0)
  check near(w.kicked(0, -East, 6.5), point(-1.5, 0)), "but it can be braked"

proc testHitMoon() =
  var w = newField()
  rollIn w, Point(), naps = false
  put w, 0, point(-5, 0)
  check w.hurt(blow(0, MoonPlace, 50))
  check near(w.units[MoonPlace].v, normalized(East + towardCore(Point(), 1) * 0.54) * 6.5, 0.05),
    "mostly away from the hero, a little along the way to the core"
  check w.hits.len == 0, "a kick isn't a hit"
  check w.moon.owner == 0 and w.moon.by == 0 and w.heroes[0].score.kicks == 1
  let v = w.units[MoonPlace].v
  hurt w, blow(0, MoonPlace, 50)
  check w.units[MoonPlace].v == v, "one press kicks once"
  var copy = blow(0, MoonPlace, 50, press = 2)
  copy.origin.isCopy = true
  hurt w, copy
  check w.units[MoonPlace].v == v
  hurt w, blow(0, MoonPlace, 50, press = 3, slot = R)
  check w.units[MoonPlace].v.x > v.x + 5

proc testRolling() =
  var w = newField()
  check near(w.slope, 0)
  rollIn w, point(10, 0), naps = false
  check near(w.slope, SlopeStart) and near(w.slope(600), SlopeStart + 0.4)
  run w, 60
  check w.units[MoonPlace].p.x > 10, "downhill, away from the middle"
  let side = w.moon.ahead.side
  let expected = w.tick + w.hitsIn
  check side == 1
  let ball = w.units[MoonPlace]
  check w.scores(ball.p, ball.v, w.hitsIn + 15) == side
  check w.scores(ball.p, ball.v, w.hitsIn - 15) == NoTeam
  check w.scores(point(-30, 0), point(-20, 0), 120) == 0
  let soon = w.moonIn(60)
  run w, 60
  check near(w.units[MoonPlace].p, soon, 0.3)
  while w.moon.phase == Play: w.step
  check w.lastSlam.team == side and w.windows[1] == CoreWindows - 1
  check abs(w.tick - expected) <= 15, "the forecast is right to a quarter second"

proc testBounce() =
  var w = newField()
  rollIn w, point(0, -8), point(0, -12), naps = false
  var rung = 0
  var most: float32 = 0
  for i in 0..<60:
    w.step
    rung += w.count(PostRung) + w.count(MoonThudded)
    most = max(most, w.units[MoonPlace].v.z)
  check rung > 0 and most > 5, "it comes back from the gong"

proc testThrowAndFlip() =
  var w = newField()
  rollIn w, point(-6, 0), naps = false
  check w.throwMoon(0, East, 9, 30)
  check not w.isLooseMoon and not w.throwMoon(1, East, 9, 30)
  let goal = w.units[MoonPlace].motion.goal
  check near(goal, point(3, 0), 0.3)
  run w, 30
  check w.isLooseMoon and near(w.units[MoonPlace].p, goal, 0.2)
  check near(w.units[MoonPlace].v.x, 5, 0.3)

  rollIn w, point(-12, 3), naps = false
  check w.flipMoon(0)
  let p = w.units[MoonPlace].p
  check p.x > 0 and distance(p, Cores[1]) > MoonFlipGap - 1
  run w, 60
  check near(w.units[MoonPlace].p, p, 0.05), "it naps"

proc testMoonHurts() =
  var w = newField()
  rollIn w, point(4, 0), point(8, 0), naps = false
  put w, 3, point(7.4, 0)
  let before = w.units[3].hp
  let armor = w.units[3].stats.armor
  w.step
  let lost = before - w.units[3].hp
  check near(lost, (MoonHurt + MoonHurtPerSpeed * 8) * 100 / (100 + armor), 2)

# Hurting and holding

proc testDamage() =
  var w = newField()
  w.units[3].stats.armor = 25
  let full = w.units[3].hp
  check w.hurt(blow(0, 3, 100))
  check near(full - w.units[3].hp, 80, 0.01)
  check w.hits.len == 1 and near(w.hits.items[0].done, 80, 0.01)
  shield w, 3, 50, 60
  hurt w, blow(0, 3, 100)
  check near(full - w.units[3].hp, 110, 0.01), "the shield took 50"
  check near(w.shieldOf(3), 0)
  check not w.hurt(blow(1, 0, 100)), "not a friend"
  w.units[3].guardUntil = w.tick + 10
  check not w.hurt(blow(0, 3, 100))
  var tap = blow(0, 3, 10, slot = Basic)
  tap.kind = Basic
  check w.hurt(tap), "a guard stops only abilities"

proc testStun() =
  var w = newField()
  let origin = Origin(unit: 0, slot: Q, press: 1)
  var holds: array[3, int32] = [0, 0, 0]
  for i in 0..2:
    check w.stun(3, ticks(0.7), origin)
    let at = w.buffOf(3, Stunned)
    holds[i] = w.units[3].buffs.items[at].until - w.tick
    unbuff w, 3, Stunned
  check holds == [ticks(0.7), ticks(0.455), ticks(0.28)]
  run w, 300
  check w.stun(3, 60, origin)
  check Stun in w.units[3].flags
  check w.units[3].buffs.items[0].until - w.tick == HoldLongest
  let p = w.units[3].p
  w.heroes[3].input = Input(walk: Along, way: East)
  run w, 30
  check near(w.units[3].p, p), "stunned heroes stay"
  run w, 30
  check w.units[3].p.x > p.x

proc testThrown() =
  var w = newField()
  let origin = Origin(unit: 0, slot: Q, press: 1)
  check w.throwUp(3, ticks(0.5), origin)
  var peak: float32 = 0
  for i in 0..<30:
    w.step
    peak = max(peak, w.units[3].h)
  check near(peak, 1.375, 0.02)
  check w.units[3].h == 0
  w.step
  check Air notin w.units[3].flags
  check not w.throwUp(3, ticks(0.5), origin), "not again so soon"
  run w, AirPause
  check w.throwUp(3, ticks(0.5), origin)

proc testSlowAndLead() =
  var w = newField()
  let origin = Origin(unit: 0, slot: Q, press: 1)
  let speed = w.units[3].stats.speed
  slow w, 3, 0.3, 60, origin
  slow w, 3, 0.5, 30, origin, Pricked
  check near(w.units[3].stats.speed, speed * 0.5, 0.01), "only the strongest"
  run w, 40
  check near(w.units[3].stats.speed, speed * 0.7, 0.01)
  incl w.heroes[4].has, LeadBoots
  check not w.throwUp(4, 30, origin) and not w.shove(4, East * 3, 20, origin)
  check w.stun(4, 30, origin)
  check w.shove(3, East * 2, 20, origin)

proc testRiders() =
  var w = newField()
  var hit = blow(0, 3, 20)
  hit.slow = 0.4
  hit.slowFor = 60
  hit.stunFor = 20
  hit.airFor = 30
  hit.throw = East * 2
  let p = w.units[3].p
  hurt w, hit
  check w.units[3].flags * {Stun, Air, Slow} == {Stun, Air, Slow}
  check w.hits.len == 1, "one hit with all that came with it"
  run w, 31
  check near(w.units[3].p, p + East * 2, 0.1)

proc testMoreOfShots() =
  # A shot brings a stun along, and heroes can hop over one in the floor.
  var w = newField()
  put w, 0, point(-6, 0)
  put w, 3, point(4, 0)
  shoot w, Shot(kind: MossAcorn, origin: Origin(unit: 0, slot: Q, press: 1),
    p: point(-5, 0), dir: East, speed: 30, damage: 10, range: 20, stunFor: 40)
  run w, 30
  check Stun in w.units[3].flags and w.stopped.isEmpty

  w = newField()
  put w, 0, point(-6, 0)
  put w, 3, point(4, 0)
  let i = w.shoot(Shot(kind: ThumpRipple, origin: Origin(unit: 0, slot: Q, press: 1),
    p: point(3, 0), dir: East, speed: 10, damage: 10, range: 20)).index
  w.heroes[3].hopUntil = w.tick + 30
  letHop w, i
  check 3 in w.shots.items[i].hits
  w.shots.items[i].p = point(10, 0)
  letHop w, i
  check 3 notin w.shots.items[i].hits
  stopShot w, i, Gone
  stopShot w, i, Gone
  check w.count(ShotEnded) == 1

proc testKnockOut() =
  var w = newField()
  hurt w, blow(1, 3, 10)
  hurt w, blow(0, 3, 9999)
  check not w.units[3].alive and w.heroes[3].where == Sky
  check w.hits.items[1].felled
  check w.kills[0] == 1 and w.heroes[0].score.kills == 1
  check w.knockOuts[3].killer == 0 and 1 in w.knockOuts[3].helpers
  let up = w.tick
  while w.heroes[3].where != Ground and w.tick < up + 1000: w.step
  let away = w.tick - up
  check abs(away - ticks(6) - LandingFor) <= 2, "six seconds, then the fall"
  check w.units[3].hp == w.units[3].stats.maxHp
  check distance(w.units[3].p, Cores[0]) >= LandingFromCore

proc testLandingKnocksOut() =
  var w = newField()
  put w, 0, point(0, 6)
  hurt w, blow(0, 3, 9999)
  w.heroes[3].input = Input(picksLand: true, land: point(1, 6))
  while w.heroes[3].where != Ground and w.tick < 1000:
    w.units[0].hp = 1
    w.step
  check w.heroes[0].where == Sky, "somebody lands on hero 0"
  check w.knockOuts[0].killer == 3 and w.knockOuts[0].cause == ByLanding

# Shots, waves, zones, tracks, props

proc testShots() =
  var w = newField()
  put w, 0, point(-6, 0)
  put w, 3, point(4, 0)
  let full = w.units[3].hp
  let shot = w.shoot(Shot(kind: MossAcorn, origin: Origin(unit: 0, slot: Q, press: 1),
    p: point(-5, 0), dir: East, speed: 30, damage: 100, range: 20))
  w.step
  check w.shots.items[shot.index].flown == 0, "it flies from the next tick on"
  run w, 40
  check not w.shots.has(shot) and w.units[3].hp < full

  # Over two cushions, then back into the enemy.
  w = newField()
  put w, 0, point(-6, 0)
  put w, 3, point(6, 0)
  let bank = w.shoot(Shot(kind: MossAcorn, origin: Origin(unit: 0, slot: Q, press: 1),
    p: Point(), dir: point(0, -1), speed: BankSpeed, damage: 100, banks: true))
  var bounces = 0
  for i in 0..<60:
    w.step
    bounces += w.count(ShotBounced)
  check bounces >= 1
  check near(bankBonus(w.shots.items[bank.index]), float32(bounces) * BankPerBounce)
  run w, 400
  check w.shots.top == 0

proc testReflect() =
  var w = newField()
  put w, 0, point(-6, 0)
  put w, 3, point(4, 0)
  buff w, 3, Buff(kind: MossSpin, by: 3, until: w.tick + 100, flags: {Reflect})
  let full = w.units[0].hp
  shoot w, Shot(kind: MossAcorn, origin: Origin(unit: 0, slot: Q, press: 1),
    p: point(-5, 0), dir: East, speed: 30, damage: 100, range: 20)
  run w, 60
  check w.units[3].hp == w.units[3].stats.maxHp and w.units[0].hp < full

proc testWaves() =
  var w = newField()
  put w, 0, point(-6, 0)
  put w, 3, point(0, 0)
  put w, 4, point(0, 5)
  let wave = w.wave(Wave(kind: ThumpRing, origin: Origin(unit: 0, slot: Q, press: 1),
    p: point(-6, 0), speed: 12, reach: 12, damage: 50))
  run w, 20
  check w.waveComes(3)
  w.heroes[3].readyAt[Space] = w.tick + 300
  w.heroes[3].input.casts = {Space}
  w.step
  check Hop in w.units[3].flags, "SPACE hops while it rests"
  var cleared = 0
  for i in 0..<20:
    w.step
    cleared += w.count(WaveCleared)
  check cleared == 1
  run w, 40
  check not w.waves.has(wave)

proc testZones() =
  var w = newField()
  put w, 0, point(-6, 0)
  put w, 3, point(2, 0)
  let zone = Zone(kind: CoreShadow, origin: Origin(unit: 0), team: 0, p: Point(), dir: East,
    r: 3, armAt: 0, until: 0)
  check 3 in w.inside(zone)
  check 0 notin w.inside(zone)
  w.units[3].p = point(3.1, 0)
  check 3 in w.inside(zone), "a hero is a little wider than a point"
  w.units[3].p = point(3.2, 0)
  check 3 notin w.inside(zone)
  var strip = zone
  strip.shape = Strip
  strip.width = 1
  strip.r = 8
  w.units[3].p = point(6, 0.9)
  check 3 in w.inside(strip)
  w.units[3].p = point(6, 1.5)
  check 3 notin w.inside(strip)
  w.units[3].p = point(-1, 0)
  check 3 notin w.inside(strip)
  let kept = w.zone(Zone(kind: CoreShadow, origin: Origin(unit: 0), p: Point(), r: 3,
    armAt: w.tick + 10, until: w.tick + 40, every: 10))
  run w, 10
  check w.zones.has(kept) and w.zones.items[kept.index].isArmed
  run w, 32
  check not w.zones.has(kept)

proc testTracks() =
  var w = newField()
  put w, 0, point(-6, 0)
  put w, 3, point(-20, 8)
  put w, 4, point(-20, -8)
  let shot = w.shoot(Shot(kind: MossAcorn, origin: Origin(unit: 0, slot: Q, press: 1),
    p: point(-5, 0), dir: East, speed: 20, damage: 10, range: 10))
  let track = w.track(Track(kind: DigbyRidge, origin: Origin(unit: 0), half: 1, life: 30,
    shot: shot))
  run w, 21
  check w.tracks.has(track)
  let i = track.index
  check near(w.tracks.items[i].head, w.shots.items[shot.index].flown, 0.5)
  check w.tracks.items[i].tail == 0
  run w, 25
  check w.tracks.has(track) and w.tracks.items[i].tail > 2
  check near(w.tracks.items[i].head, 10, 0.2)
  run w, 40
  check not w.tracks.has(track), "the tail has caught up"

proc testProps() =
  var w = newField()
  let prop = w.prop(Prop(kind: LaikaSputnik, owner: 0, until: w.tick + 30, isSolid: true,
    isTarget: true), Unit(p: point(-3, 0), r: 0.6, hp: 40))
  let u = unitOf(prop)
  check w.units[u].team == 0 and w.units[u].alive
  w.step
  check w.hurt(blow(3, u, 10)) and w.units[u].hp == 30
  hurt w, blow(3, u, 100)
  check not w.units[u].alive and not w.props.has(prop)
  w.step
  let other = w.prop(Prop(kind: LaikaSputnik, owner: 0, until: w.tick + 5),
    Unit(p: point(-3, 0)))
  run w, 8
  check not w.props.has(other) and not w.units[unitOf(other)].alive

# Keys

proc testCasts() =
  var w = newField()
  aim w, 0, point(0, 0)
  w.heroes[0].input.casts = {Q}
  w.step
  check w.count(HasCast) == 1 and w.heroes[0].casting.slot == Q
  check w.heroes[0].readyAt[Q] - w.tick == Heroes[Laika].abilities[Q].cooldown
  check w.heroes[0].input.casts == {}
  let press = w.heroes[0].press[Q]
  run w, 60
  check w.heroes[0].casting.slot == Basic
  w.heroes[0].readyAt[Q] = w.tick + 10
  w.heroes[0].input.casts = {Q}
  w.step
  check w.heroes[0].queued.slot == Q, "a moment too early: it waits"
  var again = 0
  for i in 0..<15:
    w.step
    again += w.count(HasCast)
  check again == 1 and w.heroes[0].press[Q] != press

proc testCutOff() =
  # A cast that is stopped before it fires comes back soon; R as well.
  var w = newField()
  aim w, 0, Point()
  w.heroes[0].input.casts = {R}
  w.step
  check w.heroes[0].casting.slot == R and not w.heroes[0].casting.fired
  check w.stun(0, 30, Origin(unit: 3, slot: Q, press: 9))
  check w.heroes[0].casting.slot == Basic
  check w.heroes[0].readyAt[R] - w.tick == ticks(3)
  run w, 60
  w.heroes[0].readyAt[R] = w.tick
  w.heroes[0].input.casts = {R}
  w.step
  hurt w, blow(3, 0, 9999)
  check w.heroes[0].casting.slot == Basic
  check w.heroes[0].readyAt[R] - w.tick == ticks(3)

proc testAttack() =
  var w = newField()
  put w, 0, point(-3, 0)
  put w, 3, point(1, 0)
  aim w, 0, point(1, 0)
  w.heroes[0].input.attack = true
  let full = w.units[3].hp
  check w.target(0) == Nobody or w.target(0) == 3
  run w, LookEvery
  check w.target(0) == 3
  run w, 60
  let power = w.units[0].stats.power
  let one = power * 100 / (100 + w.units[3].stats.armor)
  check near(full - w.units[3].hp, one, 0.5), "one attack in a second"

proc testVentAndHole() =
  var w = newField()
  let vent = TheArena.vents[0]
  put w, 0, vent.p
  w.step
  check w.units[0].motion.kind == Vent
  let goal = w.units[0].motion.goal
  run w, VentFor
  check near(w.units[0].p, goal, 0.05) and distance(goal, vent.p) > 5

  put w, 1, point(-8, 5)
  check w.hole(point(-8, 5), 10, 120, Origin(unit: 0))
  run w, 13
  check w.units[1].motion.kind == Tunnel
  run w, HoleFor + 2
  check w.units[1].motion.kind == Free and w.units[1].p.x > 6
  let p = w.units[1].p
  run w, 60
  check near(w.units[1].p, p, 0.1), "not back at once"

# The crab

proc testCrab() =
  var w = newField()
  w.isSandbox = false
  w.moon.until = 100000
  w.step
  check w.units[CrabPlace].alive and w.units[CrabPlace].hp == CrabHp
  let armor = w.units[CrabPlace].stats.armor
  hurt w, blow(0, CrabPlace, 100)
  check near(CrabHp - w.units[CrabPlace].hp, 32000 / (100 + armor), 0.1)
  hurt w, blow(0, CrabPlace, 9999)
  check w.units[CrabPlace].team == 0 and w.units[CrabPlace].hp == CrabHp
  check w.heroes[0].score.crabs == 1
  hurt w, blow(3, CrabPlace, 9999)
  check near(w.units[CrabPlace].hp, CrabHp * CrabKeeps, 0.5), "it can't turn at once"
  let x = w.units[CrabPlace].p.x
  run w, 60
  check near(w.units[CrabPlace].p.x - x, HaulSpeed, 0.1)

# Sight

proc testSight() =
  var w = newField()
  let far = point(-14, 0)
  put w, 0, far
  put w, 1, point(-38, 0)
  put w, 3, far + point(21, 0)
  run w, LookEvery
  check w.canSee(0, 3) and not w.isNight
  put w, 3, far + point(23, 0)
  run w, LookEvery
  check w.sight[0][3] == Unseen and w.isHidden(0, 3)
  # At night, away from every light.
  w.eclipseUntil = w.tick + 1000
  check w.isNight
  var dark = Point()
  var isFound = false
  for z in -12..12:
    for x in -6..6:
      let p = point(float32(x), float32(z))
      if not isFound and w.isDark(p) and grassAt(p) < 0 and hasRoom(p, 1):
        for far in [9'f32]:
          let q = p - point(far, 0)
          if hasRoom(q, 1) and grassAt(q) < 0 and w.isClear(p, q):
            dark = p
            isFound = true
  check isFound
  put w, 3, dark
  put w, 0, dark - point(9, 0)
  run w, LookEvery
  check w.sight[0][3] == Seen
  put w, 0, dark - point(14, 0)
  run w, LookEvery
  check w.sight[0][3] == Eyes and 3 in w.known[0], "known, for they were made out"
  put w, 0, dark - point(19, 0)
  run w, LookEvery
  check w.sight[0][3] == Unseen and 3 notin w.known[0]
  put w, 0, dark - point(14, 0)
  run w, LookEvery
  check w.sight[0][3] == Eyes and 3 notin w.known[0], "only somebody's eyes"

# The day

proc runTo(w: var World; phase: MoonPhase; most: int32): int32 =
  ## Ticks until then.
  let start = w.tick
  while w.moon.phase != phase and w.tick - start < most: w.step
  check w.moon.phase == phase
  result = w.tick - start

proc testDay() =
  var w = newWorld(3)
  for h in 0..<MaxHeroes: addHero w, h, Laika, (if h < 3: 0'i8 else: 1'i8)
  w.step
  check w.heroes[0].where == Sky
  let day = w.runTo(Drop, 4000)
  check abs(day - SoonFor - DayFor) <= 3
  check w.night == 1
  check w.runTo(Play, 200) == MoonDropFor
  check not w.units[CrabPlace].alive
  let play = w.tick
  while w.moon.phase == Play and not w.moon.isFed: w.step
  if w.moon.isFed: check abs(w.tick - play - MoonPatience) <= 1
  let shot = w.shoot(Shot(kind: MossAcorn, origin: Origin(unit: 0), p: point(0, 6),
    dir: point(0, 1), speed: 0.1, range: 100))
  discard w.runTo(Slam, ticks(20))
  check w.windows[0] + w.windows[1] == 2 * CoreWindows - 1
  check w.runTo(Back, 300) == MoonSlamFor
  check not w.shots.has(shot), "dawn clears the field"
  for h in 0..<MaxHeroes: check w.heroes[h].isDawn or w.heroes[h].where != Ground
  check w.runTo(Up, 300) == MoonBackFor
  check w.units[CrabPlace].alive and not w.isNight

proc testMorningForgets() =
  ## Each night goes by its own crab, and each morning by the new one.
  var w = newWorld(3)
  for h in 0..<MaxHeroes: addHero w, h, Laika, (if h < 3: 0'i8 else: 1'i8)
  for x in [19'f32, -19'f32]:
    w.units[CrabPlace].p = point(x, 0)
    while w.moon.phase != Drop and w.tick < 20000:
      w.step
      if w.units[CrabPlace].alive and not w.moon.warned: w.units[CrabPlace].p = point(x, 0)
    check near(w.moonAt, point(x, 0)), "over the crab"
    discard w.runTo(Slam, 20000)
    discard w.runTo(Up, 1000)
    check near(w.units[CrabPlace].p, Point())
    while w.heroes[0].where == Sky and w.tick < 20000: w.step
    for h in 0..<MaxHeroes:
      check within(w.heroes[h].land, Point(), 7), "around the crab"
      for i in 0..<h: check not within(w.heroes[h].land, w.heroes[i].land, 1), "apart"

proc testLastWindow() =
  var w = newField()
  w.windows[1] = 1
  rollIn w, point(30, 0), point(12, 0), naps = false
  discard w.runTo(Slam, 600)
  check w.over and w.winner == 0
  check not w.hurt(blow(0, 3, 10))
  run w, 300

proc testGround*() =
  testArena()
  testFlights()
  testWalk()
  testWallsStop()
  testKicks()
  testHitMoon()
  testRolling()
  testBounce()
  testThrowAndFlip()
  testMoonHurts()
  testDamage()
  testStun()
  testThrown()
  testSlowAndLead()
  testRiders()
  testMoreOfShots()
  testKnockOut()
  testLandingKnocksOut()
  testShots()
  testReflect()
  testWaves()
  testZones()
  testTracks()
  testProps()
  testCasts()
  testCutOff()
  testAttack()
  testVentAndHole()
  testCrab()
  testSight()
  testDay()
  testMorningForgets()
  testLastWindow()
