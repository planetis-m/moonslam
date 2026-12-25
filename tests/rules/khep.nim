## Khep: the ball at his side, kicked, ridden and on fire, and what is left when
## something stops him.
##
## His power is 90.6. The foes are Halleys, whose armor takes a part of all
## damage.

import ../[checks, field]
import ../../core/[points, pools]
import ../../game/[arena, combat, defs, moon, motion, rules, spawn, state, step, turn]

const
  Kick: float32 = 204.22 * Taken ## 110 * 1.28 + 0.7 * 90.6
  Burn: float32 = 62.92 * Taken / 5 ## 35 * 1.28 + 0.2 * 90.6 a second
  Fist: float32 = 90.6 * Taken

proc newField(foe: Point; p = Start; size: int32 = 0): World =
  ## Khep as 0 with a grown ball, and a foe as 3, without day, moon and crab.
  result = newDuel(Khep, foe, p)
  result.khep[0].size = size
  run result, 60

func ball(w: World): MaybeUnit = unitOf(w.khep[0].ball)

proc kick(w: var World; aim: Point): int =
  ## Gives the ball after its windup.
  press w, Q, aim
  let start = w.tick
  while w.firstShot < 0 and w.tick < start + 30: step w
  result = w.firstShot
  check result >= 0, "a ball"

proc goesHome(w: var World; i: int) =
  let start = w.tick
  while w.shots.place[i] in {New, Used} and w.tick < start + 900: step w
  check w.shots.place[i] notin {New, Used}, "it comes home"

# The ball at his side

proc testBall() =
  var w = newField(Away)
  check w.props.has(w.khep[0].ball) and near(w.units[w.ball].r, 0.8)
  check near(distance(w.units[w.ball].p, w.units[0].p), 1.75)
  w.heroes[0].input = Input(walk: Along, way: point(0, -1), aim: Start)
  run w, 60
  let way = direction(w.units[0].p, w.units[w.ball].p)
  check way.dot(point(0, -1)) > 0.99, "it has rolled around to his front"

  # It grows as he walks, and he with it.
  w.khep[0].grown = 39.9
  run w, 5
  check w.khep[0].size == 1 and w.khep[0].grown < 0.5
  run w, 60
  check near(w.units[w.ball].r, 1.2)
  check near(w.units[0].stats.range, 2.7) and near(w.units[0].stats.armor, 51)

  # Something that throws him about doesn't make it grow.
  w.heroes[0].input = Input(aim: Start)
  run w, 30
  let grown = w.khep[0].grown
  discard w.shove(0, point(3, 0), 20, FromFoe)
  run w, 20
  check near(w.khep[0].grown, grown, 0.15)

proc testAtWall() =
  # Close to a gong, the ball stays outside of it.
  var w = newField(Away, point(0, -11))
  w.heroes[0].input = Input(walk: Along, way: point(0, -1), aim: Start)
  for i in 0..<120:
    step w
    if i > 30: check hasRoom(w.units[w.ball].p, w.units[w.ball].r - 0.25, true)

proc testFist() =
  var w = newField(point(-17.5, 5), size = 2)
  run w, LookEvery
  w.heroes[0].input.aim = w.units[3].p
  w.heroes[0].input.attack = true
  while w.heroes[0].strikes < 1: step w
  w.heroes[0].input.attack = false
  run w, 15
  check near(w.lost(3), Fist * 1.24)

# Q

proc testKick() =
  var w = newField(point(-5, 5))
  let i = w.kick(point(20, 5))
  check w.shots.items[i].isOwn and w.heroes[0].again[Q].again == KhepCallBack
  check w.units[w.ball].r < 0.3, "a new one grows"
  var flat = 0
  while w.lost(3) == 0 and w.tick < 200:
    step w
    flat += w.shown(KhepFlat)
  check near(w.lost(3), Kick) and flat == 1 and w.hasBuff(3, KhepFlat)
  check near(w.units[3].stats.speed, 4.2)
  # It turns when it is far away, and hits once more, half as hard.
  run w, 30
  press w, Q, Start
  check w.shots.items[i].under and w.heroes[0].again[Q].again == Nothing
  var merged = 0
  while w.shots.place[i] in {New, Used} and w.tick < 900:
    w.units[3].hurtAt = w.tick
    step w
    merged += w.shown(KhepMerge)
  check merged == 1 and near(w.lost(3), Kick * 1.5)
  run w, 60
  check w.khep[0].size == 0

proc testCalledSoon() =
  # Whom it has only just hit it doesn't hit again.
  var w = newField(point(-10, 5))
  let i = w.kick(point(20, 5))
  while w.lost(3) == 0 and w.tick < 200: step w
  press w, Q, Start
  goesHome w, i
  check near(w.lost(3), Kick)

proc testKickGrows() =
  # Off the gong at z -14.5 and on: the larger ball comes back to his side.
  var w = newField(Away, point(0, -5), 1)
  w.khep[0].grown = 5
  let i = w.kick(point(0, -14))
  check w.shots.items[i].size == 1 and near(w.shots.items[i].r, 1.2)
  check near(bankBonus(w.shots.items[i]), 0.2)
  while w.shots.items[i].bounces == 0 and w.tick < 200: step w
  check w.shots.items[i].size == 2 and near(bankBonus(w.shots.items[i]), 0.4)
  press w, Q, Start
  goesHome w, i
  check w.khep[0].size == 2 and w.khep[0].grown > 5
  check w.units[w.ball].r > 1.5

proc testOwnWay() =
  # Not called back, it comes home by itself.
  var w = newField(point(-20, -12))
  let i = w.kick(point(20, 7))
  goesHome w, i
  check w.khep[0].size == 3 and w.heroes[0].again[Q].again == Nothing

proc testKickMoon() =
  var w = newField(Away)
  rollIn w, point(-9, 5)
  let i = w.kick(point(0, 5))
  while w.units[MoonPlace].v == Point() and w.tick < 200: step w
  check near(w.units[MoonPlace].v.length, KickAbility, 0.2)
  goesHome w, i
  check w.heroes[0].score.kicks == 1
  check w.shots.items[i].spent

  # The largest ball kicks nearly like an ultimate.
  w = newField(Away, size = 3)
  rollIn w, point(-9, 5)
  discard w.kick(point(0, 5))
  while w.units[MoonPlace].v == Point() and w.tick < 200: step w
  check near(w.units[MoonPlace].v.length, 10, 0.3)

  # On its way home, half as hard.
  w = newField(Away, point(0, 5))
  let j = w.kick(point(-20, 5))
  while w.shots.items[j].p.x > -20 and w.tick < 300: step w
  rollIn w, point(-9, 5)
  press w, Q, Start
  while w.units[MoonPlace].v == Point() and w.tick < 400: step w
  let v = w.units[MoonPlace].v.length
  check v > 3 and v < 4.6
  goesHome w, j
  check w.heroes[0].score.kicks == 1

proc testSentBack() =
  # An express return makes it come home early; it stays his.
  var w = newField(point(-5, 5))
  incl w.heroes[3].has, Sender
  let i = w.kick(point(20, 5))
  while not w.shots.items[i].under and w.tick < 200: step w
  check w.lost(3) == 0 and w.shots.items[i].origin.unit == 0 and w.shots.items[i].team == 0
  check w.heroes[3].itemState.readyAt[Sender] > w.tick
  goesHome w, i
  check w.lost(0) == 0 and w.lost(3) == 0

proc testCopy() =
  # The backfire's ball does 0.6 of it, and neither takes nor gives his own.
  var w = newField(point(-5, 5), size = 1)
  w.khep[0].kickedSize = 2
  castCopy w, 0, Q, point(20, 5), 0.6
  let i = w.firstShot
  check w.shots.items[i].size == 2 and not w.shots.items[i].isOwn
  while w.lost(3) == 0 and w.tick < 200: step w
  check near(w.lost(3), Kick * 0.6 * 1.4)
  goesHome w, i
  check w.khep[0].size == 1

# SPACE

proc testRide() =
  var w = newField(point(-15, 5))
  w.heroes[0].input = Input(walk: Along, way: point(1, 0))
  press w, Space, point(0, 5)
  check w.heroes[0].again[Space].again == KhepHopOff
  run w, 2
  check near(w.units[0].stats.speed, 8.4)
  var bumps = 0
  for i in 0..<60:
    step w
    bumps += w.shown(KhepBump)
  check bumps == 1 and abs(w.units[3].p.z - 5) > 1.5 and w.lost(3) == 0
  check near(w.units[0].h, 0.45) and near(distance(w.units[w.ball].p, w.units[0].p), 0, 0.2)
  run w, 100
  check w.units[0].h == 0 and not w.hasBuff(0, KhepRide)
  check w.heroes[0].again[Space].again == Nothing

proc testHopOff() =
  var w = newField(Away)
  press w, Space, point(0, 5)
  run w, 20
  press w, Space, point(0, 5)
  let flight = w.units[0].motion
  check flight.kind == Leap and near(distance(flight.start, flight.goal), 4)
  check not w.hasBuff(0, KhepRide)

  # Over the moon.
  w = newField(Away)
  rollIn w, point(-15, 5)
  press w, Space, point(0, 5)
  run w, 20
  press w, Space, point(0, 5)
  check w.units[0].motion.goal.x > -11.5
  run w, 60
  check w.units[0].motion.kind == Free and w.units[0].p.x > -11.5

proc testKickEndsRide() =
  var w = newField(Away)
  press w, Space, point(0, 5)
  run w, 20
  discard w.kick(point(20, 5))
  step w
  check not w.hasBuff(0, KhepRide) and w.heroes[0].again[Space].again == Nothing

proc testOffCover() =
  # A ride that ends on a rock.
  let rock = Solids.items[TallSolids]
  var w = newField(Away, rock.middle + point(0, 5))
  press w, Space, rock.middle
  run w, 30
  w.units[0].p = rock.middle
  run w, 180
  check w.units[0].h == 0 and w.units[0].motion.kind == Free
  check w.hasRoom(w.units[0].p, w.units[0].r * 0.9, 0)

proc testRollsMoon() =
  var w = newField(Away)
  rollIn w, point(-15, 5)
  w.heroes[0].input = Input(walk: Along, way: point(1, 0), aim: point(0, 5))
  run w, 60
  check w.units[MoonPlace].v.x > 1.5 and w.hasBuff(0, KhepRoll)
  check w.units[0].stats.speed < 3.7

# R

proc testSun() =
  var w = newField(point(-15, 5), size = 1)
  press w, R, Start
  run w, 18
  check near(w.shieldOf(0), 198.8'f32) and w.zones.alive == 1
  run w, 60
  check w.lost(3) == 0
  let before = w.lost(3)
  var burns = 0
  for i in 0..<120:
    let was = w.lost(3)
    w.units[3].hurtAt = w.tick
    step w
    if w.lost(3) > was: inc burns
  check burns == 10 and near(w.lost(3) - before, Burn * 1.2 * 10, 0.1)
  check InLight in w.units[3].flags and Burning in w.units[w.ball].flags
  check w.khep[0].lit == 1

  # It goes with the kicked ball, and Q cools faster.
  let i = w.kick(point(20, 5))
  let ready = w.heroes[0].readyAt[Q]
  run w, 30
  check w.heroes[0].readyAt[Q] == ready - 30
  check near(distance(w.zones.items[w.khep[0].sun.index].p, w.shots.items[i].p), 0, 0.5)
  run w, 400
  check w.zones.alive == 0 and w.khep[0].lit == 0 and w.shieldOf(0) == 0

# The cardboard copy

proc testStar() =
  var w = newField(Away, size = 2)
  add w.heroes[0].items, Cardboard
  incl w.heroes[0].has, Cardboard
  press w, Space, point(0, 5)
  run w, 5
  check w.count(KhepStar) == 1
  run w, 100
  var copy = Nobody
  var star = Nobody
  for i in 0..<w.props.top:
    if w.props.place[i] == Used:
      if w.props.items[i].kind == ItemCardboard: copy = asUnit(FirstProp + i)
      if w.props.items[i].kind == KhepStar: star = asUnit(FirstProp + i)
  check star != Nobody and near(w.units[star].r, 1.6)
  check distance(w.units[star].p, w.units[copy].p) < 3.2
  run w, 300
  check w.count(KhepStar) == 0

# Stopped

proc newRide(): World =
  result = newField(Away, size = 2)
  press result, Space, point(0, 5)
  run result, 20
  check result.hasBuff(0, KhepRide)

proc newSun(): World =
  ## With the ball kicked and burning.
  result = newField(Away, size = 2)
  press result, R, Start
  run result, 40
  discard result.kick(point(20, 5))
  run result, 20
  check result.zones.alive == 1 and result.firstShot >= 0

proc testStunned() =
  var w = newRide()
  check w.stun(0, 30, FromFoe)
  run w, 2
  check not w.hasBuff(0, KhepRide) and w.heroes[0].again[Space].again == Nothing
  run w, 20
  check w.units[0].h == 0 and w.khep[0].size == 2

  w = newRide()
  check w.throwUp(0, 30, FromFoe)
  run w, 2
  check not w.hasBuff(0, KhepRide) and w.units[0].motion.kind == Knock

  # In the windup of Q the ball stays with him; the sun and a kicked ball go on.
  w = newField(Away)
  press w, Q, point(20, 5)
  run w, 5
  check w.stun(0, 30, FromFoe)
  run w, 60
  check w.firstShot < 0 and near(distance(w.units[w.ball].p, w.units[0].p), 1.75, 0.1)
  w = newSun()
  check w.stun(0, 30, FromFoe)
  run w, 2
  check w.zones.alive == 1 and w.firstShot >= 0

proc assertGone(w: World) =
  check w.zones.alive == 0 and w.firstShot < 0 and w.count(KhepStar) == 0
  check not w.props.has(w.khep[0].ball)
  for i in 0..<w.props.top: check w.props.place[i] != Used

proc testFelled() =
  for rides in [false, true]:
    var w = if rides: newRide() else: newSun()
    knockOut w
    run w, 2
    check w.heroes[0].where == Sky and w.khep[0].size == 0
    assertGone w

proc testDawn() =
  for rides in [false, true]:
    var w = if rides: newRide() else: newSun()
    let size = w.khep[0].size
    breakDawn w
    step w
    check w.heroes[0].where == Sky and w.khep[0].size == size
    assertGone w

proc testKhep*() =
  testBall()
  testAtWall()
  testFist()
  testKick()
  testCalledSoon()
  testKickGrows()
  testOwnWay()
  testKickMoon()
  testSentBack()
  testCopy()
  testRide()
  testHopOff()
  testKickEndsRide()
  testOffCover()
  testRollsMoon()
  testSun()
  testStar()
  testStunned()
  testFelled()
  testDawn()
