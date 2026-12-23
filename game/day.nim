## Day and night: the moon's phases, the slam, dawn. Also the harm the moon does
## to heroes.

import std/math
import ../core/[chance, points, pools, ticks]
import arena, combat, defs, field, moon, motion, rules, spawn, state, turn

const
  CrabArmor: float32 = 15
  FedFor = ticks(14)          ## at most, until the moon that is fed up slams
  CrushAgainAfter = ticks(1)
  SlipFor = ticks(0.55)
  SlipPeak: float32 = MoonRadius * 2 + 0.7

func isDay*(w: World): bool =
  ## Crabs are out: the moon is up and not announced, or going back up.
  case w.moon.phase
  of Up: not w.moon.warned
  of Drop, Play: false
  of Slam: w.dawnAt >= w.moon.since
  of Back: true

func mark*(w: World): Point =
  ## Where the moon will fall: over the crab, or the place it has chosen.
  if w.hasMoonAt: w.moonAt
  elif w.units[CrabPlace].alive: point(w.units[CrabPlace].p.x, 0)
  else: Point()

proc enterPhase(w: var World; phase: MoonPhase; time: int32) =
  w.moon.phase = phase
  w.moon.since = w.tick
  w.moon.until = w.tick + time
  w.units[MoonPlace].alive = phase == Play
  w.tell Event(kind: MoonTurned, count: int16(ord(phase)), at: w.units[MoonPlace].p,
    unit: int8(w.moon.by))

proc dropMoon(w: var World) =
  ## It starts falling now.
  let p = w.mark
  w.units[MoonPlace].p = p
  w.units[MoonPlace].v = Point()
  w.units[MoonPlace].h = MoonHeight
  w.units[MoonPlace].motion = Motion()
  # Everything else about it begins anew, but the slams stay.
  w.moon = Moon(slams: w.moon.slams, rollsTo: p.x)
  w.moonAt = p
  w.hasMoonAt = true
  w.enterPhase Drop, MoonDropFor

proc callMoon*(w: var World) =
  ## Drops a moon that is still up. For the tutorial.
  if w.moon.phase == Up: w.dropMoon

proc landAt(w: var World; tick: int32) =
  ## Sets when the heroes who wait in the sky come down.
  w.downAt = tick
  for h in 0..<MaxHeroes:
    if w.heroes[h].where == Sky and (w.heroes[h].isOpening or w.heroes[h].isDawn):
      w.heroes[h].skyUntil = tick
  if w.moon.phase == Up and not w.moon.warned: w.moon.until = tick + DayFor

# The harm it does

proc crush(w: var World; by, h: UnitId; damage: float32) =
  w.hurt Hit(origin: Origin(unit: by), target: h, kind: Arena, cause: ByMoon,
    damage: damage, secondary: true, comesFrom: w.units[MoonPlace].p)

proc moonLands(w: var World; isFirst: bool) =
  ## Harms heroes under the moon and makes room for it.
  let p = w.units[MoonPlace].p
  w.show CoreMoonDrop, p, r = MoonDropRadius
  for h in 0..<MaxHeroes:
    if w.onField(h) and within(p, w.units[h].p, MoonDropRadius + w.units[h].r):
      w.moon.crushAgainAt[h] = w.tick + CrushAgainAfter
      w.crush Nobody, h, MoonDropDamage
      let away = direction(p, w.units[h].p, w.units[h].face)
      let r = w.units[h].r
      if isFirst:
        let far = max(2'f32, MoonRadius + r + 1.5 - distance(p, w.units[h].p))
        w.throwUp h, MoonAirFor, Origin(), away * far
      if w.units[h].motion.kind == Free and w.onField(h) and
          within(p, w.units[h].p, MoonRadius + r):
        w.leap h, offset(p, away, MoonRadius + r + 0.4), ticks(0.3), 1.1

proc slipOver(w: var World; h: UnitId; back: Point) =
  ## Someone with no room left ahead of the moon goes over it.
  let p = w.units[MoonPlace].p
  let near = MoonBody + w.units[h].r
  if w.units[h].motion.kind == Free and w.onField(h) and w.units[h].h <= 0.5 and
      w.units[h].h >= -0.3 and within(w.units[h].p, p, near + 0.05) and
      back.dot(w.units[h].p - p) <= 0:
    let ahead = offset(p, direction(p, w.units[h].p, -back), near + 0.02)
    if not w.hasRoom(ahead, w.units[h].r * 0.97, w.units[h].team, {TheMoon}):
      w.leap h, offset(p, back, near + 1.5), SlipFor, SlipPeak
      w.tell Event(kind: Squeezed, unit: int8(h), at: w.units[h].p)

proc runOver(w: var World; speed: float32) =
  ## A moon that rolls at a hero's own core hurts them, unless they push it.
  let v = w.units[MoonPlace].v
  if speed < 0.5: return
  for h in 0..<MaxHeroes: w.slipOver h, normalized(-v)
  let hit = min(speed, v.length)
  if hit >= MoonDangerous and not w.over:
    let p = w.units[MoonPlace].p
    let side: int8 = if v.x > 0.5: 1 elif v.x < -0.5: 0 else: NoTeam
    for h in 0..<MaxHeroes:
      if w.units[h].team == side and w.onField(h) and
          within(w.units[h].p, p, MoonRadius * 0.95 + w.units[h].r) and
          v.dot(w.units[h].p - p) >= 0 and w.units[h].h <= 3.5 and w.units[h].h >= -0.3 and
          w.moon.grips[h].at != w.tick and w.tick >= w.moon.crushAgainAt[h]:
        w.moon.crushAgainAt[h] = w.tick + CrushAgainAfter
        w.crush w.moon.last[other(side)], h, MoonHurt + MoonHurtPerSpeed * hit

# The slam

func slamHelpers(w: World; by: UnitId): Bits =
  ## Whoever has brought it a good part of the way.
  result = Bits(0)
  let team = w.units[by].team
  var sum: float32 = 0
  for h in 0..<MaxHeroes:
    if w.units[h].team == team: sum += w.moon.work[h]
  for h in 0..<MaxHeroes:
    if h != by and w.units[h].team == team and w.moon.work[h] >= sum * MoonPart and
        w.moon.work[h] >= MoonLeast:
      result.incl h

proc slam(w: var World; team: int8) =
  ## The moon has hit this team's core and breaks a window.
  let foes = other(team)
  let core = coreOf(team)
  let p = w.units[MoonPlace].p
  let isOwn = w.isOwnGoal(team)
  let by = if isOwn: Nobody else: w.moon.last[foes]
  let helpers = if by != Nobody: w.slamHelpers(by) else: Bits(0)
  let isKnocked = isOwn or w.isKnocked(team)
  w.units[MoonPlace].p = offset(Cores[team], direction(Cores[team], p),
    min(distance(Cores[team], p), CoreRadius + MoonRadius))
  w.units[MoonPlace].v = Point()
  w.units[MoonPlace].h = 0
  w.units[MoonPlace].motion = Motion()
  inc w.moon.slams[foes]
  if by != Nobody: inc w.heroes[by].score.slams
  for h in helpers: inc w.heroes[h].score.slams
  if w.windows[team] > 0: dec w.windows[team]
  w.units[core].hp = float32(w.windows[team])
  w.lastSlam = LastSlam(team: team, by: by, helpers: helpers, windows: w.windows[team],
    isOwn: isOwn, isFed: w.moon.isFed, isKnocked: isKnocked)
  w.enterPhase Slam, MoonSlamFor
  w.show CoreSlam, Cores[team], dir = direction(Cores[team], w.units[MoonPlace].p), r = 12
  w.tell Event(kind: CoreSlammed, unit: int8(by), other: int8(core), at: Cores[team],
    count: int16(w.windows[team]))
  if w.windows[team] == 0:
    w.units[core].alive = false
    w.over = true
    w.winner = foes
    w.overAt = w.tick
    w.tell Event(kind: MatchOver, count: int16(foes))

proc feedUp(w: var World) =
  ## Out of patience, the moon marches to the core on its side.
  let x = w.units[MoonPlace].p.x
  if abs(x) > 0.3: w.moon.goal = if x > 0: 1 else: 0
  elif w.moon.owner == NoTeam: w.moon.goal = int8(w.chance.pick(2))
  else: w.moon.goal = other(w.moon.owner)
  w.moon.isFed = true
  w.moon.owner = NoTeam
  w.moon.by = Nobody
  w.moon.until = w.tick + FedFor
  w.tell Event(kind: MoonFedUp, count: int16(w.moon.goal), at: w.units[MoonPlace].p)

# Dawn

proc clearAway(w: var World) =
  ## Removes everything that heroes have put on the field, but for the props
  ## that stay until they are removed.
  for i in 0..<w.shots.top: w.endShot i, Gone
  for i in 0..<w.zones.top: w.zones.finish w.zones.handle(i)
  for i in 0..<w.waves.top: w.waves.finish w.waves.handle(i)
  for i in 0..<w.walls.top: w.walls.finish w.walls.handle(i)
  for i in 0..<w.tracks.top: w.tracks.finish w.tracks.handle(i)
  for i in 0..<w.props.top:
    if w.props.items[i].until < high(int32): w.remove w.props.handle(i)
  w.lights.len = 0
  w.eclipseUntil = 0
  w.dimUntil = [0, 0]

proc startDawn(w: var World) =
  ## Everybody goes back up, healed, with everything ready.
  w.dawnAt = w.tick
  w.tell Event(kind: DawnBroke, count: int16(w.night))
  w.tell Event(kind: CrabsTurned, marks: {Awake})
  for h in 0..<MaxHeroes:
    if w.units[h].team != NoTeam:
      # First what the hero does to others, while they are still there.
      w.cancel h, Dawn
      if w.heroes[h].where != Sky: w.toSky h, false
      w.heroes[h].isDawn = true
      w.heroes[h].isOpening = false
      w.heroes[h].skySince = w.tick
      w.units[h].hp = w.units[h].stats.maxHp
      for item in ItemKind: w.heroes[h].itemState.readyAt[item] = w.tick
      for slot in Slot: w.heroes[h].readyAt[slot] = w.tick
  w.landAt w.tick + FirstSkyFor
  w.clearAway

# The phases

proc wakeCrab(w: var World) =
  w.units[CrabPlace] = Unit(kind: CrabUnit, alive: true, r: CrabRadius, face: point(1, 0),
    hp: CrabHp, stats: Stats(maxHp: CrabHp, armor: CrabArmor))
  w.crab = Crab()

proc announceMoon(w: var World) =
  let p = w.mark
  w.moonAt = p
  w.hasMoonAt = true
  w.moon.warned = true
  inc w.night
  w.units[MoonPlace].p = p
  w.units[CrabPlace].alive = false
  w.tell Event(kind: CrabsTurned)
  w.tell Event(kind: MoonSoon, at: p, count: int16(w.night))

func isChoosing(w: World): bool =
  ## Whether somebody in the sky still has cards to choose from.
  result = false
  for h in 0..<MaxHeroes:
    if w.heroes[h].where == Sky and w.heroes[h].hand.len > 0: return true

proc stepUp(w: var World) =
  if not w.moon.warned: w.units[MoonPlace].p = w.mark
  if w.over: return
  if w.downAt > w.tick + SoonFor and not w.isChoosing: w.landAt w.tick + SoonFor
  if not w.isSandbox:
    if not w.moon.warned and w.tick >= w.moon.until - MoonWarnFor: w.announceMoon
    if w.tick >= w.moon.until: w.dropMoon
  if w.moon.warned: w.lookAhead

proc stepDrop(w: var World) =
  let t = float32(w.tick - w.moon.since) / float32(MoonDropFor)
  w.units[MoonPlace].h = MoonHeight * max(0'f32, 1 - t * t)
  w.lookAhead
  if w.tick >= w.moon.until:
    w.units[MoonPlace].h = 0
    w.enterPhase Play, MoonPatience
    w.moonLands true

proc stepPlay(w: var World) =
  let isFlying = w.units[MoonPlace].motion.kind != Free
  if w.over: w.moon.isFed = false
  elif w.tick >= w.moon.until and not isFlying:
    if w.moon.isFed:
      w.slam w.moon.goal
      return
    w.feedUp
  let speed = w.units[MoonPlace].v.length
  let hit = w.rollMoon
  if hit != NoTeam: w.slam hit
  elif isFlying:
    if w.units[MoonPlace].motion.kind == Free: w.moonLands false
  else: w.runOver speed
  if w.units[MoonPlace].motion.kind != Free and not w.zones.has(w.moon.shadow):
    w.moon.shadow = w.zones.keep(Zone(kind: CoreShadow, bornAt: w.tick,
      p: w.units[MoonPlace].motion.goal, r: MoonDropRadius + 0.75,
      armAt: w.units[MoonPlace].motion.until, until: w.units[MoonPlace].motion.until))

proc stepBack(w: var World) =
  let home = w.mark
  let left = max(1, w.moon.until - w.tick + 1)
  let p = w.units[MoonPlace].p
  w.units[MoonPlace].p = lerp(p, home, 1 / float32(left))
  if w.tick >= w.moon.until:
    w.units[MoonPlace].p = home
    w.units[MoonPlace].h = MoonHeight
    w.units[MoonPlace].prev = home
    w.units[MoonPlace].prevH = MoonHeight
    w.moon.owner = NoTeam
    w.moon.by = Nobody
    w.moon.isFed = false
    w.enterPhase Up, max(0, w.downAt - w.tick) + DayFor

proc stepDay*(w: var World) =
  case w.moon.phase
  of Up: w.stepUp
  of Drop: w.stepDrop
  of Play: w.stepPlay
  of Slam:
    if not w.over and w.dawnAt < w.moon.since and w.tick >= w.moon.since + DawnAfter:
      w.startDawn
    if w.tick >= w.moon.until: w.enterPhase Back, MoonBackFor
  of Back: w.stepBack
  if w.isDay and not w.isSandbox and not w.over and not w.units[CrabPlace].alive: w.wakeCrab
