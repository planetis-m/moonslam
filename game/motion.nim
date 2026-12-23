## Who stands where, what is in their way, and how they walk and fly.

import std/math
import ../core/[points, pools, ticks]
import arena, defs, state

const
  Touch*: float32 = 0.001     ## the gap left after two things have touched
  MoonBody*: float32 = MoonRadius * 0.92 ## the moon as an obstacle on foot
  WalkFade: float32 = 0.6930406 ## exp(-22 / 60), of the old speed left a tick later
  WalkSlide: float32 = (1'f32 - 0.6930406) / 22

type
  Past* {.pure.} = enum
    ## What doesn't count as an obstacle.
    TheMoon, LowCover, Hedges

# Questions

func onField*(w: World; u: UnitId): bool =
  ## Alive, and not in the sky.
  w.units[u].alive and (u >= MaxHeroes or w.heroes[u].where == Ground)

func isLow*(w: World; u: UnitId): bool =
  ## Low enough for what happens on the floor.
  w.units[u].h < 1.25 or Air in w.units[u].flags

func isLooseMoon*(w: World): bool =
  ## Whether the moon can be moved now.
  w.units[MoonPlace].alive and w.units[MoonPlace].motion.kind == Free and not w.moon.isFed

func canTouch*(w: World; team: int8; u: UnitId): bool =
  ## Whether this team's attacks reach `u` at all.
  result = w.units[u].alive and w.units[u].team != team and
    Untouchable notin w.units[u].flags and w.units[u].motion.kind != Tunnel
  if result:
    case w.units[u].kind
    of HeroUnit: result = w.heroes[u].where == Ground
    of PropUnit: result = w.props.items[u - FirstProp].isSolid
    of LighthouseUnit, CoreUnit: result = false
    of CrabUnit, MoonUnit: discard

func isAffected*(w: World; affects: Affects; team: int8; u: UnitId): bool =
  ## `Allies` are only heroes.
  case affects
  of Enemies: w.canTouch(team, u)
  of Allies: u < MaxHeroes and w.units[u].team == team and w.onField(u)
  of Everyone:
    w.onField(u) and Untouchable notin w.units[u].flags and w.units[u].motion.kind != Tunnel

func lastUnit*(w: World): UnitId = FirstProp + w.props.top - 1
  ## There is nobody after it.

func reached*(w: World; p: Point; r: float32; team: int8; affects = Enemies): Bits =
  ## The units on the field within `r` of `p`, counted from their edge.
  result = Bits(0)
  for u in 0..w.lastUnit:
    if w.units[u].alive and within(p, w.units[u].p, r + w.units[u].r) and
        w.isAffected(affects, team, u):
      result.incl u

func isInside(w: World; zone: Zone; u: UnitId): bool =
  let d = distance(zone.p, w.units[u].p)
  let r: float32 = if u < MaxHeroes: 0.15 else: w.units[u].r * 0.6
  result = d < zone.r + r
  if result:
    case zone.shape
    of Circle: discard
    of Ring: result = d > zone.width - r
    of Cone:
      if d >= 0.6:
        let aside = abs(turnAngle(zone.dir, w.units[u].p - zone.p))
        result = aside < zone.width + arcsin(min(1'f32, r / d))
    of Strip:
      let at = relative(zone.p, zone.dir, w.units[u].p)
      result = at.along > -r and abs(at.side) < zone.width + r

func inside*(w: World; zone: Zone): Bits =
  ## The units it reaches.
  result = Bits(0)
  for u in 0..w.lastUnit:
    if w.units[u].alive and w.isAffected(zone.affects, zone.team, u) and
        (zone.hitsAir or w.isLow(u)) and w.isInside(zone, u):
      result.incl u

func nearest*(w: World; units: Bits; p: Point): UnitId =
  ## `Nobody` when there are none.
  result = Nobody
  var best = Far
  for u in units:
    let d = distance(w.units[u].p, p)
    if d < best:
      best = d
      result = u

func seemsHero*(w: World; u: UnitId): bool =
  ## A hero, or what the enemy takes for one.
  u < MaxHeroes or (u >= FirstProp and w.props.items[u - FirstProp].isDecoy)

func hopsOver*(w: World; u: UnitId): bool =
  ## Whether a wave on the floor passes under `u` right now. Mira's image does
  ## what she does: a prop with `Hop`.
  if u < MaxHeroes:
    Air notin w.units[u].flags and
      (w.heroes[u].hopUntil > w.tick or w.heroes[u].clearUntil > w.tick)
  else: Hop in w.units[u].flags

# Room, with walls that stop `team`, and the moon

func stops*(wall: Wall; team: int8): bool = wall.team == NoTeam or wall.team != team

func stands*(w: World; i: int): bool =
  ## Whether the wall has grown and not gone yet.
  w.walls.place[i] == Used and w.tick >= w.walls.items[i].solidAt

func moonBlocks*(w: World): bool =
  ## Whether units run into the moon.
  w.units[MoonPlace].alive and w.units[MoonPlace].motion.kind == Free and
    w.units[MoonPlace].h < 1

func touchesWall*(wall: Wall; p: Point; r: float32): bool =
  let reach = wall.half + r
  let away = p - nearestOnSegment(wall.a, wall.b, p)
  result = away.dot(away) < reach * reach

func hasRoom*(w: World; p: Point; r: float32; team: int8; past: set[Past] = {}): bool =
  result = hasRoom(p, r, LowCover in past)
  if result and TheMoon notin past and w.moonBlocks:
    result = distance(p, w.units[MoonPlace].p) >= MoonBody + r
  if result and Hedges notin past:
    for i in 0..<w.walls.top:
      if w.stands(i) and w.walls.items[i].stops(team) and touchesWall(w.walls.items[i], p, r):
        return false

func freeSpot*(w: World; p: Point; r: float32; team: int8; past: set[Past] = {}): Point =
  ## The nearest place with room, searched in growing rings.
  let start = putInside(p, r + 0.01)
  if w.hasRoom(start, r, team, past): return start
  let inward = direction(start, Point())
  for half in 1..35:
    let ring = float32(half) * 0.5
    let steps = max(8, int(ring * 5 + 0.5))
    for i in 0..<steps:
      let q = offset(start, rotated(inward, float32(i) / float32(steps) * Pi * 2), ring)
      if w.hasRoom(q, r, team, past): return q
  result = start

func slideLength*(w: World; u: UnitId; p, dir: Point; far: float32; past: set[Past] = {}):
    float32 =
  ## How much of `far` a unit can slide from `p` before something stops it.
  const step: float32 = 0.3
  let slim = w.units[u].r * 0.85
  let team = w.units[u].team
  if not w.hasRoom(p, slim, team, past):
    result = min(far, edgeDistance(p, dir, w.units[u].r))
  else:
    result = 0
    while result + step < far:
      if not w.hasRoom(offset(p, dir, result + step), slim, team, past): return
      result += step
    if w.hasRoom(offset(p, dir, far), slim, team, past): result = far

func moonGlides(w: World; time: int32): Point =
  ## Where the moon will be after a short while, but for slope and bounces.
  let seconds = float32(time) * TickTime
  result = offset(w.units[MoonPlace].p, w.units[MoonPlace].v,
    MoonGlide * (1 - exp(-seconds / MoonGlide)))

func canLand(w: World; u: UnitId; p, moonAt: Point): bool =
  let r = w.units[u].r
  result = w.hasRoom(p, r, w.units[u].team, {TheMoon}) and
    not (w.moonBlocks and within(p, moonAt, MoonBody + r))

func jumpLength*(w: World; u: UnitId; p, dir: Point; far: float32; time: int32 = 0): float32 =
  ## The length nearest to `far` where a unit that flies over things from `p`
  ## can land `time` from now; up to 6 further on.
  const step: float32 = 0.3
  let moonAt = w.moonGlides(time)
  let most = max(0'f32, min(far, edgeDistance(p, dir, w.units[u].r) - 0.01))
  if w.canLand(u, offset(p, dir, most), moonAt): return most
  var s = step
  while s < most or s < 6:
    if most - s > 0 and w.canLand(u, offset(p, dir, most - s), moonAt): return most - s
    if s < 6 and w.canLand(u, offset(p, dir, most + s), moonAt): return most + s
    s += step
  result = 0

func asSolid*(wall: Wall): Solid =
  Solid(kind: Hedge, a: wall.a, b: wall.b, r: wall.half, isLong: true, isTall: true,
    owner: wall.owner)

func wallsMeet(w: World; p, dir: Point; r: float32; team: int8; hit: var RayHit) =
  for i in 0..<w.walls.top:
    if w.stands(i) and w.walls.items[i].stopsShots and w.walls.items[i].stops(team):
      let one = asSolid(w.walls.items[i]).meets(p, dir, hit.d, r)
      if one.hit: hit = one

func isClear*(w: World; a, b: Point; team = NoTeam): bool =
  ## Whether a straight line is free of tall solids, and with a team also of
  ## walls that stop its shots.
  let far = distance(a, b)
  if far < 0.01: return true
  let dir = direction(a, b)
  var hit = firstHit(a, dir, far, 0.1)
  if not hit.hit and team != NoTeam: w.wallsMeet(a, dir, 0.1, team, hit)
  result = not hit.hit

func shotMeets*(w: World; p, dir: Point; far, r: float32; team: int8): RayHit =
  ## The first thing that a shot of `team` bounces off.
  result = firstHit(p, dir, far, r)
  if w.units[MoonPlace].alive and w.units[MoonPlace].h < 1:
    let moonAt = w.units[MoonPlace].p
    let one = Solid(kind: MoonBall, a: moonAt, b: moonAt, r: MoonRadius, isTall: true,
      owner: MoonPlace).meets(p, dir, result.d, r)
    if one.hit: result = one
  w.wallsMeet(p, dir, r, team, result)

# Flights. `leap`, `dash` and `tunnel` are the unit's own; others throw it with
# `combat.throwUp` and `combat.shove`. Lengths are as given: whoever leaps with
# SPACE multiplies by `stats.space`.

func flightAt*(m: Motion; tick: int32): tuple[p: Point; h: float32] =
  var k: float32 = 1
  if tick < m.until: k = max(0'f32, float32(tick - m.since) / float32(m.until - m.since))
  case m.kind
  of Free, Carried: result = (m.start, m.startH)
  of Fall: result = (m.start, m.startH * (1 - k * k * k))
  of Tunnel:
    let sink = max(0'f32, 1 - 4 * k)
    result = (lerp(m.start, m.goal, smoother(k)), m.startH * sink * sink - HoleDepth * sin(Pi * k))
  of Leap, Dash, Knock, Vent:
    let share = if m.eases: 1 - (1 - k) * (1 - k) else: k
    let high = m.startH * (1 - k) + 4 * m.peak * k * (1 - k)
    result = (lerp(m.start, m.goal, share), max(min(0'f32, m.startH), high))

func placeIn*(w: World; u: UnitId; time: int32): Point =
  ## Where the unit will be if it goes on as it does.
  if w.units[u].motion.kind in {MotionKind.Free, Carried}:
    offset(w.units[u].p, w.units[u].v, float32(time) * TickTime)
  else: flightAt(w.units[u].motion, w.tick + time).p

proc takeOff*(w: var World; u: UnitId; motion: Motion) =
  ## Takes off from where the unit is, now; `motion` says the rest.
  w.units[u].v = Point()
  w.units[u].motion = motion
  w.units[u].motion.start = w.units[u].p
  w.units[u].motion.startH = w.units[u].h
  w.units[u].motion.since = w.tick

func peakOverMoon(w: World; u: UnitId; goal, moonAt: Point): float32 =
  ## How high a leap must go to clear the moon.
  result = 0
  let ball = w.units[MoonPlace].p
  if w.moonBlocks and not within(w.units[u].p, ball, MoonRadius):
    let a = w.units[u].p - ball
    let way = (goal - moonAt) - a
    let t = -a.dot(way) / max(1e-6'f32, way.dot(way))
    if t > 0.001 and t < 0.999:
      let gap = length(offset(a, way, t))
      let over = MoonRadius + sqrt(max(0'f32, MoonRadius * MoonRadius - gap * gap)) + 0.2
      let share = clamp((MoonRadius + 0.6 - gap) / 0.6, 0, 1)
      result = (over * share - w.units[u].h * (1 - t)) / (4 * t * (1 - t))

proc leap*(w: var World; u: UnitId; goal: Point; time: int32; peak: float32;
    landing = Landing.Nothing; origin = Origin()) =
  ## Jumps over everything, the moon included. It may take longer than `time`:
  ## `motion.goal` and `motion.until` tell.
  let start = w.units[u].p
  let dir = direction(start, goal, w.units[u].face)
  let far = w.jumpLength(u, start, dir, distance(start, goal), time)
  let there = offset(start, dir, far)
  let most = max(6.8'f32, float32(time) * TickTime * 11.5)
  let high = max(peak, min(w.peakOverMoon(u, there, w.moonGlides(time)), most))
  let least = max(far / 27, (4 * high + max(0'f32, w.units[u].h)) / 49)
  w.units[u].face = dir
  w.takeOff(u, Motion(kind: Leap, landing: landing, passes: true, goal: there, peak: high,
    until: w.tick + max(time, ticks(least)), origin: origin))

proc dash*(w: var World; u: UnitId; dir: Point; far: float32; time: int32; passes = false;
    peak: float32 = 0; past: set[Past] = {}; landing = Landing.Nothing; origin = Origin()):
    float32 {.discardable.} =
  ## Rushes along the ground, and gives how far. Blocked at once, it turns aside.
  let start = w.units[u].p
  let straight = normalized(dir, w.units[u].face)
  var way = straight
  result =
    if passes: w.jumpLength(u, start, way, far, time)
    else: w.slideLength(u, start, way, far, past)
  var i = 1
  while result < 2 and i < 7:
    for side in 0..1:
      let turn = float32(i) * (if side == 0: 0.4'f32 else: -0.4'f32)
      let aside = rotated(straight, turn)
      let free =
        if passes: w.jumpLength(u, start, aside, far, time)
        else: w.slideLength(u, start, aside, far, past)
      if free > far / 2 and free > result:
        result = free
        way = aside
    inc i
  w.units[u].face = way
  w.takeOff(u, Motion(kind: Dash, landing: landing, passes: passes, eases: true,
    goal: offset(start, way, result), peak: peak, until: w.tick + time, origin: origin))

proc tunnel*(w: var World; u: UnitId; time: int32; landing: Landing; origin = Origin()) =
  ## Goes through the floor to the mirrored spot.
  let high = max(0'f32, w.units[u].h)
  w.units[u].h = high
  w.takeOff(u, Motion(kind: Tunnel, landing: landing, passes: true, goal: -w.units[u].p,
    until: w.tick + time, origin: origin))

proc teleport*(w: var World; u: UnitId; goal: Point) =
  let spot = w.freeSpot(goal, w.units[u].r, w.units[u].team)
  w.units[u].p = spot
  w.units[u].prev = spot
  w.units[u].v = Point()
  w.units[u].h = 0
  w.units[u].prevH = 0
  w.units[u].motion = Motion()
  w.events.add Event(kind: Teleported, unit: int8(u), at: spot)

proc carry*(w: var World; u: UnitId) =
  ## From now on the caller moves the unit, until `letGo`.
  w.takeOff(u, Motion(kind: Carried, passes: true, goal: w.units[u].p, until: high(int32)))

proc letGo*(w: var World; u: UnitId) =
  ## Nothing when somebody else has thrown it meanwhile.
  if w.units[u].motion.kind == Carried:
    let spot = w.freeSpot(w.units[u].p, w.units[u].r, w.units[u].team)
    w.units[u].motion = Motion()
    w.units[u].p = spot
    w.units[u].v = Point()
    w.units[u].h = 0

proc shift*(w: var World; u: UnitId; by: Point) =
  ## Moves a unit and the whole of its flight sideways.
  let r = w.units[u].r
  w.units[u].p = putInside(w.units[u].p + by, r)
  if w.units[u].motion.kind != Free:
    w.units[u].motion.start = w.units[u].motion.start + by
    w.units[u].motion.goal = putInside(w.units[u].motion.goal + by, r)

# A tick

proc pushOut*(w: var World; u: UnitId) =
  ## Out of everything that `u` overlaps.
  let r = w.units[u].r
  let team = w.units[u].team
  let face = normalized(w.units[u].face)
  let isHigh = w.units[u].h > 0.4
  var p = w.units[u].p
  if Ghost notin w.units[u].flags:
    for pass in 0..2:
      var hasMoved = false
      let some = near(p, r)
      for n in some.first..some.last:
        let i = nearSolid(n)
        if isHigh and i >= TallSolids: break
        let q = nearest(Solids.items[i], p)
        let reach = Solids.items[i].r + r
        let away = p - q
        if away.dot(away) < reach * reach:
          p = offset(q, normalized(away, face), reach + Touch)
          hasMoved = true
      if w.moonBlocks and u != MoonPlace:
        let q = w.units[MoonPlace].p
        if distance(p, q) < MoonBody + r:
          p = offset(q, direction(q, p, face), MoonBody + r + Touch)
          hasMoved = true
      for i in 0..<w.walls.top:
        if w.stands(i) and w.walls.items[i].stops(team) and
            touchesWall(w.walls.items[i], p, r):
          let q = nearestOnSegment(w.walls.items[i].a, w.walls.items[i].b, p)
          p = offset(q, direction(q, p, w.walls.items[i].normal),
            w.walls.items[i].half + r + Touch)
          hasMoved = true
      if not hasMoved: break
  w.units[u].p = putInside(p, r)

proc fly*(w: var World; u: UnitId): bool =
  ## True when the flight has just ended; `turn` then asks `rules.lands`.
  result = false
  if w.units[u].motion.kind notin {MotionKind.Free, Carried}:
    let place = flightAt(w.units[u].motion, w.tick)
    if w.units[u].motion.kind in {Leap, Dash}:
      w.units[u].face = direction(w.units[u].motion.start, w.units[u].motion.goal,
        w.units[u].face)
    w.units[u].p = place.p
    w.units[u].h = place.h
    if w.tick >= w.units[u].motion.until:
      w.units[u].motion = Motion()
      w.units[u].h = 0
      w.pushOut u
      result = true

proc walk*(w: var World; u: UnitId; way: Point; speed: float32) =
  ## Steps along `way` and slides along what is there. Zero stands still.
  let walks = speed > 0 and way != Point()
  let wanted = if walks: way * speed else: Point()
  let rest = w.units[u].v - wanted
  w.units[u].v = wanted + rest * WalkFade
  w.units[u].p += wanted * TickTime
  w.units[u].p += rest * WalkSlide
  if walks: w.units[u].face = way
  elif length(w.units[u].v) < 0.02: w.units[u].v = Point()
  w.pushOut u

func canWalk*(w: World; h: UnitId): bool =
  w.units[h].flags * {Stun, Air, Root} == {} and not w.over

func walkSpeed*(w: World; h: UnitId): float32 =
  ## A hero's speed on foot now, slower while they cast or strike.
  result = w.units[h].stats.speed
  if w.heroes[h].casting.slot != Basic:
    if w.heroes[h].casting.fired: result *= 0.35
    else: result *= Heroes[w.heroes[h].kind].abilities[w.heroes[h].casting.slot].walk
  elif w.heroes[h].strike.until > 0 or w.tick < w.heroes[h].readyAt[Slot.Basic] -
      int32(float32(w.units[h].stats.interval) * (1 - SwingShare)):
    result *= SwingWalk

# Shots

func bankBonus*(shot: Shot): float32 =
  ## What its bounces add to a bank shot, as a share.
  if shot.banks: min(shot.bankMost, shot.ahead + float32(shot.bounces) * BankPerBounce) else: 0
