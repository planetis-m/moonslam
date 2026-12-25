## The end of a match, for those who have won: the core that flies off lands in
## the clouds, then rockets and paper. The camera's part is in `follow`.

import std/math
import kit/types
import ../core/points
import ../game/[arena, defs]
import brushes, buildings

type
  Rocket = object
    ## How far out it bursts, how high and how far to the side; how big, and
    ## the seconds since the one before.
    away, high, side, size, wait: float32

const
  Pale = Color(0xFFF6DCFF'u32)
  Amber = Color(0xFFC23AFF'u32)
  RiseFor: float32 = 0.55
  TrailFor: float32 = 0.25
  FirstAt: float32 = FlightFor - 0.45 ## seconds after the last window broke
  PaperAt: float32 = 1.45
  PaperFor: float32 = 30
  RocketsFor: float32 = 40
  FirstHere = 7               ## the rockets from here on burst over the field
  Everybody = Voice(loud: 8, size: 1, room: 1)
  Rockets = [Rocket(away: 104, high: 23, side: 22, size: 7),
    Rocket(away: 100, high: 21, side: -16, size: 6, wait: 0.2),
    Rocket(away: 108, high: 27, side: 3, size: 9, wait: 0.24),
    Rocket(away: 100, high: 20, side: 38, size: 6, wait: 0.2),
    Rocket(away: 104, high: 25, side: -34, size: 8, wait: 0.22),
    Rocket(away: 106, high: 21, side: 12, size: 6.5, wait: 0.22),
    Rocket(away: 104, high: 26, side: 30, size: 8, wait: 0.3),
    Rocket(away: 46, high: 9, side: -20, size: 9, wait: 0.35),
    Rocket(away: -20, high: 10, side: -24, size: 10, wait: 0.35),
    Rocket(away: 14, high: 9, side: -25, size: 8, wait: 0.45),
    Rocket(away: -50, high: 10, side: -8, size: 10, wait: 0.4),
    Rocket(away: 51, high: 10, side: 10, size: 9, wait: 0.5),
    Rocket(away: -34, high: 9, side: -23, size: 8, wait: 0.5),
    Rocket(away: 30, high: 10, side: -24, size: 10, wait: 0.45),
    Rocket(away: -52, high: 9, side: 14, size: 8, wait: 0.6)]

proc splash(fx: var Effects; p: Vec3) =
  ## The core falls into the clouds.
  let isDay = fx.night < 0.5
  let light = if isDay: Color(0xFFE9C6FF'u32) else: Color(0x8F7DD0FF'u32)
  let shade = if isDay: Color(0xD9A9C4FF'u32) else: Color(0x4A3A9CFF'u32)
  for i in 0..5:
    let n = float32(i)
    let side: float32 = if i mod 2 == 1: 2 else: -2
    burst fx, Everybody, Burst(kind: Puff, at: vec3(p.x, n * 4 - 13, p.z + side),
      r: 11 - n * 0.9, color: light, second: shade, dur: 1.5 - n * 0.06, delay: n * 0.05,
      dir: vec3(0, 1, 0), go: 10 + n * 4)
  for side in [-1'f32, 1]:
    burst fx, Everybody, Burst(kind: Puff, at: vec3(p.x, -12, p.z + 9 * side), r: 9,
      color: light, second: shade, dur: 1.3, delay: 0.1, dir: vec3(0, 1, 0.7 * side), go: 14)
  spray fx, Everybody, Spray(kind: Smoke, at: vec3(p.x, -10, p.z), count: 26, color: light,
    second: shade, size: 2.4, speed: 13, up: 34, life: 1.7, radius: 5)

proc launch(fx: var Effects; winner: int8) =
  let i = fx.finale.shot
  let rocket = Rockets[i]
  let way: float32 = if winner == 0: 1 else: -1
  let side: float32 = if fx.seen.team == 1: -1 else: 1
  start fx, Moment(kind: CoreRocket, team: winner, nth: int32(i),
    p: point(way * rocket.away, rocket.side * side), dir: point(way, 0), h: rocket.high,
    r: rocket.size), RiseFor + TrailFor
  inc fx.finale.shot
  if fx.finale.shot == len(Rockets): fx.finale.shot = FirstHere

proc bloom(fx: var Effects; at: Vec3; size: float32; color: Color; hasHoop: bool) =
  burst fx, Everybody, Burst(kind: Pop, at: at, r: size * 0.6, color: color, core: White,
    points: 13, dur: 0.24)
  spray fx, Everybody, Spray(kind: Spark, at: at, count: 34, color: Pale, second: color,
    size: 0.3, speed: size * 3.4, life: 0.95)
  spray fx, Everybody, Spray(kind: Star, at: at, count: 14, color: Amber, second: Pale,
    size: 0.75, speed: size * 2.1, life: 1.15)
  if hasHoop:
    burst fx, Everybody, Burst(kind: Hoop, at: at, r: size * 0.8, start: 0.3,
      color: color, core: Pale, points: 9, dur: 0.5)
  light fx, Everybody, at, size * 2.5, color, 1, 0.3

proc coreRocket*(fx: var Effects; m: Moment; age: float32) =
  func along(m: Moment; age: float32): Vec3 {.nimcall.} =
    let t = unit(age / RiseFor)
    let foot = max(0'f32, m.h - 15)
    result = offset(m.p, m.dir, 1 - t).at(foot + (m.h - foot) * t * (2 - t))
  let tip = m.along(age)
  let tail = m.along(age - TrailFor)
  let long = far(tail, tip)
  if long > 0.1:
    var look = fx.strokeLook(Amber)
    look.width = 0.28
    look.core = Pale
    look.length = long
    stroke fx, tail, tip, look
  if fx.isAt(age, RiseFor):
    let color = if m.nth mod 3 == 1: Amber else: fx.teamColor(m.team)
    bloom fx, tip, m.r, color, hasHoop = m.nth mod 3 != 1

proc paper(fx: var Effects; winner: int8) =
  fx.finale.paper += fx.dt * 90
  while fx.finale.paper >= 1:
    fx.finale.paper -= 1
    var color = Pale
    if fx.finale.leaf == 0: color = fx.teamColor(winner)
    elif fx.finale.leaf == 1: color = Amber
    fx.finale.leaf = (fx.finale.leaf + 1) mod 3
    spray fx, Everybody, Spray(kind: Leaf, at: vec3(0, 22, 0), radius: 54, count: 1, color: color,
      size: 0.34, speed: 1.5, up: -1, life: 6)

proc celebrate*(fx: var Effects) =
  ## Once a frame.
  let winner = fx.seen.winner
  if not fx.seen.isOver or winner == NoTeam or fx.seen.windows[1 - winner] > 0:
    fx.finale = FinaleKept(next: FirstAt)
  else:
    let before = fx.finale.age
    fx.finale.age += fx.dt
    let age = fx.finale.age
    if fx.isFriend(winner):
      let core = flyingCore(1'i8 - winner, age)
      if age < FlightFor:
        # Lights the flying core from the front.
        glow fx, core + upright(fx.eye.at - core) * 7 + vec3(0, 3, 0), 13, Pale, 0.9
      elif before < FlightFor: splash fx, core
      if age > fx.finale.next and age < RocketsFor:
        launch fx, winner
        let wait = Rockets[fx.finale.shot].wait
        fx.finale.next = age + (if age > 12: wait * 3 else: wait)
      if age > PaperAt and age < PaperFor: paper fx, winner
