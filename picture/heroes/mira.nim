## What Mira's abilities look like: glass, seven pieces at a time, and a floor
## that turns over.

import std/math
import kit/types
import ../../core/points
import ../../game/[defs, state]
import ../brushes

const
  Pane = Color(0xFDF9FFFF'u32)
  Lilac = Color(0xC3BFF3FF'u32)
  Pink = Color(0xF28CFFFF'u32)
  Purple = Color(0xA04FD6FF'u32)
  Slab = Color(0xEADFCEFF'u32)
  SlabShade = Color(0xB9A5DDFF'u32)
  Seventh: float32 = Pi * 2 / 7
  CrackFor: float32 = 4       ## as in her rules
  HangsFor: float32 = 0.07    ## before a shattering bursts apart
  WhirlsFor: array[2, float32] = [0.14, 0.36] ## where she leaves, where she arrives
  GlideFor: float32 = 0.85
  TurnFor: float32 = 0.55
  HoleNear: float32 = 1.5
  ShutsAt: float32 = 1.05     ## when no hole has come of it
  HoleGone: float32 = 7       ## as in her rules: 3 s shut and 4 s open
  CloseFor: float32 = 0.8
  Waist: float32 = 1.75       ## of the disc that never turns
  Late: float32 = 0.1         ## seconds that a slow frame may miss

type
  Mark {.pure.} = enum
    ## In mira.floor's order.
    Cracked, Clock, Circle, Skate, Feet

  Flight {.pure.} = enum
    Broken, Shattered, Left, Arrived

  Flying = object
    ## How seven splinters fly apart.
    r, up, high, go, size, dur, spin: float32

const
  Flights: array[Flight, Flying] = [
    Flying(r: 0.5, up: 1.3, high: 1.2, go: 9, size: 0.95, dur: 0.6),
    Flying(r: 1.25, high: 0.8, go: 15, size: 1.15, dur: 0.5),
    Flying(r: 1, up: Pi / 2, high: 1.1, go: 4, size: 1.4, dur: 0.5),
    Flying(r: 1.2, up: Pi / 2, high: 1.1, go: 13, size: 1.4, dur: 0.55, spin: 4)]

proc mark(fx: var Effects; mark: Mark; p: Point; room: float32; dir: Point; color: Color;
    how: Vec4) =
  if room > 0.01:
    let shade = fx.inkFor(color).shade
    fx.print MiraFloor, [vec(p.x, 0, p.z, room), vec(dir.x, 0, dir.z, float32(ord(mark))), how,
      vec(packed(color), packed(shade), 0, 0)]

proc splinter(fx: var Effects; p: Point; angle, r, h, up, roll, size: float32; team: int8) =
  if size >= 0.03:
    let dir = headingDir(angle)
    var thing = Thing(model: Model.MiraShard, team: fx.teamColor(team), count: 2,
      place: placed(offset(p, dir, r).at(h), dir, size).turned(-up, 0, roll))
    thing.numbers[1] = vec(0.34, 0, 0, 0)
    fx.show thing

proc glass(fx: var Effects; voice: Voice; at: Vec3; count: int; second: Color; speed: float32;
    dir = Vec3()) =
  fx.spray voice, Spray(kind: Shard, at: at, count: count, color: Pane, second: second,
    speed: speed, up: 3, life: 0.45, size: 0.3, dir: dir, spread: 0.9)

proc apart(fx: var Effects; flight: Flight; p: Point; angle: float32; team: int8; voice: Voice) =
  fx.start Moment(kind: MiraApart, team: team, nth: int32(ord(flight)), voice: voice, p: p,
    amount: angle, seed: fx.roll), Flights[flight].dur

proc miraApart*(fx: var Effects; m: Moment; age: float32) =
  let f = Flights[Flight(m.nth)]
  let k = age / f.dur
  for i in 0..6:
    let a = lot(m.seed, i, 1)
    let b = lot(m.seed, i, 2)
    let h = max(0.06'f32, f.high + (2.2 + 2 * b) * age - 11 * age * age)
    let tumble = if h > 0.07: (a - 0.5) * 9 * age else: 0'f32
    fx.splinter m.p, m.amount + float32(i) * Seventh + f.spin * age,
      f.r + f.go * (0.75 + 0.5 * a) * (1 - exp(-4 * age)) / 4, h,
      f.up * (1 - smooth(k * 2)) + tumble, 14 * age * (a - 0.3),
      f.size * (1 - smooth((k - 0.55) / 0.45)), m.team

# She and her image

proc clock(fx: var Effects; u: UnitSeen) =
  ## How long she may still go back, as an arc that faces the middle.
  if Hero2 in u.flags:
    fx.mark Clock, u.p, 2.6, normalized(-u.p), fx.teamColor(u.team), vec(u.look[1], 1, 0, 0)

proc miraSelf*(fx: var Effects; u: UnitId) =
  let her = fx.seen.units[u]
  fx.clock her

proc miraSelf*(fx: var Effects; prop: UnitSeen; gone: float32) =
  ## A star around its feet tells the image from her. Without her it breaks.
  let color = fx.teamColor(prop.team)
  if gone == 0: fx.clock prop
  if prop.h > -0.4:
    let bold = if fx.isFoe(prop.team): 1.4'f32 else: 1.1'f32
    fx.mark Feet, prop.p, 1.3, point(0, 1), color, vec(1 - gone, bold, 0, 0)
  let her = UnitId(prop.owner)
  if fx.hasJustEnded(gone) and her != Nobody and fx.seen.units[her].isSeen and
      not fx.heroAt(her):
    let voice = fx.voice(prop.p, 1.6, 0.6, her)
    fx.apart Broken, prop.p, heading(prop.face), prop.team, voice
    fx.burst voice, Burst(kind: Crack, at: prop.p.at(1.2), r: 1.6, color: Lilac,
      second: Purple, core: Pane)
    fx.glass voice, prop.p.at(1.2), 14, color, 6

# Shots

proc glassHead(fx: var Effects; head: Head; model: Model; size, extent, spin: float32;
    isTwin: bool) =
  ## Glass from her image is paler and rolls the other way.
  let way: float32 = if isTwin: -1 else: 1
  var glass = Spun(model: model, size: size, extent: extent, spin: vec3(0, 0, spin * way),
    count: 2)
  glass.numbers[0] = vec(if isTwin: 1'f32 else: 0'f32, 0, 0, 0)
  glass.numbers[1] = vec(1, 0, 0, 0)
  fx.spin head, glass

proc miraBolt*(fx: var Effects; shot: ShotSeen; gone: float32) =
  let isTwin = shot.side != 0
  let head = fx.fly(shot, gone, ShotLook(color: Pink, size: if isTwin: 0.4'f32 else: 0.52'f32,
    tail: if isTwin: 1'f32 else: 1.6'f32))
  fx.glassHead head, Model.MiraBolt, (if isTwin: 0.78'f32 else: 1'f32), 0.3035, 2.6, isTwin

proc miraShard*(fx: var Effects; shot: ShotSeen; gone: float32) =
  let isTwin = shot.side != 0
  let head = fx.fly(shot, gone, ShotLook(color: Pink, size: if isTwin: 0.7'f32 else: 0.9'f32,
    tail: if isTwin: 2.2'f32 else: 3.4'f32,
    shed: Shed(kind: Shard, every: if isTwin: 3.4'f32 else: 2.2'f32)))
  fx.glassHead head, Model.MiraShard, (if isTwin: 0.82'f32 else: 1.05'f32), 0.4499, 2.2, isTwin

proc miraCast*(fx: var Effects; e: Event) =
  if e.slot == Q and Repeated notin e.marks:
    fx.charge UnitId(e.unit), Charge(dur: e.amount, color: Pane, second: Pink)

# Cracks

proc miraCrack*(fx: var Effects; e: Event) =
  ## Half a ring of splinters hangs on the target as long as the other half
  ## would shatter it.
  let by = UnitId(e.unit)
  let to = UnitId(e.other)
  for i in 0..<fx.moments.len:
    if fx.moments.items[i].kind == MiraCrack and fx.moments.items[i].by == by and
        fx.moments.items[i].to == to and fx.moments.items[i].amount == e.amount:
      fx.moments.ends[i] = fx.now
  let voice = fx.voice(e.at, 1, 0.45, by, to)
  fx.start Moment(kind: MiraCrack, by: by, to: to, dir: e.dir, amount: e.amount),
    CrackFor
  fx.glass voice, e.at.at(1.1), 5, fx.ownerColor(by), 5, e.dir.at(0.3)

proc miraCrack*(fx: var Effects; m: Moment; age: float32) =
  if fx.heroAt(m.to) and fx.seen.units[m.to].h > -0.5:
    fx.mark Cracked, fx.seen.units[m.to].p, 2.1 * fx.seen.units[m.to].size, m.dir,
      fx.ownerColor(m.by), vec(1 - age / CrackFor, m.amount, 0, 0)

proc miraShatter*(fx: var Effects; e: Event) =
  ## Both halves meet: the splinters hang for a moment and burst apart.
  let by = UnitId(e.unit)
  let to = UnitId(e.other)
  let voice = fx.voice(e.at, 1.7, 0.5, by, to)
  let color = fx.ownerColor(by)
  fx.stop MiraCrack, by, to
  fx.start Moment(kind: MiraShatter, by: by, to: to, team: fx.teamOf(by),
    voice: voice, p: e.at, dir: e.dir), HangsFor + Late
  fx.burst voice, Burst(kind: Crack, at: e.at.at(1), r: 1.7, color: Lilac, second: Purple,
    core: Pane)
  fx.glass voice, e.at.at(1), 12, color, 9
  fx.light voice, e.at.at(1), 3.6, color

proc miraShatter*(fx: var Effects; m: Moment; age: float32) =
  let p = if fx.heroAt(m.to): fx.seen.units[m.to].p else: m.p
  let angle = heading(m.dir)
  if age < HangsFor:
    for i in 0..6: fx.splinter p, angle + float32(i) * Seventh, 1.25, 0.8, 0, 0, 1.15, m.team
  elif fx.isAt(age, HangsFor): fx.apart Shattered, p, angle, m.team, m.voice

# Changing places

func whirled(t: float32): float32 = 9 * t * (1 - 0.35 * min(1'f32, t / 0.7))

proc miraSwap*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.5, 0.6, by)
  let arrives = int32(e.amount)
  fx.start Moment(kind: MiraSwap, by: by, team: fx.teamOf(by), nth: arrives,
    voice: voice, p: e.at, dir: e.dir), WhirlsFor[arrives] + Late
  fx.light voice, e.at.at(1), 3.4, fx.ownerColor(by)

proc miraSwap*(fx: var Effects; m: Moment; age: float32) =
  ## Upright panes whirl around where she leaves and where she arrives.
  let arrives = m.nth == 1
  let dur = WhirlsFor[m.nth]
  var p = m.p
  if fx.heroAt(m.by):
    let her = if arrives: fx.seen.units[m.by].p else: -fx.seen.units[m.by].p
    if within(her, p, 3): p = her
  let angle = heading(m.dir) + whirled(min(age, dur))
  if age < dur:
    let toEye = heading(ground(fx.eye.at) - p)
    let k = age / dur
    for i in 0..6:
      let a = angle + float32(i) * Seventh
      # Those between her and the eye are lower and smaller.
      let near = max(0'f32, cos(a - toEye))
      fx.splinter p, a, 0.98 + 0.25 * k * k, 1.15 - 0.5 * near, Pi / 2 + 0.26 * (1 - k * k),
        0.6, 1.5 * (1 - 0.5 * near), m.team
  elif fx.isAt(age, dur):
    let color = fx.teamColor(m.team)
    fx.apart (if arrives: Arrived else: Left), p, angle, m.team, m.voice
    if arrives: fx.glass m.voice, p.at(1), 12, color, 9
    else:
      fx.glass m.voice, p.at(1), 7, color, 5
      fx.throw m.voice, Throw(p: p, count: 5, color: Lilac, size: 0.2, up: 3)

proc miraGlide*(fx: var Effects; e: Event) =
  ## The track of her skates.
  let by = UnitId(e.unit)
  let long = max(1'f32, e.r)
  let voice = fx.voice(e.at, 1, GlideFor, by)
  let color = fx.ownerColor(by)
  fx.start Moment(kind: MiraGlide, team: fx.teamOf(by), p: e.at, dir: e.dir,
    r: long), GlideFor
  for i in 1..4:
    fx.glass voice, offset(e.at, e.dir, long * float32(i) / 5).at(0.15), 2, color, 3

proc miraGlide*(fx: var Effects; m: Moment; age: float32) =
  fx.mark Skate, m.p, 1, m.dir, fx.teamColor(m.team),
    vec(m.r, smooth(age / 0.28), smooth((age - 0.34) / 0.5), 0.34)

# R, the floor turns over

func turned(t: float32): float32 =
  ## The angle of the disc after `t` seconds: it swings fast, then settles.
  let k = unit(t / TurnFor)
  let left = 1 - k
  result = Pi * (1 - left * left * left * (1 + 3 * k))

func outward(p: Point): Point = (if p.length > 0: normalized(p) else: Point())

proc miraFlip*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## Warns of the disc that will turn, and turns it at the end: an enemy who
  ## doesn't see her isn't told of `MiraTurn`.
  fx.warn zone, gone
  let color = fx.teamColor(zone.team)
  if gone == 0:
    fx.mark Circle, zone.p, zone.r + 1, outward(zone.p), color,
      vec(zone.r, fillOf(zone), 0, 0)
    if zone.wait < 0.4:
      let angle = 0.009 * smooth(1 - zone.wait / 0.4) * sin(zone.wait * 71)
      fx.frame.discs.add FloorDisc(p: zone.p, r: zone.r, inner: Waist, angle: angle,
        color: color)
  elif fx.hasJustEnded(gone) and zone.wait < 0.04:
    fx.start Moment(kind: MiraTurn, team: zone.team,
      voice: fx.voice(zone.p, zone.r, TurnFor, UnitId(zone.by)), p: zone.p, r: zone.r),
      HoleGone + CloseFor
    fx.shake 0.12, zone.p

func hasHole(fx: Effects; p: Point): bool =
  result = false
  for i in 0..<fx.seen.zones.len:
    if fx.seen.zones.items[i].kind == CoreHole and
        within(fx.seen.zones.items[i].p, p, HoleNear): result = true

proc turning(fx: var Effects; m: Moment; age: float32; color: Color) =
  let angle = turned(age)
  let before = turned(age - fx.dt)
  let way = outward(m.p)
  fx.frame.discs.add FloorDisc(p: m.p, r: m.r, inner: Waist, angle: angle, color: color)
  if before < 1.2 and angle >= 1.2:
    let far = m.r * 0.92
    fx.burst m.voice, Burst(kind: Glint, r: 1.5, color: Cream, second: color,
      at: offset(m.p, perpendicular(way), cos(angle) * far).at(sin(angle) * far))
  if before < 2.85 and angle >= 2.85:
    fx.shake 0.28, m.p
    for i in 0..5:
      let dir = rotated(-perpendicular(way), (float32(i) / 5 - 0.5) * 2.4)
      fx.burst m.voice, Burst(kind: Puff, at: offset(m.p, dir, m.r).at(0.2), r: 1, color: Slab,
        second: SlabShade, dir: dir.at(0.1), go: 1.2, dur: 0.45)

proc miraTurn*(fx: var Effects; m: Moment; age: float32) =
  ## Turns, lies open as long as there is a hole, and closes.
  let color = fx.teamColor(m.team)
  if age < TurnFor: fx.turning m, age, color
  else:
    var shut = HoleGone
    if age < HoleGone - 0.1 and not fx.hasHole(m.p): shut = ShutsAt
    let r = m.r * (1 - smooth((age - shut) / CloseFor))
    if r > 0.01:
      fx.frame.discs.add FloorDisc(p: m.p, r: r, isOver: true, color: color,
        inner: min(r, Waist * (1 - smooth((age - TurnFor) / 0.35))))
      fx.mark Circle, m.p, r + 1, outward(m.p), color, vec(r, 1, 1, 0)
