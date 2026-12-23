## What Digby's abilities look like: pits and trenches, thrown earth, and the
## thread of a screw behind all that he drills.

import std/math
import kit/types
import ../../core/[points, pools]
import ../../game/[arena, defs, state]
import ../brushes

const
  Slabs* = 7                  ## of the paving he bursts through
  PavingRadius: float32 = 1.9
  Soil = Color(0x9A6440FF'u32)
  Loam = Color(0x6A3C48FF)
  Dusk = Color(0xA983B8FF'u32)
  Yolk = Color(0xFFD25EFF'u32)
  Amber = Color(0xE0922AFF'u32)
  Smoke = Color(0xB6ABC6FF'u32)
  SmokeShade = Color(0x7D6C9CFF)
  Upwards = Vec3(x: 0, y: 1, z: 0)
  DigbyBitSize: float32 = 1.12
  JabFor: float32 = 0.19
  BitFor: float32 = 0.62
  PopFor: float32 = 0.9
  DiveFor: float32 = 0.62
  FallBackFor: float32 = 0.74
  BurstFor: float32 = 0.3
  DrillFor: float32 = 1.1
  OutFor: float32 = 0.7
  TunnelFrom: float32 = 0.2   ## seconds into his trip
  TunnelTo: float32 = 1.02

type Trench = object
  p, dir: Point
  start, finish, half, deep, open: float32
  color: Color
  line: float32
  isPaved: bool
  seed: float32

func sprung(x: float32): float32 =
  ## Fast, a little too far, and back.
  let t = unit(x) - 1
  result = 1 + 2.4 * t * t * t + 1.4 * t * t

# Openings

func hidesSomeone(fx: Effects; p: Point; deep: float32): bool =
  ## Whether somebody is below the bottom of the hole, which wouldn't hide them.
  result = false
  for u in 0..<MaxUnits:
    if fx.seen.units[u].isSeen and fx.seen.units[u].h < -deep - 0.4 and
        within(fx.seen.units[u].p, p, 1.2): result = true

proc pit(fx: var Effects; p: Point; r, deep, open, turn, seed: float32) =
  ## With a stair like a screw's. `open` goes from 0 to 1, and a little beyond.
  if open > 0.003:
    let wide = r * sqrt(min(1'f32, 4 * open))
    fx.print DigbyHole, [vec(p.x, p.z, wide, fraction(seed * 0.618)), vec(0, open, turn, deep),
      vec(1, 0, 0, 0), Vec4(), Vec4()]
    # The shader paints the rest of the rim, which isn't quite round.
    if open > 0.08 and not fx.hidesSomeone(p, deep * open): fx.open Hole(p: p, r: wide * 0.96)

func halfAt(t: Trench; at: float32): float32 =
  ## How wide it is, seen from its middle line; the ends are round.
  let a = unit((t.finish - at) / (t.half * 1.5))
  let b = unit((at - t.start) / max(0.01'f32, (t.finish - t.start) * 0.5))
  result = 0.88 * t.half * t.open * sqrt(a * (2 - a)) * b * (2 - b)

proc trench(fx: var Effects; t: Trench) =
  if t.open > 0.01 and t.finish - t.start >= 0.15:
    fx.print DigbyHole, [vec(t.p.x, t.p.z, t.half, fraction(t.seed * 0.618)),
      vec(1, t.open, 0, t.deep), vec(t.dir.x, t.dir.z, t.start, t.finish),
      vec(0, t.line, if t.isPaved: 1'f32 else: 0'f32, 0), vec(t.color)]
    let step = max(0.5'f32, (t.finish - t.start) / 14)
    var at = t.start
    while at < t.finish:
      let next = min(t.finish, at + step)
      let half = min(t.halfAt(at), t.halfAt(next))
      if half > 0.05: fx.open Hole(p: t.p, dir: t.dir, start: at, finish: next, half: half)
      at = next

# Marks, threads and earth

proc rake(fx: var Effects; p, dir: Point; far, long, k, half: float32; color: Color) =
  ## Four claws' marks.
  if k >= 0.03:
    let ink = fx.inkFor(color)
    fx.print DigbyMarks, [vec(p.x, 0, p.z, far + long + 0.2), vec(dir.z, 0, -dir.x, 1),
      vec(dir.x, 0, dir.z, 0), vec(far, long, k, half),
      vec(packed(ink.light), packed(ink.shade), packed(ink.deep), 0)]

proc thread(fx: var Effects; at, way: Vec3; long, wide, t, turn, flare: float32; color: Color;
    pull: float32) =
  ## A screw's thread in the air, along `way`.
  if t < 1:
    let ink = fx.inkFor(color)
    fx.print DigbyAir, [vec(at.x, at.y, at.z, wide), vec(way.x, way.y, way.z, 2),
      vec(0, 0, 0, pull), vec(long, t, turn, flare),
      vec(packed(ink.light), packed(ink.shade), packed(ink.deep), 0)]

proc whirl(fx: var Effects; voice: Voice; p: Point; dur, long, wide, turns, pull: float32;
    team: int8) =
  ## A thread that shoots up from the ground.
  fx.start Moment(kind: DigbyWhirl, voice: voice, p: p, h: long, r: wide, amount: turns,
    seed: pull, team: team), dur

proc digbyWhirl*(fx: var Effects; m: Moment; age: float32) =
  let t = age / m.dur
  fx.thread m.p.at, Upwards, m.h * m.voice.size, m.r * m.voice.size, t, m.amount * arrived(t),
    1, fx.teamColor(m.team), m.seed

proc dirt(fx: var Effects; voice: Voice; p: Point; count, clouds: int; r: float32) =
  ## Earth thrown up.
  fx.throw voice, Throw(p: p, count: count, color: Soil, size: 0.2, speed: 3.4, up: 5.4,
    radius: r * 0.5)
  fx.spray voice, Spray(kind: Dust, at: p.at(0.15), count: count + 5, color: Soil, second: Loam,
    size: 0.2, speed: 4.6, up: 5, radius: r * 0.6, life: 0.42)
  for n in 0..<clouds:
    let dir = headingDir(float32(n) / float32(clouds) * Pi * 2 + 0.6)
    fx.burst voice, Burst(kind: Puff, at: p.at(0.25), r: 0.75, color: Earth, second: Dusk,
      dir: dir.at(0.12), go: r * 0.8, dur: 0.44)

# The headlamp

const
  LampFar: float32 = 20
  LampHalf: float32 = Pi / 4

proc digbyBeam*(fx: var Effects; prop: UnitSeen; gone: float32) =
  ## The light on the ground, cut off by what stands in its way. Only the dark
  ## shows it, so by day it isn't worked out.
  let bright = prop.look[0] * (1 - gone)
  if bright < 0.02 or (fx.night <= 0 and not fx.seen.isEclipsed): return
  var p = prop.p
  if fx.heroAt(prop.owner): p = fx.seen.units[prop.owner].p
  let yaw = heading(prop.face)
  # Rays past both edges of each solid and at its roundings, and some between.
  var angles = List[258, float32]()
  var near = List[48, int]()
  for i in -14..14: angles.add float32(i) / 14 * LampHalf
  for i in 0..<Solids.len:
    let solid = Solids.items[i]
    let r = solid.r + 0.1
    if within(p, solid.middle, LampFar + solid.span):
      near.add i
      for tip in 0..(if solid.isLong: 1 else: 0):
        let way = (if tip == 0: solid.a else: solid.b) - p
        let far = way.length
        if far > r and far <= LampFar + r:
          let middle = angleDelta(yaw, heading(way))
          for k in [-1.0005'f32, -0.9995, -0.8, -0.45, 0, 0.45, 0.8, 0.9995, 1.0005]:
            let angle = middle + k * arcsin(r / far)
            if abs(angle) < LampHalf: angles.add angle
  for i in 1..<angles.len:
    let angle = angles.items[i]
    var k = i
    while k > 0 and angles.items[k - 1] > angle:
      angles.items[k] = angles.items[k - 1]
      dec k
    angles.items[k] = angle
  var last = p
  for i in 0..<angles.len:
    let dir = headingDir(yaw + angles.items[i])
    var far = LampFar
    for n in 0..<near.len:
      let hit = Solids.items[near.items[n]].meets(p, dir, far, 0.1)
      if hit.hit and hit.d < far: far = min(LampFar, hit.d + 0.12)
    let at = offset(p, dir, far)
    if i > 0:
      fx.print DigbyBeam, [vec(p.x, p.z, yaw, bright), vec(last.x, last.z, at.x, at.z)]
    last = at

# The drill hand

proc digbyJab*(fx: var Effects; e: Event) =
  ## Stronger once his blows add up.
  let by = UnitId(e.unit)
  let voice = fx.voice(offset(e.at, e.dir, e.r), 0.8, JabFor, by)
  var h: float32 = 1
  var isHot = false
  if fx.heroAt(by):
    h += fx.seen.units[by].h
    isHot = fx.seen.units[by].look[0] > 0.9
  let color = fx.ownerColor(by)
  fx.start Moment(kind: DigbyJab, by: by, voice: voice, p: e.at, dir: e.dir, h: h,
    r: e.r, amount: if isHot: 1'f32 else: 0'f32), JabFor
  fx.spray voice, Spray(kind: Spark, at: offset(e.at, e.dir, e.r - 0.3).at(h),
    count: if isHot: 9 else: 4, color: Cream, second: if isHot: Yolk else: color, speed: 8,
    up: 3, dir: e.dir.at, spread: 1.1)

proc digbyJab*(fx: var Effects; m: Moment; age: float32) =
  let t = age / JabFor
  let long = 1.9 + 0.4 * m.amount
  let way = arrived(t)
  fx.thread offset(m.p, m.dir, m.r - long + 0.25 * way).at(m.h), m.dir.at, long,
    0.6 + 0.14 * m.amount, t, 1.5 * way, 0, fx.ownerColor(m.by), 0.4

proc digbyCast*(fx: var Effects; e: Event) =
  ## The engine on his right arm coughs.
  let by = UnitId(e.unit)
  if e.slot in {Q, R} and fx.heroAt(by):
    fx.burst fx.voice(e.at, 0.42, 0.4, by), Burst(kind: Puff, at: fx.handOf(by), r: 0.42,
      color: Smoke, second: SmokeShade, dir: Upwards, go: 0.9, dur: 0.4)

# Q: the bit runs along in the ground and pops out at its end

proc showBit(fx: var Effects; p, dir: Point; h, tilt, spin, size: float32; team: int8) =
  if size > 0.01:
    fx.show Thing(model: Model.DigbyBit, team: fx.teamColor(team),
      place: placed(p.at(h), dir, size).turned(tilt, 0, spin))

proc digbyBit*(fx: var Effects; shot: ShotSeen; gone: float32) =
  discard fx.pressing(shot, gone)
  if fx.hasJustEnded(gone):
    let isHit = shot.fate == Struck
    let voice = fx.voice(shot.p, 1, BitFor, UnitId(shot.by))
    fx.start Moment(kind: DigbyBit, team: shot.team, voice: voice, p: shot.p,
      dir: shot.dir, amount: if isHit: 1.7'f32 else: 1'f32, seed: seedOf(shot.handle)), BitFor
    if isHit:
      fx.whirl voice, shot.p, 0.3, 2.6, 1.05, 1.4, -0.4, shot.team
      fx.dirt voice, shot.p, 4, 2, 0.9
  if gone > 0: return
  let sunk = smooth(shot.flown / shot.speed / 0.12)
  fx.showBit shot.p, shot.dir, 0.08 + 0.05 * sin(fx.now * 31), -0.1 - 0.5 * (1 - sunk),
    fraction(fx.now * 5) * Pi * 2, DigbyBitSize, shot.team
  fx.tremor Tremor(p: shot.p, front: 0.55, high: 0.16, wide: 0.8)
  if int(shot.flown / 1.5) != int((shot.flown - shot.speed * fx.dt) / 1.5):
    fx.spray fx.plainVoice(shot.p, UnitId(shot.by)), Spray(kind: Dust, count: 3, color: Soil,
      at: offset(shot.p, shot.dir, -0.6).at(0.1), second: Loam, size: 0.2, up: 5, radius: 0.5,
      life: 0.36)

proc digbyBit*(fx: var Effects; m: Moment; age: float32) =
  ## Flies out, turns over and falls back in. `amount` is how high.
  let t = age / BitFor
  let h = m.amount * 4 * t * (1 - t) - 0.9 * t * t
  let tilt = 1.5 * smooth(t * 1.4) - 1.1 * sin(min(1'f32, t * 1.6) * Pi)
  fx.showBit offset(m.p, m.dir, t * 1.2), m.dir, h, tilt, age * Pi * 10,
    DigbyBitSize * (1 - smooth((t - 0.86) / 0.14)), m.team
  fx.pit m.p, 0.7, 0.8, sprung(age / 0.1) * (1 - smooth((t - 0.7) / 0.3)),
    0.4 * (1 - arrived(t * 2)), m.seed * 97

proc digbyRidge*(fx: var Effects; track: TrackSeen; gone: float32) =
  ## The furrow behind the bit. It closes once the bit is gone.
  let since = if track.grows: 0'f32 else: max(0'f32, track.age - track.head / BankSpeed)
  let open = (1 - smooth(since / 0.3)) * (1 - gone)
  if open > 0:
    fx.trench Trench(p: track.p, dir: track.dir, start: max(track.tail, track.head - 3.4 * open),
      finish: track.head + (if track.grows: 0.4'f32 else: 0'f32), half: 0.34, deep: 0.62,
      open: open, color: fx.teamColor(track.team), line: unit(1 - 5 * since), isPaved: true,
      seed: seedOf(track.handle))

proc digbyPop*(fx: var Effects; e: Event) =
  ## The bit tosses the moon.
  let by = UnitId(e.unit)
  let voice = fixedVoice(1) # everybody follows the moon
  fx.whirl voice, e.at, 0.36, 4.2, 1.9, 1.7, 0.2, fx.teamOf(by)
  fx.start Moment(kind: DigbyPop, by: by, voice: voice, p: e.at), PopFor
  fx.dirt voice, e.at, 7, 3, 1.6
  fx.light voice, e.at.at(0.6), 4, Yolk, dur = 0.22
  fx.shake 0.22, e.at

proc digbyPop*(fx: var Effects; m: Moment; age: float32) =
  fx.pit m.p, 1.55, 1.5, sprung(age / 0.12) * (1 - smooth((age - 0.5) / 0.4)),
    0.5 * (1 - arrived(age / 0.3)), 7
  if age < 0.34:
    fx.tremor Tremor(p: m.p, front: 1 + 9 * age, high: 0.42 * (1 - age / 0.34), wide: 1.3)

# SPACE: under the ground

proc digbyDive*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let p = offset(e.at, e.dir, 0.55)
  let voice = fx.voice(p, 1.1, DiveFor, by)
  fx.start Moment(kind: DigbyDive, by: by, voice: voice, p: p,
    seed: floor(fx.roll * 97)), DiveFor
  fx.dirt voice, p, 5, 3, 1.1

proc digbyDive*(fx: var Effects; m: Moment; age: float32) =
  let shut = smooth((age - 0.34) / 0.26)
  fx.pit m.p, 1.1, 1.5, sprung(age / 0.12) * (1 - shut),
    0.9 * (1 - arrived(age / 0.34)) - 0.4 * shut, m.seed

proc digbySelf*(fx: var Effects; u: UnitId) =
  ## The heap of earth that goes with him, and the broken ground behind it.
  var kept = fx.digby[u]
  let he = fx.seen.units[u]
  let isUnder = Under in he.flags and he.where == Ground
  let rises = isUnder and Hero1 in he.flags
  let step = if kept.isKnown: he.p - kept.p else: Point()
  let far = step.length
  let isFresh = isUnder and kept.under == 0
  kept.p = he.p
  kept.under = if isUnder: kept.under + fx.dt else: 0'f32
  if isFresh:
    # The player may see him only now, long after he went down.
    let isDeep = not kept.isKnown and he.h < -2
    kept.high = if isDeep: 1 else: 0
    if isDeep: kept.under = 1
    kept.gone = 0
    kept.dir = he.face
  kept.isKnown = true
  let swells = if rises: unit(he.age / 0.7) else: 0'f32
  let bursts = rises and he.age > 0.46
  let isHeaped = isUnder and kept.under >= 0.26
  let isGone = bursts or (not isUnder and kept.high > 0.05)
  kept.high = kept.high.toward(if isHeaped: 1 + 0.5 * swells else: 0'f32, 9, fx.dt)
  kept.gone = kept.gone.toward(if isGone: 1'f32 else: 0'f32, 10, fx.dt)
  if isUnder and far < 3:
    let speed = far / max(0.001'f32, fx.dt)
    kept.fast = kept.fast.toward(unit((speed - 0.6) / 4), 6, fx.dt)
    if speed > 1:
      let turn = angleDelta(heading(kept.dir), heading(step))
      kept.dir = headingDir(heading(kept.dir) + turn * (1 - exp(-8 * fx.dt)))
    kept.way += far
    kept.sinceScar += far
    if kept.sinceScar > 0.55 and kept.under > 0.2:
      kept.sinceScar = 0
      kept.scars[kept.next] = he.p
      kept.scarredAt[kept.next] = fx.now
      kept.next = (kept.next + 1) mod kept.scars.len
  fx.digby[u] = kept
  for i in 0..<kept.scars.len:
    let t = (fx.now - kept.scarredAt[i]) / 0.8
    let grown = smooth(t * 9) * (1 - smooth((t - 0.35) / 0.65))
    if kept.scarredAt[i] > 0 and grown > 0.02:
      fx.print DigbyMarks, [vec(kept.scars[i].x, 0, kept.scars[i].z, 0.775),
        vec(1, 0, 0, 0), vec(0, 0, 1, 0), vec(grown, lot(float32(i), 1, 3), 0.62, 0), Vec4()]
  if kept.high > 0.02 and kept.gone < 0.985:
    var mound = Thing(model: Model.DigbyMound, team: fx.teamColor(he.team), count: 1,
      place: placed(he.p.at, kept.dir))
    mound.numbers[0] = vec(kept.high, kept.way, kept.fast, kept.gone)
    fx.show mound
    if rises:
      fx.tremor Tremor(p: he.p, front: 0.9 + 1.6 * swells, high: 0.12 * swells, wide: 1.2)

# He bursts through the paving, which shakes, breaks open and falls back

func slabCorner*(k: int): Point =
  ## Of the slab `k`, around their middle.
  let angle = (float32(k) + 0.45 * (lot(1, k, 2) - 0.5)) / float32(Slabs) * Pi * 2
  result = headingDir(angle) * (PavingRadius * (0.9 + 0.16 * lot(1, k, 3)))

func tilt(seed: float32; k: int; wait, now: float32): float32 =
  ## How far a slab has swung up, `wait` seconds before he comes out.
  let r = lot(seed, k, 5)
  let a = smooth((0.72 - wait) / 0.42)
  result = (0.13 + 0.05 * r) * a +
    0.05 * a * sin(now * (34 + 9 * r) + float32(k) * 2) * unit(wait / 0.2) +
    (1.5 + 0.35 * r) * smooth((0.3 - 0.05 * r - wait) / 0.26)

func gives(p: Point; turn: float32; k: int): float32 =
  ## A slab against a building only trembles.
  let middle = (slabCorner(k) + slabCorner((k + 1) mod Slabs)) * 0.5
  result = if hasRoom(p + rotated(middle, turn), 0.25): 1 else: 0.06

proc digbyUp*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  fx.warn zone, gone
  let seed = seedOf(zone.handle)
  let turn = lot(seed, 0, 1) * Pi * 2
  if fx.hasJustEnded(gone):
    fx.start Moment(kind: DigbyUp, p: zone.p, seed: seed,
      amount: if zone.wait > 0.15: tilt(seed, 0, zone.wait, 0) else: 2'f32), FallBackFor
  if gone > 0: return
  let fill = fillOf(zone)
  var paving = Paving(p: zone.p, turn: turn)
  for k in 0..<Slabs:
    paving.tilts[k] = gives(zone.p, turn, k) * tilt(seed, k, zone.wait, fx.now)
  fx.frame.pavings.add paving
  fx.pit zone.p, PavingRadius * 0.84, 1.7, smooth((0.66 - zone.wait) / 0.2), 0.3 * fill,
    seed * 97
  fx.tremor Tremor(p: zone.p, front: zone.r * (0.35 + 0.65 * fill), high: 0.16 * fill, wide: 1.5)

proc digbyUp*(fx: var Effects; m: Moment; age: float32) =
  ## The slabs fall back; `amount` is how far they had come.
  var paving = Paving(p: m.p, turn: lot(m.seed, 0, 1) * Pi * 2)
  for k in 0..<Slabs:
    let t = (age - 0.1 - 0.07 * lot(m.seed, k, 6)) / 0.32
    let bounce = (t - 1.22) / 0.22
    var tilt = tilt(m.seed, k, 0, 0)
    if t < 0: tilt = min(m.amount, tilt + 0.2 * arrived(age / 0.1))
    elif t < 1: tilt = min(m.amount, tilt + 0.2) * (1 - t * t)
    else: tilt = 0.14 * max(0'f32, 1 - bounce * bounce)
    paving.tilts[k] = gives(m.p, paving.turn, k) * tilt
  fx.frame.pavings.add paving
  fx.pit m.p, PavingRadius * 0.84, 1.7, 1 - smooth((age - 0.3) / 0.22), 0.3, m.seed * 97

proc digbyBurst*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.8, BurstFor, by)
  fx.whirl voice, e.at, 0.32, 3.3, 1.35, 1.7, -1, fx.teamOf(by)
  fx.dirt voice, e.at, 8, 5, e.r * 0.8
  fx.start Moment(kind: DigbyBurst, by: by, voice: voice, p: e.at, r: e.r), BurstFor
  fx.shake 0.2, e.at

proc digbyBurst*(fx: var Effects; m: Moment; age: float32) =
  let t = age / BurstFor
  fx.tremor Tremor(p: m.p, front: 0.6 + m.r * arrived(t), high: 0.36 * (1 - t), wide: 1.2)

# R: straight through to the other side

proc arrival(fx: var Effects; p: Point; dir: Point; k: float32) =
  ## Shows the player where they come out and which way they face.
  let at = if canArrive(-p, fx.seen.team): -p else: p
  let r = 0.95 * (1.5 - 0.5 * k)
  fx.fill circle(at, r), Hatch(ink: White, wash: Umber, tint: 0.3 * k)
  fx.edge circle(at, r, -dir), Line(ink: White, width: 0.08 * k, least: 3.6, rank: Aim)
  fx.fill Area(shape: Cone, p: offset(at, dir, -r - 0.38), dir: dir, r: 0.34 * k, w: 0.58),
    Hatch(ink: White, wash: White, tint: 1, rank: Aim)

proc digbyGrab*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## Claws reach out and close once he grabs.
  fx.warn zone, gone
  if fx.isMine(UnitId(zone.by)) and gone == 0: fx.arrival zone.p, zone.dir, 1
  let fill = fillOf(zone)
  var near = smooth((fill - 0.55) / 0.45) * 0.55
  var k = smooth((fill - 0.4) / 0.35)
  if gone > 0:
    if zone.wait > 0.06: return # stopped
    near += 0.45 * arrived(gone)
    k *= 1 - smooth(gone)
  fx.rake zone.p, zone.dir, zone.r - 0.95 - 1.5 * near, 0.9, k, zone.width,
    fx.teamColor(zone.team)

proc digbyDrill*(fx: var Effects; e: Event) =
  ## Somebody goes down: he himself, or whom he drags along.
  let by = UnitId(e.unit)
  let isSelf = e.other == e.unit
  let goes = e.amount > 0
  let r: float32 = if isSelf: 1.5 else: 1.15
  let voice = fx.voice(e.at, r, DrillFor, by, if isSelf: Nobody else: UnitId(e.other))
  fx.dirt voice, e.at, if isSelf: 6 else: 3, if isSelf: 3 else: 1, r
  # A far trip leaves a hole there, which takes the place of this one.
  fx.start Moment(kind: DigbyDrill, by: by, voice: voice, p: e.at, r: r,
    seed: float32(e.other + 3), amount: if goes: 0.62'f32 else: 0.8'f32), DrillFor
  if isSelf:
    fx.shake 0.2, e.at
    if goes:
      fx.start Moment(kind: DigbyTunnel, by: by, team: fx.teamOf(by), voice: voice,
        p: e.at, dir: e.dir), TunnelTo

proc digbyDrill*(fx: var Effects; m: Moment; age: float32) =
  fx.pit m.p, m.r, 2.6, sprung(age / 0.14) * (1 - smooth((age - m.amount) / 0.3)),
    1.6 * (1 - arrived(age / 0.5)), m.seed

proc digbyTunnel*(fx: var Effects; m: Moment; age: float32) =
  ## The ground opens over him from one side of the stadium to the other.
  if fx.isMine(m.by) and age < 1: fx.arrival m.p, m.dir, min(1'f32, (1 - age) / 0.15)
  let goal = -m.p
  let long = distance(m.p, goal)
  if long < 6 or age < TunnelFrom: return
  let k = unit(age)
  let at = long * k * k * k * (k * (k * 6 - 15) + 10) # as in the rules
  let open = smooth((age - TunnelFrom) / 0.14) * smooth((TunnelTo - age) / 0.2)
  let dir = direction(m.p, goal)
  let tip = min(long, at + 3.6)
  fx.trench Trench(p: m.p, dir: dir, start: max(0'f32, at - 11 * (0.35 + 0.65 * open)),
    finish: tip, half: 2.35, deep: 4, open: open, color: fx.teamColor(m.team), line: 1, seed: 5)
  fx.tremor Tremor(p: offset(m.p, dir, tip), front: 1.6, high: 0.34 * open, wide: 1.8, dir: dir,
    half: 1.5)
  if age > 0.6:
    fx.tremor Tremor(p: goal, front: 1.1 + 0.5 * sin(fx.now * 40), wide: 1.5,
      high: 0.4 * smooth((age - 0.6) / 0.36))

proc digbyOut*(fx: var Effects; e: Event) =
  ## They are out. Far away a hole is open already.
  let by = UnitId(e.unit)
  let isSelf = e.other == e.unit
  let voice = fx.voice(e.at, 1.6, OutFor, by, if isSelf: Nobody else: UnitId(e.other))
  if e.amount == 0:
    fx.start Moment(kind: DigbyOut, by: by, voice: voice, p: e.at,
      r: if isSelf: 1.4'f32 else: 1.1'f32, seed: float32(e.other + 9)), OutFor
  if isSelf:
    fx.whirl voice, e.at, 0.36, 4, 1.6, 2, -1, fx.teamOf(by)
    fx.dirt voice, e.at, 7, 4, 2.2
    fx.light voice, e.at.at(0.8), 4, Amber, dur = 0.24
    fx.shake 0.26, e.at
  else: fx.dirt voice, e.at, 2, 1, 1

proc digbyOut*(fx: var Effects; m: Moment; age: float32) =
  fx.pit m.p, m.r, 1.8, sprung(age / 0.08) * (1 - smooth((age - 0.34) / 0.34)),
    -0.7 * (1 - arrived(age / 0.4)), m.seed
