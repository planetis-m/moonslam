## A hero's turn in a tick: the sky, keys, casts, attacks and feet.

import std/math
import ../core/[points, pools, ticks]
import arena, combat, defs, items, moon, motion, passives, rules, sight, spawn, state

const
  CastActs: array[Slot, Act] = [Attack, CastQ, CastSpace, CastR]
  AgainActs: array[Slot, Act] = [Attack, AgainQ, AgainSpace, AgainR]
  AgainAfter = ticks(0.15)    ## a key can't act again sooner
  AgainActFor = ticks(0.4)    ## the move for it
  CastActLeast = ticks(0.35)  ## the move for a cast
  SoonReady = ticks(0.35)     ## before a key is ready; then a press waits in the queue
  QueuedFor = ticks(0.4)      ## a press waits there at most
  HeldFor = ticks(1.2)        ## a press waits for a stun or a flight to end, at most
  SwingAfter = ticks(0.12)    ## of a strike, once it has struck
  FeetFar: float32 = 9        ## where SPACE aims that follows the feet
  FallFrom: float32 = 70      ## height
  SkyEvery: int32 = 15        ## ticks between looks for a place to land
  LandNear: float32 = 6.5     ## to the moon
  LandApart: float32 = 3      ## from friends
  LandThrow: float32 = 1.6    ## meters that a landing throws enemies
  LandActFor = ticks(0.5)
  BackfirePart: float32 = 0.6 ## strength of the copy that flies backward
  BackfireLeast: float32 = 5  ## how near its aim can be

# Joining

proc pressOf(w: var World): int32 =
  inc w.presses
  result = w.presses

proc addHero*(w: var World; h: HeroId; kind: HeroKind; team: int8) =
  ## Waits in the sky. `h` is also the seat.
  let p = Cores[team]
  w.units[h] = Unit(kind: HeroUnit, team: team, p: p, prev: p,
    face: point(if team == 0: 1'f32 else: -1'f32, 0))
  w.heroes[h] = Hero(kind: kind, where: Sky, skySince: w.tick,
    skyUntil: max(w.downAt, w.tick + SoonFor), isOpening: true)
  restat w, h
  w.units[h].hp = w.units[h].stats.maxHp
  enters w, h

proc takeItem*(w: var World; h: HeroId; item: ItemKind) =
  ## One of `hand`, which is then empty.
  var isThere = false
  for i in 0..<w.heroes[h].hand.len:
    if w.heroes[h].hand.items[i] == item: isThere = true
  if isThere and not w.over and w.heroes[h].items.len < ItemSlots:
    w.heroes[h].hand.len = 0
    add w.heroes[h].items, item
    incl w.heroes[h].has, item
    w.heroes[h].itemState.readyAt[item] = w.tick
    restat w, h
    tell w, Event(kind: CardTaken, unit: h, count: int16(ord(item)))

# Keys

func atRange(w: World; h: HeroId; slot: Slot; aim: Point): Point =
  ## Circles stop at their range.
  let kind = w.heroes[h].kind
  result = aim
  if Heroes[kind].abilities[slot].aiming == Circle:
    var far = Heroes[kind].abilities[slot].range
    if slot == Space: far *= w.units[h].stats.space
    let p = w.units[h].p
    if not within(p, aim, far): result = offset(p, direction(p, aim, w.units[h].face), far)
    result = putInside(result, 0)

func castAim*(w: World; h: HeroId; slot: Slot): Point =
  ## Where a cast goes: circles stop at their range, and SPACE in a line
  ## follows the feet.
  if slot == Space and Heroes[w.heroes[h].kind].abilities[Space].aiming == Line and
      w.heroes[h].input.walk == Along:
    offset(w.units[h].p, normalized(w.heroes[h].input.way, w.units[h].face), FeetFar)
  else: w.atRange(h, slot, w.heroes[h].input.aim)

func isCarried(w: World; h: HeroId): bool =
  ## Whether a flight keeps the hero from acting.
  let kind = w.units[h].motion.kind
  result = kind != Free and not (kind == Carried and w.heroes[h].canActCarried)

func canCast(w: World; h: HeroId; slot: Slot): bool =
  not w.over and w.heroes[h].where == Ground and w.tick >= w.heroes[h].readyAt[slot] and
    w.units[h].flags * {Stun, Air} == {} and
    not (slot == Space and Root in w.units[h].flags) and not w.isCarried(h) and
    w.heroes[h].casting.slot == Basic

func canHop(w: World; h: HeroId): bool =
  w.heroes[h].where == Ground and w.tick >= w.heroes[h].hopAgainAt and
    w.units[h].motion.kind == Free and w.units[h].flags * {Stun, Air, Under} == {}

func waveComes*(w: World; h: HeroId): bool =
  ## Whether a wave will reach the hero within a hop.
  let p = w.units[h].p
  for i in 0..<w.waves.top:
    if w.waves.place[i] in {New, Used} and h notin w.waves.items[i].hits and
        w.canTouch(w.waves.items[i].team, h):
      let far = distance(w.waves.items[i].p, p)
      let speed = w.waves.items[i].speed * TickTime
      var gap = far - w.waves.items[i].front
      if w.tick < w.waves.items[i].startAt:
        gap += float32(w.waves.items[i].startAt - w.tick) * speed
      if gap > -0.3 and gap < speed * float32(HopEarly) + w.waves.items[i].thick / 2 and
          far < w.waves.items[i].reach + 1 and
          (w.waves.items[i].half >= Pi or
          abs(turnAngle(w.waves.items[i].dir, p - w.waves.items[i].p)) <
            w.waves.items[i].half + 0.12):
        return true
  result = false

proc hop(w: var World; h: HeroId): bool =
  ## A small jump over waves. SPACE hops when it can't do anything else.
  result = w.canHop(h)
  if result:
    w.heroes[h].hopUntil = w.tick + HopFor
    w.heroes[h].hopAgainAt = w.tick + HopAgainAfter
    incl w.units[h].flags, Hop
    tell w, Event(kind: Hopped, unit: h, at: w.units[h].p)

func mustWait(w: World; h: HeroId; slot: Slot): bool =
  ## Whether something passing keeps the key from acting, so holding it helps.
  if w.heroes[h].where == Falling or w.units[h].flags * {Stun, Air} != {}: result = true
  elif w.heroes[h].again[slot].again != Nothing: result = false
  elif w.isCarried(h): result = true
  elif slot == Space and Root in w.units[h].flags:
    result = w.heroes[h].readyAt[Space] - w.tick < SoonReady and not w.waveComes(h)
  else: result = false

func isSoonReady(w: World; h: HeroId; slot: Slot): bool =
  w.heroes[h].again[slot].again != Nothing or
    (w.heroes[h].readyAt[slot] < max(w.tick + HeldFor, w.units[h].airUntil) and
    w.canUse(h, slot, w.heroes[h].input.aim))

proc holdKeys(w: var World; h: HeroId) =
  ## Keeps a player's early key press until it can act.
  let held = w.heroes[h].held.slot
  if held != Basic:
    if w.mustWait(h, held):
      w.heroes[h].held.until = max(w.heroes[h].held.until, w.tick + 2)
    if w.tick >= w.heroes[h].held.until: w.heroes[h].held = KeyPress()
  for slot in Q..R:
    if slot in w.heroes[h].input.casts:
      w.heroes[h].held = KeyPress()
      if w.mustWait(h, slot):
        excl w.heroes[h].input.casts, slot
        if w.isSoonReady(h, slot):
          w.heroes[h].held = KeyPress(slot: slot, until: w.tick + HeldFor)

# Casting

proc castCopy*(w: var World; h: HeroId; slot: Slot; aim: Point; strength: float32 = 1) =
  ## The ability once more, for free: the backfire.
  let origin = Origin(unit: h, slot: slot, press: w.heroes[h].press[slot], strength: strength,
    isCopy: true)
  uses w, h, slot, aim, origin

proc stepCast(w: var World; h: HeroId) =
  let slot = w.heroes[h].casting.slot
  if slot == Basic: return
  if not w.heroes[h].casting.fired and w.tick >= w.heroes[h].casting.fireAt:
    w.heroes[h].casting.fired = true
    let aim = w.heroes[h].casting.aim
    let origin = w.heroes[h].casting.origin
    uses w, h, slot, aim, origin
    if slot == Q and Backfire in w.heroes[h].has:
      let p = w.units[h].p
      let back = direction(aim, p, -w.units[h].face)
      show w, ItemBackfire, p, by = h, dir = back
      castCopy w, h, Q, offset(p, back, max(BackfireLeast, distance(p, aim))), BackfirePart
    itemsOnCast w, h, slot
  if w.heroes[h].casting.fired and w.tick >= w.heroes[h].casting.until:
    w.heroes[h].casting = Casting()

proc useAgain(w: var World; h: HeroId; slot: Slot; aim: Point) =
  let again = w.heroes[h].again[slot]
  if w.tick - again.since >= AgainAfter and Stun notin w.units[h].flags:
    closeAgain w, h, slot
    w.units[h].act = AgainActs[slot]
    w.units[h].actAt = w.tick
    w.units[h].actFor = AgainActFor
    tell w, Event(kind: HasCast, unit: h, slot: slot, marks: {Repeated}, at: aim)
    usesAgain w, h, again.again, aim

proc startCast(w: var World; h: HeroId; slot: Slot; aim: Point) =
  let kind = w.heroes[h].kind
  let windup = Heroes[kind].abilities[slot].windup
  let whole = windup + Heroes[kind].abilities[slot].recover
  let origin = Origin(unit: h, slot: slot, press: w.pressOf)
  w.heroes[h].strike = Strike()
  cool w, h, slot, Heroes[kind].abilities[slot].cooldown
  w.heroes[h].press[slot] = origin.press
  w.heroes[h].casting = Casting(slot: slot, aim: aim, since: w.tick, fireAt: w.tick + windup,
    until: w.tick + whole, origin: origin)
  w.units[h].face = direction(w.units[h].p, aim, w.units[h].face)
  w.units[h].revealUntil = max(w.units[h].revealUntil, w.tick + windup + RevealFor)
  w.units[h].act = CastActs[slot]
  w.units[h].actAt = w.tick
  w.units[h].actFor = max(CastActLeast, whole)
  tell w, Event(kind: HasCast, unit: h, slot: slot, at: aim,
    amount: float32(windup) * TickTime)
  windsUp w, h, slot, aim, origin
  if windup == 0: stepCast w, h

proc pressKey(w: var World; h: HeroId; slot: Slot; aim: Point) =
  ## The key acts again, casts, hops, or waits in the queue for a moment.
  if w.over or w.heroes[h].where != Ground: return
  if w.heroes[h].again[slot].again != Nothing:
    useAgain w, h, slot, aim
    return
  if slot == Space and w.waveComes(h) and w.hop(h): return
  if not w.canCast(h, slot):
    let wait = w.heroes[h].readyAt[slot] - w.tick
    if slot == Space and wait >= SoonReady: discard w.hop(h)
    elif wait < SoonReady:
      w.heroes[h].queued = KeyPress(slot: slot, aim: aim, until: w.tick + QueuedFor)
    return
  if slot == Space: w.heroes[h].clearUntil = w.tick + ClearFor
  if w.canUse(h, slot, aim): startCast w, h, slot, aim
  else: tell w, Event(kind: CastRefused, unit: h, slot: slot, team: w.units[h].team)

proc stepKeys(w: var World; h: HeroId) =
  let isStuck = w.units[h].flags * {Stun, Air} != {}
  if not isStuck:
    for slot in Q..R:
      if slot in w.heroes[h].input.casts: pressKey w, h, slot, w.castAim(h, slot)
  let held = w.heroes[h].held.slot
  if held != Basic and not w.mustWait(h, held) and
      (w.heroes[h].again[held].again != Nothing or w.canCast(h, held)):
    w.heroes[h].held = KeyPress()
    pressKey w, h, held, w.castAim(h, held)
  let queued = w.heroes[h].queued
  if queued.slot != Basic:
    if w.tick > queued.until: w.heroes[h].queued = KeyPress()
    elif not isStuck and w.canCast(h, queued.slot):
      w.heroes[h].queued = KeyPress()
      pressKey w, h, queued.slot, w.atRange(h, queued.slot, queued.aim)

# Basic attacks

func target*(w: World; h: HeroId): MaybeUnit =
  ## What a basic attack goes for: near the aim, or else the nearest hero.
  let p = w.units[h].p
  let team = w.units[h].team
  let isMelee = Heroes[w.heroes[h].kind].attack.isMelee
  let reach = w.units[h].stats.range + w.units[h].r
  let aim = w.heroes[h].aim
  let aimFar = distance(p, aim)
  let aimDir = direction(p, aim, w.units[h].face)
  let aimNear: float32 = if isMelee: 2.6 else: 2.4
  let aimHalf: float32 = if isMelee: 2 else: 0.9
  var closest = Nobody
  var best = Far
  var bestRank = Far
  result = Nobody
  for u in 0..w.lastUnit:
    let r = w.units[u].r
    if w.canTouch(team, u) and within(p, w.units[u].p, reach + r) and w.canSee(team, u) and
        (u < FirstProp or w.props.items[u - FirstProp].isTarget) and
        w.isClear(p, w.units[u].p, if isMelee: NoTeam else: team):
      let far = distance(p, w.units[u].p)
      let fromAim = max(0'f32, distance(aim, w.units[u].p) - r)
      let isHero = w.seemsHero(u)
      let at = relative(p, aimDir, w.units[u].p)
      let isAhead = at.along > 0 and at.along < aimFar + 2 and abs(at.side) < r + aimHalf
      if fromAim <= aimNear or isAhead:
        var score = fromAim + far * 0.15
        if isHero: score -= 2
        elif u == MoonPlace: score += 9
        if fromAim == 0: score -= 30
        if score < best:
          best = score
          result = u
      var rank = far - r
      if u == MoonPlace: rank += 100
      elif u == CrabPlace: rank += 200
      if rank < bestRank and (isHero or u < FirstProp):
        bestRank = rank
        closest = u
  if result == Nobody: result = closest

proc strikeWith(w: var World; h: HeroId; strike: Strike) =
  ## The moment a strike lands.
  var foe = strike.target
  if foe != Nobody and not w.canTouch(w.units[h].team, foe): foe = Nobody
  let at = if foe != Nobody: w.units[foe].p else: strike.aim
  w.units[h].revealUntil = max(w.units[h].revealUntil, w.tick + RevealFor)
  strikes w, h, foe, at, strike.origin

proc stepExtraTap(w: var World; h: HeroId) =
  ## The one that `items` has ordered.
  if w.heroes[h].itemState.tapAgainAt == w.tick and not w.over and
      w.units[h].flags * {Stun, Air} == {}:
    var tap = w.heroes[h].itemState.tap
    tap.origin.isCopy = true
    let p = w.units[h].p
    let at = if tap.target != Nobody: w.units[tap.target].p else: tap.aim
    show w, ItemDoubleTapHit, p, by = h, dir = direction(p, at, w.units[h].face)
    strikeWith w, h, tap

proc stepAttack(w: var World; h: HeroId) =
  if w.heroes[h].strike.until > 0:
    if not w.heroes[h].strike.fired and w.tick >= w.heroes[h].strike.fireAt:
      w.heroes[h].strike.fired = true
      let strike = w.heroes[h].strike
      strikeWith w, h, strike
    if w.tick >= w.heroes[h].strike.until: w.heroes[h].strike = Strike()
  elif w.heroes[h].input.attack and w.tick >= w.heroes[h].readyAt[Slot.Basic] and
      w.heroes[h].casting.slot == Basic and not w.isCarried(h) and not w.over and
      w.units[h].flags * {Stun, Air, Under, Untouchable} == {}:
    let kind = w.heroes[h].kind
    let foe = w.target(h)
    let interval = w.units[h].stats.interval
    let windup = Heroes[kind].attack.windup * interval div Heroes[kind].interval
    let aim = if foe != Nobody: w.units[foe].p else: w.heroes[h].aim
    let count = w.heroes[h].strikes
    inc w.heroes[h].strikes
    w.heroes[h].readyAt[Slot.Basic] = w.tick + interval
    w.heroes[h].cooldown[Slot.Basic] = interval
    w.heroes[h].press[Slot.Basic] = w.pressOf
    w.heroes[h].strike = Strike(target: foe, aim: aim, fireAt: w.tick + windup,
      until: w.tick + windup + SwingAfter, count: count,
      origin: Origin(unit: h, press: w.heroes[h].press[Slot.Basic]))
    w.heroes[h].faces = true
    w.heroes[h].facesAt = aim
    w.units[h].face = direction(w.units[h].p, aim, w.units[h].face)
    w.units[h].act = Attack
    w.units[h].actAt = w.tick
    w.units[h].actFor = min(interval, windup + ticks(0.25))
    tell w, Event(kind: Attacked, unit: h, other: foe, count: int16(count),
      at: aim, amount: float32(windup) * TickTime)

# The sky

func landingSpot*(w: World; team: int8; p: Point; r: float32): Point =
  ## The place nearest to `p` where this team's heroes may come down.
  result = w.freeSpot(p, r, team, {TheMoon})
  if not canArrive(result, team):
    let core = Cores[other(team)]
    var best = Far
    for i in -1..<48:
      let dir =
        if i < 0: direction(core, p, -core)
        else: headingDir(float32(i) * Pi / 24)
      let spot = w.freeSpot(offset(core, dir, LandingFromCore + 0.05), r, team, {TheMoon})
      let far = distance(p, spot) + (if i < 0: 0'f32 else: 0.6'f32)
      if far < best and canArrive(spot, team):
        result = spot
        best = far

func goesFirst(w: World; a, b: UnitId): bool =
  ## Whether `a` picks a place to land before `b`.
  if w.heroes[a].pickedLand: true
  elif w.heroes[a].isHuman == w.heroes[b].isHuman: a < b
  else: w.heroes[a].isHuman

func isTaken(w: World; h: HeroId; p: Point): bool =
  ## Whether a friend stands there or will.
  result = false
  for i in 0..<MaxHeroes:
    if i != h and w.units[i].team == w.units[h].team:
      if w.heroes[i].where != Sky:
        if within(p, w.units[i].p, LandApart): return true
      elif w.heroes[i].hasLand and w.goesFirst(i, h) and
          within(p, w.heroes[i].land, LandApart):
        return true

func usualLanding(w: World; h: HeroId): Point =
  ## For a hero who has not picked a place: beside the moon or its mark, apart
  ## from friends.
  let team = w.units[h].team
  let isDay = w.moon.phase == Back or (w.moon.phase == Up and not w.moon.warned)
  let ball =
    if w.moon.phase == Play: w.moonIn(max(0, w.heroes[h].skyUntil - w.tick) + LandingFor)
    else: w.mark
  let back = if isDay: direction(ball, Cores[team]) else: -towardCore(ball, other(team))
  let r = w.units[h].r
  result = w.landingSpot(team, offset(ball, back, LandNear), r)
  if w.isTaken(h, result):
    for i in 0..3:
      let turn = 0.8'f32 * float32(i div 2 + 1) * (if i mod 2 == 0: 1'f32 else: -1'f32)
      let spot = w.landingSpot(team, offset(ball, rotated(back, turn), LandNear), r)
      if not w.isTaken(h, spot): return spot

proc fallDown(w: var World; h: HeroId) =
  if w.heroes[h].hand.len > 0:
    let item = w.heroes[h].hand.items[0]
    takeItem w, h, item
    w.heroes[h].hand.len = 0
  let p = w.heroes[h].land
  w.heroes[h].where = Falling
  w.units[h].p = p
  w.units[h].prev = p
  w.units[h].h = FallFrom
  w.units[h].prevH = FallFrom
  takeOff w, h, Motion(kind: Fall, landing: FromSky, passes: true, goal: p,
    until: w.tick + LandingFor)
  add w, Zone(kind: CoreLanding, origin: Origin(unit: h), p: p, r: LandingRadius,
    armAt: w.tick + LandingFor)
  tell w, Event(kind: HeroFalling, unit: h, at: p)

proc stepSky(w: var World; h: HeroId) =
  w.units[h].hp = w.units[h].stats.maxHp
  if w.heroes[h].input.picksLand:
    w.heroes[h].land = w.landingSpot(w.units[h].team, w.heroes[h].input.land, w.units[h].r)
    w.heroes[h].hasLand = true
    w.heroes[h].pickedLand = true
  elif not w.heroes[h].hasLand or
      (not w.heroes[h].pickedLand and (w.tick + int32(h)) mod SkyEvery == 0):
    w.heroes[h].land = w.usualLanding(h)
    w.heroes[h].hasLand = true
  if not w.over and w.tick >= w.heroes[h].skyUntil: fallDown w, h

proc land(w: var World; h: HeroId) =
  let p = w.units[h].p
  w.heroes[h].where = Ground
  w.heroes[h].hasLand = false
  w.heroes[h].pickedLand = false
  w.heroes[h].isOpening = false
  w.heroes[h].isDawn = false
  w.units[h].alive = true
  w.units[h].foughtAt = Never
  w.units[h].hurtAt = Never
  w.units[h].airAgainAt = Never
  w.units[h].act = Land
  w.units[h].actAt = w.tick
  w.units[h].actFor = LandActFor
  show w, CoreImpact, p, by = h, r = LandingRadius
  for u in w.reached(p, LandingRadius, w.units[h].team):
    hurt w, Hit(origin: Origin(unit: h), target: u, kind: Item, cause: ByLanding,
      damage: LandingDamage, push: 0, comesFrom: p, airFor: LandingAirFor,
      throw: direction(p, w.units[u].p) * LandThrow)

# Feet

proc slideOut(w: var World; h: HeroId; start, finish: Point) =
  ## Takes a hero who ended up inside something smoothly out of it.
  let r = w.units[h].r
  let team = w.units[h].team
  var spot = finish
  if Ghost notin w.units[h].flags and not w.hasRoom(finish, r - 0.02, team):
    spot = w.freeSpot(start, r, team)
  let far = distance(start, spot)
  let dir = direction(start, spot)
  let time = ticks(0.13) + int32(far * 0.04 * float32(TickRate))
  var goal = spot
  if within(w.units[MoonPlace].p, spot, MoonRadius + r + 0.1) and w.moonBlocks:
    # The moon follows, so it goes a little further.
    let more = max(0'f32, w.units[MoonPlace].v.dot(dir)) * float32(time) * TickTime
    goal = offset(spot, dir, w.slideLength(h, spot, dir, more, {TheMoon}))
  w.units[h].p = start
  takeOff w, h, Motion(kind: Knock, passes: true, goal: goal, peak: min(1.5'f32, far * 0.4),
    until: w.tick + time)

func isSqueezed(w: World; h: HeroId; start: Point): bool =
  let p = w.units[h].p
  let r = w.units[h].r
  let wasFree = distance(start, p) > 0.45 and hasRoom(start, r - 0.45)
  let isUnderMoon = Ghost notin w.units[h].flags and w.units[h].h < 0.5 and w.moonBlocks and
    distance(p, w.units[MoonPlace].p) < MoonBody + r - 0.35
  result = wasFree or isUnderMoon

proc walkOn(w: var World; h: HeroId) =
  var way = Point()
  var speed: float32 = 0
  if w.canWalk(h):
    let p = w.units[h].p
    speed = w.walkSpeed(h)
    case w.heroes[h].input.walk
    of Stand: discard
    of Along: way = normalized(w.heroes[h].input.way, Point())
    of To:
      let far = distance(p, w.heroes[h].input.way)
      if far > 0.12:
        way = direction(p, w.heroes[h].input.way)
        speed = min(speed, far * 12)
  let start = w.units[h].p
  walk w, h, way, speed
  let finish = w.units[h].p
  if w.isSqueezed(h, start): slideOut w, h, start, finish

proc stepFeet(w: var World; h: HeroId) =
  ## Flies on, or walks.
  if w.units[h].motion.kind == Free:
    walkOn w, h
  else:
    let flight = w.units[h].motion
    if w.fly(h):
      let p = w.units[h].p
      if flight.landing == FromSky: land w, h
      else: lands w, h, flight.landing, flight.origin
      if distance(flight.goal, p) > 0.25 and w.onField(h) and
          w.units[h].motion.kind == Free and w.units[h].p == p:
        slideOut w, h, flight.goal, p

proc turnHead(w: var World; h: HeroId) =
  if not w.heroes[h].input.attack and w.heroes[h].strike.until == 0: w.heroes[h].faces = false
  let p = w.units[h].p
  let face = w.units[h].face
  if w.heroes[h].casting.slot != Basic:
    w.units[h].face = direction(p, w.heroes[h].casting.aim, face)
  elif w.heroes[h].faces and w.units[h].flags * {Stun, Under} == {}:
    w.units[h].face = direction(p, w.heroes[h].facesAt, face)

proc rideVent(w: var World; h: HeroId) =
  if w.tick < w.heroes[h].ventAgainAt or w.units[h].flags * {Root, Under} != {}: return
  for i in 0..<4:
    let vent = TheArena.vents[i]
    if within(w.units[h].p, vent.p, VentRadius):
      let far = w.jumpLength(h, vent.p, vent.dir, vent.dist, VentFor)
      let goal = offset(vent.p, vent.dir, far)
      w.heroes[h].ventAgainAt = w.tick + VentFor + VentAgainAfter
      interrupt w, h
      w.units[h].face = direction(w.units[h].p, goal, vent.dir)
      takeOff w, h, Motion(kind: Vent, passes: true, goal: goal, peak: VentPeak,
        until: w.tick + VentFor)
      show w, CoreVent, vent.p, by = h, dir = vent.dir
      return

proc calmDown(w: var World; h: HeroId) =
  ## Without a hit for a while a hero heals.
  let full = w.units[h].stats.maxHp
  if w.units[h].alive and not w.over and w.units[h].hp < full and
      w.tick - w.units[h].hurtAt > CalmAfter:
    w.units[h].hp = min(full, w.units[h].hp + full * CalmHeal * TickTime)
    incl w.units[h].flags, Mend

proc stepHero*(w: var World; h: HeroId) =
  if w.units[h].team == NoTeam: return # an empty seat
  if w.over:
    if w.tick == w.overAt: interrupt w, h
    w.heroes[h].held = KeyPress()
    w.heroes[h].input = Input(aim: w.heroes[h].aim)
  ticks w, h
  for slot in Slot:
    if w.tick >= w.heroes[h].again[slot].until: w.heroes[h].again[slot] = Recast()
  if w.heroes[h].where == Sky: stepSky w, h
  else:
    w.heroes[h].aim = w.heroes[h].input.aim
    if w.heroes[h].isHuman: holdKeys w, h
    if w.heroes[h].where == Ground:
      stepKeys w, h
      stepCast w, h
    # An ability may have taken the hero off the field.
    if w.heroes[h].where == Ground:
      stepAttack w, h
      stepExtraTap w, h
    if w.heroes[h].where != Sky:
      stepFeet w, h
      itemsAfterFeet w, h
    if w.heroes[h].where == Ground:
      if w.units[h].motion.kind == Free:
        turnHead w, h
        if w.units[h].h == 0: rideVent w, h
      calmDown w, h
  w.heroes[h].input.casts = {}
  w.heroes[h].input.picksLand = false
