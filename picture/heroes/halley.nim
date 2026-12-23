## What Halley's abilities look like: comets, and what they leave behind.

import std/math
import kit/types
import ../../core/points
import ../../game/[defs, state]
import ../brushes

const
  Comet = Color(0xFFD23FFF'u32)
  Ember = Color(0xE8772AFF'u32)
  Blaze = Color(0xFFF0A8FF'u32)
  Ice = Color(0xCFEAFFFF'u32)
  Frost = Color(0x7FB4F0FF)
  Mist = Color(0xE9FBFFFF'u32)
  Up = Vec3(x: 0, y: 1, z: 0)
  WakeHigh: array[3, float32] = [0.35, 0.8, 0.5]
  RideHigh: array[3, float32] = [0.35, 1.9, 0.35]
  RideStars: float32 = 7      ## a second
  DashFor: float32 = 0.6      ## at most, like the next one
  MountFor: float32 = 0.42

# Her shots

proc halleyBolt*(fx: var Effects; shot: ShotSeen; gone: float32) =
  discard fx.fly(shot, gone, ShotLook(hasHead: true, head: HeadKind.Bolt, color: Comet,
    second: Ember, core: White, size: 0.46, width: 0.22, tail: 1.6, flame: Blaze, life: 0.2,
    reach: 2.4))

proc halleyComet*(fx: var Effects; shot: ShotSeen; gone: float32) =
  let k = sqrt(shot.strength)
  discard fx.fly(shot, gone, ShotLook(hasHead: true, head: HeadKind.Comet, color: Comet,
    second: Ember, core: Blaze, size: 0.86 * k, width: 0.66 * k, tail: 4.4 * k, flame: Comet,
    life: 0.4, reach: 4.2 * k, shed: Shed(kind: Star, every: 1.6 / k, color: Comet,
    size: 0.16 * k)))

proc halleyBend*(fx: var Effects; e: Event) =
  ## The comet turns.
  let by = UnitId(e.unit)
  let color = fx.ownerColor(by)
  let voice = fx.voice(e.at, 2, 0.24, by)
  let at = e.at.at(1.1)
  fx.burst voice, Burst(kind: Swoosh, at: at, r: 2, color: color, second: Comet, dir: e.dir.at,
    points: 1.7, up: vec3(-e.dir.x * 0.3, 1, -e.dir.z * 0.3), dur: 0.24, pull: 0.6)
  fx.burst voice, Burst(kind: Pop, at: at, r: 1.2, color: Comet, second: Ember, dur: 0.2,
    points: 10, pull: 1)
  fx.spray voice, Spray(kind: Star, at: at, count: 6, color: Comet, second: color, speed: 8,
    up: 2, size: 0.2)
  fx.light voice, e.at.at(1), 5, Comet

proc halleyTrail*(fx: var Effects; track: TrackSeen; gone: float32) =
  ## The comet's tail, on which her friends ride. Only what is near the player is
  ## drawn strongly.
  if track.head - track.tail < 0.3: return
  let isFriend = fx.isFriend(track.team)
  let along = clamp(relative(track.p, track.dir, fx.ears).along, track.tail, track.head)
  let near = unit(1.35 - distance(offset(track.p, track.dir, along), fx.ears) / 11)
  if near == 0: return
  var look = fx.strokeLook(fx.teamColor(track.team))
  look.kind = Slip
  look.width = track.half
  look.length = 10000
  look.seed = floor(seedOf(track.handle) * 89)
  look.more = if isFriend: 1 else: 0.6
  look.much = (if isFriend: 0.36'f32 else: 0.26'f32) * near * (1 - gone) *
    min(1'f32, track.age / 0.25)
  look.core = if isFriend: look.light else: look.shade
  if isFriend:
    look.deep = look.shade
    look.shade = look.light
    look.light = Mist
  else: look.shade = look.light
  fx.stroke offset(track.p, track.dir, track.tail).at(0.07),
    offset(track.p, track.dir, track.head).at(0.07), look, track.tail, {Flat}

# Getting on and off

proc behind(u: UnitSeen; side, back, high: float32): Vec3 =
  (u.p + perpendicular(u.face) * side - u.face * back).at(u.h + high)

proc rush(fx: var Effects; e: Event; voice: Voice; dur: float32) =
  ## Three streaks behind her until she lands.
  let by = UnitId(e.unit)
  fx.stop HalleyDash, by
  fx.start Moment(kind: HalleyDash, by: by, dir: e.dir, ribbons: [
    fx.ribbon(voice, 0.13, 0.26, Ice, Cream),
    fx.ribbon(voice, 0.34, 0.26, fx.ownerColor(by), Cream),
    fx.ribbon(voice, 0.13, 0.26, Ice, Cream)]), dur

proc halleyDash*(fx: var Effects; m: Moment; age: float32) =
  if not fx.heroAt(m.by) or (age > 0.1 and fx.seen.units[m.by].h < 0.05):
    fx.stop HalleyDash, m.by
  else:
    var she = fx.seen.units[m.by]
    she.face = m.dir
    for i in 0..2:
      fx.push m.ribbons[i], she.behind(float32(i - 1) * 0.6, 0.3, WakeHigh[i])

proc halleyDash*(fx: var Effects; e: Event) =
  let voice = fx.voice(e.at, 1.1, 0.4, UnitId(e.unit))
  fx.burst voice, Burst(kind: Puff, at: e.at.at(0.4), r: 1.1, color: Cream, second: Frost,
    dur: 0.4, dir: vec3(-e.dir.x, 0.2, -e.dir.z), go: 0.7)
  fx.spray voice, Spray(kind: Star, at: e.at.at(0.6), count: 6, color: Ice, second: Cream,
    speed: 6, up: 2, size: 0.18)
  fx.rush e, voice, DashFor

proc halleyMount*(fx: var Effects; e: Event) =
  ## Onto the moon.
  let voice = fx.voice(e.at, 1.3, 0.4, UnitId(e.unit))
  fx.burst voice, Burst(kind: Hoop, at: e.at.at(0.15), r: 1.3, color: Ice, second: Frost,
    up: Up, dur: 0.26)
  fx.burst voice, Burst(kind: Puff, at: e.at.at(0.4), r: 1.1, color: Cream, second: Frost,
    dur: 0.4)
  fx.spray voice, Spray(kind: Star, at: e.at.at(0.5), count: 6, color: Ice, second: Cream,
    speed: 3, up: 8)
  fx.rush e, voice, MountFor

proc hopOn(fx: var Effects; u: UnitId) =
  ## Onto a comet.
  let she = fx.seen.units[u]
  let color = fx.teamColor(she.team)
  let voice = fx.voice(she.p, 1.3, 0.26, u)
  let at = she.p.at(she.h + 0.3)
  fx.halley[u].ribbons = [fx.ribbon(voice, 0.1, 0.2, color), fx.ribbon(voice, 0.1, 0.2, Cream),
    fx.ribbon(voice, 0.1, 0.2, color)]
  fx.burst voice, Burst(kind: Hoop, at: at, r: 1.3, color: Ice, second: Frost, up: Up,
    dur: 0.26)
  fx.spray voice, Spray(kind: Star, at: at, count: 6, color: Ice, second: Cream, speed: 6,
    up: 4, size: 0.18)

proc halleySelf*(fx: var Effects; u: UnitId) =
  ## Streaks and stars while she rides a comet.
  let she = fx.seen.units[u]
  let rides = she.look[0] == 1
  if rides and not fx.halley[u].rides: fx.hopOn u
  elif fx.halley[u].rides and not rides:
    fx.burst fx.plainVoice(she.p, u), Burst(kind: Glint, at: she.p.at(she.h + 0.3), r: 1,
      color: Ice)
  fx.halley[u].rides = rides
  if rides:
    for i in 0..2:
      let id = fx.halley[u].ribbons[i]
      fx.push id, she.behind(float32(i - 1) * 0.55, 0.5, RideHigh[i])
    fx.halley[u].due += fx.dt * RideStars
    if fx.halley[u].due > 1:
      fx.halley[u].due -= 1
      fx.spray fx.plainVoice(she.p, u), Spray(kind: Star, at: she.p.at(she.h + 0.1), count: 1,
        color: Ice, second: Cream, size: 0.14, speed: 4, up: 1, radius: 0.5, life: 0.45)

# R

proc halleyShower*(fx: var Effects; e: Event) =
  let by = UnitId(e.unit)
  let color = fx.ownerColor(by)
  let voice = fx.voice(e.at, 3, 0.34, by)
  let high: float32 = if fx.heroAt(by): 1.6 + fx.seen.units[by].h else: 1.6
  fx.burst voice, Burst(kind: Pop, at: e.at.at(high), r: 2.1, color: Comet, second: Ember,
    points: 13, dur: 0.26, pull: -1.6)
  fx.burst voice, Burst(kind: Hoop, at: e.at.at(0.2), r: 3, start: 0.2, color: color, up: Up,
    points: 9, dur: 0.34)
  fx.spray voice, Spray(kind: Star, at: e.at.at(high), count: 18, color: Comet, second: color,
    speed: 9, up: 5, size: 0.26, life: 0.7)
  fx.light voice, e.at.at(1), 7, Comet, dur = 0.3
  if within(e.at, fx.focus, 9): fx.shake 0.12, e.at
  if by != Nobody:
    let near = fx.plainVoice(e.at, by)
    fx.stop HalleyShower, by
    fx.start Moment(kind: HalleyShower, by: by, ribbons: [
      fx.ribbon(near, 0.07, 0.12, Ice), fx.ribbon(near, 0.07, 0.12, Ice),
      fx.ribbon(near, 0.07, 0.12, Ice)]), e.amount

proc halleyShower*(fx: var Effects; m: Moment; age: float32) =
  ## Three bolts that circle her while the shower lasts.
  if fx.heroAt(m.by):
    let she = fx.seen.units[m.by]
    let start = 1 - unit(age / 0.5)
    let gone = max(0'f32, 1 - (m.dur - age) / 0.35)
    let r = (1.75 - 0.9 * start * start * start) * (1 + 1.6 * gone * gone)
    for i in 0..2:
      let turn = fx.now * 3.6 + float32(i) * Pi * 2 / 3
      let high = 1.35 + 0.55 * sin(turn + 0.6) + 0.12 * sin(fx.now * 9 + float32(i) * 2)
      let at = offset(she.p, headingDir(turn), r).at(she.h + high)
      fx.push m.ribbons[i], at
      fx.hold Held(kind: HeadKind.Bolt, at: at, color: Ice, second: Frost, core: White,
        r: 0.24 * unit(age / 0.5) * (1 - gone * gone), heat: 0.5, seed: float32(i), pull: 0.2,
        side: fx.teamColor(she.team))

# Before they start

proc halleyCast*(fx: var Effects; e: Event) =
  ## She has pressed a key.
  let by = UnitId(e.unit)
  if e.slot == Q and Repeated in e.marks:
    let voice = fx.voice(e.at, 1.7, 0.3, by)
    fx.burst voice, Burst(kind: Hoop, at: e.at.at(0.12), r: 0.5, start: 3.4, color: Ice,
      second: Frost, up: Up, dur: 0.3, points: 6)
  elif e.slot == Q:
    fx.charge by, Charge(dur: e.amount, color: Comet, second: Blaze, r: 0.7)
  elif e.slot == R:
    fx.charge by, Charge(dur: e.amount, color: Comet, second: Blaze, r: 1.2, high: 3.1)
