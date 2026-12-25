## Digby: his lamp, the jabs that add up, the drill, the dig and the trip, and
## what is left when something stops him.
##
## His power is 107.2. The foes are Halleys, whose armor takes a part of all
## damage.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, moon, motion, rules, sight, spawn, state, step,
  turn]

const
  Jab: float32 = 107.2 * Taken
  # 172.8 + 0.9 * 107.2, 134.4 + 0.6 * 107.2, 358.4 + 1.05 * 107.2
  Drill: float32 = 269.28 * Taken
  Burst: float32 = 198.72 * Taken
  Through: float32 = 470.96 * Taken

proc newField(foe: Point; p = Start): World =
  ## Digby as 0 and a foe as 3, without day, moon and crab.
  newDuel(Digby, foe, p)

func isUnder(w: World): bool = Under in w.units[0].flags

proc untilOut(w: var World) =
  let start = w.tick
  while w.isUnder and w.tick < start + 300: step w
  check not w.isUnder

# The headlamp

proc testLamp() =
  var w = newField(point(-2, 5))
  w.eclipseUntil = 36000
  w.heroes[0].input.aim = w.units[3].p
  run w, 60
  let u = unitOf(w.digby[0].lamp)
  check w.props.has(w.digby[0].lamp) and near(distance(w.units[u].p, Start), 0)
  check near(w.units[u].face.x, 1) and near(w.units[u].look[0], 1)
  check w.isDark(w.units[3].p) and w.canSee(0, 3)
  w.units[3].p = point(1, 5)
  run w, 8
  check not w.canSee(0, 3), "further than 20"
  w.units[3].p = point(-2, 5)
  w.heroes[0].input.aim = point(-40, 5)
  run w, 90
  check near(w.units[u].face.x, -1) and not w.canSee(0, 3)
  check w.props.alive == 1, "he has never more than one"

# Attack

proc testJabs() =
  var w = newField(point(-18, 5))
  run w, LookEvery
  w.heroes[0].input.aim = w.units[3].p
  w.heroes[0].input.attack = true
  # 8% more for each before, up to 40%.
  for i in 0'i32..<7:
    w.units[3].hp = w.units[3].stats.maxHp
    while w.heroes[0].strikes <= i: step w
    run w, 9
    check near(w.lost(3), Jab * (1 + min(0.4'f32, 0.08'f32 * float32(i))), 0.1)
  step w
  check near(w.units[0].look[0], 1)
  w.heroes[0].input.attack = false
  run w, 122
  check w.units[0].look[0] == 0
  let before = w.units[3].hp
  hurt w, Hit(origin: Origin(unit: 0), target: 3, kind: Basic, damage: 100)
  check near(before - w.units[3].hp, 100 * Taken), "too late"
  settle w
  hurt w, Hit(origin: Origin(unit: 0), target: 3, kind: Basic, damage: 100)
  check near(before - w.units[3].hp, 208 * Taken), "and he counts anew"

# Q

proc testDrill() =
  # The gong between them, at z -14.5, stops no drill.
  var w = newField(point(0, -20), point(0, -6))
  press w, Q, w.units[3].p
  run w, 12
  check w.shots.top == 1 and w.tracks.top == 1 and w.shots.items[0].under
  while w.lost(3) == 0 and w.tick < 100: step w
  check near(w.lost(3), Drill) and Air in w.units[3].flags
  check w.units[3].airUntil - w.tick == ticks(0.6)
  run w, 2
  check w.shots.top == 0, "it ends there"

proc testHopDrill() =
  var w = newField(point(-14, 5))
  press w, Q, w.units[3].p
  run w, 11
  w.heroes[3].hopUntil = w.tick + 30
  var cleared = 0
  for i in 0..<30:
    step w
    cleared += w.count(WaveCleared)
  check w.lost(3) == 0 and cleared == 1

proc testPop() =
  var w = newField(point(30, 5))
  rollIn w, point(-12, 5)
  press w, Q, point(-12, 5)
  while w.units[MoonPlace].motion.kind == Free and w.tick < 100: step w
  let flight = w.units[MoonPlace].motion
  check flight.until - w.tick == ticks(0.9) and near(flight.peak, 5)
  check near(distance(flight.goal, point(-5.5, 5)), 0, 0.1)
  check w.moon.owner == 0 and w.moon.by == 0

  # Straight at his own core it can't go: a kick that comes to nothing.
  w = newField(point(30, 5), point(-4, 0))
  rollIn w, point(-12, 0)
  press w, Q, point(-12, 0)
  run w, 60
  check w.units[MoonPlace].motion.kind == Free and near(w.units[MoonPlace].v.length, 0)
  check w.heroes[0].score.kicks == 1

  # Across, only the sideways part counts.
  w = newField(point(30, 5), point(4, -6))
  rollIn w, point(0, 0)
  press w, Q, point(0, 0)
  while w.units[MoonPlace].motion.kind == Free and w.tick < 100: step w
  let dir = direction(point(4, -6), point(0, 0))
  let goal = w.units[MoonPlace].motion.goal
  check near(goal.x, 0, 0.1) and near(goal.z, 6.5 * dir.z, 0.1)

  # A backfire leaves it alone.
  w = newField(point(30, 5))
  rollIn w, point(-12, 5)
  castCopy w, 0, Q, point(-12, 5), 0.6
  run w, 60
  check w.isLooseMoon and w.units[MoonPlace].v == Point()

# SPACE

proc testDig() =
  var w = newField(point(-18, 5))
  press w, Space, w.units[3].p
  check w.units[0].flags * {Under, Untouchable, Ghost} == {Under, Untouchable, Ghost}
  check not w.hurt(Hit(origin: FromFoe, target: 0, damage: 100))
  run w, 20
  check near(w.units[0].stats.speed, 8.1) and near(w.units[0].h, -2.6)
  press w, Space, w.units[3].p
  check w.count(DigbyUp) == 1 and w.heroes[0].again[Space].again == Nothing
  run w, 41
  check w.lost(3) == 0 and w.isUnder
  run w, 1
  check near(w.lost(3), Burst) and w.units[3].airUntil - w.tick == ticks(0.6)
  check not w.isUnder and w.units[0].motion.kind == Free
  check near(distance(w.units[0].p, Start), 0)
  run w, 8
  check w.units[0].h > 1.1 and w.units[0].h <= 1.2, "a small hop"
  run w, 12
  check w.units[0].h == 0 and near(w.lost(3), Burst) and w.count(DigbyUp) == 0

  # By himself he turns up after 2.2 seconds, and is out 0.7 later.
  w = newField(point(30, 5))
  press w, Space, Start
  let start = w.tick
  untilOut w
  check abs(w.tick - start - ticks(2.9)) <= 1

proc testDigWalk() =
  # Below he goes through the gong at z -14.5, and comes out where there is room.
  var w = newField(point(30, 5), point(0, -9))
  press w, Space, point(0, -20)
  w.heroes[0].input = Input(walk: Along, way: point(0, -1), aim: point(0, -20))
  var isInside = false
  for i in 0..<60:
    step w
    if not w.hasRoom(w.units[0].p, 0.5, 0): isInside = true
  check isInside and w.units[0].p.z < -14.5
  press w, Space, point(0, -20)
  untilOut w
  check w.hasRoom(w.units[0].p, w.units[0].r - 0.05, 0)

proc testOrders() =
  # R needs somebody; Q brings him up and comes right after.
  var w = newField(point(30, 5))
  press w, Space, point(-10, 5)
  run w, 20
  press w, R, point(-10, 5)
  check w.count(CastRefused) == 1 and w.count(DigbyUp) == 0
  press w, Q, point(-10, 5)
  check w.count(CastRefused) == 0 and w.count(DigbyUp) == 1
  check w.heroes[0].press[Q] == 0
  run w, 30
  w.heroes[0].input.aim = point(-20, 20)
  run w, 12
  check not w.isUnder and w.heroes[0].press[Q] != 0
  check w.heroes[0].readyAt[Q] == w.tick + ticks(10)
  run w, 12
  check w.shots.top == 1 and near(w.shots.items[0].dir.z, 1), "where he aims by then"

  # For R he comes up under whom he will grab.
  w = newField(point(-17, 5))
  run w, LookEvery
  press w, Space, w.units[3].p
  run w, 20
  press w, R, w.units[3].p
  check w.count(DigbyUp) == 1
  run w, 42
  check near(w.units[0].p.x, -17, 0.05) and near(w.lost(3), Burst)
  check w.heroes[0].casting.slot == R

# R

proc testThrough() =
  var w = newField(point(30, 5))
  press w, R, point(-10, 5)
  check w.count(CastRefused) == 1 and w.heroes[0].readyAt[R] <= w.tick
  w = newField(point(-17.5, 5))
  run w, LookEvery
  press w, R, w.units[3].p
  check w.heroes[0].casting.slot == R and w.count(DigbyGrab) == 1
  run w, 24
  check w.units[3].motion.kind == Tunnel and w.units[0].motion.kind == Tunnel
  check w.units[3].flags * {Stun, Untouchable} == {Stun, Untouchable}
  check w.lost(3) == 0 and w.count(CoreHole) == 2
  run w, 58
  check w.lost(3) == 0
  run w, 2
  check near(w.lost(3), Through)
  run w, 60
  check near(distance(w.units[0].p, point(20, -5)), 0, 0.05)
  check near(distance(w.units[3].p, point(17.5, -5)), 0, 0.05), "and not back through the hole"
  check w.units[0].motion.kind == Free and Untouchable notin w.units[0].flags

  # Where the other side is beside the enemy's core: only down and up again.
  w = newField(point(-36, 0.5), point(-36, 3))
  run w, LookEvery
  press w, R, w.units[3].p
  run w, 24
  check w.count(CoreHole) == 0 and Stun in w.units[3].flags
  run w, 30
  check w.units[0].h < -6 and w.units[3].h < -6 and w.lost(3) == 0
  run w, 60
  check near(w.lost(3), Through) and near(distance(w.units[3].p, point(-36, 0.5)), 0, 0.05)
  check w.units[3].h == 0

proc testGrabFails() =
  # Lead boots: the damage without the trip.
  var w = newField(point(-17.5, 5))
  incl w.heroes[3].has, LeadBoots
  run w, LookEvery
  press w, R, w.units[3].p
  run w, 25
  check near(w.lost(3), Through) and w.units[3].motion.kind == Free
  check w.units[0].motion.kind == Free

  # An umbrella keeps all of it out.
  w = newField(point(-17.5, 5))
  incl w.heroes[3].has, Umbrella
  run w, LookEvery
  press w, R, w.units[3].p
  run w, 25
  check w.lost(3) == 0 and w.units[3].motion.kind == Free

  # The moon gets an ultimate's kick.
  w = newField(point(30, 5))
  rollIn w, point(-15, 5)
  press w, R, point(-15, 5)
  while w.units[MoonPlace].v == Point() and w.tick < 60: step w
  check near(w.units[MoonPlace].v.length, KickUltimate, 0.4)
  check w.units[0].motion.kind == Free

# Stopped

proc testStopped() =
  for isShove in [false, true]:
    var w = newField(point(-17.5, 5))
    run w, LookEvery
    press w, R, w.units[3].p
    run w, 10
    if isShove: discard w.shove(0, point(0, 1), 10, FromFoe)
    else: discard w.stun(0, 30, FromFoe)
    run w, 2
    check w.count(DigbyGrab) == 0 and w.heroes[0].readyAt[R] - w.tick <= ticks(3)
    run w, 60
    check w.lost(3) == 0 and w.units[3].motion.kind == Free

proc testFelled() =
  # On the trip: the other one still arrives and is hurt.
  var w = newField(point(-17.5, 5))
  run w, LookEvery
  press w, R, w.units[3].p
  run w, 40
  fell w, 0, Hit(origin: FromFoe)
  settle w
  run w, 60
  check w.heroes[0].where == Sky and near(w.lost(3), Through)
  check near(w.units[3].p.x, 17.5, 0.05)

  # On the way up.
  w = newField(point(-18, 5))
  press w, Space, Start
  run w, 20
  press w, Space, Start
  fell w, 0, Hit(origin: FromFoe)
  settle w
  run w, 2
  check w.count(DigbyUp) == 0 and w.digby[0].dig == No and not w.isUnder
  run w, 60
  check w.lost(3) == 0 and w.units[0].h == 0

proc testDawn() =
  for isRising in [false, true]:
    var w = newField(point(-18, 5))
    press w, Space, Start
    run w, 12
    if isRising: press w, Space, Start
    run w, 10
    breakDawn w
    step w
    check w.heroes[0].where == Sky and w.count(DigbyUp) == 0
    check w.digby[0].dig == No and w.units[0].h == 0
    check w.props.has(w.digby[0].lamp)
    run w, 100
    check w.lost(3) == 0

proc testDigby*() =
  testLamp()
  testJabs()
  testDrill()
  testHopDrill()
  testPop()
  testDig()
  testDigWalk()
  testOrders()
  testThrough()
  testGrabFails()
  testStopped()
  testFelled()
  testDawn()
