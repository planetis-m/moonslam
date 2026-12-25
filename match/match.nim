## A match from hero select to the result: seats, locking, cards at each dawn,
## the best of each team. A `Match` is on the heap, and `=` doesn't copy it; the
## `World` in it is a plain value.
##
## Everybody plays through `inputs`, one a seat: write them before each
## `stepMatch`; `decide` does it for the bots. What is held stays as it is until
## somebody writes it again; keys and a place to land count once.

import ../core/[chance, pools, ticks]
import ../game/[defs, spawn, state, step, turn]
import ../bots/think
import cards, tutorial

const
  MaxSeats* = MaxHeroes       ## a seat's number is its hero's; the first half is west's
  SelectFor* = ticks(20)
  ReadyFor = ticks(3)         ## once everybody has locked
  BotsWait = ticks(6)         ## for the players on their team, until this is left
  RechooseAfter = ticks(0.4)
  FollowAfter = ticks(0.4)    ## the players' last lock
  FollowGap = ticks(0.3)
  FirstCard: float32 = 0.6    ## how often a bot takes the best without a thought
  TutorialSkill: float32 = 0.5
  TutorialHeroes: array[MaxSeats, HeroKind] = [Halley, Thump, Moss, Digby, Khep, Newt]
  BotNames: array[16, string] = ["Gibbous", "Apogee", "Mare", "Lagrange", "Umbra", "Perigee",
    "Regolith", "Zenith", "Syzygy", "Nadir", "Albedo", "Crater", "Halo", "Ecliptic",
    "Selene", "Tycho"]

type
  MatchPhase* {.pure.} = enum
    Select, Play, Over

  SeatSetup* = object
    name*: string             ## a bot without one gets a name
    isHuman*: bool
    hasHero*: bool            ## it has `hero`, and is locked from the start
    hero*: HeroKind

  MatchSetup* = object
    seed*: uint32
    seats*: array[MaxSeats, SeatSetup]
    botSkill*: float32 = 1    ## 0.5 is easy, 1 is normal
    selectFor*: int32 = SelectFor
    isTutorial*: bool

  Seat* = object
    name*: string
    isHuman*: bool
    hasHero*, isLocked*: bool
    hero*: HeroKind
    skill*: float32           ## of a bot
    actAt: int32              ## when a bot locks, and later when it takes a card

  Match* = ref object
    world*: World
    seats*: array[MaxSeats, Seat]
    inputs*: array[MaxSeats, Input]
    bots*: Bots
    phase*: MatchPhase
    tick*: int32              ## since the match was made; the world has its own
    selectUntil*: int32
    tutorial*: Tutorial
    isTutorial: bool
    best*: array[2, MaybeUnit] = [Nobody, Nobody] ## of each team, once it is over
    chance: Chance
    dealtAt: int32            ## the dawn

func teamOf*(seat: int): int8 = (if seat < MaxSeats div 2: 0'i8 else: 1'i8)

# Making a match

func skillFor(setup: MatchSetup; team: int8): float32 =
  ## Bots beside a player get better as those against them get worse.
  let skill = setup.botSkill
  var hasPlayers = false
  var isBeside = false
  for i in 0..<MaxSeats:
    if setup.seats[i].isHuman:
      hasPlayers = true
      if teamOf(i) == team: isBeside = true
  if isBeside: result = min(1'f32, 1.9 - 0.9 * skill)
  elif hasPlayers and skill < 1: result = 0.1 + (skill - 0.5) * 1.8
  else: result = skill

func tutorialSetup*(seed: uint32; name: string): MatchSetup =
  ## The first match of a player.
  result = MatchSetup(seed: seed, botSkill: TutorialSkill, selectFor: 0, isTutorial: true)
  for i in 0..<MaxSeats:
    result.seats[i] = SeatSetup(isHuman: i == 0, hasHero: true, hero: TutorialHeroes[i])
  result.seats[0].name = name

proc newMatch*(setup: MatchSetup): Match =
  result = Match(world: newWorld(setup.seed), chance: Chance(seed: not setup.seed),
    selectUntil: setup.selectFor, isTutorial: setup.isTutorial)
  var names = default(array[len(BotNames), int])
  for i in 0..<len(names): names[i] = i
  for i in 0..<MaxSeats:
    let at = i + result.chance.pick(len(names) - i)
    let name = names[at]
    names[at] = names[i]
    result.seats[i] = Seat(name: setup.seats[i].name, isHuman: setup.seats[i].isHuman,
      hasHero: setup.seats[i].hasHero, isLocked: setup.seats[i].hasHero,
      hero: setup.seats[i].hero, skill: skillFor(setup, teamOf(i)),
      actAt: ticks(1.5) + int32(result.chance.roll * float32(ticks(9))))
    if not setup.seats[i].isHuman and len(setup.seats[i].name) == 0:
      result.seats[i].name = BotNames[name]
  var skills = default(array[MaxSeats, float32])
  for i in 0..<MaxSeats: skills[i] = result.seats[i].skill
  result.bots = newBots(setup.seed, skills)

# Hero select

func has(m: Match; seat: int; hero: HeroKind): bool =
  m.seats[seat].hasHero and m.seats[seat].hero == hero

func isUndecided(m: Match; team = NoTeam): bool =
  ## Whether a player, or one of this team, hasn't locked yet.
  result = false
  for i in 0..<MaxSeats:
    if m.seats[i].isHuman and not m.seats[i].isLocked and
        (team == NoTeam or teamOf(i) == team):
      return true

func canSeeHero*(m: Match; viewer, seat: int): bool =
  ## The enemy's heroes are secret until play begins.
  m.phase != Select or teamOf(viewer) == teamOf(seat)

func canPick*(m: Match; seat: int; hero: HeroKind): bool =
  ## Not what a player on the same team has, or a bot there has locked.
  result = m.phase == Select and not m.seats[seat].isLocked
  for i in 0..<MaxSeats:
    if i != seat and teamOf(i) == teamOf(seat) and m.has(i, hero) and
        (m.seats[i].isLocked or m.seats[i].isHuman):
      result = false

proc pick*(m: var Match; seat: int; hero: HeroKind): bool {.discardable.} =
  ## A player points at a hero. Bots that had it, on either side, choose again.
  result = m.canPick(seat, hero)
  if result:
    for i in 0..<MaxSeats:
      if i != seat and not m.seats[i].isHuman and m.has(i, hero):
        m.seats[i].hasHero = false
        m.seats[i].isLocked = false
        m.seats[i].actAt = max(m.seats[i].actAt, m.tick + RechooseAfter)
    m.seats[seat].hero = hero
    m.seats[seat].hasHero = true

proc lock*(m: var Match; seat: int): bool {.discardable.} =
  ## A player settles on their hero. Once all players of a team have, its bots
  ## follow, one after the other.
  result = m.phase == Select and m.seats[seat].hasHero
  if result:
    m.seats[seat].isLocked = true
    let team = teamOf(seat)
    let isTeamReady = not m.isUndecided(team)
    let areAllReady = not m.isUndecided
    var at = m.tick + FollowAfter
    for i in 0..<MaxSeats:
      if not m.seats[i].isLocked and (areAllReady or (isTeamReady and teamOf(i) == team)):
        m.seats[i].actAt = at
        at += FollowGap

proc chooseFor(m: var Match; seat: int; minds: bool) =
  ## A hero nobody has, and if `minds` of a role that the team lacks.
  var free: set[HeroKind] = {}
  var fresh: set[HeroKind] = {}
  var roles: set[Role] = {}
  for i in 0..<MaxSeats:
    if m.seats[i].hasHero and teamOf(i) == teamOf(seat):
      incl roles, Heroes[m.seats[i].hero].role
  for hero in HeroKind:
    var isFree = true
    for i in 0..<MaxSeats:
      if i != seat and m.has(i, hero): isFree = false
    if isFree:
      incl free, hero
      if Heroes[hero].role notin roles: incl fresh, hero
  if minds and fresh != {}: free = fresh
  var count = 0
  for hero in HeroKind:
    if hero in free: inc count
  # There are more heroes than seats, so some are left.
  var left = m.chance.pick(count)
  for hero in HeroKind:
    if hero in free:
      if left == 0: m.seats[seat].hero = hero
      dec left
  m.seats[seat].hasHero = true

proc dealAll(m: var Match) =
  if not m.world.over:
    for h in 0..<MaxSeats:
      deal m.world, h, m.chance
      m.seats[h].actAt = m.world.tick + ticks(0.5) +
        int32(m.chance.roll * float32(ticks(0.9)))

proc begin(m: var Match) =
  m.phase = Play
  for h in 0..<MaxSeats:
    addHero m.world, h, m.seats[h].hero, teamOf(h)
    m.world.heroes[h].isHuman = m.seats[h].isHuman
    m.inputs[h] = Input()
  if m.isTutorial: begin m.tutorial, m.world, 0
  else: dealAll m

proc stepSelect(m: var Match) =
  for i in 0..<MaxSeats:
    if not m.seats[i].isHuman and not m.seats[i].isLocked and m.tick >= m.seats[i].actAt and
        not (m.selectUntil - m.tick > BotsWait and m.isUndecided(teamOf(i))):
      if not m.seats[i].hasHero: chooseFor m, i, true
      m.seats[i].isLocked = true
  var areReady = true
  for i in 0..<MaxSeats:
    if not m.seats[i].isLocked: areReady = false
  if areReady and m.selectUntil - m.tick > ReadyFor: m.selectUntil = m.tick + ReadyFor
  if m.tick >= m.selectUntil:
    for i in 0..<MaxSeats:
      if not m.seats[i].hasHero: chooseFor m, i, false
    begin m

# Play

func isBetter(a, b: Score): bool =
  if a.slams != b.slams: a.slams > b.slams
  elif a.crabs != b.crabs: a.crabs > b.crabs
  elif a.kills != b.kills: a.kills > b.kills
  else: a.deaths < b.deaths

func bestOf*(w: World; team: int8): MaybeUnit =
  ## `Nobody` when nobody there has done anything.
  result = Nobody
  for h in 0..<MaxHeroes:
    let score = w.heroes[h].score
    if w.units[h].team == team and score.slams + score.crabs + score.kills > 0 and
        (result == Nobody or isBetter(score, w.heroes[result].score)):
      result = h

proc takeCards(m: var Match) =
  ## The bots'. A player's `turn.takeItem` comes from the interface.
  for h in 0..<MaxSeats:
    let count = m.world.heroes[h].hand.len
    if count > 0 and not m.seats[h].isHuman and m.world.tick >= m.seats[h].actAt:
      let i = if m.chance.roll < FirstCard: 0 else: m.chance.pick(count)
      let item = m.world.heroes[h].hand.items[i]
      takeItem m.world, h, item

func isIdle(input: Input): bool =
  input.walk == Stand and input.aim == Point() and not input.attack and input.casts == {}

proc stepPlay(m: var Match) =
  takeCards m
  let hasActed = not isIdle(m.inputs[m.tutorial.player])
  for h in 0..<MaxSeats:
    if not m.seats[h].isHuman: holdBack m.tutorial, m.world, h, m.inputs[h]
    m.world.heroes[h].input = m.inputs[h]
    m.inputs[h].casts = {}
    m.inputs[h].picksLand = false
  step m.world
  lead m.tutorial, m.world, hasActed
  if m.dealtAt != m.world.dawnAt:
    m.dealtAt = m.world.dawnAt
    if m.tutorial.chapter == Off: dealAll m
  if m.world.over and m.phase == Play:
    m.phase = Over
    for team in 0..1: m.best[team] = m.world.bestOf(int8(team))

proc decide*(m: var Match) =
  ## Writes the inputs of the bots. Call it before each `stepMatch`, unless
  ## somebody else plays for them.
  if m.phase != Select: decide m.bots, m.world, m.inputs

proc stepMatch*(m: var Match) =
  ## A tick of whatever the match is in. Hero select ends by itself; after the
  ## end the world goes on for the look of it.
  inc m.tick
  case m.phase
  of Select: stepSelect m
  of Play, Over: stepPlay m
