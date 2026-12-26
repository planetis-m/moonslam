## Newt, professor of gravity: an apple that drags people along, a walk through
## the air, and a circle in which everyone falls upward first.

import ../../core/[points, pools, ticks]
import ../[arena, combat, defs, moon, motion, spawn, state]

const
  # Attack: every third one drops an apple
  FallEvery: int32 = 3
  FallAfter = ticks(0.55)
  FallRadius: float32 = 1.2
  FallPart: float32 = 0.5     ## of his power
  FallSlow: float32 = 0.3
  FallSlowFor = ticks(1)

  # Q
  AppleRoll = Damage(base: 51.2, ratio: 0.3)
  AppleReach: float32 = 5
  ApplePull: float32 = 3.5
  AppleEdge: float32 = 1.2    ## within that of its reach or middle it pulls less
  AppleFuseFor = ticks(0.5)
  AppleLeast: float32 = 10    ## what it rolls at least once it is lit
  AppleAirFor = ticks(0.6)
  AppleInward: float32 = 2.5
  AppleBounces: int32 = 3     ## that count; it bounces on and on

  # SPACE
  FloatFor = ticks(1.4)
  FloatUpFor = ticks(0.32)
  FloatDownFor = ticks(0.4)
  FloatHigh: float32 = 4
  FloatOverMoon: float32 = 2.2 ## higher
  FloatFastest: float32 = 24  ## down
  FloatRise: float32 = 0.34   ## a tick
  FloatSink: float32 = 0.2
  GhostFrom: float32 = 1.25   ## the height from which others pass below
  Muzzle: float32 = 1.1       ## height of a shot
  SinkShare: float32 = 0.8607 ## of a shot's height left a tick later: exp(-9 / 60)

  # R
  LiftFor = ticks(2)
  LiftLeast = ticks(0.5)      ## whoever comes later stays down
  LiftHigh: float32 = 3.4
  LiftSpeed: float32 = 8      ## height for each second of rising, up to `LiftHigh`
  LiftRiseLeast = ticks(0.15)
  LiftDownFor = ticks(0.33)
  LiftDrift: float32 = 0.35   ## seconds of the way they walked
  LiftDriftMost: float32 = 2.5
  LiftSpare = ticks(0.05)     ## until the zone ends, after the last has landed
  MoonFar: float32 = 12
  MoonOver: float32 = 5.5

# Attack. What he shoots in the air sinks to the height of other shots.

proc strikeNewt*(w: var World; h: HeroId; target: MaybeUnit; at: Point; origin: Origin) =
  ## Every third one on somebody also drops an apple on their head.
  swing w, h, target, at, origin
  for i in 0..<w.shots.top:
    if w.shots.place[i] == New and w.shots.items[i].kind == NewtPellet and
        w.shots.items[i].origin.press == origin.press:
      w.shots.items[i].h = Muzzle + w.units[h].h
  if target != Nobody:
    inc w.newt[h].hits
    if w.newt[h].hits >= FallEvery:
      w.newt[h].hits = 0
      add w, Zone(kind: NewtFall, origin: origin, p: w.placeIn(target, FallAfter),
        r: FallRadius, armAt: w.tick + FallAfter)

proc sink(w: var World; i: ShotId) =
  w.shots.items[i].h = Muzzle + (w.shots.items[i].h - Muzzle) * SinkShare

proc pelletFlies*(w: var World; i: ShotId) = sink w, i

proc fallArms*(w: var World; i: ZoneId; inside: Bits) =
  let zone = w.zones.items[i]
  let damage = w.units[zone.origin.unit].stats.power * FallPart * zone.origin.strength
  show w, NewtBonk, zone.p, by = zone.origin.unit, to = w.nearest(inside, zone.p), r = zone.r,
    amount = float32(inside.count)
  hurtAll w, inside, Hit(origin: zone.origin, kind: Basic, damage: damage,
    comesFrom: zone.p, secondary: true, slow: FallSlow, slowFor: FallSlowFor,
    slowAs: NewtFall)

# Q

func isUnlit(w: World; i: ShotId; h: HeroId): bool =
  ## Whether it is an apple of his that Q can still light.
  w.shots.place[i] in {New, Used} and w.shots.items[i].kind == NewtApple and
    w.shots.items[i].origin.unit == h and w.shots.items[i].fuse == Handle()

func timeLeft(shot: Shot): int32 = int32((shot.range - shot.flown) / (shot.speed * TickTime))

proc rollApple*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let p = w.units[h].p
  add w, Shot(kind: NewtApple, origin: origin, p: p, dir: direction(p, aim, w.units[h].face),
    h: Muzzle + w.units[h].h, r: Heroes[Newt].abilities[Q].width / 2,
    speed: Heroes[Newt].abilities[Q].speed, damage: w.damageOf(AppleRoll, origin),
    boom: w.slotDamage(origin), banks: true, pierces: true)

proc lightApple(w: var World; i: ShotId) =
  let apple = w.shots.items[i]
  if apple.fuse == Handle():
    w.shots.items[i].fuse = w.keep(Zone(kind: NewtBoom, origin: apple.origin, p: apple.p,
      r: AppleReach, armAt: w.tick + AppleFuseFor))
    w.shots.items[i].range = max(apple.range, apple.flown + AppleLeast)

proc lightApples*(w: var World; h: HeroId) =
  for i in 0..<w.shots.top:
    if w.isUnlit(i, h): lightApple w, i

proc watchApples(w: var World; h: HeroId) =
  ## Q again is open as long as there is an apple to light.
  var left: int32 = 0
  for i in 0..<w.shots.top:
    if w.isUnlit(i, h): left = max(left, timeLeft(w.shots.items[i]))
  w.units[h].look[2] = seconds(left)
  if left == 0 or w.heroes[h].where != Ground:
    if w.heroes[h].again[Q].again == NewtLight: closeAgain w, h, Q
  elif w.heroes[h].again[Q].again == NewtLight: w.heroes[h].again[Q].until = w.tick + left
  else: openAgain w, h, Q, NewtLight, left

proc appleFlies*(w: var World; i: ShotId) =
  ## Drags enemies along. Its fuse goes where it goes; `grown` is how much of it
  ## has burnt.
  sink w, i
  let apple = w.shots.items[i]
  if w.zones.has(apple.fuse):
    let z = apple.fuse.index
    w.zones.items[z].p = apple.p
    w.zones.items[z].origin = apple.origin
    w.zones.items[z].team = apple.team
    let left = w.zones.items[z].armAt - w.tick
    w.shots.items[i].grown = 1 - float32(left) / float32(AppleFuseFor)
  var isNear = false
  let near = w.reached(apple.p, AppleReach, apple.team)
  for u in near:
    if u.isHero:
      let far = distance(w.units[u].p, apple.p)
      let pull = min(1'f32, min(AppleReach - far, far) / AppleEdge)
      if pull > 0 and w.isLow(u): drag w, u, apple.p, ApplePull * pull, apple.origin
      isNear = true
  if isNear and timeLeft(apple) < AppleFuseFor: lightApple w, i

proc appleBounces*(w: var World; i: ShotId) =
  w.shots.items[i].bounces = min(w.shots.items[i].bounces, AppleBounces)

proc appleEnds*(w: var World; i: ShotId) = finish w.zones, w.shots.items[i].fuse

proc burst(w: var World; i: ShotId; inside: Bits) =
  let apple = w.shots.items[i]
  let bonus = bankBonus(apple)
  show w, NewtBurst, apple.p, by = apple.origin.unit, dir = apple.dir, r = AppleReach,
    amount = bonus
  for u in inside:
    let p = w.units[u].p
    let inward = clamp(distance(p, apple.p) - 1, 0, AppleInward)
    hurt w, Hit(origin: apple.origin, target: u, damage: apple.boom, bonus: bonus,
      comesFrom: apple.p, shot: w.shots.handle(i), airFor: AppleAirFor,
      throw: direction(p, apple.p, w.units[u].face) * inward)
  stopShot w, i, Struck

proc fuseArms*(w: var World; i: ZoneId; inside: Bits) =
  ## The apple bursts.
  let fuse = w.zones.handle(i)
  for s in 0..<w.shots.top:
    if w.shots.place[s] == Used and w.shots.items[s].fuse == fuse: burst w, s, inside

# SPACE

proc startFloat*(w: var World; h: HeroId) =
  let time = int32(float32(FloatFor) * w.units[h].stats.space + 0.5)
  w.newt[h].floats = true
  w.newt[h].floatSince = w.tick
  w.newt[h].floatUntil = w.tick + time
  w.newt[h].downFor = 0
  buff w, h, Buff(kind: NewtFloat, by: h, until: w.tick + time, flags: {Hero1})
  show w, NewtFloat, w.units[h].p, by = h, amount = seconds(time)

proc endFloat(w: var World; h: HeroId) =
  w.newt[h].floats = false
  w.units[h].look[0] = 0
  unbuff w, h, NewtFloat
  unbuff w, h, NewtOver

proc comeDown(w: var World; h: HeroId; left: int32) =
  ## To where he is, or in a leap to where there is room.
  let p = w.units[h].p
  if w.newt[h].downFor == 0:
    w.newt[h].downFor = left
    w.newt[h].top = w.units[h].h
  let gone = 1 - float32(left) / float32(w.newt[h].downFor)
  if w.hasRoom(p, w.units[h].r, w.units[h].team):
    w.units[h].h = w.newt[h].top * (1 - gone * gone)
  else:
    unbuff w, h, NewtOver
    leap w, h, offset(p, w.units[h].v, seconds(left)), left, 0

proc stepFloat(w: var World; h: HeroId) =
  ## He walks as always; only his height is special.
  if w.units[h].motion.kind == Leap: return # on his way down
  let left = w.newt[h].floatUntil - w.tick
  if left <= 0:
    endFloat w, h
    w.units[h].h = 0
    show w, NewtLand, w.units[h].p, by = h
    return
  let age = float32(w.tick - w.newt[h].floatSince)
  let need = max(FloatDownFor, int32(w.units[h].h * 2 / (FloatFastest * TickTime)))
  w.units[h].look[0] = age / (age + float32(left))
  if w.newt[h].downFor > 0 or left <= need: comeDown w, h, left
  else:
    var high = FloatHigh
    if w.moonBlocks:
      high += FloatOverMoon *
        smooth(1 - distance(w.units[h].p, w.units[MoonPlace].p) / 4.5)
    high *= smooth(age / float32(FloatUpFor))
    w.units[h].h += clamp(high - w.units[h].h, -FloatSink, FloatRise)
    if w.units[h].h > GhostFrom and Ghost notin w.units[h].flags:
      buff w, h, Buff(kind: NewtOver, by: h, until: w.newt[h].floatUntil, flags: {Ghost})

# R

proc letGoOfAll*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let armAt = w.tick + Heroes[Newt].abilities[R].later
  w.newt[h].lifted.len = 0
  w.newt[h].dropped = false
  add w, Zone(kind: NewtLetGo, origin: origin, p: aim, r: Heroes[Newt].abilities[R].radius,
    armAt: armAt, until: armAt + LiftFor + LiftSpare, every: 1)

func fallBlow(w: World; origin: Origin; u: UnitId): Hit =
  Hit(origin: origin, target: u, damage: w.slotDamage(origin), comesFrom: w.units[u].p)

func isLifted(w: World; h: HeroId; u: UnitId): bool =
  result = false
  for n in 0..<w.newt[h].lifted.len:
    if w.newt[h].lifted.items[n].unit == u: return true

proc lift(w: var World; h: HeroId; u: UnitId; time: int32; origin: Origin) =
  ## Up, until `letFall` turns them around. Whoever withstands it isn't asked
  ## again.
  let v = w.units[u].v
  let away = v * min(LiftDrift, LiftDriftMost / max(1e-6'f32, v.length))
  var one = Lifted(unit: u)
  if w.throwUp(u, time, origin, away, LiftFor):
    one.until = w.units[u].airUntil
    let rise = one.until - w.tick - LiftDownFor
    one.falls = rise <= 0
    if rise > 0:
      let up = max(LiftRiseLeast, rise)
      w.units[u].motion.until = w.tick + up * 2
      w.units[u].motion.peak = min(LiftHigh, seconds(up) * LiftSpeed) -
        w.units[u].motion.startH / 2
  add w.newt[h].lifted, one

proc letFall(w: var World; h: HeroId; n, zone: int; origin: Origin) =
  ## Turns one of them downward in time, and hurts them once they are down.
  let one = w.newt[h].lifted.items[n]
  let u = one.unit
  if one.until == 0: return
  let until = w.units[u].airUntil
  if not w.onField(u): w.newt[h].lifted.items[n].until = 0
  elif w.tick < until:
    w.newt[h].lifted.items[n].until = until
    w.zones.items[zone].until = max(w.zones.items[zone].until, until + LiftSpare)
    if not one.falls and until - w.tick <= LiftDownFor:
      w.newt[h].lifted.items[n].falls = true
      takeOff w, u, Motion(kind: Knock, eases: true, goal: w.units[u].p,
        peak: w.units[u].h / 4, until: until)
  else:
    w.newt[h].lifted.items[n].until = 0
    show w, NewtSlam, w.units[u].p, by = h, to = u, r = w.units[u].r * 2
    let blow = w.fallBlow(origin, u)
    hurt w, blow

proc liftTicks*(w: var World; i: ZoneId; inside: Bits) =
  let origin = w.zones.items[i].origin
  let h = asHero(origin.unit)
  let left = w.zones.items[i].armAt + LiftFor - w.tick
  if left >= LiftLeast:
    for u in inside:
      if u.isHero and not w.isLifted(h, u): lift w, h, u, left, origin
  for n in 0..<w.newt[h].lifted.len: letFall w, h, n, i, origin
  if left <= 0 and not w.newt[h].dropped:
    w.newt[h].dropped = true
    for u in inside:
      if u >= MaxHeroes and u != MoonPlace:
        let blow = w.fallBlow(origin, u)
        hurt w, blow

proc liftArms*(w: var World; i: ZoneId; inside: Bits) =
  ## The moon flies nearer to the enemy's core, or where the glove points.
  let h = asHero(w.zones.items[i].origin.unit)
  if MoonPlace in inside:
    let core = Cores[other(w.units[h].team)]
    let dir = w.gloveDir(h, direction(w.units[MoonPlace].p, core))
    discard w.throwMoon(h, dir, MoonFar, LiftFor, MoonOver)
  liftTicks w, i, inside

# All of him

proc tickNewt*(w: var World; h: HeroId) =
  if w.newt[h].floats: stepFloat w, h
  watchApples w, h
  w.units[h].look[1] = float32(w.newt[h].hits)

proc cancelNewt*(w: var World; h: HeroId; cut: Cut) =
  ## A stun doesn't end the float, a throw does. What he has thrown goes on
  ## without him.
  if w.newt[h].floats and
      (cut != Held or w.units[h].motion.kind notin {MotionKind.Free, Leap}):
    endFloat w, h
