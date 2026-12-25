## What the match itself shows: where the moon will land and roll to, its fall,
## its kicks and slams, the crab's way, landings, vents and holes.

import std/math
import kit/types
import ../core/[points, pools]
import ../game/[arena, defs, state]
import brushes

const
  Pale = Color(0xE9DCC6FF'u32)
  Lilac = Color(0xA88FB4FF'u32)
  Shine = Color(0xFFF6DCFF'u32)
  Amber = Color(0xFFC23AFF'u32)
  Rubble = Color(0xEFE3CFFF'u32)
  Steam = Color(0xA9C6E8FF'u32)
  Violet = Color(0xB58CFFFF'u32)
  Shadow = Color(0x4B429CFF)
  Deep = Color(0x0D0826FF)
  Sheen = Color(0xB9ADFFFF'u32)
  SheenWash = Color(0x7466E0FF)
  Skyward = Vec3(x: 0, y: 1, z: 0)
  FallR: float32 = 5.25       ## who stands inside is hit: as `CoreShadow`
  Tilt: float32 = 0.95        ## of the lines in the moon's shadow
  WholeFall: float32 = 9.4    ## seconds from its announcement to its landing
  Dash: float32 = 1.5
  WayPoints = 33              ## eight seconds of its way
  LineZ: float32 = 5.4        ## half the length of a haul line
  RopeEnd: float32 = 3        ## from the crab's middle
  Craters: array[5, array[3, float32]] = [[-0.6, 0.44, 0.16], [0.68, 0.3, 0.11],
    [0.5, -0.6, 0.18], [-0.44, -0.66, 0.1], [-0.8, -0.14, 0.07]]
  Digits: array[10, string] = ["100105163645413010", "042620", "05163645440040",
    "05163645443323 334241301001", "30360242", "460603334241301001",
    "453616050110304142331302", "064610", "13040516364544331302011030414233",
    "011030414536160504133344"]
    ## Pairs of x (0..4) and y (0..6), with a space between strokes.

func eased(x: float32; isOn: bool; dt, up, down: float32): float32 =
  unit(x + dt * (if isOn: up else: -down))

func upward(fx: Effects): float32 = (if fx.seen.team == 1: -1'f32 else: 1'f32)
  ## The z of the player's side of the picture.

func moonAt(fx: Effects): Point = fx.seen.units[MoonPlace].p

# Its shadow

proc drawShadow(fx: var Effects; p: Point; r, fill, left, k: float32) =
  ## With craters, dark up to `fill`. In the last seconds arrows call out of it.
  let near = smooth((1.6 - left) / 0.2)
  let call = smooth((3 - left) / 0.4) * (1 - smooth((distance(p, fx.ears) - r - 1) / 4))
  let slide = p.x * cos(Tilt) + p.z * sin(Tilt)
  let shade = fx.inkFor(Shadow).light
  let sheen = fx.inkFor(Sheen).light
  let deep = fx.inkFor(Deep).light
  fill fx, circle(p, r), Hatch(ink: sheen, wash: fx.inkFor(SheenWash).light, tint: 0.5 * k,
    lines: 0.16 * k, angle: Tilt, slide: slide, rank: Under)
  for i in 0..<len(Craters):
    let one = circle(point(p.x + Craters[i][0] * r, p.z + Craters[i][1] * r), Craters[i][2] * r)
    fill fx, one, Hatch(ink: shade, wash: shade, tint: 0.55 * k, rank: Under)
    edge fx, one, Line(ink: sheen, width: 0.05, least: 1.6, k: 0.7 * k, dark: 0, rank: Under)
  if fill > 0:
    fill fx, circle(p, r * fill), Hatch(ink: deep, wash: deep, tint: 0.72 * k, lines: 0.4 * k,
      angle: Tilt, slide: slide, rank: Under)
  edge fx, circle(p, r), Line(ink: White, width: 0.1 + 0.05 * near, least: 3 + near, k: k,
    dark: 0.7, rank: if near > 0: Danger else: Calm)
  if call > 0:
    for i in 0..1:
      chevrons fx, circle(p, r - 0.2), Chevrons(ink: White, every: 2.3, size: 0.55 * call,
        reach: 2.4, at: 1 - fraction(fx.now * 1.2 + float32(i) * 0.5), isOutward: true, k: k,
        rank: Danger)

func placeOf(c: char): float32 = float32(ord(c) - ord('0'))

proc digit(fx: var Effects; p: Point; n: int; size, k: float32) =
  ## Painted on the ground, upright for the player.
  let text = Digits[n]
  let turn = fx.upward
  let step = size / 6
  var line = default(array[17, Point])
  var count = 0
  var i = 0
  while i <= len(text):
    if i == len(text) or text[i] == ' ':
      path fx, line.toOpenArray(0, count - 1), Route(ink: White, width: size * 0.12, k: k,
        dark: 0.5, rank: Under)
      count = 0
      inc i
    else:
      # The 1 is only two wide.
      let middle: float32 = if n == 1: 1 else: 2
      line[count] = point(p.x + turn * (placeOf(text[i]) - middle) * step,
        p.z + turn * (3 - placeOf(text[i + 1])) * step * 1.2)
      inc count
      i += 2

proc drawFall(fx: var Effects) =
  ## Where the moon will land, as long as it is up or falls.
  let phase = fx.seen.moon.phase
  let isUp = phase == Up and fx.seen.units[coreOf(0)].alive and
    fx.seen.units[coreOf(1)].alive
  let falls = phase == Drop
  let isSoon = falls or (isUp and fx.seen.moon.warned)
  fx.moon.shade = eased(fx.moon.shade, isUp or falls, fx.dt, 1.6, 9)
  fx.moon.dark = eased(fx.moon.dark, isSoon, fx.dt, 1.4, 9)
  fx.moon.whose = eased(fx.moon.whose, isUp and not isSoon, fx.dt, 1.4, 1.4)
  if isUp or falls: fx.moon.at = fx.moonAt
  let k = smooth(fx.moon.shade)
  if k <= 0: return
  let p = fx.moon.at
  let dark = smooth(fx.moon.dark)
  let left = fx.seen.moon.lands
  if dark < 1:
    let shade = fx.inkFor(Shadow).light
    fill fx, circle(p, FallR), Hatch(ink: shade, wash: shade, tint: 0.2 * k * (1 - dark),
      lines: 0.13 * k * (1 - dark), coast: -FallR * 0.24, angle: Tilt,
      slide: p.x * cos(Tilt) + p.z * sin(Tilt), rank: Under)
  if dark > 0:
    drawShadow fx, p, FallR, if isSoon: unit(1 - left / WholeFall) else: 1'f32,
      if isSoon: left else: 9'f32, k * dark
  if isSoon and left > 0.2:
    let second = ceil(left - 0.02)
    digit fx, p, clamp(int(second), 1, 9), 2.6 * (1 + 0.12 * exp(-9 * (second - left))),
      0.75 * k * dark
  # An arc on the side of the team in whose half that is.
  let far = unit((abs(p.x) - 0.4) / (HaulReach - 0.4))
  let much = unit((abs(p.x) - 0.4) / 0.8) * k * smooth(fx.moon.whose)
  if much > 0.01:
    let side: int8 = if p.x > 0: 1 else: 0
    edge fx, circle(p, FallR, point(if side == 1: 1'f32 else: -1'f32, 0)),
      Line(ink: fx.inkFor(fx.teamColor(side)).light, width: (0.1 + 0.16 * far) * much, least: 0,
        dash: -1, on: 0.17 + 0.2 * far, k: 0.85, dark: 0.45, rank: Calm)

# The crab's way

func near(fx: Effects; p: Point): float32 =
  ## These marks fade far from a player who stands on the ground.
  if fx.listens: 1 - smooth((distance(p, fx.ears) - 11) / 14) else: 1'f32

proc drawHaul(fx: var Effects) =
  ## Lines where the crab lets go, and its road there.
  let crab = fx.seen.units[CrabPlace]
  let isOut = fx.seen.moon.phase == Up and not fx.seen.moon.warned
  fx.moon.lines = eased(fx.moon.lines, isOut, fx.dt, 3, 5)
  if fx.moon.lines <= 0: return
  let k = smooth(fx.moon.lines)
  let isHauled = crab.alive and crab.team != NoTeam
  for team in 0'i8..1'i8:
    let x = if team == 0: HaulReach else: -HaulReach
    let isGoal = isHauled and crab.team == team
    let ink = if isGoal: fx.inkFor(fx.teamColor(team)).light else: White
    let much = k * fx.near(point(x, clamp(fx.ears.z, -LineZ, LineZ))) *
      (if isGoal: 1'f32 else: 0.62'f32)
    let width: float32 = if isGoal: 0.2 else: 0.13
    path fx, [point(x, -LineZ), point(x, LineZ)], Route(ink: ink, width: width, dash: LineZ / 6,
      on: 0.58, k: much, dark: 0.55, rank: Calm)
    for i in 0..1:
      let dot = circle(point(x, (LineZ + 0.62) * (if i == 0: 1'f32 else: -1'f32)), 0.4)
      fill fx, dot, Hatch(ink: ink, wash: ink, tint: 0.85 * much)
      edge fx, dot, Line(ink: Umber, width: 0.07, least: 1.6, k: 0.7 * much, dark: 0, rank: Calm)
  if isHauled:
    let way: float32 = if crab.team == 0: 1 else: -1
    var at = laneProgress(crab.p) + way * RopeEnd
    var road = default(array[24, Point])
    var count = 0
    while count < len(road) and lanePoint(at).x * way < HaulReach:
      road[count] = lanePoint(at)
      inc count
      at += way * 1.2
    if count > 1:
      path fx, road.toOpenArray(0, count - 1), Route(ink: fx.inkFor(fx.teamColor(crab.team)).light,
        width: 0.075, dash: 1.05, on: 0.5, run: 1.05 * fraction(fx.now * 0.6), fades: true,
        k: 0.62 * k * fx.near(crab.p), dark: 0.5, rank: Calm)

# Where it rolls

func clearOf(eye, p: Point; high, r: float32; dir: Point): float32 =
  ## How far from the middle of a ball, along `dir`, the ground shows again
  ## behind it.
  let away = direction(eye, p)
  let a = distance(eye, p) / max(1'f32, high - r)
  let o = dir.dot(away)
  let c = 1 + a * a
  let l = 1 - o * o + o * o / c
  let u = o * a / c
  result = r * max(1.1'f32, (u + sqrt(max(0'f32, u * u + l * (1 - a * a / c)))) / l) + 0.3

proc ringCore(fx: var Effects; side: int8; much, k: float32) =
  ## Around a core that will be hit.
  edge fx, circle(Cores[side], CoreRadius + 1), Line(ink: White, width: 0.08 + 0.14 * much,
    least: 3, k: k, rank: Calm)

proc drawArrow(fx: var Effects; ink: Ink; k: float32) =
  ## Beside the moon, along the way that it goes.
  let long = fx.moon.long * k
  if long < 0.2: return
  let dir = headingDir(fx.moon.turn)
  let p = fx.moonAt
  let start = clearOf(ground(fx.eye.at), p, fx.eye.at.y, MoonRadius, dir) + 0.12 * sin(fx.now * 3.2)
  let half = 2.1 * k
  let deep = long + 0.7
  let shape = Area(shape: Cone, p: offset(p, dir, start + long), dir: -dir,
    r: sqrt(deep * deep + half * half), w: arctan2(half, deep), notch: long * 0.68)
  fill fx, shape, Hatch(ink: ink.light, wash: ink.shade, tint: 1, rank: Calm)
  edge fx, shape, Line(ink: ink.light, width: 0.04, least: 1.4, dark: 1, rank: Calm)

proc drawWay(fx: var Effects) =
  ## Dashes to the core that it will hit, in the colour of who gains by it.
  let p = fx.moonAt
  let rolls = fx.seen.moon.phase == Play and fx.seen.moon.side != NoTeam and
    fx.seen.moon.way.len > 1 and fx.seen.units[MoonPlace].h <= 0.5
  if rolls and fx.moon.home <= 0: fx.moon.side = fx.seen.moon.side
  let isOn = rolls and fx.seen.moon.side == fx.moon.side
  if isOn:
    let soon = fx.seen.moon.way.items[min(5, fx.seen.moon.way.len - 1)]
    let to = heading(direction(p, if within(soon, p, 0.5): Cores[fx.moon.side] else: soon))
    let fast = fx.seen.units[MoonPlace].v.length
    if fx.moon.home <= 0:
      fx.moon.turn = to
      fx.moon.long = 0
    fx.moon.turn += angleDelta(fx.moon.turn, to) * (1 - exp(-7 * fx.dt))
    fx.moon.long = toward(fx.moon.long, 2.7 + 0.42 * min(fast, 10), 6, fx.dt)
  fx.moon.home = eased(fx.moon.home, isOn, fx.dt, 5, 8)
  let k = smooth(fx.moon.home)
  if k <= 0: return
  let ink = fx.inkFor(fx.teamColor(1 - fx.moon.side))
  if isOn:
    var way = default(array[WayPoints, Point])
    let count = min(WayPoints, fx.seen.moon.way.len)
    way[0] = p
    for i in 1..<count: way[i] = fx.seen.moon.way.items[i]
    # The dashes stay where they are and the moon rolls over them.
    path fx, way.toOpenArray(0, count - 1), Route(ink: ink.light, width: 0.17, dash: Dash,
      run: -Dash * fraction(fx.moon.rolled / Dash), on: 0.55, dark: 0.6, k: 0.8 * k, fades: true,
      rank: Calm)
    let near = smooth((5 - fx.seen.moon.hitsIn) / 1)
    if near > 0: ringCore fx, fx.moon.side, 0.5 + 0.5 * sin(fx.now * 9), k * near
  drawArrow fx, ink, k

proc coreShadow*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## A thrown moon lands here; or it hits a core first, then that has a ring.
  let left = max(0'f32, zone.wait)
  let k = 1 - gone
  if fx.seen.moon.side != NoTeam and fx.seen.moon.hitsIn < left + 0.8 and gone == 0:
    ringCore fx, fx.seen.moon.side, fillOf(zone), k
  else: drawShadow fx, zone.p, zone.r, fillOf(zone), left, k

# Its blows

proc clouds(fx: var Effects; voice: Voice; p: Point; r, much: float32) =
  ## A ring of dust that rolls away.
  let count = int(4.5 + 4 * much)
  let first = fx.roll
  for i in 0..<count:
    let dir = headingDir((float32(i) + first + fx.roll * 0.5) / float32(count) * Pi * 2)
    let size = (0.75 + 0.6 * fx.roll) * (0.55 + 0.45 * much)
    let go = 1.2 + 1.9 * much * fx.roll
    let dur = 0.45 + 0.35 * much * fx.roll
    let delay = 0.03 * fx.roll
    burst fx, voice, Burst(kind: Puff, at: offset(p, dir, r).at(size * 0.5), r: size, dir: dir.at,
      go: go, color: Pale, second: Lilac, dur: dur, delay: delay)

proc lands(fx: var Effects; p: Point; much: float32) =
  let voice = fixedVoice(1 + 2.4 * much)
  clouds fx, voice, p, MoonRadius + 0.3, much
  stain fx, voice, Spot(kind: Crack, p: p, r: 3.6 + 2.6 * much, color: Dark, dur: 1)
  burst fx, voice, Burst(kind: Pop, at: p.at(0.12), r: 4.4 + 2.6 * much, up: Skyward,
    color: Shine, second: Amber, core: White, points: 15, dur: 0.3)
  run fx, voice, Runner(p: p, start: 3, r: 6 + 5 * much, dur: 0.4 + 0.15 * much, color: Shine,
    width: 0.2 * much + 0.1)
  shake fx, 0.3 + 0.45 * much, p

proc coreMoonDrop*(fx: var Effects; e: Event) =
  ## It comes down from the sky, or after somebody has thrown it.
  if fx.seen.moon.phase == Drop:
    lands fx, e.at, 1
    throw fx, fixedVoice(3), Throw(p: e.at, count: 14, color: Rubble, size: 0.4, speed: 7, up: 10,
      radius: MoonRadius + 0.6)
    light fx, fixedVoice(2), e.at.at(1), 9, Shine, 1, 0.35
    shout fx, fixedVoice(1), "THOOM", e.at.at(7), Violet, 1.2, 0.55
  else: lands fx, e.at, 0.4

proc kicked(fx: var Effects; e: Event) =
  ## `amount` is the kick's power and `dir` how it has changed the moon's speed.
  let much = unit(e.amount / 18)
  let by = e.unit
  let color = fx.ownerColor(by)
  let dir = normalized(e.dir)
  let p = offset(e.at, dir, -MoonRadius * 0.92)
  let voice = fixedVoice(if fx.isMine(by): 1'f32 else: 0.7'f32)
  burst fx, voice, Burst(kind: Pop, at: p.at(1.9), r: 0.8 + 1.1 * much, color: color, core: White,
    dur: 0.18 + 0.08 * much)
  run fx, voice, Runner(p: e.at, start: MoonRadius * 0.9, r: MoonRadius + 0.8 + 1.8 * much,
    dur: 0.3, color: color, width: 0.08 + 0.1 * much)
  spray fx, voice, Spray(kind: Dust, at: p.at(0.3), count: int(3.5 + 8 * much), color: Pale,
    second: Lilac, speed: 3 + 4 * much, up: 1.5, dir: (-dir).at(0.2), spread: 1.2)
  if much > 0.25:
    spray fx, voice, Spray(kind: Spark, at: p.at(1.8), count: int(10 * much + 0.5), color: White,
      second: color, speed: 9 + 8 * much, dir: (-dir).at(0.4), spread: 1)
    light fx, voice, p.at(1.5), 5 + 2 * much, color
  if fx.isMine(by): shake fx, 0.08 + 0.2 * much

proc thudded(fx: var Effects; e: Event) =
  ## Against a wall: `amount` is its speed, `dir` leads away from the wall.
  let much = unit(e.amount / 18)
  let voice = fixedVoice(0.45 + 0.45 * much)
  spray fx, voice, Spray(kind: Spark, at: e.at.at(1.4), count: int(5.5 + 14 * much), color: Shine,
    second: Amber, speed: 8 + 10 * much, dir: e.dir.at(0.5), spread: 1.4)
  spray fx, voice, Spray(kind: Dust, at: e.at.at(0.3), count: int(4.5 + 8 * much), color: Pale,
    second: Lilac, speed: 4 + 4 * much, up: 2, dir: e.dir.at(0.3), spread: 1.6)
  if much > 0.35:
    burst fx, voice, Burst(kind: Pop, at: e.at.at(1.7), r: 0.8 + 1.2 * much, color: Amber,
      core: White)
    throw fx, voice, Throw(p: offset(e.at, e.dir, 0.4), count: int(2.5 + 4 * much), color: Rubble,
      size: 0.3 + 0.2 * much, speed: 4, up: 5)
    light fx, voice, e.at.at(1.4), 6, Amber
    shake fx, 0.4 * much, e.at

proc coreSlam*(fx: var Effects; e: Event) =
  ## `at` is the core, `dir` leads to the moon that has hit it.
  let voice = fixedVoice(5)
  let p = offset(e.at, e.dir, CoreRadius)
  burst fx, voice, Burst(kind: Pop, at: p.at(0.12), r: 9, up: Skyward, color: Shine, core: White,
    second: fx.teamColor(if e.at.x > 0: 0'i8 else: 1'i8), points: 19, dur: 0.36)
  clouds fx, voice, offset(p, e.dir, MoonRadius), MoonRadius + 0.6, 0.8
  spray fx, voice, Spray(kind: Spark, at: p.at(2.5), count: 44, color: White, second: Amber,
    speed: 24, up: 8)
  run fx, voice, Runner(p: e.at, start: 3, r: e.r, dur: 0.6, color: Shine, width: 0.3)
  light fx, voice, p.at(4), 26, Shine, 1, 0.3
  shake fx, 1, p

proc fliesOff(fx: var Effects) =
  ## Dawn: it leaves for the sky.
  let p = fx.moonAt
  let voice = fixedVoice(4)
  burst fx, voice, Burst(kind: Pop, at: p.at(0.12), r: 8, up: Skyward, color: Shine,
    second: Amber, core: White, points: 17, dur: 0.3)
  clouds fx, voice, p, MoonRadius + 0.4, 1
  throw fx, voice, Throw(p: p, count: 14, color: Rubble, size: 0.34, speed: 8, up: 13,
    radius: MoonRadius + 1)
  shake fx, 1, p

proc isFedUp(fx: var Effects; p: Point) =
  ## It has had enough: steam to both sides.
  let voice = fixedVoice(1.4)
  burst fx, voice, Burst(kind: Hoop, at: p.at(0.2), r: 4.2, up: Skyward, color: Shine, dur: 0.4)
  for i in 0..1:
    let side = fx.eye.right * (if i == 0: 1'f32 else: -1'f32)
    spray fx, voice, Spray(kind: Smoke, at: p.at(MoonRadius + 0.9) + side * (MoonRadius * 0.98),
      count: 4, color: White, second: Lilac, speed: 7, dir: vec3(side.x, 0.45, side.z),
      spread: 0.3, size: 0.6, life: 0.5)
  shake fx, 0.2, p

proc tugged(fx: var Effects; e: Event) =
  ## Another team has the crab on its rope.
  let voice = fixedVoice(1)
  let color = fx.teamColor(int8(e.count))
  burst fx, voice, Burst(kind: Hoop, at: e.at.at(1.2), r: 2.6, color: color, core: Shine, dur: 0.34)
  puffs fx, voice, e.at, 2.4, 5, 0.8, 0.5, Sand

proc saved(fx: var Effects; e: Event) =
  let voice = fixedVoice(1)
  let color = fx.ownerColor(e.unit)
  burst fx, voice, Burst(kind: Hoop, at: e.at.at(MoonRadius), r: 3, color: color, core: Shine,
    dur: 0.34)
  spray fx, voice, Spray(kind: Star, at: e.at.at(MoonRadius), count: 10, color: Amber,
    second: color, size: 0.4, speed: 8, up: 4)

proc moonHears*(fx: var Effects; e: Event) =
  ## After each tick, for the moon's events, the crab's, slams, dawn and the end.
  case e.kind
  of MoonHit:
    if e.amount >= 3: kicked fx, e
  of MoonThudded: thudded fx, e
  of MoonFlipped:
    lands fx, e.at, 0.1
    let p = e.at + e.dir
    lands fx, p, 0.1
    # It comes up short of her disc over there, so the floor opens here too.
    if not within(p, -e.at, 8):
      start fx, Moment(kind: MiraTurn, team: fx.teamOf(e.unit), voice: fixedVoice(1), p: p,
        r: MoonRadius + 0.8), 2
  of MoonFedUp: isFedUp fx, e.at
  of PostRung: burst fx, fixedVoice(1.5), Burst(kind: Hoop, at: e.at.at(3), r: 4.4, color: Amber,
    core: Shine, dur: 0.4)
  of GoalSaved: saved fx, e
  of RopeTaken: tugged fx, e
  of CrabsTurned:
    # It digs itself in, or comes out in the middle.
    let p = if Awake in e.marks: Point() else: fx.seen.units[CrabPlace].p
    puffs fx, fixedVoice(1), p, 3, 6, 1, 0.6, Sand
    throw fx, fixedVoice(1), Throw(p: p, count: 8, color: Earth, speed: 3, up: 6, radius: 1)
  of DawnBroke: fliesOff fx
  else: discard

# While it rolls

proc rolls(fx: var Effects) =
  ## Dust behind it, and under its steps once it marches.
  let p = fx.moonAt
  let v = fx.seen.units[MoonPlace].v
  let speed = v.length
  if fx.seen.units[MoonPlace].h < 0.3:
    fx.moon.rolled += speed * fx.dt
    let every: float32 = if fx.seen.moon.isFed: 2.4 elif speed > 9: 1.5 else: 2.6
    if fx.moon.rolled - fx.moon.dustAt > every:
      fx.moon.dustAt = fx.moon.rolled
      let voice = fixedVoice(1)
      let much = unit(speed / 18)
      let back = normalized(-v)
      if fx.seen.moon.isFed:
        spray fx, voice, Spray(kind: Dust, at: p.at(0.2), radius: 0.9, count: 5, color: Pale,
          second: Lilac, speed: 4, up: 1.5)
        stain fx, voice, Spot(kind: Crack, p: p, r: 1.3, color: Dark, dur: 1)
        shake fx, 0.1, p
      elif speed >= 3:
        spray fx, voice, Spray(kind: Dust, at: offset(p, back, 1.4).at(0.25), radius: 1.3,
          count: 2 + int(2 * much), color: Pale, second: Lilac, speed: 1.5 + 3 * much, up: 1.2,
          dir: back.at(0.5), spread: 1.1, size: 0.55 + 0.3 * much)

proc crumbles(fx: var Effects) =
  ## On its way back up.
  let foot = fx.moon.foot
  if fx.seen.moon.age > 0.4 and foot.y < 30:
    fx.moon.crumbs += fx.dt * 16
    while fx.moon.crumbs > 1:
      fx.moon.crumbs -= 1
      spray fx, fixedVoice(1), Spray(kind: Dust, at: foot, radius: 1.6, count: 1,
        color: Pale, second: Lilac, speed: 0.8, up: -4, size: 0.5, life: 0.8)

proc moonSelf*(fx: var Effects) =
  ## Once a frame.
  case fx.seen.moon.phase
  of Play: rolls fx
  of Back: crumbles fx
  of Up, Drop, Slam:
    fx.moon.rolled = 0
    fx.moon.dustAt = 0
  drawFall fx
  drawHaul fx
  drawWay fx

# Heroes and the arena

proc coreLanding*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## Where a hero comes down from the sky.
  warn fx, zone, gone
  if gone == 0:
    let fill = fillOf(zone)
    let outer = 1.35 + 1.9 * (1 - fill)
    let ink = fx.inkFor(fx.teamColor(zone.team)).light
    let r = 0.3 + 0.75 * fill * fill
    fill fx, circle(zone.p, r), Hatch(ink: Umber, wash: Umber, tint: 0.62, rank: Calm)
    edge fx, circle(zone.p, r + 0.16), Line(ink: ink, width: 0.13, least: 4)
    edge fx, circle(zone.p, outer, headingDir(fx.now * 1.4)), Line(ink: ink, width: 0.09, least: 3,
      dash: outer * Pi / 2, on: 0.3)

func struckBy(fx: Effects; by: MaybeUnit; p: Point; r: float32): MaybeUnit =
  ## Whom a landing hits: the player, if they are among them.
  result = Nobody
  for u in 0..<MaxHeroes:
    if fx.heroAt(u) and fx.teamOf(u) != fx.teamOf(by) and within(fx.seen.units[u].p, p, r + 0.9) and
        (result == Nobody or fx.isMine(u)): result = u

proc coreImpact*(fx: var Effects; e: Event) =
  ## A hero lands from the sky.
  let by = e.unit
  let r = e.r
  let to = fx.struckBy(by, e.at, r)
  let voice = fx.voice(e.at, r, 0.4, by, to)
  let color = fx.ownerColor(by)
  puffs fx, voice, e.at, r * 0.7, 4, 1.3, 0.55, Sand
  burst fx, voice, Burst(kind: Pop, at: e.at.at(0.9), r: r * 0.55, color: color, points: 13,
    dur: 0.26, pull: 0)
  spikes fx, voice, e.at, 1.3, 4, 3.6, 0.12
  run fx, voice, Runner(p: e.at, start: 0.6, r: r, dur: 0.34, color: color, width: 0.2)
  stain fx, voice, Spot(kind: Crack, p: e.at, r: r * 0.7, color: Dark, dur: 1)
  throw fx, voice, Throw(p: e.at, count: 8, color: Earth, size: 0.34, speed: 4, up: 6, radius: 0.8)
  light fx, voice, e.at.at, 7, color, 1, 0.3
  if within(e.at, fx.focus, 9): shake fx, 0.35, e.at
  if to != Nobody: shout fx, voice, "WHAM", e.at.at(5.6), color, 0.85, 0.4

proc coreVent*(fx: var Effects; e: Event) =
  ## A vent blows a hero away.
  let by = e.unit
  let voice = fx.voice(e.at, 1.4, 0.5, by)
  spikes fx, voice, e.at, 1.1, 4, 5, 0.12, fx.teamOf(by)
  for i in 0..2:
    let turn = float32(i) * 2.4 + 0.6
    let isFirst = i == 0
    let dir = headingDir(turn)
    let up = 1.4 + float32(i) * 1.1
    burst fx, voice, Burst(kind: Puff, dir: (dir * 0.5).at(if isFirst: 0.3'f32 else: 1'f32),
      at: offset(e.at, dir, if isFirst: 0.4'f32 else: 0'f32).at(if isFirst: 0.5'f32 else: up),
      go: if isFirst: 0.8'f32 else: 1.4'f32, r: 1.25 - float32(i) * 0.15, color: Cream,
      second: Steam, dur: 0.5, delay: 0.04 * float32(i), pull: 0.2)
  spray fx, voice, Spray(kind: Spark, at: e.at.at, count: 6, color: Cream, second: Steam,
    speed: 3, up: 12, size: 0.11, life: 0.4, radius: 0.8)

proc coreReturn*(fx: var Effects; e: Event) =
  ## A shot is sent back.
  let voice = fx.voice(e.at, 1.6, 0.2, e.unit)
  let color = fx.ownerColor(e.unit)
  burst fx, voice, Burst(kind: Pop, at: e.at.at(1.1), r: 1.6, color: Cream, second: color,
    points: 9, dur: 0.2, dir: e.dir.at, stretch: 1.25, pull: 1)
  spray fx, voice, Spray(kind: Spark, at: e.at.at(1.1), count: 8, color: Cream, second: color,
    speed: 12, dir: e.dir.at, spread: 0.7, life: 0.3)
  light fx, voice, e.at.at, 5, color, 1, 0.22

proc coreHole*(fx: var Effects; zone: ZoneSeen; gone: float32) =
  ## Cracks, then a hole through the floor that closes again.
  let left = unit(zone.left / 0.35)
  let warm = zone.p.z > 0
  if gone == 0:
    print fx, Print.Pit, [vec(zone.p.x, zone.p.z, zone.r, seedOf(zone.handle)),
      vec(fillOf(zone), if zone.wait > 0: -1'f32 else: -zone.wait, left, 0)]
    if zone.wait <= 0:
      chevrons fx, circle(zone.p, zone.r + 0.95), Chevrons(ink: White, every: 1.9, size: 0.26,
        reach: 0.8, at: fraction(fx.now * 0.8), k: left, rank: Calm)
    if zone.wait <= 0 and zone.wait > -fx.dt:
      let voice = fx.voice(zone.p, zone.r, 0.4, zone.by)
      spray fx, voice, Spray(kind: Dust, at: zone.p.at(0.1), count: 10, size: 0.4, speed: 2.4,
        color: Color(if warm: 0xF3E2C4FF'u32 else: 0xD9E2F0FF'u32), radius: zone.r, life: 0.4)
      throw fx, voice, Throw(p: zone.p, count: 5, size: 0.2, speed: 1.6, up: 3, radius: zone.r,
        color: Color(if warm: 0xE3C594FF'u32 else: 0xB4C3DAFF'u32))

proc coreFallIn*(fx: var Effects; e: Event) =
  let voice = fx.voice(e.at, 1.4, 0.3, e.unit)
  burst fx, voice, Burst(kind: Hoop, at: e.at.at(0.25), r: 0.5, start: 4.5, color: Cream,
    second: Lilac, up: Skyward, dur: 0.26)
  burst fx, voice, Burst(kind: Puff, at: e.at.at(0.4), r: 1.1, color: Sand, dur: 0.45, delay: 0.06)

proc corePopOut*(fx: var Effects; e: Event) =
  let voice = fx.voice(e.at, 1.4, 0.4, e.unit)
  puffs fx, voice, e.at, 1.4, 3, 0.85, 0.45, Sand
  spikes fx, voice, e.at, 0.8, 3, 3.4, 0.11, fx.teamOf(e.unit)
  throw fx, voice, Throw(p: e.at, count: 4, color: Earth, size: 0.24, speed: 3, up: 6)
