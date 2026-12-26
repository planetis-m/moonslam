## Laika, first in orbit: satellites, and a jetpack.
##
## `look[0]` is how many satellites she has. A satellite's `look` holds for how
## many seconds it is still charged, where it is on its line, how long that is,
## and in how many seconds it is gone.

import std/math
import ../../core/[points, pools, ticks]
import ../[arena, combat, defs, moon, motion, passives, spawn, state]

const
  Radius: float32 = 2.6
  FlyHeight: float32 = 3.5
  LaunchHeight: float32 = 1.4
  FlySpeed: float32 = 20
  FlyFor = ticks(20)
  FlyTurn: float32 = 4        ## where it slows down at the ends
  FlySight: float32 = 7
  LampFade: float32 = 0.1101  ## 1 - exp(-7 / 60)
  GrowFade: float32 = 0.2081  ## 1 - exp(-14 / 60)
  MostSatellites = 3          ## without copies
  ChargeNear: float32 = 3     ## flying over her
  ChargeFor = ticks(6)
  ChargeBonus: float32 = 0.6
  ChargeRadius: float32 = 3.4
  StruckFor = ticks(0.5)      ## over the same unit counts as one passage
  LineEnd: float32 = 0.6
  LeaveFor = ticks(0.7)
  OverMoon: float32 = MoonRadius * 2 + 1.2 - FlyHeight
  OverLighthouse: float32 = 5
  OverCore: float32 = 6.5
  TowPower: float32 = 11      ## the kick that a passing satellite gives the moon
  TowNear: float32 = MoonRadius + 1.6
  JetFar: float32 = 8
  JetFor = ticks(0.42)
  JetPeak: float32 = 3
  ScorchHalf: float32 = 1.1
  ScorchFor = ticks(2.5)
  ScorchEvery = ticks(0.25)
  CrashRadius: float32 = 5
  CrashAfter = ticks(1.4)
  CrashEvery = ticks(0.15)    ## from one satellite to the next
  CrashOthers: float32 = 0.6  ## of the first one's damage
  DiveArc: float32 = 10
  FallFar: float32 = 16       ## from where one falls when she has none
  FallHeight: float32 = 45

# The line

func placeAt(s: Satellite; clock: float32): float32 =
  ## How far along its line it is after `clock` seconds.
  let n = clock mod (s.pass * 2)
  let r = if n < s.pass: n else: s.pass * 2 - n
  let pace = s.speed / s.turn
  let bend = Pi / 2 / pace
  if r < bend: result = s.turn * (1 - cos(pace * r))
  elif r > s.pass - bend: result = s.length - s.turn * (1 - cos(pace * (s.pass - r)))
  else: result = s.turn + s.speed * (r - bend)

func timeAt(s: Satellite; place: float32): float32 =
  ## When it first passes `place`.
  func bent(s: Satellite; far: float32): float32 =
    arccos(clamp(1 - far / s.turn, -1, 1)) * s.turn / s.speed
  if place < s.turn: result = s.bent(place)
  elif place > s.length - s.turn: result = s.pass - s.bent(s.length - place)
  else: result = Pi / 2 * s.turn / s.speed + (place - s.turn) / s.speed

func spotIn(s: Satellite; time: float32): Point =
  offset(s.start, s.dir, s.placeAt(s.clock + time))

func climb(p, dir, thing: Point; r, more: float32): float32 =
  let at = relative(p, dir, thing)
  result = 0
  if more > 0:
    result = more * smooth((r + 2.5 - abs(at.side)) / 1.5) *
      smooth(1 - (abs(at.along) - r) / (more * 2.4))

func heightAt(w: World; p, dir: Point): float32 =
  ## Over the moon, lighthouses and cores.
  result = 0
  if w.units[MoonPlace].alive:
    let more = OverMoon * smooth(1 - w.units[MoonPlace].h / 5)
    result = climb(p, dir, w.units[MoonPlace].p, MoonRadius, more)
  for u in FirstBuilding..<CrabPlace:
    if w.units[u].alive:
      let more = if w.units[u].kind == CoreUnit: OverCore else: OverLighthouse
      result = max(result, climb(p, dir, w.units[u].p, w.units[u].r, more))
  result += FlyHeight

func flying(w: World; h: HeroId): Bits =
  ## The props that are her satellites, but for copies and those that leave.
  result = Bits(0)
  for i in 0..<w.props.top:
    if w.props.place[i] in {New, Used} and w.props.items[i].kind == LaikaSputnik and
        w.props.items[i].owner == h and not w.props.items[i].satellite.dives and
        w.props.items[i].until - w.tick > LeaveFor:
      incl result, i

proc launch(w: var World; h: HeroId; aim, at: Point; height: float32; origin: Origin): Handle =
  ## On the line through her toward `aim`, from edge to edge.
  let p = w.units[h].p
  let dir = direction(p, aim, w.units[h].face)
  let behind = edgeDistance(p, -dir, LineEnd)
  let length = max(2'f32, behind + edgeDistance(p, dir, LineEnd))
  let turn = min(FlyTurn, length / 2)
  let way = length + (Pi - 2) * turn
  let speed = min(FlySpeed, way / 1.2)
  var s = Satellite(start: offset(p, dir, -behind), dir: dir, length: length, speed: speed,
    turn: turn, pass: way / speed, rise: 6, isNear: true, origin: origin)
  s.clock = s.timeAt(behind)
  for u in 0..<MaxUnits: s.struckAt[u] = Never
  var kind = LaikaSputnik
  var time = FlyFor
  if origin.isCopy:
    # There and back once.
    kind = LaikaEcho
    time = int32((s.pass * 2 - s.clock) * float32(TickRate))
  result = w.keep(Prop(kind: kind, owner: h, until: w.tick + time + LeaveFor, sight: FlySight,
    satellite: s), Unit(p: at, h: height, r: Radius, face: dir))

# Attack

proc rayFlies*(w: var World; i: ShotId) =
  ## It pierces, and widens on its way.
  if w.shots.items[i].flown == 0:
    w.shots.items[i].homing = Nobody
    w.shots.items[i].pierces = true
    w.shots.items[i].range -= 1
  w.shots.items[i].r = 0.6 + 0.12 * min(6.3'f32, w.shots.items[i].flown)

# Q

proc castSputnik*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let others = w.flying(h)
  if not origin.isCopy and others.count >= MostSatellites:
    var oldest = -1
    for i in others:
      if oldest < 0 or w.props.items[i].bornAt < w.props.items[oldest].bornAt: oldest = i
    w.props.items[oldest].until = w.tick + LeaveFor
  let p = w.units[h].p
  let one = w.launch(h, aim, p, LaunchHeight, origin)
  if w.props.has(one):
    show w, LaikaLaunch, p, by = h, to = unitOf(one), dir = w.units[unitOf(one)].face

proc fetch(w: var World; h: HeroId; i: PropId; dir: Point) =
  ## Over her it is charged, once each time.
  let u = FirstProp + i
  let isNear = w.onField(h) and within(w.units[h].p, w.units[u].p, ChargeNear)
  if isNear and not w.props.items[i].satellite.isNear:
    buff w, u, Buff(kind: LaikaCharge, by: h, until: w.tick + ChargeFor, flags: {Hero1})
    show w, LaikaFetch, w.units[h].p, by = h, to = u, dir = dir, h = w.units[u].h
  w.props.items[i].satellite.isNear = isNear

proc zap(w: var World; h: HeroId; i: PropId; pass: int32; dir: Point) =
  ## Hits everybody below, once a passage.
  let u = FirstProp + i
  let p = w.units[u].p
  let origin = w.props.items[i].satellite.origin
  let isCharged = w.hasBuff(u, LaikaCharge)
  var bonus: float32 = if isCharged: ChargeBonus else: 0
  if Superball in w.heroes[h].has: bonus += SuperballMore * float32(min(SuperballBounces, pass))
  var below = w.inside(Zone(team: w.units[u].team, p: p, r: w.units[u].r, hitsAir: true))
  excl below, MoonPlace
  for foe in below:
    let isNew = w.tick - w.props.items[i].satellite.struckAt[foe] > StruckFor
    w.props.items[i].satellite.struckAt[foe] = w.tick
    if isNew:
      # From above it doesn't show her, and things don't count as a fight.
      let revealUntil = w.units[h].revealUntil
      let foughtAt = w.units[h].foughtAt
      let lands = w.hurt(Hit(origin: origin, target: foe, damage: w.slotDamage(origin),
        bonus: bonus, secondary: pass > 0 or origin.isCopy,
        comesFrom: offset(w.units[foe].p, dir, -3)))
      w.units[h].revealUntil = revealUntil
      if foe >= MaxHeroes: w.units[h].foughtAt = foughtAt
      if lands:
        let amount: float32 = if isCharged: 1 else: 0
        show w, LaikaZap, p, by = h, to = foe, dir = dir, r = w.units[u].r, h = w.units[u].h,
          amount = amount

proc tow(w: var World; h: HeroId; i: PropId; pass: int32; dir: Point) =
  ## Drags the moon along, once a passage, but doesn't stop one that already
  ## leaves her core.
  let u = FirstProp + i
  let ball = w.units[MoonPlace].p
  if w.isLooseMoon and not w.props.items[i].satellite.origin.isCopy and
      w.props.items[i].satellite.towedPass != pass and within(ball, w.units[u].p, TowNear):
    let way = if w.onField(h): w.gloveDir(h, dir) else: dir
    let home = direction(ball, Cores[w.units[h].team], dir)
    let spoils = way.dot(home) > 0 and w.units[MoonPlace].v.dot(home) < 0
    if not spoils and w.kickMoon(h, way, TowPower):
      w.props.items[i].satellite.towedPass = pass
      show w, LaikaTow, ball, by = h, to = u, dir = way, h = w.units[u].h

proc orbit(w: var World; h: HeroId; i: PropId) =
  let u = FirstProp + i
  w.props.items[i].satellite.clock += TickTime
  let s = w.props.items[i].satellite
  let pass = int32(s.clock / s.pass)
  let dir = if pass mod 2 == 1: -s.dir else: s.dir
  let time = w.props.items[i].until - w.tick
  let stays = time > LeaveFor
  let charge = w.buffOf(u, LaikaCharge)
  w.units[u].p = s.spotIn(0)
  var rise = s.rise
  if stays:
    let more = w.heightAt(s.spotIn(0.2), s.dir) - w.units[u].h
    rise = min(14'f32, rise + (more * 90 - rise * 19) * TickTime)
  else: rise += 90 * TickTime
  w.props.items[i].satellite.rise = rise
  w.units[u].h += rise * TickTime
  let r = if charge >= 0: ChargeRadius else: Radius
  w.units[u].r += (r - w.units[u].r) * GrowFade
  if stays:
    fetch w, h, i, dir
    zap w, h, i, pass, dir
    tow w, h, i, pass, dir
  else: w.props.items[i].sight = 0
  let left = if charge >= 0: seconds(w.units[u].buffs.items[charge].until - w.tick) else: 0'f32
  w.units[u].look = [left, s.placeAt(s.clock), s.length, seconds(time)]

# R

proc dive(w: var World; i: int; goal: Point; time: int32; arc: float32) =
  ## Sends it down on `goal`.
  let u = asUnit(FirstProp + i)
  let s = w.props.items[i].satellite
  w.props.items[i].satellite.dives = true
  w.props.items[i].satellite.diveSince = w.tick
  w.props.items[i].satellite.diveUntil = w.tick + time
  w.props.items[i].satellite.diveFrom = w.units[u].p
  w.props.items[i].satellite.diveV = (s.spotIn(TickTime) - s.spotIn(0)) * float32(TickRate)
  w.props.items[i].satellite.diveTo = goal
  w.props.items[i].satellite.diveH = w.units[u].h
  w.props.items[i].satellite.diveRise = s.rise
  w.props.items[i].satellite.diveArc = arc
  w.props.items[i].until = w.tick + time + 1 # it is still there when it crashes
  buff w, u, Buff(kind: LaikaHome, until: w.props.items[i].until, flags: {Hero3})

proc fall(w: var World; i: PropId) =
  ## From its line it bends down onto the spot.
  let u = FirstProp + i
  let s = w.props.items[i].satellite
  let time = seconds(s.diveUntil - s.diveSince)
  let a = min(1'f32, float32(w.tick - s.diveSince) / float32(s.diveUntil - s.diveSince))
  let left = 1 - a
  let swing = a * left * left * time
  w.units[u].p = lerp(s.diveFrom, s.diveTo, smooth(a)) + s.diveV * swing +
    (s.diveTo - s.diveFrom) * (-0.5 * a * a * left)
  w.units[u].h = s.diveH * (1 - a * a * a) + s.diveRise * swing +
    s.diveArc * 6.75 * a * a * left
  w.units[u].look[3] = seconds(s.diveUntil - w.tick)

proc satelliteTicks*(w: var World; i: PropId) =
  let u = FirstProp + i
  if w.props.items[i].satellite.dives: fall w, i
  else: orbit w, w.props.items[i].owner, i
  let lamp = if w.isNight: w.props.items[i].sight else: 0'f32
  let lit = w.props.items[i].satellite.lamp
  w.props.items[i].satellite.lamp = lit + (lamp - lit) * LampFade
  # It has its own light, so it is the owner here.
  if lit > 0.2:
    light w, Light(kind: Sputnik, owner: u, unit: u, r: lit, until: w.tick + 2)

proc castHome*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  ## The nearest first. If there is none, one falls from the sky.
  var left = w.flying(h)
  let count = int32(max(1, left.count))
  if left.isEmpty:
    let start = offset(aim, direction(w.units[h].p, aim, w.units[h].face), -FallFar)
    let one = w.launch(h, aim, start, FallHeight, origin)
    if w.props.has(one): dive w, int(one.index), aim, CrashAfter, 0
  var time = CrashAfter
  while not left.isEmpty:
    var next = -1
    var best = Far
    for i in left:
      let far = distance(w.units[FirstProp + i].p, aim)
      if far < best:
        best = far
        next = i
    excl left, next
    dive w, next, aim, time, DiveArc
    time += CrashEvery
  add w, Zone(kind: LaikaCrash, origin: origin, p: aim, r: CrashRadius,
    armAt: w.tick + CrashAfter, until: w.tick + CrashAfter + (count - 1) * CrashEvery,
    every: CrashEvery, look: float32(count))
  buff w, h, Buff(kind: LaikaHome, by: h, until: w.tick + CrashAfter, flags: {Hero3})

proc crashes*(w: var World; i: ZoneId; inside: Bits) =
  ## Each of them.
  let zone = w.zones.items[i]
  let nth = (w.tick - zone.armAt) div CrashEvery
  var damage = w.slotDamage(zone.origin)
  if nth > 0: damage *= CrashOthers
  show w, LaikaBoom, zone.p, by = zone.origin.unit, r = zone.r, amount = float32(nth)
  hurtAll w, inside, Hit(origin: zone.origin, damage: damage, comesFrom: zone.p)

# SPACE

proc castJet*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let p = w.units[h].p
  let dir = direction(p, aim, w.units[h].face)
  leap w, h, offset(p, dir, JetFar * w.units[h].stats.space), JetFor, JetPeak, origin = origin
  add w, Track(kind: LaikaScorch, origin: origin, half: ScorchHalf, life: ScorchFor,
    every: ScorchEvery, unit: h)
  buff w, h, Buff(kind: LaikaJet, by: h, until: w.units[h].motion.until, flags: {Hero1})
  show w, LaikaJet, p, by = h, dir = dir

proc scorchTicks*(w: var World; i: TrackId; on: Bits) =
  let origin = w.tracks.items[i].origin
  hurtAll w, on, Hit(origin: origin, damage: w.slotDamage(origin) * seconds(ScorchEvery),
    isDot: true, secondary: true)

# Every tick

proc tickLaika*(w: var World; h: HeroId) =
  w.units[h].look[0] = float32(w.flying(h).count)

proc cancelLaika*(w: var World; h: HeroId; cut: Cut) =
  ## What flies goes on without her. A throw puts the jetpack out.
  if cut != Held or w.units[h].motion.kind != Leap:
    unbuff w, h, LaikaJet
    for i in 0..<w.tracks.top:
      if w.tracks.place[i] in {New, Used} and w.tracks.items[i].unit == h:
        w.tracks.items[i].unit = Nobody
