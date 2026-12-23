## The camera: it follows a figure, keeps the moon in the picture, leans to
## the cursor, zooms, shakes and finds the ground under the mouse.

import std/math
import kit/[ddcore, types]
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

  Spring* = object
    ## Follows a value without overshooting.
    x*, v*: float64

  MoonAt* = object
    p*: Point
    h*: float64

  Hop = object
    a, b: Point
    t, dur, high: float64

  Aim = object
    ## Where the framing wants the picture to move.
    x, z, back: float64

  Camera* = object
    eye*: Eye
    team*: int            ## 1 looks from the other side
    zoom*: float64 = 1    ## `ZoomRange`; smaller is closer
    wantFar*: float64     ## 0 follows, 1 shows the whole arena
    reduceMotion*: bool
    trip*: float64 = -1   ## 0..1 along a long jump, or -1
    center*: Point        ## the middle of the picture from afar
    keepTop*, keepBottom*: float64  ## share of the picture the HUD covers
    focus*: Point         ## the ground in the middle of the picture
    on*: Point            ## the same before the arena's edges push it in
    far*: float64
    x, z, y, leanX, leanZ, lift, toX, toZ, back: Spring
    farG, zoomG: Spring
    aim: Aim
    aimV: Point
    aimed: bool
    last: Point
    followed: bool
    hop: Hop
    hopping: bool
    trauma, seed: float64

const
  Fov = 34.0
  Tilt = 55.0
  Away = 36.0
  ZoomRange = 0.72 .. 1.25
  ToCursor = (x: 0.16, up: 0.16, down: 0.24, most: 4.2)
  MoonRadius = 2.8
  MoreRoom = 0.15
  LeastShake = 0.06
  FarTilt = 58.0
  Keys = (0.1, 0.26)
  MoonSide = (0.55, 0.86)
  MoonUp = (0.5, 0.74)
  MoonDown = (0.5, 0.76)
  MeSide = (0.44, 0.58)
  MeUp = (0.36, 0.51)
  MeDown = (0.38, 0.54)

let
  SinTilt = sin(Tilt * PI / 180)
  CosTilt = cos(Tilt * PI / 180)
  HalfView = tan(Fov * PI / 180 / 2)

# -----------------------------------------------------------------------------
# Points of view

func v3(x, y, z: float64): Vec3 =
  Vec3(x: float32(x), y: float32(y), z: float32(z))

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
  let f = 1 / tan(e.fov * float32(PI) / 360)
  let depth = e.far / (e.near - e.far)
  result = Mat4(m: [[f / e.aspect, 0, 0, 0], [0, f, 0, 0],
    [-e.shiftX, -e.shiftY, depth, -1], [0, 0, depth * e.near, 0]])

proc unprojection*(e: Eye): Mat4 =
  ## The inverse of `projection * viewMatrix`.
  let f = 1 / tan(e.fov * float32(PI) / 360)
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
  let t = tan(e.fov * float32(PI) / 360)
  result = normalize(e.right * ((x - e.shiftX) * t * e.aspect) +
    e.up * ((y - e.shiftY) * t) - e.back)

proc onScreen*(e: Eye; p: Vec3): Vec3 =
  ## Where `p` appears, -1 to 1 rightwards and up; `z` is its distance along
  ## the line of sight, negative behind the eye.
  let d = p - e.at
  let depth = -dot(d, e.back)
  let t = tan(e.fov * float32(PI) / 360) * max(abs(depth), 1e-6)
  result = vec3(dot(d, e.right) / (t * e.aspect) + e.shiftX,
    dot(d, e.up) / t + e.shiftY, depth)

# -----------------------------------------------------------------------------
# Easing

proc follow*(s: var Spring; goal, speed, dt: float64; v: float64 = 0): float64
    {.discardable.} =
  ## Moves towards `goal`, which itself moves at `v`.
  let i = s.x - (goal - v * dt)
  let a = s.v - v
  let o = exp(-speed * dt)
  let k = a + speed * i
  s.x = goal + (i + k * dt) * o
  s.v = v + (a - k * speed * dt) * o
  result = s.x

proc jump*(s: var Spring; x: float64) =
  s.x = x
  s.v = 0

func smoother*(x: float64): float64 =
  let e = max(0.0, min(1.0, x))
  result = e * e * e * (e * (e * 6 - 15) + 10)

func pushedIn(e, a, b, back: float64): float64 =
  let i = (e - a) / (b - a)
  let most = min(back, 0.46 * (b - a))
  result = if i <= 0: e else: e - most * (if i < 1: i * i else: 2 * i - 1)

func soft(e: float64; limits: (float64, float64)): float64 =
  ## Bends towards the second limit from the first one on.
  let (t, n) = limits
  result = if e <= t: e else: t + (n - t) * (1 - exp((t - e) / (n - t)))

func heldBack(e, t: float64; limits: (float64, float64)): float64 =
  max(soft(e, limits), min(e, t))

func upInView(z, h, away: float64): float64 =
  ## Height in the picture of a point `z` before the focus.
  (z * SinTilt - h * CosTilt) / ((away - z * CosTilt - h * SinTilt) * HalfView)

func groundFor(y, h, away: float64): float64 =
  ## The inverse of `upInView`.
  (y * HalfView * (away - h * SinTilt) + h * CosTilt) /
    (SinTilt + y * HalfView * CosTilt)

func perMetre(z, h, away, aspect: float64): float64 =
  1 / ((away - z * CosTilt - h * SinTilt) * HalfView * aspect)

func sign(x: float64): float64 = float64(ord(x > 0) - ord(x < 0))
func ground(x, z: float64): Point = point(float32(x), float32(z))

type
  Framing = object
    x, z, mx, my: float64

func framed(me: Point; hasMoon: bool; moon: Point; moonH, away,
    aspect: float64): Framing =
  let (atX, atZ) = (float64(me.x), float64(me.z))
  let (moonX, moonZ) = (float64(moon.x), float64(moon.z))
  var (l, u) = (0.0, 0.0)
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
  let g = if hasMoon: perMetre(moonZ - l, moonH, away, aspect) else: 1.0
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
    aspect: float64): Aim =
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

func side(c: Camera): float64 = (if c.team == 1: -1.0 else: 1.0)

proc openCamera*(aspect: float32): Camera =
  result = Camera(far: 1, wantFar: 1, zoomG: Spring(x: 1), farG: Spring(x: 1))
  result.eye = lookingAt(vec3(0, 60, 40), vec3(0, 0, 0), float32(Fov), aspect)

proc shake*(c: var Camera; strength: float64) =
  if strength > LeastShake:
    c.trauma = max(c.trauma, min(1.0, strength + c.trauma * 0.35))

func inside(c: Camera; e: Point): Point =
  ## Keeps the picture off the arena's edges.
  let (x, z) = (float64(e.x), float64(e.z))
  let t = c.zoomG.x
  let (from0, back0) = if z * c.side < 0: (8.0, 7.0) else: (10.0, 5.2)
  let s = pushedIn(abs(x), 28, 53, 9.6 * t * float64(c.eye.aspect) * 9 / 16)
  let k = pushedIn(abs(z), from0, 29, back0 * t)
  let l = (s + k) * sqrt(0.5)
  let u = (l - pushedIn(l, 24, 44, 4.5 * t)) * sqrt(0.5)
  result = ground(max(0.0, s - u) * sign(x), max(0.0, k - u) * sign(z))

proc cut*(c: var Camera; to: Point) =
  ## Jumps to a place without travelling.
  c.on = to
  c.focus = c.inside(to)
  c.aimed = false
  c.x.jump float64(to.x)
  c.z.jump float64(to.z)
  c.y.jump(0)
  c.leanX.jump(0)
  c.leanZ.jump(0)
  c.lift.jump(0)
  c.followed = false
  c.hopping = false

proc snapFar*(c: var Camera; far: float64) =
  c.farG.jump(far)
  c.far = far
  c.wantFar = far

proc visit*(c: var Camera; to: Point) =
  ## Flies over to another place.
  if c.reduceMotion or c.far > 0.9:
    c.cut(to)
  else:
    let a = ground(c.x.x, c.z.x)
    let n = float64(distance(a, to))
    c.hop = Hop(a: a, b: to, t: 0, dur: 0.4 + min(0.35, n * 0.005),
      high: max(0.0, min(2.0, (n - 14) / 30)))
    c.hopping = true
  c.last = to
  c.followed = true

proc wheel*(c: var Camera; steps: float64) =
  c.zoom = clamp(c.zoom * (1 + steps * 0.07), ZoomRange.a, ZoomRange.b)

func fit(c: Camera): float64 =
  ## How far away the whole arena fits.
  let t = FarTilt * PI / 180
  result = max(59 / (HalfView * float64(c.eye.aspect)) + 30 * cos(t),
    (30 + (if c.keepBottom != 0: 2.0 else: 6.0)) * sin(t) /
    (HalfView * (1 - c.keepTop - c.keepBottom)) + 30 * cos(t) * 0.5)

proc lean(c: var Camera; dt: float64; hasMoon: bool; moon: MoonAt) =
  let (n, r) = (c.focus, c.side)
  let a = aimFor((ground(c.x.x, c.z.x) - n) * float32(r), hasMoon,
    (moon.p - n) * float32(r),
    if hasMoon: MoonRadius + moon.h * 0.5 else: 0, Away * c.zoomG.x,
    float64(c.eye.aspect))
  var v = point(0, 0)
  if not c.aimed or c.far > 0.98:
    c.toX.jump(a.x)
    c.toZ.jump(a.z)
    c.back.jump(a.back)
  elif dt > 0:
    let (tx, tz) = ((a.x - c.aim.x) / dt, (a.z - c.aim.z) / dt)
    let speed = sqrt(tx * tx + tz * tz)
    let i = if speed > 60: 0.0 else: min(1.0, 24 / max(1.0, speed))
    let l = 1 - exp(-dt * 16)
    v = lerp(c.aimV, ground(tx * i, tz * i), float32(l))
    c.toX.follow(a.x, 5.5, dt, float64(v.x))
    c.toZ.follow(a.z, 5.5, dt, float64(v.z))
    c.back.follow(a.back, 4, dt)
  if dt > 0 or not c.aimed or c.far > 0.98:
    c.aim = a
    c.aimV = v
    c.aimed = true
  c.focus = n + ground(c.toX.x * r, c.toZ.x * r)

proc rattle(c: var Camera; share: float64) =
  let n = c.trauma * c.trauma * (if c.reduceMotion: 0.2 else: 1.0) * share
  if n > 4e-4:
    let seed = c.seed
    func wave(e: float64): float64 {.closure.} =
      sin(seed * (41 + e * 7) + e * 17.3) * cos(seed * (19 + e * 3) + e * 5.1)
    c.eye.at += c.eye.right * float32(wave(1) * n * 0.9)
    c.eye.at += c.eye.up * float32(wave(2) * n * 0.9)
    let turn = wave(3) * n * 0.02
    let (k, s) = (float32(cos(turn)), float32(sin(turn)))
    let (right, up) = (c.eye.right, c.eye.up)
    c.eye.right = right * k + up * s
    c.eye.up = up * k - right * s

proc pose(c: var Camera; high: float64) =
  let (n, r) = (c.far, c.side)
  let away = (Away * c.zoomG.x * (1 + c.back.x) + high * 24) * (1 - n) +
    c.fit() * n
  let tilt = (Tilt + (FarTilt - Tilt) * n) * PI / 180
  let x = float64(c.focus.x) * (1 - n) + float64(c.center.x) * n
  let s = r * (c.keepBottom - c.keepTop) * c.fit() * HalfView /
    sin(FarTilt * PI / 180)
  let z = float64(c.focus.z) * (1 - n) + (float64(c.center.z) + s) * n
  let y = c.y.x * (1 - n)
  c.eye = lookingAt(v3(x, y + away * sin(tilt), z + away * cos(tilt) * r),
    v3(x, y, z), float32(Fov), c.eye.aspect)
  c.rattle(1 - n * 0.5)

proc update*(c: var Camera; dt: float64; at: Point; height: float64;
    cursor: Point; hasCursor: bool; moon: MoonAt; hasMoon: bool) =
  ## One step of following the figure at `at`, `height` above the ground.
  let n = float64(distance(c.last, at))
  if c.followed and n > 5 + 90 * dt:
    c.hop = Hop(a: ground(c.x.x, c.z.x), b: at, t: 0,
      dur: 0.34 + min(0.2, n * 0.004), high: min(1.0, n / 60))
    c.hopping = true
  let v =
    if c.followed and not c.hopping and dt > 0: (at - c.last) * float32(1 / dt)
    else: point(0, 0)
  c.last = at
  c.followed = true
  var high = 0.0
  if c.trip < 0: high = max(0.0, c.lift.follow(0, 9, dt))
  if c.hopping:
    c.hop.t += dt
    let r = smoother(c.hop.t / c.hop.dur)
    let on = lerp(c.hop.a, at, float32(r))
    c.x.jump float64(on.x)
    c.z.jump float64(on.z)
    high = max(high, 4 * r * (1 - r) * c.hop.high)
    if c.hop.t >= c.hop.dur: c.hopping = false
  else:
    var share = 1.0
    if c.trip < 0:
      share = min(1.0, 30 / max(1.0, float64(length(v))))
    else:
      high = sin(PI * c.trip) * sin(PI * c.trip)
      c.lift.v = if dt > 0: (high - c.lift.x) / dt else: 0
      c.lift.x = high
    c.x.follow(float64(at.x), 13, dt, float64(v.x) * share)
    c.z.follow(float64(at.z), 13, dt, float64(v.z) * share)
  var (leanX, leanZ) = (0.0, 0.0)
  if hasCursor and c.wantFar < 0.5:
    let e = cursor - at
    leanX = float64(e.x) * ToCursor.x
    leanZ = float64(e.z) * (if float64(e.z) * c.side < 0: ToCursor.up else: ToCursor.down)
    let i = ToCursor.most / max(ToCursor.most,
      sqrt(leanX * leanX + leanZ * leanZ))
    leanX *= i
    leanZ *= i
  c.leanX.follow(leanX, 6.5, dt)
  c.leanZ.follow(leanZ, 6.5, dt)
  c.y.follow(max(0.0, height) * 0.32, 9, dt)
  c.zoomG.follow(c.zoom, 12, dt)
  c.far = c.farG.follow(c.wantFar, if c.wantFar > c.farG.x: 6.0 else: 10.0, dt)
  if abs(c.far - c.wantFar) < 5e-4 and abs(c.farG.v) < 0.001:
    c.far = c.wantFar
    c.farG.jump(c.far)
  c.on = ground(c.x.x + c.leanX.x, c.z.x + c.leanZ.x)
  c.focus = c.inside(c.on)
  c.lean(dt, hasMoon, moon)
  c.trauma = max(0.0, c.trauma - dt * 1.9)
  c.seed += dt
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
  (ground(0, -c.side), ground(c.side, 0))
