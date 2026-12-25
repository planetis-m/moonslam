## What the looks paint with besides `effects`: shots with their head and tail,
## shapes held for a frame, charges in the hand, lines and arrows on the ground,
## running rings, stains and rays. Exports `effects`.
##
## A hero's shot:
##
## ```nim
## proc noxCrescent*(fx: var Effects; shot: ShotSeen; gone: float32) =
##   let head = fx.fly(shot, gone, ShotLook(color: Moonlight, tail: 3.4, life: 0.4))
##   fx.spin head, Spun(model: Model.NoxCrescent, extent: 0.6766, spin: vec3(0, 2.2, 0))
## ```
##
## `fly` draws tail, sparks, light and bounces, and a head if the look has one.
## Else what it returns says where a model belongs. Once the shot has ended only
## its tail is left: `isOn` is false, and `spin` does nothing.

import std/math
import kit/geometry
import ../core/[points, pools]
import ../game/[arena, defs, state]
import effects
export effects

type
  Chevrons* = object
    ink*: Color
    every*, size*, reach*: float32
    at*: float32              ## 0 to 1: how far they have moved
    isOutward*: bool
    k*: float32 = 1
    rank*: Rank = Ours

  Route* = object
    ## A line on the ground, or with `isBand` a wide band.
    ink*: Color
    second*: Color = Umber
    width*: float32
    dash*, run*: float32      ## length of a dash with its gap, and its shift
    on*: float32 = 0.62       ## share of a dash that is drawn
    dark*: float32 = 0.8      ## its outline
    k*: float32 = 1
    grow*: float32            ## how much wider each part is
    fades*: bool              ## thins towards its end
    isBand*: bool
    arrows*, tint*: float32   ## of a band
    rank*: Rank = Ours

  Shed* = object
    ## Bits that fall off along the way.
    kind*: BitKind
    every*: float32           ## metres, 0 for none
    size*: float32 = 0.17
    life*: float32 = 0.4
    color*: Color             ## black: the shot's

  ShotLook* = object
    hasHead*: bool
    head*: HeadKind = HeadKind.Orb
    color*, second*: Color
    core*: Color = Cream
    size*: float32            ## 0: from the shot's radius
    width*: float32           ## of the stroke behind, 0: half the size
    tail*: float32            ## length of a flame, 0 for a stroke
    flame*: Color             ## black: `color`
    life*: float32 = 0.45     ## seconds until the stroke dries
    reach*: float32 = 3.4     ## of its light
    isFlat*: bool             ## the stroke lies on the ground
    isQuiet*: bool            ## no burst at the muzzle
    shed*: Shed

  Head* = object
    ## Where the head of a shot is and how it is squeezed.
    isOn*: bool               ## false once the shot has ended
    p*, dir*: Point
    h*: float32
    team*: int8
    seed*, flown*: float32
    turns*: float32           ## grows by 1 a second, faster after bounces
    bounces*: float32         ## 0 to 3.2, eased
    size*, long*: float32     ## what a model is scaled by; `long` is 1.08 at rest
    loud*, heat*: float32     ## 0..1: how sure it hits the player; how vivid it is

  Spun* = object
    ## A model at a shot's head. `spin` counts turns a second about its own axes.
    model*: Model
    size*: float32 = 1
    spin*: Vec3
    extent*: float32          ## a quarter of the model's two longest sides
    star*: float32            ## of the drawn star around it, 0: from `extent`
    core*: Color = Cream
    numbers*: array[8, Vec4]
    count*: int               ## of `numbers`

# Numbers and places

func arrived*(x: float32): float32 =
  ## Fast, then slow.
  let left = 1 - unit(x)
  result = 1 - left * left * left

func toward*(x, goal, pace, dt: float32): float32 =
  ## `x` nearer to `goal`, the faster the higher `pace`.
  goal + (x - goal) * exp(-pace * dt)

func lot*(seed: float32; i, n: int): float32 =
  ## 0 to 1, the same each time.
  fraction(sin(seed * 12.9898 + float32(i) * 78.233 + float32(n) * 37.719) * 43758.547)

func isAt*(fx: Effects; age, t: float32): bool = age >= t and age - fx.dt < t
  ## True in one frame, for what happens `t` seconds into a `Moment`.

func hasJustEnded*(fx: Effects; gone: float32): bool = gone > 0 and gone * EndFor <= fx.dt * 1.01
  ## True in the first frame of a thing's end, for what it leaves behind.

proc spun*(axis: Vec3; angle: float32): Mat4 = mat4(rotation(axis, angle))
  ## A turn about an axis of length 1.

proc turnColumns(m: var Mat4; a, b: range[0..3]; angle: float32) =
  ## Turns the axes `a` and `b` of a place, `a` towards `b`.
  let (c, s) = (cos(angle), sin(angle))
  for i in 0..2:
    let (p, q) = (m.m[a][i], m.m[b][i])
    m.m[a][i] = p * c + q * s
    m.m[b][i] = q * c - p * s

proc turned*(m: Mat4; x, y, z: float32): Mat4 =
  ## Turns a model within its place: about its y, then x, then z axis. Mostly
  ## two of the angles are 0, and there are many such turns in a frame.
  result = m
  if z != 0: turnColumns result, 0, 1, z
  if x != 0: turnColumns result, 1, 2, x
  if y != 0: turnColumns result, 2, 0, y

proc scaled*(m: Mat4; x, y, z: float32): Mat4 =
  result = m
  for i in 0..2:
    result.m[0][i] *= x
    result.m[1][i] *= y
    result.m[2][i] *= z

proc placed*(p: Vec3; dir: Point; size: float32 = 1; long: float32 = 1): Mat4 =
  ## Stands at `p` and looks along `dir`; `long` stretches it that way.
  let wide = size / sqrt(long)
  let deep = size * long
  result = Mat4(m: [[dir.z * wide, 0, -dir.x * wide, 0], [0, wide, 0, 0],
    [dir.x * deep, 0, dir.z * deep, 0], [p.x, p.y, p.z, 1]])

func circle*(p: Point; r: float32; dir = Forward): Area =
  Area(shape: Circle, p: p, r: r, dir: dir)

func deepOf(c: Color; ink: Ink): Color =
  ## A team keeps its deep tone; all else has a dark outline.
  if c == Friend or c == Foe: ink.deep else: Dark

# For this frame

proc hold*(fx: var Effects; h: Held) =
  let ink = fx.inkFor(h.color)
  var x = h.dir
  var y = Vec3()
  if not isNone(h.up):
    let up = upright(h.up)
    if isNone(x): x = if abs(up.y) > 0.9: vec3(1, 0, 0) else: vec3(0, 1, 0)
    x = upright(x - up * dot(x, up))
    y = cross(up, x)
  let shade = if h.second == None: ink.shade else: h.second
  let side = if h.side == None: deepOf(h.color, ink) else: h.side
  let isHoop = h.kind == HeadKind.Hoop
  add fx.frame.held, [vec(h.at.x, h.at.y, h.at.z, fx.now),
    vec(x.x, x.y, x.z, float32(ord(h.kind))), vec(y.x, y.y, y.z, h.seed),
    vec(h.r, 0, if isHoop or h.kind == HeadKind.Charge: h.grown else: h.heat,
      if isHoop and h.points == 0: 7'f32 else: h.points),
    vec(if isHoop: (if h.start == 0: 0.15'f32 else: h.start) else: h.loud, h.stretch, h.pull, 0),
    vec(packed(ink.light), packed(shade), packed(h.core), packed(side))]

proc strokeLook*(fx: var Effects; color: Color): StrokeLook =
  ## A look in the tones of `color`, to change from there.
  let ink = fx.inkFor(color)
  result = StrokeLook(light: ink.light, shade: ink.shade, deep: deepOf(color, ink))

proc stroke*(fx: var Effects; a, b: Vec3; wayA, wayB, ageA, ageB: float32;
    ends: set[StrokeEnd]; look: StrokeLook; into, next: Vec3) =
  ## A piece of a longer stroke. `way` is the distance along all of it, `age` how
  ## long ago it was drawn there; `into` and `next` are its directions at the ends.
  var flags = min(50000'f32, ceil(look.ahead * 64)) * 64
  for e in StrokeEnd:
    if e in ends: flags += float32(1 shl ord(e))
  add fx.frame.strokes, [vec(a.x, a.y, a.z, wayA), vec(b.x, b.y, b.z, wayB),
    vec(into.x, into.y, into.z, ageA), vec(next.x, next.y, next.z, ageB),
    vec(look.width, float32(ord(look.kind)), look.life, flags),
    vec(look.length, look.more, look.much, look.seed),
    vec(packed(look.light), packed(look.shade), packed(look.core), packed(look.deep))]

proc stroke*(fx: var Effects; a, b: Vec3; look: StrokeLook; way: float32 = 0;
    ends: set[StrokeEnd] = {Start, Finish}; age: float32 = 0) =
  ## A single straight one; `way` is where along its length it begins.
  let along = b - a
  stroke fx, a, b, way, way + far(a, b), age, age, ends, look, along, along

proc chevrons*(fx: var Effects; a: Area; c: Chevrons) =
  if c.k <= 0.004: return
  var every = c.every
  if a.shape in {ZoneShape.Circle, Ring}:
    every = Pi * 2 * a.r / max(3'f32, floor(Pi * 2 * a.r / c.every + 0.5))
  add fx.frame.areas[c.rank], [vec(a.p.x, a.p.z, a.dir.x, a.dir.z), vec(a.r, a.w, 0, 0),
    ink(c.ink, c.k), ink(Umber, 0),
    vec(every, if c.isOutward: -c.size else: c.size, c.reach, float32(ord(a.shape) + 16)),
    vec(c.at, 0, 0.8, 0)]

func mitre(a, b: Point): Point =
  let both = a + b
  result = if both.length > 0.02: both * (1 / both.length) else: Point()

proc path*(fx: var Effects; points: openArray[Point]; look: Route) =
  if look.k <= 0.004: return
  var all: float32 = 0
  for i in 1..<len(points): all += distance(points[i - 1], points[i])
  if all < 0.001: return
  var way: float32 = 0
  var width = look.width
  var last = Point()
  for i in 1..<len(points):
    let p = points[i - 1]
    let q = points[i]
    let long = distance(p, q)
    if long >= 1e-4:
      let dir = (q - p) * (1 / long)
      let first = if way > 0: mitre(last, dir) else: Point()
      var j = i + 1
      while j < len(points) and distance(points[j], q) < 1e-4: inc j
      let second = if j < len(points): mitre(dir, direction(q, points[j])) else: Point()
      add fx.frame.areas[look.rank], [vec(p.x, p.z, q.x, q.z),
        vec(first.x, first.z, second.x, second.z), ink(look.ink, look.k), ink(look.second, 0),
        vec(width / 2, way, if look.fades: all else: -all, if look.isBand: 5'f32 else: 4'f32),
        vec(look.dash, look.run, if look.isBand: look.arrows else: look.dark,
          if look.isBand: look.tint else: look.on)]
      way += long
      last = dir
      width *= 1 + look.grow

proc torn*(fx: var Effects; p: Point; r: float32; color: Color; width, deep, tear, seed: float32;
    fine: float32 = 9; rank = Calm) =
  ## A ring with a ragged inner side.
  add fx.frame.areas[rank], [vec(p.x, p.z, 0, 1), vec(r, 0, seed, 0), ink(color, 1),
    ink(Umber, 0), vec(width, deep, tear, 6),
    vec(max(24'f32, floor(18 * sqrt(r) / 6 + 0.5) * 6), fine, 0.8, 0)]

proc sign*(fx: var Effects; s: Sign) =
  if s.size > 0.004:
    let ink = fx.inkFor(s.ink)
    print fx, Signs, [vec(s.at.x, s.at.y, s.at.z, s.size),
      vec(float32(ord(s.kind)), s.turn, s.k, s.least), ink(ink.light, s.wide),
      ink(if s.shade == None: ink.shade else: s.shade, s.pull), vec(s.dx, s.dy, 0, 0)]

# Start it and forget it

proc shout*(fx: var Effects; voice: Voice; text: string; at: Vec3; color: Color;
    size: float32 = 1; life: float32 = 0.7) =
  ## Shows a word made of `ABGHKMNORTW!`, unless another one still stands.
  const Letters = "ABGHKMNORTW!"
  func width(c: char): float32 {.nimcall.} =
    case c
    of 'M', 'W': result = 1.2444
    of '!': result = 0.6324
    else: result = 0.9996
  if fx.now < fx.wordEnds or voice.loud < 0.7: return
  let ink = fx.inkFor(color)
  var x: float32 = 0
  for i in 0..<len(text): x -= width(text[i]) * size / 2
  fx.word.len = 0
  for i in 0..<len(text):
    let m = float32(i) - float32(len(text) - 1) / 2
    let side: float32 = if i mod 2 == 1: 1 else: -1
    let half = width(text[i]) * size / 2
    x += half
    add fx.word, [vec(at.x, at.y, at.z, fx.now),
      vec(x, (0.02 - 0.09 * m * m + 0.08 * side) * size, 0, size),
      vec(float32(Letters.find(text[i])), float32(i) * 0.035, life, 0.05 * side - 0.09 * m),
      vec(packed(ink.light), packed(ink.shade), packed(Cream), packed(deepOf(color, ink)))]
    x += half
  fx.wordEnds = fx.now + float32(len(text)) * 0.035 + life + 0.3

proc flash*(fx: var Effects; voice: Voice; at: Vec3; size: float32; color: Color;
    dur: float32 = 0.2) =
  burst fx, voice, Burst(kind: Glint, at: at, r: size * 0.5, color: Cream, second: color,
    core: White, dur: dur)
  light fx, voice, at, 2 + size * 1.4, color, 0.9, dur * 1.2

proc puffs*(fx: var Effects; voice: Voice; p: Point; reach: float32; count: int;
    size, dur: float32; color: Color; second = None) =
  ## Dust clouds that roll outwards.
  for i in 0..<count:
    let c = float32(i)
    let dir = headingDir((c + 0.3 * sin(c * 7.1)) / float32(count) * Pi * 2)
    burst fx, voice, Burst(kind: Puff, at: offset(p, dir, reach * 0.55).at(size * 0.35),
      dir: dir.at(0.12), go: reach * (0.45 + 0.2 * sin(c * 9.1)),
      r: size * (0.72 + 0.5 * abs(sin(c * 3.3))), color: color, second: second,
      dur: dur * (0.8 + 0.35 * abs(sin(c * 5.7))), delay: float32(i mod 3) * 0.02, pull: 0.1)

proc spikes*(fx: var Effects; voice: Voice; p: Point; reach: float32; count: int;
    high, width: float32; team = NoTeam) =
  ## Wedges that shoot up around `p`: cream ones without a team.
  if voice.loud >= 0.4:
    start fx, Moment(kind: CoreSpikes, voice: voice, p: p, r: reach, nth: int32(count), h: high,
      amount: width, team: team), 0.3

proc drawSpikes*(fx: var Effects; m: Moment; age: float32) =
  var look = fx.strokeLook(if m.team == NoTeam: Cream else: fx.teamColor(m.team))
  look.kind = Wedge
  for i in 0..<int(m.nth):
    let e = float32(i)
    let angle = e / float32(m.nth) * Pi * 2 + 0.4 + 0.3 * sin(e * 5.1)
    let high = m.h * m.voice.size * (0.4 + 0.6 * abs(sin(e * 2.7 + 1)))
    let late = 0.16 * abs(sin(e * 4.3))
    let t = max(0'f32, (age / m.dur - late) / (1 - late))
    let top = high * arrived(t * 1.7)
    let fall = max(0'f32, (t - 0.2) / 0.8)
    let foot = high * fall * sqrt(fall)
    if top - foot >= 0.05:
      let at = offset(m.p, headingDir(angle), m.r)
      look.length = top - foot
      look.more = top - foot
      look.width = m.amount * m.voice.size * (0.6 + 0.9 * abs(sin(e * 1.9 + 0.6))) *
        (1 - t * t * t)
      stroke fx, at.at(foot), at.at(top), look

proc run*(fx: var Effects; voice: Voice; ring: Runner) =
  if voice.loud > 0.3:
    var one = ring
    one.r *= voice.size
    one.width *= voice.size
    one.dur = min(ring.dur, 0.36 * max(1'f32, voice.loud))
    if voice.loud <= 0.7: one.glow = 0
    one.born = fx.now
    one.seed = floor(fx.roll * 97)
    one.teeth = unit(voice.loud * 2.5 - 1.4)
    add fx.runners, one, fx.now + one.dur

proc stain*(fx: var Effects; voice: Voice; spot: Spot) =
  if voice.loud >= 0.32:
    var one = spot
    if spot.dir.x == 0 and spot.dir.z == 0: one.dir = headingDir(fx.roll * Pi * 2)
    one.r *= voice.size
    one.dur = min(spot.dur, 0.5 + 0.5 * min(1'f32, voice.loud))
    if voice.loud <= 0.7: one.glow = 0
    one.born = fx.now
    one.seed = fx.roll
    add fx.spots, one, fx.now + one.dur

proc ray*(fx: var Effects; voice: Voice; ray: Ray) =
  var one = ray
  one.width = ray.width / 2 * voice.size
  one.dur = min(0.4'f32, ray.dur)
  one.born = fx.now
  one.seed = fx.roll * 97
  one.loud = voice.loud
  add fx.rays, one, fx.now + one.dur

proc charge*(fx: var Effects; by: MaybeUnit; charge: Charge) =
  ## Takes the place of the one that `by` has. It goes when the cast is stopped.
  if by != Nobody and by < MaxHeroes:
    fx.charges[by] = charge
    fx.charges[by].born = fx.now

proc dropCharge*(fx: var Effects; by: MaybeUnit) =
  if by != Nobody and by < MaxHeroes: fx.charges[by].dur = 0

proc draw(fx: var Effects; spot: Spot) =
  let age = fx.now - spot.born
  let gone = max(0'f32, 1 - (spot.dur - age) / max(0.25'f32, spot.dur * 0.45))
  let grown = max(0'f32, 1 - exp(-age * 22) * (1 + age * 6))
  let ink = fx.inkFor(spot.color)
  add fx.frame.stains, [vec(spot.p.x, spot.p.z, spot.dir.x, spot.dir.z),
    vec(spot.r, float32(ord(spot.kind)) + (if spot.glow > 0: 0.2'f32 else: 0'f32), grown, gone),
    ink(ink.light, spot.seed), ink(ink.deep, age)]
  if spot.glow > 0:
    glow fx, spot.p.at(0.7), spot.r * 1.7, spot.color,
      min(1'f32, spot.glow) * (1 - gone) * exp(-age * 1.2)

proc draw(fx: var Effects; ring: Runner) =
  let t = unit((fx.now - ring.born) / ring.dur)
  torn fx, ring.p, ring.start + (ring.r - ring.start) * arrived(t), fx.inkFor(ring.color).light,
    ring.width * (1 - t * 0.6), min(ring.r * 0.3, 0.7 + ring.width * 4) * min(1'f32, t * 5) *
      (1 - t * 0.5) * ring.teeth, unit((t - 0.25) / 0.75), ring.seed
  if ring.glow > 0:
    glow fx, ring.p.at(0.8), ring.r * 1.5, ring.color, min(1'f32, ring.glow) * (1 - t)

proc draw(fx: var Effects; ray: Ray) =
  let t = (fx.now - ray.born) / ray.dur
  var look = fx.strokeLook(ray.color)
  look.kind = Beam
  look.width = ray.width
  look.length = far(ray.a, ray.b)
  look.seed = ray.seed
  stroke fx, ray.a, ray.b, look, age = t
  if ray.loud > 0.6:
    glow fx, (ray.a + ray.b) * 0.5, min(9'f32, 2 + look.length * 0.6), ray.color, 0.8 * (1 - t)

proc drawCharge(fx: var Effects; u: HeroId) =
  let charge = fx.charges[u]
  let t = (fx.now - charge.born) / max(0.05'f32, charge.dur)
  if t >= 1 or not fx.heroAt(u): fx.charges[u].dur = 0
  else:
    let above = fx.seen.units[u].p.at(fx.seen.units[u].h + charge.high)
    let at = if charge.high > 0: above else: fx.handOf(u)
    hold fx, Held(kind: HeadKind.Charge, at: at, color: charge.color, second: charge.second,
      r: charge.r * sizeFor(fx.loudness(ground(at), u)), grown: 0.25 + 0.75 * t * t,
      side: fx.ownerColor(u), seed: float32(u), pull: 0.8)

# Shots

func flightOf(fx: Effects; shot: Handle): range[-1..MaxFlights - 1] =
  result = high(fx.flights)
  while result >= 0 and not (fx.flights[result].isOn and fx.flights[result].shot == shot):
    dec result

proc add(f: var Flight; p: Vec3; now: float32) =
  var way: float32 = 0
  if f.len > 0: way = f.points[f.len - 1].way + far(f.points[f.len - 1].p, p)
  if f.len < len(f.points): inc f.len
  else:
    for i in 1..<len(f.points): f.points[i - 1] = f.points[i]
  f.points[f.len - 1] = FlightPoint(p: p, at: now, way: way)

proc lead(f: var Flight; p: Vec3; now: float32) =
  ## Moves the tip on to `p`.
  let last = f.len - 1
  if last > 0:
    # A bent one keeps every place that is far enough from the one before.
    let isNear = far(f.points[last].p, f.points[last - 1].p) < max(0.1'f32, f.look.width * 0.5)
    if not f.isBent or (isNear and f.points[last].at - f.points[last - 1].at < 0.05): f.len = last
  add f, p, now

func heightOf(f: Flight; shot: ShotSeen): float32 =
  if f.isFlat: 0.06'f32 else: shot.h

proc bounceBurst(fx: var Effects; at, off: Point; h: float32; bounces: int; color: Color;
    size: float32; by: MaybeUnit) =
  var gong = -1
  for i in 0..<len(TheArena.gongs):
    if within(TheArena.gongs[i].a, at, TheArena.gongs[i].r + 1.2): gong = i
  let much = float32(min(4, bounces))
  let voice = fx.voice(at, 1, 0.2, by)
  let p = offset(at, off, -0.3).at(h)
  burst fx, voice, Burst(kind: Pop, at: p, r: (0.8 + 0.2 * much) * size, color: color,
    points: 9 + much * 2, dur: 0.2, pull: 1.4)
  spray fx, voice, Spray(kind: Spark, at: p, count: 4 + 2 * int(much), color: Cream,
    second: if gong >= 0: Gold else: color, speed: 9 + 2 * much, dir: vec3(off.x, 0.25, off.z),
    spread: 1.25, up: 2, life: 0.3, size: 0.1)
  light fx, voice, at.at(h), 3.4 + much, color, 1, 0.2
  if gong >= 0 and voice.loud > 0.7:
    burst fx, voice, Burst(kind: Hoop, at: p, start: 0.6, color: Gold, dur: 0.22,
      r: TheArena.gongs[gong].r + 0.3 + 0.15 * much, pull: 1.2)

proc begin(fx: var Effects; shot: ShotSeen; look: ShotLook; size: float32): FlightId =
  ## A new flight, in the place of the oldest if there are too many.
  result = 0
  for i in 0..<len(fx.flights):
    if fx.flights[result].isOn and
        (not fx.flights[i].isOn or fx.flights[i].born < fx.flights[result].born): result = i
  let color = fx.teamColor(shot.team)
  var stroke = fx.strokeLook(color)
  if look.tail > 0:
    stroke.kind = Flame
    stroke.core = fx.inkFor(if look.flame == None: look.color else: look.flame).light
  stroke.seed = floor(seedOf(shot.handle) * 97)
  let steps = min(3.2'f32, float32(shot.bounces))
  let by = shot.by
  fx.flights[result] = Flight(shot: shot.handle, isOn: true, isFlat: look.isFlat,
    isBent: shot.homing != Nobody or not shot.banks, look: stroke, p: shot.p,
    dir: shot.dir, born: fx.now, seenAt: fx.now, hitAt: -9, was: steps, bounces: steps,
    turns: seedOf(shot.handle) * 0.3, speed: shot.speed, vivid: fx.loudness(shot.p, by),
    size: size, color: color)
  let back = min(shot.flown, 2.5)
  add fx.flights[result], offset(shot.p, shot.dir, -back).at(fx.flights[result].heightOf(shot)),
    fx.now - back / max(4'f32, shot.speed)
  if shot.flown < 4 and not look.isQuiet:
    burst fx, fx.plainVoice(shot.p, by), Burst(kind: Pop, color: color, dur: 0.13, points: 8,
      at: offset(shot.p, shot.dir, 0.5).at(shot.h), r: min(0.9'f32, size * 1.2),
      dir: shot.dir.at, stretch: 1.25, pull: 0.2)

proc turn(fx: var Effects; i: int; shot: ShotSeen) =
  ## It flies another way than in the last frame: finds the corner.
  var corner = fx.flights[i].corner
  if not fx.flights[i].hasCorner:
    let dir = fx.flights[i].dir
    let gone = shot.p - fx.flights[i].p
    let bend = dir.x * shot.dir.z - dir.z * shot.dir.x
    let step = shot.speed * fx.dt
    let along = gone.dot(dir)
    var way = if abs(bend) > 0.05: (gone.x * shot.dir.z - gone.z * shot.dir.x) / bend
      else: (step + along) / 2
    if way < -0.2 or way >= step * 1.2 + 0.5: way = clamp(along, 0, step * 1.2 + 0.5)
    corner = offset(fx.flights[i].p, dir, way)
  let at = fx.now - distance(shot.p, corner) / max(1'f32, shot.speed)
  if not fx.flights[i].isBent:
    lead fx.flights[i], corner.at(fx.flights[i].heightOf(shot)), at
    add fx.flights[i], shot.p.at(fx.flights[i].heightOf(shot)), fx.now
  if fx.flights[i].hasCorner:
    fx.flights[i].hasCorner = false
    fx.flights[i].was = fx.flights[i].bounces
    fx.flights[i].hitAt = at
    bounceBurst fx, corner, normalized(shot.dir - fx.flights[i].dir), shot.h, shot.bounces,
      fx.flights[i].color, min(1.1'f32, 0.75 + fx.flights[i].size * 0.3), shot.by

proc drop(fx: var Effects; i: int; shot: ShotSeen; look: ShotLook; size: float32) =
  ## Bits along the way since the last frame.
  let every = look.shed.every * 1.6
  let was = fx.flights[i].p
  let gone = max(0.01'f32, distance(shot.p, was))
  fx.flights[i].shed += gone * (1 + 0.5 * fx.flights[i].bounces)
  while fx.flights[i].shed > every:
    fx.flights[i].shed -= every
    let p = offset(lerp(shot.p, was, unit(fx.flights[i].shed / gone)), shot.dir, -size - 0.2)
    spray fx, fx.plainVoice(shot.p, shot.by), Spray(kind: look.shed.kind,
      at: p.at(shot.h), count: 1, second: fx.flights[i].color, size: look.shed.size,
      color: if look.shed.color == None: look.color else: look.shed.color,
      speed: 3 + shot.speed * 0.12, dir: vec3(-shot.dir.x, 0.25, -shot.dir.z), spread: 0.7,
      life: look.shed.life, radius: 0.2)

proc fly*(fx: var Effects; shot: ShotSeen; gone: float32; look: ShotLook): Head =
  ## Call it once a frame for each shot, also while it is `gone`. It asks
  ## `pressing` itself.
  let loud = fx.pressing(shot, gone)
  if gone > 0: return Head()
  let size = if look.size > 0: look.size else: max(0.35'f32, shot.r * 1.4)
  var i = fx.flightOf(shot.handle)
  if i < 0: i = fx.begin(shot, look, size)
  if fx.flights[i].dir.dot(shot.dir) < 0.9995: turn fx, i, shot
  else: lead fx.flights[i], shot.p.at(fx.flights[i].heightOf(shot)), fx.now
  let calm = fx.loudness(shot.p, shot.by)
  let vivid = fx.flights[i].vivid + (max(loud, calm) - fx.flights[i].vivid) *
    (1 - exp(-14 * fx.dt))
  let since = fx.now - fx.flights[i].hitAt
  let steps = min(3.2'f32, float32(shot.bounces))
  let bounces = steps - (steps - fx.flights[i].was) * exp(-12 * since)
  let grown = 0.45 + 0.55 * arrived((fx.now - fx.flights[i].born) / 0.09)
  fx.flights[i].turns += fx.dt * (1 + 0.35 * bounces)
  result = Head(isOn: true, p: shot.p, dir: shot.dir, h: shot.h, team: shot.team,
    seed: seedOf(shot.handle), flown: shot.flown, turns: fx.flights[i].turns, bounces: bounces,
    loud: loud, heat: unit((vivid - 0.35) / 0.35), size: grown * (1 + 0.5 * exp(-11 * since)) *
      (1 + 0.13 * bounces) * (0.8 + 0.2 * vivid + 0.16 * loud),
    long: 1.08 - 0.5 * exp(-20 * since) + 4.32 * since * exp(-12 * since))
  let width = if look.width > 0: look.width else: size * 0.5
  fx.flights[i].look.width = width * (0.55 + 0.45 * vivid) * (1 + 0.09 * bounces)
  fx.flights[i].look.life = min(look.life, (0.6 + 3.4 * vivid) / max(6'f32, shot.speed))
  if look.tail > 0:
    fx.flights[i].look.more = max(size * (1.25 + 0.3 * bounces), look.tail *
      (0.75 * vivid - 0.1)) * (1 + 0.28 * bounces)
  fx.flights[i].look.much = bounces
  fx.flights[i].vivid = vivid
  fx.flights[i].bounces = bounces
  fx.flights[i].loud = loud
  if look.hasHead:
    var held = Held(kind: look.head, at: shot.p.at(shot.h), r: size * result.size,
      color: look.color, second: look.second, core: look.core, side: fx.flights[i].color,
      dir: shot.dir.at, points: bounces, stretch: result.long, seed: fx.flights[i].look.seed,
      pull: 0.8, loud: loud, heat: result.heat)
    if look.head == HeadKind.Wave:
      held.r = size * grown
      held.stretch = 1
      held.pull = 0.2
      held.up = vec3(-shot.dir.x * 0.45, 1, -shot.dir.z * 0.45)
    hold fx, held
  if look.shed.every > 0 and not shot.under and vivid > 0.7:
    drop fx, i, shot, look, size * result.size
  if vivid > 0.7:
    glow fx, shot.p.at(shot.h), look.reach * 0.8 * sizeFor(vivid) * (1 + 0.1 * bounces),
      fx.flights[i].color, 0.8
  fx.flights[i].p = shot.p
  fx.flights[i].dir = shot.dir
  fx.flights[i].seenAt = fx.now

proc spin*(fx: var Effects; head: Head; s: Spun) =
  ## The model at the head of a shot, with a drawn star around it.
  if not head.isOn: return
  let color = fx.teamColor(head.team)
  let angle = head.turns * Pi * 2
  let place = placed(head.p.at(head.h), head.dir, s.size * head.size,
    1 + (head.long - 1.08) * 0.7)
  show fx, Thing(model: s.model, team: color, count: s.count, numbers: s.numbers,
    place: place.turned(angle * s.spin.x, angle * s.spin.y, angle * s.spin.z))
  hold fx, Held(kind: Halo, at: head.p.at(head.h), color: color, core: s.core, side: color,
    r: (if s.star > 0: s.star else: s.extent * s.size * 1.42) * head.size,
    points: head.bounces, dir: head.dir.at, stretch: 1.1, seed: floor(head.seed * 97), pull: 0,
    loud: head.loud, heat: head.heat)

proc bounced*(fx: var Effects; e: Event) =
  ## Where a shot has turned, for `fly`.
  let i = fx.flightOf(e.shot)
  if i >= 0:
    fx.flights[i].corner = e.at
    fx.flights[i].hasCorner = true

proc ended*(fx: var Effects; e: Event) =
  ## A shot is over; its tail dries.
  let i = fx.flightOf(e.shot)
  if i < 0: return
  let h = if fx.flights[i].isFlat: 0.6'f32 else: fx.flights[i].points[fx.flights[i].len - 1].p.y
  let color = fx.flights[i].color
  fx.flights[i].endedAt = fx.now
  if e.fate == Struck and not fx.flights[i].isFlat:
    lead fx.flights[i], offset(e.at, e.dir, 0.6).at(h), fx.now
  if e.fate in {AtWall, OutOfRange, Gone}:
    let voice = fx.voice(e.at, 1, 0.16, e.unit)
    burst fx, voice, Burst(kind: Glint, at: e.at.at(h), color: color, dur: 0.16,
      r: min(1.4'f32, fx.flights[i].size * 1.4))
    if e.fate != OutOfRange:
      spray fx, voice, Spray(kind: Spark, at: e.at.at(h), count: 4, color: Cream, second: color,
        speed: 7, up: 2, life: 0.28)

proc drawFlight(fx: var Effects; i: FlightId) =
  ## The tail. What is older than `life` has dried up.
  let flight = fx.flights[i]
  let isOver = flight.endedAt > 0
  let tip = flight.points[flight.len - 1]
  var look = flight.look
  if fx.now - tip.at > look.life or (not isOver and fx.now - flight.seenAt > 0.1):
    fx.flights[i].isOn = false
    return
  if isOver: look.ahead = (fx.now - flight.endedAt) * max(14'f32, flight.speed * 0.8)
  look.length = tip.way + look.ahead
  var before = Vec3()
  var hasBefore = false
  for j in 1..<flight.len:
    var a = flight.points[j - 1]
    let b = flight.points[j]
    if fx.now - b.at < look.life and far(a.p, b.p) >= 0.001:
      let late = fx.now - a.at - look.life
      if late > 0:
        let k = late / (b.at - a.at)
        a = FlightPoint(p: a.p + (b.p - a.p) * k, at: a.at + late, way: blend(a.way, b.way, k))
      let along = upright(b.p - a.p)
      let hasNext = j + 1 < flight.len and far(b.p, flight.points[j + 1].p) >= 0.001
      var into = along
      var next = along
      var ends: set[StrokeEnd] = {}
      if hasNext: next = upright(flight.points[j + 1].p - b.p)
      if flight.isBent:
        if hasBefore: into = before + along
        else: incl ends, Start
        if hasNext: next = next + along
        else: incl ends, Finish
      else:
        # Straight ones are mitred where they meet.
        incl ends, Finish
        if late <= 0: incl ends, Start
        if hasNext: incl ends, TurnsOut
        if hasBefore:
          into = before
          incl ends, TurnsIn
      if flight.isFlat: incl ends, Flat
      if flight.loud > 0 and not isOver: incl ends, Loud
      stroke fx, a.p, b.p, a.way, b.way, fx.now - a.at, fx.now - b.at, ends, look, into, next
      before = along
      hasBefore = true

proc drawLasting*(fx: var Effects) =
  ## All that goes on by itself; `draw` calls it.
  if fx.now < fx.wordEnds:
    for i in 0..<fx.word.len:
      let row = fx.word.items[i]
      print fx, Words, row
  for i in 0..<fx.spots.len:
    if fx.now < fx.spots.ends[i]:
      let spot = fx.spots.items[i]
      draw fx, spot
  for i in 0..<fx.runners.len:
    if fx.now < fx.runners.ends[i]:
      let ring = fx.runners.items[i]
      draw fx, ring
  for i in 0..<fx.rays.len:
    if fx.now < fx.rays.ends[i]:
      let ray = fx.rays.items[i]
      draw fx, ray
  for u in 0..<MaxHeroes:
    if fx.charges[u].dur > 0: drawCharge fx, u
  for i in 0..<len(fx.flights):
    if fx.flights[i].isOn: drawFlight fx, i
