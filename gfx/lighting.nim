## Sun, moonlight, lamps and glows: everything the shaders share in a frame,
## and the points of view of the shadow maps.

import std/[colors, math]
import kit/geometry
import ../core/points
import camera, palette

const
  LightSlots = 14
  ShadeSlots = 4
  EyeSlots = 4
  GlowSlots = 10
  LampTiles* = 3       ## lights with a shadow
  MaxGlows = 64
  SunDepth = 170.0
  TallestCaster = 6.0
  NearColumns = 32     # squares of the ground that know their lights
  NearRows = 20
  NearSize = 4.0       # metres
  NearCells = NearColumns * NearRows

type
  Sheet* = object
    ## Mirrors the block in shaders/parts/sheet.glsl.
    cam*, look*, view*, print*, sunMap*: Vec4
    sunM*: Mat4
    tileM*: array[LampTiles, Mat4]
    tile*: array[LampTiles, Vec4]
    sun*, sweep*, count*: Vec4
    light*, lightInk*: array[LightSlots, Vec4]
    shade*: array[ShadeSlots, Vec4]
    eye*: array[EyeSlots, Vec4]
    glow*, glowInk*: array[GlowSlots, Vec4]
    viewMatrix*, projectionMatrix*, unproject*: Mat4
    near*: array[NearCells div 2, uint32]

  LampKind* {.pure.} = enum
    Lighthouse, Core, Carried

  Lamp* = object
    ## Something that lights the night. Keep a building's place in the list:
    ## its light dims and returns over time by position.
    kind*: LampKind
    p*: Point
    alive*: bool = true
    radius*: float64  ## of a carried light; a building's is known

  Disc* = object
    p*: Point
    y*: float64
    radius*: float64

  Sky* = object
    ## What the frame's light depends on.
    now*, dt*: float64
    team*: int            ## whose side the sun shines from
    night*: float64       ## 0 day to 1 night
    eclipse*: float64     ## 0 to 1
    focus*: Point         ## the middle of the picture
    far*: float64         ## the camera's
    moon*: MoonAt
    moonShines*: bool     ## in play, in plain view and not eclipsed
    lamps*: seq[Lamp]
    shades*: seq[Disc]    ## pools of darkness
    eyes*: seq[Disc]      ## where your team sees from in the dark

  Glow = object
    at, ink: Vec4

  Box = object
    w, h: float64

  Lighting* = object
    sheet*: Sheet
    sunEye*: ShadowView
    lampEyes*: array[LampTiles, ShadowView]
    dims: seq[float64]
    glows: seq[Glow]
    moonlight: float64
    night, eclipse: float64
    falls, darkens: bool
    ring: Vec3
    hasRing: bool
    box: Box

  ShadowView* = object
    ## A camera that sees what a light reaches.
    used*: bool
    matrix*: Mat4  ## from the world to clip space
    at*: Vec3

# -----------------------------------------------------------------------------

proc shadowUv(m: Mat4): Mat4 =
  ## Clip space to the shadow map's own 0..1, whose rows run down.
  let toMap = Mat4(m: [[0.5, 0, 0, 0], [0, -0.5, 0, 0], [0, 0, 1, 0],
    [0.5, 0.5, 0, 1]])
  result = toMap * m

func lerped(night: float64): float64 =
  if night >= 0.9: return 1
  var t = sqrt(2 * max(0.0, night)) * 1.2
  for n in 0..<6:
    t = max(1e-4, t - (1 - (1 + t) * exp(-t) - night) / (t * exp(-t)))
  result = min(1.0, t / 3.89)

proc sweepFrom*(l: var Lighting; at: Point; radius: float64) =
  ## This frame night spreads from a circle rather than across the arena.
  l.ring = vec3(at.x, at.z, float32(radius))
  l.hasRing = true

proc glow*(l: var Lighting; at: Vec3; radius: float32; color: Color;
    strength: float32 = 1) =
  ## A short burst of coloured light, for this frame only.
  if l.glows.len < MaxGlows and strength > 0.01 and radius > 0.05:
    var ink = vec(color)
    ink.w = min(1, strength)
    add l.glows, Glow(at: vec4(at.x, at.y, at.z, radius), ink: ink)

proc sweep(l: var Lighting; sky: Sky; side: float64) =
  ## Where day turns into night.
  if abs(sky.night - l.night) > 1e-6: l.falls = sky.night > l.night
  if abs(sky.eclipse - l.eclipse) > 1e-6: l.darkens = sky.eclipse > l.eclipse
  l.night = sky.night
  l.eclipse = sky.eclipse
  let n = lerped(if l.falls: sky.night else: 1 - sky.night)
  let r = min(1.0, -ln(max(1e-6,
    if l.darkens: 1 - sky.eclipse else: sky.eclipse)) / 3)
  let isNight = l.falls and n >= 1
  let isDark = l.darkens and r >= 1
  let ring = l.hasRing
  l.hasRing = false
  if ring and n >= 1 and not isNight:
    l.sheet.sweep = vec4(l.ring.x, l.ring.y, l.ring.z, -1)
    return
  var (share, dark) = (1.0, false)
  if isNight or isDark: dark = true
  elif n < 1: (share, dark) = (n, l.falls)
  elif r < 1: (share, dark) = (r, l.darkens)
  if share >= 1:
    let edge: float32 = if dark: -1000 else: 1000
    l.sheet.sweep = vec4(0, 0, edge, 0)
    return
  let (x, z) = (0.26 * side, 0.9656 * side)
  let d = sky.focus.x * x + sky.focus.z * z
  let f = share * 2 - 1
  let p = d + (47 + abs(d)) * (0.5 * f + 0.5 * f * f * f)
  let m = if dark: -1.0 else: 1.0
  let way: float32 = if dark: 1 else: 2
  l.sheet.sweep = vec4(float32(x * m), float32(z * m), float32(p * m), way)

proc put(l: var Lighting; slot: int; p: Point; h, radius, warm: float64) =
  l.sheet.light[slot] = vec4(p.x, float32(h), p.z,
    float32(radius))
  l.sheet.lightInk[slot].x = float32(warm)

proc findNear(l: var Lighting) =
  ## Which lights can matter in each square of the ground: those that reach
  ## it, and those that may be the nearest one somewhere in it.
  for i in 0..<l.sheet.near.len: l.sheet.near[i] = 0
  if l.sheet.sweep.z >= 900: return
  let used = int(l.sheet.count.x)
  for cell in 0..<NearCells:
    let x = (float64(cell mod NearColumns - NearColumns div 2) + 0.5) * NearSize
    let z = (float64(cell div NearColumns - NearRows div 2) + 0.5) * NearSize
    var near, far: array[LightSlots, float64] = default(array[LightSlots, float64])
    var (edge, share) = (1e30, 1e30)
    for i in 0..<used:
      let light = l.sheet.light[i]
      if light.w >= 0.01:
        let radius = float64(light.w)
        let across = abs(float64(light.x) - x)
        let along = abs(float64(light.z) - z)
        near[i] = hypot(max(0.0, across - NearSize / 2),
          max(0.0, along - NearSize / 2))
        far[i] = hypot(across + NearSize / 2, along + NearSize / 2)
        edge = min(edge, far[i] - radius)
        share = min(share, far[i] / radius)
    var bits = 0'u32
    for i in 0..<used:
      let radius = float64(l.sheet.light[i].w)
      if radius >= 0.01 and (near[i] < radius + 1 or near[i] - radius <= edge or
          near[i] / radius <= share):
        bits = bits or (1'u32 shl i)
    l.sheet.near[cell div 2] = l.sheet.near[cell div 2] or
      (bits shl ((cell and 1) * 16))

proc pickGlows(l: var Lighting; focus: Point) =
  ## The glows nearest to the middle of the picture.
  let count = min(GlowSlots, l.glows.len)
  for slot in 0..<count:
    var (best, least) = (slot, Far)
    for i in slot..<l.glows.len:
      let dx = l.glows[i].at.x - focus.x
      let dz = l.glows[i].at.z - focus.z
      if dx * dx + dz * dz < least:
        (best, least) = (i, dx * dx + dz * dz)
    swap(l.glows[slot], l.glows[best])
    l.sheet.glow[slot] = l.glows[slot].at
    l.sheet.glowInk[slot] = l.glows[slot].ink
  l.sheet.count.w = float32(count)
  l.glows.shrink(0)

proc light*(l: var Lighting; sky: Sky) =
  ## Works out the frame's light.
  const
    LampHeight: array[LampKind, float64] = [6.6, 7.4, 2.6]
    LampRadius: array[LampKind, float64] = [14.0, 16.0, 0.0]
    MoonHeight = 2.8 * 2 + 0.6
    MoonRadius = 11.0
    SeenInDark = 11.0
  let side = if sky.team == 1: -1.0 else: 1.0
  let sun = normalize(vec3(float32(-0.62 * side), 0.5, float32(-0.4 * side)))
  l.sheet.sun = vec4(sun.x, sun.y, sun.z, 0)
  l.sheet.print.y = float32(sky.now)
  l.sheet.print.z = float32(sky.far)
  l.sweep(sky, side)
  let shines: float64 = if sky.moonShines: 1 else: 0
  l.moonlight += (shines - l.moonlight) * (1 - exp(-sky.dt * 14))
  l.put(0, sky.moon.p, float64(sky.moon.h) + MoonHeight,
    if l.moonlight > 0.02: MoonRadius * min(1.0, l.moonlight * 1.02) else: 0, 0)

  # Buildings by how near they are: the first two cast shadows.
  var used = 1
  for i in 0..<sky.lamps.len:
    if i >= l.dims.len: add l.dims, 1
    if sky.lamps[i].kind != Carried:
      let alive: float64 = if sky.lamps[i].alive: 1 else: 0
      l.dims[i] += (alive - l.dims[i]) * (1 - exp(-sky.dt * 7))
  var last = (-1.0, -1)
  while used < LightSlots:
    var next = (1e30, -1)
    for i, lamp in sky.lamps:
      if lamp.kind != Carried and l.dims[i] > 0.02:
        let d = (float64(distance(lamp.p, sky.focus)), i)
        if (d[0] > last[0] or (d[0] == last[0] and i > last[1])) and
            d[0] < next[0]:
          next = d
    if next[1] < 0: break
    last = next
    let lamp = sky.lamps[next[1]]
    l.put(used, lamp.p, LampHeight[lamp.kind], LampRadius[lamp.kind] *
      min(1.0, l.dims[next[1]] * 1.02), 1)
    inc used
  while used < LampTiles:
    l.put(used, sky.moon.p, 1, 0, 1)
    inc used
  for lamp in sky.lamps:
    if lamp.kind == Carried and used < LightSlots:
      l.put(used, lamp.p, LampHeight[Carried], lamp.radius, 1)
      inc used
  l.sheet.count.x = float32(used)
  findNear l

  let shades = min(ShadeSlots, sky.shades.len)
  for i in 0..<shades:
    let d = sky.shades[i]
    l.sheet.shade[i] = vec4(d.p.x, float32(d.y), d.p.z,
      float32(d.radius))
  let eyes = min(EyeSlots, sky.eyes.len)
  for i in 0..<eyes:
    let d = sky.eyes[i]
    l.sheet.eye[i] = vec4(d.p.x, float32(d.y), d.p.z,
      float32(SeenInDark))
  l.sheet.count.y = float32(shades)
  l.sheet.count.z = float32(eyes)
  l.sheet.print.w = if eyes > 0: float32(max(0.0, 1 - sky.far * 1.4)) else: 0
  l.pickGlows(sky.focus)

# -----------------------------------------------------------------------------
# Points of view

proc aimSheet*(l: var Lighting; eye: Eye; width, height: int;
    perPoint, perPixel: float64) =
  ## `perPoint` and `perPixel` are how many pixels the picture has for each of
  ## the window's points and pixels.
  let p = projection(eye)
  l.sheet.cam = vec4(eye.at.x, eye.at.y, eye.at.z, 0)
  l.sheet.look = vec4(-eye.back.x, -eye.back.y, -eye.back.z, 0)
  l.sheet.view = vec4(float32(width), float32(height),
    float32(height) / 2 * p.m[1][1], float32(perPoint))
  l.sheet.viewMatrix = viewMatrix(eye)
  l.sheet.projectionMatrix = p
  l.sheet.unproject = unprojection(eye)
  let away = min(120.0, max(2.0, float64(eye.at.y) /
    max(0.12, float64(eye.back.y))))
  l.sheet.print.x = float32(max(3.6 * max(1.0, perPixel),
    2.6 * perPoint) *
    min(1.5, max(1.0, pow(12 / away, 0.36))))

proc ortho(right, up, back, at: Vec3; w, h, depth: float32): Mat4 =
  let view = viewMatrix(Eye(at: at, right: right, up: up, back: back, fov: 0,
    aspect: 1, near: 0, far: 1))
  let flat = Mat4(m: [[2 / w, 0, 0, 0], [0, 2 / h, 0, 0],
    [0, 0, -1 / depth, 0], [0, 0, 0, 1]])
  result = flat * view

proc snapped(size, before: float64): float64 =
  ## Sizes in steps, so that the map doesn't swim as the view changes.
  result = pow(1.12, ceil(ln(size + 0.4) / ln(1.12)))
  if before >= size + 0.3 and before < result * 1.13:
    result = before

proc aimSun(l: var Lighting; eye: Eye; size: int) =
  ## Fits the sun's map around the ground in view.
  let sun = l.sheet.sun
  let way = vec3(-sun.x, -sun.y, -sun.z)
  let right = normalize(vec3(-way.z, 0, way.x))
  let up = normalize(cross(right, way))
  var (n, r, i, a) = (1e9, -1e9, 1e9, -1e9)
  let most = 13 + 1.7 * max(0.0, float64(eye.at.y))
  for corner in 0..<8:
    let across: float32 = if (corner and 1) != 0: 1 else: -1
    let upward: float32 = if (corner and 2) != 0: 1 else: -1
    let d = rayThrough(eye, across, upward)
    let level = if (corner and 4) != 0: TallestCaster else: 0.0
    var f = if d.y < -0.001: (level - float64(eye.at.y)) / float64(d.y)
      else: most
    if f < 0: f = 0.2
    elif f > most: f = most
    let p = vec3(eye.at.x + d.x * float32(f),
      clamp(eye.at.y + d.y * float32(f), 0, float32(TallestCaster)),
      eye.at.z + d.z * float32(f))
    let (x, y) = (float64(dot(p, right)), float64(dot(p, up)))
    n = min(n, x)
    r = max(r, x)
    i = min(i, y)
    a = max(a, y)
  l.box = Box(w: snapped(r - n, l.box.w), h: snapped(a - i, l.box.h))
  let (tx, ty) = (l.box.w / float64(size), l.box.h / float64(size))
  let x = floor((n + r) / 2 / tx + 0.5) * tx
  let y = floor((i + a) / 2 / ty + 0.5) * ty
  let at = right * float32(x) + up * float32(y) - way * 85
  l.sunEye = ShadowView(used: true, at: at,
    matrix: ortho(right, up, -way, at, float32(l.box.w), float32(l.box.h),
      float32(SunDepth)))
  l.sheet.sunM = shadowUv(l.sunEye.matrix)
  l.sheet.sunMap = vec4(float32(size), float32(tx), float32(ty),
    float32(SunDepth))

proc aimLamps(l: var Lighting; eye: Eye; size: int) =
  ## Looks down from each of the first lights.
  for n in 0..<LampTiles:
    let light = l.sheet.light[n]
    l.sheet.tile[n].z = 0
    l.lampEyes[n] = ShadowView(used: false, matrix: Mat4Identity,
      at: vec3(light.x, light.y, light.z))
    let seen = onScreen(eye, vec3(light.x, 0, light.z))
    let room = light.w / max(seen.z * tan(eye.fov * float32(PI) / 360), 0.5)
    if light.w >= 0.05 and seen.z > -light.w and
        abs(seen.x) < 1 + room / eye.aspect * 1.5 and
        abs(seen.y) < 1 + room * 1.5:
      let least: float32 = if n > 0: 0.2 else: 0.75
      let near = max(least, light.y - 6.4)
      let far = light.y + 0.2
      let c = light.w * 1.02 / light.y * near
      let depth = far / (near - far)
      let lens = Mat4(m: [[near / c, 0, 0, 0], [0, near / c, 0, 0],
        [0, 0, depth, -1], [0, 0, depth * near, 0]])
      let view = viewMatrix(Eye(at: l.lampEyes[n].at, right: vec3(1, 0, 0),
        up: vec3(0, 0, -1), back: vec3(0, 1, 0), fov: 0, aspect: 1, near: 0,
        far: 1))
      l.lampEyes[n].used = true
      l.lampEyes[n].matrix = lens * view
      l.sheet.tileM[n] = shadowUv(l.lampEyes[n].matrix)
      l.sheet.tile[n] = vec4(near, far, light.w * 2.04 / float32(size),
        float32(size))

proc aimShadows*(l: var Lighting; eye: Eye; size: int) =
  ## Points the shadow maps: the sun's by day, the lamps' by night, both while
  ## one turns into the other. `size` is the sun map's; a lamp has half.
  l.sunEye.used = false
  for n in 0..<LampTiles:
    l.lampEyes[n].used = false
  if l.sheet.sweep.z > -900:
    l.aimSun(eye, size)
  if l.sheet.sweep.z < 900:
    l.aimLamps(eye, size div 2)
