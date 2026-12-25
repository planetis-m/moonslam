## Fills the `Scene` that the interface reads. What the player may not know
## comes from `Effects.seen`, which leaves it out; only their own hero, the
## clock and the score are read from the world.

import std/math
import kit/types
import ../core/[points, pools, ticks]
import ../game/[arena, defs, rules, sight, state, turn]
import ../gfx/camera
import ../picture/effects
import ../match/match
import ../ui/scene
import controls, lessons

const
  Pointing: float32 = 1.2     ## the cursor is so near to a hero to point at it
  WayFor: float32 = 0.85      ## how far ahead the picture warns
  Broad: float32 = 1.5        ## only the moon's way is so wide
  AboveHead: float32 = 0.35
  AboveMoon: float32 = 0.6
  CrabHigh: float32 = 4.2

let LaneLong: float32 = laneProgress(Cores[1])

# The camera

func lensOf*(eye: Eye; width, height: float32): Lens =
  ## The same as `gfx/camera.onScreen`, as a matrix.
  let t = tan(eye.fov * Pi / 360)
  let away = Vec3(x: -eye.back.x, y: -eye.back.y, z: -eye.back.z)
  let across = eye.shiftX + 1
  let down = 1 - eye.shiftY
  func row(a: Vec3; at: Vec3): Vec4 {.nimcall.} =
    Vec4(x: a.x, y: a.y, z: a.z, w: -(a.x * at.x + a.y * at.y + a.z * at.z))
  let kx = 1 / (t * eye.aspect)
  let ky = 1 / t
  let w2 = width / 2
  let h2 = height / 2
  result = Lens(middle: Vec2(x: w2, y: h2), w: row(away, eye.at),
    x: row(Vec3(x: (eye.right.x * kx + away.x * across) * w2,
      y: (eye.right.y * kx + away.y * across) * w2,
      z: (eye.right.z * kx + away.z * across) * w2), eye.at),
    y: row(Vec3(x: (away.x * down - eye.up.x * ky) * h2,
      y: (away.y * down - eye.up.y * ky) * h2,
      z: (away.z * down - eye.up.z * ky) * h2), eye.at))

# Hero select

proc showSelect*(s: var Scene; m: Match; me: HeroId) =
  s.selectLeft = seconds(max(0'i32, m.selectUntil - m.tick))
  s.canPick = {}
  for hero in HeroKind:
    if m.canPick(int(me), hero): incl s.canPick, hero
  for i in 0..<MaxSeats:
    let isKnown = m.canSeeHero(int(me), i)
    s.picks[i].name = m.seats[i].name
    s.picks[i].isHuman = m.seats[i].isHuman
    s.picks[i].isHidden = not isKnown
    s.picks[i].hasHero = isKnown and m.seats[i].hasHero
    s.picks[i].isLocked = isKnown and m.seats[i].isLocked
    s.picks[i].hero = if isKnown: m.seats[i].hero else: Halley

# A match

proc showBody(s: var Scene; w: World; fx: Effects; u: UnitId; high: float32; aim: Point) =
  let seen = fx.seen.units[u]
  s.bodies[u].hero = seen.hero
  s.bodies[u].team = seen.team
  s.bodies[u].where = w.heroes[u].where
  s.bodies[u].isSeen = seen.isSeen and seen.alive
  s.bodies[u].outFor =
    if w.heroes[u].where == Sky: seconds(max(0'i32, w.heroes[u].skyUntil - w.tick))
    else: 0
  s.bodies[u].isPointed = false
  var p = Point()
  if s.bodies[u].isSeen:
    p = seen.p
    s.bodies[u].hp = ceil(seen.hp)
    s.bodies[u].maxHp = seen.maxHp
    s.bodies[u].shield = seen.shield
    s.bodies[u].isPointed = s.bodies[u].where == Ground and
      within(aim, seen.p, seen.r + Pointing)
  elif seen.team == s.team and w.heroes[u].hasLand: p = w.heroes[u].land
  s.bodies[u].foot = s.lens.through(p, seen.h)
  s.bodies[u].top = s.lens.through(p, seen.h + high * seen.size + AboveHead)

proc showThings(s: var Scene; w: World; fx: Effects; heights: array[HeroKind, float32]) =
  s.things.len = 0
  for i in 0..<MaxProps:
    let seen = fx.seen.units[FirstProp + i]
    if seen.isSeen and seen.alive and seen.maxHp > 1 and Untouchable notin seen.flags and
        (seen.isPaper or w.props.items[i].isSolid):
      let high = if seen.isPaper: heights[seen.hero] * seen.size else: seen.r * 2
      add s.things, OtherBody(isCopy: seen.isPaper, hero: seen.hero,
        team: seen.team, hp: ceil(seen.hp), maxHp: seen.maxHp,
        top: s.lens.through(seen.p, seen.h + high + AboveHead))

proc showMoon(s: var Scene; fx: Effects) =
  let moon = fx.seen.moon
  let seen = fx.seen.units[MoonPlace]
  let ourSide: float32 = if s.team == 1: -1 else: 1
  s.ball = Ball(phase: moon.phase, left: moon.left, lands: moon.lands, goal: moon.side,
    hitsIn: moon.hitsIn, owner: moon.owner, isHidden: moon.isHidden, isFed: moon.isFed)
  if not moon.isHidden:
    s.ball.at = s.lens.through(seen.p, seen.h + MoonRadius)
    s.ball.top = s.lens.through(seen.p, seen.h + MoonRadius * 2 + AboveMoon)
    s.ball.track = (laneProgress(seen.p) / LaneLong * 2 - 1) * ourSide

proc showCrab(s: var Scene; w: World; fx: Effects) =
  let seen = fx.seen.units[CrabPlace]
  let full = max(1'f32, seen.maxHp)
  s.crab = CrabMark(top: s.lens.through(seen.p, seen.h + CrabHigh), team: seen.team,
    isUp: seen.alive, isAwake: fx.seen.crab.isAwake, hp: seen.hp, maxHp: seen.maxHp)
  for team in 0..1:
    let place = if int8(team) == s.team: 0 else: 1
    s.crab.share[place] = w.crab.share[team] / full

proc showThreats(s: var Scene; fx: Effects) =
  s.threats.len = 0
  for i in 0..<fx.threats.ways.len:
    let way = fx.threats.ways.items[i]
    if way.isOn:
      let kind = if way.isWave: ThreatKind.Wave
        elif way.wide > Broad: Moon
        else: Shot
      add s.threats, Threat(kind: kind, at: s.lens.through(way.p),
        left: if way.isWave: max(0'f32, way.along) else: (1 - way.soon) * WayFor)

proc showYou(s: var Scene; w: World; me: HeroId; c: Controls; now: float32; aim: Point) =
  let hero = w.heroes[me]
  s.you = You(where: hero.where, skyLeft: seconds(max(0'i32, hero.skyUntil - w.tick)),
    hasLand: hero.hasLand, hand: hero.hand, items: hero.items)
  if hero.where == Sky:
    s.you.land = s.lens.through(hero.land)
    s.you.free = s.lens.through(w.landingSpot(s.team, aim, w.units[me].r))
  for slot in Slot:
    s.you.left[slot] = seconds(max(0'i32, hero.readyAt[slot] - w.tick))
    s.you.cooldown[slot] = seconds(hero.cooldown[slot])
    if hero.again[slot].again != Nothing:
      s.you.recast[slot] = seconds(max(0'i32, hero.again[slot].until - w.tick))
    elif slot != Basic and hero.where == Ground and
        not w.canUse(me, slot, w.castAim(me, slot)):
      incl s.you.refused, slot
  if c.isAiming(now): s.you.aiming = c.aiming
  s.you.waits = if hero.held.slot != Basic: hero.held.slot else: hero.queued.slot
  for i in 0..<hero.items.len:
    s.you.itemLeft[i] = seconds(max(0'i32, hero.itemState.readyAt[hero.items.items[i]] - w.tick))
  s.you.isCovered = hero.where == Ground and
    (w.units[me].grass >= 0 or Invisible in w.units[me].flags)
  s.you.isSpotted = w.canSee(1 - s.team, me)

proc showRows(s: var Scene; m: Match) =
  for i in 0..<MaxSeats:
    # Ours first: for the east the two halves change places.
    let seat = if s.team == 1: (i + MaxSeats div 2) mod MaxSeats else: i
    s.rows[i].seat = int8(seat)
    s.rows[i].name = m.seats[seat].name
    s.rows[i].hero = m.world.heroes[seat].kind
    s.rows[i].team = teamOf(seat)
    s.rows[i].isHuman = m.seats[seat].isHuman
    s.rows[i].isBest = m.best[teamOf(seat)] == seat
    s.rows[i].score = m.world.heroes[seat].score
    s.rows[i].items = m.world.heroes[seat].items
    s.rows[i].outFor = s.bodies[seat].outFor

proc hear*(s: var Scene; events: List[MaxEvents, Event]) =
  ## After each tick. The interface sees them once, in the next `show`.
  for i in 0..<events.len: add s.events, events.items[i]

proc showMatch*(s: var Scene; m: Match; fx: Effects; heights: array[HeroKind, float32];
    aim: Point; c: Controls; l: Lessons) =
  ## `heights` are those of the models. The size of the window is set already.
  let me = fx.seen.me
  s.lens = lensOf(fx.eye, s.width, s.height)
  s.me = me
  s.isSpectator = me == Nobody
  s.team = if fx.seen.team == NoTeam: 0'i8 else: fx.seen.team
  s.windows[0] = m.world.windows[s.team]
  s.windows[1] = m.world.windows[1 - s.team]
  s.winner = m.world.winner
  s.knockOuts = fx.seen.knockOuts
  s.lastSlam = fx.seen.lastSlam
  for u in 0..<MaxHeroes:
    showBody s, m.world, fx, u, heights[fx.seen.units[u].hero], aim
  showThings s, m.world, fx, heights
  showMoon s, fx
  showCrab s, m.world, fx
  showThreats s, fx
  showRows s, m
  if me.isHero: showYou s, m.world, me, c, fx.now, aim
  s.todo = l.todo
  s.lesson = l.lesson
