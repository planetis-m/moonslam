## The moon: its face, the dents a blow leaves, its legs, and how it rolls
## while it keeps looking at the camera. The model is `render_moon_moon`.

import std/math
import kit/springs
import ../core/[chance, kinds]
import maths, moon_moods

export moon_moods

const
  # which bone is which; the pairs begin with the left one
  BallBone = 0
  NoseBone = 1
  CheekBone = 2
  EyeBone = 4
  LidBone = 6
  BagBone = 8
  BrowBone = 10
  CornerBone = 16
  UpBone = 18
  LowBone = 21
  ChinBone = 24
  HaloBone = 25
  DropBone = 26
  LegBone = 29
  TongueBone = 31
  MoonBones* = 32
  # where things are on the face, those on the left
  Brows = [Vec2(x: 0.3, y: 0.9), Vec2(x: 1.1, y: 1.22), Vec2(x: 2.02, y: 1.1)]
  Corner = Vec2(x: 1.02, y: -1.52)
  Side = Vec2(x: 0.62, y: -1.22)
  Middle = Vec2(x: 0, y: -1.16)
  Lips = [Corner, Side, Middle, Vec2(x: -0.62, y: -1.22), Vec2(x: -1.02, y: -1.52)]
  ChinAt = Vec2(x: 0, y: -2.06)
  Cheek = Vec2(x: 1.62, y: -0.86)
  NoseAt = Vec2(x: 0, y: -0.36)
  LegX: float32 = 0.98
  LegY*: float32 = -2.05
  LegLong*: float32 = 2.05
  # how fast and how damped each part of the face follows the mood
  Paces: FaceParts = [17'f32, 17, 17, 17, 17, 30, 17, 26, 26, 26, 24, 12,
    20, 15, 17, 24, 21, 17, 17, 17, 17, 17, 17, 16, 9, 11]
  Damps: FaceParts = [0.66'f32, 0.66, 0.66, 0.66, 0.66, 0.86, 0.66, 0.8, 0.8, 0.42, 0.6, 1,
    0.6, 0.5, 0.66, 0.52, 0.55, 0.66, 0.66, 0.66, 0.66, 0.66, 0.66, 0.6, 1, 1]

type
  Dent* = object
    ## How the ball is squashed: a symmetric stretch in six numbers (along x,
    ## y and z, then xy, xz and yz) and a shift.
    x, v, aim: array[9, float32]

  MoonFace* = object
    now*: FaceParts
    springs: array[FacePart, Spring]
    time: Seconds
    blink, next: float32       ## seconds since the last blink and to the next
    chance: Chance
    lids*, wrinkles*: Vec4     ## `uLids`, `uWrinkle`
    upper*, lower*: array[5, Vec2]  ## the lips: `uUp`, `uLow`

  MoonView* = object
    ## What the moon is told every frame.
    dt*: float32
    at*: Vec3                  ## its middle
    turn*: Quat                ## see `MoonRoll`
    size*: float32 = 1
    look*: Vec3                ## what it looks at
    full*: float32 = 1         ## the phase, 0 new to 1 full
    legs*: float32             ## 0 none to 1 out
    heading*, stride*: float32
    eye*, right*: Vec3         ## the camera and its axis to the right

  MoonRig* = object
    face*: MoonFace
    dent*: Dent
    sockets: array[2, Place]
    unrest: array[MoonBones, Place]  ## takes each bone from its rest pose to the origin
    time: Seconds
    halo: float32
    gazeX, gazeY, lit: Spring
    # for the shader
    at*: Vec4                  ## `uAt`
    turned*: Axes              ## `uTurn`
    light*: Vec4               ## `uLit`
    gaze*: array[2, Vec4]      ## `uGazeL`, `uGazeR`
    spin*: Vec4                ## `uSpin`

  MoonRoll* = object
    ## How it is turned.
    q*: Quat
    twist, turnX, turnY, turnZ: Spring
    time: Seconds

proc stretched(p: Place; x, y, z: float32): Place =
  Place(axes: p.axes.scaled(vec3(x, y, z)), at: p.at)

proc onBall(x, y, out1: float32): Vec3 =
  ## A point of the flat face, wrapped round the ball.
  let far = length(x, y)
  let angle = far / MoonRadius
  let share = if far > 1e-6: sin(angle) / far else: 1 / MoonRadius
  result = vec3(x * share, y * share, cos(angle)) * (MoonRadius + out1)

proc facePlace(x, y: float32; out1: float32 = 0; turn: float32 = 0): Place =
  ## The same with axes: z out of the ball, y up the face.
  let at = onBall(x, y, out1)
  let z = unit(at)
  let x = unit(vec3(z.z, 0, -z.x))
  let y = cross(z, x)
  let (c, s) = (cos(turn), sin(turn))
  result = Place(axes: Axes(x: x * c + y * s, y: y * c - x * s, z: z), at: at)

proc socket(side: float32): Place =
  let at = onBall(side, 0.14, -0.36)
  let out1 = unit(at)
  let z = unit(out1 + (Upright.z - out1) * 0.6)
  let x = unit(vec3(z.z, 0, -z.x))
  result = Place(axes: Axes(x: x, y: cross(z, x), z: z), at: at)

proc initMoon*(seed: int): MoonRig =
  result = default(MoonRig)
  for i in 0..<MoonBones: result.unrest[i] = place(Zero)
  template rest(bone: int; at: Place) = result.unrest[bone] = at.inverse
  rest NoseBone, facePlace(NoseAt.x, NoseAt.y)
  rest ChinBone, facePlace(ChinAt.x, ChinAt.y)
  for i in 0..<2:
    let side = sideOf(i)
    result.sockets[i] = socket(side)
    for bone in [EyeBone, LidBone, BagBone]: rest bone + i, result.sockets[i]
    rest CheekBone + i, facePlace(Cheek.x * side, Cheek.y)
    rest LegBone + i, place(vec3(LegX * side, LegY, 0))
    for k in 0..<3: rest BrowBone + i * 3 + k, facePlace(Brows[k].x * side, Brows[k].y)
    rest CornerBone + i, facePlace(Corner.x * side, Corner.y)
    for bone in [UpBone, LowBone]: rest bone + i * 2, facePlace(Side.x * side, Side.y)
  for bone in [UpBone + 1, LowBone + 1, TongueBone]: rest bone, facePlace(Middle.x, Middle.y)
  result.face.now = RestFace
  for part in FacePart: result.face.springs[part] = startAt(RestFace[part])
  result.face.blink = 9
  result.face.next = 2
  result.face.chance.seed = uint32(seed)
  result.gazeX = startAt(0)
  result.gazeY = startAt(0)
  result.lit = startAt(2.74)

# -----------------------------------------------------------------------------
# The face

proc kick*(f: var MoonFace; part: FacePart; much: float32) = f.springs[part].v += much

proc go*(f: var MoonFace; mood: MoonMood; more: FaceParts; haste, dt: float32) =
  ## On to `mood`, with `more` added to it.
  for part in FacePart:
    f.now[part] = f.springs[part].follow(Faces[mood][part] + more[part], Paces[part] * haste, dt,
      Damps[part])
  f.time += dt
  f.blink += dt
  f.next -= dt
  if f.next < 0:
    f.blink = 0
    f.next = 1.6 + 3.8 * f.chance.roll

proc tilted(x, z: float32): Place = turnAbout(Upright.z, z) * turnAbout(Upright.x, x)

func slope(a, b: Vec2): float32 = arctan2(b.y - a.y, b.x - a.x)

proc writeFace(m: var MoonRig; ball: Place; bones: var openArray[Mat4]) =
  ## Everything but the halo, the drops and the legs.
  template put(bone: int; at: Place) = bones[bone] = (ball * at * m.unrest[bone]).matrix
  let now = m.face.now
  let aside = now[MouthSide]
  let cheeks = now[Cheeks]
  let puff = now[Puff]
  bones[BallBone] = ball.matrix
  put NoseBone, facePlace(NoseAt.x + aside * 0.12, NoseAt.y + 0.12 * now[Nose] + 0.04 * puff, 0,
    aside * -0.12).stretched(1 + 0.14 * now[Nose], 1 - 0.05 * now[Nose], 1 + 0.05 * now[Nose])
  # the eyes, their lids and brows
  let blink = m.face.blink
  let shut = if blink < 0.06: smoother(blink / 0.06) else: 1 - smoother((blink - 0.06) / 0.13)
  let blinks = shut * clamp((1.3 - now[LidsOpen]) * 4, 0, 1) * (1 - now[Dazed])
  var lids, bags = [0'f32, 0]
  for i in 0..<2:
    let side = sideOf(i)
    put CheekBone + i, facePlace((Cheek.x + 0.1 * cheeks) * side,
      Cheek.y + 0.4 * cheeks - 0.16 * now[MouthOpen] * (1 - cheeks), 0.05 * cheeks + 0.2 * puff)
      .stretched(1 + 0.16 * puff + 0.04 * cheeks, 1 + 0.2 * puff - 0.1 * cheeks,
        1 + 0.45 * puff + 0.3 * cheeks)
    let socket = m.sockets[i]
    let wide = 1 + 0.1 * now[Eyes]
    put EyeBone + i, (socket * place(vec3(0, 0, now[Eyes] * 0.2))).stretched(wide, wide, wide)
    let open = max(0'f32, now[LidsOpen] + side * now[LidsApart] * 0.5) * (1 - blinks)
    let lid = (-15 + 50 * open) * Degree
    let bag = (-46 + 31 * now[LowLids]) * Degree
    lids[i] = lid
    bags[i] = min(mix(lid - 0.02, bag, smoother(open * 2.6)), lid - 0.02)
    put LidBone + i, socket * tilted(-lid, now[LidTilt] * side)
    put BagBone + i, socket * tilted(-bags[i], now[LidTilt] * side * 0.4)
    let lift = now[BrowApart] * side
    let knit = now[BrowKnit]
    let brow = [vec2(Brows[0].x - knit, Brows[0].y + now[BrowIn] + lift * 0.7),
      vec2(Brows[1].x - knit * 0.4, Brows[1].y + now[BrowMid] + lift),
      vec2(Brows[2].x, Brows[2].y + now[BrowOut] + lift * 0.8)]
    for k in 0..<3:
      let (a, b) = (max(0, k - 1), min(2, k + 1))
      put BrowBone + i * 3 + k, facePlace(brow[k].x * side, brow[k].y,
        (if k == 0: 0.18 * max(0'f32, -now[BrowIn]) else: 0'f32),
        (slope(brow[a], brow[b]) - slope(Brows[a], Brows[b])) * side)
  m.face.lids = vec4(lids[0], lids[1], bags[0], bags[1])
  # the mouth
  let open = max(0'f32, now[MouthOpen])
  let round = now[MouthRound]
  let corners = now[Corners]
  let crooked = now[MouthCrooked] * 0.1
  let lift = now[UpperLip]
  let wide = Corner.x * now[MouthWide] * (1 - 0.1 * min(1'f32, now[MouthOpen]))
  let half = wide * mix(Side.x / Corner.x, 0.98, round)
  let high = Corner.y + corners + 0.26 * round * (1 - min(1'f32, open)) - 0.4 * open + 0.12 * round
  let middle = Middle.y - 0.26 * corners
  let sides = middle - (Middle.y - Side.y) * (1 - 0.7 * round) + 0.1 * corners
  let upper = [vec2(aside + wide, high), vec2(aside + half, sides + lift - crooked),
    vec2(aside, middle + lift * 1.08 + crooked * 1.5), vec2(aside - half, sides + lift - crooked),
    vec2(aside - wide, high)]
  let lower = [upper[0], vec2(aside + half * 0.98, sides - open - crooked),
    vec2(aside, middle - open + crooked * 1.5), vec2(aside - half * 0.98, sides - open - crooked),
    upper[4]]
  let pout = 0.16 * now[Pout]
  for i in 0..<3:
    let flat = slope(Lips[i + 2], Lips[i])
    put UpBone + i, facePlace(upper[i + 1].x, upper[i + 1].y, pout,
      slope(upper[i + 2], upper[i]) - flat)
    put LowBone + i, facePlace(lower[i + 1].x, lower[i + 1].y, pout * 1.3,
      slope(lower[i + 2], lower[i]) - flat)
  for i in 0..<2: put CornerBone + i, facePlace(upper[i * 4].x, upper[i * 4].y, pout * 0.5)
  m.face.upper = upper
  m.face.lower = lower
  let tongue = smoother((now[Tongue] - 0.55) / 0.45)
  if tongue < 0.002: bones[TongueBone] = Mat4()
  else:
    let thick = max(0.02'f32, tongue)
    put TongueBone, (facePlace(aside, lower[2].y + 0.05, pout * 1.3 - 0.06) *
      tilted(0.1 * wave(m.face.time, 7) - 0.25 * (1 - tongue), 0.09 * wave(m.face.time, 4.41)))
      .stretched(0.55 + 0.45 * tongue, thick, thick)
  put ChinBone, facePlace(ChinAt.x + aside * 0.7, ChinAt.y - 0.8 * open + 0.06 * now[Pout],
    0.04 * now[Pout])
  m.face.wrinkles = vec4(smoother((now[BrowIn] + now[BrowMid]) * 1.5), smoother(-now[BrowIn] * 4),
    smoother((now[LowLids] + cheeks - 0.7) * 1.4), smoother(now[Pout] * 1.6 - 0.4))

# -----------------------------------------------------------------------------
# Dents

proc add(to: var array[9, float32]; way: Vec3; much, along: float32) =
  let pressed = way * (-1.5 * much)
  let shift = way * (-much * MoonRadius * along)
  let change = [much / 2 + pressed.x * way.x, much / 2 + pressed.y * way.y,
    much / 2 + pressed.z * way.z, pressed.x * way.y, pressed.x * way.z, pressed.y * way.z,
    shift.x, shift.y, shift.z]
  for i in 0..<9: to[i] += change[i]

proc hit*(d: var Dent; way: Vec3; much: float32; along: float32 = 1) =
  ## A blow against the side that `way` points to; `along` says how far it
  ## shifts the ball.
  add d.v, way, much * 27, along

proc hold*(d: var Dent; way: Vec3; much: float32; along: float32 = 1) =
  ## Keeps it squashed for this frame.
  add d.aim, way, much, along

proc step(d: var Dent; dt: float32) =
  const
    Wave: float32 = 20.386153
    Decay: float32 = 5.04
  let fade = exp(-Decay * dt)
  let (s, c) = (sin(Wave * dt), cos(Wave * dt))
  for i in 0..<9:
    let off = d.x[i] - d.aim[i]
    let aside = (d.v[i] + Decay * off) / Wave
    d.x[i] = d.aim[i] + (off * c + aside * s) * fade
    d.v[i] = ((aside * Wave - Decay * off) * c - (off * Wave + Decay * aside) * s) * fade
    d.aim[i] = 0

# -----------------------------------------------------------------------------
# The whole

func bounded(x, cap: float32): float32 = cap * tanh(x / cap)

proc leg(v: MoonView; side: float32; at: Vec3): Place =
  let step = v.stride + (if side > 0: 0'f32 else: Pi)
  let bent = max(0'f32, cos(step))
  let wide = min(1'f32, v.legs * 1.2)
  result = (Place(axes: aboutAxis(Upright.y, v.heading), at: at) *
    place(vec3(LegX * side, LegY * min(1'f32, v.legs * 1.4), 0)) *
    turnAbout(Upright.x, -0.85 * sin(step) * v.legs))
    .stretched(wide, v.legs * (1 - 0.34 * bent), wide)

proc update*(m: var MoonRig; v: MoonView; bones: var openArray[Mat4]) =
  ## Goes on by `v.dt` and writes `MoonBones` matrices. Move the face on with
  ## `go` first.
  m.time += v.dt
  step m.dent, v.dt
  let dent = m.dent.x
  let at = v.at + vec3(dent[6], dent[7], dent[8]) * v.size
  let squash = Axes(x: vec3(1 + dent[0], dent[3], dent[4]), y: vec3(dent[3], 1 + dent[1], dent[5]),
    z: vec3(dent[4], dent[5], 1 + dent[2]))
  m.turned = axesOf(v.turn)
  let ball = Place(axes: (squash * m.turned).scaled(vec3(v.size, v.size, v.size)), at: at)
  m.at = vec4(at.x, at.y, at.z, v.size)
  # the eyes
  let socket = m.sockets[0].at
  let to = (v.look - at).seenFrom(m.turned) - vec3(0, socket.y, socket.z * 0.6)
  follow m.gazeX, bounded(arctan2(to.x, max(to.z, -0.4 * abs(to.x))), 0.62), 38, v.dt
  follow m.gazeY, bounded(arctan2(to.y, max(0.2'f32, length(to.x, to.z))), 0.5), 38, v.dt
  let pupils = m.face.now[Pupils] * (1 + 0.012 * wave(m.time, 9.1))
  let (up, level) = (sin(m.gazeY.x), cos(m.gazeY.x))
  for i in 0..<2:
    let yaw = m.gazeX.x - 0.05 * sideOf(i)
    m.gaze[i] = vec4(sin(yaw) * level, up, cos(yaw) * level, pupils)
  m.spin = vec4(m.face.now[Dazed], float32(m.time * 7.5), max(0'f32, m.face.now[Tongue]), 0)
  # the light comes from the side that keeps the face lit
  let toEye = unit(v.eye - at)
  let right = unit(v.right.across(toEye))
  let above = cross(toEye, right)
  let full = clamp(v.full, 0, 1)
  let ahead = m.turned.z
  follow m.lit, m.lit.x + wrapAngle(
    arctan2(0.2 + dot(ahead, above), dot(ahead, right) - 0.46) - m.lit.x), 11, v.dt
  let light = (above * sin(m.lit.x) + right * cos(m.lit.x)) * (2 * sqrt(full * (1 - full))) +
    toEye * (2 * full - 1)
  m.light = vec4(light.x, light.y, light.z, -1.4 * smoother((full - 0.88) / 0.12))
  writeFace m, ball, bones
  # stars round its head
  let stars = m.face.now[Stars]
  if stars > 0.01:
    m.halo += v.dt * 3.4
    let size = 2.55 * stars * v.size
    bones[HaloBone] = (Place(axes: Axes(x: right, y: above, z: toEye),
      at: at + (above * 1.75 + toEye * 0.9) * v.size) *
      turnAbout(Upright.x, -0.42) * turnAbout(Upright.y, m.halo)).stretched(size, size, size).matrix
  else: bones[HaloBone] = Mat4()
  let sweat = m.face.now[Sweat]
  for i in 0..<3:
    if sweat < 0.02: bones[DropBone + i] = Mat4()
    else:
      let n = float32(i)
      let along = m.time * 0.85 + n * 0.37
      let gone = float32(along - floor(along))
      let side: float32 = if i == 1: 1 else: -1
      let way = unit(vec3(side * (1.35 + 0.18 * n + gone * 0.5), 1.75 - 0.2 * n, 2))
      let size = sweat * smoother(gone * 6) * smoother((1 - gone) * 5) * 1.15
      bones[DropBone + i] = place(at - vec3(0, gone * gone * 2.6, 0) +
        m.turned * way * ((MoonRadius * (1 + gone * 0.16) + 0.12) * v.size))
        .stretched(size, size, size).matrix
  for i in 0..<2:
    bones[LegBone + i] =
      if v.legs > 0.01: (v.leg(sideOf(i), at) * m.unrest[LegBone + i]).matrix else: Mat4()

# -----------------------------------------------------------------------------
# Rolling

proc facing(way: Vec3): Quat =
  ## Turned so that the face looks that way, upright.
  let z = unit(way)
  let aside = vec3(z.z, 0, -z.x)
  let x = if dot(aside, aside) < 1e-6: Upright.x else: unit(aside)
  result = quatOf(Axes(x: x, y: cross(z, x), z: z))

proc turnBy(q: var Quat; v: Vec3) =
  ## Turns it about `v` by as many radians as that is long.
  let angle = length(v)
  if angle > 1e-8: q = normalize(rotation(v * (1 / angle), angle) * q)

proc bestTwist(ahead, toEye, rolls: Vec3; now: float32): float32 =
  ## How fast to turn about the upright axis, so that the face looks at the
  ## camera most while the moon rolls on by `rolls` radians a second.
  let speed = length(rolls)
  let most = min(10'f32, 1.2 + 2.2 * speed)
  let time = clamp(2.8 / speed, 0.3, 1.7)
  result = 0
  var best: float32 = -9
  for i in -7..7:
    let share = float32(i) / 7
    let twist = share * most
    let change = (twist - now) / most
    let turn = rolls + vec3(0, twist, 0)
    let pace = length(turn)
    let axis = turn * (1 / pace)
    let still = dot(ahead, axis) * dot(toEye, axis)
    let along = dot(ahead, toEye) - still
    let across = dot(cross(axis, ahead), toEye)
    var seen = -0.02 * share * share - 0.012 * change * change
    for k in 1..7:
      let angle = pace * time * float32(k) / 7
      seen += min(0.85'f32, still + along * cos(angle) + across * sin(angle)) / 7
    if seen > best:
      best = seen
      result = twist

proc face*(m: var MoonRoll; way: Vec3) =
  ## Starts out looking that way.
  m.q = facing(way)
  m.twist = startAt(0)
  m.turnX = startAt(0)
  m.turnY = startAt(0)
  m.turnZ = startAt(0)

proc step*(m: var MoonRoll; dt: float32; by, v, toEye, way: Vec3; free: float32;
    haste: float32 = 1) =
  ## Rolls `by` that much on the ground, at the speed `v`. `free` says how far
  ## it may turn itself towards `way`; while it rolls fast it twists so that
  ## the face passes the camera (`toEye`) more often.
  let rolls = cross(Upright.y, v) * (1 / MoonRadius)
  let fast = length(rolls)
  turnBy m.q, cross(Upright.y, by) * (1 / MoonRadius)
  var twist: float32 = 0
  if fast > 0.12:
    twist = bestTwist(axesOf(m.q).z, toEye, rolls, m.twist.x) * smoother((fast - 0.12) * 2.5)
  follow m.twist, twist, 12, dt
  turnBy m.q, vec3(0, m.twist.x * dt, 0)
  # what is left to turn, about which axis and how fast
  var left = facing(way) * inverse(m.q)
  if left.w < 0: left = -left
  let axis = vec3(left.x, left.y, left.z)
  let angle = 2 * arctan2(length(axis), left.w)
  let speed = free * min(2.6'f32, 1.9 * haste / max(1e-6'f32, angle)) * angle *
    (1 + 0.55 * wave(m.time, 8.5) * smoother(angle * 1.5))
  let goal = unit(axis) * speed
  m.time += dt
  let pace = 7 + 5 * haste
  follow m.turnX, goal.x, pace, dt
  follow m.turnY, goal.y, pace, dt
  follow m.turnZ, goal.z, pace, dt
  turnBy m.q, vec3(m.turnX.x, m.turnY.x, m.turnZ.x) * dt
