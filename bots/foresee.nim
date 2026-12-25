## What bots work out ahead of time: where others will be, shots off the walls,
## how to kick the moon, and what is about to hurt.

import std/math
import ../core/[points, pools, ticks]
import ../game/[arena, defs, moon, motion, state]
import nav

const
  # Shots off the walls
  MostBanks = 16
  MostCorners = 8
  EdgeMirrors = 8
  WallMirrors = 32

  # The moon
  PostPlace: float32 = 24.5   ## the gong before each core, on the middle line
  PostRoom: float32 = 4.4     ## from the middle line, for a moon to pass it
  PostAround: float32 = 5.1
  AlarmFor = ticks(3)
  WellKicked: float32 = 0.3   ## share of a kick that helps, for one that scores
  ScoreFor = ticks(2.6)
  EdgeOfAim: float32 = 0.65   ## of a shot that hits the moon beside its middle

  # Danger
  SoonShots: float32 = 1.1    ## seconds
  ShotsNear: float32 = 45
  LegsAhead: float32 = 60
  BodyIn: float32 = 0.15      ## how far a hero reaches into a zone
  ShotGap: float32 = 0.25
  FastProp: float32 = 5       ## from then on it runs people over
  FallsNear: float32 = 12
  FallsIn = ticks(3)
  RollsNear: float32 = 26
  RollStep: int32 = 6         ## ticks
  RollSteps = 12

type
  BankShot* = object
    ## A way to hit somebody with a shot, off at most two walls.
    dir*: Point
    bounces*: int
    far*: float32

  Banks* = List[MostBanks, BankShot]
  Corners* = List[MostCorners, Point] ## of a shot's way, from its start

  Mirror = object
    ## A flat side that shots bounce off, moved in by their radius.
    normal, a, b: Point
    d: float32

  Kick* = object
    ## How to send the moon somewhere.
    isPossible*: bool
    at*: Point                ## where to aim
    gain*: float32            ## share of the kick that helps
    scores*: bool             ## it reaches the enemy's core

  DangerKind* {.pure.} = enum
    InZone, OnTrack, FromShot, FromProp, FromWave, MoonFalls, MoonRolls

  DangerId* = object
    ## The same thing, seen again.
    kind*: DangerKind
    part*: int8               ## the leg of a shot's way
    handle*: Handle

  Area = enum
    Disc, Hollow, Slice, Box, Bar, Lane

  Danger* = object
    id*: DangerId
    at*, until*: int32
    hurts*: float32
    area: Area
    p, q, dir: Point          ## `q` is the other end of a `Bar`
    r, width: float32

  Dangers* = List[32, Danger]

# Where others will be

func placeSoon*(w: World; u: UnitId; time: float32): Point =
  ## Where a unit will be in `time` seconds if it keeps going, and stops at walls.
  let v = w.units[u].v
  let speed = v.length
  if w.units[u].motion.kind != Free: result = w.placeIn(u, int32(time * float32(TickRate)))
  elif speed < 0.3: result = w.units[u].p
  else:
    let dir = v * (1 / speed)
    result = offset(w.units[u].p, dir, openAhead(w.units[u].p, dir, speed * time, 0.8))

func leadShot*(w: World; p: Point; u: UnitId; speed: float32; wait: int32 = 0): Point =
  ## Where to aim from `p` to meet `u` with a shot fired after `wait`.
  result = w.units[u].p
  for i in 0..<3: result = w.placeSoon(u, seconds(wait) + distance(p, result) / speed)

# Shots off the walls

func mirror(normal, a, b: Point): Mirror =
  Mirror(normal: normal, a: a, b: b, d: a.dot(normal))

func sideOf(bar: Solid; normal: Point): Mirror =
  let far = bar.r + BankPad
  result = mirror(normal, offset(bar.a, normal, far), offset(bar.b, normal, far))

proc findMirrors(): array[EdgeMirrors + WallMirrors, Mirror] =
  result = default(array[EdgeMirrors + WallMirrors, Mirror])
  for i in 0..<EdgeMirrors:
    let edge = TheArena.edges[i]
    result[i] = mirror(edge.normal, offset(edge.a, edge.normal, BankPad),
      offset(edge.b, edge.normal, BankPad))
  for i in 0..<WallMirrors div 2:
    let wall = TheArena.walls[i]
    let normal = perpendicular(direction(wall.a, wall.b))
    result[EdgeMirrors + i * 2] = sideOf(wall, normal)
    result[EdgeMirrors + i * 2 + 1] = sideOf(wall, -normal)

let Mirrors: array[EdgeMirrors + WallMirrors, Mirror] = findMirrors()

func height(m: Mirror; p: Point): float32 = p.dot(m.normal) - m.d
func image(m: Mirror; p: Point): Point = offset(p, m.normal, -2 * m.height(p))

func crosses(m: Mirror; p, q: Point; at: var Point): bool =
  ## Whether the line from `p` to `q` meets the mirror from its front, and where.
  let a = m.height(p)
  let b = m.height(q)
  result = a > 0.02 and b < 0
  if result:
    at = lerp(p, q, a / (a - b))
    let way = m.b - m.a
    let along = (at - m.a).dot(way)
    result = along > 0 and along < way.dot(way)

func flies(w: World; a, b: Point; team: int8): bool =
  let far = distance(a, b)
  result = far < 0.1 or not w.shotMeets(a, direction(a, b), far - 0.05, BankPad, team).hit

func isSimpler(a, b: BankShot): bool =
  if a.bounces == b.bounces: a.far < b.far else: a.bounces < b.bounces

func insert(banks: var Banks; bank: BankShot) =
  ## In order; the worst has to go when there are too many.
  var i = banks.len
  if i < MostBanks: inc banks.len
  elif isSimpler(bank, banks.items[MostBanks - 1]): i = MostBanks - 1
  else: return
  while i > 0 and isSimpler(bank, banks.items[i - 1]):
    banks.items[i] = banks.items[i - 1]
    dec i
  banks.items[i] = bank

type Shooting = object
  ## A shot that is being planned.
  p: Point
  team: int8
  foe: UnitId
  speed, most: float32
  wait: int32

func placeAfter(w: World; s: Shooting; far: float32): Point =
  w.placeSoon(s.foe, seconds(s.wait) + far / s.speed)

func bankOnce(w: World; s: Shooting; m: Mirror; banks: var Banks) =
  var to = w.units[s.foe].p
  for i in 0..<2:
    if m.height(to) <= 0.05: return
    to = w.placeAfter(s, distance(s.p, m.image(to)))
  var at = Point()
  if m.height(to) > 0.05 and m.crosses(s.p, m.image(to), at):
    let far = distance(s.p, at) + distance(at, to)
    if far <= s.most and w.flies(s.p, at, s.team) and w.flies(at, to, s.team):
      insert banks, BankShot(dir: direction(s.p, at), bounces: 1, far: far)

func bankTwice(w: World; s: Shooting; m, n: Mirror; banks: var Banks) =
  let foe = w.units[s.foe].p
  if n.height(foe) <= 0.05: return
  var a = Point()
  var b = Point()
  let seen = n.image(foe)
  if not m.crosses(s.p, m.image(seen), a) or not n.crosses(a, seen, b): return
  let about = distance(s.p, a) + distance(a, seen)
  if about > s.most: return
  let to = w.placeAfter(s, about)
  if n.height(to) <= 0.05: return
  let image = n.image(to)
  if m.crosses(s.p, m.image(image), a) and n.crosses(a, image, b) and
      w.flies(s.p, a, s.team) and w.flies(a, b, s.team) and w.flies(b, to, s.team):
    insert banks, BankShot(dir: direction(s.p, a), bounces: 2,
      far: distance(s.p, a) + distance(a, b) + distance(b, to))

func bankShots*(w: World; h: UnitId; foe: UnitId; speed: float32; wait: int32; twice: bool;
    most: float32): Banks =
  ## The ways to hit `foe` straight, off one wall and, with `twice`, off two; the
  ## fewest bounces first.
  result = Banks()
  let s = Shooting(p: w.units[h].p, team: w.units[h].team, foe: foe, speed: speed, wait: wait,
    most: most)
  let aim = w.leadShot(s.p, foe, speed, wait)
  if w.flies(s.p, aim, s.team):
    insert result, BankShot(dir: direction(s.p, aim, w.units[h].face), far: distance(s.p, aim))
  # Those one could hit at all, the heroes' walls included.
  var near = List[72, Mirror]()
  for i in 0..<len(Mirrors): add near, Mirrors[i]
  for i in 0..<w.walls.top:
    if w.stands(i) and w.walls.items[i].stopsShots:
      let bar = asSolid(w.walls.items[i])
      add near, sideOf(bar, w.walls.items[i].normal)
      add near, sideOf(bar, -w.walls.items[i].normal)
  for i in 0..<near.len:
    if near.items[i].height(s.p) > 0.05:
      bankOnce w, s, near.items[i], result
      if twice:
        for k in 0..<near.len:
          if i != k: bankTwice w, s, near.items[i], near.items[k], result

func bouncePath*(w: World; p, dir: Point; far, r: float32; team: int8; bounces: int): Corners =
  ## The corners of a bouncing shot's way, from `p` to where `far` runs out.
  result = Corners()
  add result, p
  var at = p
  var way = dir
  var left = far
  var i = 0
  while i <= bounces and left > 0.001 and result.len < MostCorners:
    let hit = w.shotMeets(at, way, left, r, team)
    at = offset(at, way, hit.d)
    add result, at
    if not hit.hit: return
    left -= hit.d
    way = reflected(way, hit.normal)
    inc i

# The moon

func isAlarming*(w: World; team: int8): bool =
  ## Whether the moon is about to hit this team's core.
  w.moon.phase == Play and w.moon.ahead.side == team and w.hitsIn <= AlarmFor

func goalDir*(team: int8; p, v: Point; side: float32 = 1): Point =
  ## The way this team wants the moon to go from `p`: to the enemy's core, around
  ## the gong in front of it. `side` breaks ties.
  let foes = other(team)
  let way: float32 = if team == 0: 1 else: -1
  let core = Cores[foes]
  let far = p.x * way
  var to = core
  var room = CoreRadius + MoonRadius
  if far < PostPlace + 1.5:
    let z =
      if far < PostPlace: p.z * (abs(core.x) - PostPlace) / (abs(core.x) - far)
      else: p.z
    if abs(z) < PostRoom:
      let drift = p.z + v.z * 0.5
      var turn = side
      if drift > 0.8: turn = 1
      elif drift < -0.8: turn = -1
      let past: float32 = if far > PostPlace - 3: 3 else: 0
      to = point((PostPlace + past) * way, turn * PostAround)
      room = 0
  result = direction(p, to)
  if firstHit(p, result, max(0'f32, distance(p, to) - room), MoonRadius * 0.9).hit:
    result = towardCore(p, foes)

func pushDir*(v, goal: Point; power: float32): Point =
  ## The way to push with `power` so that a moon with speed `v` ends up going
  ## toward `goal`.
  let aside = v - goal * v.dot(goal)
  let far = aside.length
  let most = max(1.5'f32, power)
  let cure = if far > most: aside * (most / far) else: aside
  result = normalized(goal * most - cure, goal)

func aimBeside(w: World; h: HeroId; ball, goal: Point; kick: var Kick; sent: var Point) =
  ## A shot past the moon's middle sends it aside; finds the best such aim.
  let p = w.units[h].p
  let team = w.units[h].team
  let across = perpendicular(direction(p, ball))
  let reach = MoonRadius + EdgeOfAim
  var best = sent.dot(goal)
  for i in -3..3:
    let k = float32(i) * 0.25
    let q = offset(ball, across, k * reach)
    let way = direction(p, q)
    let dir = w.sendDir(team, offset(q, way, -sqrt(1 - k * k) * reach), way, true)
    if dir.dot(goal) > best + 0.03:
      best = dir.dot(goal)
      kick.at = q
      sent = dir

func planKick*(w: World; h: HeroId; slot: Slot; goal: Point; skill: float32): Kick =
  ## How to send the moon along `goal` with an ability, if that reaches it.
  let kind = w.heroes[h].kind
  let aiming = Heroes[kind].abilities[slot].aiming
  let radius = Heroes[kind].abilities[slot].radius
  let range = Heroes[kind].abilities[slot].range
  let isBank = Heroes[kind].abilities[slot].reach != Fixed
  let p = w.units[h].p
  let team = w.units[h].team
  result = Kick()
  if Heroes[kind].abilities[slot].damage.base == 0: return
  let ball = w.moonIn(Heroes[kind].abilities[slot].windup +
    (if aiming == Circle: ticks(0.5) else: ticks(0.12)))
  let far = distance(p, ball)
  result.at = ball
  var sent = direction(p, ball, w.units[h].face)
  case aiming
  of Line:
    if far - MoonRadius > (if isBank: 45'f32 else: range) or not w.isClear(p, ball, team): return
    if Heroes[kind].abilities[slot].reach == Bank and skill > 0.8:
      aimBeside w, h, ball, goal, result, sent
  of Circle:
    result.at = offset(ball, goal, -min(MoonRadius + radius * 0.4, radius + 1.3))
    if not within(p, result.at, range):
      result.at = offset(p, direction(p, result.at), range)
    if not within(result.at, ball, radius + MoonRadius * 0.6 - 0.3): return
    sent = direction(result.at, ball, sent)
  of Cone:
    if far > range + MoonRadius * 0.6: return
  of Myself:
    if far > radius + MoonRadius * 0.6 - 0.2: return
  if Glove in w.heroes[h].has: sent = goal
  let power = if slot == R: KickUltimate else: KickAbility
  let v = w.kicked(team, sent, power)
  result.isPossible = true
  result.gain = (v - w.units[MoonPlace].v).dot(goal) / power
  result.scores = result.gain > WellKicked and slot != Q and
    w.scores(ball, v, ScoreFor) == other(team)

# Danger

func depth*(d: Danger; p: Point): float32 =
  ## How far inside it a place is; negative outside.
  case d.area
  of Disc: result = d.r - distance(d.p, p)
  of Hollow:
    let far = distance(d.p, p)
    result = min(d.r - far, far - d.width)
  of Slice:
    let far = distance(d.p, p)
    if far < 0.6: result = 0.6
    else:
      let turn = d.width - abs(turnAngle(d.dir, p - d.p))
      result = min(d.r - far, sin(clamp(turn, -1.5, 1.5)) * far + BodyIn)
  of Box:
    let at = relative(d.p, d.dir, p)
    result = min(min(at.along + BodyIn, d.r - at.along), d.width - abs(at.side))
  of Bar: result = d.r - segmentDistance(p, d.p, d.q)
  of Lane: result = d.r - abs(relative(d.p, d.dir, p).side)

func hurts(kind: ZoneKind): bool =
  case kind
  of CoreHole, MossFlower, ItemParachuteSpot: false
  of CoreLanding, CoreShadow, ThumpFlop, DigbyUp, DigbyGrab, KhepSun, LaikaCrash, NoxPounce,
      MiraFlip, NewtBoom, NewtLetGo, NewtFall, ItemPiano: true

func hurts(kind: TrackKind): bool =
  case kind
  of HalleyTrail, DigbyRidge: false # it only hastens her team, or does nothing
  of LaikaScorch, ItemHotTrail: true

func danger(w: World; i: ZoneId): Danger =
  ## Of a zone.
  let zone = w.zones.items[i]
  result = Danger(id: DangerId(kind: InZone, handle: w.zones.handle(i)), at: zone.armAt,
    until: zone.until, hurts: (if zone.kind == CoreLanding: 1.2'f32 else: 1'f32), p: zone.p,
    dir: zone.dir, r: zone.r + BodyIn)
  case zone.shape
  of Circle: result.area = Disc
  of Ring:
    result.area = Hollow
    result.width = zone.width - BodyIn
  of Cone:
    result.area = Slice
    result.width = zone.width
  of Strip:
    result.area = Box
    result.width = zone.width + BodyIn

func addZones(list: var Dangers; w: World; h: HeroId) =
  let p = w.units[h].p
  let team = w.units[h].team
  for i in 0..<w.zones.top:
    if w.zones.place[i] in {New, Used} and w.zones.items[i].team != team and
        w.zones.items[i].affects != Allies and hurts(w.zones.items[i].kind) and
        within(w.zones.items[i].p, p, w.zones.items[i].r + 7):
      add list, w.danger(i)

func addTracks(list: var Dangers; w: World; h: HeroId) =
  for i in 0..<w.tracks.top:
    if w.tracks.place[i] in {New, Used} and w.tracks.items[i].team != w.units[h].team and
        w.tracks.items[i].affects != Allies and hurts(w.tracks.items[i].kind) and
        w.tracks.items[i].head > w.tracks.items[i].tail:
      let a = offset(w.tracks.items[i].p, w.tracks.items[i].dir, w.tracks.items[i].tail)
      let b = offset(w.tracks.items[i].p, w.tracks.items[i].dir, w.tracks.items[i].head)
      let half = w.tracks.items[i].half
      if segmentDistance(w.units[h].p, a, b) < half + 5:
        add list, Danger(id: DangerId(kind: OnTrack, handle: w.tracks.handle(i)), at: w.tick,
          until: w.tick + ticks(0.6), hurts: 0.45, area: Bar, p: a, q: b, r: half + 0.2)

func addShot(list: var Dangers; w: World; h: HeroId; i: ShotId) =
  ## Each leg of its way that comes close.
  let shot = w.shots.items[i]
  let p = w.units[h].p
  let reach = shot.r + w.units[h].r + ShotGap
  let far = min(min(LegsAhead, shot.range - shot.flown), shot.speed * SoonShots)
  let bounces = if shot.banks and not shot.under: int(shot.mostBounces - shot.bounces) else: -1
  var way = Corners()
  if bounces >= 0: way = w.bouncePath(shot.p, shot.dir, far, BankPad, shot.team, bounces)
  else:
    add way, shot.p
    add way, offset(shot.p, shot.dir, far)
  var flown: float32 = 0
  for k in 1..<way.len:
    let a = way.items[k - 1]
    let b = way.items[k]
    let leg = distance(a, b)
    if segmentDistance(p, a, b) < reach + w.units[h].stats.speed * 0.7:
      let along = clamp((p - a).dot(direction(a, b)), 0, leg)
      let at = w.tick + int32((flown + along) / shot.speed * float32(TickRate))
      add list, Danger(id: DangerId(kind: FromShot, part: int8(shot.bounces + int32(k)),
        handle: w.shots.handle(i)), at: at, until: at + 3, hurts: 1, area: Bar, p: a, q: b,
        r: reach)
    flown += leg

func addShots(list: var Dangers; w: World; h: HeroId) =
  for i in 0..<w.shots.top:
    if w.shots.place[i] in {New, Used} and w.shots.items[i].team != w.units[h].team and
        w.shots.items[i].homing == Nobody and
        within(w.shots.items[i].p, w.units[h].p, ShotsNear):
      addShot list, w, h, i

func addProps(list: var Dangers; w: World; h: HeroId) =
  ## What flies or rolls by itself, like Khep's sun.
  for i in 0..<w.props.top:
    let u = FirstProp + i
    if w.props.place[i] == Used and w.units[u].alive and
        w.units[u].team != w.units[h].team and not w.props.items[i].isSolid and
        w.units[u].h < 2 and w.props.items[i].until - w.tick >= ticks(0.7):
      let p = w.units[u].p
      let speed = distance(p, w.units[u].prev) * float32(TickRate)
      let dir = direction(w.units[u].prev, p)
      let at = relative(p, dir, w.units[h].p)
      let reach = w.units[u].r + BodyIn
      if speed >= FastProp and at.along > -reach and at.along - reach < SoonShots * speed and
          abs(at.side) < reach + w.units[h].stats.speed * 0.7:
        add list, Danger(id: DangerId(kind: FromProp, part: (if dir.x > 0: 1'i8 else: 0'i8),
          handle: w.props.handle(i)),
          at: w.tick + int32(max(0'f32, at.along - reach) / speed * float32(TickRate)),
          until: w.tick + int32((at.along + reach) / speed * float32(TickRate)), hurts: 1,
          area: Lane, p: p, dir: dir, r: reach)

func addMoon(list: var Dangers; w: World; h: HeroId) =
  let p = w.units[h].p
  let ball = w.units[MoonPlace].p
  let v = w.units[MoonPlace].v
  let tonight = Handle(generation: uint16(w.night))
  let lands = if w.moon.phase == Drop: w.moon.until else: w.moon.until + MoonDropFor
  if w.moon.phase in {Up, Drop} and w.moon.warned and lands - w.tick < FallsIn:
    if within(p, w.mark, FallsNear):
      add list, Danger(id: DangerId(kind: MoonFalls, handle: tonight), at: lands,
        until: lands + ticks(1.5), hurts: 1, area: Disc, p: w.mark, r: MoonDropRadius + 0.3)
  elif w.moon.phase == Play and w.units[MoonPlace].motion.kind == Free and
      v.x * (if w.units[h].team == 0: -1'f32 else: 1'f32) > 0.5 and
      v.length > MoonDangerous * 0.85 and within(ball, p, RollsNear):
    let reach = MoonRadius * 0.95 + w.units[h].r + 0.5
    for i in 0..<RollSteps:
      let time = int32(i) * RollStep
      if within(w.moonIn(time), p, reach + 1.5):
        add list, Danger(id: DangerId(kind: MoonRolls, handle: tonight),
          at: w.tick + max(0, time - ticks(0.1)), until: w.tick + time + ticks(0.5),
          hurts: 1.4, area: Bar, p: w.moonIn(max(0, time - 3 * RollStep)),
          q: w.moonIn(time + 6 * RollStep), r: reach)
        return

func dangers*(w: World; h: HeroId): Dangers =
  ## Everything near that is about to hurt `h`, waves aside.
  result = Dangers()
  addMoon result, w, h
  addZones result, w, h
  addTracks result, w, h
  addShots result, w, h
  addProps result, w, h

func waveIn*(w: World; h: HeroId): int32 =
  ## Ticks until the next enemy wave reaches `h`; very long without one.
  result = high(int32)
  let p = w.units[h].p
  for i in 0..<w.waves.top:
    if w.waves.place[i] in {New, Used} and h notin w.waves.items[i].hits and
        w.canTouch(w.waves.items[i].team, h):
      let far = distance(w.waves.items[i].p, p)
      let gap = far - w.waves.items[i].front - w.waves.items[i].thick / 2 - w.units[h].r * 0.5
      if gap >= -1 and far <= w.waves.items[i].reach + 1 and
          (w.waves.items[i].half >= Pi or
          abs(turnAngle(w.waves.items[i].dir, p - w.waves.items[i].p)) <
            w.waves.items[i].half + 0.12):
        let runs = int32(max(0'f32, gap) / w.waves.items[i].speed * float32(TickRate))
        result = min(result, max(0, w.waves.items[i].startAt - w.tick) + runs)
