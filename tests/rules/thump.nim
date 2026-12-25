## Thump: what his keys do to people, walls and the moon, and what is left when
## something stops him.
##
## His power is 90.8. The foes are Halleys, whose armor takes a part of all
## damage.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, motion, rules, spawn, state, step, turn]

const
  # 105 * 1.28 + 0.65 * 90.8, 120 * 1.28 + 0.65 * 90.8, 95 * 1.28 + 0.38 * 90.8
  Bass: float32 = 193.42 * Taken
  Cannonball: float32 = 212.62 * Taken
  Tour: float32 = 156.104 * Taken
  Fist: float32 = 90.8 * Taken

proc newField(foe: Point; p = Start): World =
  ## Thump as 0 and a foe as 3, without day, moon and crab.
  newDuel(Thump, foe, p)

func isMarked(w: World): bool = w.count(ThumpFlop) > 0

proc untilShot(w: var World): int =
  let start = w.tick
  while w.firstShot < 0 and w.tick < start + 200: step w
  result = w.firstShot
  check result >= 0, "a ripple"

# Attack

proc testBeat() =
  var w = newField(point(-17.5, 5))
  run w, LookEvery
  w.heroes[0].input.aim = w.units[3].p
  w.heroes[0].input.attack = true
  while w.heroes[0].strikes < 2: step w
  run w, 13
  check near(w.lost(3), Fist * 2) and w.units[0].look[0] == 2 and w.waves.alive == 0
  while w.heroes[0].strikes < 3: step w
  w.heroes[0].input.attack = false
  run w, 13
  check w.units[0].look[0] == 0 and w.waves.alive == 2, "a ring and its encore"
  run w, 12
  check near(w.lost(3), Fist * 3.4)
  run w, 74
  check near(w.lost(3), Fist * 3.56)
  run w, 14
  check w.waves.alive == 0

# Q

proc testBass() =
  var w = newField(point(-14, 5))
  enter w, 4, Halley, point(-20, 10)
  enter w, 5, Halley, point(4, 5)
  press w, Q, point(0, 5)
  check w.heroes[0].readyAt[Q] == w.tick + ticks(11)
  while w.lost(3) == 0 and w.tick < 100: step w
  check w.tick in 31'i32..35'i32, "17 ticks of windup and 16 of the way"
  check near(w.lost(3), Bass) and w.lost(4) == 0
  let slowed = w.buffOf(3, Slowed)
  check slowed >= 0 and w.units[3].buffs.items[slowed].until - w.tick == ticks(1.5)
  check near(w.units[3].stats.speed, 3.9)
  # After 16 the middle goes on as a bouncing shot.
  let i = w.untilShot
  check w.shots.items[i].kind == ThumpRipple and near(w.shots.items[i].p.x, -4)
  while w.lost(5) == 0 and w.tick < 200: step w
  check near(w.lost(5), Bass / 2) and w.hasBuff(5, Slowed)
  while near(w.lost(3), Bass) and w.tick < 300: step w
  check near(w.lost(3), Bass * 1.4)
  let again = w.buffOf(3, Echoed)
  check again >= 0 and w.units[3].buffs.items[again].until - w.tick == ticks(0.6)
  run w, 60
  check w.waves.alive == 0 and w.firstShot < 0, "an encore has no ripple"

proc testRippleOffWall() =
  # The gong stands at z -14.5.
  var w = newField(point(0, -9), point(0, -5))
  press w, Q, point(0, -14)
  let i = w.untilShot
  check near(w.shots.items[i].p.z, -12.85)
  while w.shots.place[i] in {New, Used}: step w
  check w.shots.items[i].bounces == 1 and near(w.lost(3), Bass + Bass / 2 * 1.2)

proc testHopRipple() =
  var w = newField(point(4, 5))
  press w, Q, point(0, 5)
  discard w.untilShot
  w.heroes[3].hopUntil = w.tick + 30
  var cleared = 0
  for i in 0..<40:
    step w
    cleared += w.count(WaveCleared)
  check w.lost(3) == 0 and cleared == 1

proc testCopy() =
  # The backfire: 0.6 of the damage, all of the slow, and the moon ignores it.
  var w = newField(point(-14, 5))
  castCopy w, 0, Q, point(0, 5), 0.6
  run w, 40
  check near(w.lost(3), Bass * 0.6) and w.hasBuff(3, Slowed)
  run w, 60
  check near(w.lost(3), Bass * 0.6 * 1.4)
  w = newField(point(30, 5))
  rollIn w, point(-12, 5)
  castCopy w, 0, Q, point(0, 5), 0.6
  run w, 150
  check w.units[MoonPlace].v == Point()

proc testBassKick() =
  var w = newField(point(30, 5))
  rollIn w, point(-12, 5)
  press w, Q, point(0, 5)
  while w.units[MoonPlace].v == Point() and w.tick < 100: step w
  check near(w.units[MoonPlace].v.length, KickAbility, 0.2)
  run w, 150
  check w.heroes[0].score.kicks == 1, "neither ripple nor encore kick again"

# SPACE

proc testFlop() =
  var w = newField(point(-12, 5))
  press w, Space, w.units[3].p
  let flight = w.units[0].motion
  check flight.kind == Leap and flight.until - w.tick == ticks(0.8)
  check near(distance(flight.goal, Start), 8) and w.isMarked
  while w.units[0].motion.kind == Leap: step w
  check near(w.lost(3), Cannonball) and Air in w.units[3].flags and not w.isMarked
  check w.units[3].airUntil - w.tick == ticks(0.6)
  run w, 100
  check near(w.lost(3), Cannonball * 1.4) and w.waves.alive == 0

  w = newField(point(30, 5))
  press w, Space, point(5, 5)
  check near(distance(w.units[0].motion.goal, Start), 10), "no further"

proc testDunk() =
  var w = newField(point(30, 5))
  rollIn w, point(-12, 5)
  press w, Space, point(-12, 5)
  var shown = 0
  while w.units[MoonPlace].motion.kind == Free and w.tick < 100:
    step w
    for i in 0..<w.events.len:
      if w.events.items[i].fx == ThumpDunk: inc shown
  let flight = w.units[MoonPlace].motion
  check shown == 1 and near(flight.peak, 5.5) and flight.until - w.tick == ticks(0.85)
  let way = direction(point(-12, 5), Cores[1])
  check near(distance(flight.goal, offset(point(-12, 5), way, 6)), 0)
  check w.moon.owner == 0 and w.moon.by == 0
  run w, 60
  check w.isLooseMoon and w.units[MoonPlace].v.length < 0.3, "it lies where it falls"

# R

proc testTour() =
  var w = newField(point(-10, 5))
  enter w, 4, Halley, point(-20, -5)
  press w, R, w.units[3].p
  check w.heroes[0].readyAt[R] == w.tick + ticks(40) and w.waves.alive == 3
  # They go along when something moves him.
  w.units[0].p = point(-20, 5.5)
  step w
  check near(w.waves.items[2].p.z, 5.5)
  w.units[0].p = Start
  var hits: array[3, int32] = [0, 0, 0]
  var found = 0
  var before: float32 = 0
  while w.tick < 500:
    if w.tick < 90: w.heroes[4].hopUntil = w.tick + 2
    w.units[3].p = point(-10, 5)
    w.units[4].p = point(-20, -5)
    # Nobody heals meanwhile.
    w.units[3].hurtAt = w.tick
    w.units[4].hurtAt = w.tick
    step w
    let now = w.lost(3)
    if now > before + 1:
      if found < 3: hits[found] = w.tick
      inc found
      before = now
  check found == 3 and hits[0] in 68'i32..73'i32
  check hits[1] - hits[0] == ticks(1.6) and hits[2] - hits[1] == ticks(1.6)
  check near(w.lost(3), Tour * 3.5), "half as much again from the third"
  check near(w.lost(4), Tour * 2), "who hopped over the first misses the bonus"
  check w.waves.alive == 0

proc testTourKick() =
  var w = newField(point(30, 5))
  rollIn w, point(-12, 5)
  press w, R, point(-12, 5)
  while w.units[MoonPlace].v == Point() and w.tick < 200: step w
  check near(w.units[MoonPlace].v.length, KickAbility, 0.2)
  run w, 220
  check w.heroes[0].score.kicks == 1

# Stopped

proc newTour(): World =
  ## In the windup of R.
  result = newField(point(-10, 5))
  press result, R, point(-10, 5)
  run result, 20
  check result.waves.alive == 3

proc newLeap(): World =
  ## In the middle of a leap.
  result = newField(point(-12, 5))
  press result, Space, point(-12, 5)
  run result, 20
  check result.isMarked

proc testStunned() =
  let foe = Origin(unit: 3, slot: Q, press: 99)
  var w = newTour()
  check w.stun(0, 30, foe)
  run w, 2
  check w.waves.alive == 0 and w.heroes[0].readyAt[R] - w.tick <= ticks(3)
  run w, 200
  check w.lost(3) == 0

  # In the air it doesn't stop him.
  w = newLeap()
  check w.stun(0, 30, foe)
  run w, 2
  check w.isMarked
  run w, 40
  check near(w.lost(3), Cannonball) and not w.isMarked

proc testThrown() =
  # Shoved, he drums no further, though nothing has hit him.
  let foe = Origin(unit: 3, slot: Q, press: 99)
  var w = newTour()
  check w.shove(0, point(0, 2), 10, foe)
  run w, 2
  check w.waves.alive == 0
  w = newLeap()
  check w.throwUp(0, 30, foe)
  run w, 2
  check not w.isMarked
  run w, 60
  check w.lost(3) == 0, "thrown out of his leap he hurts nobody"

proc testFelled() =
  var w = newTour()
  knockOut w
  run w, 2
  check w.waves.alive == 0
  w = newLeap()
  knockOut w
  run w, 2
  check w.heroes[0].where == Sky and not w.isMarked
  run w, 60
  check w.lost(3) == 0

  # What he has already sent goes on without him.
  w = newField(point(-10, 5))
  press w, R, point(-10, 5)
  run w, 55
  knockOut w
  run w, 30
  check w.heroes[0].where == Sky and near(w.lost(3), Tour)

proc testDawn() =
  for isLeap in [false, true]:
    var w = if isLeap: newLeap() else: newTour()
    breakDawn w
    check w.heroes[0].where == Sky and w.waves.alive == 0 and not w.isMarked
    check w.thump[0].rolling.len == 0

proc testThump*() =
  testBeat()
  testBass()
  testRippleOffWall()
  testHopRipple()
  testCopy()
  testBassKick()
  testFlop()
  testDunk()
  testTour()
  testTourKick()
  testStunned()
  testThrown()
  testFelled()
  testDawn()
