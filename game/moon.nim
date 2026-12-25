## The moon as a rolling ball: slope, bounces, kicks, who has moved it, and the
## forecast of which core it reaches. Its phases and the harm it does are in
## `day`.

import std/math
import ../core/[points, pools, ticks]
import arena, defs, motion, state

const
  ForecastStep: int32 = 6     ## ticks between two points of the forecast
  ForecastFor = ticks(60)
  KeptFor = ticks(4)          ## how long the moon counts as somebody's
  LookEvery = ticks(0.25)     ## while somebody pushes it
  GripFor = ticks(0.5)
  GlideTick: float32 = 0.9826087 ## exp(-1 / 60 / MoonGlide), of the speed left

type
  Ball* = object
    ## The moon's place and speed, for the real one and for looking ahead.
    p*, v*: Point

  Knock = object
    ## A bounce; `speed` is 0 when nothing was hit.
    speed: float32
    normal: Point

  Stride = object
    ## A step of the forecast, which ends up where single ticks would.
    time, glide, ticks: float32

# Rolling

func slopeAt(awake: int32): float32 = SlopeStart + SlopeGrow * float32(awake) * TickTime

func slope*(w: World; ahead: int32 = 0): float32 =
  ## Under the moon, `ahead` ticks from now; 0 while it naps.
  let awake = w.tick + ahead - max(w.moon.since, w.moon.napUntil)
  result =
    if w.moon.phase != Play or w.moon.isFed or w.over or awake < 0: 0 else: slopeAt(awake)

func slopePull(x, slope: float32): float32 =
  if slope > 0 and abs(x) > SlopeStill: min(SlopeMost, slope + SlopeFar * abs(x))
  else: 0

func sideOf(x: float32): int8 = (if x > 0: 1'i8 else: 0'i8)
  ## The team whose half that is.

func middlePull(ball: Ball; slope: float32): Point =
  if slope > 0 or ball.v.length > 0.2: towardMiddle(ball.p) else: Point()

func roll*(ball: var Ball; time: float32; slope: float32; goal = NoTeam) =
  ## Changes its speed over `time` seconds. With a `goal` it marches there.
  if goal != NoTeam:
    ball.v = lerp(ball.v, towardCore(ball.p, goal) * MoonMarch, 1 - exp(-time * 5))
  else:
    let pull = slopePull(ball.p.x, slope)
    if pull > 0:
      ball.v += towardCore(ball.p, sideOf(ball.p.x)) *
        ((pull / MoonGlide + MoonDrag) * time)
    let middle = ball.middlePull(slope)
    let speed = ball.v.length
    if speed > 0:
      ball.v *= max(0'f32, exp(-time / MoonGlide) - MoonDrag * time / speed)
    ball.v += middle * (MoonLead * time)

func rollFar(ball: var Ball; stride: Stride; slope: float32) =
  let pull = slopePull(ball.p.x, slope)
  let middle = ball.middlePull(slope)
  let speed = ball.v.length
  if speed > 0:
    ball.v *= max(0'f32, stride.glide - MoonDrag * stride.ticks / speed)
  if pull > 0:
    ball.v += towardCore(ball.p, sideOf(ball.p.x)) *
      ((pull / MoonGlide + MoonDrag) * GlideTick * stride.ticks)
  ball.v += middle * (MoonLead * stride.ticks)

func turnBack(ball: var Ball; normal: Point): Knock =
  let into = -ball.v.dot(normal)
  result = Knock(speed: 0, normal: normal)
  if into > 0:
    let keeps: float32 = if into > 1.5: MoonBounce else: 0
    ball.v += normal * (into * (1 + keeps))
    result.speed = into

func bounceOff(ball: var Ball; solid: Solid): Knock =
  let q = nearest(solid, ball.p)
  let reach = solid.r + MoonRadius
  if within(q, ball.p, reach):
    let away = direction(q, ball.p, normalized(-ball.v))
    ball.p = offset(q, away, reach + Touch)
    result = ball.turnBack(away)
  else: result = Knock()

func bounceOffEdge(ball: var Ball; edge: Edge): Knock =
  let d = ball.p.dot(edge.normal) + edge.d - MoonRadius
  if d < 0:
    ball.p -= edge.normal * d
    result = ball.turnBack(edge.normal)
  else: result = Knock()

func bounceAround(w: World; ball: var Ball; tick: int32; withWalls: bool) =
  ## Off everything it touches. `tick` says which walls stand.
  if not isRoomy(ball.p):
    for i in 0..<TallSolids: discard ball.bounceOff(Solids.items[i])
  if withWalls:
    for i in 0..<w.walls.top:
      if w.walls.place[i] == Used and tick >= w.walls.items[i].solidAt and
          tick < w.walls.items[i].until:
        discard ball.bounceOff(asSolid(w.walls.items[i]))
  if not isRoomy(ball.p):
    for i in 0..<8: discard ball.bounceOffEdge(TheArena.edges[i])

# The forecast

func standing(w: World): int32 =
  ## A number that changes with the walls on the field.
  result = 0
  for i in 0..<w.walls.top:
    if w.walls.place[i] == Used: result += int32(w.walls.generation[i]) * 64 + int32(i) + 1

func isEarly(w: World): bool = w.moon.phase in {Up, Drop}

func stillHolds(w: World): bool =
  let since = w.tick - w.moon.ahead.at
  let count = w.moon.ahead.way.len
  result = count > 0 and w.moon.ahead.early == w.isEarly and w.moon.ahead.walls == w.standing
  if result:
    let p = w.units[MoonPlace].p
    if w.isEarly: result = within(w.moon.ahead.way.items[0], p, 0.1)
    elif since >= ForecastStep and since >= w.moon.ahead.waitFor:
      let i = int(since - w.moon.ahead.waitFor + ForecastStep div 2) div int(ForecastStep)
      result = w.units[MoonPlace].motion.kind == Free and
        within(w.moon.ahead.way.items[min(i, count - 1)], p, 0.4)

func rollOn(w: World; ahead: var Forecast; start: Ball; most: int32) =
  ## Rolls the moon on from `start`, once `ahead.waitFor` is over, until it is
  ## `most` ticks from now.
  var ball = start
  ahead.side = NoTeam
  ahead.at = w.tick
  ahead.hitsAt = w.tick
  ahead.early = w.isEarly
  ahead.walls = w.standing
  ahead.way.len = 0
  let early = ahead.early
  var goal = if w.moon.isFed: w.moon.goal else: NoTeam
  let patience = if early: MoonPatience else: w.moon.until - w.tick
  let awakeAt = if early: w.tick else: max(w.moon.since, w.moon.napUntil)
  const mark = float32(ForecastStep) * TickTime
  var t = ahead.waitFor
  while t < most:
    add ahead.way, ball.p
    if goal == NoTeam and t >= patience and abs(ball.p.x) > 0.3: goal = sideOf(ball.p.x)
    let awake = w.tick + t - awakeAt
    let speed = ball.v.length
    if goal == NoTeam and awake >= 0 and abs(ball.p.x) <= SlopeStill and speed < 0.1: return
    let isSlow = speed < 3 and abs(ball.p.x) < 1.5
    let steps = if isSlow: 6 else: max(1, int(ceil(speed * mark * 3)))
    let time = mark / float32(steps)
    let glide = exp(-time / MoonGlide)
    let stride = Stride(time: time, glide: glide,
      ticks: TickTime * (1 - glide) / (1 - GlideTick))
    let slope: float32 = if awake < 0: 0 else: slopeAt(awake)
    for i in 0..<steps:
      let team = sideOf(ball.p.x)
      if within(ball.p, Cores[team], CoreRadius + MoonRadius + 0.05):
        ahead.side = team
        ahead.hitsAt = w.tick + t + int32(float32(i) * time * float32(TickRate))
        return
      if goal != NoTeam or isSlow: ball.roll(time, slope, goal)
      else: ball.rollFar(stride, slope)
      ball.p += ball.v * time
      w.bounceAround(ball, w.tick + t, goal == NoTeam and not early)
    t += ForecastStep

func foresee(w: World; ahead: var Forecast) =
  ## Rolls the moon on, for up to a minute.
  var ball = Ball(p: w.units[MoonPlace].p, v: w.units[MoonPlace].v)
  ahead.waitFor = 0
  if w.isEarly: ball.v = Point()
  elif w.units[MoonPlace].motion.kind != Free:
    let flight = w.units[MoonPlace].motion
    ahead.waitFor = max(flight.until - w.tick, 0)
    ball = Ball(p: flight.goal, v: direction(flight.start, flight.goal) * w.moon.onward)
  rollOn w, ahead, ball, ForecastFor

func scores*(w: World; p, v: Point; time: int32): int8 =
  ## The team whose core it would reach within `time` ticks if it rolled on
  ## from `p` at speed `v` now, or `NoTeam`. As slow as a new forecast.
  var ahead = Forecast()
  rollOn w, ahead, Ball(p: p, v: v), min(time, ForecastFor)
  result = if ahead.hitsAt - w.tick <= time: ahead.side else: NoTeam

proc lookAhead*(w: var World) =
  ## Brings `w.moon.ahead` up to date. `rollMoon` calls it.
  if w.over or (w.moon.phase != Play and not w.isEarly):
    w.moon.ahead.side = NoTeam
    w.moon.ahead.way.len = 0
  elif not w.stillHolds:
    # A copy, since `foresee` reads the world while it writes.
    var ahead = w.moon.ahead
    foresee w, ahead
    w.moon.ahead = ahead

proc lookAnew(w: var World) =
  ## After a touch, which the old forecast may not notice.
  w.moon.ahead.way.len = 0
  lookAhead w
  w.moon.lookedAt = w.tick

proc keepLooking(w: var World) =
  ## `lookAnew` for a push that goes on.
  let since = w.tick - w.moon.lookedAt
  if since == LookEvery: lookAnew w
  elif since > LookEvery:
    lookAhead w
    w.moon.lookedAt = w.tick

func hitsIn*(w: World): int32 =
  ## Ticks until it reaches the core of `w.moon.ahead.side`; before the moon has
  ## landed, ticks from its landing.
  if w.moon.ahead.side == NoTeam: result = 0
  else:
    result = w.moon.ahead.hitsAt - (if w.moon.ahead.early: w.moon.ahead.at else: w.tick)
    if result < 0: result = 0

func wayPoint(ahead: Forecast; time: int32): Point =
  let count = ahead.way.len
  let at = max(0'f32, float32(time - ahead.waitFor) / float32(ForecastStep))
  let i = int(at)
  result =
    if i + 1 >= count: ahead.way.items[count - 1]
    else: lerp(ahead.way.items[i], ahead.way.items[i + 1], at - float32(i))

func moonIn*(w: World; time: int32): Point =
  ## Where it rolls to if nobody touches it. Cheap: it is read off the forecast.
  result = w.units[MoonPlace].p
  if w.moon.phase == Play and w.moon.ahead.way.len > 0:
    let since = w.tick - w.moon.ahead.at
    if w.units[MoonPlace].motion.kind != Free:
      result = wayPoint(w.moon.ahead, since + time)
    else:
      # The forecast may be a little off by now.
      result = result + (wayPoint(w.moon.ahead, since + time) - wayPoint(w.moon.ahead, since))

# Who has moved it

proc credit(w: var World; by: MaybeUnit; dx: float32) =
  ## Books a push of `dx` toward the east; it also undoes the other team's work.
  let team: int8 = if dx > 0: 0 else: 1
  var sum: float32 = 0
  for i in 0..<MaxHeroes:
    if w.units[i].team != team: sum += w.moon.work[i]
  let left: float32 = if sum > abs(dx): 1 - abs(dx) / sum else: 0
  for i in 0..<MaxHeroes:
    if w.units[i].team != team: w.moon.work[i] *= left
  w.moon.rollsTo += dx
  if by.isHero and w.units[by].team == team: w.moon.work[by] += abs(dx)

proc creditSpeed(w: var World; h: HeroId; before: Point) =
  ## Books how much further the change of speed will carry it.
  credit w, h, (w.units[MoonPlace].v.x - before.x) * MoonGlide

proc touch(w: var World; h: HeroId; isStruck = true) =
  ## The moon now belongs to this hero's team.
  let team = w.units[h].team
  w.moon.owner = team
  w.moon.by = h
  w.moon.last[team] = h
  let home = direction(w.units[MoonPlace].p, Cores[team])
  w.moon.isComing = not isStruck or w.units[MoonPlace].v.dot(home) > 0.5
  if isStruck:
    w.moon.touchedAt = w.tick
    inc w.heroes[h].score.kicks

proc checkSave(w: var World; h: HeroId; before, after: Point) =
  ## Tells of a hero who turned the moon away from their core.
  let core = Cores[w.units[h].team]
  let p = w.units[MoonPlace].p
  if w.tick > w.moon.savedAt + ticks(5) and
      within(core, p, CoreRadius + MoonRadius + MoonSave):
    let home = direction(p, core)
    if before.dot(home) > 1 and after.dot(home) < 0.5:
      w.moon.savedAt = w.tick
      add w.events, Event(kind: GoalSaved, unit: h, at: p)

func isKnocked*(w: World; team: int8): bool =
  ## Whether the enemies of `team` have hit it a moment ago.
  w.moon.phase == Play and not w.moon.isFed and w.moon.owner == other(team) and
    w.tick - w.moon.touchedAt <= KeptFor

func isOwnGoal*(w: World; team: int8): bool =
  ## Whether `team` itself has just sent it at its core.
  w.moon.owner == team and not w.moon.isComing and not w.moon.isFed and
    w.tick - w.moon.touchedAt <= KeptFor

# Touching it. These do nothing, and say so, when it can't be moved now. What an
# item adds (`Origin.isCopy`) never moves it: `hitMoon` sees to that, the others
# leave it to the caller.

func kicked(ball: Ball; team: int8; dir: Point; power: float32): Point =
  let into = max(0'f32, 1 - ball.v.dot(dir) / MoonWeight)
  let push = power * into
  let home = direction(ball.p, Cores[team], dir)
  let share = dir.dot(home)
  result = offset(ball.v, dir, push)
  if share > 0:
    let coming = ball.v.dot(home)
    var after: float32 = 0
    if coming > 0: after = max(0'f32, coming - power * share)
    else: after = min(0'f32, coming + push * share)
    result += home * (after - coming - push * share)
  let speed = result.length
  if speed > MoonTop: result *= MoonTop / speed

func kicked*(w: World; team: int8; dir: Point; power: float32): Point =
  ## Its speed after a kick: weaker the faster it already goes that way, and
  ## never helping it toward the kicker's own core.
  kicked(Ball(p: w.units[MoonPlace].p, v: w.units[MoonPlace].v), team, dir, power)

func gloveDir*(w: World; h: HeroId; dir: Point): Point =
  ## `dir`, or where a hero with the moon glove points.
  if Glove in w.heroes[h].has: direction(w.units[MoonPlace].p, w.heroes[h].aim, dir)
  else: dir

proc strikeMoon(w: var World; by: HeroId; dir: Point; power: float32; isTap: bool) =
  let before = w.units[MoonPlace].v
  let team = w.units[by].team
  if isTap: w.moon.last[team] = by
  else:
    touch w, by
    w.moon.looseUntil = w.tick + MoonLooseFor
  let after = w.kicked(team, dir, power)
  w.units[MoonPlace].v = after
  add w.events, Event(kind: MoonHit, unit: by, amount: power,
    at: w.units[MoonPlace].p, dir: after - before)
  creditSpeed w, by, before
  lookAnew w
  if not isTap: checkSave w, by, before, after

proc kickMoon*(w: var World; by: HeroId; dir: Point; power = KickAbility): bool {.discardable.} =
  ## From anywhere.
  result = w.isLooseMoon and not w.over
  if result: strikeMoon w, by, normalized(dir, w.units[by].face), power, false

func sendDir*(w: World; team: int8; start, ahead: Point; isShot: bool): Point =
  ## Which way a blow of `team` from `start` sends it: away from there, a shot's
  ## also on along its way `ahead`, and all of them a little toward the enemy's
  ## core.
  let p = w.units[MoonPlace].p
  result = if within(p, start, MoonAtop): normalized(ahead) else: direction(start, p, ahead)
  if isShot: result = normalized(lerp(result, ahead, MoonFollow), result)
  result = normalized(lerp(result, towardCore(p, other(team)), MoonHelp), result)

func hitDir(w: World; hit: Hit): Point =
  let by = hit.origin.unit
  var ahead = w.units[by].face
  var start = hit.comesFrom
  let isShot = w.shots.has(hit.shot)
  if isShot:
    ahead = w.shots.items[hit.shot.index].dir
    start = w.shots.items[hit.shot.index].p
  elif start == Point(): start = w.units[by].p
  result = w.sendDir(w.units[by].team, start, ahead, isShot)

proc hitMoon*(w: var World; hit: Hit) =
  ## What `combat.hurt` does to the moon. One press kicks it once.
  let by = hit.origin.unit
  if not by.isHero or hit.origin.isCopy or w.over or not w.isLooseMoon: return
  let slot = hit.origin.slot
  var power = hit.push
  var isTap = false
  if power < 0:
    if hit.isDot or hit.secondary or hit.kind in {Item, Arena}: return
    if hit.kind == Basic:
      isTap = true
      power = MoonTap * float32(w.units[by].stats.interval) * TickTime
    else:
      if w.heroes[by].kickedWith[slot] == hit.origin.press and hit.origin.press != 0: return
      w.heroes[by].kickedWith[slot] = hit.origin.press
      power = if slot == R: KickUltimate else: KickAbility
      if w.shots.has(hit.shot):
        power *= 1 + bankBonus(w.shots.items[hit.shot.index])
  if power > 0:
    strikeMoon w, by, w.gloveDir(by, w.hitDir(hit)), power, isTap

proc throwMoon*(w: var World; by: HeroId; dir: Point; far: float32; time: int32;
    peak: float32 = 7; onward: float32 = 5): bool {.discardable.} =
  ## Through the air; it lands rolling at speed `onward`.
  result = w.isLooseMoon and not w.over
  if result:
    let start = w.units[MoonPlace].p
    let way = normalized(dir)
    let goal = w.freeSpot(offset(start, way, far), MoonRadius, NoTeam,
      {TheMoon, LowCover, Hedges})
    touch w, by
    checkSave w, by, w.units[MoonPlace].v, way * (far / (float32(time) * TickTime))
    w.moon.onward = onward
    w.takeOff(MoonPlace, Motion(kind: Leap, passes: true, goal: goal, peak: peak,
      until: w.tick + time))
    credit w, by, goal.x + direction(start, goal, way).x * onward * MoonGlide - w.moon.rollsTo
    lookAnew w

func flipSpot(w: World; by: HeroId): Point =
  ## The mirrored spot, but never close to the enemy's core.
  let core = Cores[other(w.units[by].team)]
  let mirrored = -w.units[MoonPlace].p
  let past: set[Past] = {TheMoon, LowCover, Hedges}
  let wanted =
    if within(core, mirrored, MoonFlipGap):
      offset(core, direction(core, mirrored, -core), MoonFlipGap)
    else: mirrored
  result = wanted
  let way = wanted - core
  var turn: float32 = 0.04
  while turn < 1 and not w.hasRoom(result, MoonRadius - 0.1, NoTeam, past):
    let left = core + rotated(way, turn)
    let right = core + rotated(way, -turn)
    if w.hasRoom(left, MoonRadius - 0.1, NoTeam, past): result = left
    elif w.hasRoom(right, MoonRadius - 0.1, NoTeam, past): result = right
    turn += 0.04
  result = w.freeSpot(result, MoonRadius, NoTeam, past)

proc flipMoon*(w: var World; by: HeroId): bool {.discardable.} =
  ## Drops it through the floor to the mirrored spot. Walls there break.
  result = w.isLooseMoon and not w.over
  if result:
    touch w, by
    w.moon.napUntil = w.tick + MoonNapFor
    let start = w.units[MoonPlace].p
    let spot = w.flipSpot(by)
    for i in 0..<w.walls.top:
      if w.walls.place[i] == Used and touchesWall(w.walls.items[i], spot, MoonRadius):
        w.walls.place[i] = Done
    w.units[MoonPlace].p = spot
    w.units[MoonPlace].v = Point()
    credit w, by, spot.x - w.moon.rollsTo
    lookAnew w
    add w.events, Event(kind: MoonFlipped, unit: by, at: start, dir: spot - start)

# Khep rolls it by walking into it

func walkPush*(w: World; h: HeroId): Point =
  ## The speed he gives it now, or zero.
  result = Point()
  let p = w.units[MoonPlace].p
  if w.heroes[h].kind != Khep or w.heroes[h].letsMoonBe or not w.isLooseMoon or
      not w.onField(h) or w.units[h].motion.kind != Free or w.units[h].h < 0 or
      not within(w.units[h].p, p, MoonRadius + w.units[h].r + 0.35) or
      (w.moon.owner != w.units[h].team and w.tick < w.moon.looseUntil):
    return
  let speed = w.units[h].v.length
  let way = normalized(w.units[h].v, w.units[h].face)
  let toMoon = direction(w.units[h].p, p, way)
  let square = min(1'f32, (way.dot(toMoon) - 0.25) * 3)
  if speed >= 1 and square > 0:
    var dir = normalized(way * 2 - toMoon, toMoon)
    let aimed = w.gloveDir(h, dir)
    if aimed.dot(toMoon) > 0: dir = aimed
    let home = direction(p, Cores[w.units[h].team], dir)
    result = (dir - home * max(0'f32, dir.dot(home))) * (min(speed, MoonWalk) * square)

proc grip(w: var World; h: HeroId) =
  ## A new touch counts as a kick.
  if w.tick >= w.moon.grips[h].at + GripFor:
    w.moon.grips[h].was = w.units[MoonPlace].v
    inc w.heroes[h].score.kicks
  w.moon.grips[h].at = w.tick

proc rollBy(w: var World) =
  var sum = Point()
  var first = Nobody
  var isShared = false
  var pushers = Bits(0)
  for h in 0..<MaxHeroes:
    let push = w.walkPush(h)
    if push != Point():
      if first == Nobody: first = h
      elif w.units[h].team != w.units[first].team: isShared = true
      sum += push
      incl pushers, h
  let whole = sum.length
  if not first.isHero or whole < 0.1: return
  let p = w.units[MoonPlace].p
  let before = w.units[MoonPlace].v
  for h in 0..<MaxHeroes:
    if h in pushers: grip w, h
  if not isShared and
      (w.moon.owner != w.units[first].team or w.tick - w.moon.touchedAt > ticks(1)):
    touch w, first, false
  var go = sum * (min(whole, MoonWalk) / whole)
  # Not into a wall, but along it.
  var wall = firstHit(p, normalized(go), 0.5, MoonRadius)
  for i in 0..<w.walls.top:
    if w.stands(i):
      let one = asSolid(w.walls.items[i]).meets(p, normalized(go), wall.d, MoonRadius)
      if one.hit: wall = one
  if wall.hit: go -= wall.normal * (go.dot(wall.normal) * (1 - wall.d * 2))
  let dir = normalized(go)
  let change = dir * max(go.length, before.dot(dir)) - before
  let share = min(1'f32, MoonWalk * 5 * TickTime / max(1e-6'f32, change.length))
  w.units[MoonPlace].v = offset(before, change, share)
  # The credit goes to whoever wants it that way.
  let side = sideOf(before.x - w.units[MoonPlace].v.x)
  var by: HeroId = first
  for h in countdown(MaxHeroes - 1, 0):
    if h in pushers and w.units[h].team == side: by = h
  creditSpeed w, by, before
  keepLooking w
  for h in 0..<MaxHeroes:
    if h in pushers: checkSave w, h, w.moon.grips[h].was, w.units[MoonPlace].v

# A tick

proc tellBounce(w: var World; knock: Knock; solid: Solid; onSolid: bool; before: Point) =
  if knock.speed > 1.5 and onSolid and solid.kind == Hedge and solid.owner.isHero:
    # It has turned at something that a hero put up.
    let h = solid.owner
    let home = direction(w.units[MoonPlace].p, Cores[w.units[h].team])
    if w.units[MoonPlace].v.dot(home) < 1: touch w, h, false
    creditSpeed w, h, before
    checkSave w, h, before, w.units[MoonPlace].v
  if knock.speed > 3:
    add w.events, Event(kind: MoonThudded, amount: knock.speed, dir: knock.normal,
      at: offset(w.units[MoonPlace].p, knock.normal, -MoonRadius))
  if knock.speed > 4 and onSolid and solid.kind == Gong and abs(solid.a.z) < 0.01:
    add w.events, Event(kind: PostRung, count: int16(sideOf(solid.a.x)), at: solid.a)

proc bounce(w: var World; solid: Solid; before: Point) =
  var ball = Ball(p: w.units[MoonPlace].p, v: w.units[MoonPlace].v)
  let knock = ball.bounceOff(solid)
  w.units[MoonPlace].p = ball.p
  w.units[MoonPlace].v = ball.v
  if knock.speed > 0: tellBounce w, knock, solid, true, before

proc rollMoon*(w: var World): int8 =
  ## Rolls or flies it, with the heroes who push it. Gives the team whose core
  ## it has hit, or `NoTeam`.
  result = NoTeam
  if w.units[MoonPlace].motion.kind != Free:
    let flight = w.units[MoonPlace].motion
    let place = flightAt(flight, w.tick)
    w.units[MoonPlace].p = place.p
    w.units[MoonPlace].h = place.h
    if w.tick >= flight.until:
      w.units[MoonPlace].h = 0
      w.units[MoonPlace].motion = Motion()
      w.units[MoonPlace].v = direction(flight.start, flight.goal) * w.moon.onward
    return
  var ball = Ball(p: w.units[MoonPlace].p, v: w.units[MoonPlace].v)
  roll ball, TickTime, w.slope, if w.moon.isFed: w.moon.goal else: NoTeam
  w.units[MoonPlace].v = ball.v
  if not w.over:
    let team = sideOf(ball.p.x)
    if within(Cores[team], ball.p, CoreRadius + MoonRadius + 0.05): return team
  if w.moon.isFed:
    for i in 0..<w.walls.top:
      if w.walls.place[i] == Used and touchesWall(w.walls.items[i], ball.p, MoonRadius):
        w.walls.place[i] = Done
  elif not w.over: rollBy w
  let before = w.units[MoonPlace].v
  let p = offset(ball.p, before, TickTime)
  w.units[MoonPlace].p = p
  if not isRoomy(p):
    for i in 0..<TallSolids: bounce w, Solids.items[i], before
    for i in 0..<8:
      ball = Ball(p: w.units[MoonPlace].p, v: w.units[MoonPlace].v)
      let knock = ball.bounceOffEdge(TheArena.edges[i])
      w.units[MoonPlace].p = ball.p
      w.units[MoonPlace].v = ball.v
      if knock.speed > 0: tellBounce w, knock, Solid(), false, before
  for i in 0..<w.walls.top:
    if w.stands(i): bounce w, asSolid(w.walls.items[i]), before
  credit w, Nobody, w.units[MoonPlace].p.x + w.units[MoonPlace].v.x * MoonGlide - w.moon.rollsTo
  lookAhead w

func mark*(w: World): Point =
  ## Where the moon will fall: over the crab, or the place it has chosen.
  if w.hasMoonAt: w.moonAt
  elif w.units[CrabPlace].alive: point(w.units[CrabPlace].p.x, 0)
  else: Point()
