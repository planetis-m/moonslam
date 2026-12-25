## What a bot does with its time: the crab, the moon, a friend in trouble, a hunt
## or a rest. Every job on offer gets a number, and the highest wins; the job it
## has already gets a bonus, which fades.

import std/math
import ../core/[chance, points, pools, ticks]
import ../game/[arena, day, defs, moon, motion, state, turn]
import bot, foresee, nav, team

const
  # What jobs are worth
  CrabWorth: float32 = 57
  CrabFreshMore: float32 = 30 ## going to a crab that has just turned, but slowly
  SecondLess: float32 = 8     ## for each friend who is at it already
  CoverWorth: float32 = 47
  GuardWorth: float32 = 62
  KeepWorth: float32 = 40
  LineWorth: float32 = 14
  MoonWorth: float32 = 90
  AlarmWorth: float32 = 26
  WaitWorth: float32 = 58
  RestWorth: float32 = 42
  JoinWorth: float32 = 46
  RoundWorth: float32 = 84
  HuntWorth: float32 = 38
  LeftLess: float32 = 45      ## near a place it has given up
  LeftNear: float32 = 17
  SameMore: float32 = 11
  FreshMore: float32 = 16     ## on top, fading
  FreshFor: float32 = 7       ## seconds
  WhimFor: float32 = 9
  BackAfter: float32 = 4.5    ## seconds until it goes for a turned crab

  HideFor = ticks(3)
  SettledAfter = ticks(1.5)   ## in a new job, before friends count on it

# Where to hide

func hidingPlace(t: TeamView; w: World; me: HeroId): Point =
  ## The best place around to recover, away from known enemies.
  let p = w.units[me].p
  let home = Cores[t.team]
  const rings: array[4, float32] = [0, 7, 11, 16]
  result = home
  var best = -Far
  for ring in 0..3:
    for i in 0..<(if ring == 0: 1 else: 12):
      let q = offset(p, headingDir(float32(i) * Pi / 6), rings[ring])
      if openness(q) >= 1.2 and w.hasRoom(q, w.units[me].r, t.team):
        var score = -rings[ring] * 0.8 - distance(q, home) * 0.25
        if w.units[MoonPlace].alive and within(q, w.units[MoonPlace].p, 9): score -= 12
        for h in 0..<MaxHeroes:
          if t.isNear(w, h, p, 30, ticks(4)):
            let foe = w.guess(t.seen[h])
            let far = distance(q, foe)
            score -= max(0'f32, 17 - far) * 1.2 + max(0'f32, distance(p, foe) - far) * 0.8
            if not w.isClear(foe, q): score += 6
        if score > best:
          best = score
          result = q

func shelter(b: var Bot; t: TeamView; w: World): Point =
  ## The hiding place, thought over now and then, or when it is found.
  if w.tick >= b.nook.until or t.countNear(w, b.nook.at, 6, ticks(1)) > 0:
    b.nook = Spot(at: t.hidingPlace(w, b.me), until: w.tick + HideFor)
  result = b.nook.at

func isBlocked(t: TeamView; w: World; p, friend: Point): bool =
  ## Whether an enemy stands on the way to a friend, or nearer to them.
  result = w.meetsWall(p, friend, t.team, 0.3)
  for h in 0..<MaxHeroes:
    if not result and t.isNear(w, h, p, 24, ticks(3)):
      let foe = w.guess(t.seen[h])
      result = direction(p, friend).dot(direction(p, foe)) > 0.5 or
        distance(friend, foe) < distance(p, foe) * 0.6

func refuge*(b: var Bot; t: TeamView; w: World): Point =
  ## A healthy friend to run to, or else the hiding place.
  let p = w.units[b.me].p
  let last = if w.tick - b.ranAt < ticks(2): b.ranTo else: Nobody
  var best: float32 = 26
  b.ranTo = Nobody
  b.ranAt = w.tick
  for i in 0..<b.friends.len:
    let friend = b.friends.items[i]
    let far = distance(w.units[friend].p, p) - (if friend == last: 10'f32 else: 0'f32)
    if far < best and w.share(friend) >= 0.5 and not t.isBlocked(w, p, w.units[friend].p):
      best = far
      b.ranTo = friend
  result = if b.ranTo != Nobody: w.units[b.ranTo].p else: b.shelter(t, w)

# Offers

func whim(b: Bot; w: World; kind: JobKind; unit: MaybeUnit): float32 =
  ## A passing liking for a job, from -1 to 1.
  let spell = int32((float32(w.tick) / float32(TickRate)) / WhimFor + b.taste * 7)
  var c = Chance(seed: b.seed xor uint32(spell) * 19349663'u32 xor
    uint32(ord(kind) * 97 + unit + 2) * 83492791'u32)
  result = c.roll * 2 - 1

func offer(b: Bot; w: World; best: var Job; kind: JobKind; worth: float32; at: Point;
    unit = Nobody) =
  ## Takes the job if it is worth more than the best so far.
  let isSame = b.job.kind == kind and b.job.unit == unit
  var score = worth + b.whim(w, kind, unit) * (11 - 6 * min(1.6'f32, b.skill)) * 0.6
  if isSame:
    let age = seconds(w.tick - b.job.since)
    score += SameMore + FreshMore * max(0'f32, 1 - age / FreshFor)
  if w.tick < b.leaves.until and kind notin {PlayMoon, Rest} and
      within(at, b.leaves.at, LeftNear):
    score -= LeftLess
  if score > best.score:
    best = Job(kind: kind, unit: unit, at: at, score: score,
      since: if isSame: b.job.since else: w.tick)

func waitingSpot(b: Bot; w: World): Point =
  ## Where to await the moon: short of its mark, off the middle.
  let me = b.me
  let side: float32 = if w.units[me].p.z >= 0: 1 else: -1
  var short: float32 = if w.isMelee(me): 9.5 else: 11.5
  if b.skill > 0.7 and b.taste < 0.6: short += 2
  result = point(w.mark.x - short * ahead(w.units[me].team), (3 + b.taste * 5) * side)

func isRaided(b: Bot; w: World): bool =
  ## Whether somebody attacks the team's crab.
  let age = if b.job.kind == GuardCrab: ticks(5) else: ticks(3)
  result = false
  for h in 0..<MaxHeroes:
    if w.units[h].team == other(w.units[CrabPlace].team) and
        w.wasHurtBy(CrabPlace, h, age):
      return true

func isLedByPlayer(w: World; me: HeroId; p: Point; r: float32): bool =
  result = false
  for h in 0..<MaxHeroes:
    if h != me and w.heroes[h].isHuman and w.units[h].team == w.units[me].team and
        w.onField(h) and within(w.units[h].p, p, r):
      return true

func considerCrab(b: var Bot; t: TeamView; w: World; best: var Job; fear: float32) =
  let team = t.team
  let crab = w.units[CrabPlace].p
  let owner = w.units[CrabPlace].team
  let far = distance(w.units[b.me].p, crab) * 0.4
  if owner == team:
    var worth = KeepWorth
    if b.isRaided(w):
      worth = GuardWorth + (1 - w.share(CrabPlace)) * 20 + w.crabLead(team) * LineWorth
    offer b, w, best, GuardCrab, worth - fear * 60 - far, crab
    return
  let lead = w.crabLead(other(team)) * LineWorth
  let takers = t.countOthers(b.me, TakeCrab)
  if w.tick - w.crab.since < ticks(BackAfter * (0.7 + 0.6 * b.taste)) and
      not w.isLedByPlayer(b.me, crab, 12):
    let nook = b.shelter(t, w)
    offer b, w, best, TakeCrab, CrabWorth + CrabFreshMore, nook
  else:
    offer b, w, best, TakeCrab, CrabWorth - float32(takers) * SecondLess +
      (if owner == NoTeam: 0'f32 else: lead) - fear * 70 - far, crab
  var cover = CoverWorth - float32(t.countOthers(b.me, GuardCrab)) * 24 - fear * 80 - far
  if t.countNear(w, crab, 13, ticks(3)) > 0: cover += 5 + b.bold * 4 + lead
  if takers == 0: cover -= 12
  offer b, w, best, GuardCrab, cover, crab

func considerJoining(b: Bot; t: TeamView; w: World; best: var Job; fear: float32) =
  let me = b.me
  let isNight = w.isMoonTime
  for f in 0..<MaxHeroes:
    if f != me and w.units[f].team == t.team and w.onField(f):
      let p = w.units[f].p
      let isPlayer = w.heroes[f].isHuman
      let holds = if b.job.kind == JoinFriend and b.job.unit == f: ticks(4) else: ticks(1.6)
      let far = distance(w.units[me].p, p)
      let most: float32 = if isPlayer: 34 elif isNight: 26 else: 18
      if w.tick - w.units[f].foughtAt <= holds and far <= most:
        var theirs: float32 = 0
        for h in 0..<MaxHeroes:
          if t.isNear(w, h, p, 13, ticks(2)): theirs += w.strength(h, t.seen[h].life)
        let copes = not isNight and t.jobs[f] != Rest and
          (w.share(f) > 0.55 or within(w.units[me].p, p, 7))
        let ours = w.strength(me, w.units[me].hp) + w.strength(f, w.units[f].hp)
        if theirs > 0 and not copes and ours >= theirs * 0.75:
          offer b, w, best, JoinFriend, JoinWorth + (if isPlayer: 14'f32 else: 0'f32) +
            (if w.share(f) < 0.5: 8'f32 else: 0'f32) + b.bold * 5 - far * 0.75 - fear * 80,
            p, f

func considerHunting(b: Bot; t: TeamView; w: World; best: var Job; fear: float32) =
  let me = b.me
  let p = w.units[me].p
  let isNight = w.isMoonTime
  for foe in 0..<MaxHeroes:
    let isSame = b.job.kind == Hunt and b.job.unit == foe
    let isCalled = t.round.foe == foe and t.round.by != me and w.tick < t.round.until
    let most =
      if isCalled: 26'f32
      elif isSame: 20'f32
      else: w.units[me].stats.range + 9
    if t.isNear(w, foe, p, most, if isSame: ticks(4) else: ticks(1.5)):
      let at = w.guess(t.seen[foe])
      let far = distance(p, at)
      let share = t.seen[foe].share
      var ours = w.strength(me, w.units[me].hp)
      var theirs: float32 = 0
      for h in 0..<MaxHeroes:
        if h != me and w.units[h].team == t.team and w.onField(h) and
            within(w.units[h].p, at, 18):
          ours += w.strength(h, w.units[h].hp)
        if t.isNear(w, h, at, 13, ticks(3)): theirs += w.strength(h, t.seen[h].life)
      let odds = ours / (ours + theirs)
      let least: float32 = if isSame: 0.47 elif isNight: 0.52 else: 0.55
      let worn: float32 = if isSame: 0.5 elif isNight: 0.36 else: 0.28
      if isCalled and odds > 0.45 and w.share(me) > 0.4:
        offer b, w, best, Hunt, RoundWorth - far * 0.7, at, foe
      elif odds > least and share < worn and
          (isNight or not isSame or w.tick - b.job.since < ticks(5)):
        offer b, w, best, Hunt, HuntWorth + (1 - share) * 26 + (odds - 0.5) * 34 +
          b.bold * 6 - far * 0.8 - fear * 80, at, foe

func considerRest(b: var Bot; t: TeamView; w: World; best: var Job) =
  let isNight = w.isMoonTime
  let rests = b.job.kind == Rest
  let own = w.share(b.me)
  let least: float32 = if isNight: 0.3 else: 0.5
  let enough: float32 = if not rests: least elif isNight: 0.7 else: 0.93
  # At night one at a time, and nobody when the core is in danger.
  let isNeeded = isNight and (w.isAlarming(t.team) or
    (not rests and t.countOthers(b.me, Rest) > 0))
  if own < enough and not isNeeded:
    let worth = (if isNight: MoonWorth + 14 else: RestWorth) +
      (if rests: 22 + (0.93 - own) * 30 else: (least - own) * 90)
    let nook = b.shelter(t, w)
    offer b, w, best, Rest, worth, nook

func choose(b: var Bot; t: TeamView; w: World): Job =
  ## The job worth most right now.
  let me = b.me
  let isNight = w.isMoonTime
  let fear = max(0'f32, 0.6 - w.share(me))
  result = Job(kind: AwaitMoon, at: w.units[me].p, score: -Far, since: w.tick)
  if isNight and not w.moon.isFed:
    if w.moon.phase == Play:
      let ball = w.units[MoonPlace].p
      offer b, w, result, PlayMoon, MoonWorth +
        (if w.isAlarming(t.team): AlarmWorth else: 0'f32) +
        clamp(-ball.x * ahead(t.team) - 4, 0, 16) - distance(w.units[me].p, ball) * 0.35, ball
    else: offer b, w, result, AwaitMoon, WaitWorth - fear * 60, b.waitingSpot(w)
  if not isNight and w.units[CrabPlace].alive: considerCrab b, t, w, result, fear
  considerJoining b, t, w, result, fear
  if isNight or not b.isWeak: considerHunting b, t, w, result, fear
  considerRest b, t, w, result

func plan*(b: var Bot; t: var TeamView; w: World) =
  let isAway = b.mood == Flee or b.isLed
  var since = Never
  if isAway:
    if b.fledAt == Never:
      b.fledAt = w.tick
      b.before = b.job
    b.ledTo = b.refuge(t, w)
    b.job = Job(kind: Rest, unit: b.ranTo, at: b.ledTo, score: 99,
      since: if b.job.kind == Rest: b.job.since else: w.tick)
    since = b.fledAt
  else:
    if b.fledAt != Never:
      b.fledAt = Never
      if b.before.kind != NoJob and b.job.kind == Rest:
        b.job = b.before
        b.job.since = w.tick
    b.job = b.choose(t, w)
    if b.job.kind in {Hunt, JoinFriend}: since = b.job.since
  if w.tick - since > SettledAfter: t.jobs[b.me] = b.job.kind

# In the sky

func waitAbove*(b: var Bot; t: var TeamView; w: World; input: var Input) =
  ## Sometimes a bot lands on an enemy.
  let me = b.me
  if w.tick - w.heroes[me].skySince <= 1:
    b.dives = b.roll < 0.35 * b.skill
    b.job = Job()
    b.fledAt = Never
    b.nook = Spot()
    t.jobs[me] = NoJob
  if b.dives and not w.heroes[me].isDawn and not w.heroes[me].isOpening and
      w.heroes[me].skyUntil - w.tick <= ticks(0.3):
    b.dives = false
    let spot = if w.heroes[me].hasLand: w.heroes[me].land else: w.units[me].p
    var prey = Nobody
    var best: float32 = 12
    for h in 0..<MaxHeroes:
      if t.isNear(w, h, spot, best, ticks(0.5)) and t.seen[h].v.length < 4:
        prey = h
        best = distance(spot, w.guess(t.seen[h]))
    if prey != Nobody:
      input.picksLand = true
      input.land = w.landingSpot(t.team, offset(w.guess(t.seen[prey]), t.seen[prey].v, 0.8),
        w.units[me].r)
