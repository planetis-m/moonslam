## The camera: it follows a figure, keeps the moon in the picture, leans to
## the cursor, zooms, shakes and finds the ground under the mouse.

{.feature: "staticContracts".}

import std/math
import kit/[geometry, springs]
import ../core/points

type
  Eye* = object
    ## A point of view, for the picture or for a shadow map.
    at*: Vec3
    right*, up*, back*: Vec3  ## unit axes; it looks along `-back`
    fov*: float32             ## degrees, up and down
    aspect*: float32          ## width by height
    near*, far*: float32
    shiftX*, shiftY*: float32 = 0
      ## moves the picture right and up, in halves of its width and height,
      ## without turning the view; for a figure beside a menu

  MoonAt* = object
    p*: Point
    h*: float32

  Hop = object
    a, b: Point
    t, dur, high: float32

  Aim = object
    ## Where the framing wants the picture to move.
    x, z, back: float32

  Camera* = object
    eye*: Eye
    team*: int            ## 1 looks from the other side
    zoom*: float32 = 1    ## `ZoomRange`; smaller is closer
    wantFar*: float32     ## 0 follows, 1 shows the whole arena
    reduceMotion*: bool
    trip*: float32 = -1   ## 0..1 along a long jump, or -1
    center*: Point        ## the middle of the picture from afar
    keepTop*, keepBottom*: float32  ## share of the picture the HUD covers
    focus*: Point         ## the ground in the middle of the picture
    on*: Point            ## the same before the arena's edges push it in
    far*: float32
    x, z, y, leanX, leanZ, lift, toX, toZ, back: Spring
    farG, zoomG: Spring
    aim: Aim
    aimV: Point
    aimed: bool
    last: Point
    followed: bool
    hop: Hop
    hopping: bool
    trauma: float32
    seed: float64

const
  Fov: float32 = 34
  Tilt = degrees(55)
  Away: float32 = 36
  ZoomRange = 0.72'f32 .. 1.25'f32
  ToCursor = (x: 0.16'f32, up: 0.16'f32, down: 0.24'f32, most: 4.2'f32)
  MoonRadius: float32 = 2.8
  MoreRoom: float32 = 0.15
  LeastShake: float32 = 0.06
  FarTilt = degrees(58)
  Keys = (0.1'f32, 0.26'f32)
  MoonSide = (0.55'f32, 0.86'f32)
  MoonUp = (0.5'f32, 0.74'f32)
  MoonDown = (0.5'f32, 0.76'f32)
  MeSide = (0.44'f32, 0.58'f32)
  MeUp = (0.36'f32, 0.51'f32)
  MeDown = (0.38'f32, 0.54'f32)

let
  SinTilt = sin(Tilt)
  CosTilt = cos(Tilt)
  HalfView = tan(Fov * Pi / 360)

# -----------------------------------------------------------------------------
# Points of view

proc lookingAt*(at, target: Vec3; fov, aspect: float32): Eye =
  let back = normalize(at - target)
  let right = normalize(cross(vec3(0, 1, 0), back))
  result = Eye(at: at, right: right, up: cross(back, right), back: back,
    fov: fov, aspect: aspect, near: 1, far: 900)

proc viewMatrix*(e: Eye): Mat4 =
  result = Mat4(m: [[e.right.x, e.up.x, e.back.x, 0],
    [e.right.y, e.up.y, e.back.y, 0], [e.right.z, e.up.z, e.back.z, 0],
    [-dot(e.right, e.at), -dot(e.up, e.at), -dot(e.back, e.at), 1]])

proc projection*(e: Eye): Mat4 =
  ## Perspective with depths 0 to 1.
  result = gpuPerspective(e.fov, e.aspect, e.near, e.far)
  result.m[2][0] = -e.shiftX
  result.m[2][1] = -e.shiftY

proc unprojection*(e: Eye): Mat4 =
  ## The inverse of `projection * viewMatrix`.
  let f = 1 / tan(e.fov * Pi / 360)
  let depth = e.far / (e.near - e.far)
  let k = 1 / (depth * e.near)
  let inverse = Mat4(m: [[e.aspect / f, 0, 0, 0], [0, 1 / f, 0, 0],
    [0, 0, 0, k],
    [-e.shiftX * e.aspect / f, -e.shiftY / f, -1, depth * k]])
  let world = Mat4(m: [[e.right.x, e.right.y, e.right.z, 0],
    [e.up.x, e.up.y, e.up.z, 0], [e.back.x, e.back.y, e.back.z, 0],
    [e.at.x, e.at.y, e.at.z, 1]])
  result = world * inverse

proc rayThrough*(e: Eye; x, y: float32): Vec3 =
  ## The direction through a place in the picture, -1 to 1 rightwards and up.
  let t = tan(e.fov * Pi / 360)
  result = normalize(e.right * ((x - e.shiftX) * t * e.aspect) +
    e.up * ((y - e.shiftY) * t) - e.back)

proc onScreen*(e: Eye; p: Vec3): Vec3 =
  ## Where `p` appears, -1 to 1 rightwards and up; `z` is its distance along
  ## the line of sight, negative behind the eye.
  let d = p - e.at
  let depth = -dot(d, e.back)
  let t = tan(e.fov * Pi / 360) * max(abs(depth), 1e-6)
  result = vec3(dot(d, e.right) / (t * e.aspect) + e.shiftX,
    dot(d, e.up) / t + e.shiftY, depth)

# -----------------------------------------------------------------------------
# Easing

proc track(s: var Spring; goal, speed, pace, dt: float32) =
  ## Follows a goal that moves at `speed` without falling behind it.
  s.x += speed * dt
  s.v -= speed
  follow s, goal, pace, dt
  s.v += speed

func pushedIn(e, a, b, back: float32): float32 =
  let i = (e - a) / (b - a)
  let most = min(back, 0.46 * (b - a))
  result = if i <= 0: e else: e - most * (if i < 1: i * i else: 2 * i - 1)

func soft(e: float32; limits: (float32, float32)): float32 =
  ## Bends towards the second limit from the first one on.
  let (t, n) = limits
  result = if e <= t: e else: t + (n - t) * (1 - exp((t - e) / (n - t)))

func heldBack(e, t: float32; limits: (float32, float32)): float32 =
  max(soft(e, limits), min(e, t))

func upInView(z, h, away: float32): float32 =
  ## Height in the picture of a point `z` before the focus.
  (z * SinTilt - h * CosTilt) / ((away - z * CosTilt - h * SinTilt) * HalfView)

func groundFor(y, h, away: float32): float32 =
  ## The inverse of `upInView`.
  (y * HalfView * (away - h * SinTilt) + h * CosTilt) /
    (SinTilt + y * HalfView * CosTilt)

func perMetre(z, h, away, aspect: float32): float32 =
  1 / ((away - z * CosTilt - h * SinTilt) * HalfView * aspect)

func sign(x: float32): float32 = float32(ord(x > 0) - ord(x < 0))

type
  Framing = object
    x, z, mx, my: float32

func framed(me: Point; hasMoon: bool; moon: Point; moonH, away,
    aspect: float32): Framing =
  let (atX, atZ) = (me.x, me.z)
  let (moonX, moonZ) = (moon.x, moon.z)
  var (l, u) = (0'f32, 0'f32)
  if hasMoon:
    let e = upInView(moonZ, moonH, away)
    l = moonZ - groundFor(if e < 0: -soft(-e, MoonUp) else: soft(e, MoonDown),
      moonH, away)
  let d = upInView(atZ, 1, away)
  let f = smoother((-atX * perMetre(atZ, 1, away, aspect) - 0.24) / 0.3)
  let p = if d > 0: d + (soft(d, Keys) - d) * f else: d
  let m = if hasMoon: upInView(atZ - l, 1, away) else: p
  let down = (MeDown[0] + (Keys[0] - MeDown[0]) * f,
    MeDown[1] + (Keys[1] - MeDown[1]) * f)
  l = atZ - groundFor(if m < 0: -heldBack(-m, -p, MeUp)
    else: heldBack(m, p, down), 1, away)
  let g = if hasMoon: perMetre(moonZ - l, moonH, away, aspect) else: 1
  let k = perMetre(atZ - l, 1, away, aspect)
  if hasMoon:
    let e = moonX * g
    u = moonX - sign(e) * soft(abs(e), MoonSide) / g
  let v = (atX - u) * k
  let y = sign(v)
  u = atX - y * heldBack(abs(v), atX * k * y, MeSide) / k
  result = Framing(x: u, z: l, mx: 0, my: 0)
  if hasMoon:
    result.mx = abs(moonX - u) * g
    result.my = upInView(moonZ - l, moonH, away)

func aimFor(me: Point; hasMoon: bool; moon: Point; moonH, away,
    aspect: float32): Aim =
  var o = framed(me, hasMoon, moon, moonH, away, aspect)
  let u = MoreRoom * smoother(max(o.mx - MoonSide[1],
    max(-o.my - MoonUp[1], o.my - MoonDown[1])) / 0.18)
  if u > 0:
    o = framed(me, hasMoon, moon, moonH, away * (1 + u), aspect)
  result = Aim(x: o.x, z: o.z, back: 0)
  if hasMoon:
    let d = 1 - smoother((max(o.mx, abs(o.my)) - 1) / 0.5)
    if d < 1:
      let f = aimFor(me, false, moon, 0, away, aspect)
      result = Aim(x: f.x + (o.x - f.x) * d, z: f.z + (o.z - f.z) * d,
        back: u * d)
    else:
      result.back = u

# -----------------------------------------------------------------------------
# The camera

func side(c: Camera): float32 = (if c.team == 1: -1'f32 else: 1)

proc openCamera*(aspect: float32): Camera =
  result = Camera(far: 1, wantFar: 1, zoomG: startAt(1), farG: startAt(1))
  result.eye = lookingAt(vec3(0, 60, 40), vec3(0, 0, 0), Fov, aspect)

proc shake*(c: var Camera; strength: float32) =
  if strength > LeastShake:
    c.trauma = max(c.trauma, min(1'f32, strength + c.trauma * 0.35))

func inside(c: Camera; e: Point): Point =
  ## Keeps the picture off the arena's edges.
  let (x, z) = (e.x, e.z)
  let t = c.zoomG.x
  let (from0, back0) = if z * c.side < 0: (8'f32, 7'f32) else: (10'f32, 5.2'f32)
  let s = pushedIn(abs(x), 28, 53, 9.6 * t * c.eye.aspect * 9 / 16)
  let k = pushedIn(abs(z), from0, 29, back0 * t)
  let l = (s + k) * sqrt(0.5'f32)
  let u = (l - pushedIn(l, 24, 44, 4.5 * t)) * sqrt(0.5'f32)
  result = point(max(0'f32, s - u) * sign(x), max(0'f32, k - u) * sign(z))

proc cut*(c: var Camera; to: Point) =
  ## Jumps to a place without travelling.
  c.on = to
  c.focus = c.inside(to)
  c.aimed = false
  c.x = startAt(to.x)
  c.z = startAt(to.z)
  c.y = startAt(0)
  c.leanX = startAt(0)
  c.leanZ = startAt(0)
  c.lift = startAt(0)
  c.followed = false
  c.hopping = false

proc snapFar*(c: var Camera; far: float32) =
  c.farG = startAt(far)
  c.far = far
  c.wantFar = far

proc visit*(c: var Camera; to: Point) =
  ## Flies over to another place.
  if c.reduceMotion or c.far > 0.9:
    c.cut(to)
  else:
    let a = point(c.x.x, c.z.x)
    let n = distance(a, to)
    c.hop = Hop(a: a, b: to, t: 0, dur: 0.4 + min(0.35'f32, n * 0.005),
      high: clamp((n - 14) / 30, 0, 2))
    c.hopping = true
  c.last = to
  c.followed = true

proc wheel*(c: var Camera; steps: float32) =
  c.zoom = clamp(c.zoom * (1 + steps * 0.07), ZoomRange.a, ZoomRange.b)

func fit(c: Camera): float32 =
  ## How far away the whole arena fits.
  result = max(59 / (HalfView * c.eye.aspect) + 30 * cos(FarTilt),
    (30 + (if c.keepBottom != 0: 2'f32 else: 6)) * sin(FarTilt) /
    (HalfView * (1 - c.keepTop - c.keepBottom)) + 30 * cos(FarTilt) * 0.5)

proc lean(c: var Camera; dt: float32; hasMoon: bool; moon: MoonAt) =
  let (n, r) = (c.focus, c.side)
  let a = aimFor((point(c.x.x, c.z.x) - n) * r, hasMoon, (moon.p - n) * r,
    if hasMoon: MoonRadius + moon.h * 0.5 else: 0, Away * c.zoomG.x, c.eye.aspect)
  var v = point(0, 0)
  if not c.aimed or c.far > 0.98:
    c.toX = startAt(a.x)
    c.toZ = startAt(a.z)
    c.back = startAt(a.back)
  elif dt > 0:
    let (tx, tz) = ((a.x - c.aim.x) / dt, (a.z - c.aim.z) / dt)
    let speed = sqrt(tx * tx + tz * tz)
    let i = if speed > 60: 0'f32 else: min(1'f32, 24 / max(1'f32, speed))
    let l = 1 - exp(-dt * 16)
    v = lerp(c.aimV, point(tx * i, tz * i), l)
    track c.toX, a.x, v.x, 5.5, dt
    track c.toZ, a.z, v.z, 5.5, dt
    follow c.back, a.back, 4, dt
  if dt > 0 or not c.aimed or c.far > 0.98:
    c.aim = a
    c.aimV = v
    c.aimed = true
  c.focus = n + point(c.toX.x * r, c.toZ.x * r)

proc rattle(c: var Camera; share: float32) =
  let n = c.trauma * c.trauma * (if c.reduceMotion: 0.2'f32 else: 1) * share
  if n > 4e-4:
    let seed = c.seed
    func wave(e: float64): float64 {.closure.} =
      sin(seed * (41 + e * 7) + e * 17.3) * cos(seed * (19 + e * 3) + e * 5.1)
    c.eye.at += c.eye.right * (float32(wave(1)) * n * 0.9)
    c.eye.at += c.eye.up * (float32(wave(2)) * n * 0.9)
    let turn = float32(wave(3)) * n * 0.02
    let (k, s) = (cos(turn), sin(turn))
    let (right, up) = (c.eye.right, c.eye.up)
    c.eye.right = right * k + up * s
    c.eye.up = up * k - right * s

proc pose(c: var Camera; high: float32) =
  let (n, r) = (c.far, c.side)
  let away = (Away * c.zoomG.x * (1 + c.back.x) + high * 24) * (1 - n) +
    c.fit() * n
  let tilt = Tilt + (FarTilt - Tilt) * n
  let x = c.focus.x * (1 - n) + c.center.x * n
  let s = r * (c.keepBottom - c.keepTop) * c.fit() * HalfView / sin(FarTilt)
  let z = c.focus.z * (1 - n) + (c.center.z + s) * n
  let y = c.y.x * (1 - n)
  c.eye = lookingAt(vec3(x, y + away * sin(tilt), z + away * cos(tilt) * r),
    vec3(x, y, z), Fov, c.eye.aspect)
  c.rattle(1 - n * 0.5)

proc update*(c: var Camera; dt: float32; at: Point; height: float32;
    cursor: Point; hasCursor: bool; moon: MoonAt; hasMoon: bool) =
  ## One step of following the figure at `at`, `height` above the ground.
  let n = distance(c.last, at)
  if c.followed and n > 5 + 90 * dt:
    c.hop = Hop(a: point(c.x.x, c.z.x), b: at, t: 0,
      dur: 0.34 + min(0.2'f32, n * 0.004), high: min(1'f32, n / 60))
    c.hopping = true
  let v =
    if c.followed and not c.hopping and dt > 0: (at - c.last) * (1 / dt)
    else: point(0, 0)
  c.last = at
  c.followed = true
  var high = 0'f32
  if c.trip < 0: high = max(0'f32, c.lift.follow(0, 9, dt))
  if c.hopping:
    c.hop.t += dt
    let r = smoother(c.hop.t / c.hop.dur)
    let on = lerp(c.hop.a, at, r)
    c.x = startAt(on.x)
    c.z = startAt(on.z)
    high = max(high, 4 * r * (1 - r) * c.hop.high)
    if c.hop.t >= c.hop.dur: c.hopping = false
  else:
    var share = 1'f32
    if c.trip < 0:
      share = min(1'f32, 30 / max(1'f32, length(v)))
    else:
      high = sin(Pi * c.trip) * sin(Pi * c.trip)
      c.lift = startAt(high, if dt > 0: (high - c.lift.x) / dt else: 0)
    track c.x, at.x, v.x * share, 13, dt
    track c.z, at.z, v.z * share, 13, dt
  var (leanX, leanZ) = (0'f32, 0'f32)
  if hasCursor and c.wantFar < 0.5:
    let e = cursor - at
    leanX = e.x * ToCursor.x
    leanZ = e.z * (if e.z * c.side < 0: ToCursor.up else: ToCursor.down)
    let i = ToCursor.most / max(ToCursor.most,
      sqrt(leanX * leanX + leanZ * leanZ))
    leanX *= i
    leanZ *= i
  follow c.leanX, leanX, 6.5, dt
  follow c.leanZ, leanZ, 6.5, dt
  follow c.y, max(0'f32, height) * 0.32, 9, dt
  follow c.zoomG, c.zoom, 12, dt
  c.far = c.farG.follow(c.wantFar, if c.wantFar > c.farG.x: 6'f32 else: 10, dt)
  if abs(c.far - c.wantFar) < 5e-4 and abs(c.farG.v) < 0.001:
    c.far = c.wantFar
    c.farG = startAt(c.far)
  c.on = point(c.x.x + c.leanX.x, c.z.x + c.leanZ.x)
  c.focus = c.inside(c.on)
  c.lean(dt, hasMoon, moon)
  c.trauma = max(0'f32, c.trauma - dt * 1.9)
  c.seed += float64(dt)
  c.pose(high)

proc pick*(c: Camera; x, y: float32): Point =
  ## The ground under a place in the picture, -1 to 1 rightwards and up,
  ## kept inside the arena.
  let r = rayThrough(c.eye, x, min(y, 1))
  let i: float32 = if r.y < -1e-4: -c.eye.at.y / r.y else: 1e4
  result = point(clamp(c.eye.at.x + r.x * i, -60, 60),
    clamp(c.eye.at.z + r.z * i, -36, 36))

func axes*(c: Camera): tuple[up, right: Point] =
  ## What "up" and "right" on the screen mean on the ground.
  (point(0, -c.side), point(c.side, 0))
