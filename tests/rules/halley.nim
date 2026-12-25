## Halley: comets that bounce, bend and carry her, the ride on the moon, and what
## is left when something stops her.
##
## Her power is 86.2. The foes are Halleys as well, whose armor takes a part of
## all damage.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, motion, rules, spawn, state, step, turn]

const
  Comet: float32 = 196.96 * Taken ## 100 * 1.28 + 0.8 * 86.2

proc newField(foe: Point; p = Start): World =
  ## Halley as 0 and a foe as 3, without day, moon and crab.
  result = newDuel(Halley, foe, p)
  run result, LookEvery

proc throwComet(w: var World; aim: Point): int =
  ## Gives the comet after its windup.
  press w, Q, aim
  let start = w.tick
  while w.firstShot < 0 and w.tick < start + 30: w.step
  result = w.firstShot
  check result >= 0, "a comet"

# Q

proc testComet() =
  var w = newField(point(-5, 5))
  discard w.throwComet(point(20, 5))
  check w.heroes[0].again[Q].again == HalleyBend and w.tracks.alive == 1
  while w.lost(3) == 0 and w.tick < 200: w.step
  check near(w.lost(3), Comet) and w.firstShot < 0
  run w, 2
  check w.heroes[0].again[Q].again == Nothing, "nothing is left to bend"

proc testTrail() =
  # It lies there for four seconds, hastens her and her friends, and hurts nobody.
  var w = newField(point(-15, 6.9))
  enter w, 1, Halley, point(-10, 5.5)
  w.units[3].r = 0.1
  discard w.throwComet(point(20, 5))
  run w, 12
  check w.hasBuff(0, Slipstream) and near(w.units[0].stats.speed, 8.4)
  run w, 40
  check near(w.units[1].stats.speed, 7.5) and not w.hasBuff(3, Slipstream)
  check not w.hasBuff(3, Shown), "by day it shows nobody"
  w.units[3].p = point(-15, 5)
  w.eclipseUntil = w.tick + 10
  run w, 8
  check w.hasBuff(3, Shown), "at night it does"
  run w, 480
  check w.tracks.alive == 0 and not w.hasBuff(0, Slipstream)
  check w.units[1].hp == w.units[1].stats.maxHp

proc testBend() =
  # Bent, it hits who stood beside its way, harder.
  var w = newField(point(-5, 14))
  let i = w.throwComet(point(20, 5))
  while w.shots.items[i].p.x < -5: w.step
  press w, Q, w.units[3].p
  check w.shots.items[i].spent and w.heroes[0].again[Q].again == Nothing
  check w.shots.items[i].dir.z > 0.9
  check w.shots.items[i].origin.press != w.heroes[0].press[Q]
  while w.lost(3) == 0 and w.tick < 200: w.step
  check near(w.lost(3), Comet * 1.25)

proc testCometKick() =
  # The bent comet may kick the moon again.
  var w = newField(Away)
  rollIn w, point(-9, 5)
  let i = w.throwComet(point(0, 5))
  while w.units[MoonPlace].v == Point() and w.tick < 200: w.step
  check near(w.units[MoonPlace].v.length, KickAbility, 0.2)
  run w, 12
  press w, Q, w.units[MoonPlace].p
  while w.shots.place[i] in {New, Used} and w.tick < 900: w.step
  check w.heroes[0].score.kicks == 2

proc testCopy() =
  var w = newField(point(-5, 5))
  castCopy w, 0, Q, point(20, 5), 0.6
  while w.lost(3) == 0 and w.tick < 200: w.step
  check near(w.lost(3), Comet * 0.6)

# SPACE

proc testDash() =
  var w = newField(Away)
  press w, Space, point(0, 5)
  let flight = w.units[0].motion
  check flight.kind == Dash and near(distance(flight.start, flight.goal), 7.5)
  check flight.until - w.tick == ticks(0.24)

proc startRide(w: var World): int =
  result = w.throwComet(point(20, 5))
  run w, 10
  press w, Space, point(20, 5)
  check w.units[0].motion.kind == Carried and w.units[0].look[0] == 1
  check w.heroes[0].again[Space].again == HalleyJumpOff

proc testRide() =
  var w = newField(Away)
  let i = w.startRide
  run w, 25
  check distance(w.units[0].p, w.shots.items[i].p) < 0.6 and near(w.units[0].h, 1.5)
  # She can attack meanwhile.
  w.heroes[0].input.attack = true
  w.step
  w.heroes[0].input.attack = false
  check w.heroes[0].strikes == 1
  run w, 25
  check w.units[0].motion.kind != Carried and not w.heroes[0].canActCarried
  check w.units[0].p.x > -4 and w.units[0].look[0] == 0
  run w, 30
  check w.units[0].motion.kind == Free and w.units[0].h == 0
  check w.hasRoom(w.units[0].p, w.units[0].r * 0.9, 0)

proc testJumpOff() =
  var w = newField(Away)
  let i = w.startRide
  run w, 12
  press w, Space, point(20, 5)
  check w.units[0].motion.kind == Leap and w.shots.has(w.shots.handle(i))
  run w, 40
  check w.units[0].motion.kind == Free and w.units[0].p.x < 0

proc testRideEnds() =
  # The comet hits somebody: she flies on.
  var w = newField(point(-8, 5))
  discard w.startRide
  while w.units[0].motion.kind == Carried and w.tick < 200: w.step
  check near(w.lost(3), Comet)
  check w.units[0].motion.kind == Leap and w.heroes[0].again[Space].again == Nothing
  check distance(w.units[0].motion.goal, Start) > 7

proc testThrownOff() =
  # A player who steers on when the comet bounces back falls off.
  for isHuman in [false, true]:
    var w = newField(Away, point(0, -4))
    w.heroes[0].isHuman = isHuman
    w.heroes[0].input = Input(walk: Along, way: point(0, -1), aim: point(0, -14))
    let i = w.throwComet(point(0, -14))
    press w, Space, point(0, -14)
    while w.shots.items[i].bounces == 0 and w.tick < 200: w.step
    run w, 2
    check (w.units[0].motion.kind == Carried) == not isHuman

proc testMoonRide() =
  var w = newField(Away)
  rollIn w, point(-14, 5)
  press w, Space, point(0, 5)
  check w.units[0].motion.kind == Carried and w.units[0].look[0] == 2
  run w, 25
  check near(w.units[0].h, MoonRadius * 2)
  check near(distance(w.units[0].p, point(-14, 5)), 0)
  press w, Space, point(0, 5)
  check near(w.units[MoonPlace].v.length, KickAbility, 0.2) and w.units[MoonPlace].v.x > 5
  run w, 60
  check w.units[0].motion.kind == Free and w.units[0].p.x < -17 and w.units[0].h == 0

  # After three seconds the ride is over by itself.
  w = newField(Away)
  rollIn w, point(-14, 5)
  press w, Space, point(0, 5)
  run w, 175
  check w.units[0].motion.kind == Carried
  run w, 10
  check w.units[0].motion.kind == Leap and w.heroes[0].score.kicks == 1

# R

proc testShower() =
  var w = newField(point(-14, 5))
  press w, R, point(0, 5)
  run w, 18
  check w.heroes[0].readyAt[R] - w.tick < ticks(40)
  w.step
  check w.units[0].stats.haste == 60 and near(w.units[0].stats.speed, 6.9)
  w.heroes[0].input = Input(aim: w.units[3].p, attack: true)
  while w.lost(3) == 0 and w.tick < 200: w.step
  check near(w.lost(3), Comet * 0.55)
  w.heroes[0].input.attack = false
  run w, 400
  check w.units[0].stats.haste == 0
  w.heroes[0].input.attack = true
  w.step
  w.heroes[0].input.attack = false
  run w, 9
  check w.firstShot >= 0 and w.shots.items[w.firstShot].kind == HalleyBolt

proc testShowerKnocksOut() =
  var w = newField(point(-14, 5))
  press w, R, point(0, 5)
  run w, 20
  w.units[3].hp = 1
  w.heroes[0].input = Input(aim: w.units[3].p, attack: true)
  while w.heroes[3].where == Ground and w.tick < 200: w.step
  check w.heroes[3].where == Sky, "it hits"
  check w.knockOuts[3].killer == 0 and w.knockOuts[3].hurt == Ability
  check w.knockOuts[3].origin.slot == R, "it counts as the shower's"

# Stopped

proc newMoonRide(): World =
  result = newField(Away)
  rollIn result, point(-14, 5)
  press result, Space, point(0, 5)
  run result, 30

proc newCometRide(): World =
  result = newField(Away)
  discard result.startRide
  run result, 10

proc testStunned() =
  # In the windup it stops the comet. It doesn't throw her off a ride, but the
  # ride still ends in time.
  var w = newField(Away)
  press w, Q, point(20, 5)
  run w, 3
  check w.stun(0, 30, FromFoe)
  run w, 60
  check w.firstShot < 0 and w.heroes[0].readyAt[Q] - w.tick <= ticks(3)
  w = newMoonRide()
  check w.stun(0, 40, FromFoe)
  run w, 2
  check w.units[0].motion.kind == Carried
  run w, 180
  check w.units[0].motion.kind == Free and w.units[0].h == 0
  # Nobody can throw her while she rides.
  w = newCometRide()
  check not w.throwUp(0, 30, FromFoe)

proc assertOff(w: World) =
  check w.halley[0].comet == Handle() and not w.halley[0].onMoon
  check not w.heroes[0].canActCarried and w.units[0].motion.kind == Free
  check w.units[0].look[0] == 0 and w.units[0].h == 0

proc testFelled() =
  for onMoon in [false, true]:
    var w = if onMoon: newMoonRide() else: newCometRide()
    w.knockOut
    run w, 2
    check w.heroes[0].where == Sky
    w.assertOff
    run w, 200
    check w.heroes[0].score.kicks == 0
    w.assertOff

proc testDawn() =
  for onMoon in [false, true]:
    var w = if onMoon: newMoonRide() else: newCometRide()
    w.breakDawn
    check w.heroes[0].where == Sky and w.firstShot < 0
    w.assertOff
    run w, 2
    check w.tracks.alive == 0

proc testHalley*() =
  testComet()
  testTrail()
  testBend()
  testCometKick()
  testCopy()
  testDash()
  testRide()
  testJumpOff()
  testRideEnds()
  testThrownOff()
  testMoonRide()
  testShower()
  testShowerKnocksOut()
  testStunned()
  testFelled()
  testDawn()
