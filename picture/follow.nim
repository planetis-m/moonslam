## The camera of the match and the sky's day and night. `gfx/camera` knows how a
## picture follows, leans, shakes and flies; here is decided what it looks at:
## the player, a core that is hit, for a spectator a hero or where the most
## happens, and in the end the core that fell.
##
## ```nim
## views.between t, fx.seen
## follow.follow fx, dt, cursor    # sets `fx.focus`, `fx.eye` and `fx.night`
## fx.begin now, dt
## fx.draw
## follow.lightSky fx              # fills `follow.sky` for the renderer
## ```

import std/math
import kit/types
import ../core/points
import ../game/[arena, defs, state]
import ../gfx/[camera, lighting]
import effects

type
  Cursor* = object
    ## Where the player points, -1 to 1 rightwards and up.
    x*, y*: float32
    on*: bool                 ## false with a gamepad: the picture doesn't lean

  Follow* = object
    camera*: Camera           ## its `zoom`, `reduceMotion` and `keepTop` are settings
    watched*: MaybeUnit = Nobody ## for a spectator: whom to follow, or where most happens
    wide*: float32 = 0.3      ## how far off a spectator's tour is, 0 to 1
    shakes*: bool = true      ## the player's setting
    aim*: Point               ## the ground under the cursor
    eclipse*: float32         ## 0 to 1
    sky*: Sky                 ## for the renderer's light, after `lightSky`
    dark: Spring
    where: Where
    slammed: int8 = NoTeam    ## whose core the picture shows
    slamAge: float32
    endAge: float32 = -1      ## seconds since the last core fell
    ended: Eye                ## the camera's place then
    tour: Point
    hasTour: bool

const
  SlamLook: float32 = 1.9     ## seconds that the picture stays at a core
  CrowdNear: float32 = 14
  EndFlight: float32 = 1.1    ## seconds to the core that fell
  Slow: float32 = 1.6         ## how fast day comes back, and night falls
  Quick: float32 = 16

proc cut*(f: var Follow; to: Point) = cut f.camera, to
  ## Jumps there without travelling.

proc newFollow*(team: int8; aspect: float32; isSpectator = false): Follow =
  ## Starts above the player's core.
  result = Follow(camera: openCamera(aspect), where: Sky,
    sky: Sky(lamps: newSeqOfCap[Lamp](CrabPlace - FirstBuilding + MaxLights), shades: @[],
      eyes: newSeqOfCap[Disc](MaxHeroes)))
  result.camera.team = int(team)
  let core = if team == 1: Cores[1] else: Cores[0]
  cut result, if isSpectator: Point() else: core
  snapFar result.camera, if isSpectator: 0.3 else: 1.0

# Day and night

proc darken(f: var Follow; fx: var Effects; dt: float32) =
  ## Night comes with the moon's warning, before it falls.
  let isNight = if fx.seen.moon.phase == Up: fx.seen.moon.warned
    else: fx.seen.moon.phase != Back
  let goal = if isNight: 1.0 else: 0.0
  fx.night = unit(float32(f.dark.follow(goal, float64(if isNight: Quick else: Slow),
    float64(dt))))
  f.eclipse += ((if fx.seen.isEclipsed: 1'f32 else: 0'f32) - f.eclipse) * (1 - exp(-dt * 5))

proc lightSky*(f: var Follow; fx: Effects) =
  ## Its lists keep their room from frame to frame.
  let moon = fx.seen.units[MoonPlace]
  f.sky.now = float64(fx.now)
  f.sky.dt = float64(fx.dt)
  f.sky.team = int(fx.seen.team)
  f.sky.night = float64(fx.night)
  f.sky.eclipse = float64(f.eclipse)
  f.sky.focus = fx.focus
  f.sky.far = f.camera.far
  f.sky.moon = MoonAt(p: moon.p, h: float64(moon.h))
  f.sky.moonShines = fx.seen.moon.phase in {Play, Slam} and
    not fx.seen.isEclipsed
  shrink f.sky.lamps, 0
  shrink f.sky.eyes, 0
  for u in FirstBuilding..<CrabPlace:
    let isCore = fx.seen.units[u].kind == CoreUnit
    add f.sky.lamps, Lamp(kind: if isCore: Core else: Lighthouse,
      p: fx.seen.units[u].p, alive: fx.seen.units[u].alive)
  if fx.seen.me != Nobody:
    for u in 0..<MaxHeroes:
      if fx.heroAt(u) and fx.isFriend(fx.seen.units[u].team):
        add f.sky.eyes, Disc(p: fx.seen.units[u].p, radius: float64(SightDark))
  for i in 0..<fx.seen.lights.len:
    add f.sky.lamps, Lamp(kind: Carried, p: fx.seen.lights.items[i].p,
      radius: float64(fx.seen.lights.items[i].r))

# What the picture shows

proc seeSlam(f: var Follow; fx: Effects; dt: float32) =
  ## A core that is hit takes the picture for a while.
  if fx.seen.moon.phase != Slam:
    f.slammed = NoTeam
    f.slamAge = 0
    return
  let side = if fx.seen.units[MoonPlace].p.x > 0: 1'i8 else: 0'i8
  if f.slamAge == 0:
    f.slammed = side
    if not (f.camera.reduceMotion and f.camera.wantFar > 0.5): visit f.camera, Cores[side]
  f.slamAge += dt
  if f.slamAge > SlamLook: f.slammed = NoTeam

func fellOf(fx: Effects): int8 =
  ## Whose core has no window left.
  result = NoTeam
  for team in 0'i8..1'i8:
    let core = FirstBuilding + int(team) * BuildingsEach
    if fx.seen.units[core].kind == CoreUnit and fx.seen.units[core].isSeen and
        not fx.seen.units[core].alive: result = team

proc aimAt(f: var Follow; fx: Effects; dt: float32; p: Point; h: float32; hasCursor: bool;
    showsMoon: bool) =
  let moon = fx.seen.units[MoonPlace]
  update f.camera, float64(dt), p, float64(h), f.aim, hasCursor,
    MoonAt(p: moon.p, h: if fx.seen.moon.phase == Play: float64(moon.h) else: 0),
    showsMoon and moon.isSeen and fx.seen.moon.phase in {MoonPhase.Drop, Play}

proc followHero(f: var Follow; fx: Effects; dt: float32; u: UnitId; cursor: Cursor) =
  ## From the sky the whole field shows.
  let hero = fx.seen.units[u]
  if hero.where != f.where:
    f.where = hero.where
    if hero.where == Falling: cut f, hero.p
  let isUp = hero.where == Sky
  if f.slammed != NoTeam:
    f.camera.wantFar = 0
    aimAt f, fx, dt, Cores[f.slammed], 0, false, false
  else:
    f.camera.wantFar = if isUp: 1 else: 0
    # Through a tunnel it goes along, and up for a view of the whole way.
    f.camera.trip = float64(hero.trip)
    aimAt f, fx, dt, if isUp: f.camera.on else: hero.p,
      if hero.where == Ground: hero.h else: 0'f32, cursor.on and not isUp, not isUp

proc watch(f: var Follow; fx: Effects; dt: float32) =
  ## Drifts to where the most heroes meet, and to the moon.
  var sum = Point()
  var all: float32 = 0
  if fx.seen.moon.phase in {MoonPhase.Drop, Play, Slam}:
    sum = fx.seen.units[MoonPlace].p * 5
    all = 5
  for u in 0..<MaxHeroes:
    if fx.heroAt(u):
      var near: float32 = 1
      for v in 0..<MaxHeroes:
        if fx.heroAt(v) and fx.seen.units[v].team != fx.seen.units[u].team and
            within(fx.seen.units[u].p, fx.seen.units[v].p, CrowdNear): near += 2
      sum += fx.seen.units[u].p * (near * near)
      all += near * near
  var goal = Point()
  if all > 0: goal = point(sum.x / all * 0.85, sum.z / all * 0.6)
  if not f.hasTour: f.tour = goal
  f.hasTour = true
  f.tour = lerp(f.tour, goal, 1 - exp(-dt * 0.5))
  f.camera.wantFar = float64(f.wide)
  aimAt f, fx, dt, f.tour, 0, false, false

proc blended(a, b: Eye; t: float32): Eye =
  ## `a` on its way to `b`.
  let back = a.back + (b.back - a.back) * t
  result = lookingAt(a.at + (b.at - a.at) * t, a.at + (b.at - a.at) * t - back,
    blend(a.fov, b.fov, t), a.aspect)

proc watchEnd(f: var Follow; fx: var Effects; dt: float32; loser: int8) =
  ## Flies low to the core that fell, then slowly back and up.
  if f.endAge < 0:
    f.endAge = 0
    f.ended = f.camera.eye
  f.endAge += dt
  let core = Cores[loser]
  let inward: float32 = if loser == 1: -1 else: 1
  let side: float32 = if fx.seen.team == 1: -1 else: 1
  let back = if f.camera.reduceMotion: 0'f32 else: smooth((f.endAge - 1.5) / 6)
  let at = vec3(core.x + inward * (17 + 16 * back), 8 + 15 * back, core.z + side * (15 + 9 * back))
  let goal = vec3(core.x + inward * 3 * back, 3.5 - 2 * back, core.z)
  f.camera.wantFar = 0
  aimAt f, fx, dt, core, 0, false, false
  let close = smooth(f.endAge / EndFlight)
  fx.eye = f.ended.blended(lookingAt(at, goal, 38, f.camera.eye.aspect), close)
  fx.focus = if close > 0.5: core else: f.camera.focus

proc follow*(f: var Follow; fx: var Effects; dt: float32; cursor = Cursor()) =
  ## Once a frame, after `between` and before `begin`, which forgets the shakes.
  if fx.shook > 0: shake f.camera, float64(fx.shook) * (if f.shakes: 1.0 else: 0.2)
  f.camera.trip = -1
  darken f, fx, dt
  seeSlam f, fx, dt
  let loser = fx.fellOf
  if loser != NoTeam:
    watchEnd f, fx, dt, loser
    return
  f.endAge = -1
  if cursor.on: f.aim = f.camera.pick(cursor.x, cursor.y)
  let me = fx.seen.me
  if me != Nobody:
    f.hasTour = false
    followHero f, fx, dt, me, cursor
  elif f.watched != Nobody and fx.seen.units[f.watched].isSeen:
    f.hasTour = false
    followHero f, fx, dt, f.watched, Cursor()
  else: watch f, fx, dt
  fx.eye = f.camera.eye
  fx.focus = f.camera.focus
