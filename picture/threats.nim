## What is about to hit the player: the last metres of its way in red, and the
## ring that closes in before a great wave. Of all dangers only the two nearest
## are loud; `Effects.danger` says which. Works from what the player sees, never
## from the match's own forecasts.

import std/math
import kit/types
import ../core/[points, ticks]
import ../game/[arena, defs, state]
import brushes

const
  Soon: float32 = 1.15        ## seconds before it hits that a way is looked at
  Drawn: float32 = 0.85       ## and that it is drawn
  Body: float32 = 0.95
  WaveSoon: float32 = 1.4
  GreatWave: float32 = 30     ## metres that it reaches
  HeroRadius: float32 = 0.9

  # What `keyOf` tells apart, besides the kinds that `Effects.pressing` uses
  BentKey = 3
  AimKey = 7
  MoonKey = 8

type
  Flying = object
    ## A shot, or one that a foe is about to let go.
    p, dir: Point
    r, speed, range, wait: float32
    bounces: int
    team: int8
    isUnder: bool

  Meeting = object
    ## Where a way comes by the player.
    isOn, isSure: bool
    leg: int
    dir: Point
    eta, along: float32

# Ways

func meets(fx: Effects; flying: Flying; p, dir: Point; far: float32): RayHit =
  ## The first thing in sight that the shot bounces off.
  result = firstHit(p, dir, far, BankPad)
  let moon = fx.seen.units[MoonPlace]
  if fx.seen.moon.phase == Play and moon.isSeen and moon.h < 1:
    let one = Solid(kind: MoonBall, a: moon.p, b: moon.p, r: MoonRadius, isTall: true)
      .meets(p, dir, result.d, BankPad)
    if one.hit: result = one
  for i in 0..<fx.seen.walls.len:
    if fx.seen.walls.items[i].wait <= 0 and fx.seen.walls.items[i].team != flying.team:
      let one = Solid(kind: Hedge, a: fx.seen.walls.items[i].a, b: fx.seen.walls.items[i].b,
        r: fx.seen.walls.items[i].half, isLong: true, isTall: true)
        .meets(p, dir, result.d, BankPad)
      if one.hit: result = one

func wayOf(fx: Effects; flying: Flying): List[6, Point] =
  result = List[6, Point]()
  add result, flying.p
  if flying.isUnder: add result, offset(flying.p, flying.dir, flying.range)
  else:
    var p = flying.p
    var dir = flying.dir
    var left = flying.range
    var bounces = min(4, flying.bounces)
    while bounces >= 0 and left > 0.001:
      let hit = fx.meets(flying, p, dir, left)
      p = offset(p, dir, hit.d)
      add result, p
      if not hit.hit: return
      left -= hit.d
      dir = reflected(dir, hit.normal)
      dec bounces

func meet(fx: Effects; way: List[6, Point]; flying: Flying): Meeting =
  ## The first leg that comes by the player, who may walk on or stand still.
  result = Meeting()
  var gone: float32 = 0
  for i in 1..<way.len:
    let a = way.items[i - 1]
    let long = distance(a, way.items[i])
    let dir = direction(a, way.items[i], flying.dir)
    let near = relative(a, dir, fx.ears)
    if near.along > -0.5 and near.along < long + 1 and abs(near.side) < flying.r + 2.5:
      let along = max(0'f32, near.along)
      let eta = max(0'f32, flying.wait + (gone + along) / flying.speed)
      if eta <= Soon:
        let walked = relative(a, dir, offset(fx.ears, fx.drift, eta))
        let isSure = abs(near.side) < flying.r + Body or
          (abs(walked.side) < flying.r + Body and walked.along < long + 1)
        result = Meeting(isOn: true, isSure: isSure, leg: i, dir: dir, eta: eta, along: along)
      return
    gone += long

func find(fx: Effects; key: int32): int =
  result = fx.threats.ways.len - 1
  while result >= 0 and fx.threats.ways.items[result].key != key: dec result

proc ask(fx: var Effects; way: Way) =
  ## Shows a warning in this frame.
  let i = fx.find(way.key)
  if i < 0:
    add fx.threats.ways, way
    if fx.threats.ways.len > 0 and fx.find(way.key) >= 0:
      fx.threats.ways.items[fx.find(way.key)].isOn = true
  else:
    let k = fx.threats.ways.items[i].k
    fx.threats.ways.items[i] = way
    fx.threats.ways.items[i].k = k
    fx.threats.ways.items[i].isOn = true

proc warnOf(fx: var Effects; flying: Flying; key, dangerKey: int32) =
  ## Draws the way of what flies if it hits the player and is one of the two nearest.
  let way = fx.wayOf(flying)
  let met = fx.meet(way, flying)
  if not met.isOn or met.eta >= Drawn: return
  if not ((met.isSure and met.eta > 0.12) or fx.find(key) >= 0): return
  if fx.danger(dangerKey, met.eta) <= 0.5: return
  var shown = Way(key: key, p: way.items[met.leg - 1], dir: met.dir, along: met.along,
    wide: flying.r + 0.1, soon: 1 - met.eta / Drawn, most: 5)
  for i in 0..<met.leg: add shown.corners, way.items[i]
  ask fx, shown

# What threatens

proc seeShot(fx: var Effects; shot: ShotSeen) =
  if not shot.banks or not fx.isFoe(shot.team) or shot.speed <= 0: return
  let key = keyOf(BentKey, shot.handle)
  if shot.flown < 5 and shot.by >= 0 and shot.by < MaxHeroes:
    # It takes over the warning of its aim.
    let was = fx.find(keyOf(AimKey, Handle(index: int16(shot.by))))
    if was >= 0 and fx.find(key) < 0:
      fx.threats.aimed[shot.by] = Aimed()
      fx.threats.ways.items[was].key = key
  let at = relative(shot.p, shot.dir, fx.ears)
  let flying = Flying(p: shot.p, dir: shot.dir, r: shot.r, speed: shot.speed, team: shot.team,
    range: min(Soon * shot.speed + 2, shot.range - shot.flown),
    bounces: max(0, int(BankBounces - shot.bounces)), isUnder: shot.under)
  # One that flies straight at the player already counts as a danger.
  let isStraight = at.along > -1 and abs(at.side) < shot.r + 0.95 and
    max(0'f32, at.along) / shot.speed < Drawn
  if isStraight:
    let far = max(0'f32, at.along)
    if not fx.meets(flying, shot.p, shot.dir, far).hit:
      if fx.danger(keyOf(2, shot.handle), far / shot.speed) > 0.5:
        var way = Way(key: key, p: shot.p, dir: shot.dir, along: far, wide: shot.r + 0.1,
          soon: 1 - far / shot.speed / Drawn, most: 5)
        add way.corners, shot.p
        ask fx, way
      return
  warnOf fx, flying, key, key

proc seeAim(fx: var Effects; u: MaybeUnit) =
  ## Before a foe lets go.
  let aimed = fx.threats.aimed[u]
  if aimed.at <= 0: return
  let hero = fx.seen.units[u]
  let wait = aimed.at - fx.now
  if not fx.heroAt(u) or wait < -0.2: fx.threats.aimed[u] = Aimed()
  else:
    let def = Heroes[hero.hero].abilities[Q]
    let speed = if def.speed > 0: def.speed else: BankSpeed
    let key = keyOf(AimKey, Handle(index: int16(u)))
    warnOf fx, Flying(p: hero.p, dir: direction(hero.p, aimed.to, hero.face), r: def.width / 2,
      speed: speed, range: Soon * speed + 2, bounces: BankBounces, team: hero.team,
      isUnder: def.under, wait: max(0'f32, wait)), key, key

proc seeWave(fx: var Effects; wave: WaveSeen) =
  ## Too wide to walk around: it is hopped over.
  if not fx.isFoe(wave.team) or wave.reach < GreatWave: return
  let eta = fx.timeUntil(wave)
  if eta <= WaveSoon and fx.danger(keyOf(0, wave.handle), eta) > 0.5:
    # Half the hop goes by before the middle of the wave is there.
    ask fx, Way(key: keyOf(0, wave.handle), isWave: true, p: fx.ears,
      along: eta - (wave.thick + HeroRadius) / 2 / wave.speed - float32(HopFor) * TickTime / 2)

proc seeMoon(fx: var Effects) =
  ## Fast and on its way to the player's own core.
  let moon = fx.seen.units[MoonPlace]
  let speed = moon.v.length
  if fx.seen.moon.phase != Play or not moon.isSeen or speed <= MoonDangerous or
      abs(moon.v.x) < 0.5: return
  let goal = if moon.v.x > 0: 1'i8 else: 0'i8
  if not fx.isFriend(goal): return
  let dir = moon.v * (1 / speed)
  let near = relative(moon.p, dir, fx.ears)
  let eta = max(0'f32, near.along - 3) / speed
  if near.along > 0 and eta < 1.1 and abs(near.side) < 3.9 and
      fx.danger(keyOf(MoonKey, Handle()), eta) > 0.5:
    let start = offset(moon.p, dir, MoonRadius * 0.8)
    var way = Way(key: keyOf(MoonKey, Handle()), p: start, dir: dir, wide: MoonRadius,
      along: max(0'f32, near.along - MoonRadius * 0.8), soon: 1 - eta / 1.1, most: 12)
    add way.corners, start
    ask fx, way

# Drawings

proc drawWay(fx: var Effects; way: Way; k: float32) =
  ## A dashed line up to the last metres, which fill up as it comes.
  let ink = fx.inkFor(Foe)
  let long = min(way.along, way.most)
  let isGreat = way.wide > 1.5
  let strip = Area(shape: Strip, p: offset(way.p, way.dir, way.along - long),
    dir: way.dir, r: long + 1.7, w: way.wide * (0.6 + 0.4 * k))
  var line = way.corners
  add line, strip.p
  path fx, line.items.toOpenArray(0, line.len - 1), Route(ink: ink.light, width: 0.055 * k,
    dash: 1.1, on: 0.55, run: 1.1 * fraction(fx.now * 16 / 1.1), dark: 0.7, k: 0.85,
    rank: Danger)
  fill fx, strip, Hatch(ink: ink.light, wash: ink.shade, angle: 0, rank: Fill,
    tint: (if isGreat: 0.08 + 0.12 * way.soon else: 0.12 + 0.2 * way.soon) * k,
    lines: if isGreat: 0.4 * k else: 0'f32, coast: if isGreat: 0.9'f32 else: 0'f32,
    inner: (if isGreat: 0.2 + 0.25 * way.soon else: 0.25 + 0.4 * way.soon) * k,
    front: clamp((long - way.wide) * way.soon / strip.r, 0.001, 0.999))
  edge fx, strip, Line(ink: ink.light, width: (0.06 + 0.06 * way.soon) * k,
    least: 3 + 1.2 * way.soon, rank: Danger)

proc drawJump(fx: var Effects; way: Way; k: float32) =
  ## The ring closes in on the player and turns white when it is time to hop.
  let left = max(0'f32, way.along)
  let isNow = way.along <= 0
  let r = Body + left * 5.2
  let near = max(0'f32, 1 - left / 1.1)
  let red = fx.inkFor(Foe).light
  edge fx, circle(way.p, r + 0.06), Line(ink: if isNow: White else: red, least: 3.4 * k,
    width: (0.07 + 0.09 * near) * k, rank: Aim)
  if not isNow:
    chevrons fx, circle(way.p, r - 0.1), Chevrons(ink: red, every: 2, size: 0.4 * k, reach: 0.9,
      at: fraction(fx.now * 2.2), rank: Danger)
  let c = unit(1 - (way.along - 0.05) / 0.35) * k
  if c > 0:
    for side in [-1.35'f32, 1.35]:
      sign fx, Sign(kind: Chevron, ink: White, shade: Foe, size: 0.42 * c, least: 9 * c,
        at: way.p.at(0.9 + 1.1 * c + 0.12 * sin(fx.now * 22)), dx: side, pull: 1.5)

proc threatsHear*(fx: var Effects; e: Event) =
  ## After each tick, for every event.
  if e.unit < 0 or e.unit >= MaxHeroes: return
  case e.kind
  of HasCast:
    let hero = fx.seen.units[e.unit]
    let def = Heroes[hero.hero].abilities[Q]
    # Thump's is a wave at first, not a shot.
    if e.slot == Q and Repeated notin e.marks and fx.isFoe(hero.team) and hero.hero != Thump and
        def.aiming == Line and def.reach == Bank:
      fx.threats.aimed[e.unit] = Aimed(to: e.at, at: fx.now + max(0.001'f32, e.amount))
  of CastStopped: fx.threats.aimed[e.unit] = Aimed()
  else: discard

proc drawThreats*(fx: var Effects) =
  ## Once a frame, after all shots and waves.
  if fx.listens:
    for i in 0..<fx.seen.shots.len:
      let shot = fx.seen.shots.items[i]
      seeShot fx, shot
    for u in 0..<MaxHeroes: seeAim fx, u
    for i in 0..<fx.seen.waves.len:
      let wave = fx.seen.waves.items[i]
      seeWave fx, wave
    seeMoon fx
  for i in countdown(fx.threats.ways.len - 1, 0):
    let isOn = fx.threats.ways.items[i].isOn
    let k = unit(fx.threats.ways.items[i].k + fx.dt * (if isOn: 13'f32 else: -8'f32))
    fx.threats.ways.items[i].k = k
    fx.threats.ways.items[i].isOn = false
    let way = fx.threats.ways.items[i]
    if k == 0: remove fx.threats.ways, i
    elif way.isWave: drawJump fx, way, smooth(k)
    else: drawWay fx, way, smooth(k)
