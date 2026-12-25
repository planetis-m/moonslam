## What items do, one proc a moment. What they change about hits and numbers
## stands in `passives`, their numbers in `defs.Items`.

import std/math
import ../core/[points, pools, ticks]
import combat, defs, motion, passives, sight, spawn, state

const
  HotTrailHalf: float32 = 0.9
  HotTrailFor = ticks(2.5)
  HotTrailEvery = ticks(0.25)
  HotTrailBurn = Damage(base: 5, ratio: 0.0375) ## each time: a quarter of a second's
  PianoFallsFor = ticks(0.55)
  PianoRadius: float32 = 1.2
  PianoCrash = Damage(base: 120, ratio: 0.6)
  TapsPerExtra: int32 = 3
  ExtraTapAfter = ticks(0.12)
  EvictBelow: float32 = 0.1   ## of all health
  StrawShownEvery = ticks(0.5)
  StrawShownFrom: float32 = 10 ## damage
  CactusHurts: float32 = 40
  CactusSlow: float32 = 0.2
  CactusFor = ticks(1)        ## the slow, and until it pricks the same hero again
  ParachuteFor = ticks(1.5)
  ParachuteDrift: float32 = 5.5
  ParachutePeak: float32 = 5
  ParachuteRadius: float32 = 1.2
  MoonbootsSooner: float32 = 0.25
  SkatesFull = ticks(SkatesMost / SkatesMore)
  SkatesPauseFor = ticks(0.2)
  SkatesBump = Damage(base: 30, ratio: 0.4)
  SkatesThrow: float32 = 5
  SkatesAirFor = ticks(0.5)
  CopyFor = ticks(6)
  CopyShare: float32 = 0.25   ## of the hero's health
  CopyHidesAfter = ticks(0.3)
  CopyAlongFor = ticks(0.3)
  CopyStuckFor = ticks(0.15)
  CopyLooks: set[Flag] = {UmbrellaUp, Fast, Rocket} ## it has when its hero has
  SoupBelow: float32 = 0.4
  SoupRadius: float32 = 6
  SoupHeal: float32 = 80
  SoupPart: float32 = 0.12    ## of the friend's health

proc rest*(w: var World; h: HeroId; item: ItemKind) =
  ## After it has worked.
  w.heroes[h].itemState.readyAt[item] = w.tick + Items[item].rest

func friendsOnly(w: World; h: HeroId): int8 =
  ## Who sees an effect on `h`: only friends while the enemy can't see the hero.
  let team = w.units[h].team
  result = if w.canSee(other(team), h): NoTeam else: team

func wayOf(w: World; h: HeroId; start: Point): Point =
  ## Where the hero wants to walk, or looks.
  let face = w.units[h].face
  case w.heroes[h].input.walk
  of Stand: face
  of Along: normalized(w.heroes[h].input.way, face)
  of To: direction(start, w.heroes[h].input.way, face)

# At the start of the hero's turn

proc countTaps(w: var World; h: HeroId) =
  ## Double tap: every third strike comes twice.
  if w.heroes[h].isDawn: w.heroes[h].itemState.taps = 0
  if w.heroes[h].strike.fired and w.heroes[h].strike.fireAt == w.tick - 1:
    inc w.heroes[h].itemState.taps
    if w.heroes[h].itemState.taps == TapsPerExtra - 1: show w, ItemDoubleTap, w.units[h].p, by = h
    if w.heroes[h].itemState.taps == TapsPerExtra:
      var tap = w.heroes[h].strike
      tap.count = w.heroes[h].strikes
      inc w.heroes[h].strikes
      w.heroes[h].itemState.taps = 0
      w.heroes[h].itemState.tap = tap
      w.heroes[h].itemState.tapAgainAt = w.tick + ExtraTapAfter
      w.units[h].act = Attack
      w.units[h].actAt = w.tick
      w.units[h].actFor = ExtraTapAfter + ticks(0.2)
      tell w, Event(kind: Attacked, unit: h, other: tap.target,
        count: int16(tap.count), at: tap.aim, amount: seconds(ExtraTapAfter))

proc floatDown(w: var World; h: HeroId) =
  ## The tick after `combat` has opened the parachute.
  let openedAt = w.heroes[h].itemState.readyAt[Parachute] - Items[Parachute].rest
  if openedAt == w.tick - 1 and w.onField(h):
    let p = w.units[h].p
    var far: float32 = 0
    case w.heroes[h].input.walk
    of Stand: discard
    of Along: far = ParachuteDrift
    of To: far = min(ParachuteDrift, distance(p, w.heroes[h].input.way))
    leap w, h, offset(p, w.wayOf(h, p), far), ParachuteFor, ParachutePeak
    let goal = w.units[h].motion.goal
    let until = w.units[h].motion.until
    buff w, h, Buff(kind: ParachuteFloat, by: h, until: until, flags: {Untouchable})
    show w, ItemParachute, p, by = h, amount = seconds(until - w.tick)
    zone w, Zone(kind: ItemParachuteSpot, origin: Origin(unit: h), p: goal, r: ParachuteRadius,
      armAt: until)

proc eatSoup(w: var World; h: HeroId) =
  if w.onField(h) and Under notin w.units[h].flags and
      w.units[h].hp <= w.units[h].stats.maxHp * SoupBelow:
    let p = w.units[h].p
    rest w, h, Soup
    show w, ItemSoup, p, by = h, r = SoupRadius, team = w.friendsOnly(h)
    for u in w.reached(p, SoupRadius, w.units[h].team, Allies):
      heal w, h, u, SoupHeal + SoupPart * w.units[u].stats.maxHp

proc itemsTick*(w: var World; h: HeroId) =
  ## Double tap, umbrella, parachute and soup.
  if DoubleTap in w.heroes[h].has: countTaps w, h
  if Parachute in w.heroes[h].has: floatDown w, h
  if w.isReady(h, Soup): eatSoup w, h
  if w.heroes[h].where == Ground and w.isReady(h, Umbrella):
    buff w, h, Buff(kind: UmbrellaOpen, by: h, until: w.tick + 2, flags: {UmbrellaUp})

# After an ability

proc soonerSpace(w: var World; h: HeroId; aim: Point) =
  ## Moonboots.
  let less = int32(float32(w.heroes[h].cooldown[Space]) * MoonbootsSooner + 0.5)
  let p = w.units[h].p
  w.heroes[h].cooldown[Space] -= less
  coolSooner w, h, Space, less
  show w, ItemMoonboots, p, by = h, dir = direction(p, aim, w.units[h].face)

proc leaveCopy(w: var World; h: HeroId) =
  ## Cardboard: a copy that walks on from where the hero was. It has a quarter
  ## of the hero's health. As that would give it away, it shows as much as the
  ## hero has and loses it faster; for a badly hurt hero slower, by its armor.
  rest w, h, Cardboard
  let p = w.units[h].prev
  let way = w.wayOf(h, p)
  let frail = w.units[h].hp / (w.units[h].stats.maxHp * CopyShare)
  var stats = w.units[h].stats
  if frail < 1: stats.armor = (100 + stats.armor) / frail - 100
  let calm = if Invisible in w.units[h].flags: CopyHidesAfter else: 0
  show w, ItemCardboard, p, by = h, dir = way, team = w.units[h].team
  prop w, Prop(kind: ItemCardboard, owner: h, until: w.tick + CopyFor, isSolid: true,
      isTarget: true, isDecoy: true, way: way, along: way, calmFor: calm,
      frail: max(1'f32, frail)),
    Unit(p: p, face: way, r: w.units[h].r, hp: w.units[h].hp, stats: stats,
      isDark: w.units[h].isDark, grass: w.units[h].grass)

proc itemsOnCast*(w: var World; h: HeroId; slot: Slot) =
  ## After an ability has fired: moonboots and cardboard. The backfire is cast
  ## by `turn`, as it needs `rules.uses`.
  if slot == Space:
    if Moonboots in w.heroes[h].has: soonerSpace w, h, w.heroes[h].casting.aim
    if w.isReady(h, Cardboard): leaveCopy w, h

# After the feet

func runsInto(w: World; h: HeroId; dir: Point): MaybeUnit =
  ## The enemy hero, or one of cardboard, in the way.
  result = Nobody
  let p = w.units[h].p
  if abs(w.units[h].h) <= 1:
    for u in w.reached(p, w.units[h].r + 0.05, w.units[h].team):
      if w.seemsHero(u) and abs(w.units[u].h) < 1 and
          dir.dot(direction(p, w.units[u].p, dir)) > 0.3:
        return u

proc skate(w: var World; h: HeroId; dir: Point) =
  ## At full speed.
  buff w, h, Buff(kind: SkatesLit, by: h, until: w.tick + 2, flags: {Fast, Rocket})
  let u = w.runsInto(h, dir)
  if u != Nobody:
    let p = w.units[h].p
    let origin = Origin(unit: h)
    w.heroes[h].itemState.skatesFor = 0
    unbuff w, h, SkatesLit
    show w, ItemSkatesBump, offset(p, direction(p, w.units[u].p, dir), w.units[h].r), by = h,
      to = u, dir = dir
    hurt w, Hit(origin: origin, target: u, kind: Item, cause: BySkates,
      damage: w.damageOf(SkatesBump, origin), airFor: SkatesAirFor, throw: dir * SkatesThrow,
      comesFrom: p, secondary: true)

proc itemsAfterFeet*(w: var World; h: HeroId) =
  ## Skates: they count how long the hero runs, by the way really made.
  if Skates notin w.heroes[h].has: return
  if w.heroes[h].where != Ground or not w.canWalk(h) or w.units[h].motion.kind == Knock:
    w.heroes[h].itemState.skatesFor = 0
  elif w.units[h].motion.kind == Free:
    let moved = w.units[h].p - w.units[h].prev
    let least = w.walkSpeed(h) * 0.5
    if w.units[h].v.length > least and moved.length > seconds(1'i32) * least:
      if w.heroes[h].itemState.skatesFor < SkatesFull: inc w.heroes[h].itemState.skatesFor
      w.heroes[h].itemState.stillFor = 0
    else:
      inc w.heroes[h].itemState.stillFor
      if w.heroes[h].itemState.stillFor > SkatesPauseFor: w.heroes[h].itemState.skatesFor = 0
    if w.heroes[h].itemState.skatesFor == SkatesFull:
      skate w, h, normalized(moved, w.units[h].face)

# Shots

proc itemsOnShot*(w: var World; i: ShotId) =
  ## Hot trail.
  let origin = w.shots.items[i].origin
  if origin.slot == Q and w.shots.items[i].banks and HotTrail in w.heroes[origin.unit].has:
    track w, Track(kind: ItemHotTrail, origin: Origin(unit: origin.unit),
      half: max(HotTrailHalf, w.shots.items[i].r), life: HotTrailFor, every: HotTrailEvery,
      shot: w.shots.handle(i))

proc itemsOnBounce*(w: var World; i: ShotId) =
  ## Shows the superball.
  let h = w.shots.items[i].origin.unit
  if w.shots.items[i].bounces == 1 and Superball in w.heroes[h].has:
    show w, ItemSuperball, w.shots.items[i].p, by = h, dir = w.shots.items[i].dir

proc hotTrailTicks*(w: var World; i: TrackId; on: Bits) =
  ## Its pieces share one rhythm, so whoever stands on two burns once.
  let origin = w.tracks.items[i].origin
  for u in on:
    let at = w.buffOf(u, TrailBurn, origin.unit)
    if u != MoonPlace and
        (at < 0 or w.units[u].buffs.items[at].until - w.tick < HotTrailEvery):
      buff w, u, Buff(kind: TrailBurn, by: origin.unit, until: w.tick + HotTrailEvery + 2,
        flags: {Burning})
      hurt w, Hit(origin: origin, target: u, kind: Item, cause: ByHotTrail,
        damage: w.damageOf(HotTrailBurn, origin), isDot: true, secondary: true)

# After a hit

proc dropPiano(w: var World; by: HeroId; u: UnitId) =
  ## On an enemy who was in the air before this tick.
  if w.isReady(by, Piano) and w.onField(u) and Air in w.units[u].flags and
      w.units[u].airSince < w.tick:
    rest w, by, Piano
    zone w, Zone(kind: ItemPiano, origin: Origin(unit: by), p: w.units[u].p, r: PianoRadius,
      armAt: w.tick + PianoFallsFor, hitsAir: true, follows: u)

proc pianoArms*(w: var World; i: ZoneId; inside: Bits) =
  let origin = w.zones.items[i].origin
  let p = w.zones.items[i].p
  show w, ItemPianoCrash, p, by = origin.unit, to = w.nearest(inside, p), r = PianoRadius
  hurtAll w, inside, Hit(origin: origin, kind: Item, cause: ByPiano,
    damage: w.damageOf(PianoCrash, origin), comesFrom: p, secondary: true)

proc evict(w: var World; hit: Hit) =
  ## Knocks out an enemy with very little health left.
  let u = hit.target
  if hit.done > 0 and not w.over and w.onField(u) and
      Untouchable notin w.units[u].flags and w.units[u].motion.kind != Tunnel and
      w.units[u].hp + w.shieldOf(u) < w.units[u].stats.maxHp * EvictBelow:
    show w, ItemEviction, w.units[u].p, by = hit.origin.unit, to = u
    fell w, u, Hit(origin: hit.origin, kind: hit.kind, cause: ByEviction, shot: hit.shot,
      secondary: true)

proc showStraw(w: var World; by: HeroId; hit: Hit) =
  ## `combat` has healed already.
  if not hit.isDot and hit.done >= StrawShownFrom and
      w.units[by].hp < w.units[by].stats.maxHp and
      w.tick - w.heroes[by].itemState.strawAt >= StrawShownEvery:
    var share = if w.isNight: StrawNight else: StrawDay
    if hit.target >= MaxHeroes: share /= 3
    w.heroes[by].itemState.strawAt = w.tick
    show w, ItemStraw, w.units[hit.target].p, by = by, to = hit.target,
      amount = round(hit.done * share)

proc prick(w: var World; h, by: HeroId) =
  ## Whoever hits the cactus vest up close.
  if w.onField(h) and not w.hasBuff(by, Pricked, h):
    let p = w.units[h].p
    let dir = direction(p, w.units[by].p, w.units[h].face)
    show w, ItemCactus, offset(p, dir, w.units[h].r), by = h, to = by, dir = dir
    hurt w, Hit(origin: Origin(unit: h), target: by, kind: Item, cause: ByCactus,
      damage: CactusHurts, slow: CactusSlow, slowFor: CactusFor, slowAs: Pricked,
      secondary: true)

proc itemsAfterHit*(w: var World; hit: Hit) =
  ## Piano, eviction and straw of the dealer, cactus of the target.
  let by = hit.origin.unit
  let u = hit.target
  if not by.isHero: return
  if u.isHero:
    if not hit.secondary: dropPiano w, by, u
    if Eviction in w.heroes[by].has: evict w, hit
    if hit.isMelee and Cactus in w.heroes[u].has: prick w, u, by
  if not hit.secondary and Straw in w.heroes[by].has: showStraw w, by, hit

# The cardboard copy

func hides(w: World; i: PropId): bool =
  ## Whether its hero would vanish where it is.
  w.heroes[w.props.items[i].owner].kind == Nox and w.isShaded(FirstProp + i) and
    Revealed notin w.units[FirstProp + i].flags

func isRunOver(w: World; u: UnitId): bool =
  let r = MoonRadius + w.units[u].r
  result = w.moonBlocks and within(w.units[MoonPlace].p, w.units[u].p,
    if w.units[MoonPlace].v.length > MoonDangerous: r else: r - 0.45)

proc walkCopy(w: var World; i: PropId; speed: float32) =
  ## On and on, along what is in the way, and back when stuck.
  let u = FirstProp + i
  let before = w.units[u].p
  let face = w.units[u].face
  let isAlong = w.tick < w.props.items[i].alongUntil
  let way = if isAlong: w.props.items[i].along else: w.props.items[i].way
  walk w, u, way, speed
  let moved = w.units[u].p - before
  let share = moved.length / (seconds(1'i32) * speed)
  w.units[u].face = if share > 0.4: normalized(moved) else: face
  if share > 0.4 and share < 0.9:
    w.props.items[i].along = w.units[u].face
    w.props.items[i].alongUntil = w.tick + CopyAlongFor
  if share < 0.4: inc w.props.items[i].stuckFor
  else: w.props.items[i].stuckFor = 0
  if w.props.items[i].stuckFor > CopyStuckFor:
    w.props.items[i].way = -w.props.items[i].way
    w.props.items[i].alongUntil = 0
    w.props.items[i].stuckFor = -ticks(0.2)

proc copyEnds*(w: var World; i: PropId; isTorn: bool) =
  let u = FirstProp + i
  show w, ItemCardboardGone, w.units[u].p, by = w.props.items[i].owner, dir = w.units[u].face,
    amount = (if isTorn: 1'f32 else: 0'f32)

proc copyTicks*(w: var World; i: PropId) =
  let h = w.props.items[i].owner
  let u = FirstProp + i
  if not w.onField(h):
    copyEnds w, i, false
    remove w, w.props.handle(i)
  elif w.isRunOver(u): fell w, u, Hit(kind: Arena, cause: ByMoon, secondary: true)
  else:
    if w.hides(i): inc w.props.items[i].calmFor
    else: w.props.items[i].calmFor = 0
    var looks = w.units[h].flags * CopyLooks
    if w.props.items[i].calmFor >= CopyHidesAfter: incl looks, Invisible
    buff w, u, Buff(kind: CardboardLooks, by: h, until: w.tick + 2, flags: looks)
    walkCopy w, i, w.units[h].stats.speed

proc copyHurt*(w: var World; i: PropId; hit: Hit) =
  let u = FirstProp + i
  if w.units[u].alive:
    w.units[u].hp -= hit.done * (w.props.items[i].frail - 1)
    if w.units[u].hp <= 0:
      fell w, u, Hit(origin: hit.origin, kind: hit.kind, cause: hit.cause, secondary: true)
