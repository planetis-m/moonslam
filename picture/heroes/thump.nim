## What Thump's abilities look like: beats that roll through the floor.

import std/math
import kit/types
import ../../core/points
import ../../game/[defs, state]
import ../effects

const
  Hide = Color(0xB07850FF'u32)
  Drum = Color(0xF0D2A0FF'u32)
  RippleFront: float32 = 2.3
  Drumbeats: array[6, float32] = [0.21, 0.4, 0.56, 0.7, 0.82, 1] ## shares of R's windup
  LandFor: float32 = 0.42

type
  RingKind {.pure.} = enum
    ## In thump.rings' order.
    Beat, Hand, Jagged

  Beats = object
    ## A ring of `bold` strokes, `gap` apart.
    p, dir: Point
    front, half: float32 = Pi
    width, deep, tremble: float32
    bold: float32 = 1
    gap, torn, hot, seed: float32

  WaveLook = object
    bold, gap, width, deep, tremble: float32
    high, wide: float32       ## of the wave in the floor
    sign: float32             ## size of the hand that announces it
    waits: float32            ## seconds that the hand shows

# Rings. The shader takes them in pieces.

proc ring(fx: var Effects; kind: RingKind; p, dir: Point; front, half, deep, width: float32;
    ink: Ink; seed: float32; how: Vec4) =
  if front <= 0.05: return
  let pieces = clamp(int(ceil(2 * half * front / 3)), 8, 48)
  let share = 1 / float32(pieces)
  for i in 0..<pieces:
    fx.print ThumpRings, [vec(p.x, p.z, dir.x, dir.z), vec(front, half, min(deep, front), width),
      ink(ink.light, float32(ord(kind))), ink(ink.shade, seed), how,
      vec(float32(i) * share, share, 0, 0)]

proc beats(fx: var Effects; b: Beats; ink: Ink) =
  if b.torn < 1:
    fx.ring Beat, b.p, b.dir, b.front, b.half, b.deep, b.width, ink, b.seed,
      vec(b.bold + min(0.99'f32, b.gap / 4), b.tremble, b.torn, b.hot)

proc hand(fx: var Effects; p: Point; size: float32; ink: Ink; filled, gone, lit: float32) =
  fx.ring Hand, p, point(0, 1), size, Pi, size, 0, ink, 0, vec(filled, gone, lit, 0)

# Waves

func lookOf(wave: WaveSeen): WaveLook =
  case wave.kind
  of ThumpRing, ThumpFlop: result = WaveLook(bold: 1, width: 0.2, deep: 1.7, tremble: 0.1,
    high: if wave.kind == ThumpRing: 0.34'f32 else: 0.5'f32, wide: 1.2)
  of ThumpBass: result = WaveLook(bold: 3, gap: 0.85, width: 0.3, deep: 3.4, tremble: 0.14,
    high: 0.6, wide: 1.7)
  of ThumpTour: return WaveLook(bold: 1 + float32(wave.nth), width: 0.26, deep: 3.4,
    tremble: 0.2, high: 1.05, wide: 2.6, sign: 2.4,
    waits: if wave.nth == 0: 0.8'f32 else: 1.6'f32) # his windup, and between two
  # An encore is weaker and has a sign.
  let part = 0.55 + 0.45 * min(1'f32, wave.strength)
  result.width *= part
  result.deep *= part
  result.high *= wave.strength
  result.waits = 1.2          # as in his rules
  if wave.nth > 0: result.sign = 0.95

proc rolls(fx: var Effects; wave: WaveSeen; look: WaveLook; ink: Ink; near, torn: float32) =
  let isFoe = fx.isFoe(wave.team)
  let isMine = fx.isMine(UnitId(wave.by))
  let isGreat = wave.kind == ThumpTour
  let crest = wave.front + wave.thick / 2
  var k = near
  if not isFoe: k = if isMine: 0.8 else: sizeFor(fx.loudness(wave.p)) * 0.9
  let size = if isGreat and not isMine and not isFoe: 0.55 * k else: k
  let up = unit((wave.front + 0.3) / 1.4)
  if isFoe and near < 1: fx.outline wave, (1 - near) * (1 - torn)
  if size > 0.02:
    fx.beats Beats(p: wave.p, dir: wave.dir, front: crest, half: wave.half, torn: torn,
      gap: look.gap, tremble: look.tremble, width: look.width * size * (0.45 + 0.55 * up),
      bold: if isMine: look.bold else: floor(1.5 + (look.bold - 1) * near),
      deep: look.deep * (if isMine or isFoe: size else: 0.5'f32),
      hot: if isMine: 0.9'f32 else: near, seed: seedOf(wave.handle)), ink
  fx.tremor Tremor(p: wave.p, dir: wave.dir, half: wave.half, front: crest, wide: look.wide,
    high: look.high * (if isGreat: 1'f32 else: 0.4 + 0.6 * k) * up * (1 - torn))

proc thumpWave*(fx: var Effects; wave: WaveSeen; gone: float32) =
  ## While it waits, a hand shows where; then its beats roll until they wear out.
  let look = lookOf(wave)
  let ink = fx.sideInk(wave.team, wave.by)
  let near = fx.pressing(wave, gone)
  let sign = if near > 0.02: look.sign * near else: 0'f32
  if wave.wait > 0:
    if sign > 0 and wave.wait <= look.waits:
      fx.hand wave.p, sign * (1 + 0.6 * exp((wave.wait - look.waits) * 22)), ink,
        1 - wave.wait / look.waits, gone, exp((wave.wait mod 0.4 - 0.4) * 11)
    return
  var now = wave
  now.front += wave.speed * EndFor * gone
  let started = now.front / (wave.speed * 0.16)
  if sign > 0 and started < 1: fx.hand wave.p, sign * (1 + 0.25 * started), ink, 1, started, 0
  let fades = min(1.8'f32, wave.reach * 0.35)
  fx.rolls now, look, ink, near, max(gone, unit((now.front - wave.reach + fades) / fades))
  if wave.kind == ThumpTour and fx.passes(now): fx.shake 0.3

proc thumpRipple*(fx: var Effects; shot: ShotSeen; gone: float32) =
  ## Q's wave once it bounces: three short beats.
  let isFoe = fx.isFoe(shot.team)
  let isMine = fx.isMine(UnitId(shot.by))
  let ink = fx.sideInk(shot.team, shot.by)
  let p = offset(shot.p, shot.dir, -1.8)
  let half = arcsin(1.5'f32 / RippleFront)
  let loud = fx.pressing(shot, gone)
  let calm = sizeFor(fx.loudness(shot.p))
  let size = if isMine: 0.85'f32 elif loud > 0: sizeFor(loud) else: calm
  fx.beats Beats(p: p, dir: shot.dir, front: RippleFront, half: half, bold: 3, gap: 0.62,
    width: (if isFoe: 0.2 + 0.08 * loud else: 0.2'f32) * size, deep: 1.9, tremble: 0.07,
    torn: gone, hot: if isMine: 0.9'f32 elif isFoe: 0.35 + 0.65 * loud else: 0'f32,
    seed: seedOf(shot.handle)), ink
  fx.tremor Tremor(p: p, dir: shot.dir, half: half, front: RippleFront, wide: 0.9,
    high: 0.15 * calm * (1 - gone))
  if isMine or loud > 0.7:
    fx.glow shot.p.at(shot.h), 2.1 * size, fx.teamColor(shot.team), 0.8 * (1 - gone)

proc thumpFlop*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## Where he is about to come down: teeth close around it.
  let loud = fx.warn(zone, gone)
  let width = if fx.isFoe(zone.team): 0.085 * loud else: 0.05 * sizeFor(loud)
  if width > 0.002:
    let ink = fx.sideInk(zone.team, zone.by)
    fx.ring Jagged, zone.p, point(0, if fx.seen.team == 1: 1'f32 else: -1'f32), zone.r, Pi,
      min(0.6'f32, zone.r * 0.3), width, ink, 0, vec(fillOf(zone), gone, 0, 0)

# Moments

proc thumpFist*(fx: var Effects; e: Event) =
  ## Left, right and, third, both.
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, e.r, 0.3, by)
  let blow = (int(e.amount) - 1) mod 3
  if blow < 2:
    fx.burst voice, Burst(kind: Swoosh, at: e.at.at(1), r: e.r, color: fx.ownerColor(by),
      second: Hide, dir: e.dir.at, points: 1.15, dur: 0.22,
      up: vec3(0, if blow == 1: -1'f32 else: 1'f32, 0))
  else:
    let p = offset(e.at, e.dir, 1.5)
    for side in [perpendicular(e.dir), -perpendicular(e.dir)]:
      fx.burst voice, Burst(kind: Puff, at: offset(p, side, 0.8).at(0.25), r: 0.8, color: Sand,
        second: Earth, dir: side.at(0.2), go: 0.8, dur: 0.36)
    fx.throw voice, Throw(p: p, count: 5, color: Earth, size: 0.2, speed: 2.6)

proc thumpLand*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 2, LandFor, by)
  fx.start Moment(kind: ThumpLand, by: by, team: fx.teamOf(by), voice: voice,
    p: e.at, r: e.r), LandFor
  for n in 0..3:
    let dir = headingDir(float32(n) * 1.57 + 0.6)
    fx.burst voice, Burst(kind: Puff, at: offset(e.at, dir, 1.5).at(0.3), r: 1.1, color: Sand,
      second: Earth, dir: dir.at(0.1), go: 1.7, dur: 0.45)
  fx.throw voice, Throw(p: e.at, count: 8, color: Earth, size: 0.26, speed: 3.6, up: 6,
    radius: 1.2)
  fx.light voice, e.at.at, 6, fx.ownerColor(by)
  fx.shake 0.22, e.at

proc thumpLand*(fx: var Effects; m: Moment; age: float32) =
  let left = 1 - unit(age / 0.12)
  fx.beats Beats(p: m.p, dir: point(0, 1), front: 1.3 + (m.r - 1.3) * (1 - left * left),
    width: 0.3 * m.voice.size, bold: 2, deep: 2, tremble: 0.2, torn: unit((age - 0.1) / 0.24),
    hot: if m.voice.loud > 0.7: 1'f32 else: 0.5'f32),
    fx.inkFor(if fx.isMine(m.by): Cream else: fx.teamColor(m.team))
  fx.tremor Tremor(p: m.p, front: 0.8 + age * 20, wide: 1.6,
    high: 0.6 * m.voice.size * (1 - age / LandFor))

proc thumpDunk*(fx: var Effects; e: Event) =
  ## He slams the moon away; two strokes follow it until it lands.
  let by = UnitId(e.unit)
  let color = fx.ownerColor(by)
  let p = offset(e.at, e.dir, -2)
  let voice = fx.voice(p, 2.1, 0.3, by)
  let ribbons = [fx.ribbon(voice, 0.55, 0.42, color, Cream),
    fx.ribbon(voice, 0.55, 0.42, color, Cream), 0'i32]
  fx.start Moment(kind: ThumpDunk, by: by, voice: voice, p: p, dir: e.dir,
    amount: e.amount, ribbons: ribbons), max(LandFor, e.amount)
  fx.burst voice, Burst(kind: Pop, at: p.at(2.3), r: 2.1, color: Drum, second: color, points: 9)
  fx.spray voice, Spray(kind: Spark, at: p.at(1.2), count: 10, color: Cream, second: color,
    speed: 13, up: 8, dir: e.dir.at(0.7), spread: 0.7)
  fx.light voice, p.at, 6, color
  fx.shake 0.22, p

proc thumpDunk*(fx: var Effects; m: Moment; age: float32) =
  if age < LandFor:
    fx.tremor Tremor(p: m.p, front: 0.8 + age * 18, high: 0.7 * (1 - age / LandFor), wide: 1.6)
  let moon = fx.seen.units[MoonPlace]
  if fx.seen.moon.phase == Play and age < m.amount and (age < 0.15 or moon.h > 0.2):
    let side = perpendicular(m.dir) * 2
    fx.push m.ribbons[0], (moon.p - side).at(moon.h + 2.2)
    fx.push m.ribbons[1], (moon.p + side).at(moon.h + 2.2)

proc thumpCast*(fx: var Effects; e: Event) =
  ## He has pressed a key.
  if e.slot == R and Repeated notin e.marks:
    fx.start Moment(kind: ThumpWindUp, by: UnitId(e.unit), amount: e.amount),
      e.amount + 0.3

proc thumpWindUp*(fx: var Effects; m: Moment; age: float32) =
  ## Before R he drums on the ground, ever harder.
  let isStopped = age > 0.1 and age < m.amount and fx.seen.units[m.by].act != CastR
  if fx.heroAt(m.by) and not isStopped:
    for n in 0..high(Drumbeats):
      let since = age - Drumbeats[n] * m.amount
      if since > 0 and since < 0.28:
        fx.tremor Tremor(p: fx.seen.units[m.by].p, front: 0.6 + since * 13, wide: 0.9,
          high: (0.2 + 0.05 * float32(n)) * (1 - since / 0.28))
