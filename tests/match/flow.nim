## The way through a match: hero select, cards, the score and the first match.

import ../[checks, field]
import ../../core/[chance, points, pools, ticks]
import ../../game/[arena, defs, motion, rules, spawn, state, turn]
import ../../match/[cards, match, tutorial]
import playing

# Setups

func setupOf(humans: set[int8]; seed: uint32 = 5): MatchSetup =
  result = MatchSetup(seed: seed)
  for i in 0..<MaxSeats:
    result.seats[i].isHuman = int8(i) in humans
    if int8(i) in humans: result.seats[i].name = "you"

func playing(heroes: array[MaxSeats, HeroKind]; seed: uint32 = 5): MatchSetup =
  ## Without hero select.
  result = MatchSetup(seed: seed, selectFor: 0)
  for i in 0..<MaxSeats:
    result.seats[i] = SeatSetup(hasHero: true, hero: heroes[i])

const
  Mixed: array[MaxSeats, HeroKind] = [Laika, Moss, Nox, Digby, Khep, Laika]

proc run(m: var Match; count: int32) =
  for i in 0..<count: stepMatch m

# Hero select

proc testSeats() =
  let m = newMatch(setupOf({0'i8}))
  check m.phase == Select and m.seats[0].name == "you" and not m.seats[0].hasHero
  for i in 1..<MaxSeats:
    check len(m.seats[i].name) > 0 and m.seats[i].name != "you"
    for k in 1..<i: check m.seats[i].name != m.seats[k].name

proc testSkills() =
  var setup = setupOf({0'i8})
  setup.botSkill = 0.5
  var m = newMatch(setup)
  check near(m.seats[1].skill, 1) and near(m.seats[4].skill, 0.1)
  setup.botSkill = 1.2
  m = newMatch(setup)
  check near(m.seats[1].skill, 0.82) and near(m.seats[4].skill, 1.2)
  setup = setupOf({})
  setup.botSkill = 0.5
  m = newMatch(setup)
  for i in 0..<MaxSeats: check near(m.seats[i].skill, 0.5)

proc testBotsChoose() =
  for seed in 1'u32..20:
    var m = newMatch(setupOf({}, seed))
    while m.phase == Select: stepMatch m
    check m.tick <= ticks(13.5) + 1, "they don't use up the time"
    var taken: set[HeroKind] = {}
    for team in 0..1:
      var roles: set[Role] = {}
      for i in 0..<MaxSeats:
        if teamOf(i) == int8(team):
          let hero = m.seats[i].hero
          check hero notin taken and Heroes[hero].role notin roles
          check m.world.heroes[i].kind == hero and m.world.units[i].team == int8(team)
          check m.world.heroes[i].hand.len == HandSize and not m.world.heroes[i].isHuman
          incl taken, hero
          incl roles, Heroes[hero].role

proc testPicking() =
  var m = newMatch(setupOf({0'i8}))
  run m, ticks(11)
  check not m.seats[1].hasHero and not m.seats[2].hasHero, "friends wait for the player"
  for i in 3..5: check m.seats[i].isLocked
  check not m.lock(0), "nothing picked yet"
  let wanted = m.seats[4].hero
  check m.pick(0, wanted) and m.seats[0].hero == wanted
  check not m.seats[4].hasHero and not m.seats[4].isLocked, "a bot gives its hero up"
  run m, ticks(0.4)
  check m.seats[4].isLocked and m.seats[4].hero != wanted
  check not m.canSeeHero(0, 4) and m.canSeeHero(0, 1)
  check m.lock(0) and not m.pick(0, Halley), "locked is locked"
  run m, ticks(0.4)
  check m.seats[1].isLocked and not m.seats[2].isLocked
  run m, ticks(0.3)
  check m.seats[2].isLocked and m.phase == Select
  run m, ticks(3)
  check m.phase == Play and m.world.heroes[0].kind == wanted and m.world.heroes[0].isHuman
  check m.canSeeHero(0, 4) and not m.pick(0, Halley)

proc testTwoPlayers() =
  var m = newMatch(setupOf({0'i8, 1'i8}))
  check m.pick(0, Moss) and not m.pick(1, Moss) and m.pick(1, Nox)
  check m.lock(0)
  run m, ticks(0.5)
  check not m.seats[2].isLocked, "their friend still decides"
  check m.lock(1)
  run m, ticks(0.4)
  check m.seats[2].isLocked and not m.seats[3].isLocked
  run m, ticks(0.9)
  check m.seats[5].isLocked

proc testTimeUp() =
  var m = newMatch(setupOf({0'i8}))
  run m, ticks(14)
  check m.seats[1].isLocked and m.seats[2].isLocked and not m.seats[0].hasHero
  run m, ticks(6)
  check m.phase == Play
  for i in 1..<MaxSeats: check m.seats[i].hero != m.seats[0].hero

# Cards

proc testDealing() =
  var chance = Chance(seed: 9)
  var w = newWorld(1)
  for h in 0..<MaxHeroes: addHero w, h, Mixed[h], teamOf(h)
  for round in 0..<200:
    for h in 0..<MaxHeroes:
      deal w, h, chance
      check w.heroes[h].hand.len == HandSize
      var kinds: set[CardKind] = {}
      for i in 0..<HandSize:
        let item = w.heroes[h].hand.items[i]
        check item notin w.heroes[h].has
        check not (item == HotTrail and w.heroes[h].kind == Laika)
        incl kinds, Items[item].card
      check kinds == {CardKind.Attack, Guard, Trick}
  # The build counts: Laika's straw is worth 0.8, and no other attack card more
  # than 0.35 with luck and all.
  deal w, 0, chance
  check w.heroes[0].hand.items[0] == Straw
  for n in 0..<ItemSlots:
    deal w, 0, chance
    let item = w.heroes[0].hand.items[n mod HandSize]
    takeItem w, 0, item
  let seed = chance.seed
  deal w, 0, chance
  check w.heroes[0].hand.len == 0 and chance.seed == seed, "no room, no cards"

proc testTakingCards() =
  var setup = playing(Mixed)
  setup.seats[0].isHuman = true
  var m = newMatch(setup)
  run m, 1
  check m.phase == Play and m.world.heroes[1].hand.len == 3
  run m, ticks(1.5)
  for h in 1..<MaxSeats:
    check m.world.heroes[h].items.len == 1 and m.world.heroes[h].hand.len == 0
  check m.world.heroes[0].hand.len == 3 and m.world.heroes[0].where == Sky
  let first = m.world.heroes[0].hand.items[0]
  run m, ticks(7)
  check m.world.heroes[0].items.items[0] == first, "whoever falls takes the best"
  # Everybody ready comes down sooner.
  m = newMatch(setup)
  run m, 2
  let second = m.world.heroes[0].hand.items[1]
  takeItem m.world, 0, second
  run m, ticks(2)
  check m.world.heroes[0].where == Falling and m.world.heroes[0].items.items[0] == second

# Play

proc testInputs() =
  var setup = playing(Mixed)
  setup.seats[0].isHuman = true
  var m = newMatch(setup)
  m.world.isSandbox = true
  run m, ticks(12)
  check m.world.heroes[0].where == Ground
  let p = m.world.units[0].p
  let way = direction(p, Point())
  m.inputs[0] = Input(walk: Along, way: way, aim: Point(), casts: {Q})
  run m, 1
  let press = m.world.heroes[0].press[Q]
  check press > 0 and m.inputs[0].casts == {} and m.inputs[0].walk == Along
  run m, 40
  check m.world.heroes[0].press[Q] == press and distance(p, m.world.units[0].p) > 1

proc testBest() =
  var w = newWorld(1)
  for h in 0..<MaxHeroes: addHero w, h, Mixed[h], teamOf(h)
  check w.bestOf(0) == Nobody
  w.heroes[0].score = Score(kills: 5)
  w.heroes[1].score = Score(crabs: 1)
  w.heroes[2].score = Score(slams: 1, deaths: 4)
  w.heroes[4].score = Score(kills: 2, deaths: 3)
  w.heroes[5].score = Score(kills: 2, deaths: 1)
  check w.bestOf(0) == 2 and w.bestOf(1) == 5

# The first match

proc testTutorial() =
  var m = newMatch(tutorialSetup(5, "me"))
  run m, 1
  check m.phase == Play and m.tutorial.chapter == Waiting and m.seats[0].isHuman
  check m.world.heroes[0].where == Ground and m.world.heroes[0].hand.len == 0
  check m.world.heroes[4].kind == Khep and near(m.seats[4].skill, 0.1)
  run m, ticks(3)
  check m.tutorial.chapter == Waiting, "it waits for the player"
  m.inputs[0].aim = point(24, 6.5)
  run m, ticks(0.5) + 1
  check m.tutorial.chapter == Asleep and m.world.moon.phase == Drop
  while m.world.moon.phase == Drop: play m
  run m, ticks(1)
  check m.tutorial.chapter == Asleep and near(m.world.units[MoonPlace].v.length, 0)
  # The player walks into it.
  m.inputs[0].walk = To
  m.inputs[0].way = point(24, 6.5)
  for i in 0..<ticks(2):
    if m.tutorial.chapter == Asleep: play m
  check m.tutorial.chapter == Rolling
  m.inputs[0].walk = Stand
  let rolled = m.tick
  while m.world.moon.phase == Play: play m
  check m.world.windows[1] == 2 and m.tick - rolled < ticks(8)
  for h in 1..<MaxSeats: check m.world.heroes[h].where == Sky
  while m.tutorial.chapter == Rolling: play m
  # Day: friends come down, the enemies wait for the crab to change sides.
  check m.tutorial.chapter == Day and not m.world.isSandbox
  check m.world.heroes[1].hand.len == 0, "no cards yet"
  while m.world.units[CrabPlace].team == NoTeam and m.tutorial.chapter == Day:
    for h in 3..5: check m.world.heroes[h].where == Sky
    play m
  check m.world.units[CrabPlace].team == 0
  run m, ticks(2)
  for h in 3..5: check m.world.heroes[h].where != Sky
  while m.tutorial.chapter == Day: play m
  check m.tutorial.chapter == Night
  # Each enemy has one turn at the moon, and none an ultimate.
  while m.tutorial.chapter == Night and m.tick < MostTicks:
    play m
    for h in 3..5:
      if m.tutorial.chapter == Night:
        check m.world.heroes[h].readyAt[R] > m.world.tick
        check m.world.heroes[h].letsMoonBe == (h in m.tutorial.had)
  check m.tutorial.chapter == Off
  for h in 0..<MaxSeats:
    check not m.world.heroes[h].letsMoonBe and m.world.heroes[h].hand.len == 3

proc testTutorialAlone() =
  # A player who never does anything gets through as well.
  var m = newMatch(tutorialSetup(6, "me"))
  while m.tutorial.chapter != Asleep and m.tick < ticks(20): play m
  check m.tick in ticks(8)..ticks(9)
  while m.isOn: play m
  check m.phase == Over and m.tutorial.chapter == Off

proc testFlow*() =
  testSeats()
  testSkills()
  testBotsChoose()
  testPicking()
  testTwoPlayers()
  testTimeUp()
  testDealing()
  testTakingCards()
  testInputs()
  testBest()
  testTutorial()
  testTutorialAlone()
