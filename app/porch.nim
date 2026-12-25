## Who stands before the quiet stadium: a hero on the title and in hero select,
## the team after a match. It writes them into a `Snapshot`, as if they were in
## a match, and the picture draws them like any other.

import std/math
import kit/types
import ../core/[points, pools]
import ../game/[defs, state]
import ../gfx/camera
import ../picture/[effects, seen]
import ../picture/heroes/moss
import ../ui/scene

type
  Room* = object
    ## The window in points, and what the interface covers at its left and foot.
    width*, height*, left*, under*: float32

  Showing = object
    ## A hero and what it does.
    hero: HeroKind
    act: Act
    age, actFor: float32
    next: float32             ## seconds until the next trick
    trick: int
    sinceR: float32 = 9       ## since its R struck
    rides: bool               ## Halley: the trick takes her up on her board
    h: float32                ## how high she is then
    visit: uint16             ## a new number each time: the picture then starts afresh

  Stand* = object
    one, going: Showing
    hasOne: bool
    place: range[0..1]        ## of `one` in the snapshot: 0 and 1 in turn, so that
                              ## whoever leaves keeps its body
    since: float32 = 9        ## the hero has been chosen
    left: float32 = 9         ## since `going` began to leave
    visits: uint16
    isClose*: bool            ## hero select looks closer
    near, high: Spring
    drift: float32
    box: Rect                 ## the hero in the window
    mouse: Vec2               ## -1 to 1
    still: float32 = 9        ## seconds since it moved
    isOver: bool
    # The podium
    team: array[3, Showing]
    seats*: array[3, int8]    ## from the left
    places: array[3, Point]
    hasWon: bool
    age: float32

const
  PorchFocus* = Point(x: -1, z: 6) ## where the light of these pictures falls
  At = Point(x: -5.2, z: 12.7)
  FacesTo = Point(x: -18.6, z: 32.6)
  TitleEye = Vec3(x: -10.2, y: 1.9, z: 17.6)
  TitleTo = Vec3(x: 0, y: 3.35, z: 2.8)
  CloseEye = Vec3(x: -9.95, y: 1.75, z: 17.35)
  CloseTo = Vec3(x: -5.2, y: 1.3, z: 12.7)
  TitleFov: float32 = 42
  TitleRaise: float32 = 0.05  ## so that the feet aren't cut off, a share of the picture
  GazeFor: float32 = 4        ## after the mouse has moved
  GazeAway: float32 = 4.2     ## metres from the eye to what the hero looks at
  FallFrom: float32 = 70
  WholeFall: float32 = 1.2    ## seconds from there, as the rig falls
  FallFor: float32 = 0.3      ## what is seen of it: from the choice to the ground
  LandFor: float32 = 0.5
  CrouchFor: float32 = 0.12   ## before the jump out of the picture
  LeaveFor: float32 = 0.5     ## all of it
  LeapHigh: float32 = 10
  LeapBack: float32 = 2.5     ## behind the one who lands
  Tricks: array[5, Act] = [Attack, CastQ, Attack, CastSpace, CastR]
  HalleyTricks: array[2, Act] = [CastSpace, CastR] ## the arm that strikes holds her board
  RideFor: float32 = 4        ## seconds on her board
  RideHigh: float32 = 0.4     ## the feet above the ground
  RideBob: float32 = 0.04     ## up and down twice
  HopOnFor: float32 = 0.32
  HopOnPeak: float32 = 0.2
  HopOffFor: float32 = 0.36
  HopOffPeak: float32 = 0.15
  HedgeBehind: float32 = 1.8   ## Moss's: behind them and to both sides
  HedgeAside: float32 = 3
  # The podium
  TeamAway: float32 = 6.3     ## from the eye, and to the right of its middle, so that
  TeamAside: float32 = 1.3    ## the widest team stands clear of the gongs on both sides
  Ahead: float32 = 0.6        ## the middle one stands in front
  Beside: float32 = 0.5       ## free on both sides of the team
  Nearer: float32 = 0.6       ## arms swing toward the eye, where they look wider
  HeadRoom: float32 = 0.06    ## share of the window
  Reach: array[HeroKind, array[2, float32]] = [[1.8, 1.7], [3.4, 3.7], [1.6, 1.8], [2.6, 2.1],
    [1.5, 1.95], [1.3, 1.3], [2.1, 2.05], [1.1, 2.0], [1.9, 1.55]]
    ## The farthest that arms and tools go on the podium, cheering or slumping, in
    ## metres to the left and right in the picture. Measured from pictures; only
    ## scarves and ribbons fly beyond it.
  Close: float32 = 0.65       ## the share of it that neighbours leave each other

func ground(v: Vec3): Point = point(v.x, v.z)

func framed(eye: Eye; high, right, up: float32; room: Room): Eye =
  ## The same view drawn `high` points high, moved right and up.
  result = eye
  result.fov = 2 * arctan(tan(eye.fov * Pi / 360) * room.height / high) * 180 / Pi
  result.shiftX = right * 2 / room.width
  result.shiftY = up * 2 / room.height
  result.aspect = room.width / room.height
  result.near = 0.5

# What they do

proc start(s: var Showing; act: Act; long: float32) =
  s.act = act
  s.age = 0
  s.actFor = long

proc doTrick(s: var Showing) =
  # On the podium she has both hands free.
  let holdsBoard = s.hero == Halley and s.act == Idle
  let act = if holdsBoard: HalleyTricks[s.trick mod len(HalleyTricks)]
    else: Tricks[s.trick mod len(Tricks)]
  let slot = case act
    of CastQ: Slot.Q
    of CastSpace: Space
    of CastR: R
    else: Basic
  let def = Heroes[s.hero].abilities[slot]
  let windup = if slot == Basic: Heroes[s.hero].attack.windup else: def.windup
  start s, act, max(0.6'f32, float32(windup + def.recover) / 60 + 0.25)
  s.rides = holdsBoard and act == CastSpace
  if act == CastR: s.sinceR = -float32(windup) / 60
  s.next = 5 + float32((s.trick * 7) mod 5)
  if s.rides:
    s.actFor = RideFor
    s.next += RideFor
  inc s.trick

func high(s: Showing): float32 =
  ## Halley hops onto her board, hovers and hops off, already at rest.
  result = 0
  if s.rides and s.act == CastSpace:
    let k = min(1'f32, s.age / HopOnFor)
    let hovers = max(0'f32, s.age - HopOnFor) / (RideFor - HopOnFor)
    result = RideHigh * k + HopOnPeak * 4 * k * (1 - k) + RideBob * sin(hovers * 4 * Pi)
  elif s.rides:
    let k = min(1'f32, s.age / HopOffFor)
    result = RideHigh * (1 - k) + HopOffPeak * 4 * k * (1 - k)

proc goOn(s: var Showing; dt: float32; rests: Act) =
  s.age += dt
  s.sinceR += dt
  if s.act != rests and s.age >= s.actFor: start s, rests, 0
  s.next -= dt
  if s.next <= 0 and s.act == rests: doTrick s
  s.h = s.high

func put(seen: var Snapshot; u: int; s: Showing; team: int8; p, face: Point; h: float32;
    where = Ground) =
  ## Whole: nothing of the stadium's own unit in this place stays.
  seen.units[u] = UnitSeen(kind: HeroUnit, team: team, hero: s.hero, isSeen: true, alive: true,
    where: where, handle: Handle(index: int16(u), generation: s.visit), p: p, face: face, h: h,
    r: Heroes[s.hero].radius, size: 1, hp: 1, maxHp: 1, act: s.act, age: s.age,
    actFor: s.actFor)
  if s.rides and s.act == CastSpace: seen.units[u].look[0] = 1

func clear(seen: var Snapshot) =
  for u in 0..<MaxHeroes: seen.units[u].isSeen = false

# One hero

func standsAt(hero: HeroKind): Point =
  ## Those with much around them stand farther back.
  let face = direction(At, FacesTo)
  let back = case hero
    of Moss, Khep: 1.5'f32
    of Thump: 1.7'f32
    of Digby: 0.8'f32
    else: 0'f32
  let side = case hero
    of Khep: 0.9'f32
    of Thump: 0.3'f32
    else: 0'f32
  offset(offset(At, face, -back), point(-face.z, face.x), side)

proc show*(s: var Stand; hero: HeroKind) =
  ## Whoever stands there jumps away and `hero` lands.
  if not s.hasOne or hero != s.one.hero:
    if s.hasOne:
      if s.since >= FallFor:
        s.going = s.one
        start s.going, Land, LandFor
        s.left = 0
        s.place = 1 - s.place
      elif s.going.hero == hero:
        # Nobody is there twice: it takes the place of itself.
        s.left = LeaveFor
        s.place = 1 - s.place
      s.since = 0
    inc s.visits
    s.one = Showing(hero: hero, act: Idle, next: FallFor + 3, visit: s.visits)
    s.hasOne = true

proc putGoing(s: var Stand; dt: float32; face: Point; seen: var Snapshot) =
  ## A crouch, and a jump up and back, out of the picture.
  s.left += dt
  if s.left < LeaveFor:
    let k = max(0'f32, (s.left - CrouchFor) / (LeaveFor - CrouchFor))
    if k > 0: s.going.act = Idle
    s.going.age = s.left
    put seen, 1 - s.place, s.going, 0, offset(standsAt(s.going.hero), face, -LeapBack * k), face,
      s.going.h + LeapHigh * k

proc fill*(s: var Stand; dt: float32; seen: var Snapshot) =
  ## Moves them on. After `Views.between`, which writes the stadium.
  let face = direction(At, FacesTo)
  clear seen
  let before = s.since
  s.since += dt
  s.still += dt
  if before < FallFor and s.since >= FallFor: start s.one, Land, LandFor
  putGoing s, dt, face, seen
  goOn s.one, dt, Idle
  let k = 1 - (FallFor - s.since) / WholeFall
  if k >= 1: put seen, s.place, s.one, 0, standsAt(s.one.hero), face, s.one.h
  else: put seen, s.place, s.one, 0, standsAt(s.one.hero), face, FallFrom * (1 - k * k * k), Falling

proc point*(s: var Stand; mouse: Vec2; moved, onMenu: bool; room: Room): MaybeUnit =
  ## `mouse` is in points. The hero that it has just come over, or `Nobody`.
  result = Nobody
  if moved:
    s.mouse = vec2(mouse.x / room.width * 2 - 1, 1 - mouse.y / room.height * 2)
    s.still = 0
    let isOver = not onMenu and mouse.x > s.box.x and mouse.x < s.box.x + s.box.w and
      mouse.y > s.box.y and mouse.y < s.box.y + s.box.h
    if isOver and not s.isOver and s.since >= FallFor: result = s.place
    s.isOver = isOver

func gazer*(s: Stand): MaybeUnit =
  ## Who follows the mouse with its eyes, or `Nobody`.
  result = Nobody
  if s.still < GazeFor: result = s.place

proc gaze*(s: Stand; eye: Eye): Vec3 = eye.at + eye.rayThrough(s.mouse.x, s.mouse.y) * GazeAway
  ## What it looks at.

proc showOff*(s: Stand; fx: var Effects) =
  ## What the hero's trick leaves behind; after `fill`.
  if s.one.hero == Moss and s.one.sinceR >= 0 and s.one.sinceR < StandHedgeFor:
    let face = direction(At, FacesTo)
    let p = offset(standsAt(Moss), face, -HedgeBehind)
    let side = perpendicular(face)
    standHedge fx, offset(p, side, -HedgeAside), offset(p, side, HedgeAside), s.one.sinceR, 0

proc look*(s: var Stand; dt: float32; high: float32; isCalm: bool; room: Room): Eye =
  ## `high` is the hero's height; the picture sways a little.
  if not isCalm: s.drift += dt
  let sway = float32(smoother(min(1.0, float64(s.drift) / 8)))
  let k = float32(smoother(s.near.follow(if s.isClose: 1.0 else: 0.0, 9, float64(dt))))
  let tall = float32(s.high.follow(float64(max(2.8'f32, high)), 9, float64(dt)))
  var at = TitleEye + (CloseEye - TitleEye) * k
  var to = TitleTo + (CloseTo - TitleTo) * k
  let free = room.width - room.left
  let wide = max(free, room.width * 0.55)
  let size = min(room.height, wide / 0.55) * (1 - k) +
    min(room.height - room.under, free / 0.62) * k
  to.y += (tall / 2 - 0.05 - CloseTo.y) * k
  let closeFov = 2 * arctan(tall * 0.59 / distance(ground(CloseEye), At)) * 180 / Pi
  let fov = TitleFov + (closeFov - TitleFov) * k
  let spot = lookingAt(at, to, fov, 1).onScreen(vec3(At.x, 1.2, At.z))
  let right = room.left + free / 2 - room.width / 2 - spot.x / 2 * size
  let up = room.under * k / 2 + TitleRaise * size * (1 - k)
  at.x += 0.22 * sin(s.drift * 0.13) * sway
  at.y += 0.07 * (sin(s.drift * 0.19 + 1) - sin(1'f32)) * sway
  result = lookingAt(at, to, fov, 1).framed(size, right, up, room)
  let foot = result.onScreen(vec3(At.x, 0, At.z))
  let head = result.onScreen(vec3(At.x, high - 0.25, At.z))
  let half = (head.y - foot.y) / 4 * room.height
  s.box = rect((foot.x + 1) / 2 * room.width - half * 0.85,
    (1 - (foot.y + head.y) / 2) / 2 * room.height - half * 1.05, half * 1.7, half * 2.1)

# The team

proc openPodium*(s: var Stand; heroes: array[MaxHeroes, HeroKind]; me: MaybeUnit; team: int8;
    hasWon: bool) =
  ## The player in the middle, between the two friends.
  let first = if team == 1: MaxHeroes div 2 else: 0
  let mine = if me == Nobody: first else: int(me)
  s.seats[1] = int8(mine)
  var place = 0
  for seat in first..<first + MaxHeroes div 2:
    if seat != mine:
      s.seats[place] = int8(seat)
      place = 2
  s.hasWon = hasWon
  s.age = 0
  let eye = ground(TitleEye)
  let ahead = direction(eye, ground(TitleTo))
  let right = point(-ahead.z, ahead.x)
  for i in 0..2:
    let hero = heroes[int(s.seats[i])]
    s.team[i] = Showing(hero: hero, act: if hasWon: Win else: Lose, next: 1.2 + float32(i) * 1.7,
      trick: i)
  # Side by side; the picture is fitted to them afterwards.
  let middle = offset(offset(eye, ahead, TeamAway), right, TeamAside)
  let toLeft = (Reach[s.team[1].hero][0] + Reach[s.team[0].hero][1]) * Close
  let toRight = (Reach[s.team[1].hero][1] + Reach[s.team[2].hero][0]) * Close
  s.places[0] = offset(middle, right, -toLeft)
  s.places[1] = offset(middle, ahead, -Ahead)
  s.places[2] = offset(middle, right, toRight)

proc fillPodium*(s: var Stand; dt: float32; seen: var Snapshot) =
  clear seen
  s.age += dt
  let rests = if s.hasWon: Win else: Lose
  for i in 0..2:
    if not s.hasWon: s.team[i].next = 9 # no tricks
    goOn s.team[i], dt, rests
    put seen, i, s.team[i], 0, s.places[i], direction(s.places[i], ground(TitleEye)), 0

proc lookAtPodium*(s: Stand; heights: array[HeroKind, float32]; isCalm: bool; room: Room): Eye =
  ## As large as all three fit whole into what the interface leaves free.
  let ahead = direction(ground(TitleEye), ground(TitleTo))
  let right = point(-ahead.z, ahead.x)
  let still = lookingAt(TitleEye, TitleTo, TitleFov, 1)
  var least = Vec2(x: Far, y: Far)
  var most = Vec2(x: -Far, y: -Far)
  for i in 0..2:
    let hero = s.team[i].hero
    for side in 0..1:
      let way = (Reach[hero][side] + Beside) * (if side == 0: -1'f32 else: 1'f32)
      let p = offset(offset(s.places[i], right, way), ahead, -Nearer)
      for h in 0..1:
        let at = still.onScreen(vec3(p.x, heights[hero] * 1.1 * float32(h), p.z))
        least.x = min(least.x, at.x / 2)
        least.y = min(least.y, at.y / 2)
        most.x = max(most.x, at.x / 2)
        most.y = max(most.y, at.y / 2)
  let free = room.width - room.left
  let size = min(free / (most.x - least.x),
    (room.height * (1 - HeadRoom) - room.under) / (most.y - least.y))
  let across = room.left / 2 - size * (least.x + most.x) / 2
  let up = room.under - room.height / 2 - least.y * size
  var at = TitleEye
  if not isCalm:
    let late = 1 - min(1'f32, s.age / 0.7)
    let back = late * late * late
    let sway = min(1'f32, s.age / 8)
    at.x += 0.16 * sin(s.age * 0.13) * sway - (ahead.x * 1.5 + right.x * 1.1) * back
    at.y += 0.06 * sin(s.age * 0.19) * sway + 0.5 * back
    at.z -= (ahead.z * 1.5 + right.z * 1.1) * back
  result = lookingAt(at, TitleTo, TitleFov, 1).framed(size, across, up, room)

func foot*(s: Stand; place: int): Point = s.places[place]
