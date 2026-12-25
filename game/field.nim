## Everything on the field but heroes and the moon, one proc a tick for each.

import std/math
import ../core/[points, pools, ticks]
import arena, combat, defs, items, moon, motion, passives, rules, spawn, state

const
  ShotPad: float32 = 0.15     ## how thick a shot is that ends at walls
  BouncesATick = 8
  MostTurns: int32 = 4        ## then a shot sent to and fro is over
  LostRange: float32 = 3      ## what a shot still flies whose target is gone

# The crab

proc healCrab(w: var World) =
  ## Also forgets that share of what was done to it.
  let full = w.units[CrabPlace].stats.maxHp
  let lost = full - w.units[CrabPlace].hp
  if lost > 0 and w.tick - w.units[CrabPlace].hurtAt > CrabCalmAfter:
    let left = max(0'f32, 1 - full * CrabHeal * TickTime / lost)
    w.units[CrabPlace].hp = full - lost * left
    for team in 0..1:
      if int8(team) == w.units[CrabPlace].team: w.crab.share[team] = w.units[CrabPlace].hp
      else: w.crab.share[team] *= left
    if left == 0:
      for h in 0..<MaxHeroes: w.crab.work[h] = 0

proc watchFoes(w: var World) =
  ## A free crab turns to whoever hurt it last.
  let p = w.units[CrabPlace].p
  var latest = w.tick - ticks(CrabCross)
  w.crab.target = Nobody
  for h in 0..<MaxHeroes:
    if w.units[CrabPlace].hurtBy[h] > latest and w.canTouch(NoTeam, h) and
        within(w.units[h].p, p, SightLit):
      w.crab.target = h
      latest = w.units[CrabPlace].hurtBy[h]
  if w.crab.target != Nobody:
    w.units[CrabPlace].face = direction(p, w.units[w.crab.target].p, w.units[CrabPlace].face)

proc haul(w: var World) =
  let p = w.units[CrabPlace].p
  let team = w.units[CrabPlace].team
  let r = w.units[CrabPlace].r
  let at = laneProgress(p)
  let way: float32 = if team == 0: 1 else: -1
  let face = direction(p, lanePoint(at + way * 2), w.units[CrabPlace].face)
  w.units[CrabPlace].face = face
  if w.isHauling:
    let v = direction(p, lanePoint(at + way * 0.5), face) * HaulSpeed
    let next = offset(p, v, TickTime)
    var isHeld = false
    for i in 0..<w.walls.top:
      if w.stands(i) and w.walls.items[i].stops(team) and
          touchesWall(w.walls.items[i], next, r) and not touchesWall(w.walls.items[i], p, r):
        isHeld = true
    if not isHeld:
      w.units[CrabPlace].v = v
      w.units[CrabPlace].p = next
  elif w.isCrabHome and w.moon.phase == Up and not w.moon.warned:
    # It has brought the night.
    w.moon.until = min(w.moon.until, w.tick + ticks(HaulThere) + MoonWarnFor)

proc stepCrab*(w: var World) =
  if w.units[CrabPlace].alive:
    w.units[CrabPlace].v = Point()
    if not w.over: healCrab w
    if w.units[CrabPlace].team == NoTeam: watchFoes w
    else: haul w

# Crowding

func crowdPush(w: World; h: HeroId; crowd: Bits): Point =
  ## How fast neighbours push a hero aside.
  let p = w.units[h].p
  let r = w.units[h].r
  let away: float32 = if w.units[h].team == 0: -1 else: 1
  result = Point()
  if LeadBoots notin w.heroes[h].has:
    for i in 0..<MaxHeroes:
      if i != h and i in crowd:
        let deep = (r + w.units[i].r) * CrowdNear - distance(p, w.units[i].p)
        if deep > 0:
          var aside = point(away, 0)
          if w.units[i].team == w.units[h].team: aside = point(0, if h < i: away else: -away)
          result += direction(w.units[i].p, p, aside) * min(CrowdMost, deep * CrowdSoft)
  if w.units[CrabPlace].alive:
    let deep = r + w.units[CrabPlace].r - distance(p, w.units[CrabPlace].p)
    if deep > 0:
      result += direction(w.units[CrabPlace].p, p, point(away, 0)) *
        min(CrowdRock, deep * CrowdHard)

proc stepCrowd*(w: var World) =
  ## Bodies push each other apart.
  var crowd = Bits(0)
  for h in 0..<MaxHeroes:
    if w.onField(h) and w.units[h].motion.kind == Free and w.units[h].h < 0.5 and
        w.units[h].flags * {Under, Ghost, Untouchable} == {}:
      incl crowd, h
  var pushes = default(array[MaxHeroes, Point])
  for h in 0..<MaxHeroes:
    if h in crowd: pushes[h] = w.crowdPush(h, crowd)
  for h in 0..<MaxHeroes:
    if pushes[h] != Point():
      w.units[h].p += pushes[h] * TickTime
      pushOut w, h

# Props

proc stepProps*(w: var World) =
  for i in 0..<w.props.top:
    if w.props.place[i] == Used:
      if w.tick < w.props.items[i].until: propTicks w, i
      else:
        propEnds w, i, false
        remove w, w.props.handle(i)

# Shots

proc endShot*(w: var World; i: ShotId; fate: ShotFate) =
  if w.shots.place[i] in {New, Used}:
    stopShot w, i, fate
    shotEnds w, i, fate

func canStrike(w: World; i: ShotId; u: UnitId): bool =
  ## An enemy, or a friend for the shots that meet friends.
  if u in w.shots.items[i].hits: return false
  if w.units[u].team == w.shots.items[i].team:
    return meetsFriends(w.shots.items[i].kind) and u.isHero and
      u != w.shots.items[i].origin.unit and w.onField(u)
  let homing = w.shots.items[i].homing
  result = w.canTouch(w.shots.items[i].team, u) and
    (homing == Nobody or homing == u or u >= FirstProp)
  if result and homing == Nobody and w.units[u].h > 1.25:
    result = u != MoonPlace and (u >= MaxHeroes or Air in w.units[u].flags)
  if result and w.shots.items[i].under and u >= FirstProp:
    result = w.props.items[u - FirstProp].isDecoy

proc strikeUnit(w: var World; i: ShotId; u: UnitId) =
  let isMoon = u == MoonPlace
  var lands = true
  if (isMoon and not w.shots.items[i].under) or (not isMoon and w.shots.items[i].damage > 0):
    lands = w.hurt(Hit(origin: w.shots.items[i].origin, target: u,
      kind: w.shots.items[i].hurt, damage: w.shots.items[i].damage,
      bonus: bankBonus(w.shots.items[i]), push: w.shots.items[i].push,
      comesFrom: w.shots.items[i].p, shot: w.shots.handle(i),
      slow: w.shots.items[i].slow, slowAs: w.shots.items[i].slowAs,
      slowFor: w.shots.items[i].slowFor, stunFor: w.shots.items[i].stunFor,
      rootFor: w.shots.items[i].rootFor, airFor: w.shots.items[i].airFor))
  if lands: shotHits w, i, u
  if w.shots.place[i] == Used and not w.shots.items[i].pierces and
      not (w.shots.items[i].banks and (isMoon or u == CrabPlace)):
    endShot w, i, Struck

proc sendHome(w: var World; i: ShotId; u: UnitId) =
  if Reflect notin w.units[u].flags:
    rest w, asHero(u), Sender
    show w, ItemSender, w.units[u].p, by = u
  sendBack w, i, u
  if w.shots.items[i].turns > MostTurns: endShot w, i, Gone

proc sweepHits(w: var World; i: ShotId; start, dir: Point; far: float32) =
  ## Hits everything along the way just flown, nearest first.
  var tried = Bits(0)
  while w.shots.place[i] == Used:
    var next = Nobody
    var first = Far
    for u in 0..w.lastUnit:
      if w.units[u].alive and u notin tried:
        let reach = w.units[u].r + w.shots.items[i].r
        if within(start, w.units[u].p, reach + far) and w.canStrike(i, u):
          let at = relative(start, dir, w.units[u].p)
          let gap = at.along - clamp(at.along, 0, far)
          if gap * gap + at.side * at.side <= reach * reach:
            let touches = at.along - sqrt(max(0'f32, reach * reach - at.side * at.side))
            if touches < first:
              first = touches
              next = u
    if next == Nobody: return
    incl tried, next
    if w.units[next].team == w.shots.items[i].team:
      incl w.shots.items[i].hits, next
      shotMeets w, i, next
    elif not w.shots.items[i].under and w.sendsBack(next):
      sendHome w, i, next
      return
    else:
      incl w.shots.items[i].hits, next
      strikeUnit w, i, next

proc bounceShot(w: var World; i: ShotId; wall: RayHit) =
  inc w.shots.items[i].bounces
  if w.shots.items[i].bounces > w.shots.items[i].mostBounces:
    endShot w, i, Gone
    return
  # Off anything else, it may hit the moon again.
  if wall.onSolid and wall.solid.kind == MoonBall: w.shots.items[i].offMoon = true
  else: excl w.shots.items[i].hits, MoonPlace
  add w.shots.items[i].corners, w.shots.items[i].p
  w.shots.items[i].dir = reflected(w.shots.items[i].dir, wall.normal)
  tell w, Event(kind: ShotBounced, unit: w.shots.items[i].origin.unit,
    other: (if wall.onSolid: wall.solid.owner else: Nobody), shot: w.shots.handle(i),
    at: w.shots.items[i].p, dir: w.shots.items[i].dir,
    count: int16(w.shots.items[i].bounces))
  shotBounces w, i

proc flyShot(w: var World; i: ShotId; dist: float32) =
  var left = dist
  for n in 0..<BouncesATick:
    if left <= 0.0001: return
    let start = w.shots.items[i].p
    let dir = w.shots.items[i].dir
    let team = w.shots.items[i].team
    let pad = if w.shots.items[i].banks: BankPad else: ShotPad
    let isStopped = (w.shots.items[i].banks or w.shots.items[i].stops) and
      not w.shots.items[i].under
    var wall = RayHit()
    if isStopped: wall = w.shotMeets(start, dir, left, pad, team)
    else:
      # Over or under everything, up to the stadium's edge.
      let edge = edgeDistance(start, dir, pad)
      wall.d = min(left, edge)
      if edge < left:
        wall.hit = true
        wall.normal = edgeNormal(offset(start, dir, edge))
    let turns = w.shots.items[i].turns
    w.shots.items[i].p = offset(start, dir, wall.d)
    w.shots.items[i].flown += wall.d
    left -= wall.d
    sweepHits w, i, start, dir, wall.d
    if w.shots.place[i] != Used or not wall.hit: return
    if w.shots.items[i].turns == turns:
      if not w.shots.items[i].banks:
        endShot w, i, AtWall
        return
      bounceShot w, i, wall
      if w.shots.place[i] != Used: return

proc steer(w: var World; i: ShotId) =
  ## Toward the target, while it can be hit.
  let u = w.shots.items[i].homing
  if u != Nobody:
    if w.onField(u) and Untouchable notin w.units[u].flags:
      w.shots.items[i].dir = direction(w.shots.items[i].p, w.units[u].p, w.shots.items[i].dir)
    else:
      w.shots.items[i].homing = Nobody
      w.shots.items[i].range = min(w.shots.items[i].range, w.shots.items[i].flown + LostRange)

proc stepShots*(w: var World) =
  let top = w.shots.top
  for i in 0..<top:
    if w.shots.place[i] == Used:
      if w.shots.items[i].flown == 0: shotStarts w, i
      if w.shots.place[i] == Used:
        steer w, i
        shotFlies w, i
      if w.shots.place[i] == Used:
        let left = max(0.001'f32, w.shots.items[i].range - w.shots.items[i].flown)
        flyShot w, i, min(w.shots.items[i].speed * TickTime, left)
      if w.shots.place[i] == Used and
          w.shots.items[i].flown >= w.shots.items[i].range - 0.001:
        endShot w, i, OutOfRange

# Tracks

func isFollowing(track: Track): bool = track.shot != Handle() or track.unit != Nobody

proc followShot(w: var World; i: int) =
  ## Also to where a shot has ended in this tick.
  let shot = w.tracks.items[i].shot
  let s = shot.index
  let start = w.tracks.items[i].p
  let corner = int(w.tracks.items[i].corner)
  if w.shots.generation[s] != shot.generation or
      w.shots.items[s].origin.unit != w.tracks.items[i].origin.unit:
    w.tracks.items[i].shot = Handle()
  elif w.shots.items[s].corners.len > corner + 1:
    # The next piece goes on from the corner, with its own tail.
    let turn = w.shots.items[s].corners.items[corner + 1]
    w.tracks.items[i].head = distance(start, turn)
    w.tracks.items[i].dir = direction(start, turn, w.tracks.items[i].dir)
    var next = w.tracks.items[i]
    w.tracks.items[i].shot = Handle()
    next.corner += 1
    next.p = turn
    next.dir = w.shots.items[s].dir
    next.tail = 0
    next.head = 0
    next.bornAt += int32(w.tracks.items[i].head / (next.speed * TickTime))
    let place = w.tracks.keep(next)
    # It lies there at once: a fast shot turns several times in a tick.
    if w.tracks.has(place): followShot w, int(place.index)
  else:
    let p = w.shots.items[s].p
    w.tracks.items[i].head = distance(start, p)
    if w.tracks.items[i].head > 0.6: w.tracks.items[i].dir = direction(start, p)
    if not w.shots.has(shot): w.tracks.items[i].shot = Handle()

proc followUnit(w: var World; i: TrackId) =
  let u = w.tracks.items[i].unit
  if w.units[u].alive and w.units[u].motion.kind notin {MotionKind.Free, Carried}:
    w.tracks.items[i].head = distance(w.tracks.items[i].p, w.units[u].p)
    let age = max(1, w.tick - w.tracks.items[i].bornAt)
    w.tracks.items[i].speed = w.tracks.items[i].head / (float32(age) * TickTime)
  else: w.tracks.items[i].unit = Nobody

func standOn(w: World; track: Track): Bits =
  result = Bits(0)
  for u in 0..w.lastUnit:
    if w.units[u].alive and w.isAffected(track.affects, track.team, u) and w.isLow(u):
      let at = relative(track.p, track.dir, w.units[u].p)
      let r: float32 = if u.isHero: 0.2 else: w.units[u].r * 0.5
      if abs(at.side) < track.half + r and at.along >= track.tail and
          at.along <= track.head:
        incl result, u

proc stepTracks*(w: var World) =
  let top = w.tracks.top
  for i in 0..<top:
    if w.tracks.place[i] == Used:
      if w.tracks.items[i].shot != Handle(): followShot w, i
      elif w.tracks.items[i].unit != Nobody: followUnit w, i
      let late = w.tick - w.tracks.items[i].bornAt - w.tracks.items[i].life
      if late > 0:
        w.tracks.items[i].tail = float32(late) * w.tracks.items[i].speed * TickTime
      if not w.tracks.items[i].isFollowing and late >= 0 and
          w.tracks.items[i].tail >= w.tracks.items[i].head:
        w.tracks.place[i] = Done
      elif w.tracks.items[i].every > 0 and w.tick >= w.tracks.items[i].nextAt:
        w.tracks.items[i].nextAt += w.tracks.items[i].every
        trackTicks w, i, w.standOn(w.tracks.items[i])

# Waves

func reaches(w: World; wave: Wave; u: UnitId; before: float32): bool =
  let far = distance(wave.p, w.units[u].p)
  let r = w.units[u].r
  result = far >= before - wave.thick - r * 0.5 and far <= wave.front + (wave.thick + r) * 0.5
  if result and wave.half < Pi and far > 1:
    result = abs(turnAngle(wave.dir, w.units[u].p - wave.p)) <=
      wave.half + arcsin(min(1'f32, r / far))

proc stepWaves*(w: var World) =
  let top = w.waves.top
  for i in 0..<top:
    if w.waves.place[i] == Used and w.tick > w.waves.items[i].startAt:
      let before = w.waves.items[i].front
      let reach = w.waves.items[i].reach
      w.waves.items[i].front = min(reach, before + w.waves.items[i].speed * TickTime)
      waveRuns w, i
      for u in 0..w.lastUnit:
        if w.waves.place[i] == Used and w.units[u].alive and
            u notin w.waves.items[i].hits and w.canTouch(w.waves.items[i].team, u) and
            w.isLow(u) and w.reaches(w.waves.items[i], u, before):
          incl w.waves.items[i].hits, u
          if w.hopsOver(u):
            tell w, Event(kind: WaveCleared, unit: u, at: w.units[u].p,
              other: w.waves.items[i].origin.unit)
          else: waveHits w, i, u
      if w.waves.items[i].front >= reach: w.waves.place[i] = Done

# Zones

proc stepZones*(w: var World) =
  let top = w.zones.top
  for i in 0..<top:
    if w.zones.place[i] == Used:
      let u = w.zones.items[i].follows
      if u != Nobody and w.units[u].alive: w.zones.items[i].p = w.units[u].p
      if not w.zones.items[i].isArmed and w.tick >= w.zones.items[i].armAt:
        w.zones.items[i].isArmed = true
        w.zones.items[i].nextAt = w.tick + w.zones.items[i].every
        zoneArms w, i, w.inside(w.zones.items[i])
      if w.zones.place[i] == Used and w.zones.items[i].isArmed:
        if w.zones.items[i].every > 0 and w.tick >= w.zones.items[i].nextAt and
            w.tick <= w.zones.items[i].until:
          w.zones.items[i].nextAt += w.zones.items[i].every
          zoneTicks w, i, w.inside(w.zones.items[i])
        if w.tick >= w.zones.items[i].until: w.zones.place[i] = Done

# What is over

proc endWalls*(w: var World) =
  ## And lights.
  for i in 0..<w.walls.top:
    if w.walls.place[i] == Used and w.tick >= w.walls.items[i].until: w.walls.place[i] = Done
  for i in countdown(w.lights.len - 1, 0):
    if w.tick >= w.lights.items[i].until: remove w.lights, i
