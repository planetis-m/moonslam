## The bodies of what heroes leave on the pitch: Khep's balls, Laika's
## satellites, and cardboard heroes as their own side sees them. `poses` keeps
## a `Props` and says where Khep holds his ball.

import std/[colors, math]
import kit/geometry
import ../game/state
import ../rig/[maths, springs]
import ../rig/heroes/[khep_ball, laika_sputnik]
import boards, brushes, figures

type
  HeldBall* = object
    ## Where Khep's own body has his ball.
    isOn*: bool
    at*: Vec3
    r*, up*: float32          ## `up`: how far he is up on it, 0 to 1

  Kept = object
    ## What goes over from a ball at Khep's feet to one that flies, and back.
    seed: int
    turn: Quat
    ripe: float32
    at: float32 = -9

  BallSeen = object
    handle: Handle
    owner: MaybeUnit
    team: int8
    isCopy: bool              ## a cardboard copy's
    isKnown, isSeen: bool
    ball: Ball
    at: Vec3
    r, was, burn: float32
    size: int
    grownAt: float32 = -9     ## of what bursts: when it did

  Satellite = object
    handle: Handle
    team: int8
    isSeen, isKnown: bool
    body: Sputnik
    r, h, share, fallen: float32
    at: Vec3
    fall: Vec3 = Vec3(x: 0, y: -1, z: 0)
    stuckAt: float32 = -1     ## when it stuck in the ground

  BoardSeen = object
    handle: Handle
    team: int8
    isSeen, falls, isTorn: bool
    hero: HeroKind
    stand: Stand
    yaw, knock, walks: Swing
    hp, step, age: float32

  Props* = object
    held: List[12, BallSeen]
    flying: List[8, BallSeen]
    bursts: List[8, BallSeen]
    kicked, caught: array[MaxHeroes, Kept]
    satellites: List[24, Satellite]
    boards: List[12, BoardSeen]

const
  BurstFor: float32 = 0.9
  KeptFor: float32 = 0.3
  EchoSize: float32 = 0.72
  Rebounds: float32 = 2
  LowestBurst: float32 = 1.5   ## a satellite that ends lower has hit the ground
  Paper = Color(0xF0DCB0FF'u32)
  Card = Color(0xC99A63FF'u32)

func clock(fx: Effects): Seconds = float64(fx.now)

func figureOf(fx: Effects; group: int; team: int8): Figure =
  Figure(group: group, team: fx.teamColor(team), outline: true)

# Khep's balls

func swellAt(age: float32): float32 =
  ## It swells up for a moment as it grows.
  if age < 0.42: sin(age / 0.42 * float32(PI)) * pow(1 - age / 0.42, 0.6'f32) * 1.4 else: 0'f32

func kept(b: BallSeen; now: float32): Kept =
  Kept(seed: b.ball.seed, turn: b.ball.turn, ripe: b.ball.ripe, at: now)

proc again(b: var Ball; k: Kept) =
  b = initBall(k.seed)
  b.turn = k.turn
  b.ripe = k.ripe

func isFresh(fx: Effects; k: Kept): bool = fx.now - k.at < KeptFor

proc show(list: var Posed; fx: Effects; b: BallSeen; bones: openArray[Mat4]) =
  var figure = fx.figureOf(b.owner + 1, b.team)
  figure.yours = fx.isMine(b.owner)
  add list, Drawn(body: Ball, figure: figure), bones, BallBones,
    [vec(b.ball.numbers[0], b.ball.numbers[1], b.ball.numbers[2], b.ball.numbers[3])]

proc hold(p: var Props; list: var Posed; fx: Effects; prop: UnitSeen; star: HeldBall;
    bones: var openArray[Mat4]) =
  ## The ball at his feet, or that of his cardboard copy.
  let owner = prop.owner
  let isCopy = prop.prop == KhepStar
  let size = int(prop.look[0] + 0.5)
  var i = p.held.len - 1
  while i >= 0 and p.held.items[i].handle != prop.handle: dec i
  if i < 0:
    i = p.held.len
    add p.held, BallSeen(handle: prop.handle, owner: owner, isCopy: isCopy,
      ball: initBall(int(prop.handle.index)), r: prop.r, size: size)
    if i == p.held.len: return
  if not isCopy and owner != Nobody:
    if prop.r < p.held.items[i].r - 0.05:
      # He has kicked it, and makes a new one.
      p.kicked[owner] = p.held.items[i].kept(fx.now)
      p.held.items[i].ball = initBall(p.held.items[i].ball.seed + 4099)
      p.held.items[i].size = size
    if fx.isFresh(p.caught[owner]) and size >= p.held.items[i].size and
        prop.r > p.held.items[i].r:
      again p.held.items[i].ball, p.caught[owner]
      p.caught[owner] = Kept()
  if size > p.held.items[i].size: p.held.items[i].grownAt = fx.now
  p.held.items[i].team = prop.team
  p.held.items[i].r = prop.r
  p.held.items[i].size = size
  p.held.items[i].isSeen = true
  var at = prop.p.at(prop.h + prop.r)
  var r = prop.r
  var up: float32 = 0
  if star.isOn and not isCopy:
    at = star.at
    r = star.r
    up = star.up
  if p.held.items[i].isKnown: roll p.held.items[i].ball, at - p.held.items[i].at, r
  p.held.items[i].at = at
  p.held.items[i].isKnown = true
  var burns: float32 = if Burning in prop.flags: 1 else: 0
  if fx.heroAt(owner) and not isCopy:
    burns *= fx.seen.units[owner].look[3]
    p.held.items[i].ball.ripe = fx.seen.units[owner].look[1]
  p.held.items[i].burn = toward(p.held.items[i].burn, burns, 14, fx.dt)
  let away = unit(vec3(prop.look[2], 0, prop.look[3]))
  pose p.held.items[i].ball, BallLook(at: at, r: r, burn: p.held.items[i].burn, hasHim: true,
    him: unit(away * (up - 1) + vec3(0, up, 0)), swell: swellAt(fx.now - p.held.items[i].grownAt),
    camera: fx.eye.at), fx.clock, bones
  show list, fx, p.held.items[i], bones

proc fly(p: var Props; list: var Posed; fx: Effects; shot: ShotSeen;
    bones: var openArray[Mat4]) =
  let owner = shot.by
  var i = p.flying.len - 1
  while i >= 0 and p.flying.items[i].handle != shot.handle: dec i
  if i < 0:
    i = p.flying.len
    var fresh = BallSeen(handle: shot.handle, owner: owner, team: shot.team,
      ball: initBall(int(shot.handle.index)), r: shot.r, was: shot.r)
    if owner != Nobody:
      if fx.isFresh(p.kicked[owner]): again fresh.ball, p.kicked[owner]
      else:
        for k in 0..<p.held.len:
          if p.held.items[k].owner == owner and not p.held.items[k].isCopy:
            again fresh.ball, p.held.items[k].kept(fx.now)
    add p.flying, fresh
    if i == p.flying.len: return
  if shot.r > p.flying.items[i].was + 0.05: p.flying.items[i].grownAt = fx.now
  p.flying.items[i].was = shot.r
  p.flying.items[i].r = toward(p.flying.items[i].r, shot.r, 9, fx.dt)
  let r = p.flying.items[i].r
  let at = shot.p.at(max(shot.h, r))
  if p.flying.items[i].isKnown: roll p.flying.items[i].ball, at - p.flying.items[i].at, r
  p.flying.items[i].at = at
  p.flying.items[i].isKnown = true
  p.flying.items[i].isSeen = true
  let burns: float32 = if shot.isOwn and owner != Nobody: fx.seen.units[owner].look[3] else: 0
  p.flying.items[i].burn = burns
  pose p.flying.items[i].ball, BallLook(at: at, r: r, burn: burns,
    swell: swellAt(fx.now - p.flying.items[i].grownAt), camera: fx.eye.at), fx.clock, bones
  show list, fx, p.flying.items[i], bones

proc bursts*(p: var Props; fx: Effects; e: Event) =
  ## Khep's ball breaks up, the kicked one or the one at his side.
  let owner = e.unit
  var b = BallSeen(owner: owner, team: fx.teamOf(owner), at: e.at.at(e.r), r: e.r,
    grownAt: fx.now, ball: initBall(int(e.shot.index)))
  var near: float32 = 6
  template look(it: BallSeen) =
    let far = distance(ground(it.at), e.at)
    if it.owner == owner and far < near:
      near = far
      b.ball = initBall(it.ball.seed)
      b.ball.turn = it.ball.turn
      b.burn = it.burn
      b.at.y = max(e.r, it.at.y)
  for i in 0..<p.held.len:
    if not p.held.items[i].isCopy: look p.held.items[i]
  for i in 0..<p.flying.len: look p.flying.items[i]
  add p.bursts, b

proc updateBalls(p: var Props; list: var Posed; fx: Effects; stars: array[MaxHeroes, HeldBall];
    bones: var openArray[Mat4]) =
  for u in FirstProp..MaxUnits - 1:
    let prop = fx.seen.units[u]
    if prop.isSeen and not prop.isPaper and prop.prop in {PropKind.KhepBall, KhepStar}:
      let star = if prop.owner >= 0: stars[prop.owner] else: HeldBall()
      hold p, list, fx, prop, star, bones
  for i in 0..<fx.seen.shots.len:
    let shot = fx.seen.shots.items[i]
    if shot.kind == KhepBall: fly p, list, fx, shot, bones
  for i in countdown(p.held.len - 1, 0):
    if p.held.items[i].isSeen: p.held.items[i].isSeen = false
    else: remove p.held, i
  for i in countdown(p.flying.len - 1, 0):
    if p.flying.items[i].isSeen: p.flying.items[i].isSeen = false
    else:
      let owner = p.flying.items[i].owner
      if owner != Nobody: p.caught[owner] = p.flying.items[i].kept(fx.now)
      remove p.flying, i
  for i in countdown(p.bursts.len - 1, 0):
    let t = (fx.now - p.bursts.items[i].grownAt) / BurstFor
    if t >= 1: remove p.bursts, i
    else:
      pose p.bursts.items[i].ball, BallLook(at: p.bursts.items[i].at, r: p.bursts.items[i].r,
        burn: p.bursts.items[i].burn * (1 - t), burst: t, camera: fx.eye.at), fx.clock, bones
      show list, fx, p.bursts.items[i], bones

# Laika's satellites

proc show(list: var Posed; fx: Effects; s: Satellite; faded: float32; bones: openArray[Mat4]) =
  var figure = fx.figureOf(0, s.team)
  figure.faded = faded
  add list, Drawn(body: FigureKind.Satellite, figure: figure), bones, SputnikBones,
    [vec(s.body.satellite[0], s.body.satellite[1], s.body.satellite[2], s.body.satellite[3]),
    vec(s.body.eye[0], s.body.eye[1], s.body.eye[2], s.body.eye[3])]

proc aside(s: Satellite; much: float32): Vec3 =
  ## Those that fall together come down around the spot.
  heading(float32(s.handle.index) * 2.4) * (1.15 * much)

func sizeOf(s: Satellite): float32 = s.share * (1 + 0.3 * (s.r - 2.6) / 0.8)

proc orbit(p: var Props; list: var Posed; fx: Effects; prop: UnitSeen;
    bones: var openArray[Mat4]) =
  var i = p.satellites.len - 1
  while i >= 0 and p.satellites.items[i].handle != prop.handle: dec i
  if i < 0:
    i = p.satellites.len
    add p.satellites, Satellite(handle: prop.handle, body: initSputnik(int(prop.handle.index)),
      share: if prop.prop == LaikaEcho: EchoSize else: 1)
    if i == p.satellites.len: return
  let falls = Hero3 in prop.flags
  let left = prop.look[3]
  let gone: float32 = if falls: 0 else: 1 - smooth(left / 0.7)
  let comes = smooth(prop.age / 0.42)
  var at = prop.p.at(prop.h)
  if falls: at = at + p.satellites.items[i].aside(1 - smooth((left - 0.05) / 0.4))
  # It turns round at each end of its line.
  let place = prop.look[1]
  let long = prop.look[2]
  let fast = min(20'f32, (long + Rebounds * min(4'f32, long / 2)) / 1.2)
  let v = clamp(prop.v.dot(prop.face) / max(fast, 1), -1, 1)
  let yaw = heading(prop.face) + (if place > long / 2: arccos(v) else: -arccos(v)) +
    (1 - comes) * 5
  if falls and p.satellites.items[i].isKnown and fx.dt > 0:
    let way = at - p.satellites.items[i].at
    p.satellites.items[i].fall = if far(way, Vec3()) < 1e-4: vec3(0, -1, 0) else: way
  p.satellites.items[i].at = at
  p.satellites.items[i].isKnown = true
  p.satellites.items[i].isSeen = true
  p.satellites.items[i].team = prop.team
  p.satellites.items[i].h = prop.h
  p.satellites.items[i].r = prop.r
  if falls: p.satellites.items[i].fallen += fx.dt
  let size = p.satellites.items[i].sizeOf * (0.22 + 0.78 * comes) * (1 - 0.6 * gone)
  pose p.satellites.items[i].body, SputnikLook(dt: fx.dt, at: at, yaw: yaw, pitch: -gone,
    size: size, open: if prop.age < 0.26 or gone > 0.12: 0'f32 else: 1'f32, charge: prop.look[0],
    lamp: if falls: 0'f32 else: fx.night * (1 - gone), falling: falls,
    fall: p.satellites.items[i].fall), fx.clock, bones
  let faded = smooth((gone - 0.45) / 0.55)
  if faded < 1: show list, fx, p.satellites.items[i], faded, bones

proc sticks(p: var Props; list: var Posed; fx: Effects; i: int; bones: var openArray[Mat4]): bool =
  ## It fell to the ground and sticks there for a moment. False once it is gone.
  if p.satellites.items[i].stuckAt < 0:
    if p.satellites.items[i].fallen == 0 or p.satellites.items[i].h > LowestBurst: return false
    p.satellites.items[i].stuckAt = fx.now
  let age = fx.now - p.satellites.items[i].stuckAt
  let gone = smooth((age - 0.62) / 0.23)
  result = gone < 1
  if result:
    let size = p.satellites.items[i].sizeOf
    let off = p.satellites.items[i].aside(1)
    let at = ground(p.satellites.items[i].at).at(0.5 * size)
    pose p.satellites.items[i].body, SputnikLook(dt: fx.dt, at: at, size: size * (1 - gone),
      open: 0.35, falling: true, fall: unit(off * -0.35 - vec3(0, 1, 0)), hasStuck: true,
      stuck: age), fx.clock, bones
    show list, fx, p.satellites.items[i], 0, bones

proc updateSatellites(p: var Props; list: var Posed; fx: Effects; bones: var openArray[Mat4]) =
  for u in FirstProp..MaxUnits - 1:
    let prop = fx.seen.units[u]
    if prop.isSeen and not prop.isPaper and
        prop.prop in {PropKind.LaikaSputnik, LaikaEcho}:
      orbit p, list, fx, prop, bones
  for i in countdown(p.satellites.len - 1, 0):
    if p.satellites.items[i].isSeen: p.satellites.items[i].isSeen = false
    elif not p.sticks(list, fx, i, bones): remove p.satellites, i

# Cardboard heroes

func facing(fx: Effects; p, face: Point): float32 =
  ## Towards the eye, turned a little where it goes.
  const Most: float32 = 0.75
  let eye = heading(ground(fx.eye.at) - p)
  let turn = angleDelta(eye, heading(face))
  let isAway = abs(turn) > 2
  let back = angleDelta(float32(PI), turn)
  result = eye + (if isAway: float32(PI) + clamp(back, -Most, Most) else: clamp(turn, -Most, Most))

proc show(list: var Posed; fx: Effects; b: BoardSeen; gone: float32) =
  var figure = fx.figureOf(0, b.team)
  figure.faded = gone
  add list, Drawn(body: Board, hero: b.hero, torn: b.falls and b.isTorn, figure: figure),
    [b.stand.placeOf.matrix, b.stand.topOf(foldOf(b.hero)).matrix], 2, []

proc stands(b: var BoardSeen; fx: Effects; prop: UnitSeen; goal: float32) =
  ## It rocks as it rolls along.
  let dt = min(0.1'f32, fx.dt)
  b.isSeen = true
  b.age += dt
  follow b.yaw, b.yaw.x + angleDelta(b.yaw.x, goal), 9, 1, dt
  if prop.hp < b.hp - 1: b.knock.v += 9
  b.hp = prop.hp
  let v = prop.v.length
  let rocks = b.walks.follow(min(1'f32, v / 3), 8, 1, dt)
  follow b.knock, 0, 14, 1, dt
  let comes = 1 - (0.5 + 0.5 * min(1'f32, b.age / 0.18))
  b.step += v * dt * float32(PI) / 0.95
  let roll = 0.1 * rocks * sin(b.step) + 0.12 * b.knock.x
  b.stand = Stand(yaw: b.yaw.x, roll: roll, lean: Lean + 0.05 * rocks * sin(b.step * 2 + 0.6),
    size: prop.size * (1 - comes * comes * 1.4),
    at: prop.p.at(prop.h + abs(sin(roll)) * 0.36 + 0.05 * rocks * abs(sin(b.step))))

proc tilt(b: var BoardSeen; dt: float32): float32 =
  ## Tips over, lies and vanishes: says how far it is gone, 1 at the end.
  let waits: float32 = if b.isTorn: 0.2 else: 0.14
  let takes: float32 = if b.isTorn: 0.3 else: 0.44
  b.age += min(0.1'f32, dt)
  let over = brushes.unit((b.age - waits) / takes)
  let lies = b.age - waits - takes
  let bounce: float32 = if lies > 0 and lies < 0.22: sin(lies / 0.22 * float32(PI)) * 0.1 else: 0
  let sways: float32 = if b.isTorn: 0
    else: 0.16 * sin(brushes.unit(b.age / waits) * float32(PI))
  let start = Lean + sways
  b.stand.lean = start + (-float32(PI) / 2 - start) * over * over * (0.4 + 0.6 * over) + bounce
  b.stand.at.y = 0.09 * b.stand.size * smooth((over - 0.6) / 0.4)
  if b.isTorn:
    b.stand.bend = 1.7 * smooth(b.age / 0.1)
    b.stand.bend += (0.06 - b.stand.bend) * smooth((over - 0.35) / 0.65)
  result = brushes.unit((lies - 1.2) / 0.22)

proc boardAt*(p: Props; at: Point): int =
  ## The one that stands within 3 m, or -1.
  result = p.boards.len - 1
  while result >= 0 and (p.boards.items[result].falls or
      not within(ground(p.boards.items[result].stand.at), at, 3)): dec result

proc unmask*(p: var Props; fx: Effects; copy: UnitSeen; hero: HeroKind) =
  ## What seemed to be a hero is a board. Tip it over next.
  add p.boards, BoardSeen(handle: copy.handle, team: copy.team, hero: hero, isSeen: true,
    stand: Stand(yaw: fx.facing(copy.p, copy.face), size: copy.size, at: copy.p.at(copy.h)))

proc tip*(p: var Props; fx: var Effects; i: int; isTorn: bool) =
  p.boards.items[i].falls = true
  p.boards.items[i].isTorn = isTorn
  p.boards.items[i].age = 0
  p.boards.items[i].stand.roll = 0
  let stand = p.boards.items[i].stand
  let at = ground(stand.at)
  let voice = fx.voice(at, 0.8, 1)
  if isTorn:
    throw fx, voice, Throw(p: at, count: 5, color: Card, size: 0.2, speed: 3.6,
      up: 4.5)
  let top = at + headingDir(stand.yaw) * (heightOf(p.boards.items[i].hero) * stand.size * 0.8)
  burst fx, voice, Burst(kind: Puff, at: top.at(0.2), r: 0.8, color: Paper, dur: 0.42,
    delay: if isTorn: 0.48 else: 0.56)

proc updateBoards(p: var Props; list: var Posed; fx: Effects) =
  for u in FirstProp..MaxUnits - 1:
    let prop = fx.seen.units[u]
    if prop.isSeen and not prop.isPaper and prop.prop == ItemCardboard and
        prop.owner >= 0:
      let goal = fx.facing(prop.p, prop.face)
      var i = p.boards.len - 1
      while i >= 0 and (p.boards.items[i].falls or p.boards.items[i].handle != prop.handle): dec i
      if i < 0:
        i = p.boards.len
        add p.boards, BoardSeen(handle: prop.handle, team: prop.team, hp: prop.hp,
          hero: fx.seen.units[prop.owner].hero, yaw: swingAt(goal))
      if i < p.boards.len: stands p.boards.items[i], fx, prop, goal
  for i in countdown(p.boards.len - 1, 0):
    var gone: float32 = if p.boards.items[i].isSeen: 0 else: 1
    if p.boards.items[i].falls: gone = p.boards.items[i].tilt(fx.dt)
    p.boards.items[i].isSeen = false
    if gone < 1: show list, fx, p.boards.items[i], gone
    else: remove p.boards, i

proc update*(p: var Props; list: var Posed; fx: Effects; stars: array[MaxHeroes, HeldBall];
    bones: var openArray[Mat4]) =
  ## Goes on by `fx.dt` and lists what there is to draw. `bones` is room for
  ## one figure's.
  updateBalls p, list, fx, stars, bones
  updateSatellites p, list, fx, bones
  updateBoards p, list, fx

func kept*(p: Props): int =
  ## How much is remembered, for tests.
  p.held.len + p.flying.len + p.bursts.len + p.satellites.len + p.boards.len
