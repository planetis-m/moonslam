## The crab, its rope to the moon, and the ring round the moon that the rope is
## fast to. `poses` keeps a `Haul` and updates it after the moon.

import kit/geometry
import ../game/state
import ../rig/[crab, maths, springs]
import brushes, figures, moonbody

type
  Haul* = object
    body: CrabRig
    isKnown, isDug: bool
    # the rope
    isHeld, isTaut, wasRope: bool
    slack, x, z: Swing                ## how loose it is, and how far it swings aside
    off, on, jerk: float32 = 9 ## seconds since it went, came and tightened
    last: Vec3                ## where the crab last held it

const
  Radius: float32 = 0.19
  SolidFor: float32 = 3.4     ## metres before it begins to fade
  FadesAt: float32 = 10
  Stretches = 63
  RopeKind: float32 = 2       ## as rope.vert numbers them
  FadingRope: float32 = 6
  RingKind: float32 = 3
  Leaves: float32 = 0.6
  Comes: float32 = 0.34
  ShadeReach: float32 = 0.7
  ShadeSteps = [0'f32, 0.05, 0.1, 0.16, 0.23, 0.31, 0.4, 0.5, 0.61, 0.73]
  Violet = Color(0x4B429CFF)

func arch(x: float32): float32 = hump(2 * x - 1)

proc on(a, b, c: Vec3; share: float32): Vec3 =
  ## A point of the curve from `a` to `c` that `b` pulls aside.
  let left = 1 - share
  a * (left * left) + b * (2 * left * share) + c * (share * share)

proc row(v: Vec3; w: float32): Vec4 = vec(v.x, v.y, v.z, w)

proc add(fx: var Effects; a, b, c, d: Vec4; solid, pen, kind: float32) =
  for i in 0..<Stretches: print fx, Rope, [a, b, c, d, vec(solid, pen, float32(i), kind)]

proc shade(fx: var Effects; a, b, c: Vec3; reach, k: float32) =
  ## A faint line on the ground, as far as the rope is near it.
  var points = default(array[len(ShadeSteps), Point])
  var n = 0
  for i in 0..<len(ShadeSteps):
    let p = ground(on(a, b, c, ShadeSteps[i]))
    if distance(p, ground(a)) < reach * ShadeReach:
      points[n] = p
      inc n
  let ink = fx.inkFor(Violet)
  path fx, points.toOpenArray(0, n - 1), Route(ink: ink.light, width: 0.24, k: 0.42 * k, dark: 0,
    fades: true, rank: Under)

proc pull(h: var Haul; fx: var Effects; tie: Vec3) =
  let rope = h.body.rope
  let dt = fx.dt
  let pull: float32 = if h.isHeld: rope.pull else: 0
  let isTaut = pull > 0.5
  if isTaut and not h.isTaut: h.jerk = 0
  h.isTaut = isTaut
  let far = length(flat(tie - h.last))
  let aside = vec3(-rope.way.z, 0, rope.way.x)
  h.x.v += aside.x * rope.swing * 11
  h.z.v += aside.z * rope.swing * 11
  h.body.rope.swing = 0
  let pace: float32 = if isTaut: 5.2 else: 2.3
  let damp: float32 = if isTaut: 0.16 else: 0.09
  let slack = max(-0.05'f32,
    h.slack.follow(1 - min(1'f32, pull), (if isTaut: 24'f32 else: 3.2), 0.5, dt))
  let swings = vec3(h.x.follow(0, pace, damp, dt), 0, h.z.follow(0, pace, damp, dt))
  # it flies off to the moon when the crab lets go, and out from the crab when it is thrown
  let gone: float32 = if h.isHeld: 0 else: smoother(h.off / Leaves)
  let come: float32 = if h.isHeld: smoother(h.on / Comes) else: 1
  let a = vec3(mix(h.last.x, tie.x, gone), mix(h.last.y, tie.y, gone * gone),
    mix(h.last.z, tie.z, gone)) + aside * (3 * arch(gone))
  let c = a + (tie - a) * come
  let middle = (a + c) * 0.5
  let hangs = a + rope.way * max(far * 0.46, 4.5)
  let low = 0.35 + 0.1 * abs(swings.x + swings.z)
  let m = vec3(mix(middle.x, hangs.x, slack), max(0.05'f32, mix(middle.y - 0.5, low, slack)),
    mix(middle.z, hangs.z, slack)) + swings
  # how long it is, and which shares of it are solid
  var long: float32 = 0
  var ends, solid, pen = 1'f32
  var last = a
  for i in 1..24:
    let n = float32(i)
    let p = on(a, m, c, n / 24)
    let piece = length(p - last)
    let now = long + piece
    if ends == 1 and now > FadesAt + 0.3: ends = (n - (now - FadesAt - 0.3) / piece) / 24
    if solid == 1 and now > SolidFor: solid = (n - (now - SolidFor) / piece) / 24
    if pen == 1 and now > SolidFor + 1: pen = (n - (now - SolidFor - 1) / piece) / 24
    long = now
    last = p
  let first = row(a, Radius * (1 - gone * gone))
  let second = row(c, ends)
  let third = row(m, 0.022 * unit(pull) * (0.4 + 0.6 * unit(1.2 - h.jerk)))
  let fourth = vec(long, h.jerk * 70, 0.55 * max(0'f32, 1 - h.jerk * 1.6), 0.5 * unit(slack))
  add fx, first, second, third, fourth, solid, pen, RopeKind
  if fx.eye.at.y < 74: add fx, first, second, third, fourth, solid, pen, FadingRope
  let k = (1 - gone) * (1 - fx.night)
  if k > 0.02: shade fx, a, m, c, far, k

proc updateRope(h: var Haul; fx: var Effects; moon: MoonBody) =
  let held = moon.isTied and h.body.rope.on and h.body.rope.free < 0.5
  if not h.wasRope:
    h.wasRope = true
    h.isHeld = held
    h.isTaut = h.body.rope.pull > 0.5
    h.slack = swingAt(1 - min(1'f32, h.body.rope.pull))
  if held != h.isHeld:
    h.isHeld = held
    if held:
      h.on = 0
      h.slack = swingAt(0.5)
    else: h.off = 0
  h.off += fx.dt
  h.on += fx.dt
  h.jerk += fx.dt
  if held: h.last = h.body.rope.at
  if held or h.off <= Leaves:
    pull h, fx, moon.tie
    if moon.isTied:
      let far = length(fx.eye.at - moon.ring) - moon.reach
      add fx, row(moon.ring, 0.15 * unit((far - 0.4) / 1.6)), row(moon.up, moon.reach), Vec4(),
        Vec4(), 1, 1, RingKind

proc update*(h: var Haul; list: var Posed; fx: var Effects; moon: MoonBody;
    bones: var openArray[Mat4]) =
  let crab = fx.seen.units[CrabPlace]
  if not crab.isSeen: return
  var heroes = default(array[MaxHeroes, CrabHero])
  var count = 0
  for u in 0..<MaxHeroes:
    let hero = fx.seen.units[u]
    if hero.isSeen:
      heroes[count] = CrabHero(id: u + 1, team: int(hero.team), at: hero.p.at, ground: fx.heroAt(u))
      inc count
  h.isDug = not crab.alive
  let view = CrabView(dt: fx.dt, now: float64(fx.now), at: crab.p.at(crab.h),
    v: if crab.alive: crab.v.at else: Vec3(), face: crab.face.at,
    team: if crab.team == NoTeam: Neutral else: int(crab.team),
    hp: crab.hp / max(1'f32, crab.maxHp), room: fx.seen.crab.room, dug: h.isDug,
    awake: fx.seen.crab.isAwake, going: fx.seen.crab.hauls,
    stunned: Stun in crab.flags, moonBack: fx.seen.moon.phase == Back,
    moonAge: fx.seen.moon.age, tie: moon.tie, middle: true, ring: moon.ring,
    myTeam: int(fx.seen.team), night: fx.night > 0.5)
  if not h.isKnown:
    h.isKnown = true
    h.body = initCrab(CrabPlace, view)
  if h.body.update(view, heroes.toOpenArray(0, count - 1), bones):
    add list, Drawn(body: Crab, figure: Figure(group: CrabPlace + 1,
      team: fx.teamColor(crab.team), outline: true)), bones, CrabBones,
      [h.body.gaze, h.body.face, h.body.state]
  updateRope h, fx, moon

proc struck*(h: var Haul; fx: Effects; e: Event) =
  ## Somebody has hit the crab.
  if h.isKnown:
    let isDot = Dot in e.marks
    let hard = min(1.8'f32, 0.4 + e.amount / 110) * (if isDot: 0.3'f32 else: 1)
    struck h.body, CrabView(now: float64(fx.now), dug: h.isDug), e.dir.at, hard,
      isDot or e.unit < 0 or e.unit >= MaxHeroes

proc wonBy*(h: var Haul; by: int) =
  ## The hero `by` has beaten the crab for their team.
  if h.isKnown: wonBy h.body, by + 1
