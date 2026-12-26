## Khep, the beetle who rolls a star: his ball circles him, grows as he walks,
## and is kicked, ridden and set on fire.
##
## The ball at his side is a prop, the kicked one a shot. While that is on its way
## a new small one grows at his side; the kicked one rolls home into it.

import std/math
import ../../core/[points, pools, ticks]
import ../[arena, combat, defs, items, moon, motion, passives, spawn, state]

const
  BallSizes: array[4, float32] = [0.8, 1.2, 1.6, 2]
  BallSmall: float32 = 0.1    ## a new one
  Largest: int32 = 3
  GrowEvery: float32 = 40     ## meters rolled
  KickLargest: float32 = 10   ## at the moon, however often it has bounced

  # Around him. Shares are of the way that is left, each tick.
  RadiusShare: float32 = 0.1393 ## 1 - exp(-9 / 60)
  SpinShare: float32 = 0.2081 ## 1 - exp(-14 / 60)
  GapShare: float32 = 0.1813  ## 1 - exp(-12 / 60)
  LiftShare: float32 = 0.2592 ## 1 - exp(-18 / 60)
  ShotLiftShare: float32 = 0.1535 ## 1 - exp(-10 / 60)
  SpinMost: float32 = 13
  RollMost: float32 = 18 * TickTime ## a tick
  JumpsFrom: float32 = 3      ## further than this it doesn't roll but is there
  Directions = 36             ## to look for room in
  TurnStep: float32 = Pi / 18
  TurnCos: float32 = 0.98480775 ## of `TurnStep`, like the next
  TurnSin: float32 = 0.17364818
  OnCover: float32 = 0.6      ## how high it rolls over low cover

  # Q
  KickLeast: float32 = 6      ## how near he can aim
  KickBackFor = ticks(BankRange / BankSpeed)
  FreshFar: float32 = BankSpeed * 0.3 ## whom it has hit that near it doesn't hit again
  HomeBounces: int32 = 9
  TurnRange: float32 = 3      ## what is left of its way when it turns
  Brake: float32 = 300 * TickTime ## speed lost a tick before it turns
  Speeding: float32 = 260 * TickTime ## speed gained a tick on its way home
  HomeFastest: float32 = 50
  HomeFast: float32 = 20      ## when it turns at once
  FlatSlow: float32 = 0.3
  FlatFor = ticks(1.5)

  # SPACE
  RideFor = ticks(2.5)
  RideSpeed: float32 = 0.5
  RideHeight: float32 = 0.45
  MountTime: float32 = 0.16
  RenewFor = ticks(0.1)       ## for what he renews each tick
  BumpFrom: float32 = 3       ## his speed
  BumpFar: float32 = 3
  BumpFor = ticks(0.35)
  JumpFar: float32 = 4
  JumpFor = ticks(0.42)
  JumpPeak: float32 = 1.6
  StepFar: float32 = 1.5      ## off the ball, when there is no room below
  StepFor = ticks(0.3)
  StepPeak: float32 = 0.9
  OverMoonFor = ticks(0.55)
  OverMoonPeak: float32 = MoonRadius * 2 + 0.7

  # R
  SunWarnFor = ticks(1)
  SunGlow: float32 = 9
  SunFor = ticks(8)
  SunEvery = ticks(0.2)
  SunShield: float32 = 76.8
  SunShieldPart: float32 = 0.1 ## of his health

type
  Star = object
    ## His own ball, wherever it is.
    p: Point
    size: int32
    isKicked: bool

func signOf(x: float32): float32 =
  if x > 0: 1'f32
  elif x < 0: -1'f32
  else: 0'f32

func isRiding(w: World; h: HeroId): bool = w.hasBuff(h, KhepRide)

func isKicked(w: World; i: ShotId; h: HeroId): bool =
  ## Whether the shot is a ball that he has kicked.
  w.shots.place[i] in {New, Used} and w.shots.items[i].kind == KhepBall and
    w.shots.items[i].origin.unit == h

func homeOf(w: World; h: HeroId): Point =
  ## Where a kicked ball rolls home to.
  if w.props.has(w.khep[h].ball): w.units[unitOf(w.khep[h].ball)].p else: w.units[h].p

func star(w: World; h: HeroId): Star =
  result = Star(p: w.homeOf(h), size: w.khep[h].size)
  for i in 0..<w.shots.top:
    if w.isKicked(i, h) and w.shots.items[i].isOwn:
      result = Star(p: w.shots.items[i].p, size: w.shots.items[i].size, isKicked: true)

# The ball at his side

type
  Around = object
    ## The places a ball could take around somebody, seen from `ahead`.
    center: Point
    ahead, far, r: float32
    team: int8

func fits(w: World; around: Around; dir: Point): bool =
  w.hasRoom(offset(around.center, dir, around.far), around.r, around.team, {LowCover})

func roomAround(w: World; around: Around): Bits =
  ## In which of the `Directions` the ball fits.
  result = Bits(0)
  var dir = headingDir(around.ahead)
  for i in 0..<Directions:
    if w.fits(around, dir): incl result, i
    dir = Point(x: dir.x * TurnCos + dir.z * TurnSin, z: dir.z * TurnCos - dir.x * TurnSin)

func inCircle(i: int): int = ((i mod Directions) + Directions) mod Directions

func blockedSteps(room: Bits; start, way: float32): int =
  ## Of a turn by `way`, from `start` directions on.
  result = 0
  for i in 0..<int(abs(way) / TurnStep + 0.5):
    let at = start + signOf(way) * (float32(i) + 0.5)
    if inCircle(int(floor(at + 0.5))) notin room: inc result

func turnWanted(w: World; u: UnitId; r: float32; orbit: Orbit): float32 =
  ## How far a ball should go around `u` to be in front, past walls.
  let around = Around(center: offset(w.units[u].p, w.units[u].v, 0.12),
    ahead: heading(w.units[u].face), far: w.units[u].r + r, r: r + 0.1,
    team: w.units[u].team)
  if w.hasRoom(around.center, around.far + r + 0.3, around.team, {LowCover}):
    return angleDelta(orbit.at, around.ahead)
  let room = w.roomAround(around)
  let start = angleDelta(around.ahead, orbit.at) / TurnStep
  var best = Far
  var free: float32 = 0       ## the turn away from `ahead`
  result = 0
  for side in [1, -1]:
    var n = 0
    while n < Directions and inCircle(n * side) notin room: inc n
    if n < Directions:
      let turn = float32(n * side) * TurnStep
      let short = angleDelta(orbit.at, around.ahead + turn)
      for way in [short, short - signOf(short) * Pi * 2]:
        var cost = abs(way) + abs(turn) +
          float32(blockedSteps(room, start, way)) * TurnStep * 5
        if way * orbit.side < 0: cost += 1.5
        if cost < best:
          best = cost
          free = turn
          result = way
  if free != 0:
    # Closer than a step, or the ball would jerk along a wall.
    let turn = free
    var blocked = free - signOf(free) * TurnStep
    for i in 0..<4:
      let half = (blocked + free) / 2
      if w.fits(around, headingDir(around.ahead + half)): free = half
      else: blocked = half
    result += free - turn

proc rollAround(w: var World; i: PropId; u: UnitId; haste: float32) =
  ## Toward the front of `u`.
  let orbit = w.props.items[i].orbit
  let turn = w.turnWanted(u, w.units[FirstProp + i].r, orbit)
  let most = SpinMost * haste / max(1'f32, orbit.gap)
  let spin = orbit.spin + (clamp(turn * 8 * haste, -most, most) - orbit.spin) * SpinShare
  w.props.items[i].orbit.spin = spin
  w.props.items[i].orbit.side = if abs(turn) > 0.3: signOf(turn) else: 0
  w.props.items[i].orbit.at = orbit.at + spin * TickTime

func orbitPlace(w: World; i: PropId; u: UnitId): Point =
  let orbit = w.props.items[i].orbit
  result = putInside(offset(w.units[u].p, headingDir(orbit.at), orbit.gap),
    w.units[FirstProp + i].r / 2)

proc rollTo(w: var World; i: PropId; u: UnitId; p: Point) =
  ## Who sees `u` sees its ball.
  let ball = FirstProp + i
  let before = w.units[ball].p
  let far = distance(before, p)
  w.units[ball].p = p
  if far > JumpsFrom: w.units[ball].prev = p
  else:
    w.units[ball].face = direction(before, p, w.units[ball].face)
    w.props.items[i].rolled += far
  let off = p - w.units[u].p
  w.units[ball].look = [float32(w.props.items[i].size), w.props.items[i].rolled, off.x, off.z]
  for team in 0..1: w.sight[team][ball] = w.sight[team][u]

func windUp(t: float32): float32 =
  ## The share of the swing before a kick that is done at share `t` of its time.
  if t < 0.3: t * t / 0.48
  elif t > 0.9: 1 - (1 - t) * (1 - t) / 0.16
  else: (t - 0.15) / 0.8

proc swingBall(w: var World; i: PropId; h: HeroId): float32 =
  ## Around him, to where he kicks it. Gives how far out it can swing.
  let casting = w.heroes[h].casting
  let p = w.units[h].p
  let start = w.khep[h].kickHeading
  var turn = angleDelta(start, heading(direction(p, casting.aim, w.units[h].face)))
  if w.props.items[i].orbit.side == 0:
    w.props.items[i].orbit.side = if turn < 0: -1 else: 1
  let side = w.props.items[i].orbit.side
  if turn * side < -1: turn += Pi * 2 * side
  let share = float32(w.tick - casting.since) / float32(casting.fireAt - casting.since)
  let at = start + turn * windUp(share)
  w.props.items[i].orbit.at = at
  let far = min(w.units[h].r + w.units[FirstProp + i].r, 6 / max(1'f32, abs(turn)))
  result = w.shotMeets(p, headingDir(at), far, BankPad, w.units[h].team).d

func heightOf(w: World; i: PropId; h: HeroId): float32 =
  ## With him through the air, or over low cover.
  result = 0
  if w.units[h].motion.kind notin {MotionKind.Free, Knock}: result = w.units[h].h
  else:
    let p = w.units[FirstProp + i].p
    for s in TallSolids..<Solids.len:
      if within(Solids.items[s].middle, p, Solids.items[s].span + 0.5):
        return OnCover

proc growBall(w: var World; h: HeroId; p: Point) =
  if w.units[h].motion.kind == Free and w.khep[h].size < Largest:
    let most = w.units[h].stats.speed * TickTime * 1.1
    w.khep[h].grown += min(distance(w.units[h].p, w.units[h].prev), most)
    if w.khep[h].grown >= GrowEvery:
      inc w.khep[h].size
      let size = w.khep[h].size
      w.khep[h].grown = if size == Largest: 0 else: w.khep[h].grown - GrowEvery
      show w, KhepGrow, p, by = h, r = BallSizes[size], amount = float32(size)

proc ballRolls*(w: var World; i: PropId) =
  ## The ball he pushes.
  let h = w.props.items[i].owner
  let ball = FirstProp + i
  let isKicking = w.heroes[h].casting.slot == Q and not w.heroes[h].casting.fired
  w.props.items[i].size = w.khep[h].size
  w.units[ball].r += (BallSizes[w.khep[h].size] - w.units[ball].r) * RadiusShare
  var far = w.units[h].r + w.units[ball].r
  var gap = w.props.items[i].orbit.gap
  if isKicking: far = w.swingBall(i, h)
  elif w.isRiding(h):
    far = 0
    if gap < 0.05: w.props.items[i].orbit.at = heading(w.units[h].face)
  else: rollAround w, i, h, (if w.heroes[h].strike.until > 0: 1.5'f32 else: 1'f32)
  gap += clamp((far - gap) * GapShare, -RollMost, RollMost)
  if isKicking: gap = min(gap, far)
  w.props.items[i].orbit.gap = gap
  let before = w.units[ball].p
  var p = w.orbitPlace(i, h)
  let way = distance(before, p)
  if not isKicking and w.units[h].motion.kind == Free and way > RollMost and
      way <= JumpsFrom:
    p = offset(before, direction(before, p), RollMost)
    w.props.items[i].orbit.gap = distance(w.units[h].p, p)
    w.props.items[i].orbit.at = heading(direction(w.units[h].p, p, w.units[h].face))
  rollTo w, i, h, p
  w.units[ball].h += (w.heightOf(i, h) - w.units[ball].h) * LiftShare
  growBall w, h, p

proc addBall(w: var World; h: HeroId; u: UnitId; kind: PropKind; size: int32; r: float32): Handle =
  ## In front of `u`.
  let face = w.units[u].face
  let gap = w.units[u].r + BallSizes[size]
  result = w.keep(Prop(kind: kind, owner: h, isSolid: true, flags: {Untouchable}, size: size,
      orbit: Orbit(at: heading(face), gap: gap)),
    Unit(p: putInside(offset(w.units[u].p, face, gap), r), face: face, r: r))

proc shrinkBall(w: var World; h: HeroId) =
  w.khep[h].size = 0
  w.khep[h].grown = 0
  if w.props.has(w.khep[h].ball): w.units[unitOf(w.khep[h].ball)].r = BallSmall

# That of a cardboard copy, which stays as big as his was

func copyOf(w: World; h: HeroId): range[-1..MaxProps - 1] =
  ## His copy among the props, or -1.
  result = -1
  for i in 0..<w.props.top:
    if w.props.place[i] == Used and w.props.items[i].kind == ItemCardboard and
        w.props.items[i].owner == h:
      result = i

proc giveStar(w: var World; h: HeroId) =
  let i = w.copyOf(h)
  if i >= 0 and not w.props.items[i].hasStar:
    w.props.items[i].hasStar = true
    let size = w.khep[h].size
    discard w.addBall(h, FirstProp + i, KhepStar, size, BallSizes[size])

proc starRolls*(w: var World; i: PropId) =
  ## The one his cardboard copy pushes.
  let copy = w.copyOf(w.props.items[i].owner)
  if copy < 0: remove w, w.props.handle(i)
  else:
    let u = FirstProp + copy
    rollAround w, i, u, 1
    rollTo w, i, u, w.orbitPlace(i, u)

# Q: the ball flies out, brakes (`under`, so that nothing stops it) and comes home

proc fitBall(w: var World; i: int) =
  ## Its radius and its kick at the moon follow its size.
  let size = w.shots.items[i].size
  w.shots.items[i].r = BallSizes[size]
  if w.shots.items[i].spent: w.shots.items[i].push = 0
  elif size == Largest: w.shots.items[i].push = KickLargest

proc growShot(w: var World; i: ShotId) =
  inc w.shots.items[i].size
  let size = w.shots.items[i].size
  if size == Largest: w.shots.items[i].grown = 0
  fitBall w, i
  show w, KhepGrow, w.shots.items[i].p, by = w.shots.items[i].origin.unit,
    r = BallSizes[size], amount = float32(size)

proc rollHome(w: var World; i: ShotId; speed: float32) =
  let home = w.homeOf(asHero(w.shots.items[i].origin.unit))
  w.shots.items[i].isHomeward = true
  w.shots.items[i].speed = speed
  bend w, i, home - w.shots.items[i].p

proc turnBack(w: var World; i: ShotId; atOnce = false) =
  ## Home, at half its damage. It may hit once more whom it has hit further away.
  if w.shots.items[i].under: return
  let h = asHero(w.shots.items[i].origin.unit)
  let p = w.shots.items[i].p
  let size = float32(w.shots.items[i].size)
  let hits = w.shots.items[i].hits
  for u in hits:
    if not within(w.units[u].p, p, FreshFar): excl w.shots.items[i].hits, u
  w.shots.items[i].under = true
  w.shots.items[i].damage /= 2
  w.shots.items[i].ahead = size * BankPerBounce
  w.shots.items[i].bounces = 0
  w.shots.items[i].mostBounces = HomeBounces
  w.shots.items[i].offMoon = false
  w.shots.items[i].range = w.shots.items[i].flown + 10
  if atOnce: rollHome w, i, HomeFast
  if w.shots.items[i].isOwn: closeAgain w, h, Q
  show w, KhepTurn, p, by = h, dir = direction(p, w.units[h].p), r = w.shots.items[i].r,
    amount = size

proc startKick*(w: var World; h: HeroId; aim: Point) =
  ## The ball first swings around him to where he kicks it.
  let i = w.khep[h].ball.index
  let p = w.units[h].p
  w.khep[h].kickHeading = w.props.items[i].orbit.at
  w.props.items[i].orbit.spin = 0
  w.props.items[i].orbit.side = 0
  if within(p, aim, KickLeast):
    w.heroes[h].casting.aim = offset(p, direction(p, aim, w.units[h].face), KickLeast)

proc endRide(w: var World; h: HeroId) =
  if w.heroes[h].again[Space].again == KhepHopOff: closeAgain w, h, Space
  unbuff w, h, KhepRide

proc kickBall*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  ## A copy is as big as the ball he has just kicked, and leaves his own alone.
  let isOwn = not origin.isCopy
  let p = w.units[h].p
  let dir = direction(p, aim, w.units[h].face)
  let size = if isOwn: w.khep[h].size else: w.khep[h].kickedSize
  let gap = if isOwn: w.props.items[w.khep[h].ball.index].orbit.gap else: BallSizes[0]
  let muzzle = offset(p, dir, w.shotMeets(p, dir, gap, BankPad, w.units[h].team).d)
  let r = BallSizes[size]
  let ball = w.keep(Shot(kind: KhepBall, origin: origin, p: muzzle, dir: dir, h: r,
    r: r, speed: BankSpeed, damage: w.slotDamage(origin), banks: true, pierces: true,
    slow: FlatSlow, slowFor: FlatFor, slowAs: KhepFlat,
    ahead: float32(size) * BankPerBounce, size: size, isOwn: isOwn,
    grown: (if isOwn: w.khep[h].grown else: 0)))
  if w.shots.has(ball): fitBall w, int(ball.index)
  show w, KhepKick, muzzle, by = h, dir = dir, r = r, amount = float32(size)
  if isOwn:
    w.khep[h].kickedSize = size
    endRide w, h
    shrinkBall w, h
    openAgain w, h, Q, KhepCallBack, KickBackFor

proc callBack*(w: var World; h: HeroId) =
  for i in 0..<w.shots.top:
    if w.isKicked(i, h): turnBack w, i

proc meetsMirror(w: var World; i: ShotId): bool =
  ## Whether somebody would send it back in this tick. It comes home instead.
  result = false
  let p = w.shots.items[i].p
  let near = w.reached(p, w.shots.items[i].r + BankSpeed * TickTime, w.shots.items[i].team)
  for u in near:
    if not result and u notin w.shots.items[i].hits and w.sendsBack(u):
      if Reflect notin w.units[u].flags:
        rest w, asHero(u), Sender
        show w, ItemSender, w.units[u].p, by = u
      incl w.shots.items[i].hits, u
      show w, CoreReturn, p, by = u, dir = -w.shots.items[i].dir
      result = true

proc fliesOut(w: var World; i: ShotId) =
  if w.meetsMirror(i): turnBack w, i, atOnce = true
  else:
    if w.shots.items[i].size < Largest:
      w.shots.items[i].grown += w.shots.items[i].speed * TickTime
      if w.shots.items[i].grown >= GrowEvery:
        w.shots.items[i].grown -= GrowEvery
        w.shots.items[i].ahead += BankPerBounce
        growShot w, i
    if w.shots.items[i].range - w.shots.items[i].flown < TurnRange: turnBack w, i

proc ballEnds*(w: var World; i: ShotId; fate: ShotFate) =
  ## At home his own gives its size to the one at his side.
  let ball = w.shots.items[i]
  let h = asHero(ball.origin.unit)
  if ball.isOwn and not ball.under: closeAgain w, h, Q
  if fate == Home:
    if ball.isOwn and (ball.size > w.khep[h].size or
        (ball.size == w.khep[h].size and ball.grown > w.khep[h].grown)):
      w.khep[h].size = ball.size
      w.khep[h].grown = ball.grown
      if w.props.has(w.khep[h].ball):
        let u = unitOf(w.khep[h].ball)
        w.units[u].r = max(w.units[u].r, ball.r)
    let size = w.khep[h].size
    show w, KhepMerge, ball.p, by = h, dir = ball.dir, r = BallSizes[size],
      amount = float32(size)
  else: show w, KhepBurst, ball.p, by = h, dir = ball.dir, r = ball.r, amount = float32(ball.size)

proc comesHome(w: var World; i: ShotId) =
  let p = w.shots.items[i].p
  let home = w.homeOf(asHero(w.shots.items[i].origin.unit))
  let far = distance(p, home)
  let speed = min(min(w.shots.items[i].speed + Speeding, HomeFastest), 14 + far * 8)
  w.shots.items[i].speed = speed
  w.shots.items[i].dir = direction(p, home, w.shots.items[i].dir)
  w.shots.items[i].range = w.shots.items[i].flown + far + 1
  if far < speed * TickTime + 0.3:
    stopShot w, i, Home
    ballEnds w, i, Home

proc ballFlies*(w: var World; i: ShotId) =
  if not w.shots.items[i].under: fliesOut w, i
  if w.shots.items[i].isHomeward: comesHome w, i
  elif w.shots.items[i].under:
    w.shots.items[i].speed -= Brake
    if w.shots.items[i].speed <= 1: rollHome w, i, 1
  w.shots.items[i].h += (w.shots.items[i].r - w.shots.items[i].h) * ShotLiftShare

proc ballHits*(w: var World; i: ShotId; u: UnitId) =
  ## The moon it kicks only once: with the first hit, or half on its way home.
  let ball = w.shots.items[i]
  if u == MoonPlace:
    if ball.under and not ball.spent:
      let push = if ball.size == Largest: KickLargest else: KickAbility * (1 + ball.ahead)
      hurt w, Hit(origin: ball.origin, target: u, comesFrom: ball.p, shot: w.shots.handle(i),
        push: push / 2)
    w.shots.items[i].spent = true
    fitBall w, i
  elif u.isHero:
    show w, KhepFlat, w.units[u].p, by = ball.origin.unit, to = u, dir = ball.dir,
      r = ball.r, amount = float32(ball.size)

proc ballBounces*(w: var World; i: ShotId) =
  if w.shots.items[i].under: w.shots.items[i].bounces = 0
  else:
    if w.shots.items[i].size < Largest: growShot w, i
    if w.shots.items[i].bounces >= w.shots.items[i].mostBounces: turnBack w, i, atOnce = true

# SPACE

proc jump(w: var World; h: HeroId; goal: Point; time: int32; peak: float32) =
  ## Or over the moon, when it is in the way.
  let p = w.units[h].p
  let ball = w.units[MoonPlace].p
  let v = w.units[MoonPlace].v
  let dir = direction(p, goal, w.units[h].face)
  if w.moonBlocks and segmentDistance(ball, p, goal - v * seconds(time)) <= MoonRadius:
    let past = MoonRadius + w.units[h].r + 1 + max(0'f32, v.dot(dir)) * seconds(OverMoonFor)
    leap w, h, offset(ball, dir, past), OverMoonFor, OverMoonPeak
  else: leap w, h, goal, time, peak

proc hopOn*(w: var World; h: HeroId) =
  let time = int32(float32(RideFor) * w.units[h].stats.space + 0.5)
  w.khep[h].bumped = Bits(0)
  buff w, h, Buff(kind: KhepRide, by: h, until: w.tick + time, flags: {Hero1, Fast},
    speed: RideSpeed)
  openAgain w, h, Space, KhepHopOff, time
  show w, KhepMount, w.units[h].p, by = h, dir = w.units[h].face,
    r = BallSizes[w.khep[h].size], amount = float32(w.khep[h].size)

proc hopOff*(w: var World; h: HeroId; aim: Point) =
  let p = w.units[h].p
  let dir = direction(p, aim, w.units[h].face)
  let far = if Root in w.units[h].flags: 0'f32 else: JumpFar * w.units[h].stats.space
  endRide w, h
  w.heroes[h].clearUntil = w.tick + ClearFor
  jump w, h, offset(p, dir, far), JumpFor, JumpPeak
  show w, KhepOff, p, by = h, dir = dir, r = BallSizes[w.khep[h].size],
    amount = float32(w.khep[h].size)

proc bumpAside(w: var World; h: HeroId) =
  ## Riding, he shoves enemies out of his way, each once.
  if w.units[h].v.length < BumpFrom: return
  let p = w.units[h].p
  let way = normalized(w.units[h].v)
  let origin = Origin(unit: h, slot: Space, press: w.heroes[h].press[Space])
  let near = w.reached(p, w.units[h].r + BallSizes[w.khep[h].size] * 0.4, w.units[h].team)
  for u in near:
    if u.isHero and u notin w.khep[h].bumped:
      incl w.khep[h].bumped, u
      let left = perpendicular(way)
      let aside = if relative(p, way, w.units[u].p).side >= 0: left else: -left
      let dir = normalized(offset(aside, way, 0.6))
      if w.shove(u, dir * BumpFar, BumpFor, origin):
        show w, KhepBump, w.units[u].p, by = h, to = u, dir = dir,
          amount = float32(w.khep[h].size)

proc stepRide(w: var World; h: HeroId) =
  ## Up onto the ball and, at the end, down to a free place.
  let rides = w.isRiding(h)
  if rides: bumpAside w, h
  if rides or w.khep[h].rideUp > 0:
    let p = w.units[h].p
    if not rides and w.units[h].motion.kind == Free and
        not w.hasRoom(p, w.units[h].r * 0.95, w.units[h].team):
      jump w, h, offset(p, normalized(w.units[h].v, w.units[h].face), StepFar), StepFor,
        StepPeak
    let flight = w.units[h].motion
    var time = MountTime
    if not rides and flight.kind != Free: time = seconds(flight.until - flight.since)
    let step = TickTime / time
    w.khep[h].rideUp = clamp(w.khep[h].rideUp + (if rides: step else: -step), 0, 1)
    if flight.kind == Free: w.units[h].h = RideHeight * smooth(w.khep[h].rideUp)
  if w.walkPush(h) != Point():
    # No faster than the moon rolls.
    let most = Heroes[Khep].speed * (if rides: 1 + RideSpeed else: 1'f32)
    buff w, h, Buff(kind: KhepRoll, by: h, until: w.tick + RenewFor, flags: {Hero2},
      speed: min(0'f32, MoonWalk * 1.07 / most - 1))

# R

proc ignite*(w: var World; h: HeroId; origin: Origin) =
  ## The ball burns, wherever it is.
  let star = w.star(h)
  finish w.zones, w.khep[h].sun
  shield w, h, SunShield + w.units[h].stats.maxHp * SunShieldPart, SunFor, KhepSun
  w.khep[h].sun = w.keep(Zone(kind: KhepSun, origin: origin, p: star.p,
    r: Heroes[Khep].abilities[R].radius, armAt: w.tick + SunWarnFor,
    until: w.tick + SunWarnFor + SunFor, every: SunEvery, look: float32(star.size)))
  show w, KhepIgnite, star.p, by = h, r = BallSizes[star.size], amount = float32(star.size)

proc stepSun(w: var World; h: HeroId) =
  ## It goes where his ball goes, shows who hides near it, and cools Q.
  w.khep[h].lit = 0
  if not w.zones.has(w.khep[h].sun): return
  let i = w.khep[h].sun.index
  let star = w.star(h)
  let sun = w.zones.items[i]
  let lit = smooth(seconds(w.tick - sun.bornAt) / seconds(SunWarnFor)) *
    smooth(seconds(sun.until - w.tick) * 2)
  w.khep[h].lit = lit
  w.zones.items[i].p = star.p
  w.zones.items[i].look = float32(star.size)
  light w, Light(kind: Sun, owner: h, p: star.p, r: SunGlow * lit,
    until: w.tick + RenewFor)
  if not star.isKicked and w.props.has(w.khep[h].ball):
    buff w, unitOf(w.khep[h].ball), Buff(kind: BallFire, by: h, until: w.tick + RenewFor,
      flags: {Burning})
  for u in 0..<MaxHeroes:
    if w.units[u].team == other(w.units[h].team) and w.onField(u) and
        within(w.units[u].p, star.p, SunGlow * lit):
      buff w, u, Buff(kind: KhepGlow, by: h, until: w.tick + RenewFor, flags: {InLight})
  coolSooner w, h, Q, 1

proc sunTicks*(w: var World; i: ZoneId; inside: Bits) =
  let sun = w.zones.items[i]
  hurtAll w, inside, Hit(origin: sun.origin, damage: w.slotDamage(sun.origin) * seconds(SunEvery),
    bonus: float32(w.star(asHero(sun.origin.unit)).size) * BankPerBounce, comesFrom: sun.p,
    isDot: true)

# All of him

proc tickKhep*(w: var World; h: HeroId) =
  if w.heroes[h].where != Ground: return
  if not w.props.has(w.khep[h].ball):
    w.khep[h].ball = w.addBall(h, h, KhepBall, 0, BallSmall)
  stepRide w, h
  giveStar w, h
  stepSun w, h
  let size = w.khep[h].size
  w.units[h].look = [float32(size),
    (if size == Largest: 1'f32 else: w.khep[h].grown / GrowEvery), smooth(w.khep[h].rideUp),
    w.khep[h].lit]

proc cancelKhep*(w: var World; h: HeroId; cut: Cut) =
  ## Knocked out he loses what his ball has grown. After dawn he still has it.
  endRide w, h
  if cut != Held:
    if cut == Felled:
      let star = w.star(h)
      if not star.isKicked:
        show w, KhepBurst, star.p, by = h, dir = w.units[h].face, r = BallSizes[star.size],
          amount = float32(star.size)
      shrinkBall w, h
    let top = w.shots.top
    for i in 0..<top:
      if w.isKicked(i, h):
        stopShot w, i, Gone
        ballEnds w, i, Gone
    remove w, w.khep[h].ball
    finish w.zones, w.khep[h].sun
    w.khep[h].rideUp = 0
    w.khep[h].lit = 0
