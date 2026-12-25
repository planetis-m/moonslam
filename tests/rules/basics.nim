## What the rules stand on: pools and handles, ticks, chance, points, and a
## `World` that copies as a value.

import ../[checks, field]
import ../../core/[chance, points, pools, ticks]
import ../../game/[defs, rules, spawn, state, step, texts]

proc testPool() =
  var pool = Pool[4, int]()
  check not pool.has(Handle()), "the default handle is nobody"
  let a = pool.keep(1)
  let b = pool.keep(2)
  check pool.has(a) and pool.has(b)
  check pool.place[0] == New, "it acts from the next tick on"
  pool.sweep
  check pool.place[0] == Used and pool.top == 2

  finish pool, a
  check not pool.has(a)
  add pool, 3
  check pool.items[2] == 3, "a place that is done isn't free until the sweep"
  pool.sweep
  let c = pool.keep(4)
  check c.index == a.index
  check pool.has(c) and not pool.has(a), "the old handle doesn't find the new entry"
  check pool.handle(0) == c

  add pool, 5
  check pool.missed == 0
  let none = pool.keep(6)
  check pool.missed == 1 and not pool.has(none)

  finish pool, b
  for i in 2..3: finish pool, pool.handle(i)
  pool.sweep
  check pool.top == 1, "steps end at the last entry"
  finish pool, b
  check pool.has(c)

proc testGenerations() =
  var pool = Pool[1, int]()
  let first = pool.keep(0)
  for i in 0..<65535:
    finish pool, pool.handle(0)
    pool.sweep
    add pool, i
  check pool.generation[0] != 0
  check pool.has(pool.handle(0))
  check pool.has(first), "after 65535 others a handle comes back"

proc testTicks() =
  check ticks(0.13) == 8
  check ticks(0) == 0
  let half: float32 = 0.5
  check ticks(half) == 30
  check near(seconds(90), 1.5)

proc testChance() =
  var a = Chance(seed: 7)
  var b = Chance(seed: 7)
  var c = Chance(seed: 8)
  var sum: float32 = 0
  var same = 0
  var faces = default(array[6, int])
  for i in 0..<6000:
    let x = a.roll
    check x >= 0 and x < 1
    check x == b.roll
    if x == c.roll: inc same
    sum += x
    inc faces[a.pick(6)]
    discard b.pick(6)
  check same < 5
  check near(sum / 6000, 0.5, 0.02)
  for count in faces: check count > 850 and count < 1150

proc testPoints() =
  let east = point(1, 0)
  check near(point(3, 4).length, 5)
  check near(direction(point(1, 1), point(1, 5)), point(0, 1))
  check direction(east, east) == Forward
  check within(east, point(3, 0), 2) and not within(east, east, -1)
  check near(rotated(east, turnAngle(east, point(0, 2))), point(0, 1))
  check near(headingDir(heading(point(0.6, -0.8))), point(0.6, -0.8))
  check near(angleDelta(degrees(170), degrees(-170)), degrees(20))
  check near(angleDelta(degrees(-170), degrees(170)), degrees(-20))
  check near(reflected(east, point(-1, 0)), point(-1, 0))
  check reflected(east, east) == east
  check near(nearestOnSegment(point(0, 0), point(4, 0), point(9, 3)), point(4, 0))
  check near(rayCircle(point(0, 0), east, point(5, 0), 2), 3)
  check rayCircle(point(0, 0), east, point(5, 3), 2) == Far
  check rayCircle(point(5, 1), -east, point(5, 0), 2) == Far, "from inside and leaving"
  check segmentsCross(point(0, -1), point(0, 1), point(-1, 0), point(1, 0))
  check not segmentsCross(point(0, 1), point(0, 2), point(-1, 0), point(1, 0))
  let seen = relative(point(1, 1), east, point(4, 3))
  check near(seen.along, 3) and near(seen.side, -2)

proc testWorld() =
  var a = newWorld(5)
  check a.units[3].hurtBy[2] == Never and a.moon.last[1] == Nobody
  check a.moon.owner == NoTeam and a.windows[0] == CoreWindows
  a.units[3].hp = 700
  add a.heroes[3].items, Straw
  incl a.heroes[3].has, Straw
  let shot = a.shots.keep(Shot(kind: MossSeed, origin: Origin(unit: 3, slot: Q), damage: 50))
  a.step
  check a.shots.has(shot)

  let seed = a.chance.seed
  var b = a
  check b.tick == a.tick and b.units[3].hp == 700 and b.shots.has(shot)
  b.step
  b.units[3].hp = 100
  add b.heroes[3].items, Soup
  b.shots.items[shot.index].damage = 1
  finish b.shots, shot
  b.thump[2].beat = 3
  discard b.chance.roll
  check a.tick == 1 and b.tick == 2
  check a.units[3].hp == 700
  check a.heroes[3].items.len == 1 and b.heroes[3].items.len == 2
  check a.shots.has(shot) and a.shots.items[shot.index].damage == 50
  check a.thump[2].beat == 0
  check a.chance.seed == seed and b.chance.seed != seed
  check a.heroes[3].has == {Straw}

proc testSettle() =
  var w = newWorld(1)
  for u in [3, MoonPlace, CrabPlace, 3]: add w.hits, Hit(target: u, felled: u == 3)
  w.settle
  check w.settled == 4
  w.settle
  check w.settled == 4

proc testBasics*() =
  testPool()
  testGenerations()
  testTicks()
  testChance()
  testPoints()
  testWorld()
  testSettle()
