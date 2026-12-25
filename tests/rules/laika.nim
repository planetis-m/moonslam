## Laika: her ray, the satellites and what they do to people and the moon, the
## jetpack, and what is left when something stops her.
##
## Her power is 87.6. The foes are Halleys, whose armor takes a part of all
## damage.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[combat, defs, rules, spawn, state, step, turn]

const
  Ray: float32 = 87.6 * Taken
  Sputnik: float32 = 118.78 * Taken ## 79.36 + 0.45 * 87.6
  Burn: float32 = 13.98 * Taken ## a quarter of 38.4 + 0.2 * 87.6
  Crash: float32 = 368.52 * Taken ## 307.2 + 0.7 * 87.6

proc newField(foe: Point; p = Start): World =
  ## Laika as 0 and a foe as 3, without day, moon and crab.
  newDuel(Laika, foe, p)

func isCrashing(w: World): bool = w.count(LaikaCrash) > 0

proc launch(w: var World; aim: Point) =
  ## Until a satellite is up.
  w.heroes[0].readyAt[Q] = w.tick
  let before = w.props.alive
  press w, Q, aim
  while w.props.alive == before and w.tick < 2000: w.step
  check w.props.alive == before + 1

# Attack

proc testRay() =
  # Through both, as far as 5.8 + 0.5 from 0.9 before her.
  var w = newField(point(-17, 5))
  enter w, 4, Halley, point(-14.5, 5)
  enter w, 5, Halley, point(-10, 5)
  run w, LookEvery
  w.heroes[0].input.aim = w.units[3].p
  w.heroes[0].input.attack = true
  w.step
  w.heroes[0].input.attack = false
  var widest: float32 = 0
  for i in 0..<40:
    w.step
    if w.shots.place[0] == Used: widest = max(widest, w.shots.items[0].r)
  check near(w.lost(3), Ray) and near(w.lost(4), Ray) and w.lost(5) == 0
  check widest > 1.2 and widest < 1.36

# Q

proc testSputnik() =
  # The line at z 5 is 106.8 long: 33.4 behind her, 73.4 ahead.
  var w = newField(point(-10, 5))
  enter w, 4, Halley, point(-30, 5)
  press w, Q, w.units[3].p
  check w.heroes[0].readyAt[Q] == w.tick + ticks(8)
  while w.props.alive == 0 and w.tick < 60: w.step
  let begun = w.tick
  check w.props.items[0].kind == LaikaSputnik and w.shown(LaikaLaunch) == 1
  check w.props.items[0].until - begun == ticks(20.7)
  run w, 15
  let shownUntil = w.units[0].revealUntil
  check near(w.units[FirstProp].p.x, -15) and near(w.units[FirstProp].look[1], 38.4)
  check near(w.units[FirstProp].look[2], 106.8) and near(w.units[FirstProp].r, 2.6)
  check w.lost(3) == 0 and w.units[0].look[0] == 1
  run w, 20
  check near(w.lost(3), Sputnik) and w.lost(4) == 0
  check w.units[0].revealUntil == shownUntil, "a hit from above doesn't show her"
  # Over her on its way back it is charged: wider, and 60% more. The far turn
  # takes 4 * Pi instead of 8 meters.
  while not w.hasBuff(FirstProp, LaikaCharge) and w.tick < 1000: w.step
  check w.shown(LaikaFetch) == 1 and near(w.units[FirstProp].h, 3.5, 0.05)
  check (w.tick - begun) in 440'i32..450'i32
  while w.lost(4) == 0 and w.tick < 1000: w.step
  check near(w.lost(4), Sputnik * 1.6) and w.units[FirstProp].r > 3
  while w.props.alive > 0 and w.tick < 2000: w.step
  check (w.tick - begun) in 1241'i32..1243'i32

proc testFour() =
  var w = newField(point(30, -20))
  for i in 0..<4:
    launch w, point(-10, 5)
    run w, 2
    check w.units[0].look[0] == float32(min(i + 1, 3))
    run w, 28
  check w.props.alive == 4
  run w, 20
  check w.props.alive == 3 and w.units[0].look[0] == 3

proc testTow() =
  # Over a resting moon it pulls with 11, once each way.
  var w = newField(point(40, 20), point(-20, 0))
  rollIn w, Point()
  launch w, Point()
  while w.units[MoonPlace].v.x == 0 and w.tick < 200: w.step
  check near(w.units[MoonPlace].v.x, 11, 0.1) and w.shown(LaikaTow) == 1
  check w.units[FirstProp].h > 6 and near(w.units[FirstProp].p.x, -4.3, 0.4)
  var tows = 0
  while w.units[FirstProp].p.x < 40 and w.tick < 2000:
    rollIn w, Point(), point(1, 0)
    w.step
    tows += w.shown(LaikaTow)
  # On its way back it leaves a moon alone that rolls at the enemy.
  while w.units[FirstProp].p.x > -10 and w.tick < 2000:
    rollIn w, Point(), point(1, 0)
    w.step
    tows += w.shown(LaikaTow)
  check tows == 0
  # But it stops one that doesn't: here the moon comes at her.
  while w.units[FirstProp].p.x < 10 and w.tick < 2000:
    rollIn w, Point(), point(-3, 0)
    w.step
    tows += w.shown(LaikaTow)
  check tows == 1

proc testCopy() =
  # The backfire's flies there and back once, hurts 0.6 as much and doesn't tow.
  var w = newField(point(-10, 5))
  rollIn w, point(10, 5)
  castCopy w, 0, Q, w.units[3].p, 0.6
  check w.props.items[0].kind == LaikaEcho
  run w, 2
  check w.units[0].look[0] == 0
  run w, 50
  check near(w.lost(3), Sputnik * 0.6)
  while w.props.alive > 0 and w.tick < 2000: w.step
  check w.units[MoonPlace].v == Point() and w.tick < 700

proc testLamp() =
  var w = newField(point(40, 20))
  launch w, point(-10, 5)
  run w, 20
  check w.lights.len == 0
  w.eclipseUntil = w.tick + 60
  run w, 40
  check w.lights.len == 1 and near(w.lights.items[0].r, 7, 0.2)
  run w, 60
  check w.lights.len == 0

# SPACE

proc testJet() =
  var w = newField(point(-16, 5))
  press w, Space, point(-10, 5)
  let flight = w.units[0].motion
  check flight.kind == Leap and near(distance(flight.start, flight.goal), 8)
  check flight.until - w.tick == ticks(0.42) and Hero1 in w.units[0].flags
  check w.heroes[0].readyAt[Space] == w.tick + ticks(14) and w.shown(LaikaJet) == 1
  var fires = 0
  for i in 0..<220:
    let before = w.lost(3)
    w.units[3].hurtAt = w.tick
    w.step
    if w.lost(3) > before + 1:
      inc fires
      check near(w.lost(3) - before, Burn)
  # For 2.5 seconds, every quarter of one.
  check fires == 10 and w.tracks.alive == 0 and near(w.units[0].p.x, -12, 0.05)
  check Hero1 notin w.units[0].flags

# R

proc testHome() =
  # Without a satellite one falls from the sky, 1.4 seconds after the windup.
  var w = newField(point(-8, 5))
  press w, R, w.units[3].p
  while w.props.alive == 0 and w.tick < 60: w.step
  let begun = w.tick
  check w.units[FirstProp].h > 40 and Hero3 in w.units[0].flags and w.isCrashing
  while w.lost(3) == 0 and w.tick < 300: w.step
  check w.tick - begun == ticks(1.4) and near(w.lost(3), Crash)
  check w.shown(LaikaBoom) == 1 and near(distance(w.units[FirstProp].p, w.units[3].p), 0)
  check near(w.units[FirstProp].h, 0)
  run w, 2
  check w.props.alive == 0 and not w.isCrashing

proc testHomeTwo() =
  # Two crash 0.15 seconds apart, the second with 60%, and a third that is
  # already leaving doesn't.
  var w = newField(point(-8, 0))
  for i in 0..<3:
    launch w, point(-20, 15)
    run w, 20
  w.props.items[0].until = w.tick + 40
  press w, R, w.units[3].p
  while not w.isCrashing and w.tick < 2000: w.step
  let begun = w.tick
  var booms: List[4, int32] = default(List[4, int32])
  for i in 0..<120:
    w.units[3].hurtAt = w.tick
    w.step
    if w.shown(LaikaBoom) > 0: add booms, w.tick - begun
  check booms.len == 2 and booms.items[0] == ticks(1.4) and booms.items[1] == ticks(1.55)
  check near(w.lost(3), Crash * 1.6) and w.props.alive == 0

proc testHomeKick() =
  var w = newField(point(40, 20))
  rollIn w, point(-5, 5)
  press w, R, point(-8, 5)
  while w.units[MoonPlace].v == Point() and w.tick < 300: w.step
  check near(w.units[MoonPlace].v.length, KickUltimate, 0.2)
  check w.heroes[0].score.kicks == 1

# Stopped

proc newJet(): World =
  result = newField(point(-16, 5))
  press result, Space, point(-10, 5)
  run result, 10
  check Hero1 in result.units[0].flags and (result.tracks.alive > 0)

proc testStunned() =
  # In the windup: nothing flies or falls.
  for slot in [Q, R]:
    var w = newField(point(-8, 5))
    press w, slot, w.units[3].p
    run w, 5
    check w.stun(0, 30, FromFoe)
    check w.heroes[0].readyAt[slot] == w.tick + ticks(3)
    run w, 120
    check w.lost(3) == 0 and w.props.alive == 0 and not w.isCrashing
  # The jetpack goes on.
  var w = newJet()
  check w.stun(0, 30, FromFoe)
  run w, 2
  check Hero1 in w.units[0].flags
  run w, 30
  check near(w.units[0].p.x, -12, 0.05)

proc testThrown() =
  var w = newJet()
  check w.throwUp(0, 30, FromFoe, point(0, 6))
  run w, 1
  check Hero1 notin w.units[0].flags
  let head = w.tracks.items[0].head
  run w, 20
  check w.tracks.items[0].head == head, "no fire where she is thrown"

proc testFelled() =
  var w = newJet()
  w.knockOut
  run w, 1
  check w.heroes[0].where == Sky and Hero1 notin w.units[0].flags and w.tracks.alive > 0
  run w, 200
  check w.tracks.alive == 0
  # Satellites go on without her, and what she has called comes down.
  w = newField(point(-8, 5))
  launch w, w.units[3].p
  w.knockOut
  run w, 40
  check w.props.alive == 1 and near(w.lost(3), Sputnik)
  w = newField(point(-8, 5))
  press w, R, w.units[3].p
  run w, 20
  check w.isCrashing
  w.knockOut
  run w, 90
  check near(w.lost(3), Crash) and w.props.alive == 0

proc testDawn() =
  var w = newJet()
  launch w, point(-10, 5)
  press w, R, point(-8, 5)
  run w, 40
  check w.isCrashing
  w.breakDawn
  check w.props.alive == 0 and not w.isCrashing and w.tracks.alive == 0
  run w, 1
  check w.units[0].look[0] == 0

proc testLaika*() =
  testRay()
  testSputnik()
  testFour()
  testTow()
  testCopy()
  testLamp()
  testJet()
  testHome()
  testHomeTwo()
  testHomeKick()
  testStunned()
  testThrown()
  testFelled()
  testDawn()
