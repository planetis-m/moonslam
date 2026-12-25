## Halley, the comet surfer: her comet bounces, turns where she points, and
## carries her; she also rides the moon.

import ../../core/[points, pools, ticks]
import ../[arena, combat, defs, moon, motion, passives, spawn, state]

const
  CometRadius: float32 = 0.65
  BendFor = ticks(BankRange / BankSpeed + 2)
  BendMore: float32 = 1.25    ## damage
  BendRange: float32 = 50     ## what it flies at least from there
  BendBounces: int32 = 3

  RideFor = ticks(0.77)       ## 20 m of a bank shot
  CometReach: float32 = 14
  CometHigh: float32 = 1.5
  MountFor = ticks(0.32)
  MoonRideFor = ticks(3)
  MountReach: float32 = MoonRadius + 7
  LeaveMoonFor = ticks(0.5)
  LeaveMoonPeak: float32 = 2.5
  LeaveMoonFar: float32 = MoonRadius + 3
  DashLength: float32 = 7.5
  DashFor = ticks(0.24)
  DashPeak: float32 = 1.4
  RidesAgainst: float32 = -0.2 ## a bounce that far from where she steers throws her off

  ShowerFor = ticks(6)
  ShowerHaste: float32 = 60
  ShowerSpeed: float32 = 0.15
  ShowerPart: float32 = 0.55  ## of a comet's damage

  TrailHalf: float32 = 1.5
  TrailLife = ticks(4)
  TrailEvery = ticks(0.1)
  TrailOwn: float32 = 0.4     ## speed on her trail, and that of friends
  TrailFriends: float32 = 0.25
  TrailFor = ticks(0.3)

func isComet(w: World; i: ShotId; h: HeroId): bool =
  w.shots.place[i] in {New, Used} and w.shots.items[i].kind == HalleyComet and
    w.shots.items[i].origin.unit == h

func canBend(w: World; i: ShotId; h: HeroId): bool =
  ## Each comet of Q once.
  w.isComet(i, h) and w.shots.items[i].origin.slot == Q and not w.shots.items[i].spent

# Riding

func rides(w: World; h: HeroId): bool =
  w.halley[h].onMoon or w.halley[h].comet != Handle()

proc endRide(w: var World; h: HeroId) =
  if w.rides(h): closeAgain w, h, Space
  w.halley[h].onMoon = false
  w.halley[h].comet = Handle()
  w.heroes[h].canActCarried = false
  w.units[h].look[0] = 0

proc leaveRide*(w: var World; h: HeroId; onward = Point()) =
  ## Jumps off a comet, `onward` when it has ended under her, or off the moon,
  ## which she kicks.
  let onMoon = w.halley[h].onMoon
  endRide w, h
  if w.heroes[h].where != Ground or w.units[h].motion.kind != Carried: return
  let p = w.units[h].p
  if onMoon:
    let ball = w.units[MoonPlace].p
    let dir = w.gloveDir(h, towardCore(ball, other(w.units[h].team)))
    leap w, h, offset(ball, dir, -LeaveMoonFar), LeaveMoonFor, LeaveMoonPeak
    discard w.kickMoon(h, dir)
  else:
    let more = DashLength - distance(p, w.halley[h].rideFrom)
    var goal = p
    if onward != Point() and more > 0: goal = offset(p, onward, more)
    leap w, h, goal, ticks(0.08 + distance(p, goal) * 0.04), 0

proc mount(w: var World; h: HeroId; p: Point; time: int32; look: float32) =
  ## Onto what is at `p`.
  let lasts = int32(float32(time) * w.units[h].stats.space + 0.5)
  w.halley[h].rideSince = w.tick
  w.halley[h].rideUntil = w.tick + lasts
  w.halley[h].rideFrom = w.units[h].p
  w.halley[h].off = w.units[h].p - p
  w.heroes[h].canActCarried = true
  w.units[h].look[0] = look
  carry w, h
  openAgain w, h, Space, HalleyJumpOff, lasts

func mounted(w: World; h: HeroId): float32 =
  ## From 0 to 1 while she gets on.
  min(1'f32, float32(w.tick - w.halley[h].rideSince) / float32(MountFor))

proc sitOn(w: var World; h: HeroId; p: Point; high, peak: float32) =
  let t = w.mounted(h)
  let eased = smooth(t)
  w.units[h].p = putInside(p + w.halley[h].off * (1 - eased), w.units[h].r)
  w.units[h].h = high * eased + 4 * peak * t * (1 - t)

proc rideMoon(w: var World; h: HeroId) =
  if not w.isLooseMoon: leaveRide w, h
  else:
    sitOn w, h, w.units[MoonPlace].p, MoonRadius * 2, 1.2
    w.units[h].face = direction(w.units[h].p, w.heroes[h].aim, w.units[h].face)

func isThrownOff(w: World; h: HeroId; comet: Shot): bool =
  ## Whether the comet has just bounced away from where a player steers.
  result = false
  if w.heroes[h].isHuman and comet.bounces > w.halley[h].bounces:
    let wish =
      case w.heroes[h].input.walk
      of Stand: w.halley[h].way
      of Along: normalized(w.heroes[h].input.way)
      of To: direction(w.units[h].p, w.heroes[h].input.way)
    result = comet.dir.dot(wish) < RidesAgainst

proc rideComet(w: var World; h: HeroId) =
  let comet = w.shots.items[w.halley[h].comet.index]
  if w.isThrownOff(h, comet): leaveRide w, h
  else:
    w.halley[h].bounces = comet.bounces
    w.halley[h].way = comet.dir
    w.units[h].face = comet.dir
    sitOn w, h, comet.p, CometHigh, 0.5

# Attack and Q

proc throwComet(w: var World; h: HeroId; at: Point; origin: Origin; part, push: float32) =
  let p = w.units[h].p
  let damage = w.damageOf(Heroes[Halley].abilities[Q].damage, origin) * part
  let comet = w.keep(Shot(kind: HalleyComet, origin: origin, p: p,
    dir: direction(p, at, w.units[h].face), r: CometRadius, speed: BankSpeed, damage: damage,
    banks: true, push: push))
  add w, Track(kind: HalleyTrail, affects: Everyone, origin: origin, half: TrailHalf,
    life: TrailLife, every: TrailEvery, shot: comet)

proc strikeHalley*(w: var World; h: HeroId; target: MaybeUnit; at: Point; origin: Origin) =
  ## In the meteor shower every attack is a small comet.
  if w.tick < w.halley[h].showerUntil: throwComet w, h, at, origin, ShowerPart, MoonNudge
  else: swing w, h, target, at, origin

proc castComet*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  throwComet w, h, aim, origin, 1, -1
  openAgain w, h, Q, HalleyBend, BendFor

proc bendComet(w: var World; h: HeroId; i: ShotId; aim: Point) =
  let p = w.shots.items[i].p
  bend w, i, aim - p
  show w, HalleyBend, p, by = h, dir = w.shots.items[i].dir

proc bendComets*(w: var World; h: HeroId; aim: Point) =
  ## They hit everybody anew, the moon too: it is a press of its own.
  inc w.presses
  for i in 0..<w.shots.top:
    if w.canBend(i, h):
      bendComet w, h, i, aim
      w.shots.items[i].spent = true
      w.shots.items[i].origin.press = w.presses
      w.shots.items[i].hits = Bits(0)
      w.shots.items[i].damage *= BendMore
      w.shots.items[i].range = max(w.shots.items[i].range, w.shots.items[i].flown + BendRange)
      w.shots.items[i].mostBounces = max(w.shots.items[i].mostBounces,
        w.shots.items[i].bounces + BendBounces)

proc cometEnds*(w: var World; i: ShotId) =
  ## She falls off a comet that ends.
  let comet = w.shots.handle(i)
  let dir = w.shots.items[i].dir
  for h in 0..<MaxHeroes:
    if w.halley[h].comet == comet: leaveRide w, h, dir

proc trailTicks*(w: var World; i: TrackId; on: Bits) =
  ## Speeds friends up and, at night, shows enemies. It hurts nobody.
  let by = w.tracks.items[i].origin.unit
  let team = w.tracks.items[i].team
  for u in on:
    if u.isHero:
      if w.units[u].team == team:
        speedUp w, u, (if u == by: TrailOwn else: TrailFriends), TrailFor, by, Slipstream
      elif w.isNight: reveal w, u, TrailFor

# SPACE and R

func nearestComet(w: World; h: HeroId): range[-1..MaxShots - 1] =
  result = -1
  var best = CometReach
  for i in 0..<w.shots.top:
    if w.isComet(i, h):
      let far = distance(w.shots.items[i].p, w.units[h].p)
      if far < best:
        best = far
        result = i

proc catchRide*(w: var World; h: HeroId; aim: Point) =
  ## Onto the moon, or else onto a comet; with neither near, a dash.
  let p = w.units[h].p
  let ball = w.units[MoonPlace].p
  let i = w.nearestComet(h)
  if w.isLooseMoon and within(p, ball, MountReach):
    w.halley[h].onMoon = true
    mount w, h, ball, MoonRideFor, 2
    show w, HalleyMount, p, by = h, dir = direction(p, ball)
  elif i >= 0:
    bendComet w, h, i, aim
    w.halley[h].comet = w.shots.handle(i)
    w.halley[h].bounces = w.shots.items[i].bounces
    w.halley[h].way = w.shots.items[i].dir
    mount w, h, w.shots.items[i].p, RideFor, 1
  else:
    discard w.dash(h, direction(p, aim, w.units[h].face),
      DashLength * w.units[h].stats.space, DashFor, peak = DashPeak)
    show w, HalleyDash, p, by = h, dir = w.units[h].face

proc startShower*(w: var World; h: HeroId) =
  w.halley[h].showerUntil = w.tick + ShowerFor
  buff w, h, Buff(kind: HalleyShower, by: h, until: w.tick + ShowerFor,
    haste: ShowerHaste, speed: ShowerSpeed)
  show w, HalleyShower, w.units[h].p, by = h, amount = seconds(ShowerFor)

# All of her

proc tickHalley*(w: var World; h: HeroId) =
  ## Rides on, or ends the ride.
  if w.heroes[h].again[Q].again == HalleyBend:
    var isFresh = false
    for i in 0..<w.shots.top:
      if w.canBend(i, h): isFresh = true
    if not isFresh: closeAgain w, h, Q
  if w.rides(h):
    if w.units[h].motion.kind != Carried or w.tick >= w.halley[h].rideUntil: leaveRide w, h
    elif w.halley[h].onMoon: rideMoon w, h
    else: rideComet w, h

proc cancelHalley*(w: var World; h: HeroId; cut: Cut) =
  ## A stun doesn't throw her off.
  if cut != Held:
    w.halley[h].showerUntil = 0
    endRide w, h
