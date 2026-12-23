## What Khep's abilities look like: marks like drawn hieroglyphs, and the hands
## of the sun. The ball itself is posed by the rig.

import std/math
import kit/types
import ../../core/[points, pools]
import ../../game/[defs, state]
import ../brushes

type KhepMark {.pure.} = enum
  ## What khep.ink draws, with the numbers each reads.
  Ray     ## length, bend, width, hand; how open, 1 or -1 side, start
  Bow     ## radius, half its angle, width, gaps; -, -, seed
  Print   ## radius, how strong, turn
  Star    ## radius, points lit, how grown
  Blaze   ## radius, how far along, turn

const
  Yolk = Color(0xFFD25EFF'u32)
  Amber = Color(0xE0922AFF'u32)
  Dusty = Color(0xEADFCEFF'u32)
  Lilac = Color(0xB9A5DDFF'u32)
  Violet = Color(0x8F82CFFF'u32)
  Fire = Color(0xFF9A2EFF'u32)
  Radii: array[4, float32] = [0.8, 1.2, 1.6, 2] ## of the ball, by its size
  PrintFor: float32 = 0.8
  ShoveFor: float32 = 0.2
  BumpFor: float32 = 0.26
  TurnFor: float32 = 0.28
  SizeFor: float32 = 0.62
  FlatFor: float32 = 0.5
  IgniteFor: float32 = 0.5
  HopFor: float32 = 0.42

type Ball = object
  ## The one he pushes, where the player sees it.
  isOn: bool
  p: Point
  h, r: float32               ## `h` is that of its middle

func ballOf(fx: Effects; u: UnitId): Ball =
  result = Ball()
  if fx.heroAt(u):
    for i in FirstProp..<MaxUnits:
      let prop = fx.seen.units[i]
      if prop.isSeen and prop.prop == KhepBall and prop.owner == u:
        result = Ball(isOn: true, p: prop.p, h: prop.h + prop.r, r: prop.r)
        if u in fx.hasBall:
          result.p = ground(fx.balls[u])
          result.h = fx.balls[u].y

proc put(fx: var Effects; mark: KhepMark; p: Point; h, room: float32; way: Point; color: Color;
    numbers: array[7, float32]) =
  ## `room` is half the square that the mark needs.
  if room > 0.01:
    let ink = fx.inkFor(color)
    fx.print if mark in {KhepMark.Star, Blaze}: KhepAir else: KhepInk,
      [vec(p.x, h, p.z, room), vec(way.x, 0, way.z, float32(ord(mark))),
      vec(numbers[0], numbers[1], numbers[2], numbers[3]),
      vec(numbers[4], numbers[5], numbers[6], 0),
      vec(packed(ink.light), packed(ink.shade), 0, 0)]

proc dustAside(fx: var Effects; voice: Voice; p, dir: Point; r, go: float32;
    delay: float32 = 0) =
  ## Two clouds, to the left and right behind `dir`.
  for side in [perpendicular(dir), -perpendicular(dir)]:
    fx.burst voice, Burst(kind: Puff, at: p.at(0.25), r: r, color: Dusty, second: Lilac,
      dir: (side - dir * 0.4).at(0.1), go: go, dur: 0.42, delay: delay)

# The ball

proc roll(fx: var Effects; p, dir: Point; r, way, step: float32; team: int8) =
  ## Presses a compass into the ground once a turn; `way` is how far the ball has
  ## come, `step` how far since the last frame.
  let around = Pi * 2 * r
  if step < 3 and floor(way / around) != floor((way - step) / around):
    fx.start Moment(kind: KhepPrint, team: team, p: p, dir: dir, r: 0.25 + 0.36 * r), PrintFor

proc print(fx: var Effects; p, dir: Point; size, strong: float32; color: Color) =
  fx.put Print, p, 0, size * 1.25, dir, color, [size, strong, heading(dir), 0, 0, 0, 0]

proc khepPrint*(fx: var Effects; m: Moment; age: float32) =
  let t = age / PrintFor
  fx.print m.p, m.dir, m.r * (0.8 + 0.2 * min(1'f32, t * 8)), 1 - smooth((t - 0.35) / 0.65),
    fx.teamColor(m.team)

proc khepBall*(fx: var Effects; prop: UnitSeen; gone: float32) =
  ## Its prints while he rides on it.
  if fx.heroAt(prop.owner) and Hero1 in fx.seen.units[prop.owner].flags and gone == 0 and
      prop.h < 0.2:
    fx.roll prop.p, prop.face, prop.r, prop.look[1], prop.v.length * fx.dt, prop.team

proc khepBall*(fx: var Effects; shot: ShotSeen; gone: float32) =
  ## Q: the kicked ball leaves a band and prints.
  discard fx.fly(shot, gone, ShotLook(color: Yolk, size: shot.r, width: 0.625 * shot.r,
    life: 0.17, isFlat: true, isQuiet: true))
  if gone == 0 and shot.h < shot.r + 0.2:
    fx.roll shot.p, shot.dir, shot.r, shot.flown, shot.speed * fx.dt, shot.team

# Blows

proc bow(fx: var Effects; p, dir: Point; r, half, width, gaps, seed: float32; color: Color) =
  fx.put Bow, p, 0, r + 0.2, dir, color, [r, half, width, gaps, 0, 0, seed]

proc khepShove*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  fx.start Moment(kind: KhepShove, by: by, p: e.at, dir: e.dir, r: e.r,
    voice: fx.plainVoice(e.at, by), seed: float32(int(e.amount) mod 7)), ShoveFor

proc khepShove*(fx: var Effects; m: Moment; age: float32) =
  ## Before the ball, or before him while he rides on it.
  let t = age / ShoveFor
  let ball = fx.ballOf(m.by)
  let rides = fx.heroAt(m.by) and Hero1 in fx.seen.units[m.by].flags
  var p = m.p
  var r = m.r - 0.55
  if ball.isOn and not rides:
    p = ball.p
    r = ball.r + 0.16
  fx.bow p, m.dir, r + 0.5 * arrived(t), if rides: 0.55'f32 else: 1.02'f32,
    0.42 * (1 - t * t) * m.voice.size, smooth(t * 1.1), m.seed, fx.ownerColor(m.by)

proc khepBump*(fx: var Effects; e: Event) =
  ## Riding, he shoves somebody aside.
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.4, BumpFor, by, UnitId(e.other))
  fx.start Moment(kind: KhepBump, by: by, voice: voice, p: e.at, dir: e.dir,
    seed: e.amount), BumpFor
  fx.dustAside voice, e.at, e.dir, 0.7, 1.2

proc khepBump*(fx: var Effects; m: Moment; age: float32) =
  let t = age / BumpFor
  fx.bow m.p, m.dir, 0.9 + 0.8 * arrived(t), 1.15, 0.5 * (1 - t * t) * m.voice.size,
    smooth(t * 1.1), m.seed, fx.ownerColor(m.by)

proc khepKick*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let p = offset(e.at, e.dir, -0.8 * e.r)
  let voice = fx.voice(p, 1.5, 0.3, by)
  fx.dustAside voice, p, -e.dir, 0.9, 1.5
  fx.burst voice, Burst(kind: Pop, at: p.at(max(0.6'f32, e.r * 0.8)), r: 1.5 + 0.2 * e.amount,
    color: Yolk, second: Amber, points: 4, dur: 0.2, pull: -0.6)
  fx.spray voice, Spray(kind: Spark, at: p.at(e.r * 0.8), count: 8, color: Cream,
    second: fx.ownerColor(by), speed: 12, up: 2, dir: e.dir.at, spread: 0.7)
  fx.light voice, p.at(0.8), 3.4, Yolk, dur = 0.2

proc khepTurn*(fx: var Effects; e: Event) =
  ## The ball brakes and comes back.
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.4, TurnFor, by)
  fx.start Moment(kind: KhepTurn, by: by, voice: voice, p: e.at, dir: -e.dir,
    r: e.r), TurnFor
  fx.dustAside voice, e.at, e.dir, 0.7, 1.2

proc khepTurn*(fx: var Effects; m: Moment; age: float32) =
  let t = age / TurnFor
  fx.bow m.p, m.dir, m.r + 0.2 + 0.45 * arrived(t), 0.95, 0.4 * (1 - t * t) * m.voice.size,
    smooth(t * 1.1), 3, fx.ownerColor(m.by)

proc tellSize(fx: var Effects; e: Event; delay: float32) =
  ## A star over the ball whose lit points tell its size.
  let by = UnitId(e.unit)
  fx.start Moment(kind: KhepSize, by: by, voice: fx.plainVoice(e.at, by), p: e.at, r: e.r,
    amount: e.amount, seed: delay), SizeFor + delay

proc khepSize*(fx: var Effects; m: Moment; age: float32) =
  let t = (age - m.seed) / SizeFor
  if t < 0: return
  let ball = fx.ballOf(m.by)
  let p = if ball.isOn and within(ball.p, m.p, 2): ball.p else: m.p
  let wide = 0.95 * m.voice.size
  let grown = if t < 0.25: 1.12 * arrived(t / 0.2) - 0.12 * smooth((t - 0.16) / 0.09)
    else: 1 - smooth((t - 0.76) / 0.24)
  fx.put Star, p, 2 * m.r + 0.75 + 0.3 * arrived(t), wide, Point(),
    fx.ownerColor(m.by), [wide, m.amount + 1, grown, 0, 0, 0, 0]

proc khepGrow*(fx: var Effects; e: Event) =
  fx.tellSize e, 0
  fx.spray fx.plainVoice(e.at, UnitId(e.unit)), Spray(kind: Star, at: e.at.at(e.r),
    count: 7, color: Yolk, second: Amber, speed: 5, up: 3, size: 0.24, radius: e.r)

proc khepMerge*(fx: var Effects; e: Event) =
  ## The ball is back at his feet.
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, e.r, 0.3, by)
  fx.burst voice, Burst(kind: Hoop, at: e.at.at(0.12), r: e.r * 0.9, start: 1.9,
    color: Yolk, second: fx.ownerColor(by), up: vec3(0, 1, 0), points: 6, dur: 0.22)
  fx.dustAside voice, e.at, -e.dir, 0.7, 1.1
  if e.amount > 0: fx.tellSize e, 0.14

proc khepFlat*(fx: var Effects; e: Event) =
  ## Somebody was run over; the rig squashes them.
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.6, FlatFor, by, UnitId(e.other))
  fx.start Moment(kind: KhepFlat, by: by, voice: voice, p: e.at, dir: e.dir), FlatFor
  fx.dustAside voice, e.at, -e.dir, 0.6, 1.3

proc khepFlat*(fx: var Effects; m: Moment; age: float32) =
  let t = age / FlatFor
  fx.print m.p, m.dir, 1.6 * m.voice.size * (0.75 + 0.25 * arrived(t * 3)),
    1 - smooth((t - 0.5) / 0.5), fx.ownerColor(m.by)

proc khepBurst*(fx: var Effects; e: Event) =
  ## The ball falls apart.
  let voice = fx.voice(e.at, 1.2, 0.4, UnitId(e.unit))
  fx.spray voice, Spray(kind: Star, at: e.at.at(e.r), count: 9, color: Yolk,
    second: Amber, speed: 6, up: 4, size: 0.26, radius: e.r * 0.7)
  for side in [headingDir(0.7), -headingDir(0.7)]:
    fx.burst voice, Burst(kind: Puff, at: e.at.at(0.4), r: 0.9, color: Lilac, second: Violet,
      dir: side.at(0.1), go: 1.3, dur: 0.4)

proc khepMount*(fx: var Effects; e: Event) =
  fx.dustAside fx.voice(e.at, 0.8, 0.4, UnitId(e.unit)), e.at, e.dir, 0.7, 0.9

proc khepOff*(fx: var Effects; e: Event) =
  ## Dust where he jumps, and where he lands.
  let voice = fx.voice(e.at, 0.9, 0.4, UnitId(e.unit))
  fx.burst voice, Burst(kind: Puff, at: e.at.at(0.3), r: 0.8, color: Dusty, second: Lilac,
    dir: (-e.dir).at(0.1), go: 1.2, dur: 0.4)
  fx.dustAside voice, offset(e.at, e.dir, 4), e.dir, 0.8, 1, HopFor

# R, the sun

proc khepCast*(fx: var Effects; e: Event) =
  if e.slot == R and Repeated notin e.marks:
    fx.start Moment(kind: KhepWindUp, by: UnitId(e.unit)), e.amount

proc khepWindUp*(fx: var Effects; m: Moment; age: float32) =
  ## A charge that stays over the ball.
  if fx.heroAt(m.by) and (age < 0.1 or fx.seen.units[m.by].act == CastR):
    let ball = fx.ballOf(m.by)
    let at = if ball.isOn: ball.p.at(ball.h + ball.r + 0.15) else: fx.handOf(m.by)
    let t = age / m.dur
    fx.hold Held(kind: HeadKind.Charge, at: at, color: Yolk, second: Amber,
      r: 0.9 * sizeFor(fx.loudness(ground(at), m.by)), grown: 0.25 + 0.75 * t * t,
      side: fx.ownerColor(m.by), seed: float32(m.by), pull: 0.8)

proc khepIgnite*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 2 + e.r, IgniteFor, by)
  fx.start Moment(kind: KhepIgnite, by: by, voice: voice, p: e.at, r: e.r,
    amount: e.amount), IgniteFor
  fx.spray voice, Spray(kind: Spark, at: e.at.at(e.r), count: 22, color: Cream, second: Fire,
    speed: 10, up: 8, radius: e.r * 0.8)
  fx.light voice, e.at.at(1), 4.2, Yolk, dur = 0.3
  fx.shake 0.12, e.at

proc khepIgnite*(fx: var Effects; m: Moment; age: float32) =
  let ball = fx.ballOf(m.by)
  let p = if ball.isOn and within(ball.p, m.p, 2): ball.p else: m.p
  let wide = (2 + m.r) * m.voice.size
  fx.put Blaze, p, m.r, wide, Point(), fx.ownerColor(m.by),
    [wide, age / IgniteFor, m.amount, 0, 0, 0, 0]

const
  Spin: float32 = 0.13        ## radians a second
  RayWidth: float32 = 0.93
  Apart: float32 = Pi * 2 / 16 ## the angle between two rays

func rayAt(sun: SunKept; i: int): float32 = sun.turn + float32(i) * Apart
  ## Its own place.

proc drawRays(fx: var Effects; sun: SunKept; r, grown, open: float32; color: Color) =
  let strong = 0.72 + 0.28 * fx.loudness(sun.p)
  let start = sun.r * 0.45
  for i in 0..high(sun.rays):
    let ray = sun.rays[i]
    let long = ray.long * grown
    if long >= start + 0.1:
      let bend = clamp(angleDelta(ray.turn, sun.rayAt(i)), -0.9, 0.9)
      fx.put Ray, sun.p, 0, r, headingDir(ray.turn), color,
        [long, long * tan(bend) / 4, 0.13 * strong,
        strong * RayWidth * (0.45 + 0.55 * unit(long / (0.5 * r))), unit(ray.open) * open,
        if i mod 2 == 1: 1'f32 else: -1'f32, start]

proc reach(fx: var Effects; sun: var SunKept; zone: ZoneSeen): Bits =
  ## Two hands take hold of every foe in the light. Says which are busy.
  result = Bits(0)
  for u in 0..<MaxHeroes:
    let foe = fx.seen.units[u]
    let far = distance(foe.p, sun.p)
    if foe.team != zone.team and fx.heroAt(u) and far <= zone.r + 0.8 * foe.size:
      let way = heading(foe.p - sun.p)
      let at = (way - sun.turn) / Apart
      let close = unit((sun.r + 0.9 - far + 1.05 * foe.size) / 0.8)
      for k in 0..1:
        let n = (int(floor(at)) + k + 64 * sun.rays.len) mod sun.rays.len
        if n notin result:
          result.incl n
          let off = min(0.7'f32, (0.34 + (0.75 * foe.size + 0.1) * close) / max(0.6'f32, far))
          let goal = if k == 0: way - off else: way + off
          let long = max(sun.r + 0.5, min(zone.r - 0.95,
            far - 1.05 * foe.size * (1 - close) + 0.1 * close))
          sun.rays[n].turn += angleDelta(sun.rays[n].turn, goal) * (1 - exp(-7 * fx.dt))
          sun.rays[n].long = sun.rays[n].long.toward(long, 7, fx.dt)
          sun.rays[n].open = sun.rays[n].open.toward(1, 10, fx.dt)

proc rest(fx: Effects; sun: var SunKept; i: int; zone: ZoneSeen) =
  ## A ray that holds nobody goes back to its own place.
  let n = float32(i)
  let sway = 0.04 * sin(fx.now * 1.1 + n * 2.4) + 0.025 * sin(fx.now * 2.3 + n * 1.1)
  sun.rays[i].turn += angleDelta(sun.rays[i].turn, sun.rayAt(i)) * (1 - exp(-6 * fx.dt))
  if zone.wait <= 0:
    let long = (zone.r - 0.98) * (0.965 + sway)
    let short = min(long, sun.r + 0.55 + 8 * sway)
    let open = if zone.left < 0.5: 0'f32 else: (0.86 + 2 * sway) * (1 - 0.7 * sun.calm)
    sun.rays[i].long = sun.rays[i].long.toward(blend(long, short, smooth(sun.calm)), 8, fx.dt)
    sun.rays[i].open = sun.rays[i].open.toward(open, 13, fx.dt)
  else:
    sun.rays[i].long = max(0'f32, zone.r * fillOf(zone) - 0.55)
    sun.rays[i].open = sun.rays[i].open.toward(0, 6, fx.dt)

proc khepSun*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  let color = fx.teamColor(zone.team)
  let by = UnitId(zone.by)
  var i = 0
  while i < high(fx.suns) and fx.suns[i].zone != zone.handle: inc i
  if gone > 0:
    fx.warn zone, gone
    if fx.suns[i].zone == zone.handle:
      let sun = fx.suns[i]
      fx.drawRays sun, zone.r, (1 - smooth(gone)) * smooth(zone.left / 0.5), 1 - gone, color
    return
  if fx.suns[i].zone != zone.handle:
    # In the place of the one that nobody has drawn for longest.
    i = 0
    for k in 0..high(fx.suns):
      if fx.suns[k].seenAt < fx.suns[i].seenAt: i = k
    let isLit = zone.wait < -0.2
    fx.suns[i] = SunKept(zone: zone.handle, turn: lot(seedOf(zone.handle), 1, 1) * Pi * 2,
      r: Radii[0], isLit: isLit, calm: if isLit: 1'f32 else: 0'f32)
    for k in 0..high(fx.suns[i].rays): fx.suns[i].rays[k].turn = fx.suns[i].rayAt(k)
  var sun = fx.suns[i]
  let ball = fx.ballOf(by)
  sun.p = if ball.isOn and within(ball.p, zone.p, 2.5): ball.p else: zone.p
  sun.r = sun.r.toward(Radii[clamp(int(zone.look), 0, 3)], 9, fx.dt)
  sun.turn += Spin * fx.dt
  sun.seenAt = fx.now
  var moved = zone
  moved.p = sun.p
  fx.warn moved, 0
  if zone.wait <= 0 and not sun.isLit:
    sun.isLit = true
    let voice = fx.voice(sun.p, 2, 0.4, by)
    fx.light voice, sun.p.at(1), 4.2, Yolk, dur = 0.3
    fx.spray voice, Spray(kind: Spark, at: sun.p.at(sun.r), count: 14, color: Cream,
      second: Fire, speed: 11, up: 4)
    fx.shake 0.14, sun.p
  if zone.wait < -0.8: sun.calm = min(1'f32, sun.calm + fx.dt * 2)
  let busy = if zone.wait <= 0: fx.reach(sun, zone) else: Bits(0)
  for k in 0..high(sun.rays):
    if k notin busy: fx.rest sun, k, zone
  fx.suns[i] = sun
  fx.drawRays sun, zone.r, smooth(zone.left / 0.5), 1, color

# Himself

proc showRipe(fx: var Effects; ball: Ball; size, ripe: float32) =
  ## How far the player's own ball is from its next size.
  let isFull = size > 2.5
  let back = normalized(ground(fx.eye.back))
  fx.edge circle(ball.p, ball.r + 0.2, back), Line(ink: fx.inkFor(Yolk).light,
    width: if isFull: 0.035'f32 else: 0.075'f32, least: if isFull: 1.6'f32 else: 2.4'f32,
    dash: if isFull: 0'f32 else: -1'f32, on: 0.6 * ripe, rank: Calm, k: 0.9)

proc wayHome(fx: var Effects; ball: Ball; shot: ShotSeen; shown: float32) =
  ## A dashed line from the returning ball to where it will lie.
  let far = distance(shot.p, ball.p)
  let part = (far - shot.r - 0.15 - ball.r) * shown
  if part > 0.1:
    let dir = direction(shot.p, ball.p)
    let p = offset(shot.p, dir, shot.r + 0.15)
    fx.path [p, offset(p, dir, part)], Route(ink: fx.inkFor(fx.teamColor(shot.team)).light,
      width: 0.075, dash: 0.9, run: fraction(fx.now * 7 / 0.9) * 0.9,
      rank: if fx.isFoe(shot.team): Danger else: Ours)

proc khepSelf*(fx: var Effects; u: UnitId) =
  let he = fx.seen.units[u]
  let ball = fx.ballOf(u)
  if fx.isMine(u) and ball.isOn and he.look[1] > 0.01 and he.look[2] < 0.5:
    fx.showRipe ball, he.look[0], he.look[1]
  var returning = -1
  for i in 0..<fx.seen.shots.len:
    let shot = fx.seen.shots.items[i]
    if shot.kind == KhepBall and shot.by == u and shot.isOwn and shot.under: returning = i
  if returning >= 0 and ball.isOn:
    fx.khep[u].shown = min(1'f32, fx.khep[u].shown + fx.dt * 9)
    let shot = fx.seen.shots.items[returning]
    fx.wayHome ball, shot, fx.khep[u].shown
  else: fx.khep[u].shown = 0
  # Dust where the moon rolls that he pushes.
  let moon = fx.seen.units[MoonPlace]
  if he.where == Ground and Hero2 in he.flags and moon.v.length > 0.4:
    if fx.now - fx.khep[u].dustAt > 0.42:
      fx.khep[u].dustAt = fx.now
      let away = direction(moon.p, he.p)
      let side = perpendicular(away) * (if fx.roll < 0.5: 1'f32 else: -1'f32)
      fx.burst fx.plainVoice(moon.p, u), Burst(kind: Puff, r: 0.5, color: Dusty, second: Lilac,
        at: (moon.p + away * 1.3 + side * 0.8).at(0.15), dir: side.at(0.1), go: 0.6, dur: 0.4)
