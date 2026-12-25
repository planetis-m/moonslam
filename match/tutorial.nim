## The first match: the player starts alone beside a sleeping moon and wakes it,
## rolls it into the enemy's core, takes the crab by day, and then plays one
## night against bots that hold back.
##
## The words on the screen belong to `ui`. This only stages the steps: it is
## asked before each tick what the bots may do, and after each to lead on.

import ../core/[points, pools, ticks]
import ../game/[arena, day, defs, moon, state]

const
  MoonStart = Point(x: 24, z: 6.5)
  PlayerStart = Point(x: 18.3, z: 6.2)
  Unasked = ticks(8)          ## then the moon comes without a sign of life
  BreathFor = ticks(0.5)
  AsleepFor = ticks(11.5)
  AgainFor = ticks(1.2)       ## keys are ready this soon until it is awake

  # The moon's least speed once it is awake
  RollsAt: float32 = 4.4
  RollsMore: float32 = 0.9    ## each second

  # The crab, from the first landing on
  TiresAfter = ticks(9)
  FallsAfter = ticks(14)
  AloneFor = ticks(26)        ## from dawn on, at most
  CrabKeepsNow: float32 = 0.35

type
  Chapter* {.pure.} = enum
    Off,                      ## a match like any other
    Waiting,                  ## for the player's first move
    Asleep,                   ## the moon has been called, and waits to be woken
    Rolling,                  ## up to the enemy's core, and until dawn
    Day, Night

  Tutorial* = object
    chapter*: Chapter
    player*: HeroId
    since*: int32             ## when the chapter began
    askedAt: int32            ## when the moon was asked for
    landedAt: int32           ## the first landing of the day
    areOut: bool              ## the enemies may come down
    kicks: array[MaxHeroes, int32] ## of each before the night
    had*: Bits                ## enemies who have had their turn at the moon

func isFoe(t: Tutorial; w: World; h: HeroId): bool =
  w.units[h].team == other(w.units[t.player].team)

proc enter(t: var Tutorial; w: World; chapter: Chapter) =
  t.chapter = chapter
  t.since = w.tick

proc begin*(t: var Tutorial; w: var World; player: HeroId) =
  ## Puts the player on the field, beside the place where the moon will fall.
  t = Tutorial(player: player, askedAt: Never)
  enter t, w, Waiting
  w.isSandbox = true
  w.moon.warned = true
  w.units[MoonPlace].p = MoonStart
  w.moonAt = MoonStart
  w.hasMoonAt = true
  w.heroes[player].where = Ground
  w.heroes[player].aim = MoonStart
  w.units[player].alive = true
  w.units[player].p = PlayerStart
  w.units[player].prev = PlayerStart
  w.units[player].face = direction(PlayerStart, MoonStart)
  for h in 0..<MaxHeroes:
    w.heroes[h].isOpening = false
    if h != player: w.heroes[h].skyUntil = w.tick + ticks(600)

proc holdBack*(t: Tutorial; w: World; h: HeroId; input: var Input) =
  ## What is left of a bot's wishes.
  case t.chapter
  of Off: discard
  of Waiting, Asleep, Rolling: input = Input(aim: w.heroes[h].aim)
  of Day, Night:
    if h in t.had: input.casts = {}

# The moon

func touches(w: World; h: HeroId): bool =
  if w.halley[h].onMoon: w.units[h].h > MoonRadius * 1.9
  else:
    w.units[h].motion.kind == Free and
      within(w.units[h].p, w.units[MoonPlace].p, MoonRadius + w.units[h].r + 0.3)

proc callIt(t: var Tutorial; w: var World; hasActed: bool) =
  if t.askedAt == Never and (hasActed or w.tick - t.since >= Unasked): t.askedAt = w.tick
  if t.askedAt != Never and w.tick - t.askedAt >= BreathFor:
    callMoon w
    enter t, w, Asleep

func wayHome(t: Tutorial; w: World): Point =
  direction(w.units[MoonPlace].p, Cores[other(w.units[t.player].team)])

proc wakeIt(t: var Tutorial; w: var World) =
  ## Once it is touched or hit, it goes toward the enemy's core. Left alone it
  ## ends up there too.
  let h = t.player
  if w.moon.phase == Slam: enter t, w, Rolling # it has gone by itself
  elif w.moon.phase == Play and w.units[MoonPlace].motion.kind == Free:
    let hasLanded = w.moon.since == w.tick
    if hasLanded: w.moon.napUntil = w.tick + AsleepFor
    for slot in Slot:
      let soon = if hasLanded: w.tick else: w.tick + AgainFor
      w.heroes[h].readyAt[slot] = min(w.heroes[h].readyAt[slot], soon)
    if w.touches(h) or w.moon.touchedAt == w.tick or
        (w.units[MoonPlace].v.length > 0.3 and w.tick < w.moon.napUntil):
      let way = t.wayHome(w)
      w.moon.napUntil = w.tick
      if w.units[MoonPlace].v.dot(way) < KickAbility * 0.9:
        w.units[MoonPlace].v = Point()
        discard w.kickMoon(h, way)
      enter t, w, Rolling

proc rollIt(t: Tutorial; w: var World) =
  ## Straight on, faster and faster.
  if w.moon.phase == Play and w.units[MoonPlace].motion.kind == Free:
    let least = RollsAt + RollsMore * seconds(w.tick - t.since)
    w.units[MoonPlace].v = t.wayHome(w) * max(w.units[MoonPlace].v.length, least)

# The day

proc tireCrab(t: var Tutorial; w: var World) =
  ## Easier the longer it takes, and it doesn't turn back.
  let full = w.units[CrabPlace].stats.maxHp
  let team = w.units[t.player].team
  if t.landedAt == Never:
    for h in 0..<MaxHeroes:
      if w.heroes[h].where == Ground: t.landedAt = w.tick
  if w.crab.turns == 0 and t.landedAt != Never:
    let left = float32(t.landedAt + FallsAfter - w.tick) / float32(FallsAfter - TiresAfter)
    let hp = min(w.units[CrabPlace].hp, max(1'f32, full * left))
    w.units[CrabPlace].hp = hp
    w.crab.share = [0, 0]
    w.crab.share[team] = full - hp
  if w.units[CrabPlace].team == team:
    let hp = max(w.units[CrabPlace].hp, full * CrabKeepsNow)
    w.units[CrabPlace].hp = hp
    w.crab.share[team] = hp
    w.crab.share[other(team)] = full - hp

proc holdFoes(t: var Tutorial; w: var World) =
  ## In the sky, until the player has the crab.
  if not t.areOut:
    t.areOut = w.units[CrabPlace].team == w.units[t.player].team or
      w.tick - t.since > AloneFor
    var wait = ticks(0.3)
    for h in 0..<MaxHeroes:
      if t.isFoe(w, h):
        w.heroes[h].isDawn = false
        w.heroes[h].skyUntil = w.tick + (if t.areOut: wait else: ticks(1))
        wait += ticks(0.6)

# The night

proc countTurns(t: var Tutorial; w: var World) =
  ## Each enemy may kick or push the moon once, and then uses no more keys.
  for h in 0..<MaxHeroes:
    if t.isFoe(w, h) and w.heroes[h].score.kicks > t.kicks[h]:
      incl t.had, h
      w.heroes[h].letsMoonBe = true

proc keepUltimates(t: Tutorial; w: var World) =
  for h in 0..<MaxHeroes:
    if t.isFoe(w, h): w.heroes[h].readyAt[R] = w.tick + ticks(40)

proc finish(t: var Tutorial; w: var World) =
  for h in 0..<MaxHeroes: w.heroes[h].letsMoonBe = false
  enter t, w, Off

proc lead*(t: var Tutorial; w: var World; hasActed: bool) =
  ## Call after each tick. `hasActed`: the player's input has arrived.
  case t.chapter
  of Off: discard
  of Waiting: callIt t, w, hasActed
  of Asleep: wakeIt t, w
  of Rolling:
    if w.moon.phase == Slam: w.isSandbox = false
    if w.dawnAt == w.tick:
      for h in 0..<MaxHeroes: t.kicks[h] = w.heroes[h].score.kicks
      t.landedAt = Never
      enter t, w, Day
      keepUltimates t, w
      holdFoes t, w
    else: rollIt t, w
  of Day:
    keepUltimates t, w
    if w.isDay:
      if w.units[CrabPlace].alive: tireCrab t, w
      holdFoes t, w
    else: enter t, w, Night
  of Night:
    keepUltimates t, w
    countTurns t, w
    if w.dawnAt == w.tick: finish t, w
