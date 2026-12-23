## What Moss's abilities look like: a garden that sprouts, flowers and dries.

import std/math
import kit/types
import ../../core/points
import ../../game/[arena, defs, state]
import ../brushes

const
  Green = Color(0xA9DC4AFF'u32)
  GreenShade = Color(0x2F8A66FF)
  Petal = Color(0xFFF3CFFF'u32)
  Amber = Color(0xF8BB30FF'u32)
  Bark = Color(0xA56C42FF'u32)
  Soil = Color(0x9A6A48FF'u32)
  Horn = Color(0xD9A45CFF'u32)
  Healing = Color(0x6DFF9EFF)
  Dry = Color(0xD2A24EFF'u32)
  FoeGlow = Color(0xFFB0A0FF'u32)
  Up = Vec3(x: 0, y: 1, z: 0)
  PieceLong: float32 = 1.9    ## of the hedge's model
  PieceHigh: float32 = 1.28
  Pace: float32 = 48          ## metres a second at which a hedge sprouts
  FallFor: float32 = 0.52
  WiltFor: float32 = 0.5      ## as in the rules
  FreeFor: float32 = 0.32     ## while runners let go

  StandHedgeFor*: float32 = 2.5 ## see `standHedge`

type
  Hedge = object
    ## A stretch of hedge from `a` along `way`.
    a, way: Point
    long, lot: float32
    team: int8
    age, left: float32
    gone: float32 = -1        ## seconds since its end, if not below 0

func popped(x: float32): float32 =
  ## Grows to 1 and a little over it on the way.
  let t = unit(x) - 1
  result = 1 + t * t * (2.7 * t + 1.7)

proc leaves(fx: var Effects; voice: Voice; at: Vec3; count: int; speed, up, radius: float32;
    dir = Vec3(); spread: float32 = 0.5; color = Green; second = GreenShade) =
  fx.spray voice, Spray(kind: Leaf, at: at, count: count, color: color, second: second,
    speed: speed, up: up, size: 0.3, life: 0.8, radius: radius, dir: dir, spread: spread)

# The hedge

func pieces(h: Hedge): int = max(1, int(floor(h.long / PieceLong + 0.5)))

func placeOf(h: Hedge; i: int): Point =
  offset(h.a, h.way, (float32(i) + 0.5) * h.long / float32(h.pieces))

func startOf(h: Hedge; i: int): float32 =
  ## When a piece comes up.
  0.01 + max(0'f32, distance(h.a, h.placeOf(i)) - 0.8) / Pace

func isTorn(h: Hedge): bool = h.left > 0.4

func dryAt(h: Hedge; k: float32): float32 = unit((0.44 - h.left + 0.12 * (0.5 - k)) / 0.36)

func flatAt(h: Hedge; lot: float32): float32 =
  ## A torn hedge falls at once, a dry one piece by piece.
  if h.gone < 0: result = 0
  elif h.isTorn: result = smooth(h.gone / 0.16)
  else: result = smooth((h.gone - 0.1 * lot) / 0.42)

func roomAt(fx: Effects; h: Hedge; p: Point): (float32, float32) =
  ## How far it makes way for a friend, and where.
  result = (0'f32, 0'f32)
  for u in 0..<MaxHeroes:
    if fx.heroAt(u) and fx.seen.units[u].team == h.team and fx.seen.units[u].h < 1.4:
      let at = relative(p, h.way, fx.seen.units[u].p)
      let k = smooth((1.95 - abs(at.side)) / 0.9) * smooth(3 - abs(at.along))
      if k > result[0]: result = (k, at.along)

func shiverAt(fx: Effects; h: Hedge; p: Point): float32 =
  ## A shot or the moon rustles it.
  result = 0
  for i in 0..<fx.seen.shots.len:
    if fx.seen.shots.items[i].team != h.team:
      result = max(result, smooth(2.2 - distance(fx.seen.shots.items[i].p, p)))
  let ball = fx.seen.units[MoonPlace].p
  if fx.seen.moon.phase == Play and fx.seen.units[MoonPlace].h < 1 and
      fx.seen.units[MoonPlace].v.length > 2:
    result = max(result, smooth(MoonRadius + 2.2 - distance(ball, p)))

proc draw(fx: var Effects; h: Hedge) =
  let color = fx.teamColor(h.team)
  let isFoe = fx.isFoe(h.team)
  let count = h.pieces
  let wide = h.long / (float32(count) * PieceLong)
  for i in 0..<count:
    let lot = lot(h.lot, i, 1)
    let old = h.age - h.startOf(i)
    let flat = h.flatAt(lot)
    if old > 0 and flat < 1:
      # Friends see over it.
      let low = if isFoe: 0'f32 else: smooth((old - 0.9) / 0.6)
      let side: float32 = if lot < 0.5: 1 else: -1
      let p = h.placeOf(i)
      let (room, where) = fx.roomAt(h, p)
      var thing = Thing(model: Model.MossHedge, team: color, count: 2,
        place: placed(p.at, point(-h.way.z, h.way.x) * side).scaled(wide,
          PieceHigh * (1 - 0.45 * low), 1 - 0.18 * low))
      thing.numbers[0] = vec(old, h.dryAt((float32(i) + 0.5) / float32(count)), flat, room)
      thing.numbers[1] = vec(lot * 0.999, 0, where * side / wide,
        max(fx.shiverAt(h, p), 0.5 * unit(1 - old / 0.3)))
      fx.show thing
  if h.long > 3:
    let along = 0.3 + 0.4 * h.lot
    let old = h.age - along * h.long / Pace - 0.12
    let flat = h.flatAt(lot(h.lot, int(along * float32(count)), 1))
    if old > 0 and flat < 1:
      var oak = Thing(model: MossOak, team: color, count: 1,
        place: placed(offset(h.a, h.way, along * h.long).at, headingDir(h.lot * 40),
          0.98 + 0.2 * h.lot))
      oak.numbers[0] = vec(old, h.dryAt(along), flat, h.lot)
      fx.show oak

proc sprout(fx: var Effects; h: Hedge; i: int) =
  ## Earth and leaves fly where a piece comes up, and sometimes a bird.
  let p = h.placeOf(i)
  let voice = fx.voice(p, 0.8, 0.5)
  let lot = lot(h.lot, i, 1)
  fx.throw voice, Throw(p: p, count: 2, color: Soil, size: 0.24, up: 4, radius: 0.7)
  fx.leaves voice, p.at(0.8), 5, 3.4, 5, 0.6
  if lot < 0.42:
    fx.start Moment(kind: MossBird, p: p, dir: h.way, seed: fraction(lot * 13.7),
      amount: 0.06 + 0.3 * lot), 2.6

proc shed(fx: var Effects; h: Hedge) =
  ## Its leaves, as it falls.
  for i in 0..<h.pieces:
    let p = h.placeOf(i)
    let voice = fx.voice(p, 0.8, 0.5)
    if h.isTorn: fx.leaves voice, p.at(0.8), 7, 6, 6, 0.7
    else: fx.leaves voice, p.at(0.8), 4, 2.2, 3.4, 0.7, color = Dry, second = Bark
    if lot(h.lot, i, 1) < 0.55:
      fx.stain voice, Spot(kind: Petals, p: p, r: 1.2, color: if h.isTorn: Green else: Dry,
        dur: 1)

proc mossHedge*(fx: var Effects; wall: WallSeen; gone: float32) =
  let h = Hedge(a: wall.a, way: direction(wall.a, wall.b), long: distance(wall.a, wall.b),
    team: wall.team, lot: seedOf(wall.handle), age: wall.age, left: wall.left)
  if gone == 0:
    for i in 0..<h.pieces:
      if fx.isAt(h.age, h.startOf(i)): fx.sprout h, i
    fx.draw h
  elif fx.hasJustEnded(gone):
    fx.start Moment(kind: MossHedge, team: h.team, p: h.a, dir: h.way, r: h.long,
      h: h.age, amount: h.left, seed: h.lot), FallFor
    fx.shed h

proc mossHedge*(fx: var Effects; m: Moment; age: float32) =
  ## It falls.
  fx.draw Hedge(a: m.p, way: m.dir, long: m.r, team: m.team, lot: m.seed, age: m.h + age,
    left: m.amount, gone: age)

proc standHedge*(fx: var Effects; a, b: Point; age: float32; team: int8) =
  ## One to look at only, `age` seconds after it sprouted. It is gone after
  ## `StandHedgeFor`.
  const Falls = StandHedgeFor - FallFor
  var h = Hedge(a: a, way: direction(a, b), long: distance(a, b), team: team, lot: 0.3, age: age,
    left: Falls - age)
  if h.left < 0:
    h.gone = -h.left
    h.left = 0
  for i in 0..<h.pieces:
    if fx.isAt(age, h.startOf(i)): fx.sprout h, i
  if fx.isAt(age, Falls): fx.shed h
  if age < StandHedgeFor: fx.draw h

proc mossBird*(fx: var Effects; m: Moment; age: float32) =
  ## Flies up out of the hedge.
  let t = age - m.amount
  let lot = fraction(m.seed * 7.3)
  let life = 1.7 + 0.5 * m.seed
  if t > 0 and t < life:
    let side: float32 = if m.seed < 0.5: 1 else: -1
    let a = heading(m.dir) + side * (0.7 + 1.3 * lot + 0.5 * t)
    let p = offset(m.p, headingDir(a), 2.2 * t + 3 * t * t)
    let size = (1 + 0.3 * lot) * popped(t / 0.14) * (1 - smooth((t - life + 0.3) / 0.3))
    var bird = Thing(model: Model.MossBird, team: Friend, count: 1,
      place: placed(p.at(1.6 + 6.5 * t - 0.9 * t * t), headingDir(a + 0.25 * side),
        size).turned(-0.75 + 0.2 * t, 0, 0))
    bird.numbers[0] = vec(0.3 + 0.95 * sin(t * 36 + m.seed * 9), 0, 0, 0)
    fx.show bird

proc mossHedge*(fx: var Effects; e: Event) =
  ## It breaks through where Moss stands.
  let voice = fx.voice(e.at, 1.3, 0.5, UnitId(e.unit))
  fx.burst voice, Burst(kind: Puff, at: e.at.at(0.4), r: 1.3, color: Petal, second: Soil,
    dur: 0.5)
  fx.throw voice, Throw(p: e.at, count: 8, color: Soil, size: 0.3, speed: 4, up: 6, radius: 0.9)
  fx.light voice, e.at.at(1), 4, Green, dur = 0.4
  fx.shake 0.26, e.at

proc mossTrample*(fx: var Effects; e: Event) =
  ## The moon rolls over the hedge.
  let voice = fx.voice(e.at, MoonRadius, 0.6, UnitId(e.unit))
  for n in 0..6:
    let dir = headingDir(float32(n) * Pi * 2 / 7 + e.at.x)
    fx.leaves voice, offset(e.at, dir, MoonRadius * 0.9).at(0.5), 4, 7, 5, 0.3, dir.at, 0.7
  fx.throw voice, Throw(p: e.at, count: 6, color: Bark, size: 0.3, speed: 4,
    radius: MoonRadius)
  fx.shake 0.16, e.at

# Keys

proc mossCast*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  if e.slot == R and Repeated notin e.marks:
    let p = fx.seen.units[by].p
    fx.start Moment(kind: MossWindUp, by: by, p: p,
      dir: direction(p, e.at, fx.seen.units[by].face), amount: e.amount), e.amount + 0.8

proc mossWindUp*(fx: var Effects; m: Moment; age: float32) =
  ## Shows where the hedge will stand; brighter for whom it would push.
  let isStopped = age > 0.1 and age < m.amount and fx.seen.units[m.by].act != CastR
  if fx.heroAt(m.by) and not isStopped:
    let rooms = [edgeDistance(m.p, m.dir, 0), edgeDistance(m.p, -m.dir, 0)]
    let k = smooth(age / m.amount)
    let ends = k * k * max(rooms[0], rooms[1])
    let sprouted = max(0'f32, age - m.amount) * Pace
    let color = fx.ownerColor(m.by)
    let ink = fx.inkFor(color)
    var near: float32 = 0
    if color == Foe:
      near = smooth(2.5 - segmentDistance(fx.ears, offset(m.p, m.dir, rooms[0]),
        offset(m.p, m.dir, -rooms[1])))
    for side in 0..1:
      let way = if side == 0: m.dir else: -m.dir
      let far = min(rooms[side], ends)
      if far > sprouted + 0.05:
        let strip = Area(shape: Strip, p: offset(m.p, way, sprouted), dir: way,
          r: far - sprouted, w: 0.7)
        fx.fill strip, Hatch(ink: ink.light, wash: ink.deep, tint: 0.18 + 0.2 * near,
          lines: 0.3 + 0.4 * near)
        fx.edge strip, Line(ink: color, width: 0.04, k: 0.35 + 0.65 * near,
          rank: if near > 0.5: Danger else: Ours)

# Shots

proc mossAcorn*(fx: var Effects; shot: ShotSeen; gone: float32) =
  let head = fx.fly(shot, gone, ShotLook(color: Amber, second: Bark, size: 0.6, width: 0.2,
    tail: 1.5, flame: Petal, life: 0.2, reach: 2.2))
  fx.spin head, Spun(model: Model.MossAcorn, size: 1.15, extent: 0.4159, spin: vec3(1.6, 0, 0))

proc mossSeed*(fx: var Effects; shot: ShotSeen; gone: float32) =
  ## It rolls about its way and ripens with every bounce.
  let head = fx.fly(shot, gone, ShotLook(color: Green, second: GreenShade, size: 0.98,
    width: 0.42, tail: 3.6, flame: Green, life: 0.4, reach: 3.2,
    shed: Shed(kind: Leaf, every: 1.3, color: Green, size: 0.26, life: 0.6)))
  var seed = Spun(model: Model.MossSeed, size: 1.12, star: 1, spin: vec3(0, 0, 1.1), count: 1)
  seed.numbers[0] = vec(unit(head.bounces / 3), 0, 0, 0)
  fx.spin head, seed

proc mossMend*(fx: var Effects; e: Event) =
  ## The seed heals a friend.
  let voice = fx.voice(e.at, 1.9, 0.5, UnitId(e.unit), UnitId(e.other))
  fx.burst voice, Burst(kind: Hoop, at: e.at.at(0.6), r: 1.9, start: 0.4, color: Healing,
    second: GreenShade, up: Up, points: 9, dur: 0.34)
  fx.leaves voice, e.at.at(1.1), 10, 6, 3, 0, e.dir.at, 1, Healing, Green

proc mossBramble*(fx: var Effects; e: Event) =
  ## Runners tie a foe to the ground until they are free.
  let by = UnitId(e.unit)
  let to = UnitId(e.other)
  let voice = fx.voice(e.at, 1.2, 0.6, by, to)
  fx.stop MossBramble, by, to
  fx.start Moment(kind: MossBramble, by: by, to: to, team: fx.teamOf(by), p: e.at,
    r: 1, amount: e.amount, seed: fx.roll), e.amount + 0.5
  fx.throw voice, Throw(p: e.at, count: 5, color: Soil, size: 0.24, speed: 2.6, up: 4,
    radius: 1)
  fx.leaves voice, e.at.at(0.6), 8, 4, 4, 0.8

proc mossBramble*(fx: var Effects; m: Moment; age: float32) =
  ## `nth` is 1 once they let go, at `p` and `h` and `r` wide.
  var now = m
  if m.nth == 0:
    let isHeld = age < m.amount and fx.heroAt(m.to) and
      (age <= 0.3 or Root in fx.seen.units[m.to].flags)
    if fx.heroAt(m.to):
      now.p = fx.seen.units[m.to].p
      now.h = fx.seen.units[m.to].h
      now.r = fx.seen.units[m.to].size * (if fx.seen.units[m.to].hero == Moss: 1.25'f32
        else: 1'f32)
    if not isHeld:
      now.nth = 1
      fx.stop MossBramble, m.by, m.to
      fx.start now, FreeFor
  let gone = if m.nth == 0: 0'f32 else: age / FreeFor
  let grown = if m.nth == 0: smooth(age / 0.24) else: 1 - smooth(gone)
  let size = now.r * (1 + 0.02 * sin(fx.now * 23) * (1 - gone))
  var thing = Thing(model: Model.MossBramble, team: fx.teamColor(m.team), count: 1,
    place: placed(now.p.at(now.h), Forward, size))
  thing.numbers[0] = vec(grown, smooth(gone * 1.6), m.seed, 0)
  if now.nth == m.nth: fx.show thing

# Flowers

func helps(fx: Effects; zone: ZoneSeen): float32 =
  ## How much the player needs it. Nobody heals on their own flowers.
  result = 0
  let me = fx.seen.me
  if fx.heroAt(me) and fx.isFriend(zone.team) and zone.by != int8(me):
    let hurt = 1 - fx.seen.units[me].hp / max(1'f32, fx.seen.units[me].maxHp)
    result = smooth((9 - distance(fx.ears, zone.p)) / 1.5) * smooth((hurt - 0.05) / 0.15)

func isNearest(fx: Effects; zone: ZoneSeen): bool =
  result = true
  for i in 0..<fx.seen.zones.len:
    if fx.seen.zones.items[i].kind == zone.kind and
        fx.seen.zones.items[i].handle != zone.handle and
        fx.seen.zones.items[i].team == zone.team and
        distance(fx.seen.zones.items[i].p, fx.ears) < distance(zone.p, fx.ears):
      result = false

proc mossFlower*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## It stands higher for a friend who needs it, and glows while a foe is on it.
  let lot = seedOf(zone.handle)
  let help = fx.helps(zone)
  let bright = smooth(zone.look) * (1 - gone)
  let age = zone.delay - zone.wait
  let size = (0.5 + 0.5 * smooth(age / 0.3)) * (0.56 + 0.34 * help + 0.3 * bright) *
    (1 - smooth(gone))
  if size < 0.01: return
  var thing = Thing(model: Model.MossFlower, team: fx.teamColor(zone.team), count: 1,
    place: placed(zone.p.at, headingDir(lot * Pi * 2 + 0.05 * sin(fx.now * 0.9 + lot * 9)),
      size))
  thing.numbers[0] = vec(popped(age / 0.62) * (1 + 0.12 * bright),
    smooth(1 - zone.left / WiltFor), bright,
    0.05 * sin(fx.now * 1.7 + lot * 40) + 0.09 * bright * sin(fx.now * 19))
  fx.show thing
  if bright > 0.05:
    fx.glow zone.p.at(0.7), 3 * bright, (if fx.isFoe(zone.team): FoeGlow else: Petal), 0.9
  if help > 0.02 and gone == 0 and fx.isNearest(zone):
    fx.edge areaOf(zone), Line(ink: Healing, width: 0.06, dash: 0.7, k: help)

proc mossBloom*(fx: var Effects; e: Event) =
  ## Someone has taken a flower.
  let voice = fx.voice(e.at, 1.5, 0.9, UnitId(e.unit), UnitId(e.other))
  fx.burst voice, Burst(kind: Hoop, at: e.at.at(0.15), r: 0.5, start: 3, color: Healing,
    second: Petal, up: Up, points: 8, dur: 0.34)
  fx.stain voice, Spot(kind: Petals, p: e.at, r: 1.4, color: Petal, dur: 1)
  fx.leaves voice, e.at.at(0.4), 14, 2.6, 7.5, 0.9, color = Healing, second = Green

proc mossAlarm*(fx: var Effects; e: Event) =
  ## An enemy has stepped on one.
  let by = UnitId(e.unit)
  let color = fx.ownerColor(by)
  let voice = fx.voice(e.at, 1.5, 0.4, by)
  fx.burst voice, Burst(kind: Glint, at: e.at.at(0.8), r: 1.5, color: Petal, second: color)
  fx.spray voice, Spray(kind: Spark, at: e.at.at(0.6), count: 8, color: Petal, second: color,
    speed: 5, up: 5, size: 0.16, life: 0.4)
  fx.light voice, e.at.at(0.8), 3, color, dur = 0.3

# The spin

proc mossSpin*(fx: var Effects; e: Event) =
  let voice = fx.voice(e.at, 0.9, 0.4, UnitId(e.unit))
  for side in [perpendicular(e.dir), -perpendicular(e.dir)]:
    fx.burst voice, Burst(kind: Puff, at: e.at.at(0.3), r: 0.9, color: Sand, second: Soil,
      dir: (side - e.dir * 0.5).at(0.1), go: 1.3, dur: 0.4)
  fx.leaves voice, e.at.at(0.2), 6, 5, 2, 0

proc mossSelf*(fx: var Effects; u: UnitId) =
  ## A hoop goes round with the spinning shell.
  let moss = fx.seen.units[u]
  let step = if Hero1 in moss.flags: 12 * fx.dt else: -7 * fx.dt
  let spins = unit(fx.moss[u].spins + step)
  fx.moss[u].spins = spins
  if spins > 0:
    fx.hold Held(kind: HeadKind.Hoop, at: moss.p.at(moss.h + 0.62), r: 1.62 * (0.7 + 0.3 *
      smooth(spins)), start: 1, grown: 0.55 - 0.3 * smooth(spins), color: fx.teamColor(moss.team),
      up: Up, dir: headingDir(fx.now * 17).at, points: 6, pull: 0, seed: float32(u))

proc mossBonk*(fx: var Effects; e: Event) =
  let voice = fx.voice(e.at, 1, 0.4, UnitId(e.unit), UnitId(e.other))
  fx.spray voice, Spray(kind: Shard, at: e.at.at(0.8), count: 8, color: Horn, second: Bark,
    dir: e.dir.at, spread: 0.9, speed: 9, up: 3, size: 0.24, life: 0.4)

proc mossSave*(fx: var Effects; e: Event) =
  ## The shell sends the moon off, `amount` metres a second.
  let color = fx.ownerColor(UnitId(e.unit))
  let k = min(1.3'f32, 0.85 + e.amount / 60)
  let voice = fx.voice(e.at, 3 * k, 0.5, UnitId(e.unit))
  fx.burst voice, Burst(kind: Hoop, at: (e.at - e.dir).at(0.7), r: 3 * k, start: 0.4,
    color: color, second: Horn, up: Up, points: 6, dur: 0.34)
  fx.burst voice, Burst(kind: Pop, at: e.at.at(1.2), r: 2 * k, color: Horn, second: Bark,
    core: Petal, points: 6, dur: 0.26, dir: e.dir.at, stretch: 1.3)
  fx.spray voice, Spray(kind: Shard, at: e.at.at(1.2), count: 12, color: Horn, second: color,
    dir: e.dir.at, spread: 1.1, speed: 13, up: 3, size: 0.28, life: 0.5)
  fx.light voice, e.at.at(1), 4, color, dur = 0.3
  fx.shake 0.22, e.at
