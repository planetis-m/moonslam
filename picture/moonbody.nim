## The moon's body: where it hangs, falls, rolls, runs, strikes a core and
## goes home; what it feels; which colour its band has. Its marks, dust and
## glow are in `moonfx`.

import std/[colors, math]
import kit/[geometry, springs]
import ../core/ticks
import ../game/[arena, state]
import ../rig/[maths, moon, moon_mind]
import brushes, buildings, figures

type
  Band = object
    was, now: Color
    k: float32 = 1            ## how far the new colour has come round
    at: float32               ## from which side

  MoonBody* = object
    tie*: Vec3                ## where the crab's rope hangs from it
    ring*: Vec3               ## its middle, which the rope runs to
    up*: Vec3                 ## square to the ring that the rope is fast to
    reach*: float32           ## that ring's radius
    isTied*: bool             ## the rope holds it
    moon: MoonRig
    mind: MoonMind
    roll: MoonRoll
    plight: Plight
    numbers: array[49, Vec4]
    isFresh, wasAir, turns, isBlack: bool
    phase: MoonPhase
    x, z, still, blowFrom, stride: float32
    t, warnedAt, popAt, blowAt, thenAt: Seconds
    hit, into, start: Vec3
    band: Band
    next: MoonMood            ## what it feels at `thenAt`, unless that is -1
    overFor: float32          ## seconds since the match ended
    legs, hangX, hangZ, leanX, leanZ: Spring
    heading, tilt, free, veil, seen, full, disc: Spring

const
  Unowned = Color(0xD9DCF2FF'u32)
  Fallen: float32 = 0.42      ## seconds that it takes the core to give way
  SlamTime = float32(MoonSlamFor) * TickTime
  BackTime = float32(MoonBackFor) * TickTime
  DropTime = float32(MoonDropFor) * TickTime
  SlamRise = float32(DawnAfter) * TickTime - Fallen
  SlamOut: float32 = 1.15
  SlamHeight: float32 = 5
  RingHeight: float32 = 39
  FarSize: float32 = 1.3
  TeamVeil: float32 = 0.62

proc initMoonBody*(): MoonBody =
  ## For each match.
  result = MoonBody(moon: initMoon(1), mind: initMind(1), into: Upright.x, heading: startAt(0),
    tilt: startAt(0), free: startAt(0), veil: startAt(0), seen: startAt(1), full: startAt(0),
    disc: startAt(1), legs: startAt(0), isFresh: true, turns: true, thenAt: -1, popAt: -99,
    blowAt: -99, band: Band(was: Unowned, now: Unowned))

proc hear*(m: var MoonBody; s: Snapshot; e: Event) =
  let at = s.units[MoonPlace].p
  let by = e.unit
  let isKnown = by != Nobody and s.units[by].kind == HeroUnit and s.units[by].isSeen
  case e.kind
  of MoonTurned:
    case s.moon.phase
    of Drop:
      calm m.mind
      forget m.mind
    of Play:
      hit m.moon.dent, Upright.y, 0.42
      feel m.mind, Flattened, 1.25, 5
    of Up, Slam, Back: discard
  of RopeTaken:
    roped m.mind, int(by) + 1
    let to = s.units[CrabPlace].p - at
    let far = max(4'f32, to.length)
    let side: float32 = if e.count == 0: 1 else: -1
    m.hangX.v += to.x / far * 3 + side * 3.5
    m.hangZ.v += to.z / far * 6
  of DawnBroke: hit m.moon.dent, Upright.y, 0.36
  of MoonHit:
    let way = e.dir.at
    let long = length(way)
    let much = min(1'f32, e.amount / 16)
    let feels = 0.22 + 0.4 * much
    if isKnown:
      m.blowFrom = heading(s.units[by].p - at)
      m.blowAt = m.t
    if e.amount < 3:
      if long > 0.05: hit m.moon.dent, unit(way), 0.035, -0.1
      kick m.moon.face, MouthOpen, 1
      if m.plight.still: feel m.mind, Startled, 0.5, 1, 1.4
      m.still = 0
      if isKnown: watch m.mind, int(by) + 1, 1.2
    else:
      if long > 0.05: hit m.moon.dent, unit(way), 0.05 + 0.16 * much, -0.15
      elif isKnown: hit m.moon.dent, unit((at - s.units[by].p).at), 0.05, 0
      kick m.moon.face, MouthOpen, 2 + 9 * much
      kick m.moon.face, Eyes, 3 + 9 * much
      feel m.mind, Wince, feels, 2, 1.5
      m.next = if e.amount > 9: Furious else: Glare
      m.thenAt = m.t + feels
      m.still = 0
      if isKnown: watch m.mind, int(by) + 1, 2.6
  of MoonThudded:
    hit m.moon.dent, unit((at - e.at).at), min(0.34'f32, 0.05 + e.amount * 0.016)
    if e.amount > 11: feel m.mind, Dizzy, 1.5, 3
    elif e.amount > 5: feel m.mind, Wince, 0.5, 3
  of PostRung: feel m.mind, Sigh, 1.7, 4
  of MoonFlipped:
    m.popAt = m.t
    m.isFresh = true
    feel m.mind, Dizzy, 1.6, 4
  of MoonFedUp:
    calm m.mind
    feel m.mind, Furious, 0.6, 6, 1.6
    hit m.moon.dent, Upright.y, -0.3
  of CoreSlammed: calm m.mind
  of FxShown:
    if e.fx == LaikaTow: feel m.mind, Pulled, 0.8, 2
    elif e.fx == MossSave: feel m.mind, Wince, 0.6, 3
  else: discard

proc strike(m: var MoonBody; p: Point) =
  ## It hits the core on its side.
  let core = Cores[if p.x > 0: 1 else: 0]
  m.into = unit((p - core).at)
  m.hit = p.at
  hit m.moon.dent, m.into, 0.3

func hauledUp(share: float32): float32 =
  ## Up in three pulls.
  let t = clamp((share - 0.14) / 0.86, 0, 1) * 3
  let n = min(2'f32, floor(t))
  let r = t - n
  result = smoother((n + 0.55 * smoother(r) + 0.45 * r) / 3)

proc looksAhead(m: var MoonBody; fx: Effects; v: Point; speed: float32) =
  ## What it is about to run into.
  m.plight.wall = Unmet
  m.plight.core = Unmet
  if m.plight.phase != Play or speed < 1:
    m.plight.ahead = flat(m.plight.at) + vec3(0, 0, 0.01)
    if m.plight.phase != Up:
      m.plight.ahead = m.plight.ahead + (m.plight.you - m.plight.at) * 0.5
  else:
    let dir = v * (1 / speed)
    let p = fx.seen.units[MoonPlace].p
    var hit = firstHit(p, dir, 26, MoonRadius)
    for i in 0..<fx.seen.walls.len:
      let wall = fx.seen.walls.items[i]
      let other = Solid(a: wall.a, b: wall.b, r: wall.half, isLong: true).meets(p, dir, hit.d,
        MoonRadius)
      if other.hit: hit = other
    if hit.hit and -v.dot(hit.normal) > 3.5: m.plight.wall = hit.d / speed
    for team in 0..1:
      let to = Cores[team] - p
      let along = to.dot(dir)
      let off = abs(to.x * dir.z - to.z * dir.x)
      let reach = CoreRadius + MoonRadius
      if along > 0 and off < reach:
        let d = along - sqrt(reach * reach - off * off)
        if d < hit.d + 0.5:
          m.plight.core = max(0'f32, d) / speed
          m.plight.wall = Unmet
    m.plight.ahead = offset(p, dir, hit.d + MoonRadius).at(1.5)

proc feelsHands(m: var MoonBody; fx: Effects) =
  ## Who rides or pushes it.
  m.plight.hasRider = false
  m.plight.hasPusher = false
  if m.plight.phase == Play:
    let ball = fx.seen.units[MoonPlace]
    let speed = ball.v.length
    for u in 0..<MaxHeroes:
      let hero = fx.seen.units[u]
      if fx.heroAt(u):
        let far = distance(hero.p, ball.p)
        if hero.h > 4.4 and far < 2.4:
          m.plight.hasRider = true
          m.plight.rider = hero.p.at(hero.h)
        elif hero.hero == Khep and far < MoonRadius + 1.9 and hero.v.length > 1 and
            speed > 0.8 and speed < 5.5 and (ball.p - hero.p).dot(hero.v) > 0:
          m.plight.hasPusher = true
          m.plight.pusher = u + 1

proc fasten(m: var MoonBody; fx: Effects; at: Vec3; size: float32) =
  ## Where the rope is fast: high up, on the crab's side.
  let ahead = axesOf(m.roll.q).z
  let turn = max(0'f32, arccos(clamp(ahead.y, -1, 1)) - 0.7)
  let up = unit(flat(ahead)) * sin(turn) + vec3(0, cos(turn), 0)
  m.ring = at
  m.up = up
  m.reach = (MoonRadius + 0.14) * size
  let aside: float32 = if fx.seen.team == 1: 6 else: -6
  let way = flat(fx.seen.units[CrabPlace].p.at - at) + vec3(0, 0, aside)
  m.tie = at + unit(way.across(up)) * m.reach

proc eclipses(m: var MoonBody; fx: var Effects) =
  ## The black disc slides over it and off again.
  let isOn = fx.seen.isEclipsed
  let was = m.disc.x
  if isOn and not m.isBlack:
    m.isBlack = true
    m.disc = startAt(1)
  if m.isBlack:
    follow m.disc, (if isOn: 0'f32 else: -1), 7.5, fx.dt
    let side: float32 = if was > 0.1 and m.disc.x <= 0.1: -1
      elif was > -0.05 and m.disc.x <= -0.05: 1 else: 0
    if side != 0 and m.phase == Play and not isOn:
      let at = m.ring + fx.eye.right * (0.92 * side * MoonRadius) -
        fx.eye.up * (0.39 * side * MoonRadius)
      burst fx, fixedVoice(1), Burst(kind: Glint, at: at, r: 3.4, color: Color(0xFFF6DCFF'u32),
        second: Color(0xFFD98AFF'u32), core: White, dur: 0.42)
    if not isOn and m.disc.x < -0.995: m.isBlack = false

proc colors(m: var MoonBody; fx: Effects; turn: Quat) =
  ## The band takes the colour of the side it goes for.
  if m.band.k >= 1 and fx.seen.moon.phase != Slam:
    let side = fx.seen.moon.side
    let want = if side == NoTeam: Unowned else: fx.teamColor(1 - side)
    if want != m.band.now:
      m.band = Band(was: m.band.now, now: want, k: 0,
        at: if m.t - m.blowAt < 1.5: m.blowFrom else: m.heading.x)
  m.band.k = min(1'f32, m.band.k + fx.dt / 0.38)
  let k = smoother(m.band.k)
  let a = heading(m.band.at).seenFrom(axesOf(turn))
  m.numbers[8] = ink(m.band.was, if k >= 1: 1.1'f32 else: k * 1.05)
  m.numbers[7] = ink(m.band.now, arctan2(a.z, a.x) / Tau)

proc cracks(m: var MoonBody; slams: int; age: float32) =
  ## Each core it struck has left its mark. `age`: of the newest, or -1.
  var grown = default(array[96, float32])
  for k in 0..<48: grown[k] = 1
  for n in 0..<8:
    let much: float32 = if n < slams: 1
      elif n == slams and age >= 0: (if age < 0.35: age / 0.35 elif age < 3: 1.2'f32 else: 1)
      else: 0
    for i in 0..<6:
      grown[(8 + n) * 6 + i] = if i >= 1 and much > 1: 1.01'f32
        else: clamp(much * 6 - float32(i), 0, 1)
  for k in 0..<24:
    m.numbers[25 + k] = vec(grown[k * 4], grown[k * 4 + 1], grown[k * 4 + 2], grown[k * 4 + 3])
  let all = if age >= 0: slams + 1 else: slams
  m.numbers[9] = vec(one(slams >= 1), one(slams >= 2), one(slams >= 3), one(slams >= 4))
  m.numbers[10] = vec(one(all >= 2), one(all >= 5), 0, 0)

proc write(m: var MoonBody) =
  ## The numbers of its look that `Moon` knows.
  m.numbers[0] = m.moon.at
  m.numbers[1] = m.moon.light
  m.numbers[2] = m.moon.face.lids
  m.numbers[3] = m.moon.face.wrinkles
  m.numbers[4] = m.moon.gaze[0]
  m.numbers[5] = m.moon.gaze[1]
  m.numbers[6] = m.moon.spin
  let turned = m.moon.turned
  m.numbers[12] = vec(turned.x.x, turned.x.y, turned.x.z, 0)
  m.numbers[13] = vec(turned.y.x, turned.y.y, turned.y.z, 0)
  m.numbers[14] = vec(turned.z.x, turned.z.y, turned.z.z, 0)
  for k in 0..<5:
    m.numbers[15 + k] = vec(m.moon.face.upper[k].x, m.moon.face.upper[k].y, 0, 0)
    m.numbers[20 + k] = vec(m.moon.face.lower[k].x, m.moon.face.lower[k].y, 0, 0)

proc isOverhead(fx: Effects; at: Vec3): bool =
  ## Whether the camera sits right under it, looking up.
  let to = at - fx.eye.at
  let ahead = -dot(to, fx.eye.back)
  result = ahead > 0 and ahead / length(to) > 0.72

proc place(m: var MoonBody; fx: Effects; age, dropped, sinks: float32): Vec3 =
  ## Where its lowest point is. `dropped`: seconds since it struck a core, or -1.
  let ball = fx.seen.units[MoonPlace]
  result = ball.p.at(ball.h)
  if dropped >= 0:
    let t = clamp((dropped - Fallen) / SlamRise, 0, 1)
    let way = m.into * (SlamOut * smoother(t))
    let rise = if t < 0.55: 1 - t / 0.55 else: (t - 0.55) / 0.45
    result = vec3(m.hit.x + way.x, SlamHeight * (1 - rise * rise), m.hit.z + way.z)
  let sways = wave(m.t, 0.83) * 0.55 + wave(m.t, 1.31, 1) * 0.25
  let bobs = wave(m.t, 0.6) * 0.35 + sinks
  case fx.seen.moon.phase
  of Back:
    let n = smoother(age / BackTime * 1.15)
    result.x += (ball.p.x - result.x) * n
    result.z += (ball.p.z + sways * n - result.z) * n
    result.y += (RingHeight - MoonRadius + bobs * n - result.y) * hauledUp(age / BackTime)
    m.hangX = startAt(ball.p.x)
    m.hangZ = startAt(ball.p.z)
  of Up:
    if m.isFresh:
      m.hangX = startAt(ball.p.x)
      m.hangZ = startAt(ball.p.z)
    result = vec3(m.hangX.follow(ball.p.x, 2.6, fx.dt, 0.45), RingHeight - MoonRadius + bobs,
      m.hangZ.follow(ball.p.z, 2.6, fx.dt, 0.45) + sways)
    m.start = result
  of Drop:
    if m.isFresh and m.start.y == 0: m.start = ball.p.at(RingHeight - MoonRadius)
    let share = min(1'f32, age / DropTime)
    let n = smoother(share * 1.4)
    result = vec3(m.start.x + (ball.p.x - m.start.x) * n, m.start.y * (1 - share * share),
      m.start.z + (ball.p.z - m.start.z) * n)
  of Play, Slam: discard

proc watches(m: var MoonBody; fx: Effects) =
  ## After the match it looks at the core that flies off.
  let isOver = fx.seen.isOver
  m.overFor = if isOver: m.overFor + fx.dt else: 0
  m.plight.ended = isOver and fx.seen.team != NoTeam
  m.plight.won = m.plight.ended and fx.seen.winner == fx.seen.team
  m.plight.hasShow = isOver and fx.seen.winner != NoTeam and m.overFor < FlightFor
  if m.plight.hasShow: m.plight.show = flyingCore(1 - fx.seen.winner, m.overFor)

proc update*(m: var MoonBody; list: var Posed; fx: var Effects; bones: var openArray[Mat4]) =
  ## Goes on by `fx.dt` and lists it.
  let ball = fx.seen.units[MoonPlace]
  let now = fx.seen.moon
  let dt = fx.dt
  let phase = now.phase
  m.t += float64(dt)
  if phase != m.phase:
    case phase
    of Slam: strike m, ball.p
    of Drop:
      m.isFresh = true
      m.turns = true
    of Up: m.isFresh = true
    of Back: hit m.moon.dent, Upright.y, 0.16
    of Play: discard
    m.phase = phase
  if m.thenAt >= 0 and m.t > m.thenAt:
    feel m.mind, m.next, 1.3, 1
    m.thenAt = -1
  # it is announced: it sinks, and swings about
  m.plight.warned = phase == Up and now.warned
  if not m.plight.warned: m.warnedAt = 0
  elif m.warnedAt == 0: m.warnedAt = m.t
  let warned: float32 = if m.plight.warned: float32(m.t - m.warnedAt) else: 0
  let sinks: float32 = if warned != 0:
      -1.1 * hump(warned / 0.7) + 0.14 * sin(warned * 6.1) - 0.5 * smoother(warned / 9)
    else: 0
  let struck: float32 = if phase == Slam: now.age
    elif phase == Back: SlamTime + now.age
    else: -1
  if struck >= 0:
    let much = 0.4 * (1 - smoother((struck - Fallen + 0.12) / 0.12))
    if much > 0: hold m.moon.dent, m.into, much
  var foot = m.place(fx, now.age, struck, sinks)
  # it pops out of Mira's hole
  let popped = float32(m.t - m.popAt) / 0.42
  if popped < 1:
    let left = 1 - popped
    foot.y += -5.8 * left * left * left + 3.2 * popped * left * (1 - 0.4 * popped)
  fx.moon.foot = foot
  let isPlay = phase == Play
  let isInAir = isPlay and ball.h > 0.35
  let rolling = if struck >= 0: Vec3() else: ball.v.at
  let speed = length(rolling)
  let runs = now.isFed and isPlay
  if m.wasAir and not isInAir and isPlay:
    hit m.moon.dent, Upright.y, 0.22
    feel m.mind, Queasy, 0.9, 2
  m.wasAir = isInAir
  # fed up, it walks on legs
  let legs = max(0'f32, m.legs.follow(one(runs), (if runs: 17'f32 else: 30), dt,
    (if runs: 0.45'f32 else: 1)))
  if runs:
    m.stride += speed / 5.4 * Tau * dt + (if speed < 2: 9 * dt * (1 - speed / 2) else: 0'f32)
    if speed > 1:
      follow m.heading, m.heading.x + wrapAngle(yawOf(rolling) - m.heading.x), 10, dt
  if legs > 0.001:
    foot.y += (-LegY + LegLong - MoonRadius - 0.12) * legs + 0.3 * abs(sin(m.stride)) * legs
  let at = vec3(foot.x, foot.y + MoonRadius, foot.z)
  m.plight.phase = phase
  m.plight.age = if m.plight.warned: warned else: now.age
  m.plight.at = at
  m.plight.speed = speed
  m.plight.air = isInAir
  m.plight.fed = runs
  m.plight.dark = fx.seen.isEclipsed
  m.still = if isPlay and not now.isFed and not isInAir and speed < 0.3: m.still + dt else: 0
  m.plight.still = m.still > 0.6
  let eye = fx.eye.at
  m.plight.you = eye
  looksAhead m, fx, ball.v, ball.v.length
  feelsHands m, fx
  watches m, fx
  var heroes = default(array[MaxHeroes, MoonHero])
  var count = 0
  for u in 0..<MaxHeroes:
    let hero = fx.seen.units[u]
    if hero.isSeen:
      heroes[count] = MoonHero(id: u + 1, at: hero.p.at(hero.h), ground: fx.heroAt(u),
        sky: hero.where == Sky)
      inc count
  step m.mind, m.plight, heroes.toOpenArray(0, count - 1), dt
  go m.moon.face, m.mind.mood, m.mind.more, m.mind.haste, dt
  # which way the face turns
  let look = m.mind.look
  let toEye = unit(eye - at)
  let aside = unit(look - at)
  let by = if m.isFresh: Vec3() else: vec3(foot.x - m.x, 0, foot.z - m.z)
  var way = unit(toEye - vec3(0, 0.3, 0))
  if runs:
    way = vec3(toEye.x * 0.8, toEye.y * 0.42 - 0.05, toEye.z * 0.8) +
      heading(m.heading.x) * 0.75
  elif phase == Drop: way = vec3(toEye.x, toEye.y * 0.85 - 0.05, toEye.z)
  elif phase == Up and eye.y > 60:
    way = vec3(toEye.x, toEye.y * 0.86, toEye.z) + aside * 0.16
  elif phase == Back: way = toEye + vec3(0, 0.1, 0)
  else: way = way + aside * (if m.plight.hasShow: 0.75'f32 else: 0.3)
  let rolls = (isPlay and not isInAir and not runs and popped >= 1) or
    (struck >= 0 and struck < Fallen)
  let isOnGround = rolls and length(by) < 4
  if m.turns:
    face m.roll, way
    m.turns = false
  var free: float32 = 0.4
  if phase != Up or m.plight.warned:
    follow m.free, (if not rolls: 1'f32 elif struck >= 0: 0.5 else: max(0'f32, 1 - speed / 3.2)),
      9, dt
    free = m.free.x
  step m.roll, dt, (if isOnGround: by else: Vec3()), (if rolls: rolling else: Vec3()), toEye,
    unit(way), free,
    (if isInAir or runs or popped < 1: 2.4'f32 elif phase == Up: 0.4 else: 1)
  m.x = foot.x
  m.z = foot.z
  let size = 1 + (FarSize - 1) * smoother((eye.y - 50) / 40) * smoother(foot.y / RingHeight)
  m.isTied = (phase == Up and not m.plight.warned) or phase == Back
  fasten m, fx, at, size
  # it sways
  let tilt: float32 = if m.moon.face.now[FacePart.Dazed] > 0.4: 0.13 * wave(m.t, 3.1)
    elif runs: 0.1 * sin(m.stride)
    elif phase == Back: 0.1 * sin(now.age * 2.6)
    elif warned != 0: 0.26 * sin(warned * 4.7) * exp(-warned * 0.45) + 0.05 * sin(warned * 5.3)
    else: 0
  follow m.tilt, tilt, (if warned != 0: 16'f32 else: 8), dt
  var turn = m.roll.q
  if abs(m.tilt.x) > 1e-4: turn = rotation(toEye, m.tilt.x) * turn
  if phase == Up:
    let x = m.leanX.follow(-0.055 * m.hangX.v, 5, dt, 0.4)
    let z = m.leanZ.follow(0.055 * m.hangZ.v, 5, dt, 0.4)
    turn = rotation(Upright.z, x) * (rotation(Upright.x, z) * turn)
  if phase == Drop: hold m.moon.dent, Upright.y, -0.1, 0
  if phase == Up or m.mind.mood == Asleep:
    hold m.moon.dent, Upright.y, 0.03 * wave(m.t, 1.9), one(phase != Up)
  if phase == Drop:
    m.full = startAt(1 - smoother(now.age / (DropTime - 0.22)))
  else:
    if m.isFresh: m.full = startAt(1)
    follow m.full, 1, 9, dt
  m.isFresh = false
  # an eclipse hides it from the other team
  let me = fx.seen.me
  let far: float32 = if fx.heroAt(me): distance(fx.seen.units[me].p, ground(foot)) else: 99
  follow m.veil, one(fx.seen.isEclipsed and not now.isHidden), 9, dt
  follow m.seen, (if now.isHidden: TeamVeil * smoother((9.2 - far) / 2.4) else: 1'f32), 8, dt
  eclipses m, fx
  m.numbers[11] = vec((if m.veil.x > 0.995: 1'f32 else: max(0'f32, m.veil.x)), float32(m.t),
    one(m.isBlack), (if abs(m.disc.x) < 0.004: 0'f32 else: m.disc.x))
  colors m, fx, turn
  cracks m, int(now.slams) - (if struck >= 0: 1 else: 0), struck
  update m.moon, MoonView(dt: dt, at: at, turn: turn, size: size, look: look,
    full: 0.045 + 0.955 * m.full.x, legs: legs, heading: m.heading.x, stride: m.stride,
    eye: eye, right: fx.eye.right), bones
  write m
  let shown = m.seen.x
  if shown > 0.02 and (phase != Up or fx.isOverhead(at)):
    let faded: float32 = if shown > 0.985: 0 elif shown < 0.62: 1 - shown * 0.55
      else: 1 - (shown - 0.62) / 0.38
    add list, Drawn(body: Moon, figure: Figure(team: m.band.now,
      outline: m.band.now != Unowned, shadow: foot.y < 9, clear: Moon,
      fade: if shown < 0.62: Hidden else: Sketch, faded: faded)), bones, MoonBones,
      m.numbers
