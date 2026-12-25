## Mira: her image, the shards, trading places and the flip, and what is left
## when something stops her.
##
## Her power is 60 and her armor 28. The foes are Halleys with an armor of 27.4.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, motion, rules, spawn, state, step, turn]

const
  Bolt: float32 = 60 * Taken
  # 89.6 + 0.6 * 60, 89.6 + 0.45 * 60
  Shard: float32 = 125.6 * Taken
  Shattered: float32 = 116.6 * Taken
  Third: float32 = 1'f32 / 3

proc newField(foe: Point; p = Start): World =
  ## Mira as 0 and a foe as 3, without day, moon and crab. Her image is there.
  result = newDuel(Mira, foe, p)
  run result, LookEvery

func image(w: World): UnitId =
  check w.props.has(w.mira[0].image)
  result = unitOf(w.mira[0].image)

func shotOf(w: World; side: int8): int =
  result = -1
  for i in 0..<w.shots.top:
    if w.shots.place[i] in {New, Used} and w.shots.items[i].side == side: result = i

# The image

proc testImage() =
  var w = newField(point(0, 5))
  let u = w.image
  check w.units[u].p == point(20, -5) and near(w.units[u].hp, 910)
  w.heroes[0].input = Input(walk: Along, way: point(0, 1), aim: point(0, 5))
  run w, 20
  check w.units[u].p == -w.units[0].p and w.units[u].face == -w.units[0].face
  discard w.stun(0, 30, FromFoe)
  run w, 2
  check Stun in w.units[u].flags and Untouchable notin w.units[u].flags

proc testPassedOn() =
  # A third of a hit on it reaches her, less her armor.
  var w = newField(point(0, 5))
  let u = w.image
  var hit = Hit(origin: FromFoe, target: u, damage: 128)
  hurt w, hit
  settle w
  check near(w.lost(0), 100 * Third) and near(w.units[u].hp, w.units[0].hp)
  # A press that hits both counts once, with its greater part.
  hit.target = 0
  hurt w, hit
  check near(w.lost(0), 100)
  hit.target = u
  hurt w, hit
  settle w
  check near(w.lost(0), 100)
  hit.target = 0
  hit.origin.press = 100
  hurt w, hit
  check near(w.lost(0), 200)
  # She can be knocked out through it.
  hit.target = u
  hit.origin.press = 101
  hit.damage = 99999
  hurt w, hit
  settle w
  check w.heroes[0].where == Sky and w.knockOuts[0].killer == 3
  check not w.props.has(w.mira[0].image)

proc testHopWave() =
  # Thump's bass runs over her image while she hops, just after a SPACE, and
  # while she stands.
  for way in 0..2:
    var w = newField(point(0, 5))
    enter w, 4, Thump, point(26, -5)
    castCopy w, 4, Q, w.units[w.image].p, 1
    for i in 0..<40:
      if way == 0: w.heroes[0].hopUntil = w.tick + 3
      elif way == 1: w.heroes[0].clearUntil = w.tick + 3
      step w
    check (w.lost(0) == 0) == (way < 2)

# Attack

proc testBolts() =
  var w = newField(point(-14, 5))
  enter w, 4, Halley, point(14, -5)
  run w, LookEvery
  w.heroes[0].input.aim = w.units[3].p
  w.heroes[0].input.attack = true
  while w.heroes[0].strikes < 1: step w
  w.heroes[0].input.attack = false
  run w, 40
  check near(w.lost(3), Bolt) and near(w.lost(4), Bolt * Third)

# Q

proc testShards() =
  var w = newField(point(-14, 5))
  press w, Q, w.units[3].p
  run w, 11
  check w.shotOf(0) >= 0 and w.shotOf(1) >= 0
  run w, 12
  check near(w.lost(3), Shard) and Stun notin w.units[3].flags
  # The image's comes from the other side, a third as strong, and shatters.
  while Stun notin w.units[3].flags and w.tick < 200: step w
  check near(w.lost(3), Shard + Shard * Third + Shattered, 0.1)
  let held = w.buffOf(3, Stunned)
  check held >= 0 and w.units[3].buffs.items[held].until - w.tick == ticks(0.7)
  # The cracks are gone: the next one only cracks.
  run w, 480
  w.units[3].hp = w.units[3].stats.maxHp
  press w, Q, w.units[3].p
  run w, 24
  check near(w.lost(3), Shard)

proc testSameSide() =
  # From one side they never shatter, and after 4 seconds not at all.
  var w = newField(point(-14, 5))
  for i in 0..1:
    w.heroes[0].readyAt[Q] = 0
    press w, Q, w.units[3].p
    run w, 11
    w.shots.place[w.shotOf(1)] = Done
    run w, 14
  let before = w.lost(3)
  check near(before, Shard * 2, 0.1)
  w.mira[0].cracks[3][0].at -= ticks(4)
  w.heroes[0].readyAt[Q] = 0
  press w, Q, w.units[3].p
  run w, 11
  w.shots.place[w.shotOf(0)] = Done
  while w.lost(3) == before and w.tick < 300: step w
  check near(w.lost(3), before + Shard * Third, 0.1) and Stun notin w.units[3].flags

proc testBackfire() =
  # It flies away from the aim for both.
  var w = newField(point(30, 5))
  castCopy w, 0, Q, point(-30, 5), 0.6
  let own = w.shotOf(0)
  let other = w.shotOf(1)
  check near(w.shots.items[own].dir.x, -1)
  let away = direction(point(-10, 5), point(20, -5))
  check near(distance(w.shots.items[other].dir, away), 0)
  check near(w.shots.items[other].damage, 125.6'f32 * 0.6'f32 * Third)

# SPACE

proc testTrade() =
  var w = newField(point(-10, 5))
  let u = w.image
  let shot = w.keep(Shot(kind: HalleyBolt, origin: Origin(unit: 3), p: point(-10, 5),
    dir: point(-1, 0), homing: 0, speed: 1, range: 90, damage: 10))
  press w, Space, w.units[3].p
  check w.units[0].p == point(20, -5) and w.units[u].p == Start
  check w.shots.items[shot.index].homing == u
  check w.heroes[0].again[Space].again == MiraTradeBack
  run w, 10
  check Hero2 in w.units[0].flags and w.units[0].look[1] > 0.9 and w.units[0].look[1] < 1
  press w, Space, w.units[3].p
  check w.units[0].p == Start and w.shots.items[shot.index].homing == 0
  check w.heroes[0].again[Space].again == Nothing
  run w, 1
  check Hero2 notin w.units[0].flags
  # Only 3 seconds long.
  w.heroes[0].readyAt[Space] = 0
  press w, Space, w.units[3].p
  check w.units[0].p == point(20, -5)
  run w, 181
  check w.heroes[0].again[Space].again == Nothing and w.units[0].look[1] == 0

proc testTradeInFlight() =
  # Back in the middle of a leap she flies on over there.
  var w = newField(point(-10, 5))
  press w, Space, w.units[3].p
  run w, 12
  leap w, 0, point(20, 3), 40, 3
  run w, 10
  let goal = w.units[0].motion.goal
  press w, Space, w.units[3].p
  check w.units[0].motion.kind == Leap and w.units[0].motion.goal == -goal
  check w.units[0].p.x < 0 and w.units[0].h > 1
  run w, 40
  check near(distance(w.units[0].p, -goal), 0, 0.05)

proc testGlide() =
  # Next to the image, or where hers is beside the enemy's core, she glides.
  for p in [point(-3, 2), point(-36, 3)]:
    var w = newField(point(30, 5), p)
    press w, Space, p + point(0, 9)
    let flight = w.units[0].motion
    check flight.kind == Dash and flight.until - w.tick == ticks(0.28)
    check distance(flight.start, flight.goal) <= 7.01
    check w.heroes[0].again[Space].again == Nothing

# R

proc testFlip() =
  var w = newField(point(-17, 5))
  enter w, 1, Halley, point(16, -5)
  enter w, 4, Halley, point(-10, 5)
  press w, R, Start
  run w, 12
  check w.count(MiraFlip) == 2 and Hero1 in w.units[0].flags
  run w, 45
  check near(w.units[0].look[0], 0.5, 0.02) and w.units[3].p == point(-17, 5)
  run w, 46
  check w.count(CoreHole) == 2 and w.units[3].motion.kind == Tunnel
  check w.units[0].motion.kind == Free and w.units[4].motion.kind == Free
  run w, 40
  check near(distance(w.units[3].p, point(17, -5)), 0) and w.lost(3) == 0
  check near(distance(w.units[1].p, point(-16, 5)), 0), "a friend falls too"
  check w.count(MiraFlip) == 0 and Hero1 notin w.units[0].flags
  check w.units[0].look[0] == 0

proc testFlipWalks() =
  # The discs go with her.
  var w = newField(point(30, 5))
  press w, R, Start
  w.heroes[0].input = Input(walk: Along, way: point(1, 0), aim: point(0, 5))
  run w, 60
  let flip = w.mira[0].flips
  check w.units[0].p.x > -17 and w.zones.items[flip[0].index].p == w.units[0].p
  check w.zones.items[flip[1].index].p == -w.units[0].p
  press w, Space, point(0, 5)
  check w.units[0].p.x > 0 and w.zones.items[flip[0].index].p == w.units[0].p

proc testMoonFlip() =
  # From her own half it goes to the mirrored spot, but not within 44 of the
  # enemy's core.
  var w = newField(point(30, 20))
  rollIn w, point(-14, 5)
  press w, R, Start
  while w.units[MoonPlace].p == point(-14, 5) and w.tick < 200: step w
  let spot = offset(Cores[1], direction(Cores[1], point(14, -5)), MoonFlipGap)
  check near(distance(w.units[MoonPlace].p, spot), 0) and w.moon.owner == 0
  check w.moon.napUntil - w.tick == MoonNapFor

  # On the enemy's half it is kicked as by any ultimate.
  w = newField(point(30, 20), point(12, 5))
  rollIn w, point(18, 5)
  press w, R, w.units[0].p
  while w.units[MoonPlace].v == Point() and w.tick < 200: step w
  check near(w.units[MoonPlace].v.length, KickUltimate, 0.4)
  check near(distance(w.units[MoonPlace].p, point(18, 5)), 0)

# Stopped

proc testStopped() =
  # In the windup; afterwards a stun changes nothing.
  for wait in [5'i32, 30]:
    var w = newField(point(-17, 5))
    press w, R, Start
    run w, wait
    discard w.stun(0, 30, FromFoe)
    run w, 150
    check (w.units[3].p == point(-17, 5)) == (wait == 5)
    check (w.count(CoreHole) == 0) == (wait == 5)

proc testTakenOff() =
  ## Felled and at dawn: neither image nor flip stays.
  for isDawn in [false, true]:
    var w = newField(point(-17, 5))
    press w, R, Start
    run w, 30
    if isDawn: breakDawn w
    else: knockOut w
    run w, 2
    check w.heroes[0].where == Sky and w.count(MiraFlip) == 0
    check w.props.top == 0
    run w, 100
    check w.units[3].motion.kind != Tunnel and w.count(CoreHole) == 0

proc testMira*() =
  testImage()
  testPassedOn()
  testHopWave()
  testBolts()
  testShards()
  testSameSide()
  testBackfire()
  testTrade()
  testTradeInFlight()
  testGlide()
  testFlip()
  testFlipWalks()
  testMoonFlip()
  testStopped()
  testTakenOff()
