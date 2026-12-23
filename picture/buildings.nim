## The cores and lighthouses: they look around, shut their windows before the
## moon and sway when it hits. A core loses a side with each of its first two
## windows; with the last one it flies off, burning.
##
## ```nim
## buildings.hear views.now.events               # after each tick
## buildings.update fx                           # after `fx.begin`, before `fx.draw`
## buildings.draw stage, r, fx                   # between the renderer's `begin` and `finish`
## ```
##
## Everything is worked out in the building's own space: from its foot, turned
## as the player's team looks at the stadium.

import std/math
import kit/[ddcore, types]
import ../core/[points, pools]
import ../game/[arena, defs, state]
import ../rig/springs
import ../gfx/renderer
import brushes, stage

const Petals = 10            ## the shutters and windows of a core

type
  CoreBone {.pure.} = enum
    ## In the model's order.
    Place, Foot, Body, Crown, Gear, Mast, Head, Lid, RingA, RingB, Petal0, Petal1, Petal2,
    Petal3, Petal4, Petal5, Petal6, Petal7, Petal8, Petal9, Flame, Jet, Wall7, Roof7, Wall8,
    Roof8, Wall9, Roof9, Wall0, Roof0, Wall1, Roof1, Wall2, Roof2, Pier, Ruin0, Ruin1

  TowerBone {.pure.} = enum
    ## In the model's order.
    Foot, DrumA, DrumB, DrumC, DrumD, Deck, Head, Lid, Crest, Brick0, Brick1, Brick2, Brick3,
    Brick4, Brick5, Brick6, Flame

  Mood {.pure.} = enum
    Calm, Watch, Afraid, Cheer, Gone

  Manner = object
    ## How a mood shows: how far the lid is down, the brows and eyelids, the
    ## pupils, and how fast it turns.
    hat, brow, lid, low, smile, pupil, pace: float32

  Loose = object
    ## A part that has come off. It turns over until it lies flat, and is
    ## cleared away.
    isOff: bool
    start: Mat4
    p, axis: Vec3             ## its middle at the start, and what it turns about
    normal: Vec3              ## of the side that ends up on top
    way: Point                ## how far it flies
    since, up, angle, lands: float32

  Tower = object
    p: Point
    seed: float32
    bones: array[TowerBone, Mat4]
    face: Face

  Face = object
    ## The lamp at the top: where it looks, and how. All but the springs and
    ## times are eased.
    now: Manner
    yaw, swayX, swayZ, press: Swing
    want, gaze, wince: float32
    looksAt, blinkAt, happyAt, flinchAt: float32 = -9

  Core = object
    p: Point
    seed: float32
    isKnown: bool
    windows: int
    face: Face
    bones: array[CoreBone, Mat4]
    numbers: array[11, Vec4]
    brokeAt: array[3, float32] = [Far, Far, Far] ## when each window went
    parts: array[CoreBone, Loose]
    petals: array[Petals, Swing]
    lean, mast: Swing
    isShut: bool
    shutAt, scaredAt, flungAt, rattleAt: float32 = -9
    wheel, rings, pace, flash, crumbs: float32
    trail: int32

  Buildings* = object
    cores: array[2, Core]
    towers: array[2, array[2, Tower]]
    slammed: int8 = NoTeam    ## whose core, since the last frame
    slamDir: Point            ## from the moon to the core
    knockAt: Point            ## where the moon has met a wall
    knock: float32            ## and how fast

const
  Manners: array[Mood, Manner] = [
    Manner(hat: 0.8, lid: 0.1, pupil: 1, pace: 3.6),
    Manner(hat: 1, brow: 0.45, lid: 0.3, pupil: 0.85, pace: 8),
    Manner(hat: 1.2, brow: -1, lid: 0.26, pupil: 0.48, pace: 12),
    Manner(hat: 1.05, brow: -0.3, low: 0.3, smile: 1, pupil: 1.3, pace: 5),
    Manner(hat: 1.25, brow: -0.6, lid: 0.1, pupil: 0.4, pace: 9)]
  CoreEye: float32 = 7.4
  TowerEye: float32 = 6.6
  Middle: float32 = 4.2       ## what the flying core turns about
  LooseAt: float32 = 0.24     ## seconds after the last window: it lifts off,
  WallAt: float32 = 0.81      ## goes through the stands,
  OutAt: float32 = 1.45       ## is outside,
  TopAt: float32 = 1.9        ## at its highest,
  FlightFor*: float32 = 3.5   ## and gone
  SideOf: array[Petals, int] = [1, 1, 1, 2, 2, 2, 2, 0, 0, 0]
  RankIn: array[Petals, int] = [0, 1, 2, 0, 1, 2, 3, 0, 1, 2]
  Walled: array[6, int] = [7, 8, 9, 0, 1, 2] ## petals whose walls can break off
  TornAt: array[6, float32] = [0.83, 0.98, 1.14, 1.3, 0.9, 1.11]
  RoofTilt: float32 = 0.5917
  RoofY: float32 = 3.685
  RoofOut: float32 = 1.936
  Open: float32 = 3.86        ## how far a shutter is folded down
  Leaning: float32 = 0.25
  LeanAt: float32 = 0.66
  LieFor: float32 = 6.5
  Falls: float32 = 27
  Levels: array[5, float32] = [0.5, 1.72, 2.86, 3.94, 4.9] ## where the drums begin
  DrumSway: array[4, float32] = [0.5, 0.85, 1.1, 1.2]
  BrickDrum: array[7, int] = [0, 1, 3, 0, 2, 2, 1]
  Honey = Color(0xF0CF98FF'u32)
  Brass = Color(0xF6BD2EFF'u32)
  Lamplight = Color(0xFFB52EFF'u32)
  Window = Color(0xFFD45AFF'u32)
  Glowing = Color(0xFFF3C4FF'u32)
  DustLight = Color(0xF3DFB8FF'u32)
  DustDark = Color(0xB58AC0FF'u32)
  Smoky = Color(0xF6DFAEFF'u32)
  SmokyDark = Color(0x8A63A8FF'u32)
  Skyward = Vec3(x: 0, y: 1, z: 0)
  Nowhere = Mat4(m: [[0'f32, 0, 0, 0], [0'f32, 0, 0, 0], [0'f32, 0, 0, 0], [0'f32, 0, 0, 1]])
    ## Hides a part.

# Places

func hump(t: float32): float32 =
  ## Up and down again within 0 .. 1.
  if t <= 0 or t >= 1: 0'f32 else: 16 * t * t * (1 - t) * (1 - t)

func column(m: Mat4; i: int): Vec3 = Vec3(x: m.m[i][0], y: m.m[i][1], z: m.m[i][2])

proc applied(m: Mat4; p: Vec3): Vec3 =
  let there = m.moved(p.x, p.y, p.z)
  result = there.column(3)

proc turnedBy(m: Mat4; v: Vec3): Vec3 =
  upright(m.column(0) * v.x + m.column(1) * v.y + m.column(2) * v.z)

proc about(p, axis: Vec3; angle: float32): Mat4 =
  ## A turn around `p`.
  let turn = spun(axis, angle)
  result = turn.moved(-p.x, -p.y, -p.z)
  result.m[3][0] += p.x
  result.m[3][1] += p.y
  result.m[3][2] += p.z

func facing(fx: Effects): float32 = (if fx.seen.team == 1: -1'f32 else: 1'f32)
  ## A building is turned around for team 1: x and z change their sign.

func petalAngle(i: int): float32 = degrees(float32(18 + i * 36))

proc around(i: int; y, r: float32): Vec3 =
  let angle = petalAngle(i)
  result = vec3(sin(angle) * r, y, cos(angle) * r)

proc roofNormal(i: int): Vec3 =
  let angle = petalAngle(i)
  result = vec3(sin(angle) * sin(RoofTilt), cos(RoofTilt), cos(angle) * sin(RoofTilt))

proc hinge(i: int): Vec3 =
  ## Where a shutter turns.
  around(i, RoofY - 1.34 * sin(RoofTilt) + 0.08 * cos(RoofTilt),
    RoofOut + 1.34 * cos(RoofTilt) + 0.08 * sin(RoofTilt))

func petal(i: int): CoreBone = CoreBone(ord(Petal0) + i)
func wall(i: int): CoreBone = CoreBone(ord(Wall7) + (i + 3) mod Petals * 2)
func roof(i: int): CoreBone = CoreBone(ord(Roof7) + (i + 3) mod Petals * 2)

# The flight of a broken core

func risen(t, over: float32): float32 =
  ## Distance at a speed that rises to 1 within `over`.
  if t <= 0: result = 0
  elif t >= over: result = t - over / 2
  else:
    let n = t / over
    result = t * n * n * n * (1 - n / 2)

proc middleAt(way, t: float32): Vec3 =
  let late = max(0'f32, t - 0.5)
  result = vec3(way * 31 * risen(t - 0.08, 1.05),
    Middle + 14 * risen(t - 0.16, 0.6) + 24 * risen(t - 0.72, 0.6) - 13.5 * late * late,
    way * 3.2 * risen(t - 0.7, 0.8))

proc flightAt(way, t: float32): Mat4 =
  ## From where it stood; `way` is the sign of the x that it flies to.
  let p = middleAt(way, t)
  let long = 1 - 0.1 * smooth(t / 0.12) * (1 - smooth((t - 0.12) / 0.3)) +
    0.07 * smooth((t - 0.2) / 0.25) * (1 - smooth((t - 0.5) / 0.6))
  let size = 1 - smooth((t - FlightFor - 0.04) / 0.22)
  let wide = size / sqrt(long)
  result = spun(vec3(0, 0, -way), 2.6 * risen(t, 0.8) + 2.1 * risen(t - 0.74, 0.5)) *
    spun(vec3(way, 0, 0), 0.5 * sin(1.7 * risen(t - 0.7, 0.8))) *
    spun(Skyward, 1.1 * risen(t - 0.3, 1) * way)
  result = result.scaled(wide, long * size, wide).moved(0, -Middle, 0)
  result.m[3][0] += p.x
  result.m[3][1] += p.y
  result.m[3][2] += p.z

func outward(team: int8): float32 = (if team == 1: 1'f32 else: -1'f32)

proc flyingCore*(team: int8; t: float32): Vec3 =
  ## Its middle, `t` seconds after its last window broke: for the camera and
  ## the crowd.
  let p = middleAt(outward(team), t)
  result = vec3(Cores[team].x + p.x, p.y, Cores[team].z + p.z)

func burning(t: float32): float32 =
  let ends = FlightFor - 0.45
  result = smooth(t / 0.1) * (1 - smooth((t - ends) / 0.3)) *
    (1 - 0.6 * smooth((t - TopAt) / (ends - TopAt)) * (0.5 + 0.5 * sin(t * 38) * sin(t * 23)))

# The lamp

func moonPlace(fx: Effects): Point = fx.seen.units[MoonPlace].p

func isThreat(fx: Effects; p: Point; near, far: float32): bool =
  ## Whether the moon is `near`, or comes from up to `far` away.
  let to = p - fx.moonPlace
  let dist = to.length
  let v = fx.seen.units[MoonPlace].v
  let comes = v.dot(normalized(to))
  let misses = abs(v.dot(perpendicular(normalized(to))))
  result = fx.seen.moon.phase == Play and not fx.seen.moon.isHidden and (dist < near or
    (dist < far and comes > 3 and misses < comes * 0.6))

func nearestFoe(fx: Effects; p: Point; team: int8): UnitId =
  result = Nobody
  var least: float32 = 22
  for u in 0..<MaxHeroes:
    if fx.heroAt(u) and fx.seen.units[u].team != team and
        within(fx.seen.units[u].p, p, least):
      least = distance(fx.seen.units[u].p, p)
      result = u

func blow(f: var Face; dir: Point; strength, now: float32) =
  f.swayX.v += dir.x * strength * 0.22
  f.swayZ.v += dir.z * strength * 0.22
  f.press.v -= strength * 0.16
  f.flinchAt = now

proc think(f: var Face; fx: var Effects; p: Point; team: int8; broken: float32; isGone: bool) =
  ## What it looks at, and with what face.
  let way = fx.facing
  let foe = fx.nearestFoe(p, team)
  let isLost = not fx.seen.units[coreOf(team)].alive
  let hasWon = not fx.seen.units[coreOf(1 - team)].alive
  var mood = Calm
  if isGone: mood = Gone
  elif hasWon or fx.now - f.happyAt < 2.4: mood = Cheer
  elif isLost or fx.isThreat(p, 8, 17): mood = Afraid
  elif foe != Nobody: mood = Watch
  if mood == Watch: f.want = heading((fx.seen.units[foe].p - p) * way)
  elif mood == Afraid and not isLost: f.want = heading((fx.moonPlace - p) * way)
  elif fx.now > f.looksAt and not isGone:
    f.looksAt = fx.now + 2 + 3.4 * fx.roll
    # Mostly to the middle of the stadium, as the camera sees it.
    f.want = arctan2(way * (if team == 0: 1'f32 else: -1'f32), 0.8)
    if mood != Cheer: f.want += (fx.roll - 0.5) * (if fx.roll < 0.3: 3.4'f32 else: 1.7'f32)
  let to = Manners[mood]
  let dt = fx.dt
  let off = angleDelta(f.yaw.x, f.want)
  f.yaw.follow f.yaw.x + off, to.pace, if mood == Afraid: 0.75'f32 else: 1'f32, dt
  f.gaze = toward(f.gaze, clamp(off, -0.75, 0.75), 24, dt)
  if fx.now > f.blinkAt + 0.24: f.blinkAt = fx.now + 1.4 + 4 * fx.roll
  f.wince = toward(f.wince, if fx.now - f.flinchAt < 0.12: 0.8'f32 else: 0'f32, 20, dt)
  let tired = if mood == Calm: unit((broken - 0.5) * 2) else: 0'f32
  f.now.hat = toward(f.now.hat, to.hat - 0.14 * tired, 11, dt)
  f.now.brow = toward(f.now.brow, to.brow - 0.8 * tired, 11, dt)
  f.now.lid = toward(f.now.lid, to.lid + 0.1 * tired, 11, dt)
  f.now.low = toward(f.now.low, to.low, 11, dt)
  f.now.smile = toward(f.now.smile, to.smile, 9, dt)
  f.now.pupil = toward(f.now.pupil, to.pupil, 13, dt)

func shutBy(f: Face; now: float32): float32 =
  ## How far a blink or a blow has closed its eye.
  max(hump((now - f.blinkAt) / 0.24), unit(f.wince))

func hat(f: Face; now: float32): float32 =
  ## How far its lid is turned.
  1 - min(1.24'f32, f.now.hat * (1 - 0.92 * f.shutBy(now)))

func numbers(f: Face; now, light, broken, fire: float32): array[3, Vec4] =
  ## What the shader draws the lamp's face from.
  let shut = f.shutBy(now)
  result = [vec(f.gaze, 0.3, max(0.12'f32, f.now.pupil), 0),
    vec(light, 0, blend(f.now.lid, 1, shut), f.now.low + 0.3 * shut),
    vec(f.now.brow, broken, f.now.smile, fire)]

# Parts that come off

proc comeOff(part: var Loose; place: Mat4; middle, normal: Vec3; way: Point; up, now: float32) =
  ## From `place` to the ground. `middle` and `normal` are the part's own.
  let p = place.applied(middle)
  let n = place.turnedBy(normal)
  var axis = cross(n, Skyward)
  if dot(axis, axis) < 0.01: axis = (perpendicular(normalized(way))).at
  part = Loose(isOff: true, start: place.moved(middle.x, middle.y, middle.z), p: p,
    axis: upright(axis), normal: n, way: way, since: now, up: up,
    angle: arccos(clamp(n.y, -1, 1)) + Pi * 2 * floor(1.5 + fraction(now * 7.3 + p.x)),
    lands: (up + sqrt(up * up + 2 * Falls * max(0'f32, p.y))) / Falls)

func heightAt(part: Loose; t: float32): float32 =
  ## Above the ground, with two bounces.
  if t < part.lands: result = part.p.y + part.up * t - Falls / 2 * t * t
  else:
    var speed = (Falls * part.lands - part.up) * 0.3
    var since = t - part.lands
    if since > 2 * speed / Falls:
      since -= 2 * speed / Falls
      speed *= 0.3
    result = max(0'f32, speed * since - Falls / 2 * since * since)

proc placeOf(part: var Loose; now: float32): Mat4 =
  let t = now - part.since
  let size = 1 - smooth((t - LieFor) / 0.6)
  if size <= 0: part.isOff = false
  if part.isOff:
    let done = arrived(t / (part.lands * 1.33))
    let turn = spun(part.axis, part.angle * done)
    # Its edge is farther from its middle than its flat side.
    let flat = abs(turn.turnedBy(part.normal).y)
    let low = 0.17 * flat + 0.9 * sqrt(max(0'f32, 1 - flat * flat))
    var from0 = part.start
    from0.m[3] = [0'f32, 0, 0, 1]
    result = turn * from0
    result = result.scaled(size, size, size)
    result.m[3] = [part.p.x + part.way.x * done, max(low, part.heightAt(t)) * size,
      part.p.z + part.way.z * done, 1'f32]
  else: result = Nowhere

proc put(c: var Core; bone: CoreBone; middle: Vec3; place: Mat4; now: float32) =
  ## At `place`, or where it has fallen.
  if c.parts[bone].isOff or c.parts[bone].since > 0:
    let there = c.parts[bone].placeOf(now)
    c.bones[bone] = there.moved(-middle.x, -middle.y, -middle.z)
  else: c.bones[bone] = place

proc middleOf(bone: CoreBone): Vec3 =
  ## Of a part that can come off.
  case bone
  of Petal0..Petal9: result = hinge(ord(bone) - ord(Petal0))
  of Gear: result = vec3(0, 4.4, 0)
  of RingB: result = vec3(0, CoreEye, 0)
  of Pier: result = vec3(0, 3.2, 2.5)
  of Wall7, Wall8, Wall9, Wall0, Wall1, Wall2:
    result = around((ord(bone) - ord(Wall7)) div 2 + 7, 1.8, 2.5)
  else: result = around((ord(bone) - ord(Roof7)) div 2 + 7, RoofY, RoofOut)

# A core breaks

func sideAt(team: int8; way: float32; nth: int): int =
  ## The side that goes with window `nth`: first the one towards the middle.
  if nth < 2 and (team == 1) != (way > 0): 1 - nth else: nth

func windowAt(c: Core; team: int8; way: float32; i: int): float32 =
  ## When window `i` of the ten breaks.
  var nth = 0
  while sideAt(team, way, nth) != SideOf[i]: inc nth
  result = c.brokeAt[nth] + float32(RankIn[i]) * (if nth < 2: 0.05'f32 else: 0.15'f32)

proc throwPart(c: var Core; fx: var Effects; bone: CoreBone; normal: Vec3; dir: Point;
    far, up: float32) =
  c.parts[bone].comeOff c.bones[bone], middleOf(bone), normal,
    rotated(dir, (fx.roll - 0.5) * 0.6) * (far * (0.8 + 0.5 * fx.roll)), up * (0.8 + 0.4 * fx.roll),
    fx.now

proc breakSide(c: var Core; fx: var Effects; team: int8; nth: int) =
  ## Walls, roof and shutters of a side fall off, but never towards the moon.
  let way = fx.facing
  let side = sideAt(team, way, nth)
  let moon = normalized((fx.moonPlace - c.p) * way)
  var middle = Point()
  for i in 0..<Petals:
    if SideOf[i] == side:
      var dir = headingDir(petalAngle(i))
      let off = angleDelta(heading(moon), heading(dir))
      if abs(off) < 1.05: dir = headingDir(heading(moon) + (if off < 0: -1.05'f32 else: 1.05'f32))
      middle += dir
      c.throwPart fx, wall(i), around(i, 0, 1), dir, 2.4, 4.5
      c.throwPart fx, roof(i), roofNormal(i), dir, 4.2, 9
      c.throwPart fx, petal(i), roofNormal(i), dir, 5.2, 8
  if nth == 1: c.throwPart fx, Pier, vec3(0, 0, 1), normalized(middle), 3, 6.5
  c.rattleAt = fx.now
  let dir = normalized(middle) * way
  let voice = fixedVoice(1.5)
  fx.throw voice, Throw(p: offset(c.p, dir, 2.2), count: 16, color: Honey, size: 0.55, speed: 7,
    up: 8, radius: 1.6)
  fx.spray voice, Spray(kind: Dust, at: offset(c.p, dir, 1.8).at(0.8), count: 16,
    color: DustLight, second: DustDark, size: 1.2, speed: 7, up: 2, life: 0.9, radius: 1.6,
    dir: dir.at(0.8), spread: 1)

proc shatter(c: Core; fx: var Effects; i: int) =
  ## One of the ten windows.
  let dir = headingDir(petalAngle(i)) * fx.facing
  let p = offset(c.p, dir, 2.1)
  let voice = fixedVoice(1)
  fx.flash voice, p.at(3.9), 2.6, Window
  fx.spray voice, Spray(kind: Shard, at: p.at(3.8), count: 14, color: Glowing,
    second: Lamplight, size: 0.36, speed: 8, up: 4, life: 0.7, dir: dir.at(0.9), spread: 0.7)

proc breakUp(c: var Core; fx: var Effects; team: int8) =
  ## Follows the windows that are left.
  let left = int(fx.seen.units[coreOf(team)].hp + 0.5)
  let isShown = c.isKnown
  if not c.isKnown or left > c.windows:
    # The first look at it, or a new match.
    c = Core(p: Cores[team], seed: float32(team) * 5 + 3, isKnown: true, windows: int(CoreWindows),
      pace: 1, face: Face(now: Manners[Mood.Calm], yaw: Swing(x: arctan2(fx.facing *
        (if team == 0: 1'f32 else: -1'f32), 0.8))))
    for i in 0..<Petals: c.petals[i].x = Open
  while c.windows > left:
    let nth = int(CoreWindows) - c.windows
    dec c.windows
    c.brokeAt[nth] = if isShown: fx.now else: -99'f32
    if isShown and nth < 2: c.breakSide fx, team, nth
    elif nth < 2:
      for i in 0..<Petals:
        if SideOf[i] == sideAt(team, fx.facing, nth):
          for bone in [wall(i), roof(i), petal(i)]: c.parts[bone].since = 1e-6
      if nth == 1: c.parts[Pier].since = 1e-6
  for i in 0..<Petals:
    if fx.isAt(fx.now, c.windowAt(team, fx.facing, i)): c.shatter fx, i

proc moveShutters(c: var Core; fx: var Effects; team: int8; brokenFor: float32) =
  ## They fall shut from the moon's side on; when it has gone, one peeps out.
  let now = fx.now
  let moon = heading((fx.moonPlace - c.p) * fx.facing)
  let isFree = now - c.flungAt > 1.7
  let isScared = brokenFor < 0 and isFree and (fx.isThreat(c.p, 8.5, 30) or
    (fx.seen.moon.isFed and fx.seen.moon.side == team))
  if isScared: c.scaredAt = now
  let isShut = isScared or (c.isShut and now - c.scaredAt < 1.5 and isFree)
  if isShut != c.isShut:
    c.isShut = isShut
    c.shutAt = now
  for i in 0..<Petals:
    let off = abs(angleDelta(petalAngle(i), moon))
    let late = now - c.shutAt < off / Pi * (if isShut: 0.3'f32 else: 0.5'f32) and isFree
    var goal = if isShut == late: Open else: 0'f32
    if isShut and not isScared and now - c.scaredAt > 0.55 and off < 0.32: goal = 0.75
    if brokenFor >= 0: goal = 1.9 + 0.7 * sin(now * 17 + float32(i) * 2.4)
    c.petals[i].follow goal, if brokenFor >= 0: 24'f32 elif goal == 0: 17'f32 else: 11'f32,
      if goal == 0: 0.62'f32 else: 0.42'f32, fx.dt
    if c.petals[i].x < -0.04: c.petals[i] = Swing(x: -0.04, v: abs(c.petals[i].v) * 0.3)

# A core flies off

proc burn(c: var Core; fx: var Effects; t: float32; at, speed: Vec3) =
  ## Fire and smoke behind it.
  let voice = fixedVoice(1)
  let back = upright(speed) * -1'f32
  if t < LooseAt or t > FlightFor - 0.2: c.trail = 0
  else:
    if c.trail == 0: c.trail = fx.ribbon(voice, 1.5, 0.5, Lamplight, Glowing)
    fx.push c.trail, at
    c.crumbs += fx.dt * 20
    while c.crumbs > 1:
      c.crumbs -= 1
      fx.spray voice, Spray(kind: Spark, at: at, count: 2, color: Glowing, second: Lamplight,
        size: 0.45, speed: 7, dir: back, spread: 0.55, life: 0.7)
      if fx.roll < 0.6:
        fx.spray voice, Spray(kind: Smoke, at: at + back * 3.2, count: 1, color: Smoky,
          second: SmokyDark, size: 1.2, speed: 1.2, up: 0.6, life: 0.95)

proc leave(c: var Core; fx: var Effects; t: float32) =
  ## What flies around as it lifts off and goes through the stands.
  let voice = fixedVoice(3)
  if fx.isAt(t, LooseAt):
    fx.throw voice, Throw(p: c.p, count: 22, color: Honey, size: 0.5, speed: 9, up: 9, radius: 2.4)
    fx.spray voice, Spray(kind: Dust, at: c.p.at(0.6), count: 16, color: DustLight,
      second: DustDark, size: 1.3, speed: 9, up: 2, life: 0.9, radius: 2)
    fx.flash voice, c.p.at(1.5), 6, Window, 0.3
  if fx.isAt(t, WallAt):
    let p = flyingCore(if c.p.x > 0: 1'i8 else: 0'i8, t)
    fx.spray voice, Spray(kind: Shard, at: p, count: 24, color: Glowing, second: Brass,
      size: 0.5, speed: 13, up: 5, life: 0.9, dir: vec3(-c.p.x, 0, 0), spread: 1.2)
    fx.flash voice, p, 7, Brass, 0.3

func tornPart(i: int): CoreBone =
  ## What the flying core loses.
  case i
  of 0: result = Petal5
  of 1: result = Petal3
  of 2: result = Petal6
  of 3: result = Petal4
  of 4: result = Gear
  else: result = RingB

proc lose(c: var Core; fx: var Effects; t: float32; speed: Vec3) =
  for i in 0..<TornAt.len:
    if fx.isAt(t, TornAt[i]):
      let bone = tornPart(i)
      let normal = if bone == Gear or bone == RingB: Skyward else:
        roofNormal(ord(bone) - ord(Petal0))
      c.throwPart fx, bone, normal, normalized(ground(speed)), 9, 7

# How they stand

proc into(place: Mat4; p, eye: Vec3): Vec3 =
  ## The way to `eye` as seen from `p` along the axes of `place`.
  let d = eye - p
  result = upright(vec3(dot(place.column(0), d), dot(place.column(1), d),
    dot(place.column(2), d)))

proc pose(c: var Core; fx: var Effects; team: int8) =
  let now = fx.now
  let dt = fx.dt
  let way = fx.facing
  let brokenFor = if c.windows > 0: -1'f32 else: now - c.brokeAt[2]
  let flies = brokenFor >= 0 and brokenFor < FlightFor + 0.3
  let isGone = brokenFor >= FlightFor + 0.3
  let broken = 1 - float32(c.windows) / float32(CoreWindows)
  c.face.think fx, c.p, team, broken, brokenFor >= 0
  c.moveShutters fx, team, brokenFor
  let scare: float32 = if c.isShut: 1 else: 0
  let swayX = c.face.swayX.x * way
  let swayZ = c.face.swayZ.x * way
  c.face.swayX.follow 0, 17, 0.12, dt
  c.face.swayZ.follow 0, 17, 0.12, dt
  c.face.press.follow if brokenFor < 0: -0.05 * scare else: 0'f32, 19, 0.26, dt
  c.mast.follow 0, 23, 0.1, dt
  c.lean.follow if c.brokeAt[1] < Far: Leaning else: 0'f32, 4.2, 0.3, dt
  c.pace = toward(c.pace, 1 + 2 * scare + (if flies: 5'f32 else: 0'f32), 3, dt)
  c.wheel += dt * 0.32 * c.pace
  c.rings += dt * 0.55 * c.pace
  let shake = 0.012 * (0.6 * scare + 1.3 * hump((now - c.rattleAt) / 0.6))
  let shakeX = shake * sin(now * 43 + c.seed)
  let shakeZ = shake * sin(now * 37)
  let press = c.face.press.x
  let glow = if flies: burning(brokenFor) else: 0'f32

  # The body, and the crown on it.
  let whole = if flies: flightAt(outward(team) * way, brokenFor) else: Mat4Identity
  let foot = whole.moved(0, 0.6, 0)
  let low = foot.turned((swayZ + shakeX) * 0.5, 0, (shakeZ - swayX) * 0.5)
  let body = if isGone: Nowhere else: low.scaled(1 - press / 2, 1 + press, 1 - press / 2)
    .moved(0, -0.6, 0)
  let high = low.moved(0, 2.4 * (1 + press), 0).turned(swayZ * 0.7 + shakeX, 0,
    shakeZ - swayX * 0.7)
  var crown = if isGone: Nowhere else: high.moved(0, -3, 0)
  c.bones[Place] = Mat4Identity
  c.bones[CoreBone.Foot] = Mat4Identity
  c.bones[Body] = body
  c.bones[Crown] = crown
  for i in Walled:
    c.put wall(i), middleOf(wall(i)), body, now
    c.put roof(i), middleOf(roof(i)), crown, now
  c.put Pier, middleOf(Pier), crown, now
  for i in 0..1:
    let nth = sideAt(team, way, i)
    c.bones[CoreBone(ord(Ruin0) + i)] = if c.brokeAt[nth] < Far: Mat4Identity else: Nowhere
  for i in 0..2:
    # The way from the world into the crown's axes, by columns.
    let turn: float32 = if i == 1: 1 else: way
    c.numbers[8 + i] = vec(crown.m[0][i] * turn, crown.m[1][i] * turn, crown.m[2][i] * turn, 0)
  c.numbers[7] = vec(c.wheel, 0, 0, 0)
  for i in 0..<Petals:
    let angle = petalAngle(i)
    let turn = about(hinge(i), vec3(cos(angle), 0, -sin(angle)), c.petals[i].x)
    c.put petal(i), hinge(i), crown * turn, now

  # What leans once two sides are gone.
  if c.lean.x != 0:
    let to = degrees(62'f32) * (if sideAt(team, way, 0) == 0: 1'f32 else: -1'f32)
    crown = crown * about(vec3(0, LeanAt, 0), vec3(cos(to), 0, -sin(to)), c.lean.x)
  let shudder = if flies: 0.3 * smooth(brokenFor / 0.6) else: 0'f32
  let mast = crown.moved(0, 4.3, 0).turned(
    swayZ * 1.1 + c.mast.x * 0.35 + shudder * sin(now * 9.3), 0,
    c.mast.x * 0.2 - swayX * 1.1 + shudder * sin(now * 7.1))
  c.put Gear, middleOf(Gear), crown.turned(0, -c.wheel * 0.9, 0), now
  c.bones[Mast] = mast.moved(0, -4.3, 0)
  let top = mast.moved(0, (CoreEye - 4.3) * (1 + press * 0.8), 0)
  let tilt = 0.34 - 0.2 * scare
  let turn = c.rings
  c.bones[RingA] = top.turned(0, turn * 0.35, 0).turned(tilt, 0, 0).turned(0, turn, 0)
    .moved(0, -CoreEye, 0)
  c.put RingB, middleOf(RingB), top.turned(0, 2 - turn * 0.245, 0).turned(-1.25 * tilt, 0, 0)
    .turned(0, -0.7 * turn, 0).moved(0, -CoreEye, 0), now
  if flies:
    # It looks at the camera.
    let eye = vec3((fx.eye.at.x - c.p.x) * way, fx.eye.at.y, (fx.eye.at.z - c.p.z) * way)
    let to = top.into(top.column(3), eye)
    c.face.want = arctan2(to.x, to.z)
  let head = top.turned(0, c.face.yaw.x, 0).turned(-0.05, 0, 0)
  c.bones[CoreBone.Head] = head.moved(0, -CoreEye, 0)
  c.bones[CoreBone.Lid] = head.turned(c.face.hat(now) * 1.1, 0, 0).moved(0, -CoreEye, 0)

  # Fire: under it as it flies, later in its ruin.
  let jet = if flies: 0.62 * smooth((brokenFor - LooseAt + 0.08) / 0.18) * glow *
    (1 + 0.13 * sin(brokenFor * 31)) else: 0'f32
  c.bones[Jet] = if jet > 0.01: foot.scaled(0.7 + 0.3 * jet, jet, 0.7 + 0.3 * jet)
    .moved(0, -0.6, 0) else: Nowhere
  let fire = smooth((brokenFor - 5.2) / 0.6)
  c.bones[CoreBone.Flame] = if fire > 0: Mat4Identity.moved(0, 1.9, 0)
    .turned(0.12 * sin(now * 3.1), 0, 0.14 * sin(now * 2.3))
    .scaled(fire, fire * (1 + 0.08 * sin(now * 9) + 0.05 * sin(now * 15.7)), fire)
    .moved(0, -1.9, 0) else: Nowhere
  if fire > 0: fx.glow c.p.at(2.2), 4, Lamplight, 0.8 * fire * fx.night
  let face = c.face.numbers(now, if brokenFor < 0: 1'f32 else: glow, broken, fire)
  for i in 0..2: c.numbers[i] = face[i]
  c.numbers[3] = vec(glow, if flies: smooth((brokenFor - 0.12) / 0.3) else: 0'f32,
    if flies: smooth((brokenFor - LooseAt) / 0.4) else: 0'f32, 0)
  for row in 0..2:
    var gone: array[4, float32] = [0, 0, 0, 0]
    for i in 0..3:
      if row * 4 + i < Petals:
        gone[i] = unit((now - c.windowAt(team, way, row * 4 + i)) / 0.12)
    c.numbers[4 + row] = vec(gone[0], gone[1], gone[2], gone[3])

  if flies:
    let p = flyingCore(team, brokenFor)
    let speed = (flyingCore(team, brokenFor + 0.01) - p) * 100
    c.leave fx, brokenFor
    c.burn fx, brokenFor, p, speed
    c.lose fx, brokenFor, speed * way
    fx.glow p, 9, Lamplight, glow
  if brokenFor >= 0 and brokenFor < 9:
    # No part hangs from this bone, but the renderer leaves out what is beyond
    # its reach: let that be the whole stadium.
    c.bones[Place] = Mat4Identity.scaled(40, 40, 40)

proc pose(t: var Tower; fx: var Effects; team: int8) =
  let now = fx.now
  let way = fx.facing
  t.face.think fx, t.p, team, 0, false
  t.face.swayX.follow 0, 15, 0.12, fx.dt
  t.face.swayZ.follow 0, 15, 0.12, fx.dt
  t.face.press.follow 0, 21, 0.3, fx.dt
  let swayX = t.face.swayX.x * way
  let swayZ = t.face.swayZ.x * way
  let press = t.face.press.x
  let breath = 0.004 * sin(now * 1.7 + t.seed)
  t.bones[TowerBone.Foot] = Mat4Identity
  var at = Mat4Identity.moved(0, Levels[0], 0)
  for i in 0..3:
    let tall = 1 + press * (1.3 - float32(i) * 0.15) + breath
    let wide = 1 - (tall - 1) * 0.55
    at = at.turned(swayZ * DrumSway[i], 0, -swayX * DrumSway[i])
    t.bones[TowerBone(ord(DrumA) + i)] = at.scaled(wide, tall, wide).moved(0, -Levels[i], 0)
    at = at.moved(0, (Levels[i + 1] - Levels[i]) * tall, 0)
  for i in 0..<BrickDrum.len:
    t.bones[TowerBone(ord(Brick0) + i)] = t.bones[TowerBone(ord(DrumA) + BrickDrum[i])]
  at = at.turned(swayZ * 1.3, 0, -swayX * 1.3)
  t.bones[Deck] = at.moved(0, -Levels[4], 0)
  let head = at.moved(0, (TowerEye - Levels[4]) * (1 + press * 0.8), 0)
    .turned(0, t.face.yaw.x, 0).turned(-0.05, 0, 0)
  let lid = head.turned(t.face.hat(now), 0, 0).moved(0, -TowerEye, 0)
  t.bones[TowerBone.Head] = head.moved(0, -TowerEye, 0)
  t.bones[TowerBone.Lid] = lid
  t.bones[Crest] = lid
  t.bones[TowerBone.Flame] = Nowhere

# All of them

proc hear*(b: var Buildings; events: List[MaxEvents, Event]) =
  ## Remembers what `update` will show.
  for i in 0..<events.len:
    let e = events.items[i]
    case e.kind
    of CoreSlammed: b.slammed = if e.at.x > 0: 1 else: 0
    of MoonThudded:
      b.knockAt = e.at
      b.knock = e.amount
    of FxShown:
      if e.fx == CoreSlam: b.slamDir = -e.dir
    else: discard

proc slam(b: var Buildings; now: float32) =
  let team = b.slammed
  b.cores[team].face.blow b.slamDir, 6, now
  b.cores[team].mast.v += 9
  b.cores[team].flungAt = now
  b.cores[team].rattleAt = now
  for i in 0..<Petals:
    b.cores[team].petals[i].v += 16 + 10 * lot(3, i, 5)
  b.cores[1 - team].face.happyAt = now
  for i in 0..1:
    b.towers[team][i].face.blow b.slamDir, 2.5, now
    b.towers[1 - team][i].face.happyAt = now

func aimedAt(fx: Effects): int8 =
  ## The team whose core a thrown moon is about to hit.
  result = NoTeam
  for i in 0..<fx.seen.zones.len:
    if fx.seen.zones.items[i].kind == CoreShadow and
        fx.seen.moon.hitsIn < fx.seen.zones.items[i].wait + 0.8: result = fx.seen.moon.side

proc update*(b: var Buildings; fx: var Effects) =
  ## Moves them all on by `fx.dt`.
  let aimed = fx.aimedAt
  for team in 0'i8..1'i8:
    b.cores[team].breakUp fx, team
  if b.slammed != NoTeam: b.slam fx.now
  b.slammed = NoTeam
  for team in 0'i8..1'i8:
    b.cores[team].flash = toward(b.cores[team].flash, if aimed == team: 0.75'f32 else: 0'f32, 14,
      fx.dt)
    b.cores[team].pose fx, team
    for i in 0..1:
      let p = Lighthouses[team][i]
      if b.towers[team][i].seed == 0:
        b.towers[team][i].p = p
        b.towers[team][i].seed = 1 + float32(int(team) * 2 + i)
        b.towers[team][i].face.now = Manners[Mood.Calm]
      if b.knock > 0 and within(b.knockAt, p, LighthouseRadius + 0.5):
        b.towers[team][i].face.blow direction(b.knockAt, p), min(4'f32, b.knock * 0.3), fx.now
      b.towers[team][i].pose fx, team
  b.knock = 0

proc draw*(b: Buildings; stage: Stage; r: var Renderer; fx: Effects) {.raises.} =
  ## Adds them to the renderer's frame.
  for team in 0'i8..1'i8:
    let color = fx.teamColor(team)
    stage.draw r, BuildingModel.Core, b.cores[team].p, color, b.cores[team].bones,
      b.cores[team].numbers, if b.cores[team].flash < 0.01: 0'f32 else: b.cores[team].flash
    for i in 0..1:
      let face = b.towers[team][i].face.numbers(fx.now, 1, 0, 0)
      let p = b.towers[team][i].p
      stage.draw r, if p.z > 0: South else: North, p,
        color, b.towers[team][i].bones, [face[0], face[1], face[2], Vec4()]
