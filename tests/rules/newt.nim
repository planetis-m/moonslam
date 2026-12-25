## Newt: apples that fall, roll, drag and burst, the walk through the air, the
## circle that lifts everyone, and what is left when something stops him.
##
## His power is 110. The foes are Halleys, whose armor takes a part of all
## damage.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, motion, rules, spawn, state, step, turn]

const
  Pellet: float32 = 110 * Taken
  Roll: float32 = 84.2 * Taken ## 40 * 1.28 + 0.3 * 110
  Boom: float32 = 247.1 * Taken ## 120 * 1.28 + 0.85 * 110
  Drop: float32 = 438.2 * Taken ## 265 * 1.28 + 0.9 * 110

proc newField(foe: Point; p = Start): World =
  ## Newt as 0 and a foe as 3, without day, moon and crab.
  result = newDuel(Newt, foe, p)
  run result, LookEvery

func isAlive(w: World; i: int): bool = w.shots.place[i] in {New, Used}

# Attack

proc testFallingApple() =
  var w = newField(point(-14, 5))
  w.heroes[0].input.aim = w.units[3].p
  w.heroes[0].input.attack = true
  while w.heroes[0].strikes < 3: step w
  check w.units[0].look[1] == 2 and w.zones.alive == 0
  w.heroes[0].input.attack = false
  run w, 10
  check w.zones.alive == 1 and w.units[0].look[1] == 0
  run w, 20
  check near(w.lost(3), Pellet * 3) and not w.hasBuff(3, NewtFall)
  var bonks = 0
  for i in 0..<20:
    step w
    bonks += w.shown(NewtBonk)
  check bonks == 1 and near(w.lost(3), Pellet * 3.5)
  check near(w.units[3].stats.speed, 4.2)

# Q

proc rollApple(w: var World; aim: Point): int =
  ## Gives the apple after its windup.
  press w, Q, aim
  let start = w.tick
  while w.firstShot < 0 and w.tick < start + 30: step w
  result = w.firstShot
  check result >= 0, "an apple"

proc testAppleDrags() =
  var w = newField(point(-12, 7))
  let i = w.rollApple(point(20, 5))
  while w.shots.items[i].p.x < -13: step w
  check w.units[3].p.z < 6.6, "drawn in"
  while w.shots.items[i].p.x < 0: step w
  check near(w.lost(3), Roll) and w.isAlive(i), "it rolls on"
  check w.units[3].p.x > -11.3

proc testAppleBursts() =
  var w = newField(point(-13, 7))
  let i = w.rollApple(point(20, 5))
  run w, 35
  check w.heroes[0].again[Q].again == NewtLight and w.units[0].look[2] > 8
  let before = w.lost(3)
  press w, Q, point(20, 5)
  check w.zones.alive == 1
  var bursts = 0
  for n in 0..<32:
    let z = w.shots.items[i].fuse.index
    if w.isAlive(i) and n > 1:
      check near(distance(w.zones.items[z].p, w.shots.items[i].p), 0, 0.2)
    step w
    check w.heroes[0].again[Q].again == Nothing
    bursts += w.shown(NewtBurst)
  check bursts == 1 and not w.isAlive(i) and w.zones.alive == 0
  check w.lost(3) - before >= Boom - 0.1 and Air in w.units[3].flags

proc testAppleByItself() =
  # Somebody near its end lights it; with nobody there, it only ends.
  var w = newField(Away)
  let i = w.rollApple(point(20, 5))
  while w.shots.items[i].flown < 94: step w
  while w.isAlive(i) and w.tick < 1200:
    if w.lost(3) == 0: w.units[3].p = w.shots.items[i].p - w.shots.items[i].dir * 3
    step w
  check w.lost(3) >= Boom - 0.1
  w = newField(Away)
  let j = w.rollApple(point(20, 5))
  var bursts = 0
  while w.isAlive(j) and w.tick < 1200:
    w.units[3].p = -w.shots.items[j].p
    step w
    bursts += w.shown(NewtBurst)
  check bursts == 0 and w.shots.items[j].flown > 99

proc testAppleKick() =
  # Rolling into the moon and bursting under it is one kick.
  var w = newField(Away)
  rollIn w, point(-13, 5)
  let i = w.rollApple(point(0, 5))
  while w.units[MoonPlace].v == Point() and w.tick < 200: step w
  check near(w.units[MoonPlace].v.length, KickAbility, 0.2)
  press w, Q, point(0, 5)
  while w.isAlive(i): step w
  check w.heroes[0].score.kicks == 1

proc testAppleSentBack() =
  # Whoever sends it back owns the burst as well.
  var w = newField(point(-12, 5))
  incl w.heroes[3].has, Sender
  let i = w.rollApple(point(20, 5))
  run w, 25
  press w, Q, point(0, 5)
  while w.shots.items[i].turns == 0 and w.isAlive(i): step w
  check w.shots.items[i].origin.unit == 3
  w.units[0].p = w.shots.items[i].p + point(-4, 0)
  while w.isAlive(i): step w
  check w.lost(3) == 0 and w.lost(0) > 0

# SPACE

proc testFloat() =
  var w = newField(Away)
  press w, Space, Start
  w.heroes[0].input = Input(walk: Along, way: point(1, 0), aim: point(0, 5))
  run w, 25
  check near(w.units[0].h, 4, 0.1) and Ghost in w.units[0].flags and w.units[0].look[0] > 0
  check w.units[0].p.x > -18, "he walks"
  # What he shoots starts up there.
  w.heroes[0].input.attack = true
  while w.firstShot < 0: step w
  w.heroes[0].input.attack = false
  let i = w.firstShot
  check w.shots.items[i].h > 4.5
  run w, 15
  check w.shots.items[i].h < 2
  var landed = 0
  for n in 0..<60:
    step w
    landed += w.shown(NewtLand)
  check landed == 1 and w.units[0].h == 0 and Ghost notin w.units[0].flags
  check w.units[0].motion.kind == Free and not w.newt[0].floats

proc testFloatOverWall() =
  # He comes down beside the gong at z -14.5, not in it.
  var w = newField(Away, point(0, -9))
  press w, Space, Start
  for i in 0..<110:
    w.heroes[0].input = Input(walk: To, way: point(0, -14.5), aim: Start)
    step w
  check not w.newt[0].floats and w.units[0].h == 0
  check w.hasRoom(w.units[0].p, w.units[0].r * 0.95, 0)

proc testOverMoon() =
  var w = newField(Away)
  rollIn w, point(-14, 5)
  press w, Space, Start
  w.heroes[0].input = Input(walk: Along, way: point(1, 0), aim: point(0, 5))
  var top: float32 = 0
  for i in 0..<110:
    step w
    top = max(top, w.units[0].h)
  check top > 5.6 and w.units[0].p.x > -11
  check w.heroes[0].score.kicks == 0

# R

proc testLift() =
  var w = newField(point(-12, 5))
  enter w, 4, Halley, point(-2, 5)
  press w, R, point(-12, 5)
  run w, 12
  check w.zones.alive == 1
  run w, 66
  check Air in w.units[3].flags and w.units[3].airUntil - w.tick > 110
  var top: float32 = 0
  var slams = 0
  var last: float32 = 0
  for i in 0..<130:
    step w
    top = max(top, w.units[3].h)
    if Air in w.units[3].flags:
      check w.lost(3) == 0
      last = w.units[3].h
    slams += w.shown(NewtSlam)
  check slams == 1 and near(top, 3.4, 0.1) and last < 0.5
  check near(w.lost(3), Drop) and w.lost(4) == 0 and w.zones.alive == 0
  check w.units[3].h == 0

proc testLateLift() =
  # Who walks in later hangs shorter; in the last half second nobody rises.
  for late in [false, true]:
    var w = newField(Away)
    press w, R, point(-12, 5)
    w.run(if late: 175'i32 else: 120'i32)
    w.units[3].p = point(-12, 5)
    run w, 3
    check (Air in w.units[3].flags) == not late
    run w, 120
    let drop = if late: 0'f32 else: Drop
    check near(w.lost(3), drop)

proc testLiftMoon() =
  var w = newField(Away)
  rollIn w, point(-14, 5)
  press w, R, point(-14, 5)
  while w.units[MoonPlace].motion.kind == Free and w.tick < 200: step w
  let flight = w.units[MoonPlace].motion
  check flight.until - w.tick == ticks(2) and near(distance(flight.start, flight.goal), 12)
  check flight.goal.x > -3 and w.moon.owner == 0
  run w, 122
  check w.isLooseMoon and w.units[MoonPlace].v.x > 4

# Stopped

proc newFloat(): World =
  result = newField(Away)
  press result, Space, Start
  run result, 30
  check result.newt[0].floats

proc testStunned() =
  # A stun doesn't end the float, a throw does.
  var w = newFloat()
  check w.stun(0, 30, FromFoe)
  run w, 2
  check w.newt[0].floats and w.units[0].h > 3.5
  w = newFloat()
  check w.throwUp(0, 30, FromFoe)
  run w, 2
  check not w.newt[0].floats and not w.hasBuff(0, NewtFloat)
  run w, 60
  check w.units[0].h == 0 and w.units[0].motion.kind == Free
  # The windup of R.
  w = newField(point(-12, 5))
  press w, R, point(-12, 5)
  run w, 5
  check w.stun(0, 30, FromFoe)
  run w, 200
  check w.zones.alive == 0 and w.lost(3) == 0

proc newLift(): World =
  ## With the foe in the air.
  result = newField(point(-12, 5))
  press result, R, point(-12, 5)
  run result, 100
  check Air in result.units[3].flags

proc testFelled() =
  var w = newFloat()
  knockOut w
  run w, 2
  check w.heroes[0].where == Sky and not w.newt[0].floats and w.units[0].h == 0
  # Whom he has lifted still falls.
  w = newLift()
  knockOut w
  run w, 130
  check near(w.lost(3), Drop)

proc testDawn() =
  for lifts in [false, true]:
    var w = if lifts: newLift() else: newFloat()
    breakDawn w
    step w
    check w.heroes[0].where == Sky and not w.newt[0].floats and w.zones.alive == 0
    check w.heroes[3].where == Sky and w.units[3].h == 0

proc testNewt*() =
  testFallingApple()
  testAppleDrags()
  testAppleBursts()
  testAppleByItself()
  testAppleKick()
  testAppleSentBack()
  testFloat()
  testFloatOverWall()
  testOverMoon()
  testLift()
  testLateLift()
  testLiftMoon()
  testStunned()
  testFelled()
  testDawn()
