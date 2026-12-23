## What Newt's abilities look like: his apples, and the floor that he lifts.

import std/math
from kit/ddcore import Mat4, cross, dot
import kit/types
import ../../core/points
import ../../game/[arena, defs, state]
import ../brushes

const
  Golden = Color(0xFFD943FF'u32)
  Rust = Color(0xDE9A26FF'u32)
  Flesh = Color(0xFFF3CFFF'u32)
  Leafy = Color(0x8EDB46FF'u32)
  Pine = Color(0x349A56FF)
  Violet = Color(0x8F8CFFFF'u32)
  Stone = Color(0xD9CDC6FF'u32)
  Dusty = Color(0xEFE2D2FF'u32)
  Lilac = Color(0xB9A5C4FF'u32)
  Lavender = Color(0x9A94FFFF'u32)
  Grape = Color(0x4F38C6FF)
  Lit = Color(0xFFA733FF'u32)
  Bruise = Color(0x6A5490FF)
  Up = Vec3(x: 0, y: 1, z: 0)
  AppleReach: float32 = 5     ## as in his rules
  AppleSize: float32 = 1.2    ## radius of a rolling apple
  FallSize: float32 = 1.5
  BonkUp: float32 = 3.6       ## how an apple jumps off a head
  BonkPull: float32 = 19
  BonkOut: float32 = 1.9
  BonkLow: float32 = 0.36
  BonkHop: float32 = 0.84'f32 * BonkUp / BonkPull
  Above: float32 = 2.2        ## the ring over him, as he hangs upside down
  Step: float32 = 1.25
  LiftsAt: float32 = 1.67     ## seconds a slab rises
  Drops: float32 = 0.33
  Slams: float32 = 2
  Settled: float32 = 2.8
  Early: float32 = 0.8        ## the first cracks, before the lift
  Thick: float32 = 0.8        ## a slab is made flatter by this
  Rim: float32 = 0.16         ## of a slab above its middle

type
  Slab = object
    ## A piece of the floor that comes loose.
    p: Point
    size, turn: float32
    isThere: bool             ## it found room

  Quake = object
    ## The floor above a crater to be, always the same for the same `seed`.
    p: Point
    r, seed: float32
    slabs: array[10, Slab]

func stood(p: Vec3; x, y, z, size: float32; flat: float32 = 1): Mat4 =
  ## Turned about its z, then the x, then the y axis.
  let (cx, sx) = (cos(x), sin(x))
  let (cy, sy) = (cos(y), sin(y))
  let (cz, sz) = (cos(z), sin(z))
  let high = size * flat
  result = Mat4(m: [
    [(cy * cz + sy * sx * sz) * size, cx * sz * size, (cy * sx * sz - sy * cz) * size, 0],
    [(sy * sx * cz - cy * sz) * high, cx * cz * high, (sy * sz + cy * sx * cz) * high, 0],
    [sy * cx * size, -sx * size, cy * cx * size, 0], [p.x, p.y, p.z, 1]])

proc fruit(fx: var Effects; model: Model; place: Mat4; team: int8; burnt: float32 = 0) =
  fx.show Thing(model: model, place: place, team: fx.teamColor(team), count: 1,
    numbers: [vec(burnt, 0, 0, 0), Vec4(), Vec4(), Vec4(), Vec4(), Vec4(), Vec4(), Vec4()])

# His shots

proc newtPellet*(fx: var Effects; shot: ShotSeen; gone: float32) =
  ## Spins, tilted towards the eye.
  let head = fx.fly(shot, gone, ShotLook(color: Lavender, second: Grape, size: 0.5,
    width: 0.17, life: 0.2, reach: 2.4))
  if not head.isOn: return
  let size = min(1.5'f32, head.size)
  let back = fx.eye.back
  let way = shot.dir.at
  let ahead = upright(way - back * dot(way, back))
  let up = upright(cross(back, ahead) - ahead * 0.4) * 0.883 + back * 0.469
  let right = upright(cross(up, back))
  let front = cross(right, up)
  let turn = seedOf(shot.handle) * 6.28 + fx.now * 9
  let x = (right * cos(turn) - front * sin(turn)) * size
  let y = up * size
  let z = (right * sin(turn) + front * cos(turn)) * size
  fx.fruit NewtPellet, Mat4(m: [[x.x, x.y, x.z, 0], [y.x, y.y, y.z, 0], [z.x, z.y, z.z, 0],
    [shot.p.x, shot.h, shot.p.z, 1]]), shot.team

proc newtApple*(fx: var Effects; shot: ShotSeen; gone: float32) =
  ## Rolls along; once lit it glows until it bursts.
  let head = fx.fly(shot, gone, ShotLook(color: Golden, second: Rust, size: AppleSize,
    width: 0.62, life: 0.5, reach: 5))
  let burnt = shot.grown
  if not shot.isLit and fx.isFoe(shot.team):
    # They may light it: how far it would reach.
    let isNear = gone == 0 and within(shot.p, fx.ears, AppleReach + 0.5)
    let k = fx.danger(keyOf(5, shot.handle), if isNear: 1'f32 else: Far)
    if k > 0:
      let area = circle(shot.p, AppleReach, shot.dir)
      let ink = fx.inkFor(Foe).light
      fx.edge area, Line(ink: ink, width: 0.05 * k, least: 2.2 * k, dash: 1.1, on: 0.55,
        rank: Danger)
      fx.chevrons area, Chevrons(ink: ink, every: 2.6, size: 0.42 * k, reach: 2,
        at: fraction(fx.now * 1.1), rank: Danger)
  if not head.isOn: return
  # It grows out of his hand.
  let small = 1 - smooth(shot.flown / 1.5)
  let size = min(1.2'f32, head.size) * (1 - 0.66 * small)
  let p = offset(shot.p, shot.dir, 0.8 * small)
  fx.fruit NewtApple, stood(p.at(AppleSize * size), shot.flown / AppleSize, heading(shot.dir),
    0.5, size * (1 + 0.14 * burnt * burnt * burnt)), shot.team, burnt
  if burnt > 0: fx.glow shot.p.at(AppleSize), 3 + 2 * burnt, Lit, burnt

proc newtBoom*(fx: var Effects; zone: ZoneSeen; gone: float32) = fx.warn zone, gone
  ## Rolls along with a lit apple.

proc newtBurst*(fx: var Effects; e: Event) =
  let k = 1 + 0.25 * min(1'f32, e.amount / 0.6)
  let voice = fx.voice(e.at, 2.1, 0.3, UnitId(e.unit))
  fx.burst voice, Burst(kind: Pop, at: e.at.at(0.55), r: 2.1 * k, color: Golden, second: Rust,
    core: Flesh, points: 5, dir: e.dir.at, up: Up, dur: 0.26, pull: 0.4)
  fx.run voice, Runner(p: e.at, start: 1.2, r: e.r, dur: 0.32, width: 0.13 * k,
    color: fx.ownerColor(UnitId(e.unit)))
  fx.spray voice, Spray(kind: Shard, at: e.at.at(0.8), count: 9, color: Golden, second: Rust,
    speed: 7, up: 4.5, size: 0.34 * k, life: 0.5)
  fx.spray voice, Spray(kind: Leaf, at: e.at.at(1.3), count: 9, color: Leafy, second: Pine,
    speed: 6, up: 5, size: 0.3, life: 0.8)
  fx.light voice, e.at.at(1), 6, Golden, dur = 0.28
  fx.shake 0.07 * k, e.at

# The apple that falls on a head

func headUnder(fx: Effects; zone: ZoneSeen): float32 =
  ## How high the head is that the apple will hit.
  result = 0
  for u in 0..<FirstProp:
    let unit = fx.seen.units[u]
    if unit.isSeen and unit.alive and unit.team != zone.team and
        unit.kind in {HeroUnit, CrabUnit}:
      let top = unit.h + (if unit.kind == HeroUnit: 2.1'f32 else: 1'f32)
      result = max(result, top * smooth((zone.r * 0.8 - distance(unit.p, zone.p)) / 0.3))

proc newtFall*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  fx.warn zone, gone
  if gone > 0 or zone.wait <= 0: return
  let s = zone.wait
  let seed = seedOf(zone.handle) * 6.28
  let t = fillOf(zone)
  fx.fruit NewtFall, stood(zone.p.at(fx.headUnder(zone) + 0.36 * FallSize + 7 * s + 42 * s * s),
    0.25 * sin(s * 9 + seed), seed + s * 5, 0.2, FallSize), zone.team
  fx.fill Area(shape: Circle, p: zone.p, r: zone.r * (0.2 + 0.5 * t * t)),
    Hatch(ink: Umber, tint: 0.6, rank: Calm)

proc newtBonk*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1, 0.3, by, UnitId(e.other))
  var top = BonkLow
  if fx.heroAt(UnitId(e.other)): top += fx.seen.units[e.other].h + 2.1
  fx.burst voice, Burst(kind: Splat, at: e.at.at(top - 0.3), color: Golden, second: Rust,
    r: if e.amount > 0: 1'f32 else: 0.7'f32, core: Flesh, dur: 0.28)
  fx.spray voice, Spray(kind: Leaf, at: e.at.at(top), count: 4, color: Leafy, second: Pine,
    speed: 3, up: 3, size: 0.24, life: 0.6)
  let down = (BonkUp + sqrt(BonkUp * BonkUp + 2 * BonkPull * (top - BonkLow))) / BonkPull
  let turn = Pi / 2 + (if fx.roll < 0.5: 0'f32 else: Pi) + (fx.roll - 0.5) * 0.8
  fx.start Moment(kind: NewtBonk, by: by, team: fx.teamOf(by), p: e.at, h: top,
    dir: headingDir(turn), seed: turn, amount: down), down + BonkHop + 0.55

proc newtBonk*(fx: var Effects; m: Moment; age: float32) =
  ## The apple bounces off the head, then lies for a moment.
  let since = age - m.amount
  let far = BonkOut * min(age, m.amount) + 0.5 * BonkOut * unit(since / BonkHop) * BonkHop +
    0.3 * (1 - exp(-5 * max(0'f32, since - BonkHop)))
  let size = max(0.001'f32, smooth((m.dur - age) / 0.18))
  var high = 0.42 * BonkUp * since - 0.5 * BonkPull * since * since
  if since < 0: high = m.h - BonkLow + BonkUp * age - 0.5 * BonkPull * age * age
  fx.fruit NewtFall, stood(offset(m.p, m.dir, far).at(BonkLow * size + max(0'f32, high)),
    far * 2.1 * m.dir.z + 0.2, m.seed, -far * 2.1 * m.dir.x, size), m.team

# Upside down

proc newtFloat*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.7, 0.3, by)
  fx.burst voice, Burst(kind: Hoop, at: e.at.at(0.12), r: 1.7, start: 0.35, second: Violet,
    color: fx.ownerColor(by), up: Up, dur: 0.3, points: 6)
  fx.spray voice, Spray(kind: Shard, at: e.at.at(0.1), count: 7, color: Stone, second: Violet,
    speed: 0.8, up: 6, size: 0.2, radius: 0.7, life: 0.7)

proc newtLand*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let voice = fx.voice(e.at, 1.7, 0.4, by)
  fx.burst voice, Burst(kind: Hoop, at: e.at.at(0.12), r: 1.7, start: 0.3, second: Violet,
    color: fx.ownerColor(by), up: Up, dur: 0.3, points: 7)
  fx.burst voice, Burst(kind: Puff, at: e.at.at(0.3), r: 1.1, color: Flesh, second: Stone,
    dur: 0.4)
  fx.throw voice, Throw(p: e.at, count: 4, color: Stone, size: 0.24, speed: 2.6, up: 2.6,
    radius: 0.6)

proc halo(fx: var Effects; he: UnitSeen; color: Color; k: float32) =
  ## Eight dashes that turn above him, where he walks.
  var look = fx.strokeLook(color)
  look.width = 0.05 * k
  for i in 0..7:
    let turn = float32(i) * Pi / 4 + fx.now * 0.24
    let a = offset(he.p, headingDir(turn), 0.95 * smooth(k)).at(he.h + Above)
    let b = offset(he.p, headingDir(turn + 0.52), 0.95 * smooth(k)).at(he.h + Above)
    look.length = far(a, b)
    fx.stroke a, b, look, 0, {Start, Finish, Flat}

proc newtSelf*(fx: var Effects; u: UnitId) =
  ## While he walks upside down: a ring above him and his steps in it. A glint
  ## when his numbers are ready.
  let he = fx.seen.units[u]
  let color = fx.teamColor(he.team)
  let voice = fx.plainVoice(he.p, u)
  var kept = fx.newt[u]
  if kept.above == 0:
    kept.was = he.p
    kept.walked = 0
  let isUp = Hero1 in he.flags and he.look[0] < 0.72 and he.h > 1.5
  kept.above = unit(kept.above + fx.dt * (if isUp: 7'f32 else: -8'f32))
  if kept.above > 0:
    fx.halo he, color, kept.above
    kept.walked += distance(he.p, kept.was)
    kept.was = he.p
    if kept.walked > Step:
      kept.walked = kept.walked mod Step
      kept.isLeft = not kept.isLeft
      let side = perpendicular(he.face) * (if kept.isLeft: -0.22'f32 else: 0.22'f32)
      fx.burst voice, Burst(kind: Hoop, at: (he.p + side).at(he.h + Above), r: 0.75, start: 0.25,
        color: color, second: Violet, up: Up, dur: 0.3, points: 5)
  if he.look[1] > 1.5 and kept.hits <= 1.5 and he.where == Ground:
    fx.burst voice, Burst(kind: Glint, at: he.p.at(he.h + 3.1 * he.size), r: 0.7,
      color: Golden, second: Rust, dur: 0.2)
  kept.hits = he.look[1]
  fx.newt[u] = kept

proc newtCast*(fx: var Effects; e: Event) =
  ## He has pressed a key.
  let by = UnitId(e.unit)
  if e.slot == R and fx.heroAt(by):
    let he = fx.seen.units[by]
    let voice = fx.voice(he.p, 2.5, 0.3, by)
    fx.burst voice, Burst(kind: Hoop, at: he.p.at(he.h + 0.12), r: 0.5, start: 5, color: Violet,
      second: fx.ownerColor(by), up: Up, dur: max(0.2'f32, e.amount), points: 6)
  elif e.slot == Q and Repeated in e.marks:
    fx.charge by, Charge(dur: 0.5, color: Golden, second: Flesh, r: 0.6)

# R

func isOpenFloor(p: Point; r: float32): bool =
  ## Nothing stands there that the hole would undermine.
  result = hasRoom(p, r)
  for c in Cores:
    if within(c, p, 3.4 + r): result = false
  for side in Lighthouses:
    for l in side:
      if within(l, p, 2 + r): result = false
  for i in 0..high(TheArena.vents):
    if within(TheArena.vents[i].p, p, 1.3 + r): result = false
  for i in 0..high(TheArena.grass):
    if within(TheArena.grass[i].p, p, TheArena.grass[i].r + 0.6 * r): result = false

func quakeAt(p: Point; r, seed: float32): Quake =
  ## Three slabs in the middle, seven around. One that finds no room in four
  ## tries is left out.
  result = Quake(p: p, r: r, seed: seed)
  for i in 0..9:
    let k = float32(i)
    let isInner = i < 3
    var tries = 0
    while tries < 4 and not result.slabs[i].isThere:
      let more = lot(seed, i, 3 + tries)
      let turn = ((k + 0.4 * (lot(seed, i, 1) - 0.5) + 0.3 * float32(tries)) /
        (if isInner: 3'f32 else: 7'f32) + lot(seed, 0, 2)) * Pi * 2
      let far = r * (if isInner: 0.3 + 0.05 * more else: 0.72 + 0.09 * more)
      let size = if isInner: 1.15 + 0.3 * lot(seed, i, 8) else: 1.35 + 0.5 * lot(seed, i, 8)
      let at = offset(p, headingDir(turn), far)
      if isOpenFloor(at, size * 0.9):
        result.slabs[i] = Slab(p: at, size: size, turn: lot(seed, i, 9) * Pi * 2, isThere: true)
      inc tries

func lifted(t, late: float32): float32 =
  ## How far up a slab is, `t` seconds after it broke loose.
  if t <= late or t >= Slams: result = 0
  elif t < LiftsAt:
    let left = 1 - (t - late) / (LiftsAt - late)
    result = 1 - left * left
  else:
    let down = (t - LiftsAt) / Drops
    result = 1 - down * down

func weightOn(fx: Effects; s: Slab): float32 =
  ## 1 when somebody stands on it and holds it down.
  result = 0
  for u in 0..<FirstProp:
    let unit = fx.seen.units[u]
    if unit.isSeen and unit.alive:
      let far = distance(unit.p, s.p)
      if unit.kind == HeroUnit and unit.where == Ground:
        result = max(result, smooth((0.7 * s.size + 0.5 - far) / 0.4) * (1 - unit(unit.h / 0.3)))
      elif unit.kind == CrabUnit: result = max(result, smooth((s.size + 1.8 - far) / 0.4))

proc hole(fx: var Effects; s: Slab; closed: float32; isCovered: bool) =
  ## Where the slab was. Covered, only the crack around it shows.
  fx.print NewtHole, [vec(s.p.x, s.p.z, s.size, s.turn),
    vec(0.46 * s.size, 0.07 * closed, if isCovered: 1'f32 else: 0'f32, 0)]

proc lift(fx: var Effects; q: Quake; t: float32) =
  ## The slabs and small stones `t` seconds after they break loose.
  for i in 0..9:
    if not q.slabs[i].isThere: continue
    let s = q.slabs[i]
    let k = float32(i)
    let late = lot(q.seed, i, 10)
    if t > Slams + 0.2:
      let closed = smooth((t - Slams - 0.2 - 0.2 * late) / 0.35)
      if closed < 1: fx.hole s, closed, true
    elif t + Early - 0.5 * late >= 0:
      let up = lifted(t, 0.12 * lot(q.seed, i, 2)) * (1 - fx.weightOn(s))
      fx.hole s, 0, up <= 0
      if up > 0:
        let more = lot(q.seed, i, 3)
        let shakes = 1 - smooth(t / 0.2)
        let tilt = (0.32 + 0.4 * lot(q.seed, i, 4)) * up
        let turn = lot(q.seed, i, 5) * Pi * 2 + 0.5 * t
        let high = 0.02 + 0.05 * shakes * abs(sin(fx.now * (21 + 8 * lot(q.seed, i, 6)) + k)) +
          (if i < 3: 0.55 + 0.45 * more else: 0.95 + 1.15 * more) * up
        fx.show Thing(model: NewtSlab, place: stood(
          s.p.at(high - Rim * Thick * s.size - 0.015),
          tilt * sin(turn) + 0.02 * shakes * sin(fx.now * 31 + k),
          s.turn + (lot(q.seed, i, 7) - 0.5) * 1.1 * up, tilt * cos(turn), s.size, Thick))
  for i in 0..15:
    let s = q.slabs[i mod 10]
    let k = float32(i)
    let up = lifted(t, 0.2 * lot(q.seed, i, 11))
    if s.isThere and up > 0:
      let far = (0.25 + 0.5 * lot(q.seed, i, 13)) * s.size * (1 + 0.8 * up)
      let turn = lot(q.seed, i, 12) * Pi * 2
      let tumble = t * (1.2 + lot(q.seed, i, 14)) + k
      let big = lot(q.seed, i, 16)
      fx.show Thing(model: NewtSlab, place: stood(offset(s.p, headingDir(turn), far).at(
        (1.4 + 2 * lot(q.seed, i, 15)) * up - 0.12), tumble, turn, 0.7 * tumble,
        0.17 + 0.2 * big * big))

proc slamDown(fx: var Effects; q: Quake; by: UnitId) =
  ## All that floated falls back.
  let voice = fx.voice(q.p, 2, 0.4, by)
  fx.run voice, Runner(p: q.p, start: q.r * 0.55, r: q.r, dur: 0.4, width: 0.2,
    color: fx.dangerColor(fx.teamOf(by), by))
  fx.shake 0.28, q.p
  for i in 0..9:
    let s = q.slabs[i]
    if s.isThere and fx.weightOn(s) <= 0.5:
      fx.throw voice, Throw(p: s.p, count: 2, color: Stone, size: 0.24, speed: 2, up: 3,
        radius: 0.9 * s.size)
      if i mod 2 == 0:
        let dir = direction(q.p, s.p)
        fx.burst voice, Burst(kind: Puff, at: offset(s.p, dir, 0.75 * s.size).at(0.2),
          r: 0.55 * s.size, color: Dusty, second: Lilac, dir: dir.at, go: 0.7, dur: 0.42)

proc quake(fx: var Effects; q: Quake; by: UnitId; t: float32) =
  ## The floor `t` seconds after it breaks loose.
  fx.lift q, t
  if fx.isAt(t, 0):
    let voice = fx.plainVoice(q.p, by)
    fx.run voice, Runner(p: q.p, start: 0.4, r: q.r, dur: 0.4, width: 0.18,
      color: fx.dangerColor(fx.teamOf(by), by))
    fx.light voice, q.p.at(1), 6, Violet, dur = 0.3
    fx.shake 0.12, q.p
  if fx.isAt(t, Slams): fx.slamDown q, by

proc newtLetGo*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## The floor cracks, floats up and slams down again.
  let t = -zone.wait
  var mark = zone
  mark.wait = max(zone.wait, 0)
  fx.warn mark, max(gone, smooth((t - Slams) / 0.2))
  let seed = seedOf(zone.handle) * 50
  if gone == 0: fx.quake quakeAt(zone.p, zone.r, seed), UnitId(zone.by), t
  elif fx.hasJustEnded(gone) and t >= -Early:
    # Its first frame without the zone. Let go early, it falls from where it is.
    var since = t
    if t < 0: since = Slams - 0.001
    elif t < LiftsAt: since = LiftsAt + Drops * sqrt(1 - lifted(t, 0))
    fx.start Moment(kind: NewtLetGo, by: UnitId(zone.by), p: zone.p, r: zone.r,
      seed: seed, amount: since), Settled - since

proc newtLetGo*(fx: var Effects; m: Moment; age: float32) =
  fx.quake quakeAt(m.p, m.r, m.seed), m.by, m.amount + age

proc newtSlam*(fx: var Effects; e: Event) =
  ## Someone hits the floor.
  let voice = fx.voice(e.at, 1.7, 0.34, UnitId(e.unit), UnitId(e.other))
  fx.burst voice, Burst(kind: Crack, at: e.at.at(0.12), r: 1.7, color: White,
    second: fx.ownerColor(UnitId(e.unit)), up: Up, points: 7, dur: 0.34)
  fx.stain voice, Spot(kind: Crack, p: e.at, r: max(1.2'f32, e.r * 1.2), color: Bruise,
    dur: 1)
  fx.throw voice, Throw(p: e.at, count: 5, color: Stone, size: 0.3, speed: 2.8, up: 3.4,
    radius: 0.5)
  fx.shake (if fx.isMine(UnitId(e.other)): 0.16'f32 else: 0.06'f32), e.at
