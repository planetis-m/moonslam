## Moss: his flowers, the seed, the spin, the hedge, what they do to the moon,
## and what is left when something stops him.
##
## His power is 114.4. The foes are Halleys, whose armor takes a part of all
## damage.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[combat, defs, moon, motion, rules, spawn, state, step, turn]

const
  Seed: float32 = 221.56      ## 147.2 + 0.65 * 114.4
  Spin: float32 = 122.56 * Taken ## 76.8 + 0.4 * 114.4

proc newField(foe: Point; p = Start): World =
  ## Moss as 0 and a foe as 3, without day, moon and crab.
  newDuel(Moss, foe, p)

proc wound(w: var World; h: UnitId; hp: float32) =
  ## Hurt so lately that nobody heals by themselves.
  w.units[h].hp = hp
  w.units[h].hurtAt = w.tick

func flower(w: World): int =
  ## The first there is, or -1.
  result = -1
  for i in countdown(w.zones.top - 1, 0):
    if w.zones.place[i] in {New, Used} and w.zones.items[i].kind == MossFlower: result = i

proc newFlower(): World =
  ## He has just walked far enough for one.
  result = newField(point(30, 5), point(-20, 20))
  result.heroes[0].input.walk = Along
  result.heroes[0].input.way = point(1, 0)
  while result.flower < 0 and result.tick < 200: step result
  result.heroes[0].input.walk = Stand
  check result.flower >= 0

# Flowers

proc testFlower() =
  var w = newFlower()
  let i = w.flower
  let p = w.zones.items[i].p
  check p.x > -11 and p.x < -10.8 and near(p.z, 20)
  check w.zones.items[i].armAt == w.tick + ticks(0.4)
  check w.zones.items[i].until == w.tick + ticks(20.4) and w.units[0].look[1] == 1
  # Not for himself, and only once it is open. A friend gets 30 + 3% of 992.
  enter w, 1, Halley, p
  wound w, 0, 1000
  wound w, 1, 500
  run w, 23
  check w.units[1].hp == 500
  var blooms = 0
  for n in 0..<9:
    step w
    blooms += w.shown(MossBloom)
  check near(w.units[1].hp, 559.76) and w.units[0].hp == 1000
  check blooms == 1 and w.flower < 0 and w.units[0].look[1] == 0

proc testAlarm() =
  var w = newFlower()
  let i = w.flower
  w.units[3].p = w.zones.items[i].p
  var alarms = 0
  for n in 0..<60:
    step w
    alarms += w.shown(MossAlarm)
  check alarms == 1 and w.zones.items[i].look == 1 and w.lights.len > 0
  w.units[3].p = point(30, 5)
  run w, 75
  check w.zones.items[i].look == 0 and w.lights.len == 0 and w.flower == i

proc testGarden() =
  # No more than 8, and none beside another.
  var w = newField(point(30, -20), point(-40, 20))
  var most: float32 = 0
  for i in 0..<1500:
    w.heroes[0].input.walk = To
    w.heroes[0].input.way = if (i div 700) mod 2 == 0: point(30, 20) else: point(-40, 20)
    step w
    most = max(most, w.units[0].look[1])
  check most >= 6 and most <= 8
  for i in 0..<w.zones.top:
    for j in 0..<i:
      if w.zones.place[i] == Used and w.zones.place[j] == Used and
          w.zones.items[i].until > w.tick + 30 and w.zones.items[j].until > w.tick + 30:
        check distance(w.zones.items[i].p, w.zones.items[j].p) > 3

# Q

proc testSeed() =
  # Through a friend, off the edge at z -29.65 and into an enemy: 1.2 times.
  var w = newField(point(4, -14), point(4, -20))
  enter w, 1, Halley, point(4, -24)
  wound w, 1, 300
  press w, Q, point(4, -28)
  check w.heroes[0].readyAt[Q] == w.tick + ticks(7.5)
  var mends = 0
  while w.lost(3) == 0 and w.tick < 100:
    step w
    mends += w.shown(MossMend)
  check near(w.units[1].hp, 300 + Seed, 0.1) and mends == 1
  check near(w.lost(3), Seed * 1.2 * Taken, 0.1) and Root in w.units[3].flags
  check w.shown(MossBramble) == 1
  let tied = w.buffOf(3, Rooted)
  check tied >= 0 and w.units[3].buffs.items[tied].until == w.tick + ticks(0.7)

proc testSeedKick() =
  var w = newField(point(30, 5))
  rollIn w, point(-12, 5)
  press w, Q, point(-12, 5)
  while w.units[MoonPlace].v == Point() and w.tick < 100: step w
  check near(w.units[MoonPlace].v.length, KickAbility, 0.2)

proc testCopy() =
  # The backfire heals and hurts 0.6 as much, and the moon ignores it.
  var w = newField(point(-10, 5))
  enter w, 1, Halley, point(-15, 5)
  wound w, 1, 300
  castCopy w, 0, Q, w.units[3].p, 0.6
  run w, 30
  check near(w.units[1].hp, 300 + Seed * 0.6, 0.1) and near(w.lost(3), Seed * 0.6 * Taken, 0.1)
  w = newField(point(30, 5))
  rollIn w, point(-12, 5)
  castCopy w, 0, Q, point(-12, 5), 0.6
  run w, 60
  check w.units[MoonPlace].v == Point()

# SPACE

proc testSpin() =
  var w = newField(point(-16, 5.5))
  press w, Space, point(-10, 5)
  let flight = w.units[0].motion
  check flight.kind == Dash and near(distance(flight.start, flight.goal), 9)
  check flight.until - w.tick == ticks(0.5) and w.heroes[0].readyAt[Space] == w.tick + ticks(11)
  check w.units[0].actFor == ticks(0.5)
  # A shot flies back.
  add w, Shot(kind: HalleyBolt, origin: Origin(unit: 3), p: point(-16, 5), dir: point(-1, 0),
    speed: 30, range: 20, damage: 100)
  var bonks = 0
  for i in 0..<35:
    step w
    if i == 5: check Reflect in w.units[0].flags and w.units[0].look[2] > 0.5
    bonks += w.shown(MossBonk)
  check w.lost(0) == 0 and near(w.lost(3), Spin + 100 * Taken) and bonks == 1
  check Reflect notin w.units[0].flags and w.units[0].look[2] == 0
  check near(w.units[0].p.x, -11, 0.1) and w.units[3].p.z > 7, "knocked aside"

proc testSave() =
  # A moon at 10 toward his core goes back at 10, but for the drag before.
  var w = newField(point(30, 5), point(-6, 0))
  rollIn w, Point(), point(-10, 0)
  press w, Space, Point()
  var saves = 0
  while w.units[MoonPlace].v.x < 0 and w.tick < 60:
    step w
    saves += w.shown(MossSave)
  check w.units[MoonPlace].v.x > 9 and w.units[MoonPlace].v.x < 10 and saves == 1
  check w.moon.owner == 0 and w.heroes[0].score.kicks == 1
  let back = w.units[0].motion
  check back.kind == Knock and back.goal.x < back.start.x and Reflect in w.units[0].flags
  run w, 60
  check w.heroes[0].score.kicks == 1

  # A resting one gets the ordinary kick.
  w = newField(point(30, 5), point(-6, 0))
  rollIn w, Point()
  press w, Space, Point()
  while w.units[MoonPlace].v.x == 0 and w.tick < 60: step w
  check near(w.units[MoonPlace].v.x, KickAbility, 0.05)

# R

proc testHedge() =
  # From edge to edge at x -20: 30 each way, 4 pieces each.
  var w = newField(point(-20.2, 4), point(-20, 0))
  enter w, 1, Halley, point(-20.2, -4)
  press w, R, point(-20, 10)
  check w.heroes[0].readyAt[R] == w.tick + ticks(40)
  while w.walls.alive == 0 and w.tick < 60: step w
  let begun = w.tick
  check w.walls.alive == 8 and w.shown(MossHedge) == 1
  var sum: float32 = 0
  for i in 0..<8:
    let wall = w.walls.items[i]
    check near(wall.a.x, -20) and near(wall.b.x, -20) and abs(wall.a.z) < abs(wall.b.z)
    check wall.bornAt >= begun and wall.solidAt - wall.bornAt in 30'i32..32'i32
    check wall.until - wall.solidAt == ticks(6)
    sum += distance(wall.a, wall.b)
  check near(sum, 60)
  # The enemy ends up beside it, step by step; the friend stays.
  for i in 0..<60:
    step w
    check distance(w.units[3].p, w.units[3].prev) < 0.3
  check w.units[3].p.x < -21.55 and near(w.units[3].p.z, 4, 0.3) and w.lost(3) == 0
  check near(w.units[1].p.x, -20.2)
  for h in [1, 3]:
    w.heroes[h].input.walk = Along
    w.heroes[h].input.way = point(1, 0)
  run w, 30
  check near(w.units[3].p.x, -21.6, 0.05) and w.units[1].p.x > -18
  run w, 400
  check w.walls.alive == 0 and w.units[3].p.x > -20

proc testHedgeJump() =
  # Who comes down in it gets out of it.
  var w = newField(point(-15, 8), point(-20, 0))
  press w, R, point(-20, 10)
  run w, 70
  leap w, 3, point(-20, 8), 10, 2
  w.units[3].motion.goal = point(-20, 8)
  run w, 40
  check abs(w.units[3].p.x + 20) > 1.55 and w.units[3].motion.kind == Free

proc testHedgeMoon() =
  # It bounces off and is then his; coming down on the hedge it crushes a piece.
  var w = newField(point(40, 5), point(-20, 14))
  press w, R, point(-20, 24)
  run w, 80
  let count = w.walls.alive
  rollIn w, point(-12, 0), point(-14, 0)
  while w.units[MoonPlace].v.x < 0 and w.tick < 200: step w
  check w.moon.owner == 0 and near(w.units[MoonPlace].p.x, -16.5, 0.3)
  check w.walls.alive == count
  discard w.throwMoon(3, point(-1, 0), w.units[MoonPlace].p.x + 20, 20, 5, 0)
  var trampled = 0
  for i in 0..<30:
    step w
    trampled += w.shown(MossTrample)
  check trampled >= 1 and w.walls.alive == count - trampled

  # One that lies where it grows is pushed out of the way.
  w = newField(point(40, 5), point(-20, 14))
  rollIn w, point(-18.5, 0)
  press w, R, point(-20, 24)
  while w.tick < 90:
    step w
    check w.shown(MossTrample) == 0
    check distance(w.units[MoonPlace].p, w.units[MoonPlace].prev) < 0.36
  check w.units[MoonPlace].p.x >= -16.51

# Stopped

proc newSpin(): World =
  result = newField(point(-12, 5))
  press result, Space, point(-12, 5)
  run result, 5
  check Reflect in result.units[0].flags

proc isSpinning(w: World): bool = Reflect in w.units[0].flags or w.units[0].look[2] > 0

proc testStunned() =
  var w = newSpin()
  check w.stun(0, 30, FromFoe)
  run w, 1
  check not w.isSpinning
  run w, 60
  check w.lost(3) == 0

  # In the windup: no seed, no hedge.
  for slot in [Q, R]:
    w = newField(point(-14, 5))
    press w, slot, w.units[3].p
    run w, 5
    check w.stun(0, 30, FromFoe)
    check w.heroes[0].readyAt[slot] == w.tick + ticks(3)
    run w, 60
    check w.lost(3) == 0 and w.walls.alive == 0

proc testThrown() =
  var w = newSpin()
  check w.throwUp(0, 30, FromFoe)
  run w, 1
  check not w.isSpinning

proc testFelled() =
  var w = newSpin()
  knockOut w
  run w, 1
  check w.heroes[0].where == Sky and not w.isSpinning
  # His flowers wilt.
  w = newFlower()
  let i = w.flower
  knockOut w
  run w, 1
  check w.zones.items[i].until <= w.tick + ticks(0.5) and w.units[0].look[1] == 0
  run w, 60
  check w.flower < 0
  # A hedge goes on growing and stays.
  w = newField(point(-20.2, 4), point(-20, 0))
  press w, R, point(-20, 10)
  run w, 25
  knockOut w
  run w, 60
  check w.heroes[0].where == Sky and w.walls.alive == 8 and w.units[3].p.x < -21.55

proc testDawn() =
  var w = newSpin()
  breakDawn w
  check w.heroes[0].where == Sky and not w.isSpinning
  w = newFlower()
  press w, R, point(-20, 10)
  run w, 30
  check w.walls.alive > 0
  breakDawn w
  check w.walls.alive == 0 and w.flower < 0
  run w, 1
  check w.moss[0].flowers.len == 0

proc testMoss*() =
  testFlower()
  testAlarm()
  testGarden()
  testSeed()
  testSeedKick()
  testCopy()
  testSpin()
  testSave()
  testHedge()
  testHedgeJump()
  testHedgeMoon()
  testStunned()
  testThrown()
  testFelled()
  testDawn()
