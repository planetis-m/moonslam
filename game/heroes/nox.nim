## Nox, the night itself: marks somebody, then leaps on them.
##
## `look` holds how far she has faded, whether the next hit is an ambush, how
## many seconds of the eclipse are left, and the flash of a leap that came back.

import ../../core/[points, pools, ticks]
import ../[combat, defs, motion, passives, spawn, state]

const
  FadeFor = ticks(0.3)
  FadeStep: float32 = 1'f32 / 18 ## a tick, over `FadeFor`
  ShowStep: float32 = 1'f32 / 6
  AmbushFor = ticks(2)        ## once she has left the shade
  FlashStep: float32 = 1'f32 / 24
  BladeRadius: float32 = 0.75
  LeapFor = ticks(0.6)
  LeapPeak: float32 = 2.4
  LandRadius: float32 = 2
  AskedFor = ticks(0.3)       ## SPACE this shortly before she may leap again counts
  QueueFor = ticks(0.4)
  ReboundFor = ticks(0.2)
  ReboundPeak: float32 = 0.9
  ReboundTurns: array[5, float32] = [0, 0.9, -0.9, 1.8, -1.8]
  MarkFor = ticks(5)
  EclipseFor = ticks(7)

# Marks

proc mark(w: var World; h: HeroId; u: UnitId; until: int32) =
  let old = w.buffOf(u, NoxMark, h)
  if w.onField(u) and (old < 0 or w.units[u].buffs.items[old].until < until):
    buff w, u, Buff(kind: NoxMark, by: h, until: until, flags: {Marked})

proc huntAll(w: var World; h: HeroId) =
  ## Marks each enemy once in an eclipse, also those who land later.
  for u in 0..<MaxHeroes:
    if w.units[u].team == other(w.units[h].team) and w.onField(u) and
        u notin w.nox[h].hunted:
      incl w.nox[h].hunted, u
      if w.tick >= w.units[u].guardUntil: mark w, h, u, w.nox[h].huntUntil

# The shade

func isCalm(w: World; h: HeroId): bool =
  w.onField(h) and w.units[h].motion.kind == Free and
    w.heroes[h].casting.slot == Basic and w.heroes[h].strike.until == 0 and
    Revealed notin w.units[h].flags and w.isShaded(h)

proc fade(w: var World; h: HeroId) =
  ## Hides her in the shade. `Hero1` says that the enemy sees her all the same.
  let isCalm = w.isCalm(h)
  let shownUntil = w.units[h].revealUntil
  let isFading = isCalm and w.tick >= shownUntil - FadeFor
  let faded = w.units[h].look[0] + (if isFading: FadeStep else: -ShowStep)
  w.units[h].look[0] = clamp(faded, 0, 1)
  if isCalm and faded > 0.999 and w.tick >= shownUntil:
    var flags = {Invisible}
    if w.sight[other(w.units[h].team)][h] == Seen: incl flags, Hero1
    buff w, h, Buff(kind: NoxHidden, by: h, until: w.tick + 2, flags: flags)
    w.nox[h].ambushUntil = w.tick + AmbushFor
  else: unbuff w, h, NoxHidden
  w.units[h].look[1] = if w.tick < w.nox[h].ambushUntil: 1'f32 else: 0'f32

proc tickNox*(w: var World; h: HeroId) =
  fade w, h
  if w.tick < w.nox[h].huntUntil and w.onField(h): huntAll w, h
  w.units[h].look[2] = seconds(max(0'i32, w.nox[h].huntUntil - w.tick))
  w.units[h].look[3] = max(0'f32, w.units[h].look[3] - FlashStep)
  if w.heroes[h].queued.slot == Space: w.heroes[h].queued.aim = w.heroes[h].input.aim
  let leap = w.nox[h].leap
  if w.zones.has(leap):
    # A hedge may have pushed her flight aside.
    w.zones.items[leap.index].p = w.units[h].motion.goal
    if Space in w.heroes[h].input.casts: w.nox[h].askedAt = w.tick

proc cancelNox*(w: var World; h: HeroId; cut: Cut) =
  # A stun in the air doesn't end a leap, but a throw does.
  if cut != Held or w.units[h].motion.landing != NoxPounce: finish w.zones, w.nox[h].leap
  if cut != Held: w.nox[h].hitMoon = false
  if cut == Dawn:
    w.nox[h].huntUntil = 0
    for u in 0..<MaxHeroes: unbuff w, u, NoxMark, h

proc rearm*(w: var World; h: HeroId) =
  ## SPACE is ready again. If she has just asked for it, she leaps at once.
  let at = max(w.tick, w.nox[h].landedAt + ReboundFor)
  if w.heroes[h].readyAt[Space] > at:
    w.heroes[h].readyAt[Space] = at
    w.units[h].look[3] = 1
    if w.onField(h) and w.tick - w.nox[h].askedAt < AskedFor:
      w.heroes[h].queued = KeyPress(slot: Space, aim: w.heroes[h].input.aim,
        until: w.tick + QueueFor)

proc spendAmbush*(w: var World; h: HeroId; hit: Hit) =
  ## Every hit of the tick in which she strikes gets the bonus; see
  ## `passives.noxBeforeHit`.
  if hit.target.isHero and not hit.isDot and w.tick < w.nox[h].ambushUntil:
    w.nox[h].ambushUntil = 0
    w.nox[h].struckAt = w.tick

# Q

proc castCrescent*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let p = w.units[h].p
  shoot w, Shot(kind: NoxCrescent, origin: origin, p: p,
    dir: direction(p, aim, w.units[h].face), r: BladeRadius, speed: BankSpeed,
    damage: w.slotDamage(origin), banks: true)

proc crescentHits*(w: var World; i: ShotId; u: UnitId) =
  ## Marks the first enemy, unless somebody else has sent the blade back.
  let by = asHero(w.shots.items[i].origin.unit)
  if u.isHero and not w.shots.items[i].spent and w.heroes[by].kind == Nox:
    w.shots.items[i].spent = true
    if w.onField(u):
      mark w, by, u, w.tick + MarkFor
      show w, NoxMark, w.units[u].p, by = by, to = u, amount = seconds(MarkFor)

# SPACE

proc castPounce*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  leap w, h, aim, LeapFor, LeapPeak, NoxPounce, origin
  let landing = w.units[h].motion.until
  w.nox[h].leap = w.zone(Zone(kind: NoxPounce, origin: origin, p: w.units[h].motion.goal,
    dir: w.units[h].face, r: LandRadius, armAt: landing, until: landing))

proc pounceLands*(w: var World; h: HeroId) =
  ## Her zone arms later in this tick, once everybody has moved.
  w.nox[h].landedAt = w.tick
  w.heroes[h].readyAt[Space] = max(w.heroes[h].readyAt[Space], w.tick + ReboundFor)

proc play(w: var World; h: HeroId) =
  w.units[h].act = AgainSpace
  w.units[h].actAt = w.tick
  w.units[h].actFor = ReboundFor

proc rebound(w: var World; h: HeroId; struck: Bits; way: Point) =
  ## Springs off the nearest hero under her.
  let flight = w.units[h].motion
  let p = w.units[h].p
  if flight.kind == Knock and flight.passes:
    # The moon or a wall has done it.
    w.units[h].face = direction(flight.goal, flight.start, w.units[h].face)
    play w, h
  elif flight.kind == Free:
    let foe = w.nearest(struck, p)
    if foe != Nobody:
      let near = w.units[foe].r + w.units[h].r
      let soon = offset(w.units[foe].p, w.units[foe].v, seconds(ReboundFor))
      let back = direction(soon, p, -way)
      w.units[h].face = direction(p, w.units[foe].p, w.units[h].face)
      if within(p, w.units[foe].p, near - 0.2):
        for turn in ReboundTurns:
          let spot = offset(soon, rotated(back, turn), near + 0.1)
          if w.hasRoom(spot, w.units[h].r, w.units[h].team):
            w.units[h].face = direction(spot, soon, w.units[h].face)
            takeOff w, h, Motion(kind: Knock, passes: true, goal: spot, peak: ReboundPeak,
              until: w.tick + ReboundFor)
            play w, h
            return

proc pounceArms*(w: var World; i: ZoneId; inside: Bits) =
  ## Onto people or the moon. A marked enemy gives the leap back, and so does
  ## the moon, but only every other time.
  let zone = w.zones.items[i]
  let h = asHero(zone.origin.unit)
  let ball = w.units[MoonPlace].p
  let damage = w.slotDamage(zone.origin)
  let hadMoon = w.nox[h].hitMoon
  var under = inside
  excl under, MoonPlace
  if w.isLooseMoon and w.units[MoonPlace].h < 1 and
      within(zone.p, ball, zone.r + MoonRadius):
    incl under, MoonPlace
  w.nox[h].hitMoon = false
  var struck = Bits(0)
  var count = 0
  var isBack = false
  for u in under:
    let isMarked = w.hasBuff(u, NoxMark, h)
    var hit = Hit(origin: zone.origin, target: u, damage: damage, comesFrom: zone.p)
    if u == MoonPlace:
      # She sends it on, or back if she comes down behind it.
      hit.push = KickUltimate
      if (zone.p - ball).dot(zone.dir) <= 1: hit.comesFrom = offset(ball, -zone.dir, MoonRadius)
    if w.hurt(hit):
      if u == MoonPlace:
        if not hadMoon:
          w.nox[h].hitMoon = true
          isBack = true
      elif u.isHero: inc count
      if isMarked:
        isBack = true
        unbuff w, u, NoxMark, h
        show w, NoxMark, w.units[u].p, by = h, to = u
    if u.isHero and w.onField(u): incl struck, u
  show w, NoxLand, zone.p, by = h, dir = zone.dir, r = zone.r, amount = float32(count)
  if isBack: rearm w, h
  if w.onField(h): rebound w, h, struck, zone.dir

# R

proc castEclipse*(w: var World; h: HeroId) =
  darken w, w.units[h].team, EclipseFor
  w.nox[h].huntUntil = w.tick + EclipseFor
  w.nox[h].hunted = Bits(0)
  huntAll w, h
  show w, NoxEclipse, w.units[h].p, by = h, amount = seconds(EclipseFor)
