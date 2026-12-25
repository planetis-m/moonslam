## Tells the stadium what happens in the match: which blows break the floor,
## what shakes the grass and the gongs, and what the crowd makes of it.
##
## ```nim
## stadium.hear stage, fx, views.now.events      # after each tick
## stadium.update stage, r, fx                   # once a frame, after `fx.draw`
## ```

{.feature: "staticContracts".}

import std/math
import kit/types
import ../core/[points, pools, ticks]
import ../game/[arena, defs, state]
import ../gfx/[crowd, greenery, renderer]
import brushes, buildings, stage

type
  Scar = object
    ## How a blow breaks the floor: `grows` times as wide as it is, but at
    ## least `least`, for `stay` seconds.
    grows, least, stay: float32
    isHot: bool

  Stadium* = object
    tour: Handle              ## the last of Thump's great waves it has told
    wonAt: float32            ## when the last window broke
    isOver: bool
    winner: int8
    watched: Watched
    walkers: seq[Walker]

const MostScar: float32 = 4.2

func scarOf(fx: Fx): Scar =
  ## `stay` is 0 for what leaves the floor whole.
  case fx
  of ThumpLand: result = Scar(grows: 0.55, least: 1.6, stay: 26)
  of NewtSlam: result = Scar(grows: 1.1, least: 1.2, stay: 20)
  of DigbyBurst: result = Scar(grows: 0.7, least: 1.4, stay: 20)
  of ItemPianoCrash: result = Scar(grows: 0.7, least: 1.8, stay: 40)
  of LaikaBoom: result = Scar(grows: 0.62, least: 1.5, stay: 34, isHot: true)
  of KhepBurst: result = Scar(grows: 1, least: 1.3, stay: 26, isHot: true)
  else: result = Scar()

proc show(stage: var Stage; fx: Effects; e: Event) =
  case e.fx
  of CoreVent: blow stage, e.at
  of CoreSlam: moonSlammed stage, offset(e.at, e.dir, CoreRadius + MoonRadius)
  of CoreMoonDrop:
    if fx.seen.moon.phase == Drop: moonFell stage, e.at
    else:
      shock stage, e.at, 1
      scar stage, e.at, 3.4, 60
  else:
    let scar = scarOf(e.fx)
    if scar.stay > 0:
      scar stage, e.at, min(MostScar, max(scar.least, scar.grows * e.r)), scar.stay, scar.isHot

proc hear*(s: var Stadium; stage: var Stage; fx: Effects; events: List[MaxEvents, Event]) =
  for i in 0..<events.len:
    let e = events.items[i]
    case e.kind
    of FxShown: show stage, fx, e
    of ShotBounced: bounce stage, e.at, int(e.count)
    of MoonThudded: thud stage, e.at, e.amount
    of PostRung:
      post stage, int(e.count), fx.seen.units[MoonPlace].p
      react stage.crowd, Post, not fx.isFriend(int8(e.count)), e.at
    of CoreSlammed:
      let team: int8 = if e.at.x > 0: 1 else: 0
      react stage.crowd, if e.unit == Nobody: OwnSlam else: Slam,
        not fx.isFriend(team), e.at
    of HeroKilled:
      react stage.crowd, Kill, fx.isFoe(fx.teamOf(e.other)), e.at,
        float64(e.count), e.count > 2
    of GoalSaved: react stage.crowd, Save, fx.isFriend(fx.teamOf(e.unit)), e.at
    of Squeezed: react stage.crowd, Squeeze, true, e.at
    of RopeTaken: react stage.crowd, Rope, fx.isFriend(int8(e.count)), e.at
    of ShotBanked:
      react stage.crowd, Bank, fx.isFriend(fx.teamOf(e.unit)), e.at,
        float64(e.count)
    of MoonFedUp: react stage.crowd, FedUp, true, e.at
    of MoonSoon: react stage.crowd, Moonsoon, true, Point()
    of DawnBroke: react stage.crowd, Dawn, true, Point()
    of MatchOver:
      s.isOver = true
      s.wonAt = fx.now
      s.winner = int8(e.count)
    else: discard

proc feelWaves(s: var Stadium; stage: var Stage; fx: Effects) =
  ## Each great wave of Thump's drum makes everybody jump.
  for i in 0..<fx.seen.waves.len:
    let wave = fx.seen.waves.items[i]
    if wave.kind == ThumpTour and wave.wait <= 0 and wave.front < 4 and
        wave.handle != s.tour:
      s.tour = wave.handle
      shock stage, wave.p, 1.3
      react stage.crowd, Tour, true, wave.p, float64(wave.speed)

proc look(s: var Stadium; fx: Effects) =
  ## What the crowd sees, and who walks through the grass. Where an unseen hero
  ## is, neither may give away.
  let moon = fx.seen.units[MoonPlace]
  s.watched.now = float64(fx.now)
  s.watched.dt = float64(fx.dt)
  s.watched.night = float64(fx.night)
  s.watched.eclipse = if fx.seen.isEclipsed: 1 else: 0
  s.watched.team = int(fx.seen.team)
  s.watched.moon =
    case fx.seen.moon.phase
    of Up: (if fx.seen.moon.warned: Warned else: Away)
    of Drop: Falling
    of Play, Slam: Playing
    of Back: Returning
  s.watched.moonAt = moon.p.at(moon.h)
  s.watched.moonLeft = float64(fx.seen.moon.left)
  s.watched.moonAge = float64(fx.seen.moon.age)
  s.watched.moonFed = fx.seen.moon.isFed
  shrink s.watched.shots, 0
  for i in 0..<fx.seen.shots.len:
    let shot = fx.seen.shots.items[i]
    add s.watched.shots, InFlight(at: shot.p.at(shot.h), flown: float64(shot.flown),
      banked: shot.bounces > 0)
  shrink s.watched.heroes, 0
  shrink s.walkers, 0
  for u in 0..<MaxHeroes:
    if fx.heroAt(u):
      let hero = fx.seen.units[u]
      add s.watched.heroes, Someone(p: hero.p, team: int(hero.team))
      add s.walkers, Walker(id: u, p: hero.p, v: hero.v, height: float64(hero.h),
        startles: true)
  if fx.seen.units[CrabPlace].alive:
    let crab = fx.seen.units[CrabPlace]
    add s.walkers, Walker(id: CrabPlace, p: crab.p, v: crab.v, height: float64(crab.h),
      reach: 1.5)
  if fx.seen.moon.phase == Play:
    add s.walkers, Walker(id: MoonPlace, p: moon.p, v: moon.v, height: float64(moon.h),
      reach: 2.9)
  s.watched.lastStand = fx.seen.units[coreOf(0)].hp == 1 or fx.seen.units[coreOf(1)].hp == 1
  s.watched.over = if s.isOver: int(s.winner) else: -1
  s.watched.ending = s.isOver
  if s.isOver:
    let age = fx.now - s.wonAt
    s.watched.endAge = float64(age)
    s.watched.endOut = float64(FlightFor)
    s.watched.endAt = flyingCore(1 - s.winner, age)
    s.watched.endSoon = flyingCore(1 - s.winner, age + 0.3)

func boardOf(fx: Effects): Scoreboard =
  ## What the scoreboards say.
  let moon = fx.seen.moon
  let isHomeward = moon.phase == Play and moon.side != NoTeam and not moon.isHidden
  result = Scoreboard(total: seconds(GroundFor + MoonWarnFor + MoonDropFor), left: moon.left,
    isFriendly: isHomeward and fx.isFoe(moon.side),
    isWarned: moon.phase == Up and moon.warned,
    isDropping: moon.phase == Drop, isWatching: fx.seen.team == NoTeam)
  if moon.phase in {Up, Drop}: result.fall = min(moon.lands, result.total)
  if isHomeward: result.homeward = moon.hitsIn
  for team in 0'i8..1'i8:
    let place = if fx.isFriend(team): 0 else: 1
    result.health[place] = fx.seen.units[coreOf(team)].hp / float32(CoreWindows)

proc update*(s: var Stadium; stage: var Stage; r: var Renderer; fx: Effects) =
  ## Moves the stadium on by `fx.dt`.
  feelWaves s, stage, fx
  look s, fx
  update stage, r, fx, s.watched, s.walkers, boardOf(fx)
