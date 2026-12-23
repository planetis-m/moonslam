## What Nox's abilities look like: night with claws. Nothing here may tell an
## enemy where a hidden Nox is. `seen` leaves out what is near her then, so look
## her up with `heroAt` only.

import std/math
from kit/ddcore import cross, `*`, `-`, `+`
import kit/types
import ../../core/points
import ../../game/[defs, state]
import ../brushes

const
  Violet = Color(0x4A38B4FF)
  Dusk = Color(0x25186EFF)
  Moonlight = Color(0xFFF3B8FF'u32)
  Slab = Color(0xEADFCEFF'u32)
  SlabShade = Color(0xB9A5DDFF'u32)
  Up = Vec3(x: 0, y: 1, z: 0)
  SwipeFor: float32 = 0.2
  SecondPaw: float32 = 0.03   ## how much later it strikes
  HuntFor: float32 = 7        ## as in her rules
  SpreadFor: float32 = 1      ## seconds until night covers all
  ClearsAt: float32 = 0.8     ## when its middle opens again
  NightFor: float32 = 1.8
  CloseFor: float32 = 0.9
  LookFor: float32 = 0.8      ## how long the eyes in the sky are open

type
  Mark {.pure.} = enum
    ## In the shaders' order. The first three lie on the ground.
    Night, Maw, Slit, Claws, Gaze

  Drawn = object
    p: Point
    h, room, pull: float32
    color: Color
    how: Vec4
    x, y: Vec3                ## empty: facing the eye

func girthOf(hero: HeroKind): float32 =
  ## Half the width of a figure's belly.
  case hero
  of Halley, Laika, Newt: result = 0.34
  of Thump: result = 0.96
  of Moss: result = 1.02
  of Digby: result = 0.69
  of Khep: result = 0.46
  of Nox: result = 0.44
  of Mira: result = 0.18

proc draw(fx: var Effects; mark: Mark; m: Drawn) =
  if m.room > 0.01:
    let ink = fx.inkFor(m.color)
    let rows = [vec(m.p.x, m.h, m.p.z, m.room), vec(m.x.x, m.x.y, m.x.z, float32(ord(mark))),
      vec(m.y.x, m.y.y, m.y.z, 0), m.how,
      vec(packed(ink.light), packed(ink.shade), packed(ink.deep), m.pull)]
    fx.print (if mark <= Slit: NoxFloor else: NoxAir), rows

proc maw(fx: var Effects; p: Point; room, r, shut, torn, teeth: float32; color: Color) =
  ## Feathers that close from all around, `shut` from 0 to 1.
  fx.draw Maw, Drawn(p: p, room: room, color: color, how: vec(r, shut, torn, teeth),
    x: vec3(1, 0, 0), y: vec3(0, 0, 1))

proc slit(fx: var Effects; p, dir: Point; r, open: float32; color: Color) =
  ## A cut in the ground through which the night shows.
  fx.draw Slit, Drawn(p: p, room: r * 1.05, color: color, how: vec(r, open, 0, 0),
    x: perpendicular(dir).at, y: dir.at)

# Attacks

proc noxClaw*(fx: var Effects; e: Event) =
  ## Right and left by turns, and both out of the shade.
  let by = UnitId(e.unit)
  let isAmbush = e.count == 1
  let voice = fx.voice(e.at, e.r, SwipeFor, by)
  for paw in 0..1:
    if isAmbush or paw == int(e.amount) mod 2:
      fx.start Moment(kind: NoxClaw, team: fx.teamOf(by), nth: int32(paw), p: e.at,
        dir: e.dir, r: e.r, amount: if isAmbush: 1.45'f32 else: 1'f32,
        seed: if isAmbush and paw == 1: SecondPaw else: 0'f32), SwipeFor + SecondPaw
  if isAmbush:
    fx.spray voice, Spray(kind: Shard, at: offset(e.at, e.dir, 1.5).at(1.1), count: 9,
      color: Cream, second: fx.ownerColor(by), speed: 9, up: 2, size: 0.2, dir: e.dir.at,
      spread: 1)

proc noxClaw*(fx: var Effects; m: Moment; age: float32) =
  ## Three claws cut through the air.
  let k = (age - m.seed) / SwipeFor
  if k >= 0 and k < 1:
    let way: float32 = if m.nth == 0: 1 else: -1
    let tilt = -0.26 * way
    fx.draw Claws, Drawn(p: m.p, h: 1.05, room: m.r + 0.2, color: fx.teamColor(m.team),
      x: (perpendicular(m.dir) * cos(tilt)).at(sin(tilt)), y: m.dir.at, pull: 0.6,
      how: vec(m.r, 0.12 + 0.88 * k, way, m.amount))

proc noxCrescent*(fx: var Effects; shot: ShotSeen; gone: float32) =
  let head = fx.fly(shot, gone, ShotLook(color: Moonlight, second: Violet, tail: 3.4, life: 0.4))
  fx.spin head, Spun(model: Model.NoxCrescent, extent: 0.6766, star: 0.36, core: Dusk,
    spin: vec3(0, 2.2, 0))

proc noxCast*(fx: var Effects; e: Event) =
  if e.slot in {Q, R} and Repeated notin e.marks and e.amount > 0:
    fx.start Moment(kind: NoxWindUp, by: UnitId(e.unit), amount: e.amount,
      nth: int32(ord(e.slot))), e.amount

proc noxWindUp*(fx: var Effects; m: Moment; age: float32) =
  ## The blade grows in her paw, or feathers close around her.
  let act = if m.nth == int32(ord(Q)): CastQ else: CastR
  if fx.heroAt(m.by) and (age <= 0.05 or fx.seen.units[m.by].act == act):
    let color = fx.ownerColor(m.by)
    let k = age / m.amount
    if act == CastQ:
      fx.show Thing(model: Model.NoxCrescent, team: color,
        place: placed(fx.handOf(m.by), fx.seen.units[m.by].face,
          0.3 + 0.7 * arrived(k * 1.4)).turned(0, 2.6 * (1 - k) * (1 - k), 0))
    else: fx.maw fx.seen.units[m.by].p, 3.6, 3.4, arrived(k * 1.05), 0, 13, color

# The leap

proc noxPounce*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## Where she comes down.
  let loud = fx.warn(zone, gone)
  # What threatens nobody isn't shown in full: it would tell where she is.
  if gone == 0 and (fx.isFriend(zone.team) or loud > 0.5):
    let color = fx.teamColor(zone.team)
    let k = fillOf(zone)
    fx.slit zone.p, zone.dir, zone.r, arrived(k * 6) * (1 - smooth(k)), color
    let shut = 1 - zone.wait / 0.12
    if shut > 0: fx.maw zone.p, zone.r + 0.1, zone.r, shut, 0, 9, color

proc noxLand*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let color = fx.ownerColor(by)
  let hits = e.amount > 0
  let voice = fx.voice(e.at, e.r, 0.4, by)
  fx.start Moment(kind: NoxLand, team: fx.teamOf(by), p: e.at, r: e.r),
    if hits: 0.32'f32 else: 0.2'f32
  for side in [perpendicular(e.dir), -perpendicular(e.dir)]:
    fx.burst voice, Burst(kind: Puff, at: e.at.at(0.25), r: 1, color: Slab, second: SlabShade,
      dir: side.at(0.1), go: 1.4, dur: 0.4)
  if hits:
    fx.spray voice, Spray(kind: Shard, at: e.at.at(0.5), count: 12, color: Violet,
      second: color, speed: 9, up: 5, size: 0.26, life: 0.45)
    fx.light voice, e.at.at(1), 4, color
    fx.shake 0.1, e.at

proc noxLand*(fx: var Effects; m: Moment; age: float32) =
  fx.maw m.p, m.r * 1.35, m.r, 1, age / m.dur, 9, fx.teamColor(m.team)

proc noxMark*(fx: var Effects; e: Event) =
  ## An eye opens on whom she marks, or splits when the mark is used up.
  let by = UnitId(e.unit)
  let to = UnitId(e.other)
  let opens = e.amount > 0
  let voice = fx.voice(e.at, 1.5, 0.4, by, to)
  fx.start Moment(kind: NoxMark, team: fx.teamOf(by), to: to,
    nth: if opens: 1'i32 else: 0'i32, voice: voice, p: e.at),
    if opens: 0.42'f32 else: 0.26'f32
  if not opens:
    fx.spray voice, Spray(kind: Shard, at: e.at.at(1.2), count: 6, color: fx.ownerColor(by),
      second: Cream, speed: 8, up: 3, size: 0.18)

proc noxMark*(fx: var Effects; m: Moment; age: float32) =
  let k = age / m.dur
  var p = m.p
  var h: float32 = 0
  var wide: float32 = 0.4
  if fx.heroAt(m.to):
    p = fx.seen.units[m.to].p
    h = fx.seen.units[m.to].h
    wide = girthOf(fx.seen.units[m.to].hero)
  let size = (1.5 + wide) * m.voice.size
  let how =
    if m.nth == 1: vec(size, arrived(k * 4) * (1 - smooth((k - 0.62) / 0.38)), 0, 0)
    else: vec(size, 1 - 0.3 * k, 0.15 + 0.85 * arrived(k), 0)
  fx.draw Gaze, Drawn(p: p, h: h + 0.7 + 0.35 * size, room: size * 1.3, pull: -0.7,
    color: fx.teamColor(m.team), how: how)

# The eclipse

func frontOf(t: float32): float32 =
  ## How far night has spread after `t` seconds.
  let last = unit((t - 0.8) / 0.2)
  result = 3 + 118 * (exp(4.2 * unit(t)) - 1) / 65.7 + 280 * last * last * last

proc noxEclipse*(fx: var Effects; e: Event) =
  ## Takes the place of an earlier one. `seed` is when the eyes open: once night
  ## has covered the middle of the picture.
  for u in Nobody..<MaxHeroes: fx.stop NoxEclipse, u
  var opens: float32 = 0
  while opens < 1 and frontOf(opens) < distance(e.at, fx.focus) + 12: opens += 0.02
  let by = UnitId(e.unit)
  fx.start Moment(kind: NoxEclipse, by: by, team: fx.teamOf(by), p: e.at,
    amount: e.amount, seed: opens), e.amount + CloseFor
  fx.shake 0.22, e.at

proc sky(fx: Effects; p: Point): Vec3 =
  ## Where `p` is on the sky that shows through the ground, as the shader
  ## measures it, and how far that is from the eye.
  func along(a, b: Vec3): float32 {.nimcall.} = a.x * b.x + a.y * b.y + a.z * b.z
  let look = fx.eye.back * -1
  let right = upright(vec3(-look.z, 0, look.x))
  let up = cross(right, look)
  let far = max(44 - along(fx.eye.at, look), 24'f32)
  let d = p.at - fx.eye.at
  let q = fx.eye.at + d * (far / along(d, look))
  result = vec3(along(q, right), along(q, up), far)

proc spreads(fx: var Effects; m: Moment; age: float32) =
  ## Night runs out from her, and a pair of eyes looks down through it.
  let front = frontOf(age / SpreadFor)
  if age < SpreadFor: fx.frame.sweep = Sweep(isOn: true, p: m.p, r: front)
  let k = (age - m.seed) / LookFor
  var eyes = Vec3()
  var lids = Vec3()
  if k > 0 and k < 1:
    let at = fx.sky(fx.focus)
    eyes = vec3(at.x, at.y + at.z * 0.02, arrived(k * 5) * (1 - smooth((k - 0.8) / 0.2)))
    lids = vec3(1 - smooth((k - 0.24) / 0.2), -0.2, at.z * 0.108)
  let hole = if age > ClearsAt: frontOf((age - ClearsAt) / SpreadFor) else: 0'f32
  fx.draw Night, Drawn(p: m.p, room: front * 1.32 + 1, color: fx.teamColor(m.team), x: eyes,
    y: lids, how: vec(front, hole, 1, 0))

proc noxEclipse*(fx: var Effects; m: Moment; age: float32) =
  if age <= NightFor: fx.spreads m, age
  elif age >= m.amount and not fx.seen.isEclipsed:
    # It draws back to her, or to where it came from if she isn't in sight.
    let p = if fx.heroAt(m.by): fx.seen.units[m.by].p else: m.p
    let k = 1 - (age - m.amount) / CloseFor
    let front = frontOf(k) * smooth(k * 5)
    fx.frame.sweep = Sweep(isOn: true, p: p, r: front)
    fx.draw Night, Drawn(p: p, room: front * 1.32 + 1, color: fx.teamColor(m.team),
      how: vec(front, 0, 0, 1))

# She herself

proc paws(fx: var Effects; u: UnitId; her: UnitSeen; color: Color) =
  ## Strokes behind both paws in the leap. One paw is known, the other mirrored.
  if her.act == CastSpace and her.h > 0.05:
    let voice = fx.plainVoice(her.p, u)
    let paw = fx.handOf(u)
    let aside = perpendicular(her.face)
    let off = (ground(paw) - her.p).dot(aside)
    for i in 0..1:
      if fx.nox[u].ribbons[i] == 0:
        fx.nox[u].ribbons[i] = fx.ribbon(voice, 0.26, 0.2, color, Cream)
      let id = fx.nox[u].ribbons[i]
      fx.push id, if i == 0: paw else: paw - (aside * (2 * off)).at
  else: fx.nox[u].ribbons = [0'i32, 0'i32]

proc fades(fx: var Effects; u: UnitId; her: UnitSeen; color: Color) =
  ## Her step into the shade and out of it.
  let hides = her.look[0]
  if not fx.nox[u].isKnown:
    # An enemy who appears ready for an ambush has just left the dark.
    fx.nox[u].isKnown = true
    fx.nox[u].wasHidden = if fx.isFoe(her.team): her.look[1] > 0.5 else: hides > 0.9
  if fx.nox[u].wasHidden and hides < 0.9:
    let voice = fx.voice(her.p, 1.5, 0.3, u)
    fx.burst voice, Burst(kind: Splat, at: her.p.at(0.12), r: 1.5, color: Violet, second: Dusk,
      up: Up, dur: 0.3)
    fx.spray voice, Spray(kind: Shard, at: her.p.at(0.3), count: 7, color: Violet,
      second: color, speed: 5, up: 6, size: 0.22)
    fx.nox[u].wasHidden = false
  elif not fx.nox[u].wasHidden and hides >= 0.9:
    let voice = fx.voice(her.p, 1.8, 0.3, u)
    fx.burst voice, Burst(kind: Hoop, at: her.p.at(0.1), r: 0.6, start: 3, color: Violet,
      second: Dusk, up: Up, points: 8, dur: 0.3)
    fx.nox[u].wasHidden = true

proc noxSelf*(fx: var Effects; u: UnitId) =
  let her = fx.seen.units[u]
  let color = fx.teamColor(her.team)
  let hunts = her.look[2]
  let flash = her.look[3]
  fx.paws u, her, color
  fx.fades u, her, color
  if flash > 0.01:
    # Her leap has come back.
    fx.slit her.p, her.face, 1.9, arrived((1 - flash) * 4) * smooth(flash * 1.6), color
  # How long she hunts. Enemies see less of it the more she fades.
  let clear = if fx.isFriend(her.team): 1'f32 else: 1 - her.look[0]
  if hunts > 0 and clear > 0.02:
    let ring = Area(shape: Circle, p: her.p, dir: her.face, r: 1.5 * her.size)
    fx.edge ring, Line(ink: color, width: 0.07 * min(1'f32, hunts) * clear, dash: 1.2,
      on: 0.75 * min(1'f32, hunts / HuntFor), k: 0.9 * clear)
