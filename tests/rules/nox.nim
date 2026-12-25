## Nox: the shade, her marks and the leaps they give back, and what is left when
## something stops her.
##
## Her power is 95.8. The foes are Halleys, whose armor takes a part of all
## damage.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[combat, defs, motion, passives, rules, sight, spawn, state, step,
  turn]

const
  Claw: float32 = 95.8 * Taken
  Slash: float32 = 193.45 * Taken ## 121.6 + 0.75 * 95.8
  Pounce: float32 = 211.04 * Taken ## 134.4 + 0.8 * 95.8
  Shade = Point(x: -15, z: 7.2) ## in tall grass

proc newField(foe: Point; p = Start): World =
  ## Nox as 0 and a foe as 3, without day, moon and crab.
  newDuel(Nox, foe, p)

proc mark(w: var World; u: UnitId) =
  buff w, u, Buff(kind: NoxMark, by: 0, until: w.tick + 300, flags: {Marked})

func markFor(w: World; u: UnitId): int32 =
  ## How long it still lasts.
  let at = w.buffOf(u, NoxMark, 0)
  result = if at >= 0: w.units[u].buffs.items[at].until - w.tick else: 0

func isCircled(w: World): bool = w.count(ZoneKind.NoxPounce) > 0 ## the landing circle

proc land(w: var World) =
  ## Goes on until she is down.
  let start = w.tick
  while w.isCircled and w.tick < start + 100: w.step
  check not w.isCircled

# The shade

proc testShade() =
  var w = newField(point(-40, 8), Shade)
  run w, 2
  check near(w.units[0].stats.speed, 7.056, 0.001) and Invisible notin w.units[0].flags
  run w, 25
  check w.units[0].flags * {Invisible, Hero1} == {Invisible} and not w.canSee(1, 0)
  check w.units[0].look[0] == 1 and w.units[0].look[1] == 1
  # From close by she is seen all the same, and knows it.
  w.units[3].p = point(-12.5, 7.2)
  run w, 5
  check w.canSee(1, 0) and Hero1 in w.units[0].flags
  # The first attack out of the shade does 40% more, the second doesn't.
  w.heroes[0].input.aim = w.units[3].p
  w.heroes[0].input.attack = true
  while w.lost(3) == 0 and w.tick < 100: w.step
  check near(w.lost(3), Claw * 1.4)
  run w, 1
  check Invisible notin w.units[0].flags and w.units[0].look[1] == 0
  while near(w.lost(3), Claw * 1.4) and w.tick < 200: w.step
  check near(w.lost(3), Claw * 2.4)

proc testAmbush() =
  # Fire doesn't spend it, and all hits of one tick get it.
  var w = newField(point(-40, 8), Shade)
  run w, 30
  let blow = Hit(origin: Origin(unit: 0), target: 3, kind: Basic, damage: 100)
  var fire = blow
  fire.isDot = true
  hurt w, fire
  w.settle
  check near(w.lost(3), 100 * Taken)
  hurt w, blow
  hurt w, blow
  w.settle
  hurt w, blow
  check near(w.lost(3), 520 * Taken)
  w.step
  hurt w, blow
  check near(w.lost(3), 620 * Taken)

proc testLit() =
  # At noon in the open she is as slow and as visible as anybody.
  var w = newField(point(-10, 5))
  run w, 40
  check near(w.units[0].stats.speed, 6.3, 0.001) and w.canSee(1, 0)
  check w.units[0].look[0] == 0 and Invisible notin w.units[0].flags

# Q

proc testCrescent() =
  var w = newField(point(-14, 5))
  enter w, 4, Halley, point(-17, 9)
  press w, Q, w.units[3].p
  check w.heroes[0].readyAt[Q] == w.tick + ticks(5.5) and w.shots.top == 0
  var marks = 0
  while w.lost(3) == 0 and w.tick < 100:
    w.step
    marks += w.shown(NoxMark)
  check near(w.lost(3), Slash) and w.markFor(3) == ticks(5) and marks == 1
  check Marked in w.units[3].flags and w.lost(4) == 0

proc testSentBack() =
  # Then it is the other hero's and marks nobody.
  var w = newField(point(-14, 5))
  buff w, 3, Buff(kind: UmbrellaOpen, by: 3, until: 300, flags: {Reflect})
  press w, Q, w.units[3].p
  run w, 60
  check w.lost(3) == 0 and near(w.lost(0), 138.376)
  check not w.hasBuff(0, NoxMark) and not w.hasBuff(3, NoxMark)

proc testCopy() =
  # The backfire cuts and marks, and the moon ignores it.
  var w = newField(point(-14, 5))
  castCopy w, 0, Q, w.units[3].p, 0.6
  run w, 20
  check near(w.lost(3), Slash * 0.6) and w.markFor(3) > 0
  w = newField(point(30, 5))
  rollIn w, point(-12, 5)
  castCopy w, 0, Q, point(-12, 5), 0.6
  run w, 60
  check w.units[MoonPlace].v == Point()

proc testCrescentKick() =
  var w = newField(point(30, 5))
  rollIn w, point(-12, 5)
  press w, Q, point(-12, 5)
  while w.units[MoonPlace].v == Point() and w.tick < 100: w.step
  check near(w.units[MoonPlace].v.length, KickAbility, 0.2)

# SPACE

proc testPounce() =
  var w = newField(point(-15, 5))
  press w, Space, w.units[3].p
  let flight = w.units[0].motion
  let ready = w.heroes[0].readyAt[Space]
  check flight.kind == Leap and flight.until - w.tick == ticks(0.6) and near(flight.peak, 2.4)
  check ready == w.tick + ticks(10) and w.isCircled
  w.land
  # Unmarked it doesn't come back, and she springs off, 0.9 + 0.9 + 0.1 away.
  check near(w.lost(3), Pounce) and w.heroes[0].readyAt[Space] == ready
  let spring = w.units[0].motion
  check spring.kind == Knock and spring.until - w.tick == ticks(0.2)
  check w.units[0].act == AgainSpace and near(w.units[0].face.x, 1)
  check near(spring.goal.x, -16.9, 0.05)
  run w, 13
  check w.units[0].motion.kind == Free and w.units[0].h == 0
  w = newField(point(30, 5))
  press w, Space, point(5, 5)
  check near(distance(w.units[0].motion.goal, Start), 8), "no further"

proc testPounceMarked() =
  var w = newField(point(-15, 5))
  mark w, 3
  press w, Space, w.units[3].p
  w.land
  check w.heroes[0].readyAt[Space] == w.tick + ticks(0.2) and w.markFor(3) == 0
  check w.units[0].look[3] == 1 and Marked notin w.units[3].flags
  check w.shown(NoxMark) == 1 and w.shown(NoxLand) == 1

  # SPACE just before the landing leaps again at once.
  for early in [6'i32, 25]:
    w = newField(point(-15, 5))
    mark w, 3
    press w, Space, w.units[3].p
    let press = w.heroes[0].press[Space]
    run w, ticks(0.6) - early
    press w, Space, w.units[3].p
    check w.heroes[0].press[Space] == press
    run w, early + 15
    let isAgain = w.heroes[0].press[Space] != press
    check isAgain == (early == 6)

proc testPounceMoon() =
  # A kick with 12, and the leap comes back every other time.
  var w = newField(point(30, 5))
  for turn in 0..2:
    rollIn w, Point()
    w.units[0].p = point(-7, 0)
    w.units[0].motion = Motion()
    w.heroes[0].readyAt[Space] = w.tick
    press w, Space, Point()
    let ready = w.heroes[0].readyAt[Space]
    w.land
    check near(w.units[MoonPlace].v.length, KickUltimate, 0.1) and w.units[MoonPlace].v.x > 11
    if turn == 1: check w.heroes[0].readyAt[Space] == ready
    else: check w.heroes[0].readyAt[Space] == w.tick + ticks(0.2)
    run w, 30
  check w.heroes[0].score.kicks == 3

proc testTakedown() =
  var w = newField(point(-14, 5))
  w.heroes[0].readyAt[Space] = 500
  run w, 20
  hurt w, Hit(origin: Origin(unit: 0, slot: Q, press: 7), target: 3, damage: 9999)
  w.settle
  check w.heroes[3].where == Sky and w.heroes[0].readyAt[Space] == w.tick
  check w.units[0].look[3] == 1

# R

proc testEclipse() =
  var w = newField(point(20, 5), point(0, -20))
  enter w, 4, Halley, point(20, -5)
  enter w, 5, Halley, point(20, 10)
  w.units[4].guardUntil = 60
  w.heroes[5].where = Falling
  press w, R, w.units[0].p
  check not w.isNight and w.heroes[0].readyAt[R] == w.tick + ticks(40)
  while w.shown(NoxEclipse) == 0 and w.tick < 60: w.step
  let until = w.tick + ticks(7)
  check w.isNight and w.isDark(w.units[0].p) and w.markFor(3) == ticks(7)
  check w.markFor(4) == 0 and w.markFor(5) == 0
  # Whoever lands later is marked for the rest of it. The guarded one has had
  # their turn.
  run w, 50
  w.heroes[5].where = Ground
  run w, 5
  check w.markFor(5) == until - w.tick and w.markFor(4) == 0
  check near(w.units[0].look[2], seconds(until - w.tick))
  run w, until - w.tick
  check not w.isNight and w.markFor(3) == 0 and w.units[0].look[2] == 0

# Stopped

proc newLeap(): World =
  ## In the middle of a leap.
  result = newField(point(-15, 5))
  press result, Space, point(-15, 5)
  run result, 15
  check result.isCircled

proc testStunned() =
  # In the windup: no blade, and Q is soon back.
  var w = newField(point(-14, 5))
  press w, Q, w.units[3].p
  run w, 2
  check w.stun(0, 30, FromFoe)
  check w.heroes[0].readyAt[Q] == w.tick + ticks(3)
  run w, 60
  check w.shots.top == 0 and w.lost(3) == 0
  w = newField(point(-14, 5))
  press w, R, w.units[3].p
  run w, 2
  check w.stun(0, 30, FromFoe)
  run w, 60
  check not w.isNight and w.markFor(3) == 0

  # In the air it doesn't stop her.
  w = newLeap()
  check w.stun(0, 30, FromFoe)
  run w, 2
  check w.isCircled
  run w, 40
  check near(w.lost(3), Pounce) and not w.isCircled

proc testThrown() =
  var w = newLeap()
  check w.throwUp(0, 30, FromFoe)
  run w, 2
  check not w.isCircled
  run w, 60
  check w.lost(3) == 0

proc testFelled() =
  var w = newLeap()
  w.nox[0].hitMoon = true
  w.knockOut
  run w, 2
  check w.heroes[0].where == Sky and not w.isCircled and not w.nox[0].hitMoon
  run w, 60
  check w.lost(3) == 0
  # Her eclipse goes on without her, but nobody new is marked.
  w = newField(point(-10, 5))
  press w, R, Start
  run w, 20
  w.knockOut
  enter w, 4, Halley, point(20, 5)
  run w, 10
  check w.isNight and w.markFor(3) > 0 and w.markFor(4) == 0

proc testDawn() =
  var w = newLeap()
  w.breakDawn
  check w.heroes[0].where == Sky and not w.isCircled
  w = newField(point(-10, 5))
  press w, R, Start
  run w, 20
  w.breakDawn
  run w, 2
  check w.nox[0].huntUntil == 0 and w.units[0].look[2] == 0 and w.tick >= w.eclipseUntil

proc testNox*() =
  testShade()
  testAmbush()
  testLit()
  testCrescent()
  testSentBack()
  testCopy()
  testCrescentKick()
  testPounce()
  testPounceMarked()
  testPounceMoon()
  testTakedown()
  testEclipse()
  testStunned()
  testThrown()
  testFelled()
  testDawn()
