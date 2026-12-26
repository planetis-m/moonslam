## Hurting, healing, holding and throwing. What a hit causes beyond itself comes
## later, in `rules.settle`.

import ../core/[points, pools, ticks]
import arena, defs, moon, motion, passives, state

const
  HoldsFade = ticks(4)        ## a hold this soon after another is weaker
  HoldLeast = ticks(0.05)     ## shorter ones don't happen
  CastBackFor = ticks(3)      ## until an interrupted cast is ready again, at most
  HelpFor = ticks(8)          ## before a knock-out
  StreakFor = ticks(9)        ## from one knock-out to the next
  FelledFor = ticks(6)        ## in the sky
  LeadShownEvery = ticks(1)   ## that lead boots have held, at most
  ParachuteHealth: float32 = 0.35 ## share of health it leaves
  DotShare: float32 = 0.2     ## of the lifesteal, for lasting and secondary damage

# Buffs

func buffOf*(w: World; u: UnitId; kind: BuffKind; by = Nobody): int =
  ## Its place in `buffs`, or -1; `by` asks for one hero's.
  result = -1
  for i in 0..<w.units[u].buffs.len:
    if w.units[u].buffs.items[i].kind == kind and w.units[u].buffs.items[i].until > w.tick and
        (by == Nobody or w.units[u].buffs.items[i].by == by):
      return i

func hasBuff*(w: World; u: UnitId; kind: BuffKind; by = Nobody): bool =
  w.buffOf(u, kind, by) >= 0

proc buff*(w: var World; u: UnitId; buff: Buff) =
  ## In place of the same hero's of that kind.
  var at = -1
  for i in 0..<w.units[u].buffs.len:
    if w.units[u].buffs.items[i].kind == buff.kind and w.units[u].buffs.items[i].by == buff.by:
      at = i
  if at >= 0: w.units[u].buffs.items[at] = buff
  else: add w.units[u].buffs, buff
  w.units[u].flags = w.units[u].flags + buff.flags
  if u.isHero and (buff.speed != 0 or buff.haste != 0): restat w, u

proc reflag(w: var World; u: UnitId) =
  var flags: set[Flag] = {}
  for i in 0..<w.units[u].buffs.len: flags = flags + w.units[u].buffs.items[i].flags
  for kind in ShieldKind:
    if w.units[u].shields[kind].amount > 0: incl flags, Shielded
  if w.tick < w.units[u].airUntil: incl flags, Air
  if u.isHero and w.tick < w.heroes[u].hopUntil: incl flags, Hop
  if u >= FirstProp: flags = flags + w.props.items[u - FirstProp].flags
  w.units[u].flags = flags

proc unbuff*(w: var World; u: UnitId; kind: BuffKind; by = Nobody) =
  var isGone = false
  for i in countdown(w.units[u].buffs.len - 1, 0):
    if w.units[u].buffs.items[i].kind == kind and
        (by == Nobody or w.units[u].buffs.items[i].by == by):
      remove w.units[u].buffs, i
      isGone = true
  if isGone:
    reflag w, u
    if u.isHero: restat w, u

proc shield*(w: var World; u: UnitId; amount: float32; time: int32; kind = Plain) =
  w.units[u].shields[kind] = Shield(amount: amount, until: w.tick + time)
  incl w.units[u].flags, Shielded

func shieldOf*(w: World; u: UnitId): float32 =
  ## All its shields together.
  result = 0
  for kind in ShieldKind: result += w.units[u].shields[kind].amount

proc refresh*(w: var World; u: UnitId) =
  ## Ends buffs and shields, then works out flags and numbers.
  for i in countdown(w.units[u].buffs.len - 1, 0):
    if w.tick >= w.units[u].buffs.items[i].until: remove w.units[u].buffs, i
  for kind in ShieldKind:
    if w.tick >= w.units[u].shields[kind].until: w.units[u].shields[kind].amount = 0
  reflag w, u
  if u.isHero:
    w.heroes[u].drift = Point()
    restat w, u

# Keys

proc openAgain*(w: var World; h: HeroId; slot: Slot; again: Again; time: int32) =
  ## For a while the key does something else.
  w.heroes[h].again[slot] = Recast(again: again, since: w.tick, until: w.tick + time)

proc closeAgain*(w: var World; h: HeroId; slot: Slot) = w.heroes[h].again[slot] = Recast()

proc cool*(w: var World; h: HeroId; slot: Slot; time: int32) =
  ## Starts the cooldown, shortened by haste. That of R always lasts the same,
  ## but for the short one after an interruption.
  var wait = time
  if slot != R:
    wait = int32(float32(time) * 100 / (100 + max(-50'f32, w.units[h].stats.haste)) + 0.5)
  w.heroes[h].readyAt[slot] = w.tick + wait
  w.heroes[h].cooldown[slot] = wait

proc coolSooner*(w: var World; h: HeroId; slot: Slot; time: int32) =
  ## Not for R.
  if slot != R:
    w.heroes[h].readyAt[slot] = max(w.tick, w.heroes[h].readyAt[slot] - time)

# Knocked out

proc toSky*(w: var World; h: HeroId; felled: bool) =
  ## Takes a hero off the field: knocked out, or lifted at dawn. This ends all
  ## that is on the hero; `rules.cancel` ends what the hero has done to others.
  if w.heroes[h].casting.slot == R and not w.heroes[h].casting.fired:
    w.cool(h, R, CastBackFor)
  w.units[h].alive = false
  w.units[h].buffs.len = 0
  for kind in ShieldKind: w.units[h].shields[kind] = Shield()
  w.units[h].motion = Motion()
  w.units[h].v = Point()
  w.units[h].h = 0
  w.units[h].airUntil = Never
  w.units[h].guardUntil = Never
  for i in 0..<MaxHeroes: w.units[h].hurtBy[i] = Never
  w.heroes[h].where = Sky
  w.heroes[h].skySince = w.tick
  w.heroes[h].skyUntil = if felled: w.tick + FelledFor else: w.downAt
  w.heroes[h].hasLand = false
  w.heroes[h].pickedLand = false
  excl w.stopped, h
  w.heroes[h].casting = Casting()
  w.heroes[h].strike = Strike()
  w.heroes[h].queued = KeyPress()
  w.heroes[h].held = KeyPress()
  for slot in Slot: w.heroes[h].again[slot] = Recast()
  w.heroes[h].faces = false
  w.heroes[h].canActCarried = false
  w.heroes[h].hopUntil = Never
  w.heroes[h].clearUntil = Never
  reflag w, h
  restat w, h

proc openParachute(w: var World; h: HeroId) =
  ## Untouchable for a moment; `items` then lets the hero float down.
  interrupt w, h
  w.heroes[h].itemState.readyAt[Parachute] = w.tick + Items[Parachute].rest
  w.units[h].hp = w.units[h].stats.maxHp * ParachuteHealth
  for i in countdown(w.units[h].buffs.len - 1, 0):
    if w.units[h].buffs.items[i].flags * {Stun, Root, Slow, Burning} != {}:
      remove w.units[h].buffs, i
  w.units[h].motion = Motion()
  w.units[h].airUntil = Never
  add w.units[h].buffs, Buff(kind: ParachuteFloat, by: h, until: w.tick + 2,
    flags: {Untouchable})
  reflag w, h
  restat w, h

proc knockOutHero(w: var World; h: HeroId; hit: Hit) =
  var killer = hit.origin.unit
  if killer != Nobody and w.units[killer].team == w.units[h].team: killer = Nobody
  if killer == Nobody:
    # Whoever hurt the hero last gets it.
    var latest = w.tick - HelpFor
    for i in 0..<MaxHeroes:
      if w.units[h].hurtBy[i] >= latest and w.units[i].team == other(w.units[h].team):
        killer = i
        latest = w.units[h].hurtBy[i]
  var helpers = Bits(0)
  for i in 0..<MaxHeroes:
    if i != killer and w.tick - w.units[h].hurtBy[i] < HelpFor and
        w.units[i].team == other(w.units[h].team):
      incl helpers, i
      inc w.heroes[i].score.kills
  var streak: int32 = 0
  if killer != Nobody:
    inc w.heroes[killer].score.kills
    inc w.kills[w.units[killer].team]
    if w.tick - w.heroes[killer].killedAt < StreakFor: inc w.heroes[killer].streak
    else: w.heroes[killer].streak = 1
    w.heroes[killer].killedAt = w.tick
    streak = w.heroes[killer].streak
  var origin = hit.origin
  # Only Halley's attacks in the Meteor Shower do an ability's damage.
  if hit.kind == Ability and origin.slot == Basic: origin.slot = R
  w.knockOuts[h] = KnockOut(killer: killer, helpers: helpers, origin: origin,
    hurt: hit.kind, cause: hit.cause, streak: streak)
  if w.shots.has(hit.shot):
    let i = hit.shot.index
    w.knockOuts[h].flown = w.shots.items[i].flown
    w.knockOuts[h].offMoon = w.shots.items[i].offMoon
    if w.shots.items[i].banks:
      w.knockOuts[h].way = w.shots.items[i].corners
      add w.knockOuts[h].way, w.shots.items[i].p
  inc w.heroes[h].score.deaths
  if w.tick >= w.heroes[h].readyAt[Space] or w.tick >= w.heroes[h].readyAt[R]:
    inc w.heroes[h].unused
  add w.events, Event(kind: HeroKilled, unit: killer, other: h,
    at: w.units[h].p, count: int16(streak))
  w.units[h].hp = 0
  toSky w, h, true

proc turnCrab(w: var World; by: MaybeUnit) =
  ## A beaten crab changes sides instead of dying.
  let old = w.units[CrabPlace].team
  let lead = w.crab.share[0] - w.crab.share[1]
  var team: int8 = 0
  if old != NoTeam: team = other(old)
  elif abs(lead) > 0.01: team = if lead > 0: 0 else: 1
  elif by != Nobody: team = w.units[by].team
  var best = Nobody
  if by != Nobody and w.units[by].team == team: best = by
  var most: float32 = 0
  for h in 0..<MaxHeroes:
    if w.units[h].team == team and w.crab.work[h] > most:
      best = h
      most = w.crab.work[h]
    w.crab.work[h] = 0
    w.units[CrabPlace].hurtBy[h] = Never
  if best != Nobody: inc w.heroes[best].score.crabs
  let full = w.units[CrabPlace].stats.maxHp
  w.units[CrabPlace].team = team
  w.units[CrabPlace].hp = full
  w.units[CrabPlace].hurtAt = Never
  inc w.crab.turns
  w.crab.since = w.tick
  w.crab.target = Nobody
  w.crab.share = [0, 0]
  w.crab.share[team] = full
  add w.events, Event(kind: RopeTaken, unit: best, count: int16(team),
    at: w.units[CrabPlace].p, amount: float32(old))

proc remove*(w: var World; prop: Handle) =
  ## Takes it away without `rules.propEnds`.
  if w.props.has(prop):
    w.units[unitOf(prop)].alive = false
    finish w.props, prop

proc knockOut(w: var World; u: UnitId; hit: Hit): bool =
  ## False when it stays: a parachute has opened, or a crab changed sides.
  result = false
  case w.units[u].kind
  of HeroUnit:
    if not w.over:
      let h = asHero(u)
      if w.opensParachute(h): openParachute w, h
      else:
        knockOutHero w, h, hit
        result = true
  of CrabUnit:
    if not w.over: turnCrab w, hit.origin.unit
  of PropUnit:
    w.units[u].hp = 0
    remove w, w.props.handle(u - FirstProp)
    result = true
  of MoonUnit, LighthouseUnit, CoreUnit: discard

proc fell*(w: var World; u: UnitId; hit: Hit) =
  ## Knocks a unit out, whatever its health. A beaten crab changes sides.
  if w.units[u].alive:
    var last = hit
    last.target = u
    last.felled = w.knockOut(u, last)
    if last.felled: add w.hits, last

# Damage

func damageOf*(w: World; damage: Damage; origin: Origin): float32 =
  ## With the power of the hero who does it, softer for a repetition.
  (damage.base + damage.ratio * w.units[origin.unit].stats.power) * origin.strength

func slotDamage*(w: World; origin: Origin): float32 =
  w.damageOf(Heroes[w.heroes[origin.unit].kind].abilities[origin.slot].damage, origin)

proc heal*(w: var World; by: MaybeUnit; u: UnitId; amount: float32; isQuiet = false) =
  if not w.over and w.units[u].alive and amount > 0:
    let before = w.units[u].hp
    w.units[u].hp = min(w.units[u].stats.maxHp, before + amount)
    let gain = w.units[u].hp - before
    if gain >= 1 and not isQuiet:
      add w.events, Event(kind: Healed, unit: by, other: u, amount: gain,
        at: w.units[u].p)

func isGuarded(w: World; u: UnitId): bool = w.tick < w.units[u].guardUntil

func canHurt(w: World; hit: Hit): bool =
  let u = hit.target
  let by = hit.origin.unit
  result = not w.over and hit.damage >= 0 and w.units[u].alive and
    Untouchable notin w.units[u].flags and w.units[u].motion.kind != Tunnel and
    (by == Nobody or w.units[by].team != w.units[u].team)
  if result:
    case w.units[u].kind
    of HeroUnit: result = w.heroes[u].where == Ground and w.moon.phase != Slam
    of LighthouseUnit, CoreUnit: result = false
    of PropUnit: result = w.props.items[u - FirstProp].isSolid
    of CrabUnit, MoonUnit: discard
  if result and w.isGuarded(u): result = hit.kind in {HurtKind.Basic, Arena}

proc isBlocked(w: var World; u: UnitId; origin: Origin; isQuiet: bool): bool =
  ## Whether the umbrella keeps this press out. The first one uses it up.
  result = u.isHero and origin.unit != Nobody and w.isShutOut(u, origin)
  if result:
    if w.heroes[u].itemState.blockedPress != origin.press:
      w.heroes[u].itemState.blockedPress = origin.press
      w.heroes[u].itemState.readyAt[Umbrella] = w.tick + Items[Umbrella].rest
      unbuff w, u, UmbrellaOpen
      add w.events, Event(kind: FxShown, fx: ItemUmbrella, unit: u,
        other: origin.unit, at: w.units[u].p,
        dir: direction(w.units[origin.unit].p, w.units[u].p))
      add w.events, Event(kind: HitBlocked, other: u, unit: origin.unit)
    elif not isQuiet:
      add w.events, Event(kind: HitBlocked, other: u, unit: origin.unit)

func isHauling*(w: World): bool =
  ## Whether the crab still has way to go for its team.
  let x = w.units[CrabPlace].p.x
  case w.units[CrabPlace].team
  of 0: w.units[CrabPlace].alive and x < HaulReach
  of 1: w.units[CrabPlace].alive and x > -HaulReach
  else: false

func isCrabHome*(w: World): bool =
  ## There it can't be hurt any more.
  not w.isSandbox and w.units[CrabPlace].alive and w.units[CrabPlace].team != NoTeam and
    not w.isHauling

func crabTakes(w: World; by: MaybeUnit; amount: float32): float32 =
  ## A crab's shell against being hurt by few, and against sudden turns.
  if by == Nobody or w.isCrabHome: return 0
  var count = 1
  for h in 0..<MaxHeroes:
    if h != by and w.tick - w.units[CrabPlace].hurtBy[h] < CrabTogether: inc count
  result = amount * CrabHurtBy[count - 1]
  if w.tick - w.crab.since < CrabFreshFor:
    let least = w.units[CrabPlace].stats.maxHp * CrabKeeps
    result = min(result, max(0.01'f32, w.units[CrabPlace].hp - least))

proc countWork(w: var World; h: HeroId; amount: float32) =
  let team = w.units[h].team
  let owner = w.units[CrabPlace].team
  w.crab.work[h] += amount
  w.crab.share[team] = min(w.units[CrabPlace].stats.maxHp, w.crab.share[team] + amount)
  if owner != NoTeam: w.crab.share[owner] = w.units[CrabPlace].hp

func origins(w: World; hit: Hit): Point =
  ## Where the blow comes from.
  result = hit.comesFrom
  if result == Point():
    if w.shots.has(hit.shot): result = w.shots.items[hit.shot.index].p
    elif hit.origin.unit != Nobody: result = w.units[hit.origin.unit].p
    else: result = w.units[hit.target].p

proc tellHit(w: var World; hit: Hit; soaked: float32) =
  let u = hit.target
  var marks: set[EventMark] = {}
  if hit.isDot: incl marks, Dot
  if soaked > hit.done - soaked: incl marks, Shielded
  var bounces: int32 = 0
  var dir = direction(w.origins(hit), w.units[u].p, Point())
  if w.shots.has(hit.shot):
    let i = hit.shot.index
    dir = w.shots.items[i].dir
    if w.shots.items[i].banks: bounces = w.shots.items[i].bounces
    if w.shots.items[i].offMoon: incl marks, OffMoon
  if bounces > 0: incl marks, Banked
  add w.events, Event(kind: UnitHit, hurt: hit.kind, slot: hit.origin.slot, marks: marks,
    unit: hit.origin.unit, other: u, at: w.units[u].p, dir: dir,
    amount: hit.done, shot: hit.shot, count: int16(bounces))
  if bounces > 0 and u.isHero and hit.done > 0:
    add w.events, Event(kind: ShotBanked, unit: hit.origin.unit, other: u,
      count: int16(bounces), at: w.units[u].p, shot: hit.shot, marks: marks)

proc wound(w: var World; hit: var Hit; amount: float32) =
  ## Takes the damage off the shields, then off the health.
  let u = hit.target
  let by = hit.origin.unit
  var left = amount
  for kind in ShieldKind:
    let part = min(w.units[u].shields[kind].amount, left)
    w.units[u].shields[kind].amount -= part
    left -= part
  let before = w.units[u].hp
  w.units[u].hp = max(0'f32, before - left)
  if u >= FirstProp and w.props.items[u - FirstProp].kind == MiraSelf:
    # Only she herself can be knocked out.
    w.units[u].hp = max(1'f32, w.units[u].hp)
  hit.done = amount - left + before - w.units[u].hp
  if u == CrabPlace and by.isHero: countWork w, by, hit.done
  if not hit.isDot or by != Nobody:
    w.units[u].foughtAt = w.tick
    w.units[u].hurtAt = w.tick
  if by.isHero:
    w.units[by].foughtAt = w.tick
    w.units[u].hurtBy[by] = w.tick
    if not hit.isDot:
      w.units[by].revealUntil = max(w.units[by].revealUntil, w.tick + RevealFor)
  tellHit w, hit, amount - left
  if by.isHero and w.units[by].stats.lifesteal > 0:
    var share = w.units[by].stats.lifesteal
    if u >= MaxHeroes: share /= 3
    if hit.secondary or hit.isDot: share *= DotShare
    heal w, by, by, hit.done * share, true

# Holding and throwing. The ones that others call ask `mayHold` or `mayMove`,
# so callers needn't. They add a hit without damage, so that `rules.settle` cuts
# short what the hero was doing. What comes with a `Hit` doesn't ask the umbrella
# again: the hit has got past it.

func canHold(w: World; u: UnitId; by: MaybeUnit): bool =
  w.units[u].kind == HeroUnit and not w.over and w.onField(u) and
    Untouchable notin w.units[u].flags and w.units[u].motion.kind != Tunnel and
    not (w.isGuarded(u) and by != Nobody and w.units[by].team != w.units[u].team)

func isFoe(w: World; u: UnitId; by: MaybeUnit): bool =
  by == Nobody or w.units[by].team != w.units[u].team

proc standsFast(w: var World; u: UnitId; by: MaybeUnit; start: Point): bool =
  ## Whether lead boots keep the hero where they are.
  result = w.isFoe(u, by) and LeadBoots in w.heroes[u].has
  if result and w.tick - w.heroes[u].itemState.leadenAt >= LeadShownEvery:
    w.heroes[u].itemState.leadenAt = w.tick
    add w.events, Event(kind: HitBlocked, other: u, unit: by)
    add w.events, Event(kind: FxShown, fx: ItemLeadBoots, unit: u, at: w.units[u].p,
      dir: direction(start, w.units[u].p, -w.units[u].face))

proc mayHold(w: var World; u: UnitId; origin: Origin): bool =
  ## Whether an enemy may slow or hold `u`. Uses up an umbrella.
  let by = origin.unit
  result = w.canHold(u, by)
  if result and w.isFoe(u, by) and origin.slot != Basic:
    result = not w.isBlocked(u, origin, true)

func placeOf(w: World; origin: Origin; u: UnitId): Point =
  if origin.unit != Nobody: w.units[origin.unit].p else: w.units[u].p

proc mayMove*(w: var World; u: UnitId; origin: Origin): bool =
  ## The same for throwing, pushing and grabbing, which lead boots stop.
  result = w.mayHold(u, origin) and not w.standsFast(u, origin.unit, w.placeOf(origin, u))

proc interrupt*(w: var World; u: UnitId) =
  ## Stops a cast and an attack; an ability not yet fired comes back soon.
  ## `rules` then cancels what else the hero was doing.
  if u.isHero:
    incl w.stopped, u
    let slot = w.heroes[u].casting.slot
    if slot != Basic and not w.heroes[u].casting.fired:
      let whole = Heroes[w.heroes[u].kind].abilities[slot].cooldown
      cool w, u, slot, min(CastBackFor, whole)
      add w.events, Event(kind: CastStopped, unit: u, slot: slot, at: w.units[u].p)
    w.heroes[u].casting = Casting()
    w.heroes[u].strike = Strike()
    w.heroes[u].queued = KeyPress()

proc weaken(w: var World; u: UnitId; time: int32): int32 =
  ## Shortens a hold when others came shortly before.
  let count: int32 =
    if w.tick - w.units[u].heldAt < HoldsFade: w.units[u].holds else: 0
  w.units[u].holds = count + 1
  w.units[u].heldAt = w.tick + time
  case count
  of 0: result = time
  of 1: result = int32(float32(time) * 0.65 + 0.5)
  else: result = int32(float32(time) * 0.4 + 0.5)

proc addHold(w: var World; u: UnitId; kind: BuffKind; time: int32; by: MaybeUnit): int32 =
  ## How long it holds, or 0.
  result = w.weaken(u, min(time, HoldLongest))
  if result > HoldLeast:
    buff w, u, Buff(kind: kind, by: by, until: w.tick + result,
      flags: if kind == Stunned: {Stun} else: {Root})
    if kind == Stunned: interrupt w, u
  else: result = 0

proc addSlow(w: var World; u: UnitId; share: float32; time: int32; by: MaybeUnit;
    kind: BuffKind) =
  buff w, u, Buff(kind: kind, by: by, until: w.tick + time, flags: {Slow}, speed: -abs(share))

func softPeak(height: float32; time: int32): float32 =
  ## As gravity has it, but no higher than one can fall from in time.
  let seconds = float32(time) * TickTime
  min(AirGravity * seconds * seconds / 8, max(0'f32, 24 * seconds - max(0'f32, height)) / 4)

func canThrow(w: World; u: UnitId; most: int32): bool =
  ## Not again soon after a throw. In the air only a longer flight than usual
  ## takes over.
  (if Air in w.units[u].flags: most > AirLongest else: w.tick >= w.units[u].airAgainAt) and
    w.units[u].motion.kind notin {Tunnel, Carried, Fall}

proc addThrow(w: var World; u: UnitId; time: int32; by: MaybeUnit; away: Point; most: int32):
    int32 =
  ## How long it flies, or 0.
  let isUp = Air in w.units[u].flags
  var air = time
  if not isUp:
    w.units[u].airSince = w.tick
    if by != Nobody: air = w.weaken(u, time)
  var until = min(w.units[u].airSince + most, w.tick + air)
  if isUp: until = max(until, w.units[u].airUntil)
  result = until - w.tick
  if result > HoldLeast:
    w.units[u].airUntil = until
    w.units[u].airAgainAt = until + AirPause
    interrupt w, u
    let p = w.units[u].p
    var far = away.length * min(1'f32, float32(result) / float32(time))
    let dir = normalized(away, w.units[u].face)
    if far > 0: far = w.slideLength(u, p, dir, far)
    takeOff w, u, Motion(kind: Knock, eases: true, goal: offset(p, dir, far),
      peak: softPeak(w.units[u].h, result), until: until)
    incl w.units[u].flags, Air
    add w.events, Event(kind: Airborne, unit: by, other: u, at: p)
  else: result = 0

proc addRiders(w: var World; hit: var Hit) =
  ## What comes with a hit that has landed. What fails is taken out of the hit.
  let u = hit.target
  let by = hit.origin.unit
  let canHold = w.canHold(u, by)
  if hit.slowFor > 0 and canHold: addSlow w, u, hit.slow, hit.slowFor, by, hit.slowAs
  if hit.rootFor > 0:
    hit.rootFor = if canHold: w.addHold(u, Rooted, hit.rootFor, by) else: 0
  if hit.airFor > 0:
    if canHold and w.canThrow(u, hit.airMost) and not w.standsFast(u, by, w.origins(hit)):
      hit.airFor = w.addThrow(u, hit.airFor, by, hit.throw, hit.airMost)
    else: hit.airFor = 0
  if hit.stunFor > 0:
    hit.stunFor = if canHold: w.addHold(u, Stunned, hit.stunFor, by) else: 0

proc hurt*(w: var World; hit: Hit): bool {.discardable.} =
  ## Whether it landed. Then slow, stun, root and throw have happened as well,
  ## and the hit stands in `w.hits` with what it has done. On the moon it is a
  ## kick, which isn't listed.
  result = w.canHurt(hit)
  if not result: return
  let u = hit.target
  let by = hit.origin.unit
  if u == MoonPlace:
    result = by != Nobody and w.units[u].motion.kind == Free
    if result: hitMoon w, hit
    return
  var blow = hit
  if by.isHero and not blow.secondary:
    itemsBeforeHit w, by, blow
    heroBeforeHit w, by, blow
  blow.damage *= max(0.1'f32, 1 + blow.bonus)
  if blow.kind == Ability and w.isBlocked(u, blow.origin, blow.isDot): return false
  if u.isHero and w.heroes[u].kind == Mira: miraTakes w.mira[u], blow, w.tick
  var amount = blow.damage * 100 / (100 + max(0'f32, w.units[u].stats.armor))
  if u == CrabPlace: amount = w.crabTakes(by, amount)
  if amount > 0: wound w, blow, amount
  if w.units[u].hp <= 0: blow.felled = w.knockOut(u, blow)
  if w.units[u].alive: addRiders w, blow
  add w.hits, blow

proc hurtAll*(w: var World; units: Bits; hit: Hit) =
  ## The same hit for each of them.
  for u in units:
    var each = hit
    each.target = u
    hurt w, each

proc slow*(w: var World; u: UnitId; share: float32; time: int32; origin: Origin;
    kind = Slowed) =
  if w.mayHold(u, origin): addSlow w, u, share, time, origin.unit, kind

proc speedUp*(w: var World; u: UnitId; share: float32; time: int32; by: MaybeUnit;
    kind = SpedUp) =
  buff w, u, Buff(kind: kind, by: by, until: w.tick + time, flags: {Fast}, speed: share)

proc stun*(w: var World; u: UnitId; time: int32; origin: Origin): bool =
  ## Whether it holds.
  result = false
  if w.mayHold(u, origin):
    let holds = w.addHold(u, Stunned, time, origin.unit)
    result = holds > 0
    if result: add w.hits, Hit(origin: origin, target: u, stunFor: holds, secondary: true)

proc reveal*(w: var World; u: UnitId; time: int32) =
  buff w, u, Buff(kind: Shown, until: w.tick + time, flags: {Revealed})

proc throwUp*(w: var World; u: UnitId; time: int32; origin: Origin; away = Point();
    most = AirLongest): bool =
  ## Into the air, and `away`. Whether it flies.
  result = false
  if w.canThrow(u, most) and w.mayMove(u, origin):
    let flies = w.addThrow(u, time, origin.unit, away, most)
    result = flies > 0
    if result: add w.hits, Hit(origin: origin, target: u, airFor: flies, secondary: true)

proc shove*(w: var World; u: UnitId; away: Point; time: int32; origin: Origin): bool =
  ## Slides a hero along the ground. Whether it may.
  result = w.units[u].motion.kind in {MotionKind.Free, Knock, Dash} and
    Air notin w.units[u].flags and w.mayMove(u, origin)
  if result:
    let p = w.units[u].p
    let dir = normalized(away, w.units[u].face)
    let far = w.slideLength(u, p, dir, away.length)
    interrupt w, u
    takeOff w, u, Motion(kind: Knock, eases: true, goal: offset(p, dir, far),
      until: w.tick + time)

proc drag*(w: var World; u: UnitId; goal: Point; speed: float32; origin: Origin) =
  ## Draws a hero toward `goal` for this tick; they can still walk.
  let p = w.units[u].p
  let far = distance(p, goal)
  if far >= 0.05 and w.units[u].motion.kind == Free and w.mayMove(u, origin):
    let dir = direction(p, goal)
    let step = min(far, speed * TickTime)
    w.units[u].p += dir * step
    w.heroes[u].drift += dir * (step * float32(TickRate))
