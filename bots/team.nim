## What the bots of a team know of the enemy, and who of them does what. All they
## learn comes through `World.sight`.

import ../core/[points, ticks]
import ../game/[combat, day, defs, moon, motion, sight, state]

const
  BrokenAfter = ticks(0.5)    ## out of sight, an enemy has to be noticed again
  GoneAfter = ticks(1.5)      ## then a friend who looks there sees nobody
  GuessFor = ticks(1.2)       ## how far ahead an enemy is thought to walk on
  Watching: float32 = 6

type
  JobKind* {.pure.} = enum
    TakeCrab, GuardCrab, PlayMoon, AwaitMoon, JoinFriend, Hunt, Rest, NoJob

  Sighting* = object
    ## Where an enemy was last seen, and how well.
    isKnown*: bool
    p*, v*: Point
    at*, since*: int32        ## last seen; seen without a break since
    share*, life*: float32    ## of its health; health and shields

  Claim* = object
    ## An agreement about one enemy.
    foe*, by*: MaybeUnit = Nobody
    until*: int32

  TeamView* = object
    team*: int8
    seen*: array[MaxHeroes, Sighting]
    jobs*: array[MaxHeroes, JobKind] = [NoJob, NoJob, NoJob, NoJob, NoJob, NoJob]
    round*: Claim             ## whom to turn on together
    answer*: Claim            ## who answers a player's attack; the others let it be
    hounds*: array[MaxHeroes, int32] ## until when a chaser is answered at once

func ahead*(team: int8): float32 = (if team == 0: 1'f32 else: -1'f32)
  ## The side of the enemy's core.

func isMoonTime*(w: World): bool =
  ## Whether the moon is announced, falling or in play.
  case w.moon.phase
  of Up: w.moon.warned
  of Drop, Play: true
  of Slam, Back: false

func untilMoon*(w: World): int32 =
  ## Until it can be played; very long after a slam.
  case w.moon.phase
  of Play: result = 0
  of Drop: result = w.moon.until - w.tick
  of Up: result = w.moon.until - w.tick + MoonDropFor
  of Slam, Back: result = high(int32)

func guess*(w: World; s: Sighting): Point =
  ## Where a seen enemy is by now.
  let ago = w.tick - s.at
  result = if ago < ticks(0.1): s.p else: offset(s.p, s.v, seconds(min(ago, GuessFor)))

func isNear*(t: TeamView; w: World; h: HeroId; p: Point; r: float32; age: int32): bool =
  ## Whether an enemy was within `r` of `p` in the last `age` ticks.
  t.seen[h].isKnown and w.tick - t.seen[h].at <= age and within(w.guess(t.seen[h]), p, r)

func countNear*(t: TeamView; w: World; p: Point; r: float32; age: int32): int =
  result = 0
  for h in 0..<MaxHeroes:
    if t.isNear(w, h, p, r, age): inc result

func closestTo*(t: TeamView; w: World; p: Point; r: float32; age: int32): MaybeUnit =
  result = Nobody
  var best = Far
  for h in 0..<MaxHeroes:
    if t.isNear(w, h, p, r, age):
      let far = distance(w.guess(t.seen[h]), p)
      if far < best:
        best = far
        result = h

func countOthers*(t: TeamView; me: HeroId; job: JobKind): int =
  ## How many friends do this.
  result = 0
  for h in 0..<MaxHeroes:
    if h != me and t.jobs[h] == job: inc result

func seemsBusy(t: TeamView; w: World; h: HeroId): JobKind =
  ## What a player seems to be doing.
  result = NoJob
  if w.onField(h) or (w.heroes[h].where != Ground and w.heroes[h].hasLand):
    let p = if w.onField(h): w.units[h].p else: w.heroes[h].land
    if w.isMoonTime:
      let ball = if w.units[MoonPlace].alive: w.units[MoonPlace].p else: w.mark
      if within(p, ball, 18): result = PlayMoon
    elif w.units[CrabPlace].alive and within(p, w.units[CrabPlace].p, 10):
      result = if w.units[CrabPlace].team == t.team: GuardCrab else: TakeCrab

func isWatched(t: TeamView; w: World; p: Point): bool =
  ## Whether an enemy at `p` would show.
  result = false
  for h in 0..<MaxHeroes:
    if w.units[h].team == t.team and w.onField(h) and within(w.units[h].p, p, Watching) and
        not w.isDark(p):
      return true

func note(t: var TeamView; w: World; h: HeroId) =
  let isNew = not t.seen[h].isKnown or w.tick - t.seen[h].at > BrokenAfter
  t.seen[h] = Sighting(isKnown: true, p: w.units[h].p, v: w.units[h].v, at: w.tick,
    since: (if isNew: w.tick else: t.seen[h].since),
    share: w.units[h].hp / w.units[h].stats.maxHp, life: w.units[h].hp + w.shieldOf(h))

func look*(t: var TeamView; w: World) =
  ## Brings it up to date. Sight itself changes every `LookEvery` ticks.
  for h in 0..<MaxHeroes:
    if w.units[h].team == t.team:
      if w.heroes[h].isHuman: t.jobs[h] = t.seemsBusy(w, h)
    elif w.heroes[h].where == Sky: t.seen[h].isKnown = false
    elif w.canSee(t.team, h): note t, w, h
    elif w.tick - t.seen[h].at > GoneAfter and t.seen[h].isKnown and
        t.isWatched(w, t.seen[h].p):
      t.seen[h].isKnown = false

func crabLead*(w: World; team: int8): float32 =
  ## How far a team is with the crab, from 0 to 1.
  let owner = w.units[CrabPlace].team
  if owner == team: result = clamp(w.units[CrabPlace].p.x * ahead(team) / HaulReach, 0, 1)
  elif owner == NoTeam:
    result = clamp(w.crab.share[team] / w.units[CrabPlace].stats.maxHp * 2, 0, 1)
  else: result = 0
