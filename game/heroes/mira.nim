## Mira, in two places at once: her image does what she does.

import ../../core/[points, pools, ticks]
import ../[arena, combat, defs, moon, motion, passives, sight, spawn, state]

const
  ImageShare: float32 = 1 / 3 ## of her damage, and of the harm that reaches her
  BoltAhead: float32 = 0.9
  BoltFurther: float32 = 1.5  ## than her range
  ShardRadius: float32 = 0.6
  CrackFor = ticks(4)
  CrackApart: float32 = degrees(60)
  Shatter = Damage(base: 89.6, ratio: 0.45)
  ShatterStunFor = ticks(0.7)
  TradeNear: float32 = 8
  TradeBackFor = ticks(3)
  GlideFor = ticks(0.28)
  FlipWarnFor = ticks(1.5)
  FlipShutFor = ticks(3)
  FlipOpenFor = ticks(4)
  Shared: set[Flag] = {Stun, Root, Slow, Fast, Rocket, Burning, Invisible, Shielded, UmbrellaUp,
    Reflect, Hop, Hero1, Hero2} ## what shows on the image too

# The image

func imageOf(w: World; h: HeroId): MaybeUnit =
  result = Nobody
  if w.props.has(w.mira[h].image): result = unitOf(w.mira[h].image)

proc addImage(w: var World; h: HeroId) =
  let maxHp = w.units[h].stats.maxHp
  w.mira[h].image = w.prop(Prop(kind: MiraSelf, owner: h, isSolid: true, isTarget: true),
    Unit(p: -w.units[h].p, face: -w.units[h].face, r: w.units[h].r, hp: w.units[h].hp,
      stats: Stats(maxHp: maxHp)))

proc tickMira*(w: var World; h: HeroId) =
  ## `look[0]` is how far the flip has come, `look[1]` how long she can still go
  ## back.
  if w.heroes[h].where == Ground and w.imageOf(h) == Nobody: addImage w, h
  let wait = w.mira[h].flipAt - w.tick
  let back = w.heroes[h].again[Space]
  w.units[h].look[0] = if wait > 0: 1 - float32(wait) / float32(FlipWarnFor) else: 0
  w.units[h].look[1] = 0
  if back.again == MiraTradeBack:
    w.units[h].look[1] = float32(back.until - w.tick) / float32(back.until - back.since)

proc cancelMira*(w: var World; h: HeroId; cut: Cut) =
  ## Without her on the ground there is no image and no flip.
  if cut != Held:
    remove w, w.mira[h].image
    for side in 0..1: finish w.zones, w.mira[h].flips[side]
    w.mira[h].flipAt = 0

proc imageTicks*(w: var World; i: PropId) =
  ## Mirrors everything about her, and brings the discs of the flip along.
  let u = FirstProp + i
  let h = w.props.items[i].owner
  let p = w.units[h].p
  let isTunnel = w.units[h].motion.kind == Tunnel
  w.units[u].p = -p
  w.units[u].prev = -w.units[h].prev
  w.units[u].v = -w.units[h].v
  w.units[u].face = -w.units[h].face
  w.units[u].h = w.units[h].h
  w.units[u].prevH = w.units[h].prevH
  w.units[u].r = w.units[h].r
  w.units[u].hp = max(1'f32, w.units[h].hp)
  w.units[u].stats.maxHp = w.units[h].stats.maxHp
  w.units[u].revealUntil = w.units[h].revealUntil
  w.units[u].act = w.units[h].act
  w.units[u].actAt = w.units[h].actAt
  w.units[u].actFor = w.units[h].actFor
  w.units[u].look = w.units[h].look
  w.props.items[i].sight = if w.isNight: SightDark else: SightLit
  var flags = w.units[h].flags * Shared
  if w.hopsOver(h): incl flags, Hop
  if Untouchable in w.units[h].flags or isTunnel or not w.isLow(h): incl flags, Untouchable
  w.props.items[i].flags = flags
  w.units[u].flags = flags
  if not isTunnel:
    for side in 0..1:
      let flip = w.mira[h].flips[side]
      if w.zones.has(flip): w.zones.items[flip.index].p = if side == 0: p else: -p

proc imageHurt*(w: var World; i: PropId; hit: Hit) =
  ## Passes a third of the hit on to her. `miraTakes` sees that a press which
  ## hits both of them counts only once.
  let u = FirstProp + i
  let h = w.props.items[i].owner
  if hit.origin.unit != Nobody and hit.damage > 0:
    let way = direction(hit.comesFrom, w.units[u].p)
    let start = offset(w.units[h].p, way, -3)
    w.mira[h].passing = true
    hurt w, Hit(origin: hit.origin, target: h, kind: hit.kind, cause: hit.cause,
      damage: hit.damage * ImageShare, comesFrom: start, shot: hit.shot, isDot: hit.isDot,
      secondary: true)
    w.mira[h].passing = false
  w.units[u].hp = max(1'f32, w.units[h].hp)

# Attack

func imageTarget(w: World; h: HeroId; image: UnitId; aim: Point; reach: float32): MaybeUnit =
  ## What is nearest to the mirrored aim.
  let p = w.units[image].p
  let team = w.units[h].team
  result = Nobody
  var best = Far
  for u in w.reached(p, reach, team):
    if u != MoonPlace and (u < FirstProp or w.props.items[u - FirstProp].isTarget) and
        w.canSee(team, u) and w.isClear(p, w.units[u].p, team):
      var far = distance(aim, w.units[u].p) - w.units[u].r
      if u.isHero: far -= 2
      if far < best:
        best = far
        result = u

proc strikeMira*(w: var World; h: HeroId; target: MaybeUnit; at: Point; origin: Origin) =
  swing w, h, target, at, origin
  let image = w.imageOf(h)
  if image != Nobody:
    let p = w.units[image].p
    let aim = -w.heroes[h].aim
    let foe = w.imageTarget(h, image, aim, w.units[h].stats.range + w.units[h].r)
    let dir = direction(p, if foe != Nobody: w.units[foe].p else: aim, w.units[image].face)
    let damage = w.units[h].stats.power * ImageShare * origin.strength
    let range = w.units[h].stats.range + BoltFurther
    var copy = origin
    copy.isCopy = true
    shoot w, Shot(kind: MiraBolt, hurt: Basic, origin: copy, side: 1,
      p: offset(p, dir, BoltAhead), dir: dir, homing: foe, speed: Heroes[Mira].attack.speed,
      r: Heroes[Mira].attack.width, range: range, damage: damage)

# Q

proc castShards*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  ## Both throw one at the same place; a backfire flies the other way from each.
  let p = w.units[h].p
  var shard = Shot(kind: MiraShard, origin: origin, p: p,
    dir: direction(p, aim, w.units[h].face), r: ShardRadius, speed: BankSpeed,
    damage: w.slotDamage(origin), banks: true)
  shoot w, shard
  let image = w.imageOf(h)
  if image != Nobody:
    let q = w.units[image].p
    let face = w.units[image].face
    shard.p = q
    shard.dir = if origin.isCopy: -direction(q, p + p - aim, face) else: direction(q, aim, face)
    shard.side = 1
    shard.damage *= ImageShare
    shard.origin.isCopy = true
    shoot w, shard

proc shardHits*(w: var World; i: ShotId; u: UnitId) =
  ## Each leaves a crack. One by the other shard from another side shatters.
  let shot = w.shots.items[i]
  let h = shot.origin.unit
  if u >= MaxHeroes or not w.units[u].alive or w.heroes[h].kind != Mira: return
  let p = w.units[u].p
  let crack = w.mira[h].cracks[u][1 - shot.side]
  if w.tick - crack.at <= CrackFor and abs(turnAngle(crack.dir, shot.dir)) > CrackApart:
    w.mira[h].cracks[u] = [Crack(), Crack()]
    show w, MiraShatter, p, by = h, to = u, dir = shot.dir
    hurt w, Hit(origin: shot.origin, target: u, damage: w.damageOf(Shatter, shot.origin),
      comesFrom: offset(p, shot.dir, -3), stunFor: ShatterStunFor)
  else:
    w.mira[h].cracks[u][shot.side] = Crack(at: w.tick, dir: shot.dir)
    show w, MiraCrack, p, by = h, to = u, dir = shot.dir, amount = float32(shot.side)

# SPACE

proc swapShots(w: var World; h: HeroId; image: MaybeUnit) =
  ## Shots that follow one of them go on to the same place.
  for i in 0..<w.shots.top:
    if w.shots.place[i] in {New, Used}:
      if w.shots.items[i].homing == h: w.shots.items[i].homing = image
      elif w.shots.items[i].homing == image: w.shots.items[i].homing = h

proc turnFlight(w: var World; h: HeroId) =
  ## She flies on over there, a parachute's landing mark included.
  w.units[h].motion.start = -w.units[h].motion.start
  w.units[h].motion.goal = -w.units[h].motion.goal
  w.units[h].p = -w.units[h].p
  w.units[h].prev = w.units[h].p
  for i in 0..<w.zones.top:
    if w.zones.place[i] in {New, Used} and w.zones.items[i].kind == ItemParachuteSpot and
        w.zones.items[i].origin.unit == h:
      w.zones.items[i].p = -w.zones.items[i].p
  let p = w.units[h].p
  tell w, Event(kind: Teleported, unit: h, at: p)

proc glide(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let p = w.units[h].p
  let dir = direction(p, aim, w.units[h].face)
  let range = Heroes[Mira].abilities[Space].range * w.units[h].stats.space
  let far = w.dash(h, dir, range, GlideFor, origin = origin)
  show w, MiraGlide, p, by = h, dir = w.units[h].face, r = far

proc trade(w: var World; h: HeroId; aim: Point; origin: Origin): bool =
  ## With her image. False when it is too near or she may not arrive there: then
  ## she glides.
  let kind = w.units[h].motion.kind
  let isFlying = kind notin {MotionKind.Free, Carried}
  let goal = if isFlying: w.units[h].motion.goal else: w.units[h].p
  let image = w.imageOf(h)
  w.heroes[h].clearUntil = w.tick + ClearFor
  result = image != Nobody and not within(goal, -goal, TradeNear) and
    canArrive(-goal, w.units[h].team)
  if result:
    show w, MiraSwap, w.units[h].p, by = h, dir = w.units[h].face
    w.units[h].face = -w.units[h].face
    if isFlying: turnFlight w, h
    else: teleport w, h, -goal
    swapShots w, h, image
    show w, MiraSwap, w.units[h].p, by = h, dir = w.units[h].face, amount = 1
  elif kind != Tunnel and Root notin w.units[h].flags: glide w, h, aim, origin

proc castTrade*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  if w.trade(h, aim, origin):
    let time = int32(float32(TradeBackFor) * w.units[h].stats.space)
    openAgain w, h, Space, MiraTradeBack, time
    buff w, h, Buff(kind: MiraBack, by: h, until: w.tick + time, flags: {Hero2})

proc tradeBack*(w: var World; h: HeroId) =
  let aim = w.heroes[h].aim
  unbuff w, h, MiraBack
  discard w.trade(h, aim, Origin(unit: h, slot: Space, press: w.heroes[h].press[Space]))

# R

proc castFlip*(w: var World; h: HeroId; origin: Origin) =
  let armAt = w.tick + FlipWarnFor
  let p = w.units[h].p
  w.mira[h].flipAt = armAt
  for side in 0..1:
    w.mira[h].flips[side] = w.zone(Zone(kind: MiraFlip, origin: origin, affects: Everyone,
      p: if side == 0: p else: -p, r: Heroes[Mira].abilities[R].radius, armAt: armAt))
  buff w, h, Buff(kind: MiraFlip, by: h, until: armAt, flags: {Hero1})

func isUnder(p, q: Point; more: float32): bool =
  ## Whether a flip at `p` reaches `q` on either side.
  let r = Heroes[Mira].abilities[R].radius + more
  result = within(p, q, r) or within(-p, q, r)

func canFall(w: World; u: UnitId): bool =
  w.onField(u) and w.units[u].h > -0.3 and w.units[u].h < 1.25 and
    w.units[u].flags * {Air, Under, Untouchable} == {} and
    w.units[u].motion.kind in {MotionKind.Free, Dash, Knock} and
    canArrive(-w.units[u].p, w.units[u].team)

proc flipPeople(w: var World; h: HeroId; p: Point; origin: Origin): int =
  ## Friends too, but not herself. Says how many fall.
  result = 0
  for u in 0..<MaxHeroes:
    if u != h and w.canFall(u) and isUnder(p, w.units[u].p, 0.15) and w.mayMove(u, origin):
      show w, CoreFallIn, w.units[u].p, by = u, dir = w.units[u].face
      interrupt w, u
      tunnel w, u, HoleFor, IntoHole, origin
      inc result

proc flipArms*(w: var World; i: ZoneId) =
  ## Both sides at once, with the first of the two discs. The moon only drops
  ## through on her own half; on the enemy's it is kicked.
  let zone = w.zones.items[i]
  let h = asHero(zone.origin.unit)
  if w.zones.handle(i) != w.mira[h].flips[0]: return
  let ball = w.units[MoonPlace].p
  let team = w.units[h].team
  var count = w.flipPeople(h, zone.p, zone.origin)
  if w.isLooseMoon and isUnder(zone.p, ball, MoonRadius):
    inc count
    if distance(ball, Cores[team]) <= distance(ball, Cores[other(team)]): flipMoon w, h
    else: hurt w, Hit(origin: zone.origin, target: MoonPlace)
  for p in [zone.p, -zone.p]:
    show w, MiraTurn, p, by = h, r = zone.r, amount = float32(count)
  hole w, zone.p, FlipShutFor, FlipOpenFor, zone.origin
