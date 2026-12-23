## What hits, heals and falls show on whom they meet, and the signs above heroes.
##
## Blows on the same unit that follow each other closely share one burst.

import std/math
import kit/types
import ../core/points
import ../game/[defs, state]
import brushes

const
  Frost = Color(0xD8F4FFFF'u32)
  Mint = Color(0x6DFF9EFF)
  Yellow = Color(0xFFD84AFF'u32)
  Amber = Color(0xE08A2AFF'u32)
  Violet = Color(0x9D86FFFF'u32)
  Plum = Color(0x5A3CC4FF)
  Lavender = Color(0xB9A5DDFF'u32)
  Straw = Color(0xF0DCB4FF'u32)

  FallFor: float32 = 1.5
  Seen: float32 = 28          ## metres from the middle of the picture

# Blows

proc hitPlace(fx: Effects; at: Vec3; size: float32; dir: Point; k: float32): Vec3 =
  ## On the side of the figure that the blow came from, as the eye sees it.
  let a = -(dir.x * fx.eye.right.x + dir.z * fx.eye.right.z)
  let b = -(dir.x * fx.eye.up.x + dir.z * fx.eye.up.z)
  let long = max(1e-6'f32, sqrt(a * a + b * b))
  result = at + fx.eye.right * (a / long * size * 0.95 * k) +
    fx.eye.up * (b / long * size * 1.2 * k)

proc hitThing(fx: var Effects; e: Event; unit: UnitSeen; much: float32) =
  ## A blow on a building, the crab or something that heroes have put down.
  let by = UnitId(e.unit)
  let isBuilding = unit.kind in {LighthouseUnit, CoreUnit}
  let isMine = fx.isMine(by)
  let r = case unit.kind
    of CoreUnit: 2.6'f32
    of LighthouseUnit: 1.6'f32
    else: unit.r
  let at = offset(e.at, e.dir, -r).at(if isBuilding: 1.7'f32 else: unit.h + 0.7)
  let color = fx.ownerColor(by)
  let voice = fx.voice(e.at, 0.8, 0.2, by)
  if not isMine:
    fx.burst voice, Burst(kind: Glint, at: at, r: 0.5, color: color, dur: 0.14, pull: 1.4)
  else:
    fx.burst voice, Burst(kind: Pop, at: at, color: color, dur: 0.17, points: 8, pull: 1.4,
      r: if isBuilding: 0.7 + 0.4 * much elif e.hurt == Ability: 0.8'f32 else: 0.55'f32)
    if isBuilding:
      fx.throw voice, Throw(p: ground(at), count: 4, color: Earth, size: 0.22, speed: 3, up: 3)

proc hitHero(fx: var Effects; e: Event; unit: UnitSeen; much: float32) =
  let by = UnitId(e.unit)
  let to = UnitId(e.other)
  let color = fx.ownerColor(by)
  let size = if unit.isSeen: unit.size else: 1'f32
  let middle = e.at.at(unit.h + 1.15 * size)
  let voice = fx.voice(e.at, 1.4, 0.25, by, to)
  let isStill = e.dir.length < 0.01
  let away = e.dir.at(if isStill: 1'f32 else: 0.35'f32)
  if Shielded in e.marks:
    let at = fx.hitPlace(middle, size, e.dir, 0.7)
    fx.burst voice, Burst(kind: Crack, at: at, r: 1.3 + 0.4 * much, color: Frost,
      core: White, dur: 0.3, points: 6, pull: 0)
    fx.spray voice, Spray(kind: Shard, at: at, count: 6, color: Frost,
      second: Color(0x9FC4FFFF'u32), speed: 6, up: 2.5, size: 0.17, dir: away, spread: 1.1,
      life: 0.5)
    return
  let isBanked = Banked in e.marks
  let isStrong = isBanked or e.hurt in {Ability, Item}
  let r = if isStrong: 1.25 + 0.75 * much else: 0.7 + 0.35 * much
  let at = fx.hitPlace(middle, size, e.dir,
    if isStill: 0'f32 elif isStrong: 0.55'f32 else: 1'f32)
  fx.burst voice, Burst(kind: Pop, at: at, r: r, color: color, dir: e.dir.at,
    points: if isStrong: 11'f32 else: 8'f32, dur: if isStrong: 0.26'f32 else: 0.16'f32,
    stretch: if isStill: 1'f32 else: 1.12'f32, pull: 0)
  if isBanked:
    fx.burst voice, Burst(kind: Hoop, at: at, r: r * 1.6, start: 0.5, color: color,
      dur: 0.3, pull: 0)
  if isStrong:
    fx.spray voice, Spray(kind: Spark, at: at, count: 6 + int(6 * much), color: Cream,
      second: color, speed: 12, dir: away, spread: 0.65, life: 0.32, size: 0.11)
    if not fx.isMine(to):
      fx.light voice, middle, 3.5 + 3 * much, color, 0.9, 0.22
  if fx.isMine(to) and much > 0.3: fx.shake 0.1 + 0.3 * much

proc unitHit(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let to = UnitId(e.other)
  if not within(e.at, fx.focus, Seen): return
  # Whom the player has hit in the dark stays unknown.
  let unit = if to != Nobody: fx.seen.units[to] else: UnitSeen()
  let isMine = fx.isMine(by) or fx.isMine(to)
  if to != Nobody:
    if fx.now < fx.hits.fellUntil[to]: return
    let isWeak = e.hurt == Basic or Dot in e.marks
    if fx.now < fx.hits.hurtUntil[to] and isWeak: return
    fx.hits.hurtUntil[to] = fx.now + (if Dot in e.marks or not isMine: 0.3'f32
      else: 0.09'f32)
  let much = if unit.maxHp > 0: unit(e.amount / unit.maxHp / 0.22) else: 0.4'f32
  if Dot in e.marks:
    if isMine:
      fx.spray fx.voice(e.at, 0.4, 0.2, by, to), Spray(kind: Soft, at: e.at.at(unit.h + 1.4),
        count: 1, size: 0.13, speed: 1.5, up: 2.5, radius: 0.9, color: fx.ownerColor(by))
  elif to != Nobody and unit.kind != HeroUnit and unit.prop notin
      {MiraSelf, ItemCardboard}: fx.hitThing e, unit, much
  else: fx.hitHero e, unit, much

proc hitBlocked(fx: var Effects; to: UnitId) =
  if to != Nobody and fx.seen.units[to].isSeen and fx.now >= fx.hits.guardUntil[to]:
    fx.hits.guardUntil[to] = fx.now + 0.1
    let unit = fx.seen.units[to]
    fx.burst fx.voice(unit.p, 1.7, 0.28, to, to), Burst(kind: Hoop, r: 1.7,
      at: unit.p.at(unit.h + 1.15), start: 0.6, color: Cream, second: Lavender, points: 5,
      dur: 0.28, pull: 1.4)

proc healed(fx: var Effects; e: Event) =
  ## Small stars rise; more for much.
  let to = UnitId(e.other)
  if to == Nobody or to >= MaxHeroes or not within(e.at, fx.focus, Seen) or
      not fx.heroAt(to) or fx.now < fx.hits.mendUntil[to]: return
  fx.hits.mendUntil[to] = fx.now + 0.3
  fx.spray fx.voice(e.at, 0.8, 0.4, UnitId(e.unit), to), Spray(kind: Star,
    at: e.at.at(fx.seen.units[to].h + 0.3), count: min(9, 3 + int(e.amount / 20)), color: Mint,
    second: Color(0xD8FFE4FF'u32), size: 0.17, speed: 0.6, up: 4.4, radius: 0.85, life: 0.7)

# Falls

proc heroKilled(fx: var Effects; e: Event) =
  ## Knocked out into the sky, with a stroke behind them.
  let killer = UnitId(e.unit)
  let fallen = UnitId(e.other)
  if fallen == Nobody: return
  fx.hits.fellUntil[fallen] = fx.now + 0.3
  let unit = fx.seen.units[fallen]
  var dir = if unit.isSeen: unit.face else: Forward
  if killer != Nobody and fx.seen.units[killer].isSeen and
      distance(fx.seen.units[killer].p, e.at) > 0.5:
    dir = direction(fx.seen.units[killer].p, e.at)
  let color = fx.teamColor(if killer != Nobody: fx.seen.units[killer].team else: 1 - unit.team)
  let own = Color(Heroes[unit.hero].color shl 8 or 0xFF)
  let voice = if fx.isMine(killer) or fx.isMine(fallen): fixedVoice(1)
    else: fixedVoice(max(0.6'f32, fx.loudness(e.at)))
  let p = e.at
  let h = unit.h
  fx.burst voice, Burst(kind: Pop, at: p.at(h + 1.1), r: 2.1, color: color, points: 13,
    dur: 0.26, pull: -0.6)
  fx.burst voice, Burst(kind: Hoop, at: p.at(h + 1), r: 3, start: 0.4, color: color,
    points: 9, dur: 0.34, delay: 0.04, pull: -0.6)
  fx.burst voice, Burst(kind: Puff, at: p.at(h + 0.5), r: 1.2, color: Cream,
    second: fx.inkFor(own).light, dur: 0.5, delay: 0.1, pull: -0.6)
  fx.spray voice, Spray(kind: Star, at: p.at(h + 1), count: 14, color: own,
    second: color, size: 0.24, speed: 9, up: 5, dir: dir.at(1.1), spread: 0.7, life: 0.7)
  fx.light voice, p.at, 7, color, 1, 0.3
  fx.start Moment(kind: HitFall, by: fallen, p: p, dir: dir, h: h, voice: voice,
    ribbons: [fx.ribbon(voice, 0.84, 0.34, color, Cream), 0'i32, 0'i32]), FallFor

proc hitFall*(fx: var Effects; m: Moment; age: float32) =
  fx.push m.ribbons[0], offset(m.p, m.dir, 13 * age).at(m.h + 1.1 + 14 * age + 21 * age * age)

proc dawnBroke(fx: var Effects) =
  ## Everybody is lifted back up.
  let voice = fixedVoice(1)
  for u in 0..<MaxHeroes:
    if fx.heroAt(u):
      let p = fx.seen.units[u].p
      fx.puffs voice, p, 2.2, 5, 0.85, 0.5, Straw
      fx.run voice, Runner(p: p, start: 0.5, r: 2.9, dur: 0.34, color: Cream, width: 0.1)
      fx.spikes voice, p, 0.95, 4, 6.5, 0.13

proc hitsHear*(fx: var Effects; e: Event) =
  ## After each tick, for every event that isn't an effect, a shot or the moon's.
  let by = UnitId(e.unit)
  case e.kind
  of UnitHit: fx.unitHit e
  of HitBlocked: fx.hitBlocked UnitId(e.other)
  of Healed: fx.healed e
  of HeroKilled: fx.heroKilled e
  of DawnBroke: fx.dawnBroke
  of WaveCleared:
    if fx.isMine(by):
      fx.burst fixedVoice(1), Burst(kind: Hoop, at: e.at.at(0.2), r: 1.5, start: 0.6,
        color: White, points: 9, dur: 0.24, up: vec3(0, 1, 0))
  else: discard

# Signs above heroes

func ails(u: UnitSeen; isFriend: bool): set[Ail] =
  result = {}
  if Stun in u.flags: result.incl Dazed
  if Root in u.flags: result.incl Stuck
  if Slow in u.flags: result.incl Dragged
  if Burning in u.flags: result.incl Blazing
  if Fast in u.flags: result.incl Hasty
  if Mend in u.flags: result.incl Mending
  if Shielded in u.flags or u.shield > 1: result.incl Shelled
  if Reflect in u.flags: result.incl Mirror
  if Marked in u.flags: result.incl Chased
  if isFriend and Invisible in u.flags and Revealed notin u.flags: result.incl Sneaking
  if Untouchable in u.flags: result.incl Safe

proc drawFeet(fx: var Effects; u: UnitId; unit: UnitSeen; signs: SignsKept; r: float32;
    color: Color) =
  ## A ring in the team's colour, the player's own with an arrow; in the air a
  ## shadow and a stem that show how high.
  let isMine = fx.isMine(u)
  let isFriend = fx.isFriend(unit.team)
  let ring = smooth(signs.ring)
  let up = smooth(signs.up)
  let light = fx.inkFor(color).light
  let hides = max(smooth(signs.shown[Sneaking]), 0.8 * smooth(signs.shown[Safe]))
  let rank = if isMine: Me else: Ours
  if r > 0.05:
    fx.edge circle(unit.p, r, headingDir(fx.now * 0.5)), Line(ink: light, on: 1 - 0.42 * hides,
      width: (if isMine: 0.085'f32 elif isFriend: 0.04'f32 else: 0.055'f32) * ring,
      least: (if isMine: 3.8'f32 elif isFriend: 2'f32 else: 2.6'f32) * ring,
      dash: if hides > 0: 0.62'f32 else: 0'f32, rank: rank)
    if isMine:
      fx.fill Area(shape: Cone, p: offset(unit.p, unit.face, r + 0.38), dir: -unit.face,
        r: 0.34, w: 0.58), Hatch(ink: light, wash: light, tint: ring, rank: Me)
  if up > 0.02:
    fx.fill circle(unit.p, 0.52 * unit.size * up * (1 - min(0.5'f32, unit.h * 0.03))),
      Hatch(ink: Umber, wash: Umber, tint: 0.5, rank: Calm)
    if unit.h > 0.5:
      fx.sign Sign(kind: Stem, at: unit.p.at(unit.h / 2), ink: color, size: unit.h / 2,
        pull: 0.02)

proc around(unit: UnitSeen; turn, r, high: float32): Vec3 =
  offset(unit.p, headingDir(turn), r * unit.size).at(unit.h + high * unit.size)

proc drawAils(fx: var Effects; unit: UnitSeen; signs: SignsKept; r, seed: float32) =
  let c = unit.size
  let now = fx.now
  let dazed = smooth(signs.shown[Dazed])
  if dazed > 0:
    for i in 0..4:
      let turn = now * 3.1 + float32(i) / 5 * 2 * Pi
      fx.sign Sign(kind: Star, at: unit.around(turn, 0.62 * (0.5 + 0.5 * dazed),
        2.3 + 0.07 * sin(turn * 2 + 1)), ink: Yellow, shade: Amber, size: 0.26 * c * dazed,
        turn: 0.4 * sin(now * 5 + float32(i) * 2))
  let stuck = signs.shown[Stuck]
  if stuck > 0:
    for i in 0..5:
      let n = float32(i)
      let turn = seed * 40 + n / 6 * 2 * Pi
      let size = (0.4 + 0.12 * sin(n * 5.1)) * c
      let isRight = headingDir(turn).dot(ground(fx.eye.right)) > 0
      let grown = unit(smooth(stuck) * 1.6 - n * 0.1)
      if grown > 0:
        fx.sign Sign(kind: Root, at: unit.around(turn, 0.83, 0.82 * size / c),
          ink: Color(0x93B83CFF'u32), shade: Color(0x35573AFF), size: size, k: grown, pull: 0.5,
          wide: (if isRight: -1'f32 else: 1'f32) * (1 + 0.05 * sin(now * 7 + n * 2)))
  let dragged = smooth(signs.shown[Dragged])
  if dragged > 0:
    fx.fill circle(unit.p, (r + 0.13) * dragged), Hatch(ink: fx.inkFor(Violet).light,
      wash: fx.inkFor(Plum).light, tint: 0.42, lines: 0.3, angle: 1.2,
      slide: 64 * fraction(now * 0.12 / 64))
    for i in 0..3:
      const Beside: array[4, float32] = [-1.1, 0.9, -0.55, 1.25]
      let falls = fraction(now * 0.62 + float32(i) * 0.25 + seed)
      fx.sign Sign(kind: Drop, at: unit.around(0, 0, 1.55 - 1.4 * falls * falls),
        ink: Violet, shade: Plum, size: 0.2 * c * dragged * unit(falls * 7) *
        unit((1 - falls) * 9), dx: Beside[i] * 0.55 * c, wide: 1 - 0.25 * falls * falls, pull: 1.1)
  let blazing = smooth(signs.shown[Blazing])
  if blazing > 0:
    for i in 0..5:
      let n = float32(i)
      let side = (n - 2.5) * 0.42
      fx.sign Sign(kind: Flame, at: unit.around(0, 0, 0.62 - 0.5 * cos(side * 1.3)),
        ink: Color(0xFFB42EFF'u32), shade: Color(0xF0642AFF'u32),
        size: (0.2 + 0.18 * abs(side)) * (1 + 0.12 * sin(now * (7 + n) + n * 2.4)) * c * blazing,
        dx: side * 0.65 * c, k: now * (1.3 + n * 0.07) + n * 0.31,
        wide: if i mod 2 == 1: 0.95'f32 else: -0.95'f32, pull: 1)

proc drawBoons(fx: var Effects; isMine: bool; unit: UnitSeen; signs: SignsKept;
    r, seed: float32) =
  let c = unit.size
  let now = fx.now
  let hasty = smooth(signs.shown[Hasty])
  if hasty > 0:
    for side in [-1'f32, 1]:
      fx.sign Sign(kind: Wing, at: unit.around(0, 0, 0.45), ink: White,
        shade: Lavender, size: 0.4 * c * hasty, dx: side * 0.71 * c, dy: 0.06, wide: side,
        turn: side * (0.1 + 0.34 * sin(now * 17 + side)), pull: 1)
  let mending = smooth(signs.shown[Mending])
  if mending > 0:
    for i in 0..<(if isMine: 5 else: 3):
      let n = float32(i)
      let rise = fraction(now * 0.34 + n * 0.38 + seed)
      fx.sign Sign(kind: Plus, at: unit.around(0, 0, 0.25 + 2.1 * rise), ink: Mint,
        shade: Color(0x2E9A5CFF), size: 0.16 * c * mending * sin(Pi * rise), pull: 1.1,
        dx: sin(seed * 40 + n * 2.5 + now * 0.5) * 0.67 * c)
  let shelled = smooth(signs.shown[Shelled])
  if shelled > 0:
    let shell = (1.15 + 0.5 * (1 - shelled)) * c
    fx.edge circle(unit.p, max(shell, r + 0.16), headingDir(now * 0.16)), Line(
      ink: fx.inkFor(Frost).light, width: 0.07 * shelled, least: 2.4 * shelled,
      dash: shell * 2, on: 0.7)
  let mirror = smooth(signs.shown[Mirror])
  if mirror > 0:
    for i in 0..4:
      let turn = now * 1.7 + float32(i) / 5 * 2 * Pi
      fx.sign Sign(kind: Shard, at: unit.around(turn, 1.05, 1.1 + 0.08 * sin(turn * 2)),
        ink: White, shade: Lavender, size: 0.38 * c * mirror,
        wide: 0.55 + 0.45 * abs(cos(turn * 1.5)))
  let chased = smooth(signs.shown[Chased])
  if chased > 0:
    let isFriend = fx.isFriend(unit.team)
    let much = chased * (if isMine or not isFriend: 1'f32 else: 0.4'f32)
    let far = r + 0.38 + (0.6 * (1 - chased) + 0.05 * sin(now * 5)) * c
    fx.edge circle(unit.p, far, headingDir(now * 0.8)), Line(dash: far * 1.57, on: 0.3,
      ink: fx.inkFor(if isFriend: Foe else: White).light, width: 0.085 * much,
      least: 3 * much, rank: Danger)

proc drawSigns*(fx: var Effects) =
  ## Once a frame. Of foes nobody has made out there are only eyes.
  for i in 0..<fx.seen.eyes.len:
    let eyes = fx.seen.eyes.items[i]
    let blink = fraction(fx.now * 0.31 + 0.137 * float32(i))
    fx.sign Sign(kind: Eyes, at: eyes.p.at(eyes.h + 1.75), ink: Foe, size: 0.56,
      least: 11, k: if blink < 0.05: abs(blink * 40 - 1) else: 1'f32, pull: 1.2)
  # An enemy's cardboard copy has them like a hero, else it would give itself away.
  for u in 0..<MaxUnits:
    let unit = fx.seen.units[u]
    if not (unit.kind == HeroUnit and unit.isSeen and unit.alive and unit.where == Ground):
      fx.hits.signs[u] = SignsKept()
    else:
      let isMine = fx.isMine(u)
      var on = ails(unit, fx.isFriend(unit.team))
      # In the grass too, until a foe sees them.
      if isMine and fx.seen.isHiding: on.incl Sneaking
      for ail in Ail:
        fx.hits.signs[u].shown[ail] = unit(fx.hits.signs[u].shown[ail] +
          fx.dt * (if ail in on: 6'f32 else: -5'f32))
      let isUp = unit.h > 0.3
      fx.hits.signs[u].up = unit(fx.hits.signs[u].up + fx.dt * (if isUp: 6'f32 else: -5'f32))
      let isOut = unit.h >= -0.4 and Under notin unit.flags
      fx.hits.signs[u].ring = unit(fx.hits.signs[u].ring +
        fx.dt * (if isOut: 6'f32 else: -5'f32))
      let signs = fx.hits.signs[u]
      let color = if isMine: White else: fx.teamColor(unit.team)
      let seed = fraction(float32(u) * 0.618)
      let r = max(0.95'f32, unit.r * 0.9) * smooth(signs.ring) *
        (1 - 0.3 * smooth(signs.up) * min(1'f32, unit.h / 5))
      fx.drawFeet u, unit, signs, r, color
      if Under notin unit.flags:
        fx.drawAils unit, signs, r, seed
        fx.drawBoons isMine, unit, signs, r, seed
