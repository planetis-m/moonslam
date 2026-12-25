## Digby, the mole who dug too far: strikes from below.

import ../../core/[points, pools, ticks]
import ../[arena, combat, defs, moon, motion, passives, sight, spawn, state]

const
  LampTurn: float32 = 12
  LampFade: float32 = 0.2     ## seconds
  DrillRadius: float32 = 0.7
  DrillAirFor = ticks(0.6)
  RidgeFor = ticks(1.2)
  PopFar: float32 = 6.5
  PopFor = ticks(0.9)
  PopPeak: float32 = 5
  PopLeast: float32 = 0.3     ## share of `PopFar`; shorter ones are only a kick
  DigFor = ticks(2.2)
  DigSpeed: float32 = 0.35
  DigDepth: float32 = 2.6
  DigDownFor = ticks(0.25)
  DigRadius: float32 = 2.8
  DigAirFor = ticks(0.6)
  DigHop: float32 = 1.2
  DigHopFor = ticks(0.28)
  BulgeFor = ticks(0.7)       ## from turning upward to bursting out
  LiftFor = ticks(0.3)        ## of it he really rises
  LeadPrey: float32 = 0.35    ## seconds
  LeadSelf: float32 = 0.1
  StopLeast: float32 = 0.3    ## seconds he needs to come to a stop below
  StopSpeed: float32 = 13
  UnderFor = ticks(9)         ## longer than any dig
  OrderFor = ticks(0.3)       ## a key pressed below may still rest as long after it
  TripFor = ticks(1)
  TripHop: float32 = 2
  TripHopFor = ticks(0.3)
  HoleOpensFor = ticks(0.6)
  HoleFor = ticks(5)

proc enterDigby*(w: var World; h: HeroId) =
  let face = w.units[h].face
  w.digby[h].lampYaw = heading(face)
  w.digby[h].lampGoal = w.digby[h].lampYaw
  w.digby[h].lamp = w.keep(Prop(kind: DigbyBeam, owner: h, isShown: true),
    Unit(p: w.units[h].p, face: face, r: 0.4))

proc cancelDigby*(w: var World; h: HeroId; cut: Cut) =
  ## Whoever is on a trip arrives without him.
  finish w.zones, w.digby[h].grab
  if cut != Held:
    finish w.zones, w.digby[h].bulge
    w.digby[h].dig = No
    w.digby[h].outAt = 0

proc lampTicks*(w: var World; i: PropId) =
  ## It swings after the aim. `look[0]` is how bright it is.
  let h = w.props.items[i].owner
  let u = FirstProp + i
  let p = w.units[h].p
  let aim = w.heroes[h].aim
  if not within(p, aim, 0.5): w.digby[h].lampGoal = heading(direction(p, aim))
  let turn = angleDelta(w.digby[h].lampYaw, w.digby[h].lampGoal)
  w.digby[h].lampSpin += (turn * LampTurn - 2 * w.digby[h].lampSpin) * LampTurn * TickTime
  w.digby[h].lampYaw += w.digby[h].lampSpin * TickTime
  let isOn = w.onField(h) and w.units[h].flags * {Under, Invisible} == {}
  let change = (if isOn: TickTime else: -TickTime) / LampFade
  w.digby[h].lampLit = clamp(w.digby[h].lampLit + change, 0, 1)
  w.units[u].p = p
  w.units[u].face = headingDir(w.digby[h].lampYaw)
  w.units[u].look[0] = smooth(w.digby[h].lampLit)

proc countJab*(w: var World; h: HeroId; hit: Hit) =
  ## Attacks in a row on the same hero hurt more.
  let u = hit.target
  if hit.kind == Basic and u.isHero:
    if w.jabBonus(h, u) == 0: w.digby[h].jabs[u] = 0
    inc w.digby[h].jabs[u]
    w.digby[h].jabbedAt[u] = w.tick

func jabHeat(w: World; h: HeroId): float32 =
  ## How much his next attack may add, up to 1.
  result = 0
  for u in 0..<MaxHeroes: result = max(result, w.jabBonus(h, u) / JabMost)

# Q

func canDrill*(w: World; h: HeroId): bool = w.digby[h].dig == No
  ## Not from under the ground.

proc castDrill*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let p = w.units[h].p
  let drill = w.keep(Shot(kind: DigbyBit, origin: origin, p: p,
    dir: direction(p, aim, w.units[h].face), h: 0, r: DrillRadius, speed: BankSpeed,
    damage: w.slotDamage(origin), airFor: DrillAirFor, banks: true, under: true))
  add w, Track(kind: DigbyRidge, origin: origin, half: DrillRadius, life: RidgeFor,
    shot: drill)

proc drillHits*(w: var World; i: ShotId; u: UnitId) =
  ## Under the moon it pops it over the next wall, but never toward his own core.
  let shot = w.shots.items[i]
  if u != MoonPlace or shot.spent or shot.origin.isCopy or not w.isLooseMoon: return
  let h = asHero(shot.origin.unit)
  let p = w.units[MoonPlace].p
  let dir = w.gloveDir(h, shot.dir)
  let home = direction(p, Cores[w.units[h].team], dir)
  let way = dir - home * max(0'f32, dir.dot(home))
  let far = PopFar * way.length
  if way.length < PopLeast: discard w.kickMoon(h, shot.dir)
  elif w.throwMoon(h, way, far, PopFor, PopPeak):
    w.shots.items[i].spent = true
    show w, DigbyPop, p, by = h, dir = normalized(way), r = far, amount = seconds(PopFor)

# R: whom

func grasp(w: World; h: HeroId; dir: Point; origin: Origin): Zone =
  Zone(kind: DigbyGrab, shape: Cone, origin: origin, team: w.units[h].team, p: w.units[h].p,
    dir: dir, r: Heroes[Digby].abilities[R].range, width: Heroes[Digby].abilities[R].half,
    armAt: w.tick + Heroes[Digby].abilities[R].windup, follows: h)

func prey(w: World; h: HeroId; aim: Point): MaybeUnit =
  ## The moon if he points at it, else somebody ahead, somebody near, the moon.
  let p = w.units[h].p
  let team = w.units[h].team
  let dir = direction(p, aim, w.units[h].face)
  let near = w.reached(p, Heroes[Digby].abilities[R].range, team)
  var ball = Nobody
  if MoonPlace in near and w.isLooseMoon: ball = MoonPlace
  if ball != Nobody and within(aim, w.units[ball].p, MoonRadius + 0.9): return ball
  result = ball
  for u in near:
    if w.seemsHero(u) and w.canSee(team, u) and w.isClear(p, w.units[u].p):
      if abs(turnAngle(dir, w.units[u].p - p)) < Heroes[Digby].abilities[R].half: return u
      if result == ball: result = u

func canGrab*(w: World; h: HeroId; aim: Point): bool =
  w.digby[h].dig == No and w.prey(h, aim) != Nobody

# SPACE

proc castDig*(w: var World; h: HeroId) =
  let time = int32(float32(DigFor) * w.units[h].stats.space)
  w.digby[h].dig = Down
  w.digby[h].digSince = w.tick
  w.digby[h].digUntil = w.tick + time
  w.digby[h].outAt = 0
  buff w, h, Buff(kind: DigbyDig, by: h, until: w.tick + UnderFor,
    flags: {Under, Untouchable, Ghost}, speed: DigSpeed)
  openAgain w, h, Space, DigbyRise, time
  show w, DigbyDive, w.units[h].p, by = h, dir = w.units[h].face

proc turnUp(w: var World; h: HeroId; prey: MaybeUnit) =
  ## Starts the way up, under `prey` if there is one. `motion` says from where to
  ## where and until when; `riseV` is the speed he comes with.
  let v = w.units[h].v
  var goal = offset(w.units[h].p, v, LeadSelf)
  if prey != Nobody and prey != MoonPlace:
    goal = offset(w.units[prey].p, w.units[prey].v, LeadPrey)
  goal = w.freeSpot(goal, w.units[h].r, w.units[h].team)
  let outAt = w.tick + BulgeFor
  w.digby[h].dig = Rising
  w.digby[h].riseV = v
  closeAgain w, h, Space
  takeOff w, h, Motion(kind: Carried, passes: true, goal: goal, until: outAt)
  w.digby[h].bulge = w.keep(Zone(kind: DigbyUp, origin: Origin(unit: h, slot: Space), p: goal,
    r: DigRadius, armAt: outAt))
  buff w, h, Buff(kind: DigbyDig, by: h, until: w.tick + UnderFor,
    flags: {Under, Untouchable, Ghost, Hero1})
  w.units[h].act = AgainSpace
  w.units[h].actAt = w.tick
  w.units[h].actFor = BulgeFor + DigHopFor

proc rise*(w: var World; h: HeroId) = turnUp w, h, Nobody

proc burst(w: var World; h: HeroId) =
  ## Out of the ground. A key pressed below then acts in the same tick.
  let origin = Origin(unit: h, slot: Space, press: w.heroes[h].press[Space])
  letGo w, h
  unbuff w, h, DigbyDig
  w.digby[h].dig = No
  w.digby[h].outAt = w.tick
  w.heroes[h].queued.aim = w.heroes[h].input.aim
  let p = w.units[h].p
  show w, DigbyBurst, p, by = h, dir = w.units[h].face, r = DigRadius
  hurtAll w, w.inside(Zone(team: w.units[h].team, p: p, r: DigRadius)), Hit(origin: origin,
    damage: w.slotDamage(origin), comesFrom: p, airFor: DigAirFor)

proc takeOrders(w: var World; h: HeroId) =
  ## Another key brings him up, and acts once he is out.
  let isRising = w.digby[h].dig == Rising
  let outAt = if isRising: w.units[h].motion.until else: w.tick + BulgeFor
  if not isRising: w.heroes[h].queued = KeyPress()
  for slot in [Q, R]:
    if slot in w.heroes[h].input.casts and w.heroes[h].readyAt[slot] <= outAt + OrderFor:
      let aim = w.heroes[h].input.aim
      let prey = if slot == R: w.prey(h, aim) else: Nobody
      if slot == R and prey == Nobody:
        tell w, Event(kind: CastRefused, unit: h, slot: slot, team: w.units[h].team)
      else:
        w.heroes[h].queued = KeyPress(slot: slot, aim: aim, until: outAt + OrderFor)
        if w.digby[h].dig == Down: turnUp w, h, prey
  w.heroes[h].input.casts = w.heroes[h].input.casts * {Space}

proc riseOn(w: var World; h: HeroId) =
  let flight = w.units[h].motion
  let stop = max(StopLeast, distance(flight.start, flight.goal) / StopSpeed)
  let k = min(1'f32, seconds(w.tick - flight.since) / stop)
  let p = offset(lerp(flight.start, flight.goal, smooth(k)), w.digby[h].riseV,
    stop * k * (1 - k) * (1 - k))
  w.units[h].p = putInside(p, w.units[h].r)

proc digOn(w: var World; h: HeroId) =
  ## Below he walks by himself, faster and through everything.
  takeOrders w, h
  if w.digby[h].dig == Down and w.tick >= w.digby[h].digUntil: rise w, h
  var deep = smooth(float32(w.tick - w.digby[h].digSince) / float32(DigDownFor))
  if w.digby[h].dig == Rising:
    riseOn w, h
    let left = float32(w.units[h].motion.until - w.tick) / float32(LiftFor)
    let lift = clamp(1 - left, 0, 1)
    deep = min(deep, 1 - lift * lift)
  w.units[h].h = -DigDepth * deep
  if w.digby[h].dig == Rising and w.tick >= w.units[h].motion.until: burst w, h

proc hopOut(w: var World; h: HeroId) =
  ## The small hop as he comes out. It keeps him from nothing.
  let t = float32(w.tick - w.digby[h].outAt) / float32(DigHopFor)
  if t >= 1 or w.units[h].motion.kind != Free: w.digby[h].outAt = 0
  if w.units[h].motion.kind == Free: w.units[h].h = 4 * DigHop * max(0'f32, t * (1 - t))

proc tickDigby*(w: var World; h: HeroId) =
  ## `look[0]` is how hot his drill hand is.
  if w.digby[h].dig != No: digOn w, h
  elif w.digby[h].outAt > 0: hopOut w, h
  w.units[h].look[0] = w.jabHeat(h)

# R

proc startGrab*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let u = w.prey(h, aim)
  let p = w.units[h].p
  let dir = direction(p, if u != Nobody: w.units[u].p else: aim, w.units[h].face)
  w.digby[h].grabsMoon = u == MoonPlace
  w.digby[h].grab = w.keep(w.grasp(h, dir, origin))
  w.heroes[h].casting.aim = offset(p, dir, 90)

proc goDown(w: var World; h: HeroId; u: UnitId; origin: Origin) =
  let p = w.units[u].p
  let isFar = w.digby[h].goesFar
  show w, DigbyDrill, p, by = h, to = u, dir = w.units[u].face, r = seconds(TripFor),
    amount = (if isFar: 1'f32 else: 0'f32)
  w.units[u].airUntil = min(w.units[u].airUntil, w.tick)
  w.units[u].h = max(0'f32, w.units[u].h)
  buff w, u, Buff(kind: DigbyTrip, by: h, until: w.tick + TripFor + 2,
    flags: if u == h: {Untouchable} else: {Untouchable, Stun})
  takeOff w, u, Motion(kind: Tunnel, landing: DigbyTrip, passes: true,
    goal: if isFar: -p else: p, until: w.tick + TripFor, origin: origin)

proc castGrab*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  ## Down with the first one he can hold, through to the other side. If that is
  ## beside the enemy's core, only down and up again. The moon is kicked.
  let p = w.units[h].p
  let caught = w.inside(w.grasp(h, direction(p, aim, w.units[h].face), origin))
  let blow = Hit(origin: origin, damage: w.slotDamage(origin), comesFrom: p)
  if MoonPlace in caught:
    var kick = blow
    kick.target = MoonPlace
    hurt w, kick
    if w.digby[h].grabsMoon: return
  for u in caught:
    if u != MoonPlace and u != CrabPlace and w.isClear(p, w.units[u].p):
      if w.mayMove(u, origin) and w.stun(u, TripFor, origin):
        w.digby[h].goesFar = canArrive(-p, w.units[h].team)
        goDown w, h, h, origin
        goDown w, h, u, origin
        if w.digby[h].goesFar: hole w, p, HoleOpensFor, HoleFor, origin
        return
      var hit = blow
      hit.target = u
      hurt w, hit

proc tripLands*(w: var World; u: UnitId; origin: Origin) =
  ## Digby or whom he has dragged along comes out.
  let h = origin.unit
  let p = w.units[u].p
  let isFar = w.digby[h].goesFar
  unbuff w, u, DigbyTrip
  if isFar: w.units[u].face = -w.units[u].face
  show w, DigbyOut, p, by = h, to = u, dir = w.units[u].face,
    amount = (if isFar: 1'f32 else: 0'f32)
  leap w, u, w.freeSpot(p, w.units[u].r, w.units[u].team), TripHopFor, TripHop
  if u != h: hurt w, Hit(origin: origin, target: u, damage: w.slotDamage(origin), comesFrom: p)
