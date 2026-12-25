## What a bot does in simple places.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[arena, defs, moon, motion, spawn, state, step, turn]
import ../../bots/[bot, foresee, nav, team, think, tools]

const East: int8 = 1

type Field = object
  w: World
  bots: Bots

proc enter(f: var Field; h: HeroId; kind: HeroKind; p: Point) =
  ## On the ground, and without a will of its own.
  enter f.w, h, kind, p
  f.w.heroes[h].isHuman = true

proc newField(kind: HeroKind; p: Point; skill: float32 = 1; seed: uint32 = 5): Field =
  ## Hero 0 is a bot. Without day, moon and crab.
  result = Field(w: newWorld(seed),
    bots: newBots(seed, [skill, skill, skill, skill, skill, skill]))
  result.w.isSandbox = true
  enter result, 0, kind, p
  result.w.heroes[0].isHuman = false

proc step(f: var Field) =
  var inputs = default(array[MaxHeroes, Input])
  for h in 0..<MaxHeroes: inputs[h] = f.w.heroes[h].input
  decide f.bots, f.w, inputs
  for h in 0..<MaxHeroes: f.w.heroes[h].input = inputs[h]
  f.w.step

proc run(f: var Field; count: int32) =
  for i in 0..<count: f.step

proc moodAgainst(own, foe, far: float32): Mood =
  var f = newField(Digby, point(0, 5))
  if far > 0:
    enter f, 3, Thump, point(far, 5)
    f.w.units[3].hp = f.w.units[3].stats.maxHp * foe
  f.w.units[0].hp = f.w.units[0].stats.maxHp * own
  run f, 30
  result = f.bots.bots[0].mood

proc testMoods() =
  check moodAgainst(1, 1, 0) == Walk
  check moodAgainst(1, 0.2, 6) == Chase
  check moodAgainst(0.15, 1, 6) == Flee

proc testFleeing() =
  var f = newField(Halley, point(0, 5))
  enter f, 3, Thump, point(6, 5)
  f.w.units[0].hp = 150
  run f, 60
  check distance(f.w.units[0].p, f.w.units[3].p) > 9

proc testSaving() =
  ## The moon rolls at the bot's own core. Alone nobody can hold it for ever, but
  ## every hero for a while.
  proc holds(kind: HeroKind; seed: uint32; isIdle: bool): int32 =
    ## Ticks until it slams.
    var f = newField(kind, point(-34, (if isIdle: 20'f32 else: 0'f32)), 1, seed)
    f.w.heroes[0].isHuman = isIdle
    rollIn f.w, point(-22, 3), point(-9, 0), naps = false
    while f.w.moon.phase == Play and f.w.tick < ticks(30): f.step
    result = f.w.tick
  let alone = holds(Digby, 1, true)
  check alone < ticks(8)
  var all: int32 = 0
  for kind in HeroKind:
    var sum: int32 = 0
    for seed in 1'u32..6: sum += holds(kind, seed, false)
    check sum div 6 > alone + ticks(0.5), $int(kind)
    all += sum div 6
  check all div 9 > alone * 2, $(all div 9)

proc testDodging() =
  ## A good bot hops over most waves, one of skill 0 over few.
  proc hitsAt(skill: float32): int =
    var f = newField(Moss, point(0, 5), skill)
    enter f, 3, Thump, point(25, 24)
    result = 0
    for i in 0..<30:
      f.w.units[0].hp = f.w.units[0].stats.maxHp
      let wave = f.w.wave(Wave(kind: ThumpTour, origin: Origin(unit: 3, slot: R,
        press: 1000 + int32(i)), team: East, p: offset(f.w.units[0].p, point(1, 0), 9),
        speed: 8, reach: 20, damage: 10))
      var wasHit = false
      for k in 0..<ticks(2.5):
        f.step
        if f.w.waves.has(wave) and 0 in f.w.waves.items[wave.index].hits:
          if f.w.units[0].hurtAt >= f.w.tick - 1: wasHit = true
      if wasHit: inc result
  let good = hitsAt(1.6)
  let bad = hitsAt(0)
  check good <= 12 and bad >= 18, $good & " " & $bad

proc testHarmlessTrail() =
  ## Only what hurts is a danger: not Halley's trail, but Laika's fire.
  proc dangersOf(kind: TrackKind): int =
    var f = newField(Moss, point(0, 5))
    enter f, 3, Halley, point(25, 24)
    track f.w, Track(kind: kind, affects: Everyone, origin: Origin(unit: 3), team: East,
      p: point(-5, 5), dir: point(1, 0), head: 10, half: 1.5, life: ticks(4),
      every: ticks(0.25))
    result = f.w.dangers(0).len
  check dangersOf(HalleyTrail) == 0 and dangersOf(LaikaScorch) == 1

proc testHauling() =
  ## Alone by day, a bot beats the crab and hauls the rope.
  var f = newField(Digby, point(-10, 4))
  f.w.isSandbox = false
  f.w.moon.phase = Up
  f.w.moon.since = 0
  f.w.moon.until = ticks(90)
  run f, 2
  check f.w.units[CrabPlace].alive and f.w.units[CrabPlace].team == NoTeam
  var count = 0
  while f.w.units[CrabPlace].team != 0 and count < ticks(25):
    f.step
    inc count
  check f.w.units[CrabPlace].team == 0
  let x = f.w.units[CrabPlace].p.x
  run f, ticks(4)
  check abs(f.w.units[CrabPlace].p.x - x) > 1
  check within(f.w.units[0].p, f.w.units[CrabPlace].p, HaulReach + 4)

proc walkBeside(a, b: Point): float32 =
  ## Starts at an enemy's wall from `a` to `b` and wants to get behind it.
  ## How far away it is in the end.
  var w = newWorld(5)
  enter w, 3, Halley, point(-20, 5)
  enter w, 0, Moss, point(16.4, 9.1)
  wall w, Wall(owner: 3, a: a, b: b, half: 0.7, until: 10000)
  run w, 2
  let goal = point(5.1, 15.5)
  var feet = Feet()
  for i in 0..<400:
    let way = feet.toward(w, w.units[0].p, goal, 0, 1)
    if way != Point(): w.units[0].p = offset(w.units[0].p, way, 0.09)
    pushOut w, 0
    w.step
  check feet.toward(w, w.units[0].p, goal, 0, 1) == Point(), "it still walks"
  result = distance(w.units[0].p, goal)

proc testBesideWall() =
  ## Whoever touches an enemy's wall finds the way around it, or waits if there
  ## is none.
  check walkBeside(point(14.5, 1.6), point(14.8, 17.4)) < 1.5
  check walkBeside(point(14.2, -40), point(15.2, 40)) > 8

proc testAimError() =
  ## Smaller with skill: at most 2.445 times 0.138 at 0.3, 0.075 at 1, and 0.018.
  proc spread(skill, most: float32): float32 =
    result = 0
    for seed in 1'u32..40:
      let f = newField(Mira, point(-5, 5), skill, seed)
      var b = f.bots.bots[0]
      press b, f.w, Q, point(15, 5)
      let error = abs(turnAngle(b.presses.items[0].aim - f.w.units[0].p, point(1, 0)))
      check error <= 2.445 * most + 0.001
      result += error / 40
  let weak = spread(0.3, 0.138)
  let fair = spread(1, 0.075)
  let best = spread(2, 0.018)
  check weak > fair * 1.2 and fair > best * 2 and best > 0

proc testAimFollows() =
  ## Between the decision and the press the aim goes along with the moon.
  var f = newField(Mira, point(-5, 5), 1.6)
  rollIn f.w, point(5, 5)
  f.bots.bots[0].landedAt = 0
  f.bots.bots[0].thinkAt = 10000
  pressOnMoon f.bots.bots[0], f.w, R
  let aim = f.bots.bots[0].presses.items[0].aim
  f.bots.bots[0].presses.items[0].at = f.w.tick
  f.w.units[MoonPlace].p += point(0, 3)
  var inputs = default(array[MaxHeroes, Input])
  decide f.bots, f.w, inputs
  check R in inputs[0].casts
  check near(inputs[0].aim.x, aim.x) and near(inputs[0].aim.z, aim.z + 3)

proc testBots*() =
  testMoods()
  testFleeing()
  testSaving()
  testDodging()
  testHarmlessTrail()
  testHauling()
  testBesideWall()
  testAimError()
  testAimFollows()
