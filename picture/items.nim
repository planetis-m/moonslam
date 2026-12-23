## What items' effects look like. How heroes wear them belongs to `poses`; an
## effect that starts at an item takes the usual place of it on the body.

import std/math
from kit/ddcore import Mat4, `*`
import kit/types
import ../core/points
import ../game/[defs, state]
import brushes

const
  Fire = Color(0xFF962AFF'u32)
  Paper = Color(0xFFF8E8FF'u32)
  PaperShade = Color(0xB8A6DCFF'u32)
  Ivory = Color(0xFFF4E0FF'u32)
  Brass = Color(0xF0B832FF'u32)
  LeafGreen = Color(0x62B04EFF)

  # Seconds
  JetFor: float32 = 0.26
  CrashFor: float32 = 1.9
  NoticeFor: float32 = 2
  SipFor: float32 = 0.3
  UmbrellaFor: float32 = 0.6
  CanopyFolds: float32 = 0.6
  LettersFor: float32 = 0.9
  StampFor: float32 = 0.72
  SpineFor: float32 = 1.1
  PrintFor: float32 = 0.6
  BowlFor: float32 = 0.8
  PalmFor: float32 = 0.8

  PianoSize: float32 = 2.4
  PianoHigh: float32 = 17     ## above whom it falls on
  LidUp: float32 = 7.5
  Keys = 13

type
  WareKind {.pure.} = enum
    ## In item.vert's order.
    Flame, Shadow, Sip, Key, Jet

proc ware(fx: var Effects; kind: WareKind; at: Vec3; size: float32; dir: Vec3; how: Vec4) =
  fx.print (if kind == Shadow: ItemFloor else: ItemAir), [vec(at.x, at.y, at.z, size),
    vec(dir.x, dir.y, dir.z, float32(ord(kind))), how]

proc across(fx: Effects; angle: float32 = 0): Point =
  ## Level and towards the eye, turned by `angle`.
  rotated(normalized(ground(fx.eye.back)), angle)

func on(u: UnitSeen; side, high, ahead: float32): Vec3 =
  ## A place on a body, from its middle, in its own directions.
  let p = u.p - perpendicular(u.face) * (side * u.size) + u.face * (ahead * u.size)
  result = p.at(u.h + (1.2 + high) * u.size)

func shrinks(age, since, dur: float32): float32 = 1 - smooth((age - since) / dur)
  ## 1, and within `dur` after `since` down to 0.

# Backfire

proc itemBackfire*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 2, JetFor, by)
  fx.start Moment(kind: ItemBackfire, by: by, voice: voice, p: e.at,
    dir: normalized(e.dir), seed: fx.roll * 97), JetFor
  for side in [-0.25'f32, 0.25]:
    fx.burst voice, Burst(kind: Puff, dir: e.dir.at(0.3), go: 1.3, r: 0.62, dur: 0.5,
      at: (offset(e.at, e.dir, 1.1) + perpendicular(e.dir) * side).at(1.1), delay: 0.1,
      color: Color(0x6A5888FF), second: Color(0x33244AFF), pull: 0)
  fx.light voice, offset(e.at, e.dir, 1).at(1), 4, Fire, dur = 0.2

proc itemBackfire*(fx: var Effects; m: Moment; age: float32) =
  ## Two jets out of the back.
  let k = arrived(age / 0.05) * shrinks(age, 0.1, 0.16)
  if k <= 0.03: return
  var p = m.p
  var h: float32 = 0
  if fx.heroAt(m.by):
    p = fx.seen.units[m.by].p
    h = fx.seen.units[m.by].h
  let side = perpendicular(m.dir)
  for n in [-1'f32, 1]:
    fx.ware Jet, (offset(p, m.dir, 0.6) + side * (0.25 * n)).at(h + 1.1), 2.3 * m.voice.size,
      upright((m.dir + side * (0.28 * n)).at(0.3)),
      vec(k * (0.94 + 0.06 * sin(fx.now * 90 + n)), m.seed + 9 * n, 0, 0)

# Superball

proc itemSuperball*(fx: var Effects; e: Event) =
  ## From its first bounce on the shot is a ball; `drawItems` rolls it.
  let voice = fx.voice(e.at, 1, 0.2, UnitId(e.unit))
  fx.burst voice, Burst(kind: Hoop, at: e.at.at(1), r: 1.4, start: 0.4, points: 9, dur: 0.24,
    color: fx.ownerColor(UnitId(e.unit)))

proc drawBall(fx: var Effects; shot: ShotSeen) =
  var since: float32 = 9      # since it bounced
  for i in 0..high(fx.flights):
    if fx.flights[i].isOn and fx.flights[i].shot == shot.handle:
      since = fx.now - fx.flights[i].hitAt
  let r = clamp(shot.r * 1.3, 0.5, 1.2)
  let squeezed = exp(-13 * since)
  let place = placed(shot.p.at(max(shot.h, 0.75 * r)), shot.dir, r * (1 + 0.22 * squeezed),
    1.13 - 0.62 * squeezed * cos(20 * since))
  fx.show Thing(model: SuperballBall, team: fx.teamColor(shot.team),
    place: place.turned(0.14 * shot.flown, 0.37 * shot.flown, 0))

# Hot trail

proc itemHotTrail*(fx: var Effects; track: TrackSeen; gone: float32) =
  ## Flames on both sides, highest where the shot has just been.
  const
    Every: float32 = 0.8
    Lights: float32 = 3       ## metres in which one flares up behind the shot
    Dies: float32 = 3.5       ## and in which it goes out at the other end
  let area = Area(shape: Strip, p: offset(track.p, track.dir, track.tail), dir: track.dir,
    r: track.head - track.tail, w: track.half)
  if area.r < 0.05: return
  let color = fx.teamColor(track.team)
  let middle = offset(track.p, track.dir, (track.tail + track.head) / 2)
  var loud = fx.loudness(middle, UnitId(track.by))
  if fx.isFoe(track.team):
    loud = max(loud, fx.danger(keyOf(4, track.handle),
      if gone > 0: Far else: fx.timeInside(area, 0)))
  let ink = fx.inkFor(color)
  fx.fill area, Hatch(ink: ink.light, wash: ink.shade, tint: 0.1 + 0.12 * loud,
    lines: 0.3 * loud * (1 - gone), coast: 0.5)
  let side = perpendicular(track.dir)
  let seed = floor(seedOf(track.handle) * 60)
  # Its tail stands still until the first flames are `life` old.
  let dies = Dies * unit(1 - (track.life - track.age) / 0.4)
  var best: float32 = 0
  var brightest = middle
  for n in int(ceil(track.tail / Every))..int(floor(track.head / Every)):
    let way = float32(n) * Every
    let p = offset(track.p, track.dir, way) + side * (track.half * (if n mod 2 == 1: 0.9'f32
      else: -0.9'f32))
    # Far from the player every other pair stays dark.
    let near = 1 - smooth((distance(p, fx.ears) - 7) / 9)
    if within(p, fx.focus, 30) and (near > 0.1 or n mod 4 < 2):
      let own = lot(seed, n, 1)
      let burnt = if dies > 0: smooth((way - track.tail) / dies) else: 1'f32
      let lit = if track.grows: arrived((track.head - way) / Lights) *
        (1 + 0.45 * exp((way - track.head) / Lights)) else: 1'f32
      let k = lit * burnt * (1 - gone) * (0.85 + 0.15 * own)
      if k > 0.02:
        let size = (0.62 + 0.26 * own) * (0.7 + 0.3 * max(loud, near))
        fx.ware Flame, p.at(0.02), size, Vec3(),
          vec(k, seed + 10 * own, 0.1 * sin(fx.now * 2.1 + float32(n)), 0)
        if k * near > best:
          best = k * near
          brightest = p
  if best > 0.5: fx.glow brightest.at(0.6), 2.6, Fire, 0.55 * best

# Piano

proc itemPiano*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## Its shadow grows, then it is there.
  fx.warn zone, gone
  if gone > 0: return
  let k = fillOf(zone)
  let dir = fx.across(0.7 * (1 - k))
  fx.ware Shadow, zone.p.at(0.05), PianoSize, vec3(dir.z, -dir.x, 0), vec(k, 3, 0, 0)
  var h: float32 = 0
  for u in 0..<MaxHeroes:
    if fx.heroAt(u) and fx.seen.units[u].team != zone.team and
        within(fx.seen.units[u].p, zone.p, 0.6): h = max(h, fx.seen.units[u].h)
  let place = placed(zone.p.at(h + 1.5 + PianoHigh * (1 - k * k)), dir, PianoSize)
  fx.show Thing(model: PianoFall,
    place: place.turned(-Pi / 2 + 0.3 * (1 - k), 0, 0).turned(0, 0.22 * (1 - k), 0))

proc itemPianoCrash*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let to = UnitId(e.other)
  let low = if fx.heroAt(to): fx.seen.units[to].h else: 0'f32
  let voice = fx.voice(e.at, 3, 0.5, by, to)
  for i in 0..2:
    let dir = headingDir(float32(i) * 2.1 + 0.4)
    fx.burst voice, Burst(kind: Puff, at: e.at.at(low + 0.4), r: 1.1, dir: dir.at(0.1), go: 1.7,
      color: Color(0xF0E2CCFF'u32), second: Color(0xA891B8FF'u32), pull: -0.8)
  fx.burst voice, Burst(kind: Pop, at: e.at.at(low + 1.4), r: 2.1, color: fx.ownerColor(by),
    points: 13, pull: -1.4)
  fx.throw voice, Throw(p: e.at, count: 6, color: Color(0xA86F42FF'u32), size: 0.4, speed: 3.4)
  fx.shake 0.24, e.at
  fx.start Moment(kind: ItemPianoCrash, by: by, to: to, voice: voice, p: e.at,
    dir: fx.across, h: low + 1.4), CrashFor

proc pianoLid(fx: var Effects; m: Moment; age: float32) =
  ## Turns over in the air and rocks where it falls.
  let high = m.h + 0.7
  let falls = (LidUp + sqrt(LidUp * LidUp + 52 * high)) / 26
  let t = min(age, falls)
  let lies = age - falls
  var h = high + LidUp * t - 13 * t * t
  var rocks: float32 = 0
  if lies > 0:
    h = 0.07 + 0.3 * abs(sin(11 * lies)) * exp(-7 * lies)
    rocks = 0.22 * exp(-6 * lies) * sin(22 * lies)
  let p = m.p + m.dir * (1.5 * t) + perpendicular(m.dir) * (2.3 * t)
  let size = PianoSize * m.voice.size * shrinks(age, 1.55, 0.3)
  if size > 0.05:
    fx.show Thing(model: PianoLid, place: placed(p.at(h), m.dir, size)
      .turned(-Pi / 2 - 2 * Pi * t / falls + rocks, 0, 0).turned(0, 0, 1.9 * t / falls))

proc pianoKey(fx: var Effects; m: Moment; age: float32; i: int) =
  let n = float32(i)
  let angle = n * 2.4 + 0.3
  let own = fraction(n * 0.618)
  let up = 5 + 3.5 * own
  let lands = (up + sqrt(up * up + 48 * m.h)) / 24
  let t = min(age, lands)
  let lies = age - lands
  let p = offset(m.p, point(cos(angle), sin(angle)), (3 + 2.6 * fraction(n * 0.37)) * t)
  var h = m.h + up * t - 12 * t * t
  var tilt = sin(5 * age + n) * (1 - t / lands)
  if lies > 0:
    h = 0.06 + 0.35 * abs(sin(13 * lies)) * exp(-9 * lies)
    tilt = 0
  let spin = (6 + 7 * own) * min(age, lands + 0.12)
  let turn = angle + spin * 0.5
  let isBlack = i mod 3 == 1
  let size = (if isBlack: 0.25'f32 else: 0.35'f32) * m.voice.size *
    shrinks(age, 1.05 + 0.2 * own, 0.1)
  if size > 0.01:
    fx.ware Key, p.at(h), size, vec3(cos(turn) * cos(tilt), sin(tilt), sin(turn) * cos(tilt)),
      vec(spin, if isBlack: 1'f32 else: 0'f32, 0, 0)

proc pianoStrings(fx: var Effects; m: Moment; age: float32) =
  ## Three strings snap and curl up.
  const Pieces = 12
  let step = 3.3 * m.voice.size * arrived(age / 0.09) * (1 - 0.45 * smooth((age - 0.25) / 0.35)) /
    float32(Pieces)
  var look = fx.strokeLook(Brass)
  look.width = 0.05 * shrinks(age, 0.42, 0.18)
  look.length = float32(Pieces) * step
  for n in 0..2:
    let side: float32 = if n == 1: -1 else: 1
    var a = m.p.at(m.h)
    var before = Vec3()
    look.seed = float32(n) * 7
    for i in 1..Pieces:
      let along = float32(i) / float32(Pieces)
      let angle = Pi / 2 + float32(n - 1) * 1.15 + side * (6.5 * smooth(age / 0.4) * along *
        along + 0.9 * along * sin(26 * age - 4 * along + float32(n)) * exp(-4 * age))
      var b = a + fx.eye.right * (cos(angle) * step) + fx.eye.up * (sin(angle) * step)
      b.y = max(b.y, 0.08)
      let way = float32(i - 1) * step
      var ends: set[StrokeEnd] = {}
      if i == 1: ends.incl Start
      if i == Pieces: ends.incl Finish
      fx.stroke a, b, way, way + step, 0, 0, ends, look,
        if i == 1: b - a else: before + (b - a), b - a
      before = b - a
      a = b

proc itemPianoCrash*(fx: var Effects; m: Moment; age: float32) =
  if age < 0.05:
    fx.show Thing(model: PianoFall, place: placed(m.p.at(m.h), m.dir, PianoSize, 1 + 14 * age)
      .turned(-Pi / 2, 0, 0))
  else:
    fx.pianoLid m, age
    if age < 1.35:
      for i in 0..<Keys: fx.pianoKey m, age, i
    if age < 0.6: fx.pianoStrings m, age

# Double tap

proc itemDoubleTap*(fx: var Effects; e: Event) =
  ## The next attack comes twice: a flash at the hand.
  let by = UnitId(e.unit)
  if fx.heroAt(by):
    let voice = fx.voice(e.at, 1, 0.2, by)
    fx.burst voice, Burst(kind: Glint, at: fx.handOf(by), r: 0.95, color: Ivory, second: Fire,
      delay: 0.1, pull: 0.9)

proc itemDoubleTapHit*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  if fx.heroAt(by):
    let voice = fx.voice(e.at, 1, 0.2, by)
    let at = fx.handOf(by)
    fx.burst voice, Burst(kind: Pop, at: at, r: 0.8, color: Fire, core: Cream, points: 7,
      dur: 0.14, dir: e.dir.at, stretch: 1.5)
    fx.spray voice, Spray(kind: Spark, at: at, count: 5, color: Ivory, second: Fire, speed: 9,
      dir: e.dir.at(0.1), spread: 0.4)

# Eviction

proc itemEviction*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let to = UnitId(e.other)
  let known = if to != Nobody: fx.seen.units[to] else: UnitSeen()
  var dir = if known.isSeen: known.face else: Forward
  if fx.heroAt(by) and distance(fx.seen.units[by].p, e.at) > 0.5:
    dir = direction(fx.seen.units[by].p, e.at)
  fx.shake 0.2, e.at
  fx.start Moment(kind: ItemEviction, by: by, to: to, p: e.at, dir: dir, h: known.h,
    voice: fx.voice(e.at, 2, 0.4, by, to)), NoticeFor

proc itemEviction*(fx: var Effects; m: Moment; age: float32) =
  ## A boot kicks them out, and leaves its notice.
  let s = 1.35 * m.voice.size
  let boot = s * (0.7 + 0.3 * arrived(age / 0.04)) * shrinks(age, 0.27, 0.1)
  if boot > 0.03:
    let swing = 32 - 108 * arrived(age / 0.17) + 14 * smooth((age - 0.17) / 0.2)
    fx.show Thing(model: EvictionBoot, place: placed(offset(m.p, m.dir, -1.1 * s)
      .at(m.h + 2.35 * s), m.dir, boot).turned(degrees(swing), 0, 0))
  let lies = age - 0.3
  let paper = 2.15 * m.voice.size * shrinks(lies, 1.5, 0.2)
  if lies >= 0 and paper > 0.03:
    let falls = max(0'f32, 1 - lies / 0.13)
    fx.show Thing(model: EvictionPaper, place: placed(m.p.at(0.28 * paper + 3 * falls * falls),
      fx.across, paper).turned(0.2 * exp(-7 * lies) * sin(30 * lies), 0,
        0.28 * exp(-6 * lies) * sin(24 * lies)))

# Straw

proc itemStraw*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  fx.start Moment(kind: ItemStraw, by: by, to: UnitId(e.other), p: e.at,
    voice: fx.plainVoice(e.at, by, UnitId(e.other))), SipFor

proc itemStraw*(fx: var Effects; m: Moment; age: float32) =
  ## A gulp flies from the victim to the straw.
  if not fx.heroAt(m.by): return
  var a = m.p.at(1.1)
  if m.to != Nobody and fx.seen.units[m.to].isSeen:
    a = fx.seen.units[m.to].p.at(fx.seen.units[m.to].h + 1.1)
  let b = fx.seen.units[m.by].on(-0.3, 0.7, 0.45)
  let long = min(0.6'f32, 2.5 / max(0.01'f32, far(a, b)))
  let tip = age / SipFor * (1 + long)
  let dir = b # item.vert takes its other end here
  fx.ware Sip, a, 1, dir, vec(unit(tip - long), unit(tip), 0.075 * m.voice.size, fx.now * 9)

# Umbrella

proc itemUmbrella*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.6, 0.3, by, by)
  var to = -e.dir
  if to.length < 0.01 and by != Nobody: to = fx.seen.units[by].face
  fx.stop ItemUmbrella, by
  fx.start Moment(kind: ItemUmbrella, by: by, team: fx.teamOf(by), voice: voice,
    p: e.at, dir: normalized(to)), UmbrellaFor
  fx.spray voice, Spray(kind: Spark, at: offset(e.at, normalized(to), 1.4).at(1.3), count: 8,
    color: Cream, second: fx.ownerColor(by), speed: 8, dir: to.at(0.3), spread: 1.1)

proc itemUmbrella*(fx: var Effects; m: Moment; age: float32) =
  ## Snaps open towards the blow, dents, and folds up again.
  const Opens: float32 = 0.075
  if not fx.heroAt(m.by): return
  let hero = fx.seen.units[m.by]
  let opened = arrived(age / Opens)
  let folds = smooth((age - 0.4) / 0.2)
  let struck = if age < Opens: 0'f32 else: exp((Opens - age) * 9) * abs(sin((age - Opens) * 26))
  let out0 = (1.5 * hero.size - 0.4 * struck) * opened * (1 - folds)
  let size = hero.size * 1.45
  let wide = opened * (1 - 0.8 * folds)
  # Its stick lies along the way the blow came.
  let lean = blend(0, degrees(58) - 0.25 * struck, opened * (1 - folds))
  let place = placed(offset(hero.p, m.dir, out0).at(hero.h + (1.3 + 0.7 * folds) * hero.size),
    m.dir, size * (0.5 + 0.5 * opened) * (1 - 0.5 * folds))
  if wide > 0.05:
    fx.show Thing(model: UmbrellaOpen, team: fx.teamColor(m.team), shadow: false,
      flash: 0.55 * exp(-age * 16), place: place.turned(lean, 0, 0).scaled(wide, 1 + struck * 0.3,
        wide))

proc umbrellaReady(fx: var Effects; u: UnitId) =
  ## Tells that it keeps off a blow again.
  let was = fx.items.umbrella[u]
  let isUp = UmbrellaUp in fx.seen.units[u].flags
  let k = if isUp: min(1'f32, max(0'f32, was) + fx.dt * 5) else: 0'f32
  fx.items.umbrella[u] = k
  if was >= 0 and was < 1 and k == 1:
    let hero = fx.seen.units[u]
    fx.burst fx.voice(hero.p, 0.6, 0.2, u), Burst(kind: Glint, at: hero.on(0, 0.7, -0.4), r: 0.6,
      color: Paper, second: Gold, pull: 1)

# Parachute

proc itemParachuteSpot*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## Where it lets them down: a dashed ring with a cross.
  let since = zone.delay - zone.wait
  let k = smooth(since * 6) * smooth(zone.wait * 8 + 0.2) * (1 - gone)
  if k <= 0.02: return
  let ink = fx.sideInk(zone.team, zone.by)
  let loud = sizeFor(fx.loudness(zone.p, UnitId(zone.by)))
  let dir = point(0.7071, 0.7071)
  fx.edge circle(zone.p, zone.r * k, rotated(dir, fx.now * 0.4)), Line(ink: ink.light,
    width: 0.055 * k * loud, least: 1.8 * k, dash: 0.55, on: 0.6)
  for way in [dir, perpendicular(dir)]:
    fx.fill Area(shape: Strip, p: offset(zone.p, way, -0.34 * k), dir: way, r: 0.68 * k,
      w: 0.05 * k), Hatch(ink: ink.light, wash: ink.light, tint: loud, rank: Ours)

proc itemParachute*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.5, 0.5, by)
  var way = Forward
  if fx.heroAt(by): way = rotated(-fx.seen.units[by].face, 0.7)
  let long = if e.amount > 0: e.amount else: 1.5'f32
  fx.puffs voice, e.at, 1.1, 5, 0.9, 0.45, Sand
  fx.start Moment(kind: ItemRipCord, by: by, team: fx.teamOf(by), voice: voice,
    p: e.at, dir: way, h: e.h + 1.2), 1.1
  fx.start Moment(kind: ItemParachute, by: by, team: fx.teamOf(by), voice: voice,
    p: e.at, amount: long), long + CanopyFolds

proc itemRipCord*(fx: var Effects; m: Moment; age: float32) =
  ## The handle that they have pulled flies off.
  let h = m.h + 5.2 * age - 8.5 * age * age
  if h > 0.05:
    fx.show Thing(model: ParachuteHandle, team: fx.teamColor(m.team),
      place: placed(offset(m.p, m.dir, 2.6 * age).at(h), m.dir, 1.35 * unit((h - 0.05) * 4))
        .turned(age * 11, 0, age * 4))

proc itemParachute*(fx: var Effects; m: Moment; age: float32) =
  if not fx.heroAt(m.by): return
  let hero = fx.seen.units[m.by]
  let over = age - m.amount
  let since = age - 0.14
  let opened = if since < 0: 0.09'f32 else: 1 - 0.91 * exp(-since * 8) * cos(since * 15)
  let falls = smooth(over / 0.42)
  let size = hero.size * 1.05 * shrinks(over, 0.3, 0.3)
  if size <= 0.02: return
  let sway = sin(age * 5.4 + 0.5) * smooth(age / 0.35) * smooth(-over / 0.35)
  let long = if since < 0: 1.1'f32 else: 1 + 0.1 * exp(-since * 9)
  var thing = Thing(model: ParachuteCanopy, team: fx.teamColor(m.team), count: 1,
    place: placed(hero.p.at(hero.h + 1.3 * hero.size), hero.face, size)
      .turned(degrees(-34 * falls), 0, degrees(26 * falls - 6 * sway)))
  thing.numbers[0] = vec(opened * blend(1 + 0.03 * sin(age * 6), 0.8, falls),
    arrived(age / 0.12) * long * blend(1, 0.16, falls), unit(since * 4) * (1 + falls), age * 12)
  fx.show thing

# Sender

proc itemSender*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  fx.stop ItemSender, by
  fx.start Moment(kind: ItemSender, by: by, team: fx.teamOf(by), p: e.at,
    voice: fx.voice(e.at, 1.6, LettersFor, by, by)), LettersFor

proc itemSender*(fx: var Effects; m: Moment; age: float32) =
  ## Letters whirl around whoever sends the shot back.
  if not fx.heroAt(m.by): return
  let hero = fx.seen.units[m.by]
  let box = hero.on(0, -0.2, -0.3)
  let flies = shrinks(age, 0.66, 0.22)
  for i in 0..5:
    let n = float32(i)
    let out0 = smooth((age - n * 0.018) / 0.16)
    let dir = headingDir(n / 6 * 2 * Pi + age * 5 + 0.7)
    let there = offset(hero.p, dir, 1.5 * hero.size * (1.5 - 0.5 * flies))
      .at(hero.h + (0.95 + 0.42 * sin(n * 2.4) + 0.08 * sin(age * 9 + n * 2)) * hero.size)
    let size = 1.55 * min(1'f32, out0 * 3) * flies * m.voice.size
    if size > 0.02:
      fx.show Thing(model: SenderLetter, team: fx.teamColor(m.team),
        place: placed(box + (there - box) * out0, dir, size)
          .turned(-0.85, 0.5 * sin(age * 8 + n), 0.3 * sin(age * 7 + n * 1.9)))

proc itemSent*(fx: var Effects; e: Event): bool =
  ## For a `CoreReturn`: a stamp where a letter has sent the shot back. False
  ## when something else did.
  let by = UnitId(e.unit)
  result = false
  for i in 0..<fx.moments.len:
    if fx.moments.items[i].kind == ItemSender and fx.moments.items[i].by == by and
        fx.now < fx.moments.ends[i]: result = true
  if result:
    let voice = fx.voice(e.at, 1.2, 0.3, by, by)
    fx.burst voice, Burst(kind: Glint, at: e.at.at(1.2), r: 1.1, color: Paper,
      second: PaperShade, pull: 1.6)
    fx.spray voice, Spray(kind: Spark, at: e.at.at(1.1), count: 5, color: Paper,
      second: PaperShade, speed: 9, dir: e.dir.at, spread: 0.6, life: 0.26)
    fx.start Moment(kind: ItemSent, by: by, team: fx.teamOf(by), voice: voice,
      p: e.at, seed: fx.roll - 0.5), StampFor

proc itemSent*(fx: var Effects; m: Moment; age: float32) =
  ## The postmark, towards the eye.
  let h = 1.35 + 0.35 * arrived(age / 0.7)
  let to = ground(fx.eye.at) - m.p
  let size = blend(1.75, 1, arrived(age / 0.07)) * shrinks(age, 0.52, 0.2) * m.voice.size
  if size > 0.02:
    fx.show Thing(model: SenderMark, team: fx.teamColor(m.team), shadow: false,
      place: placed(m.p.at(h), normalized(to), size)
        .turned(-arctan2(fx.eye.at.y - h, to.length), 0, 0.7 * m.seed))

# Cactus

proc itemCactus*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let to = UnitId(e.other)
  let voice = fx.voice(e.at, 1, 0.3, by, to)
  fx.burst voice, Burst(kind: Glint, at: offset(e.at, e.dir, 0.4).at(1.1), r: 0.8, color: Paper,
    second: LeafGreen, pull: 1.4)
  fx.spray voice, Spray(kind: Shard, at: e.at.at(1.1), count: 6, color: LeafGreen, second: Paper,
    size: 0.13, speed: 7, dir: e.dir.at(0.3), spread: 0.8, life: 0.4)
  fx.start Moment(kind: ItemCactus, by: by, to: to, team: fx.teamOf(by),
    voice: voice, seed: fx.roll - 0.5), SpineFor

proc itemCactus*(fx: var Effects; m: Moment; age: float32) =
  ## A spine sticks in the hand that struck, and drops.
  if not fx.heroAt(m.to): return
  var at = fx.handOf(m.to)
  let drops = smooth((age - 0.92) / 0.18)
  at.y += 0.12 - 0.8 * drops * drops
  let size = unit(age / 0.09) * 1.15 * (1 - drops)
  if size > 0.02:
    fx.show Thing(model: CactusSpine, team: fx.teamColor(m.team),
      place: placed(at, direction(fx.seen.units[m.to].p, ground(at)), size)
        .turned(0.75 + 0.5 * sin(age * 34) * exp(-age * 6), 0, 0.5 * m.seed))

# Boots, skates, gloves

proc itemLeadBoots*(fx: var Effects; e: Event) =
  ## They don't budge: the floor cracks instead.
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.5, 0.3, by, by)
  fx.stain voice, Spot(kind: Crack, p: e.at, r: 1.7, dur: 1, color: Color(0x2A1838FF))
  fx.puffs voice, e.at, 1, 5, 0.5, 0.4, Earth
  fx.run voice, Runner(p: e.at, start: 0.5, r: 1.5, dur: 0.22, width: 0.1,
    color: Color(0x858F9EFF'u32))

proc itemSkatesBump*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 2, 0.3, by, UnitId(e.other))
  fx.burst voice, Burst(kind: Pop, at: offset(e.at, e.dir, 0.4).at(1), r: 1.9, points: 9,
    dir: perpendicular(e.dir).at, stretch: 1.6, color: fx.ownerColor(by))
  fx.spray voice, Spray(kind: Spark, at: e.at.at(0.7), count: 9, color: Color(0xFFE9A8FF'u32),
    second: Color(0xFF9D2EFF'u32), speed: 10, dir: e.dir.at(0.35), spread: 0.7)

proc itemMoonboots*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  fx.start Moment(kind: ItemMoonboots, by: by, team: fx.teamOf(by), p: e.at,
    dir: normalized(e.dir), h: max(0.3'f32, e.h + 0.3), voice: fx.plainVoice(e.at, by)), PrintFor

proc itemMoonboots*(fx: var Effects; m: Moment; age: float32) =
  ## A golden footprint where they took off.
  let t = age / PrintFor
  let gone = unit((t - 0.6) / 0.4)
  let size = (0.8 + 0.6 * arrived(t * 4)) * (1 - gone * gone) * m.voice.size
  if size > 0.02:
    fx.show Thing(model: MoonbootsPrint, team: fx.teamColor(m.team), shadow: false,
      place: placed(m.p.at(m.h - 0.2 * t), m.dir, size))

proc glovePrint(fx: var Effects; by: UnitId; dir: Point) =
  fx.stop ItemGlovePrint, by
  fx.start Moment(kind: ItemGlovePrint, by: by, team: fx.teamOf(by),
    dir: normalized(dir)), PalmFor

proc itemGlovePrint*(fx: var Effects; m: Moment; age: float32) =
  ## The palm rides on the moon after a good kick.
  let moon = fx.seen.units[MoonPlace]
  let t = age / PalmFor
  let gone = unit((t - 0.75) / 0.25)
  let size = 2.3 * (1 + 0.35 * (1 - unit(age / 0.1))) * (1 - gone * gone)
  if moon.isSeen and fx.seen.moon.phase == Play and size > 0.05:
    let dir = normalized(moon.v, m.dir)
    fx.show Thing(model: Model.GlovePrint, team: fx.teamColor(m.team), shadow: false,
      place: placed(offset(moon.p, dir, 0.2).at(moon.h + MoonRadius * 2 + 0.05), dir, size))

# Soup

proc itemSoup*(fx: var Effects; e: Event) =
  ## A bowl for every friend near.
  let by = UnitId(e.unit)
  let team = fx.teamOf(by)
  let from0 = e.at.at(e.h + 2.4)
  fx.burst fx.voice(e.at, 1, 0.5, by), Burst(kind: Puff, at: from0, r: 1, go: 1, dur: 0.5,
    dir: vec3(0, 1, 0), color: Color(0xFFFAF0FF'u32), second: Color(0xD3C8ECFF'u32), pull: -1)
  for u in 0..<MaxHeroes:
    if fx.heroAt(u) and fx.seen.units[u].team == team and
        within(fx.seen.units[u].p, e.at, e.r + 1):
      fx.start Moment(kind: ItemSoup, by: by, to: u, team: team, p: e.at,
        h: from0.y, amount: 0.34 + 0.03 * distance(fx.seen.units[u].p, e.at),
        voice: fx.plainVoice(fx.seen.units[u].p, by, u)), BowlFor

proc itemSoup*(fx: var Effects; m: Moment; age: float32) =
  let t = age / m.amount
  if not fx.heroAt(m.to) or t > 1.25: return
  let hero = fx.seen.units[m.to]
  let way = min(1'f32, t)
  let high = if m.by == m.to: 2.1 * hero.size else: 0.95'f32
  let size = 1.3 * unit(t / 0.15) * (1 - unit((t - 1) / 0.25)) * m.voice.size
  if size > 0.02:
    fx.show Thing(model: SoupBowl, team: fx.teamColor(m.team), shadow: false,
      place: placed(lerp(m.p, hero.p, way).at(blend(m.h, hero.h + 1.7, way) +
        high * 4 * way * (1 - way)), fx.across, size).turned(-0.34 - 0.2 * sin(way * Pi), 0, 0))
    if fx.isAt(age, m.amount):
      fx.spray m.voice, Spray(kind: Bubble, at: hero.on(0, 0.5, 0.4), count: 4,
        color: Paper, second: Color(0xF2A65AFF'u32), size: 0.12, speed: 3, up: 2, life: 0.4)

# Cardboard

proc itemCardboard*(fx: var Effects; e: Event) =
  ## Only friends hear of it.
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1, 0.3, by)
  fx.run voice, Runner(p: e.at, start: 0.4, r: 1.5, dur: 0.26, width: 0.1, color: Color(
    0xD8A868FF'u32))

proc itemCardboardGone*(fx: var Effects; e: Event) =
  ## Torn to pieces, or folded away.
  let isTorn = e.amount > 0
  let voice = fx.voice(e.at, 1.2, 0.4, UnitId(e.unit))
  fx.burst voice, Burst(kind: Puff, at: e.at.at(0.9), r: if isTorn: 1.1'f32 else: 0.7'f32,
    color: Color(0xE2BC84FF'u32), second: Color(0x9A6B42FF'u32), dur: 0.4)
  fx.spray voice, Spray(kind: Shard, at: e.at.at(1.1), count: if isTorn: 12 else: 5,
    color: Color(0xD8A868FF'u32), second: Color(0x9A6B42FF'u32), size: 0.24, speed: 5, up: 4,
    life: 0.7, dir: if isTorn: Vec3() else: vec3(0, 1, 0), spread: 0.9)

# Once a frame, and after each tick

proc hearItems*(fx: var Effects; e: Event) =
  ## A good kick with the glove, for every `MoonHit`.
  let by = UnitId(e.unit)
  if e.kind == MoonHit and by != Nobody and e.amount >= 4 and e.dir.length > 0.1 and
      Glove in fx.seen.units[by].items: fx.glovePrint by, e.dir

proc drawItems*(fx: var Effects) =
  for i in 0..<fx.seen.shots.len:
    let shot = fx.seen.shots.items[i]
    if shot.banks and shot.bounces > 0 and not shot.under and shot.by != int8(Nobody) and
        Superball in fx.seen.units[shot.by].items: fx.drawBall shot
  for u in 0..<MaxHeroes:
    if fx.heroAt(u) and Umbrella in fx.seen.units[u].items: fx.umbrellaReady u
    else: fx.items.umbrella[u] = -1
