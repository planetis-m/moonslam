## Moss, the garden that walks: heals friends, blocks the way.
##
## `look` holds how near the next flower is, how many there are, and how much of
## the spin is left.

import std/math
import ../../core/[points, pools, ticks]
import ../[arena, combat, defs, moon, motion, spawn, state]

const
  FlowerEvery: float32 = 9    ## meters
  FlowerFor = ticks(20)
  FlowerOpensFor = ticks(0.4)
  FlowerWiltsFor = ticks(0.5)
  FlowerTick = ticks(0.1)
  FlowerRadius: float32 = 1.5
  FlowerHeal: float32 = 30
  FlowerPart: float32 = 0.03  ## of the friend's health
  FlowerLight: float32 = 3
  FlowerLitFor: float32 = 1   ## seconds after an enemy has stood on it
  SeedRadius: float32 = 0.7
  TieFor = ticks(0.7)
  HedgeGrowsFor = ticks(0.35)
  HedgeRunsFor: float32 = 39  ## ticks until the ends sprout
  HedgePiece: float32 = 7.5
  HedgeLeast: float32 = 1.5   ## no shorter piece at the edge
  HedgeFor = ticks(6)
  HedgePush: float32 = 0.35   ## a tick, at most
  HedgeCrushed: float32 = 0.5 ## how deep the moon must be in it
  SpinFar: float32 = 9
  SpinFor: float32 = 30       ## ticks
  SpinLeast = ticks(0.1)
  SpinNear: float32 = 0.2
  SpinAside: float32 = 3
  SpinAsideFor = ticks(0.35)
  SpinBack: float32 = 1.6     ## off the moon
  SpinBackFor = ticks(0.25)

# Flowers

proc wilt(w: var World; h: HeroId; i: int) =
  let flower = w.moss[h].flowers.items[i]
  if w.zones.has(flower):
    w.zones.items[flower.index].until =
      min(w.zones.items[flower.index].until, w.tick + FlowerWiltsFor)
  remove w.moss[h].flowers, i

proc plant(w: var World; h: HeroId) =
  ## A flower here, unless another is close. Of too many the oldest wilts.
  let p = w.units[h].p
  var oldest = 0
  for i in 0..<w.moss[h].flowers.len:
    let at = w.moss[h].flowers.items[i].index
    if within(w.zones.items[at].p, p, FlowerRadius * 2): return
    if w.zones.items[at].bornAt <
        w.zones.items[w.moss[h].flowers.items[oldest].index].bornAt:
      oldest = i
  if w.moss[h].flowers.len == len(w.moss[h].flowers.items): wilt w, h, oldest
  let opens = w.tick + FlowerOpensFor
  let flower = w.zone(Zone(kind: MossFlower, affects: Everyone, origin: Origin(unit: h), p: p,
    r: FlowerRadius, armAt: opens, until: opens + FlowerFor, every: FlowerTick))
  add w.moss[h].flowers, flower
  w.moss[h].walked = 0

proc garden(w: var World; h: HeroId) =
  for i in countdown(w.moss[h].flowers.len - 1, 0):
    let flower = w.moss[h].flowers.items[i]
    if not w.zones.has(flower): remove w.moss[h].flowers, i
  let p = w.units[h].p
  if not w.onField(h):
    for i in countdown(w.moss[h].flowers.len - 1, 0): wilt w, h, i
    w.moss[h].walked = 0
  elif w.units[h].motion.kind == Free:
    let far = distance(p, w.moss[h].at)
    # Further than that he has not walked.
    if far < 0.5: w.moss[h].walked += far
    if w.moss[h].walked >= FlowerEvery: plant w, h
  w.moss[h].at = p
  w.units[h].look[0] = min(1'f32, w.moss[h].walked / FlowerEvery)
  w.units[h].look[1] = float32(w.moss[h].flowers.len)

proc flowerTicks*(w: var World; i: ZoneId; inside: Bits) =
  ## Heals the first friend on it, or shows that an enemy stands there: `look`
  ## is for how many seconds it still does.
  let zone = w.zones.items[i]
  let h = zone.origin.unit
  var hasFoe = false
  for u in 0..<MaxHeroes:
    if u in inside:
      if w.units[u].team != zone.team: hasFoe = true
      elif u != h and w.units[u].hp < w.units[u].stats.maxHp - 1:
        let before = w.units[u].hp
        heal w, h, u, FlowerHeal + FlowerPart * w.units[u].stats.maxHp
        show w, MossBloom, zone.p, by = h, to = u, amount = w.units[u].hp - before
        finish w.zones, w.zones.handle(i)
        return
  if hasFoe:
    if zone.look == 0: show w, MossAlarm, zone.p, by = h, r = zone.r
    w.zones.items[i].look = FlowerLitFor
  else: w.zones.items[i].look = max(0'f32, zone.look - seconds(FlowerTick))
  if w.zones.items[i].look > 0:
    light w, Light(owner: h, p: zone.p, r: FlowerLight, until: w.tick + FlowerTick + 1)

# Q

proc castSeed*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let p = w.units[h].p
  let damage = w.slotDamage(origin)
  shoot w, Shot(kind: MossSeed, origin: origin, p: p, dir: direction(p, aim, w.units[h].face),
    r: SeedRadius, speed: BankSpeed, damage: damage, heal: damage, rootFor: TieFor, banks: true)

proc seedHits*(w: var World; i: ShotId; u: UnitId) =
  ## It has tied down an enemy.
  let by = w.shots.items[i].origin.unit
  let held = w.buffOf(u, Rooted, by)
  if held >= 0:
    show w, MossBramble, w.units[u].p, by = by, to = u,
      amount = seconds(w.units[u].buffs.items[held].until - w.tick)

proc seedMeets*(w: var World; i: ShotId; friend: UnitId) =
  let by = w.shots.items[i].origin.unit
  let before = w.units[friend].hp
  heal w, by, friend, w.shots.items[i].heal * (1 + bankBonus(w.shots.items[i]))
  let gain = w.units[friend].hp - before
  if gain >= 1:
    show w, MossMend, w.units[friend].p, by = by, to = friend, dir = w.shots.items[i].dir,
      amount = gain

# SPACE

proc castSpin*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let p = w.units[h].p
  let space = w.units[h].stats.space
  let time = int32(SpinFor * space)
  let past: set[Past] = if w.isLooseMoon: {TheMoon} else: {}
  let far = w.dash(h, direction(p, aim, w.units[h].face), SpinFar * space, time, past = past,
    origin = origin)
  w.units[h].motion.until = w.tick +
    max(SpinLeast, int32(SpinFor * far / SpinFar + 0.5))
  w.units[h].actFor = time
  w.moss[h].spinWay = w.units[h].face
  w.moss[h].spinSince = w.tick
  w.moss[h].spinUntil = w.tick + time
  w.moss[h].spinHits = Bits(0)
  w.moss[h].spinKicked = false
  buff w, h, Buff(kind: MossSpin, by: h, until: w.tick + time, flags: {Reflect, Hero1})
  show w, MossSpin, p, by = h, dir = w.units[h].face, r = far, amount = seconds(time)

proc stopSpin(w: var World; h: HeroId) =
  w.moss[h].spinUntil = 0
  w.units[h].look[2] = 0
  unbuff w, h, MossSpin

proc bonk(w: var World; h: HeroId) =
  ## Knocks everybody he meets aside, once.
  let origin = Origin(unit: h, slot: Space, press: w.heroes[h].press[Space])
  let p = w.units[h].p
  let way = w.moss[h].spinWay
  var met = w.reached(p, w.units[h].r + SpinNear, w.units[h].team)
  excl met, MoonPlace
  for u in met:
    if u notin w.moss[h].spinHits:
      incl w.moss[h].spinHits, u
      if w.hurt(Hit(origin: origin, target: u, damage: w.slotDamage(origin), comesFrom: p)):
        let side: float32 = if relative(p, way, w.units[u].p).side < 0: -1 else: 1
        let aside = normalized(perpendicular(way) * side + way * 0.4)
        shove w, u, aside * SpinAside, SpinAsideFor, origin
        show w, MossBonk, w.units[u].p, by = h, to = u, dir = aside

proc save(w: var World; h: HeroId) =
  ## Sends the moon back at least as fast as it came.
  let ball = w.units[MoonPlace].p
  let v = w.units[MoonPlace].v
  let team = w.units[h].team
  let speed = v.length
  let goal = direction(ball, Cores[other(team)])
  let hasGlove = Glove in w.heroes[h].has
  let push = w.gloveDir(h, direction(w.units[h].p, ball, w.units[h].face))
  let plain = w.kicked(team, push, KickAbility)
  let wanted = max(speed, plain.dot(push))
  var dir = push
  var power = KickAbility
  var best = if hasGlove: -Far else: plain.dot(goal)
  # Along the push, or straight back: whichever brings it nearer the goal.
  for i in 0..1:
    if i == 0 or (speed >= 1 and not hasGlove):
      let way = if i == 0: push else: v * (-1 / speed)
      let change = way * wanted - v
      let toward = normalized(change, way)
      let needs = change.length / max(0.1'f32, 1 - v.dot(toward) / MoonWeight)
      let gain = w.kicked(team, toward, needs).dot(goal)
      if gain > best + 0.01:
        best = gain
        dir = toward
        power = needs
  if w.kickMoon(h, dir, power):
    let now = w.units[MoonPlace].v
    show w, MossSave, offset(ball, direction(ball, w.units[h].p), MoonRadius), by = h,
      dir = normalized(now, dir), amount = now.length

proc spin(w: var World; h: HeroId) =
  let left = w.moss[h].spinUntil - w.tick
  if left <= 0:
    if w.moss[h].spinUntil > 0: stopSpin w, h
    return
  w.units[h].look[2] = float32(left) / float32(w.moss[h].spinUntil - w.moss[h].spinSince)
  bonk w, h
  if not w.isLooseMoon: return
  let p = w.units[h].p
  let ball = w.units[MoonPlace].p
  let near = w.units[h].r + MoonRadius
  let toBall = direction(p, ball, w.moss[h].spinWay)
  if w.moss[h].spinKicked:
    # Around it, not through it.
    let deep = near - distance(p, ball)
    if deep > 0 and w.units[h].motion.kind != Free: shift w, h, -toBall * min(0.35'f32, deep)
  elif within(w.placeIn(h, 1), offset(ball, w.units[MoonPlace].v, TickTime), near + 0.25):
    w.moss[h].spinKicked = true
    save w, h
    if toBall.dot(w.moss[h].spinWay) > 0.5:
      let far = w.slideLength(h, p, -toBall, SpinBack)
      takeOff w, h, Motion(kind: Knock, eases: true, goal: offset(p, -toBall, far),
        until: w.tick + SpinBackFor)

# R

proc startHedge*(w: var World; h: HeroId; aim: Point) =
  w.moss[h].way = direction(w.units[h].p, aim, w.units[h].face)

proc castHedge*(w: var World; h: HeroId) =
  ## From edge to edge. All pieces are there at once, but they begin to grow at
  ## `bornAt`, the outer ones later, and stand from `solidAt` on.
  let p = w.units[h].p
  let way = w.moss[h].way
  let rooms = [edgeDistance(p, way, 0), edgeDistance(p, -way, 0)]
  let longest = max(rooms[0], rooms[1])
  let count = max(2'f32, floor(longest / HedgePiece + 0.5))
  let piece = longest / count
  let step = HedgeRunsFor / count
  for side in 0..1:
    let dir = if side == 0: way else: -way
    var at: float32 = 0
    var born = float32(w.tick)
    while at < rooms[side] - 0.01:
      let first = at
      at += piece
      if rooms[side] - at < HedgeLeast: at = rooms[side]
      let solidAt = int32(born + step + 0.5) + HedgeGrowsFor
      let wall = w.wall(Wall(kind: MossHedge, owner: h, a: offset(p, dir, first),
        b: offset(p, dir, at), solidAt: solidAt, until: solidAt + HedgeFor))
      if w.walls.has(wall): w.walls.items[wall.index].bornAt = int32(born + 0.5)
      born += step
  show w, MossHedge, p, by = h, dir = way, amount = piece / step * float32(TickRate)

func isParted(w: World; wall: Wall; u: UnitId): bool =
  ## Whether a growing piece pushes `u` aside. Who comes down on it later is
  ## moved by `turn.slideOut`.
  result = touchesWall(wall, w.units[u].p, w.units[u].r)
  if result:
    if u == MoonPlace: result = w.isLooseMoon and w.units[u].h < 1
    else:
      result = wall.stops(w.units[u].team) and w.onField(u) and
        w.units[u].motion.kind == Free and Ghost notin w.units[u].flags

proc part(w: var World; i: WallId) =
  ## Gently, so that they stand beside it once it is solid.
  let wall = w.walls.items[i]
  for u in 0..MoonPlace:
    if w.isParted(wall, u):
      let r = w.units[u].r
      let across = (w.units[u].p - wall.a).dot(wall.normal)
      let side = if across < 0: -wall.normal else: wall.normal
      let far = (wall.half + r + Touch - abs(across)) / float32(wall.solidAt - w.tick)
      let q = offset(w.units[u].p, side, clamp(far, 0, HedgePush))
      if u != MoonPlace:
        w.units[u].p = q
        pushOut w, u
      elif hasRoom(q, r - 0.15, true): w.units[u].p = q

func isTrampled(w: World; wall: Wall): bool =
  ## Whether the moon has come down on it, or has no room beside it.
  result = false
  if w.isLooseMoon and w.units[MoonPlace].h < 1:
    let p = w.units[MoonPlace].p
    result = touchesWall(wall, p, MoonRadius - HedgeCrushed) or
      (touchesWall(wall, p, MoonRadius + 0.05) and not hasRoom(p, MoonRadius - 0.2, true))

proc hedge(w: var World; h: HeroId) =
  for i in 0..<w.walls.top:
    if w.walls.place[i] == Used and w.walls.items[i].owner == h and
        w.tick >= w.walls.items[i].bornAt:
      if w.tick < w.walls.items[i].solidAt: part w, i
      # The moon already bounces at the beginning of the tick `solidAt`.
      if w.tick >= w.walls.items[i].solidAt - 1 and w.isTrampled(w.walls.items[i]):
        let wall = w.walls.items[i]
        w.walls.place[i] = Done
        show w, MossTrample, nearestOnSegment(wall.a, wall.b, w.units[MoonPlace].p), by = h,
          dir = wall.normal, r = distance(wall.a, wall.b) / 2

# Every tick

proc tickMoss*(w: var World; h: HeroId) =
  garden w, h
  spin w, h
  hedge w, h

proc cancelMoss*(w: var World; h: HeroId) = stopSpin w, h
  ## A hedge stays when he is gone, and flowers wilt; see `garden`.
