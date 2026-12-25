## Fights and a whole match that show everything there is: looking changes nothing,
## allocates nothing, no list is too small, and nothing is left over.

import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, moon, rules, spawn, state, step, turn]
import ../../picture/[draw, effects, seen]
import watch

const Turn = 480             ## ticks in which everybody uses everything once

proc press(w: var World; tick: int) =
  ## All four use everything, at each other and at the moon, and walk about.
  for u in Seats:
    let foe = (u + 3) mod 6
    if w.heroes[u].where != Ground: put w, u, point(if u < 3: -3'f32 else: 3'f32, float32(u))
    let at = (tick + int(u) * 31) mod Turn
    if at == 0:
      # Every other turn begins badly hurt, so that soup and parachute wake.
      w.units[u].hp = w.units[u].stats.maxHp * (if tick mod (2 * Turn) < Turn: 0.9'f32
        else: 0.3'f32)
      for slot in Slot: w.heroes[u].readyAt[slot] = 0
      for item in ItemKind: w.heroes[u].itemState.readyAt[item] = 0
    var input = Input(aim: w.units[foe].p, attack: at > 260, walk: To, way: w.units[foe].p)
    if at < 150:
      input.walk = Along
      input.way = headingDir(float32(tick div 90 + int(u)))
      if u mod 3 == 0 and at >= 100: input.aim = w.units[MoonPlace].p
    if at in 20..24 or at in 45..48: input.casts = {Q}
    elif at in 110..114 or at in 150..154: input.casts = {Space}
    elif at in 200..204: input.casts = {R}
    w.heroes[u].input = input
    if (at == 300 or at == 304) and w.units[foe].alive:
      # Pianos fall on whom a blow meets in the air.
      hurt w, Hit(origin: Origin(unit: u, slot: R, press: int32(tick)), target: foe, damage: 5,
        airFor: if at == 300: 60 else: 0)
      settle w

proc fight(heroes: array[4, HeroKind]; hasItems: bool): set[Fx] =
  ## What it shows.
  let f = newFight(heroes)
  if hasItems:
    for u in Seats:
      for item in ItemKind: incl f.w.heroes[u].has, item
    for u in 3..4: excl f.w.heroes[u].has, LeadBoots # so that somebody is thrown up
  var alone = f.w
  let who = $heroes[0] & " and others"
  result = {}
  var memory: int64 = 0
  for tick in 0..<6 * Turn:
    press f.w, tick
    step f.w
    press alone, tick
    step alone
    look f, 2
    for i in 0..<f.views.now.events.len:
      if f.views.now.events.items[i].kind == FxShown:
        incl result, f.views.now.events.items[i].fx
    let missed = f.fx.missed
    check missed == "", who & ", too many " & missed
    if tick == 60: memory = getOccupiedMem()
  check getOccupiedMem() == memory, "the picture allocates, " & who
  check sameMatch(f.w, alone), "looking changes the match, " & who

  for u in Seats: f.w.heroes[u].input = Input(aim: f.w.units[u].p)
  go f, 1500
  check f.w.shots.top == 0 and f.w.waves.top == 0 and f.fx.lasting == 0, "it goes on, " & who
  # What the moon and living heroes always show, a new picture shows too.
  let fresh = watch(f.w)
  go f, 240
  go fresh, 240
  let left = sameFrame(f.fx, fresh.fx)
  check left == "", "left over, " & who & ": " & left

proc testFights() =
  const Rare = {Fx.CoreImpact, CoreVent, MossSave, MossTrample, DigbyPop, KhepBump, KhepBurst, LaikaTow}
  var all: set[Fx] = {}
  for hasItems in [false, true]:
    all = all + fight([Halley, Moss, Khep, Nox], hasItems)
    all = all + fight([Mira, Laika, Newt, Moss], hasItems)
    all = all + fight([Thump, Digby, Mira, Thump], hasItems)
  for fx in Fx:
    check fx in all or fx in Rare, "never shown: " & $fx

# A match of three nights

proc play(w: var World; tick: int) =
  ## Kicks, a throw and holes among them, the same in every run.
  if tick mod 200 == 50:
    discard w.kickMoon(Player, point(1, if tick mod 400 == 50: 1'f32 else: -0.6'f32), 9)
  if tick mod 700 == 300: discard w.throwMoon(Player, point(0.3, 1), 9, ticks(0.8))
  if tick mod 900 == 400: flipMoon w, Rival
  if tick mod 500 == 100: hole w, point(-9, 11), ticks(0.5), ticks(3), Origin(unit: Player)
  if tick mod 500 == 120:
    add w, Zone(kind: CoreLanding, origin: Origin(unit: Rival), p: point(-15, 9), r: LandingRadius,
      armAt: w.tick + 40, until: w.tick + 40)
  if tick == 100: w.units[CrabPlace].team = 0

proc testMatch() =
  let f = watch(newWorld(7))
  for u in [Player, Rival]: enter f.w, u, Thump, point(if u == Player: -20'f32 else: 20'f32, 12)
  f.w.moon.until = f.w.tick + ticks(12)
  var alone = f.w
  var heard: set[EventKind] = {}
  var shows: set[Fx] = {}
  var phases: set[MoonPhase] = {}
  var memory: int64 = 0
  var tick = 0
  var sinceOver = 0
  while sinceOver < 3000: # rockets fly for 40 s
    # A step begins with no events, so that those of `play` come after it.
    step f.w
    play f.w, tick
    step alone
    play alone, tick
    look f
    incl phases, f.w.moon.phase
    for i in 0..<f.views.now.events.len:
      incl heard, f.views.now.events.items[i].kind
      if f.views.now.events.items[i].kind == FxShown: incl shows, f.views.now.events.items[i].fx
    let missed = f.fx.missed
    check missed == "", "too many " & missed
    if tick == 60: memory = getOccupiedMem()
    inc tick
    if f.w.over: inc sinceOver
    check tick < 60000, "the match doesn't end"
  check getOccupiedMem() == memory, "the picture allocates"
  check sameMatch(f.w, alone), "looking changes the match"
  for kind in [MoonSoon, MoonTurned, MoonHit, MoonFlipped, MoonThudded, CoreSlammed, DawnBroke,
      MatchOver]:
    check kind in heard, "hasn't happened: " & $kind
  check {CoreMoonDrop, CoreSlam} <= shows and {Up, Drop, Play, Slam, Back} <= phases
  f.w.zones.top = 0
  goQuietly f, 60
  check f.fx.lasting == 0, "an effect doesn't end"
  check f.fx.frame.strokes.len == 0 and f.fx.frame.held.len == 0, "a stroke stays"

proc testFightsShown*() =
  testFights()
  testMatch()
