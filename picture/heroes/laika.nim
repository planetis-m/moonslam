## What Laika's abilities look like: her ray and all that she and her satellites
## send out, drawn by one shader, `laika.signs`.

import std/math
import kit/types
import ../../core/points
import ../../game/[defs, state]
import ../brushes

const
  Ball = Color(0xE6EE58FF'u32)
  Olive = Color(0x98A42CFF'u32)
  Smoke = Color(0xEADFCEFF'u32)
  Shade = Color(0xB9A5DDFF'u32)
  SatelliteSpeed: float32 = 20
  JetSpeed: float32 = 19
  Hand = Vec3(x: -0.41, y: 1.63, z: 1.14) ## places on her body, as `spot` takes them
  Head = Vec3(x: 0.05, y: 2.09, z: 0)
  RayFor: float32 = 0.14      ## it tears once it has ended
  LaunchFor: float32 = 0.46
  FetchFor: float32 = 0.5
  ZapFor: float32 = 0.2
  TowFor: float32 = 0.85
  Deep: array[3, float32] = [0.2, 0.27, 0.33] ## her print, after so many crashes
  PrintStays: float32 = 1.2
  PrintCloses: float32 = 0.5
  LastWarning: float32 = 1.25 ## seconds to the crash when the mark below one goes

type
  Sign {.pure.} = enum
    ## In the shader's order.
    Arc, Paw, Flame, Bolt, Leash, Seam, Collar

  Lie {.pure.} = enum
    ## How it lies: `to` is a direction for the first two, else its other end.
    Flat, Facing, Between, FlatBetween

  Bow = object
    ## An arc that opens backwards.
    at, dir: Vec3
    r, least, thick, torn: float32
    line: float32 = 4
    loud: float32
    pull: float32 = 0.4
    lie: Lie = Facing

func spot(u: UnitSeen; place: Vec3): Vec3 =
  ## A place on her body in the pose in which it matters: aside, high, ahead.
  offset(offset(u.p, perpendicular(u.face), place.x * u.size), u.face, place.z * u.size)
    .at(u.h + place.y * u.size)

func satelliteAt(fx: Effects; u: UnitId): bool =
  u >= FirstProp and fx.seen.units[u].isSeen and
    fx.seen.units[u].prop in {PropKind.LaikaSputnik, LaikaEcho}

# The signs

proc sign(fx: var Effects; print: Print; kind: Sign; lie: Lie; at, to: Vec3; room: float32;
    p, r: Vec4; color: Color; pull: float32 = 0) =
  let ink = fx.inkFor(color)
  fx.print print, [vec(at.x, at.y, at.z, room),
    vec(to.x, to.y, to.z, float32(ord(kind) + 8 * ord(lie))), p, r,
    vec(packed(ink.light), packed(ink.shade), pull, 0)]

proc bow(fx: var Effects; print: Print; b: Bow; color: Color) =
  if b.r < 0.03 or b.torn >= 1: return
  let round = max(b.r * 1.02, b.least)
  fx.sign print, Arc, b.lie, b.at, b.dir, b.r * 1.02 + 0.05,
    vec(round, arcsin(b.r / round), b.thick, b.torn),
    vec(if b.r > 0.8: 5'f32 else: 3'f32, b.line, b.loud, 0), color, b.pull

proc paw(fx: var Effects; p, dir: Point; size, line: float32; color: Color;
    hatched: float32 = 0) =
  if size > 0.02:
    fx.sign LaikaSigns, Paw, Flat, p.at(0.02), dir.at, size, vec(size, 0, hatched, 0),
      vec(line, 0, 0, 0), color

proc flame(fx: var Effects; a, b: Vec3; width, hot, seed, line: float32; color: Color;
    tongues: bool) =
  if width > 0.015:
    fx.sign LaikaAir, Flame, Between, a, b, width * 2,
      vec(width, if tongues: 11'f32 else: 34'f32, hot, if tongues: 1'f32 else: 0'f32),
      vec(seed, line, 0, 0), color, 0.3

# Her ray

proc arcs(fx: var Effects; shot: ShotSeen; torn, loud: float32) =
  ## Three arcs, one behind the other.
  let color = fx.teamColor(shot.team)
  let k = 0.7 + 0.3 * sizeFor(fx.loudness(shot.p))
  for i in countdown(2, 0):
    let back = float32(i) * 0.62
    let there = unit((shot.flown - back + 0.25) / 0.35)
    let size = if i > 0: (shot.r - 0.12 * back) * (1 - 0.22 * float32(i)) * there else: shot.r
    fx.bow LaikaHigh, Bow(at: offset(shot.p, shot.dir, 0.42 * size - back).at(shot.h),
      dir: shot.dir.at, r: size, least: size * 1.35, torn: torn, lie: Flat, pull: 0.5,
      thick: (0.31 - 0.07 * float32(i)) * sqrt(shot.r) * (if i > 0: k else: 1'f32),
      line: if i > 0: 3.6'f32 else: 5.4'f32, loud: if i > 0: 0'f32 else: loud), color

proc laikaRay*(fx: var Effects; shot: ShotSeen; gone: float32) =
  let head = fx.fly(shot, gone, ShotLook(color: Ball, size: 0.7, width: 0.045, life: 0.07,
    reach: 2.6))
  if head.isOn: fx.arcs shot, 0, head.loud
  else:
    let t = gone * EndFor / RayFor
    var last = shot
    last.p = offset(shot.p, shot.dir, 0.9 * arrived(t))
    last.r += 0.12 * t
    last.flown += t
    fx.arcs last, 0.1 + 0.9 * t, 0

# Q

proc laikaLaunch*(fx: var Effects; e: Event) =
  ## A satellite leaves her hand.
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1, LaunchFor, by)
  if fx.heroAt(by) and voice.room > 0:
    let hand = fx.seen.units[by].spot(Hand)
    fx.light voice, e.at.at(1.6), 3, Ball, dur = 0.2
    fx.start Moment(kind: LaikaLaunch, by: by, to: UnitId(e.other), voice: voice,
      p: ground(hand), h: hand.y,
      ribbons: [fx.ribbon(voice, 0.07, 0.16, fx.ownerColor(by), Cream), 0'i32, 0'i32]), LaunchFor

proc laikaLaunch*(fx: var Effects; m: Moment; age: float32) =
  if not fx.satelliteAt(m.to): return
  let at = fx.seen.units[m.to].p.at(fx.seen.units[m.to].h)
  let hand = m.p.at(m.h)
  let dir = upright(at - hand)
  let far = far(hand, at) - 0.55
  if age < 0.4: fx.push m.ribbons[0], at
  for i in 0..2:
    let t = (age - 0.055 * float32(i)) / 0.34
    let way = min(0.3 + (3.6 - 0.8 * float32(i)) * arrived(t), far - 0.6 * float32(i))
    if t > 0 and t < 1 and way > 0.2:
      fx.bow LaikaAir, Bow(at: hand + dir * way, dir: dir, r: (0.26 + 0.62 * t) * m.voice.size,
        thick: 0.17 * m.voice.size, torn: smooth((t - 0.45) / 0.55)), fx.ownerColor(m.by)

proc laikaFetch*(fx: var Effects; e: Event) =
  ## She cheers a satellite on.
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1, FetchFor, by)
  fx.spray voice, Spray(kind: Spark, at: e.at.at(e.h - 0.4), count: 7, color: Cream,
    second: Ball, speed: 7, up: 2, size: 0.16, life: 0.36)
  fx.light voice, e.at.at(e.h), 4, Ball
  fx.start Moment(kind: LaikaFetch, by: by, to: UnitId(e.other), voice: voice),
    FetchFor

proc laikaFetch*(fx: var Effects; m: Moment; age: float32) =
  if not fx.heroAt(m.by) or not fx.satelliteAt(m.to): return
  let head = fx.seen.units[m.by].spot(Head)
  let way = fx.seen.units[m.to].p.at(fx.seen.units[m.to].h - 0.2) - head
  for i in 0..2:
    let far = age / FetchFor * 1.35 - 0.13 * float32(i)
    if far > 0 and far < 1:
      fx.bow LaikaAir, Bow(at: head + way * (0.1 + 0.8 * far), dir: way,
        r: (0.4 + 0.5 * far) * m.voice.size, thick: 0.2 * m.voice.size,
        torn: smooth((far - 0.6) / 0.4)), fx.ownerColor(m.by)

proc laikaZap*(fx: var Effects; e: Event) =
  ## A satellite strikes what is below it.
  let voice = fx.voice(e.at, 1, ZapFor, UnitId(e.unit), UnitId(e.other))
  if voice.room > 0:
    fx.start Moment(kind: LaikaZap, by: UnitId(e.unit), to: UnitId(e.other),
      voice: voice, p: e.at, dir: e.dir, h: e.h, amount: e.amount, seed: floor(fx.roll * 90)),
      ZapFor

proc laikaZap*(fx: var Effects; m: Moment; age: float32) =
  let p = offset(m.p, m.dir, SatelliteSpeed * age)
  var goal = offset(m.p, m.dir, 1).at(0.5)
  if m.to != Nobody and fx.seen.units[m.to].isSeen:
    let high = if m.to < MaxHeroes: fx.seen.units[m.to].h + 1.5 else: 0.6'f32
    goal = fx.seen.units[m.to].p.at(high)
  let width = 0.17 * m.voice.size * (if m.amount > 0: 1.35'f32 else: 1'f32)
  fx.sign LaikaAir, Bolt, Between, p.at(m.h - 0.45), goal, 0.42 + width * 2,
    vec(width, age / ZapFor, 0.42, 0), vec(m.seed, 5, 0, 0), fx.ownerColor(m.by), 0.6

proc laikaTow*(fx: var Effects; e: Event) =
  ## A satellite takes the moon on a leash.
  let by = UnitId(e.unit)
  fx.start Moment(kind: LaikaTow, by: by, to: UnitId(e.other),
    voice: fx.plainVoice(e.at, by)), TowFor

proc laikaTow*(fx: var Effects; m: Moment; age: float32) =
  if not fx.satelliteAt(m.to): return
  let t = age / TowFor
  let k = m.voice.size
  let color = fx.ownerColor(m.by)
  let gone = smooth((t - 0.72) / 0.28)
  let moon = fx.seen.units[MoonPlace].p
  let up = fx.seen.units[MoonPlace].h + MoonRadius * 1.05
  let p = fx.seen.units[m.to].p
  let far = distance(moon, p)
  if far > 17: return
  let dir = direction(moon, p)
  let r = MoonRadius * (1.04 + 0.5 * (1 - arrived(t / 0.12)) + 0.35 * gone)
  if gone < 1:
    fx.sign LaikaAir, Collar, Flat, moon.at(up), dir.at, r + 0.15, vec(r, 0.15, gone, 0),
      vec(4.4, 0, 0, 0), color, 0.5
  let reach = 1 - arrived((t - 0.72) / 0.28)
  if far > MoonRadius and reach > 0.02:
    let sway = 0.5 * exp(-9 * t) * cos(t * 38)
    fx.sign LaikaAir, Leash, Between, p.at(fx.seen.units[m.to].h - 0.3),
      offset(moon, dir, r).at(up), abs(sway) + 0.41 * k,
      vec(0.13 * k, sway, reach, 0.28 * k), vec(4.4, 0, 0, 0), color, 0.8

func timeUnder(fx: Effects; prop: UnitSeen): float32 =
  ## When the player is below it, `Far` if not within 0.8 s.
  result = Far
  for i in countdown(4, 0):
    let t = float32(i) * 0.2
    if within(fx.ears + (fx.drift - prop.v) * t, prop.p, prop.r + 0.72): result = t

proc laikaSputnik*(fx: var Effects; prop: UnitSeen; gone: float32) =
  ## The danger below a satellite and the line it flies along. Friends see
  ## only their own.
  var k = (1 - gone) * (1 - fx.calm)
  let isFoe = fx.isFoe(prop.team)
  if Hero3 in prop.flags: k *= smooth((prop.look[3] - LastWarning) / 0.15)
  else: k *= smooth((prop.look[3] - 0.45) / 0.25)
  if k <= 0 or not (isFoe or fx.isMine(UnitId(prop.owner))): return
  let ink = fx.sideInk(prop.team, prop.owner)
  let area = Area(shape: Circle, p: prop.p, dir: prop.face, r: prop.r)
  var much: float32 = 1
  if isFoe:
    much = fx.danger(keyOf(6, prop.handle), if gone > 0: Far else: fx.timeUnder(prop))
    if much > 0.01:
      fx.fill area, Hatch(ink: ink.light, wash: ink.shade, coast: 0.8, lines: 0.4 * much * k)
    fx.edge area, Line(ink: ink.light, width: (0.03 + 0.035 * much) * k, least: 1.6 + 0.8 * much,
      k: blend(fx.quiet(area.gap(fx.ears)), 1, much), dark: 0.3 + 0.5 * much, rank: Danger)
  else: fx.edge area, Line(ink: ink.light, width: 0.04 * k)
  if much > 0 and Hero3 notin prop.flags:
    var start = -prop.look[1]
    var finish = prop.look[2] - prop.look[1]
    if isFoe:
      let near = relative(prop.p, prop.face, fx.ears).along
      start = max(start, near - 7)
      finish = min(finish, near + 7)
    if finish - start >= 0.5:
      fx.path [offset(prop.p, prop.face, start), offset(prop.p, prop.face, finish)],
        Route(ink: ink.light, width: 0.045 * k * much, dash: 0.8, on: 0.45, dark: 0.4, k: 0.7,
        rank: Calm)

proc laikaEcho*(fx: var Effects; prop: UnitSeen; gone: float32) = fx.laikaSputnik prop, gone

# SPACE

proc laikaJet*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.1, 0.42, by)
  if by != Nobody: fx.laika[by].jetAt = fx.now
  for side in [perpendicular(e.dir), -perpendicular(e.dir)]:
    fx.burst voice, Burst(kind: Puff, at: offset(e.at, side, 0.3).at(0.35), r: 1.1,
      color: Smoke, second: Shade, go: 1.3, dir: (side - e.dir * 0.6).at(0.12), dur: 0.42)
  fx.spray voice, Spray(kind: Spark, at: e.at.at(0.4), count: 8, color: Cream, second: Ball,
    speed: 9, up: 1, dir: vec3(-e.dir.x, 0.2, -e.dir.z), spread: 0.9)
  fx.light voice, e.at.at(0.5), 4, Ball

proc laikaScorch*(fx: var Effects; track: TrackSeen; gone: float32) =
  ## Two seams that glow and burn, newest at the end.
  const
    Wide: float32 = 0.26
    Every: float32 = 0.95
  let area = Area(shape: Strip, p: offset(track.p, track.dir, track.tail), dir: track.dir,
    r: track.head - track.tail, w: track.half)
  if area.r < 0.05: return
  func heat(t: TrackSeen; way: float32): float32 {.nimcall.} =
    1 - (t.age - way / JetSpeed) / t.life
  if fx.isFoe(track.team):
    let ink = fx.inkFor(Foe)
    let much = (1 - gone) *
      fx.danger(keyOf(4, track.handle), if gone > 0: Far else: fx.timeInside(area, 0))
    if much > 0.01:
      fx.fill area, Hatch(ink: ink.light, wash: ink.shade, coast: 0.8, lines: 0.44 * much)
  let color = fx.teamColor(track.team)
  let side = perpendicular(track.dir)
  let seed = floor(seedOf(track.handle) * 40)
  for n in 0..1:
    let row = float32(n)
    let p = offset(track.p, side, (row - 0.5) * 0.9)
    let k = sizeFor(fx.loudness(offset(p, track.dir, (track.tail + track.head) / 2)))
    fx.sign LaikaSigns, Seam, FlatBetween, offset(p, track.dir, track.tail).at(0.02),
      offset(p, track.dir, track.head).at(0.02), Wide * 1.4, vec(Wide,
      smooth(track.heat(track.tail)), smooth(track.heat(track.head)), track.tail),
      vec(row * 3.7 + seed, 0, 0, 0), color
    for i in int(ceil(track.tail / Every))..int(track.head / Every):
      let nth = float32(i)
      let way = (nth + (lot(nth, n, 0) - 0.5) * 0.5) * Every
      let hot = track.heat(way)
      let high = smooth(hot * 2.2) * (0.7 + 0.6 * lot(nth + 9, n, 0)) * 0.85 * k * (1 - gone)
      if high >= 0.1 and way >= track.tail and way <= track.head:
        let foot = offset(offset(p, track.dir, way), side, (lot(nth + 5, n, 0) - 0.5) * Wide)
        fx.flame foot.at, offset(foot, track.dir, -0.12 * high).at(high), 0.3 * sqrt(high), hot,
          nth * 1.7 + row * 5 + seed, 2.6, color, tongues = true

# R

func pawWay(fx: Effects; p: Point; team, by: int8): Point =
  ## The way a paw points: away from her.
  let ahead = point(0, if team == 1: 1'f32 else: -1'f32)
  result = ahead
  if fx.heroAt(UnitId(by)) and not within(p, fx.seen.units[by].p, 0.5):
    result = direction(fx.seen.units[by].p, p)

proc laikaCrash*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## A paw grows where the satellites will hit.
  fx.warn zone, gone
  let t = fillOf(zone)
  if t < 1 and gone == 0:
    let grown = 0.4 + 0.6 * (0.45 * smooth(t * 3) + 0.55 * t * t * t)
    fx.paw zone.p, fx.pawWay(zone.p, zone.team, zone.by), zone.r * 0.98 * grown,
      if fx.isFoe(zone.team): 1'f32 else: 0.7'f32, fx.teamColor(zone.team), 0.16 + 0.44 * t * t

proc laikaBoom*(fx: var Effects; e: Event) =
  ## One of them hits. Each further one makes the print deeper.
  let by = UnitId(e.unit)
  let isFirst = e.amount == 0
  let voice = fx.voice(e.at, 2.1, 0.4, by)
  fx.burst voice, Burst(kind: Pop, at: e.at.at(0.9), r: 2.1, color: Ball, second: Olive,
    points: 13, dur: 0.26, pull: -1)
  if isFirst:
    for i in 0..2:
      let dir = headingDir(float32(i) * Pi * 2 / 3 + 0.7)
      fx.burst voice, Burst(kind: Puff, at: offset(e.at, dir, e.r * 0.62).at(0.3), r: 1,
        color: Smoke, second: Shade, dir: dir.at(0.15), go: 1.5, dur: 0.42)
  fx.throw voice, Throw(p: e.at, count: if isFirst: 7 else: 4, color: Earth, size: 0.34,
    speed: 5, up: 8)
  fx.spray voice, Spray(kind: Spark, at: e.at.at(0.6), count: 14, color: Cream,
    second: fx.ownerColor(by), speed: 15, up: 6)
  fx.light voice, e.at.at(0.8), 4, Ball, dur = 0.3
  fx.shake (if isFirst: 0.3'f32 else: 0.18'f32), e.at
  let team = fx.teamOf(by)
  if not isFirst: fx.stop LaikaCrash, by
  fx.start Moment(kind: LaikaCrash, by: by, team: team, p: e.at, r: e.r,
    dir: fx.pawWay(e.at, team, e.unit), nth: int32(min(2'f32, e.amount))),
    PrintStays + PrintCloses

proc laikaCrash*(fx: var Effects; m: Moment; age: float32) =
  ## The print in the floor, until it has closed.
  let left = 1 - smooth((age - PrintStays) / PrintCloses)
  let was = if m.nth > 0: Deep[m.nth - 1] else: 0'f32
  let pressed = 1 - exp(-70 * age) * (1 + 40 * age)
  let deep = was + (Deep[m.nth] - was) * pressed + 0.1 * exp(-16 * age) * sin(age * 50)
  let size = m.r * 0.98
  fx.print LaikaPaw, [vec(m.p.x, m.p.z, m.dir.x, m.dir.z),
    vec(size * (0.9 + 0.1 * left), max(0.01'f32, deep * left),
      0.8 * exp(-16 * age) + 1.02 * (1 - smooth((age - 0.08) / 0.5)), 0)]
  if age < 0.6:
    fx.paw m.p, m.dir, size, 2.6 * pow(1 - age / 0.6, 1.5'f32), fx.teamColor(m.team)

# All the time

proc jets(fx: var Effects; u: UnitSeen; since, strength: float32; color: Color) =
  ## The flames of her tanks: down first, then back, read off her pose.
  const Pose: array[5, array[4, float32]] = [[0.7, -0.9, -0.7, -0.86],
    [0.57, -0.64, -0.96, -0.57], [1.09, -0.58, -0.45, -1.02], [1.52, -0.37, 0.18, -1.11],
    [1.17, -0.81, -0.31, -1.07]] # where one is, high and ahead, and its way
  let t = clamp(since * 10, 0, 3.999)
  let i = int(t)
  var pose = Pose[i]
  for k in 0..3: pose[k] = blend(pose[k], Pose[i + 1][k], t - float32(i))
  for side in [-1'f32, 1]:
    let a = u.spot(vec3(side * 0.28, pose[0], pose[1]))
    let b = u.spot(vec3(side * 0.34, pose[0] + pose[2], pose[1] + pose[3]))
    let long = strength * (1.5 + 0.25 * sin(fx.now * 53 + side * 2))
    fx.flame a, a + (b - a) * long, 0.27 * strength, 1, side * 2.1 + 3, 4.4, color,
      tongues = false

proc howl(fx: var Effects; u: UnitSeen; strength, up: float32; color: Color) =
  ## Arcs that rise from her mouth, as she throws her head back.
  let mouth = u.spot(vec3(0, blend(1.32, 1.53, up), blend(0.33, -0.85, up)))
  let way = upright(u.spot(vec3(0, blend(1.21, 2.63, up), blend(1.48, -0.85, up))) - mouth)
  let size = sizeFor(fx.loudness(u.p))
  for i in 0..2:
    let t = (fraction(fx.now * 3.6) + float32(i)) / 3
    fx.bow LaikaAir, Bow(at: mouth + way * (0.85 + 2.5 * t), dir: way,
      r: (0.3 + 1.05 * t) * strength * size, thick: (0.15 + 0.1 * t) * size,
      torn: smooth((t - 0.6) / 0.4)), color

proc laikaSelf*(fx: var Effects; u: UnitId) =
  ## Her jets while she flies and her howl while the satellites fall.
  let she = fx.seen.units[u]
  let color = fx.teamColor(she.team)
  let calls = Hero3 in she.flags and she.where == Ground
  var kept = fx.laika[u]
  kept.flies += ((if Hero1 in she.flags: 1'f32 else: 0'f32) - kept.flies) * (1 - exp(-28 * fx.dt))
  kept.calls += ((if calls: 1'f32 else: 0'f32) - kept.calls) * (1 - exp(-12 * fx.dt))
  if calls: kept.calledFor += fx.dt
  elif kept.calls <= 0.03: kept.calledFor = 0
  fx.laika[u] = kept
  if kept.flies > 0.03: fx.jets she, fx.now - kept.jetAt, kept.flies, color
  if kept.flies > 0.3: fx.glow she.p.at(max(0.4'f32, she.h)), 3.6, Ball, 0.8 * kept.flies
  if kept.calls > 0.03: fx.howl she, kept.calls, smooth(kept.calledFor / 0.3), color
