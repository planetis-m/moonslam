## Drawn on the ground for the player: what a cast would reach while its key is
## held, whom a shot off the walls would hit, and where a blow would send the moon.

import std/math
import kit/types
import ../core/[points, pools]
import ../game/[arena, defs, moon, motion, state]
import ../picture/[brushes, effects]
import ../bots/foresee
import aim

type
  Lead = object
    ## The way of a bank shot to somebody it would hit.
    foe: MaybeUnit = Nobody
    corners: Corners
    r: float32

  Guides* = object
    held: float32             ## 0 to 1, while a key is held to aim
    slot: Slot
    lead: Lead
    leadK, sure, left: float32
    kick: float32             ## how much the moon's arrow shows
    tip: Point
    stable: float32
    way: Corners
    goal: int8 = NoTeam       ## the core that the arrow ends at

const
  Shy = Color(0x9A9FA9FF'u32) ## of what isn't ready
  FromFeet: float32 = 1.45
  SureAfter: float32 = 0.06
  LeadStays: float32 = 0.7
  LeadFar: float32 = 44
  LeadBounces = 2
  KickNear: float32 = MoonRadius + 7
  KickStable: float32 = 0.1
  KickLeast: float32 = 1.5    ## metres per second
  KickBounces = 3

func step(k: float32; on: bool; dt: float32): float32 =
  unit(k + (if on: dt * 11 else: -dt * 8))

func eased(k: float32): float32 = 1 - (1 - k) * (1 - k)

# Pieces

proc disc(fx: var Effects; p: Point; r: float32; ink: Color) =
  fill fx, circle(p, r), Hatch(ink: ink, wash: ink, tint: 1, rank: Aim)

proc drawWay(fx: var Effects; way: Corners; ink: Color; k, width: float32) =
  ## With a dot at every bounce.
  let last = way.len - 1
  if last < 1: return
  var line = way
  line.items[0] = offset(way.items[0], direction(way.items[0], way.items[1]),
    min(FromFeet, distance(way.items[0], way.items[1]) / 2))
  path fx, line.items.toOpenArray(0, last), Route(ink: ink, width: width * k, dash: 0.95,
    on: 0.64 * k, run: 0.95 * fraction(fx.now * 6), dark: 0.7, rank: Aim)
  for i in 1..<last: disc fx, way.items[i], 0.2 * k, ink

proc drawZone(fx: var Effects; a: Area; ink: Color; k: float32; isReady: bool) =
  if isReady:
    fill fx, a, Hatch(ink: ink, tint: 0.17 * k, lines: 0.13 * k, rank: Fill)
  edge fx, a, Line(ink: ink, width: 0.07 * k, least: 2.8, dash: if isReady: 0'f32 else: 0.7'f32,
    rank: Aim)

proc drawLanding(fx: var Effects; p, dir: Point; ink: Color; k: float32) =
  ## Where the hero comes to stand, and which way it looks.
  let r = 0.95 * (1.5 - 0.5 * k)
  fill fx, circle(p, r), Hatch(ink: ink, tint: 0.3 * k, rank: Fill)
  edge fx, circle(p, r), Line(ink: ink, width: 0.08 * k, least: 3.6, rank: Aim)
  fill fx, Area(shape: Cone, p: offset(p, dir, r + 0.38), dir: -dir, r: 0.34 * k, w: 0.58),
    Hatch(ink: ink, wash: ink, tint: 1, rank: Aim)

func bankWay(w: World; p, dir: Point; far: float32; team: int8; bounces: int; isUnder: bool):
    Corners =
  if isUnder:
    result = Corners()
    add result, p
    add result, offset(p, dir, min(far, edgeDistance(p, dir, 0)))
  else: result = w.bouncePath(p, dir, far, BankPad, team, bounces)

# The cast that is being aimed

proc drawCast(fx: var Effects; w: World; me: HeroId; slot: Slot; aim: Point; ink: Color;
    k: float32; isReady: bool) =
  let kind = w.heroes[me].kind
  let def = Heroes[kind].abilities[slot]
  let p = fx.seen.units[me].p
  let team = w.units[me].team
  let dir = direction(p, aim, fx.seen.units[me].face)
  var far = def.range
  if slot == Space: far *= w.units[me].stats.space
  case def.aiming
  of Line:
    case def.reach
    of Bank: drawWay fx, w.bankWay(p, dir, BankRange, team, int(BankBounces), def.under), ink, k,
      0.12
    of Edge:
      let along = if def.across: perpendicular(dir) else: dir
      let a = offset(p, along, -edgeDistance(p, -along, 0))
      let b = offset(p, along, edgeDistance(p, along, 0))
      path fx, [a, b], Route(ink: ink, width: def.width, k: 0.5 * k, tint: 0.2, dash: 1,
        isBand: true, rank: Fill)
    of Fixed:
      let gone = if kind in {Laika, Khep}: w.jumpLength(me, p, dir, far)
        else: w.slideLength(me, p, dir, far)
      if gone > 0.4:
        path fx, [offset(p, dir, min(1.2, gone / 2)), offset(p, dir, gone)], Route(ink: ink,
          width: max(0.9, def.width) * k, dash: 1.3, run: 1.3 * fraction(fx.now * 7 / 1.3),
          arrows: if isReady: 0.34 else: 0.15, tint: 0.2 * k, k: 0.9, isBand: true,
          rank: Fill)
      drawLanding fx, offset(p, dir, gone), dir, ink, k
  of Cone:
    drawZone fx, Area(shape: Cone, p: p, dir: dir, r: far, w: def.half), ink, k, isReady
  of Myself: drawZone fx, circle(p, def.radius), ink, k, isReady
  of Circle:
    let at = if within(p, aim, far): aim else: putInside(offset(p, dir, far), 0)
    if far < 26:
      edge fx, circle(p, far * (0.94 + 0.06 * k)), Line(ink: ink, width: 0.04 * k, least: 1.8,
        dash: 0.8, on: 0.5 * k, dark: 0.45, k: 0.85, rank: Ours)
    drawZone fx, circle(at, def.radius), ink, k, isReady
    if slot == Space: drawLanding fx, at, dir, ink, k

# Whom a bank shot would hit

proc leadOf(w: World; fx: Effects; me: HeroId; aim: Point): Lead =
  ## The first enemy on the way, if the shot has bounced before.
  result = Lead()
  let def = Heroes[w.heroes[me].kind].abilities[Q]
  let p = fx.seen.units[me].p
  let way = w.bankWay(p, direction(p, aim), LeadFar, w.units[me].team, LeadBounces, def.under)
  let speed = if def.speed > 0: def.speed else: BankSpeed
  var gone: float32 = 0
  for i in 1..<way.len:
    let a = way.items[i - 1]
    let long = distance(a, way.items[i])
    let dir = direction(a, way.items[i])
    var nearest = Far
    for u in 0..<MaxHeroes + 2:
      # The heroes, the moon and the crab.
      let foe = if u == MaxHeroes: MoonPlace elif u > MaxHeroes: CrabPlace else: u
      let seen = fx.seen.units[foe]
      let isTarget = if foe == MoonPlace: w.isLooseMoon and not fx.seen.moon.isHidden
        else: seen.team != w.units[me].team and (foe == CrabPlace or fx.heroAt(foe))
      if seen.isSeen and seen.alive and isTarget:
        let soon = offset(seen.p, seen.v, (gone + distance(a, seen.p)) / speed)
        let at = relative(a, dir, soon)
        let r = seen.r + def.width / 2
        if abs(at.side) < r and at.along > 0 and at.along < long + r and at.along < nearest:
          nearest = at.along
          result.foe = foe
          result.r = seen.r
    if result.foe != Nobody:
      if i == 1 or not fx.isInPicture(fx.seen.units[result.foe].p, 0.97, 0.95): result = Lead()
      else:
        for n in 0..<i: add result.corners, way.items[n]
        add result.corners, fx.seen.units[result.foe].p
      return
    gone += long

proc drawLead(g: var Guides; fx: var Effects; w: World; me: HeroId; aim: Point; isOn: bool) =
  var now = Lead()
  if isOn: now = w.leadOf(fx, me, aim)
  if now.foe != Nobody:
    g.sure = if now.foe == g.lead.foe or g.leadK <= 0: g.sure + fx.dt else: 0
    if g.sure >= SureAfter or now.foe == g.lead.foe:
      g.lead = now
      g.left = LeadStays
  else:
    g.sure = 0
    g.left = if isOn: g.left - fx.dt else: 0'f32
  g.leadK = step(g.leadK, g.left > 0, fx.dt)
  if g.leadK > 0 and g.lead.foe != Nobody:
    let k = eased(g.leadK)
    let ink = fx.inkFor(White).light
    let last = g.lead.corners.len - 1
    let p = fx.seen.units[g.lead.foe].p
    let reach = g.lead.r + 0.42
    var way = g.lead.corners
    way.items[0] = fx.seen.units[me].p
    way.items[last] = offset(p, direction(p, way.items[last - 1]),
      min(reach, distance(p, way.items[last - 1]) * 0.8))
    drawWay fx, way, ink, k, 0.075
    let around = 2 * Pi * reach
    edge fx, circle(p, reach + 0.9 * (1 - k)), Line(ink: ink, width: 0.13 * k, least: 3.4,
      dash: around / 4, on: 0.34, dark: 0.7, rank: Aim)

func isLeading*(g: Guides): bool = g.left > 0
  ## A shot off the walls would hit somebody: it needs no other help.

# The moon

func rollWay(p, v: Point): Corners =
  ## Where the moon rolls if nobody touches it, until it is slow.
  result = Corners()
  add result, p
  let speed = v.length
  let slow = MoonDrag * MoonGlide
  var left = MoonGlide * (speed - slow * ln(1 + speed / slow))
  var at = p
  var dir = v * (1 / speed)
  for i in 0..KickBounces:
    let hit = firstHit(at, dir, left, MoonRadius)
    at = offset(at, dir, hit.d)
    add result, at
    if not hit.hit or (hit.onSolid and hit.solid.kind == Building): return
    left -= hit.d
    dir = reflected(dir, hit.normal)

proc findKick(g: var Guides; w: World; fx: Effects; me: HeroId; aim: Point): bool =
  ## Whether a blow would send the moon somewhere worth showing.
  let ball = fx.seen.units[MoonPlace]
  let p = fx.seen.units[me].p
  let team = w.units[me].team
  result = w.isLooseMoon and ball.h <= 0.5 and not fx.seen.moon.isFed and
    not fx.seen.moon.isHidden and within(p, ball.p, KickNear)
  if result:
    let dir =
      if Glove in w.heroes[me].has: direction(ball.p, aim)
      elif w.halley[me].onMoon: towardCore(ball.p, 1 - team)
      else: w.sendDir(team, p, direction(p, aim), false)
    let v = w.kicked(team, dir, KickAbility)
    result = v.length >= KickLeast
    if result:
      let way = rollWay(ball.p, v)
      let tip = way.items[way.len - 1]
      # Shown once it has pointed to the same place for a moment.
      g.stable = if distance(tip, g.tip) > 2.5: 0'f32 else: g.stable + fx.dt
      g.tip = tip
      result = g.stable >= KickStable
      if result:
        g.way = way
        g.goal = NoTeam
        for side in 0'i8..1'i8:
          if within(tip, Cores[side], CoreRadius + MoonRadius + 0.3): g.goal = side

proc drawKick(g: Guides; fx: var Effects) =
  let k = eased(g.kick)
  let isBad = g.goal != NoTeam and fx.isFriend(g.goal)
  let ink = fx.inkFor(if isBad: Foe else: White).light
  let beat = if g.goal != NoTeam and not isBad: 0.5 + 0.5 * sin(fx.now * 9) else: 0'f32
  let width = if g.goal == NoTeam: 0.66'f32 else: 0.95 + 0.2 * beat
  var way = g.way
  let last = way.len - 1
  way.items[0] = offset(way.items[0], direction(way.items[0], way.items[1]),
    min(MoonRadius + 0.3, distance(way.items[0], way.items[1]) * 0.9))
  let back = direction(way.items[last], way.items[last - 1])
  let tip = offset(way.items[last], back, -MoonRadius)
  let head = min(width * 1.5, distance(tip, way.items[last - 1]) * 0.8)
  way.items[last] = offset(tip, back, head * 0.93)
  path fx, way.items.toOpenArray(0, last), Route(ink: ink, width: width * k, dash: 1.5,
    run: 1.5 * fraction(fx.now * 4), arrows: 0.5 * k, tint: 0.3 * k, isBand: true,
    rank: Fill)
  fill fx, Area(shape: Cone, p: tip, dir: back, r: head / cos(0.62'f32), w: 0.62 * k),
    Hatch(ink: ink, wash: ink, tint: 1, rank: Aim)

# Each frame

proc draw*(g: var Guides; fx: var Effects; w: World; aim: Point; aiming: Slot;
    ready: set[Slot]; aimLine, isOn: bool) =
  ## After `fx.begin` and before the painter. `ready` are the casts that the
  ## player could make now; without `isOn` everything fades out.
  let me = fx.seen.me
  let isDown = fx.heroAt(me) and isOn and not w.over
  let shows = isDown and g.findKick(w, fx, asHero(me), aim) and ready != {}
  g.kick = step(g.kick, shows, fx.dt)
  if g.kick > 0 and g.way.len >= 2: drawKick g, fx
  let isAiming = isDown and aiming != Basic
  if isAiming: g.slot = aiming
  g.held = step(g.held, isAiming, fx.dt)
  if g.held > 0 and fx.heroAt(me):
    let isReady = g.slot in ready
    let ink = fx.inkFor(if isReady: White else: Shy).light
    drawCast fx, w, asHero(me), g.slot, aim, ink, eased(g.held), isReady
  if fx.heroAt(me):
    let q = Heroes[w.heroes[me].kind].abilities[Q]
    drawLead g, fx, w, asHero(me), aim, isDown and not isAiming and aimLine and Q in ready and
      q.aiming == Line and q.reach == Bank and distance(fx.seen.units[me].p, aim) > 1
