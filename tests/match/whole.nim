## Whole matches between bots: they end, repeat themselves, are fair, and nobody
## uses what their team can't know.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[arena, defs, motion, sight, spawn, state]
import ../../bots/[bot, team, think, tools]
import ../../match/[cards, match]
import playing

func matchOf(seed: uint32; skill: float32 = 1): MatchSetup =
  ## Over nine seeds everybody plays with and against many others.
  result = MatchSetup(seed: seed, selectFor: 0, botSkill: skill)
  for i in 0..<MaxSeats:
    let hero = (i * 2 + int(seed) + (if i >= 3: 3 else: 0)) mod 9
    result.seats[i] = SeatSetup(hasHero: true, hero: HeroKind(hero))

func checksum(m: Match): float64 =
  result = float64(m.world.chance.seed) + float64(m.world.presses)
  for u in 0..<MaxUnits:
    let k = float64(u + 1)
    result += k * (float64(m.world.units[u].p.x) + 2 * float64(m.world.units[u].p.z) +
      3 * float64(m.world.units[u].hp) + 5 * float64(m.world.units[u].h))
  for h in 0..<MaxHeroes:
    result += float64(h + 1) * (float64(m.inputs[h].aim.x) + float64(m.inputs[h].way.z) +
      float64(m.bots.bots[h].chance.seed))

proc testSameSeed() =
  var a = newMatch(matchOf(77))
  var b = newMatch(matchOf(77))
  for i in 0..<6000:
    play a
    play b
    check a.checksum == b.checksum
    if i == 3000: b = a       # a copy goes on alike
  var c = newMatch(matchOf(78))
  for i in 0..<6000: play c
  check c.checksum != a.checksum

func isSame(a, b: Input): bool =
  a.walk == b.walk and a.way == b.way and a.aim == b.aim and a.attack == b.attack and
    a.casts == b.casts and a.picksLand == b.picksLand and a.land == b.land

func isHidden(m: Match; h: UnitId): bool =
  ## Whether the other team neither sees this hero nor lately has.
  let team = other(m.world.units[h].team)
  result = m.world.heroes[h].where == Ground and m.world.sight[team][h] != Seen and
    m.world.tick - m.bots.teams[team].seen[h].at > ticks(3)

proc testOnlyWhatTheyKnow() =
  ## Whatever a hidden enemy does, it changes no decision.
  var hidden = 0
  for seed in 1'u32..3:
    var m = newMatch(matchOf(seed))
    for i in 0..<9000:
      if m.phase == Play:
        for h in 0..<MaxHeroes:
          if m.isHidden(h):
            inc hidden
            var bots = m.bots
            var w = m.world
            var inputs = m.inputs
            w.units[h].p = w.freeSpot(w.units[h].p + point(2, 1), w.units[h].r, w.units[h].team)
            w.units[h].v = point(3, -3)
            w.units[h].hp = 1
            w.heroes[h].readyAt = [0'i32, 0'i32, 0'i32, 0'i32]
            decide bots, w, inputs
            var ours = m.bots
            var plain = m.inputs
            decide ours, m.world, plain
            for k in 0..<MaxHeroes:
              if m.world.units[k].team != m.world.units[h].team:
                check isSame(inputs[k], plain[k]), "seed " & $seed & " tick " & $i
      play m
  check hidden > 2000, $hidden

func isWalking(m: Match; h: UnitId): bool =
  m.world.heroes[h].where == Ground and m.world.units[h].motion.kind == Free and
    m.world.heroes[h].casting.slot == Basic and m.inputs[h].walk == Along and
    m.world.units[h].flags * {Stun, Root, Air, Under} == {}

proc testWholeMatches() =
  ## They end; everybody gets their cards, nobody is stuck, nothing is lost for
  ## lack of room, nothing allocates, and each side moves first as often.
  var walked, firsts, played = 0
  var kills: int32 = 0
  var crabs: int32 = 0
  for seed in 1'u32..18:
    let which = "seed " & $seed
    var m = newMatch(matchOf(seed))
    var since = default(array[MaxHeroes, int32])
    var at = default(array[MaxHeroes, Point])
    var missed, memory, dawns = 0
    var dawn: int32 = 0
    while m.isOn:
      play m
      inc played
      if m.world.eastFirst: inc firsts
      if m.tick == TickRate: memory = getOccupiedMem()
      missed += m.world.events.missed + m.world.hits.missed
      if m.world.dawnAt != dawn:
        dawn = m.world.dawnAt
        inc dawns
        for h in 0..<MaxHeroes:
          check m.world.heroes[h].hand.len == (if dawns < ItemSlots: HandSize else: 0), which
      for h in 0..<MaxHeroes:
        let p = m.world.units[h].p
        if m.isWalking(h):
          inc walked
          check insideBy(p) > m.world.units[h].r - 0.05, which
        if not m.isWalking(h) or not within(p, at[h], 0.6):
          since[h] = m.tick
          at[h] = p
        check m.tick - since[h] < ticks(3), "stuck, " & which & " tick " & $m.tick
    check m.phase == Over and m.world.winner in 0'i8..1'i8, "no end, " & which
    check m.world.windows[other(m.world.winner)] == 0, which
    check m.best[m.world.winner] == m.world.bestOf(m.world.winner), which
    check getOccupiedMem() == memory, "it allocates, " & which
    check missed + m.world.missed == 0, "no room, " & which
    kills += m.world.kills[0] + m.world.kills[1]
    for h in 0..<MaxHeroes:
      crabs += m.world.heroes[h].score.crabs
      check m.world.heroes[h].items.len == min(dawns + 1, ItemSlots), which
  check walked > 100000 and kills > 18 and crabs > 18
  let share = float32(firsts) / float32(played)
  check share > 0.49 and share < 0.51, "a side moves first more often"

proc testBetterTeamWins() =
  ## From either side.
  var won = 0
  for seed in 1'u32..12:
    var m = newMatch(matchOf(seed))
    let isWest = seed mod 2 == 0
    for h in 0..<MaxHeroes:
      m.bots.bots[h] = newBot(h, (if (h < 3) == isWest: 1.5'f32 else: 0.3'f32),
        seed * 100 + uint32(h))
    while m.isOn: play m
    if (m.world.winner == 0) == isWest: inc won
  check won >= 10, $won

proc testWhole*() =
  testSameSeed()
  testOnlyWhatTheyKnow()
  testWholeMatches()
  testBetterTeamWins()
