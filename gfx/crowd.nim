## The audience: who sits where, what they hold and what moves them, the
## tray sellers, paper thrown at goals and the owls on the wall.

import std/math
import kit/[geometry, springs]
import ../core/points
import camera, looks, placing, renderer, shapes, stands

const
  Cues = 8
  Tosses = 3
  Gazes = 4
  # Where the numbers are that `parts/seated.glsl` shares.
  BeatAt = 1
  GazeAt = 2
  CueAt = GazeAt + Gazes
  CuePlaceAt = CueAt + Cues
  WaveAt = CuePlaceAt + Cues
  DuckAt = WaveAt + 1
  LampsAt = DuckAt + 1
  # And those of `looks/paper.glsl`.
  TossAt = 1
  TeamAt = TossAt + Tosses

type
  Hold* {.pure.} = enum
    Nothing, Flag, Hoof, Lantern, Sign, Drum, Book, Asleep, Tray, Cup

  Mood* {.pure.} = enum
    ## What a part of the crowd does for a while.
    Calm, Cheer, Sulk, Gasp, Laugh, Duck, Yawn, Stand

  Happening* {.pure.} = enum
    ## What the crowd answers to; see `react`.
    Kill, Slam, OwnSlam, Post, Save, Squeeze, Rope, Dawn, FedUp, Bank, Down,
    Bounce, Thud, Tour, Moonsoon

  MoonIs* {.pure.} = enum
    Away, Warned, Falling, Playing, Returning

  InFlight* = object
    ## A thrown moon or a long shot.
    at*: Vec3
    flown*: float64
    banked*: bool

  Someone* = object
    p*: Point
    team*: int

  Watched* = object
    ## What there is to see, plainly.
    now*, dt*, night*, eclipse*: float64
    team*: int                ## the player's
    moon*: MoonIs
    moonAt*: Vec3
    moonLeft*: float64        ## seconds until it falls, when warned
    moonAge*: float64         ## seconds in play
    moonFed*: bool
    shots*: seq[InFlight]
    heroes*: seq[Someone]     ## those on the ground
    lastStand*: bool          ## a core that the next slam breaks
    over*: int = -1           ## the team that won
    ending*: bool             ## the last moon flies through the base
    endAt*, endSoon*: Vec3    ## where it is, and where in 0.3 s
    endAge*: float64          ## seconds since the ending began
    endOut*: float64          ## when it has left; the party starts

  Seat = object
    x, y, z, yaw, size: float64
    side, row, edge: int      ## side 2 is for nobody
    dice, warm, way, lamp: float64
    hold: Hold

  Rider* = object
    ## Someone on the ferry or the rocks around the stadium.
    bone*: int
    x*, y*, z*, yaw*, size*: float64
    side*: int
    hold*: Hold
    warm*: float64
    lampX*, lampZ*: float64

  Row = object
    ## One spectator as the shader wants it.
    place: Mat4
    row: Vec4
    sink: float64             ## how far it goes down when the stand bows
    tall: float64

  Cue = object
    ours, theirs: Mood
    late, strength: float64
    x, z, slow, life: float64

  Glance = object
    x, y, z, worth, left: float64

  Toss = object
    age, strength: float64
    side: int

  Owl = object
    x, y, z, nx, nz, yaw0, size: float64
    dice: array[5, float64]
    air, high, yaw, look: Spring
    wait, left, wild, flap: float64
    last: V3
    place: Mat4
    row: Vec4

  V3 = object
    x, y, z: float64

  Special = object
    ## Holds something of its own, in the seat nearest to `x`.
    nz, x: float64            ## `nz` as its stand's
    row: int
    hold: Hold

  Crowd* = object
    seats: seq[Seat]
    rows: seq[Row]
    team: int
    figures: array[5, ShapeId]    ## finest first
    props: array[5, ShapeId]
    owlShape, paperShape: ShapeId
    look, propLook, owlLook, paperLook: LookId
    far: seq[float64]
    beat: float64
    cues: array[Cues, Cue]
    tosses: array[Tosses, Toss]
    gaze: array[Gazes, V3]
    way: array[3, Spring]
    hush, wave, up: Spring
    shake*: array[2, Spring]
    waveAt, quiet, runs, party: float64
    glance: Glance
    duck: Vec4
    dark: bool
    lit, flare: float64
    lamps*: float64               ## 0..1.7, for the stands and the rest
    shut*: bool                   ## the rings over the arena close
    owls: seq[Owl]
    owlTime: float64

const
  Tau = 2 * PI
  Perched = 11       # owls in the air, all along
  Papers = 4200
  Slow = 0.011
  WalkTime = 13.0
  Pause = 3.4
  TurnTime = 1.1
  # Pixels a metre from which a level serves, and for how many at most.
  Levels = [(88.0, 70), (42.0, 230), (30.0, 560), (20.0, high(int))]
  HeldBy = [{Flag}, {Hoof}, {Lantern}, {Cup},
    {Sign, Drum, Book, Asleep, Tray}]
  Walkers = 4        # who sell from trays
  Specials = [Special(nz: -1, x: -12.4, row: 0, hold: Asleep),
    Special(nz: 1, x: 12.4, row: 1, hold: Asleep),
    Special(nz: -1, x: 14.2, row: 1, hold: Book),
    Special(nz: 1, x: -14.2, row: 0, hold: Book)]
  DrumPlaces = [-37.5, -36.2, -34.9, 34.9, 36.2, 37.5]  # along both long stands
  DomeOwls = [-0.95, 0.05, 1.2]                         # along the short ones

func hash(x: float64): float64 =
  let t = sin(x * 127.1 + 311.7) * 43758.5453
  result = t - floor(t)
func owlHash(x: float64): float64 =
  let t = sin(x * 127.1 + 47.3) * 43758.5453
  result = t - floor(t)
func turns(x: float64): float64 =
  ## The part of a whole turn, 0..1.
  let t = x / Tau
  result = t - floor(t)
func eased(x: float64): float64 =
  let e = clamp(x, 0.0, 1.0)
  result = e * e * e * (e * (e * 6 - 15) + 10)
func toward(a, b: float64): float64 =
  ## `b` as the angle nearest to `a`.
  a + floorMod(b - a + PI, Tau) - PI

# -----------------------------------------------------------------------------
# Seats

func holdFor(s: StandSide; row: int; dice: float64): Hold =
  if dice < 0.105: result = if row > 1: Flag else: Hoof
  elif dice < 0.17: result = Hoof
  elif dice < 0.32: result = Lantern
  elif dice < 0.37: result = Cup
  elif dice > 0.985 and row > 0 and row < 5 and s.kind != Slant: result = Sign
  else: result = Nothing

func isFree(s: StandSide; along: float64; row, seat: int): bool =
  ## Not on stairs, in gates or under the towers.
  let off = abs(along)
  result = true
  if s.kind != Slant and
      off < (if s.kind == Long: 7.2 else: 4.4) + 0.75: result = false
  if s.kind == Long and abs(off - 26.25) < 5.15 + 0.2 and row in 1..4:
    result = false
  for step in s.steps:
    if abs(along - step) < 1.12: result = false
  if hash(float64(seat) + 0.3) < 0.05: result = false

proc buildSeats(): seq[Seat] =
  result = @[]
  for i in 0..<StandSides.len:
    let s = StandSides[i]
    let inward = arctan2(-s.nx, -s.nz)
    for row in 0..5:
      let back = rowBack(row)
      let half = s.half + Slope * back
      let count = int(floor(2 * half / 1.08))
      for a in 0..<count:
        let seat = i * 7919 + row * 613 + a
        let n = float64(seat)
        let along = (float64(a) + 0.5) * (2 * half / float64(count)) - half +
          (hash(n) - 0.5) * 0.2
        if isFree(s, along, row, seat):
          let p = s.spot(along, back + (hash(n + 0.7) - 0.5) * 0.12)
          var clear = true
          for o in StandSides:
            let t = o.spot(o.half + Slope * TowerOut, TowerOut)
            if distance(p, t) < 3.1 + 0.75: clear = false
          if clear:
            let d = 0.5 - float64(p.x) / 30 + (hash(n + 0.9) - 0.5) * 0.9
            add result, Seat(x: float64(p.x), y: rowHeight(row), z: float64(p.z),
              yaw: inward + (hash(n + 0.2) - 0.5) * 0.3,
              size: 0.92 + 0.24 * hash(n + 0.5),
              side: (if d > 0.71: 0 elif d < 0.29: 1 else: 2), row: row, edge: i,
              dice: hash(n + 0.1), hold: holdFor(s, row, hash(n + 0.6)))

  func nearest(seats: seq[Seat]; nz, x: float64; row: int): int =
    ## Of equally near ones the last.
    result = -1
    for i in 0..<seats.len:
      if StandSides[seats[i].edge].nz == nz and seats[i].row == row:
        if result < 0: result = i
        elif abs(seats[i].x - x) <= abs(seats[result].x - x): result = i
  for s in Specials:
    let i = nearest(result, s.nz, s.x, s.row)
    if i >= 0: result[i].hold = s.hold
  for nz in [-1.0, 1.0]:
    for x in DrumPlaces:
      let i = nearest(result, nz, x, 2)
      if i >= 0: result[i].hold = Drum
  for i in 0..<result.len:
    var near = 9.0
    for l in 0..<result.len:
      if result[l].hold == Lantern:
        let t = sqrt((result[l].x - result[i].x) * (result[l].x - result[i].x) +
          0.49 * (result[l].y - result[i].y) * (result[l].y - result[i].y) +
          (result[l].z - result[i].z) * (result[l].z - result[i].z))
        if t < near:
          near = t
          result[i].lamp = result[l].dice
          result[i].way =
            if l == i: result[i].yaw + 1.2
            else: arctan2(result[l].x - result[i].x, result[l].z - result[i].z)
    result[i].warm = max(0.0, 1 - near / 2.7)

func sideFor(side, team: int): float32 =
  if side == 2: result = 2
  elif side == team: result = 0
  else: result = 1

# -----------------------------------------------------------------------------
# What they hold and throw

proc paperShape(): Shape =
  ## All the pieces, each a strip that the shader throws.
  result = Shape()
  for e in 0..<Papers:
    let first = uint32(result.vertices.len)
    for v in 0..1:
      for u in 0..6:
        let x = float32(u) / 6
        add result.vertices, Vertex(position: vec3(x, float32(v) - 0.5, 0),
          normal: [0'i16, 0'i16, 32767'i16, 0'i16],
          climb: [0'i8, 127'i8, 0'i8, 127'i8],
          ink: vec4(float32(e), 9, x, float32(v)),
          part: [0'u8, 0'u8, 127'u8, 0'u8])
    for u in 0'u32..<6'u32:
      let a = first + u
      for k in [a, a + 1, a + 8, a, a + 8, a + 7]: add result.triangles, k
  result.hull = @[0'u32, 1'u32, 8'u32]

proc paperRows(seats: seq[Seat]): seq[Vec4] =
  result = @[]
  var some: seq[int] = @[]
  for i in 0..<seats.len:
    if seats[i].side < 2: add some, i
  for e in 0..<Papers:
    let s = seats[some[e * 7 mod some.len]]
    let edge = StandSides[s.edge]
    let share = float64(e) * 0.618034
    add result, vec4(float32(s.x), float32(s.y + 1.3), float32(s.z),
      float32((share - floor(share)) * 0.49))
    add result, vec4(float32(arctan2(-edge.nx, -edge.nz)), float32(s.side), 0,
      0)

# -----------------------------------------------------------------------------
# Owls

proc buildOwls(): seq[Owl] =
  result = @[]
  proc add(owls: var seq[Owl]; x, y, z, nx, nz: float64) =
    let a = float64(owls.len)
    let yaw = arctan2(-nx, -nz) + (owlHash(a + 0.5) - 0.5) * 0.9
    var o = Owl(x: x, y: y, z: z, nx: nx, nz: nz, yaw0: yaw,
      size: 1.12 + 0.3 * owlHash(a + 0.2), wait: -1, flap: a,
      last: V3(x: x, y: y, z: z))
    for k in 0..4: o.dice[k] = owlHash(a * 5 + float64(k) + 900)
    o.yaw = startAt(float32(yaw))
    add owls, o
  for n in 0..<StandSides.len:
    let s = StandSides[n]
    let spots =
      case s.kind
      of Long: @[-31.0, -13.5, 3.2, 24.5]
      of Short: @[-11.0, 9.5]
      of Slant: @[if n mod 4 == 1: 2.6 else: -3.1]
    for i in 0..<spots.len:
      var along = spots[i]
      let count = 1 + int(floor(owlHash(float64(n * 9 + i)) * 2.99))
      for r in 0..<count:
        let p = s.spot(along,
          0.75 + 0.9 * owlHash(float64(n * 31 + i * 5 + r)))
        result.add(float64(p.x), 2.37, float64(p.z), s.nx, s.nz)
        along += 0.62 + 0.5 * owlHash(float64(n * 17 + i * 3 + r))
  for s in StandSides:
    if s.kind == Short:
      for n in DomeOwls:
        let p = s.spot(n, 5.2)
        result.add(float64(p.x), 4.75 + sqrt(4.12 * 4.12 - n * n) - 0.02,
          float64(p.z), s.nx, s.nz)
  for i in 0..<Perched: result.add(0, 0, 0, 0, 1)

proc scare*(c: var Crowd; p: Point; r: float64; wild: float64 = 0) =
  ## Owls within `r` fly up; `wild` 1 sends them far and high.
  for i in 0..<c.owls.len - Perched:
    let far = hypot(c.owls[i].x - float64(p.x), c.owls[i].z - float64(p.z))
    if far <= r * 2 and (far <= r or c.owls[i].dice[4] <= 0.4):
      if c.owls[i].left <= 0:
        c.owls[i].wait = far * 0.018 + c.owls[i].dice[0] * (0.1 + 0.5 * wild)
      c.owls[i].wild = max(c.owls[i].wild, wild)
      c.owls[i].left = max(c.owls[i].left, 2.6 + 2.6 * c.owls[i].dice[1] +
        wild * (7 + 7 * c.owls[i].dice[2]))

proc fly(c: var Crowd; w: Watched) =
  let dt = w.dt
  let step = float32(dt)
  c.owlTime += dt
  let now = c.owlTime
  let side: float64 = if w.team == 1: -1 else: 1
  for i in 0..<c.owls.len:
    let free = i >= c.owls.len - Perched
    let n = float64(i)
    var o = c.owls[i]
    var p = V3()
    var open = 1.0
    if free:
      let e = float64(i - (c.owls.len - Perched))
      let t = -side * (now * 0.075 - e * 0.055 -
        float64((i - (c.owls.len - Perched)) mod 2) * 0.03)
      let r = 1 + 0.03 * sin(now * 0.31 + e * 2.1)
      p.x = 77 * r * sin(t)
      p.z = 60 * r * cos(t)
      p.y = 21 + 4 * sin(t * 2 + 1) + 1.6 * sin(now * 0.43 + e * 1.7)
    else:
      for h in w.heroes:
        let far = hypot(float64(h.p.x) - o.x, float64(h.p.z) - o.z)
        if far < 3.1 + 1.2 * o.dice[3] or (o.left > 0 and far < 6):
          if o.left <= 0: o.wait = 0.05 + 0.12 * o.dice[0]
          o.left = max(o.left, 1.6 + 1.5 * o.dice[1])
      if o.wait > 0: o.wait -= dt
      elif o.left > 0: o.left -= dt
      else: o.wild = 0
      let up = o.left > 0 and o.wait <= 0
      let pace = if up: 2.1 else: 1.35 + 0.3 * o.dice[1]
      open = float64(o.air.follow(float32(ord(up)), float32(pace), step))
      let wild = float64(o.high.follow(float32(o.wild), 0.8, step))
      let wide = 2.4 + 1.6 * o.dice[2] + 6 * wild
      let turn = now * ((1.9 + 0.5 * o.dice[3]) / (1 + wild * 0.9)) *
        (if o.dice[0] > 0.5: 1.0 else: -1.0) + o.dice[1] * Tau
      let out0 = 6.6 + 1.2 * o.dice[2] + 9 * wild
      let toX = o.x + o.nx * out0 + sin(turn) * wide
      let toZ = o.z + o.nz * out0 + cos(turn) * wide
      let toY = 6.2 + 1.1 * o.dice[3] + 0.5 * sin(turn * 1.3) +
        (7 + 3 * o.dice[1]) * wild
      let g = open * open * (3 - 2 * open)
      let rise = 1 - (1 - open) * (1 - open)
      p.x = o.x + (toX - o.x) * g
      p.z = o.z + (toZ - o.z) * g
      p.y = o.y + (toY - o.y) * (rise * 0.6 + g * 0.4)
    var way = V3()
    if dt > 0:
      way = V3(x: (p.x - o.last.x) / dt, y: (p.y - o.last.y) / dt,
        z: (p.z - o.last.z) / dt)
    o.last = p
    let speed = hypot(way.x, way.z)
    let v = if free: 1.0 else: ramp(0.004, 0.05, open)
    let course = if v > 0.3 and speed > 0.3: arctan2(way.x, way.z) else: o.yaw0
    let turning: float32 = if free: 9 else: 7
    let yaw = float64(o.yaw.follow(float32(toward(float64(o.yaw.x), course)), turning, step))
    let beat =
      if free: 0.12 + 0.88 * ramp(0.55, 0.95, sin(now * 0.55 + n * 2.4))
      else: max(0.25 + 0.75 * ramp(0.85, 0.4, open), ramp(0.5, 2.5, way.y))
    o.flap += dt * (9 + 13 * beat)
    let wing = 0.16 + (0.1 + 0.72 * beat) * sin(o.flap)
    let tip = -0.06 + (0.12 + 0.95 * beat) * sin(o.flap - 0.85)
    var goal = 0.0
    if v <= 0.5:
      goal = clamp(toward(0, arctan2(c.gaze[0].x - p.x, c.gaze[0].z - p.z) - o.yaw0) +
        0.5 * sin(now * 0.4 + n * 3) * ramp(0.6, 0.9, sin(now * 0.23 + n * 1.9)),
        -2.3, 2.3)
    let look = float64(o.look.follow(float32(goal), float32(4 + 3 * o.dice[2]), step))
    let roll = clamp(float64(o.yaw.v) * -0.3, -0.9, 0.9) * v
    let pitch = -arctan2(way.y, max(speed, 1.5)) * 0.55 * v
    let bob = if v > 0: 0.05 * beat * sin(o.flap + 2.6) * v else: 0.0
    let size = o.size * (if free: 1.5 else: 1.0)
    o.place = at(p.x, p.y + bob, p.z) * turnY(yaw) * turnX(pitch) * turnZ(roll) *
      sized(size, size, size)
    o.row = vec4(float32(v * 0.49), float32(wing), float32(tip),
      float32(n + 0.5 + look / Tau / 1.02))
    c.owls[i] = o

# -----------------------------------------------------------------------------
# What moves them

proc cue*(c: var Crowd; ours, theirs: Mood; strength, late, life: float64;
    x: float64 = 0; z: float64 = 0; slow: float64 = Slow) =
  ## Your side of the crowd does one thing and theirs another, `late` seconds
  ## from now, spreading from (x, z).
  # The last two are kept for what is strong.
  let last = if strength >= 1: Cues - 1 else: Cues - 3
  for i in countdown(last, 0):
    let q = c.cues[i]
    if not (q.strength > 0 and -q.late < q.life * 1.2 + 0.3 + q.slow * 140):
      c.cues[i] = Cue(ours: ours, theirs: theirs, late: late,
        strength: strength, x: x, z: z, slow: slow, life: life)
      c.quiet = 0
      if ours == Cheer: c.shake[0].v += 2.8 * float32(strength)
      if theirs == Cheer: c.shake[1].v += 2.8 * float32(strength)
      return

proc luck(c: var Crowd; ours: bool; strength, late, life: float64;
    x: float64 = 0; z: float64 = 0) =
  ## One side cheers, the other sulks.
  if ours: c.cue(Cheer, Sulk, strength, late, life, x, z)
  else: c.cue(Sulk, Cheer, strength, late, life, x, z)

proc lookAt(c: var Crowd; x, z, worth, left: float64; y: float64 = 1) =
  ## All heads turn there, unless something worth more is on.
  if not (c.glance.left > 0 and c.glance.worth > worth):
    c.glance = Glance(x: x, y: y, z: z, worth: worth, left: left)

proc toss(c: var Crowd; side: int; strength, late: float64) =
  ## Paper flies from your side (0) or theirs (1).
  for i in 0..<c.tosses.len:
    if c.tosses[i].strength <= 0:
      c.tosses[i] = Toss(age: -late, side: side, strength: strength)
      return

proc react*(c: var Crowd; what: Happening; ours: bool; p: Point;
    count: float64 = 0; big = false) =
  ## `ours`: it is good for the player's team. `count` is the kill streak,
  ## the moons banked, a thud's strength or a tour's speed; `big` is a kill
  ## worth more.
  let (x, z) = (float64(p.x), float64(p.z))
  let side = if ours: 0 else: 1
  case what
  of Kill:
    let strength = 0.75 + 0.14 * min(4.0, count) + (if big: 0.45 else: 0.0)
    let life = if big: 3.0 else: 2.1
    c.luck(ours, max(1.0, strength), 0.12, life, x, z)
    c.lookAt(x, z, 5, 1.2)
    if big: c.toss(side, 0.5, 0.3)
  of Slam, OwnSlam:
    if what == OwnSlam:
      c.cue(Gasp, Gasp, 1, 0.12, 1, x, z)
      c.cue(if ours: Laugh else: Sulk, if ours: Sulk else: Laugh, 1.1, 0.9,
        3.6, x, z)
      c.toss(side, 0.6, 1.2)
    else:
      c.luck(ours, 1.6, 0.35, 4.6, x, z)
      for e in 0..2: c.toss(side, 1, 0.35 + float64(e) * 0.7)
    c.flare = 1
    c.lookAt(x, z, 9, 2.5, 3)
  of Post:
    c.cue(Gasp, Gasp, 1, 0.12, 0.9, x, z)
    c.cue(if ours: Laugh else: Sulk, if ours: Sulk else: Laugh, 0.9, 0.75, 1.7,
      x, z)
    c.lookAt(x, z, 6, 1)
  of Save: c.luck(ours, 1.05, 0.2, 2.2, x, z)
  of Squeeze: c.cue(Laugh, Laugh, 0.9, 0.35, 1.9, x, z)
  of Rope:
    c.cue(if ours: Stand else: Sulk, if ours: Sulk else: Stand, 1, 0.12, 3, x,
      z)
    c.shake[side].v += 1.6
    c.lookAt(x, z, 5, 1.8)
  of Dawn: c.cue(Yawn, Yawn, 1, 3.4, 4.2, 60, 0, 0.018)
  of FedUp: c.cue(Gasp, Gasp, 1.1, 0.5, 2, x, z)
  of Bank: c.luck(ours, 0.4 + 0.12 * min(4.0, count), 0.15, 1.3, x, z)
  of Down:
    c.cue(Gasp, Gasp, 0.9, 0.2, 1.2, x, z)
    c.luck(ours, 1.35, 1.5, 3.4, x, z)
    c.toss(side, 0.8, 1.6)
    c.lookAt(x, z, 6, 2, 5)
  of Bounce: c.cue(Duck, Duck, 0.7, 0, 0.7, x, z, 0.02)
  of Thud:
    if count > 6: c.cue(Duck, Duck, 0.95, 0, 1, x, z, 0.012)
  of Tour: c.cue(Cheer, Cheer, 1, 0, 0.95, x, z, 1 / count)
  of Moonsoon: c.cue(Gasp, Gasp, 1, 0.2, 2.2)

proc rest*(c: var Crowd; night: float64) =
  ## Before a new match.
  for i in 0..<c.cues.len: c.cues[i] = Cue()
  for i in 0..<c.tosses.len: c.tosses[i] = Toss()
  c.quiet = 0
  c.runs = 0
  c.glance = Glance()
  c.party = 0
  c.shut = false
  c.hush = startAt(0)
  c.wave = startAt(0)
  c.up = startAt(0)
  c.duck = Vec4()
  c.lit = float64(ord(night > 0.5))
  c.lamps = c.lit
  c.dark = false
  c.flare = 0
  for i in 0..<c.owls.len:
    c.owls[i].air = startAt(0)
    c.owls[i].high = startAt(0)
    c.owls[i].wait = -1
    c.owls[i].left = 0
    c.owls[i].wild = 0

type Best = object
  ## What is most worth looking at.
  at: V3
  worth: float64

func offer(b: var Best; worth, x, z, y: float64) =
  if worth > b.worth: b = Best(at: V3(x: x, y: y, z: z), worth: worth)

proc follow(c: var Crowd; w: Watched) =
  let dt = w.dt
  let step = float32(dt)
  for i in 0..<c.cues.len:
    if c.cues[i].strength > 0: c.cues[i].late -= dt
  c.glance.left -= dt
  c.quiet += dt
  var b = Best(at: V3(y: 1))
  var hush = 0.0
  if c.glance.left > 0:
    b.offer(c.glance.worth, c.glance.x, c.glance.z, c.glance.y)
  let m = V3(x: float64(w.moonAt.x), y: float64(w.moonAt.y),
    z: float64(w.moonAt.z))
  case w.moon
  of Away: discard
  of Warned: b.offer(7, m.x, m.z, m.y)
  of Returning: b.offer(8, m.x, m.z, m.y)
  else: b.offer(4, m.x, m.z, m.y)
  for s in w.shots:
    hush = max(hush, ramp(13, 26, s.flown))
    b.offer(1.2 + s.flown * 0.06 + (if s.banked: 0.6 else: 0.0),
      float64(s.at.x), float64(s.at.z), float64(s.at.y))
  if b.worth < 1.2:
    var near = 1e9
    for h in w.heroes:
      b.offer(0.1, float64(h.p.x), float64(h.p.z), 1)
      for o in w.heroes:
        if o.team != h.team:
          let far = float64(distance(h.p, o.p))
          if far < near:
            near = far
            let middle = lerp(h.p, o.p, 0.5)
            b.offer(1 - far * 0.004, float64(middle.x), float64(middle.z), 1)
  if w.ending:
    b.at = V3(x: float64(w.endAt.x), y: float64(w.endAt.y),
      z: float64(w.endAt.z))
  c.gaze[0] = V3(x: float64(c.way[0].follow(float32(b.at.x), 6.5, step)),
    y: float64(c.way[1].follow(float32(b.at.y), 6.5, step)),
    z: float64(c.way[2].follow(float32(b.at.z), 6.5, step)))
  let lag = 1 - exp(-dt / 0.13)
  for i in 1..3:
    let (a, t) = (c.gaze[i], c.gaze[i - 1])
    c.gaze[i] = V3(x: a.x + (t.x - a.x) * lag, y: a.y + (t.y - a.y) * lag,
      z: a.z + (t.z - a.z) * lag)
  if w.moon == Warned: hush = max(hush, ramp(3.4, 2, w.moonLeft))
  let hushing: float32 = if hush > float64(c.hush.x): 11 else: 5
  follow c.hush, float32(hush), hushing, step
  if hush > 0.5: c.quiet = 0
  if c.quiet > 13 and c.runs <= 0 and not w.ending:
    c.runs = 17
    c.quiet = 0
  c.runs = if c.quiet < 0.05 and c.runs < 16.9: 0.0 else: c.runs - dt
  c.waveAt = (c.waveAt + dt / 8.5) mod 1.0
  follow c.wave, float32(ord(c.runs > 1.2)), 2.6, step
  let tense = w.lastStand and not w.ending and
    w.moon in {Warned, Falling, Playing}
  let rising: float32 = if tense: 1.6 else: 4
  follow c.up, float32(ord(tense)), rising, step
  if w.ending:
    let far = abs(float64(w.endSoon.x))
    c.duck = vec4(w.endSoon.x, w.endSoon.z, 0,
      float32(ramp(38, 50, far) * (1 - ramp(74, 90, far))))
  else: c.duck.w = 0
  if w.over >= 0 and (not w.ending or w.endAge > w.endOut):
    c.party -= dt
    if c.party <= 0:
      let ours = w.over == w.team
      let t = w.now * 2.4
      c.party = 1.9
      c.luck(ours, 1.35, 0, 3.1, 50 * cos(t), 34 * sin(t))
      c.toss(if ours: 0 else: 1, 0.9, 0)
  let dark = w.eclipse > 0.3
  if dark != c.dark:
    c.dark = dark
    if dark: c.cue(Gasp, Gasp, 1, 0.25, 1.8, m.x, m.z)
  c.lit = clamp(c.lit + (if dark: -dt / 0.8 elif w.night > 0.5: dt / 5
    else: -dt / 2.5), 0.0, 1.0)
  c.flare *= exp(-dt / 0.45)
  c.lamps = c.lit * (1 + 0.7 * c.flare)
  for i in 0..1: follow c.shake[i], 0, 1.4, step
  c.shut = not w.ending and (w.moon in {Warned, Falling} or
    (w.moon == Playing and w.moonAge < 1.2 and not w.moonFed))
  for i in 0..<c.tosses.len:
    if c.tosses[i].strength > 0:
      c.tosses[i].age += dt
      if c.tosses[i].age > 8.1: c.tosses[i].strength = 0

# -----------------------------------------------------------------------------

func firstWalker(c: Crowd): int = c.seats.len
func firstRider(c: Crowd): int = c.seats.len + Walkers

proc walk(c: var Crowd; mirror: float64) =
  ## The sellers go up and down the stairs.
  var t = 0
  for s in StandSides:
    if s.kind == Long:
      for k in 0..1:
        let late = float64((t div 2) * 17 + k * 9)
        let n = (c.beat + late) mod 32.8
        let down = n < 16.4
        let i = if down: n else: n - WalkTime - Pause
        let a = min(1.0, i / WalkTime)
        let o = a * a * (3 - 2 * a)
        let along = (if down: o else: 1 - o) * 12.9 + 0.5
        let step = min(12.0, floor(along))
        let y = 2.5 + 0.06 + 0.95 * 0.5 * (step - 1 +
          (if step < 12 or along - step < 1: eased((along - step) / 0.55)
          else: 1.0))
        let turn = (if down: 0.0 else: PI) +
          PI * eased((i - WalkTime - 0.4) / TurnTime) +
          0.9 * sin((i - WalkTime - 0.4 - TurnTime) / 1.9 * PI * 2) *
          (if i > 14.5: 0.35 else: 0.0)
        let p = s.spot(if k == 0: -20.0 else: 32.5, 2.8 + along * 1.08 * 0.5)
        let w = c.firstWalker + t
        c.rows[w].place = standing(float64(p.x), max(2.5, y), float64(p.z),
          arctan2(s.nx, s.nz) + turn, 1.02)
        c.rows[w].row = vec4(0.3, float32(float64(w) + 0.25),
          float32(2 + 4 * ord(Tray)), 0.2)
        c.rows[w].sink = y - bowedHeight(y, bowAt(float64(p.z), mirror, 1))
        inc t

proc place*(c: var Crowd; rider: Rider; index: int; place: Mat4) =
  ## Puts one of those outside the stadium where its bone has gone.
  let n = c.firstRider + index
  let (dx, dz) = (rider.lampX - rider.x, rider.lampZ - rider.z)
  let m = place
  let way = arctan2(float64(m.m[0][0]) * dx + float64(m.m[2][0]) * dz,
    float64(m.m[0][2]) * dx + float64(m.m[2][2]) * dz)
  c.rows[n].place = m * standing(rider.x, rider.y, rider.z, rider.yaw,
    rider.size)
  c.rows[n].row = vec4(float32(rider.warm * 0.49),
    float32(float64(n) + turns(way) * 0.98),
    sideFor(rider.side, c.team) + float32(4 * ord(rider.hold)), 0.3)

func looks*(c: Crowd): seq[LookId] =
  ## For painting them in.
  @[c.look, c.propLook, c.owlLook, c.paperLook]

proc openCrowd*(r: var Renderer; guest: array[2, Shape]; spectator: array[3, Shape];
    props: array[5, Shape]; owl: Shape; riders: openArray[Rider]): Crowd {.raises.} =
  ## The bodies from fine to coarse, and what they hold, in the order of `HeldBy`.
  result = Crowd(seats: buildSeats(), owls: buildOwls(), team: -1,
    look: r.openLook(lookOf(Material.Crowd)),
    propLook: r.openLook(lookOf(Guest)), owlLook: r.openLook(lookOf(Material.Owl)),
    paperLook: r.openLook(lookOf(Paper)))
  # The shaders throw limbs and flags a little beyond the resting shape.
  let ball = vec4(0, 0.9, 0, 1.4)
  for i in 0..<guest.len:
    result.figures[i] = r.openShape(guest[i], lines = false, ball = ball)
  for i in 0..<spectator.len:
    result.figures[guest.len + i] = r.openShape(spectator[i], lines = false, ball = ball)
  for i in 0..<props.len:
    result.props[i] = r.openShape(props[i], lines = false,
      ball = vec4(0, 1.6, 0, 2.4))
  result.owlShape = r.openShape(owl, lines = false,
    ball = vec4(0, 0.2, 0, 1))
  result.paperShape = r.openShape(paperShape(), lines = false,
    ball = vec4(0, 5, 0, 200))
  r.fix([result.paperLook], paperRows(result.seats))
  for look in [result.look, result.propLook, result.owlLook, result.paperLook]:
    r.prepare(look, skinned = false)
  result.rows = newSeq[Row](result.seats.len + Walkers + riders.len)
  for i in 0..<result.seats.len:
    let s = result.seats[i]
    result.rows[i] = Row(place: standing(s.x, s.y, s.z, s.yaw, s.size),
      row: vec4(float32(s.warm * 0.49),
        float32(float64(i) + turns(s.way) * 0.98), 2, float32(s.lamp)),
      tall: if s.hold == Nothing: 1.7 else: 2.7)
  for i in 0..<Walkers:
    result.rows[result.firstWalker + i] = Row(place: Mat4Identity, tall: 2.7)
  for i in 0..<riders.len:
    result.rows[result.firstRider + i] = Row(place: Mat4Identity,
      tall: if riders[i].hold == Nothing: 1.7 else: 2.7)
  result.far = newSeq[float64](result.rows.len)
  for i in 0..<result.far.len: result.far[i] = -1

func count*(c: Crowd): int = c.rows.len
func beats*(c: Crowd): float64 = c.beat  ## seconds, for what waves
func watching*(c: Crowd): Point = point(c.way[0].x, c.way[2].x)
  ## Where all heads turn.

proc update*(c: var Crowd; r: var Renderer; w: Watched; bow: float64) =
  ## Call before `r.begin`. `bow` is how far the near stand bows down.
  let team = w.team
  let mirror: float64 = if team == 1: -1 else: 1
  c.beat += w.dt
  if c.team != team:
    c.team = team
    for i in 0..<c.seats.len:
      let s = c.seats[i]
      c.rows[i].row.z = sideFor(s.side, team) + float32(4 * ord(s.hold))
      c.rows[i].sink = s.y - bowedHeight(s.y, bowAt(s.z, mirror, 1))
  follow c, w
  fly c, w
  walk c, mirror

  let bend = vec4(float32(mirror), float32(bow), 0, 0)
  var shared = default(array[LampsAt + 1, Vec4])
  shared[0] = bend
  shared[BeatAt] = vec4(float32(c.beat), 0, 0, 0)
  for i in 0..<Gazes:
    let g = c.gaze[i]
    shared[GazeAt + i] = vec4(float32(g.x), float32(g.z), float32(g.y), 0)
  for i in 0..<Cues:
    let q = c.cues[i]
    shared[CueAt + i] = vec4(float32(-q.late), float32(ord(q.ours)),
      float32(q.strength), float32(ord(q.theirs)))
    shared[CuePlaceAt + i] = vec4(float32(q.x), float32(q.z), float32(q.slow),
      float32(q.life))
  shared[WaveAt] = vec4(float32(c.waveAt), c.wave.x,
    max(0'f32, c.hush.x), c.up.x)
  shared[DuckAt] = c.duck
  shared[LampsAt] = vec4(float32(c.lamps), 0, 0, 0)
  r.share(c.look, shared)
  r.share(c.propLook, shared)
  var paper = default(array[TeamAt + 1, Vec4])
  paper[0] = bend
  for i in 0..<Tosses:
    let t = c.tosses[i]
    paper[TossAt + i] = vec4(float32(t.age), float32(t.side), float32(t.strength),
      0)
  # A side of the crowd is 0 for yours; the pieces know their team.
  paper[TeamAt] = vec4(float32(team), 0, 0, 0)
  r.share(c.paperLook, paper)

proc draw*(c: var Crowd; r: var Renderer; eye: Eye; sight: Frustum; bow: float64;
    stands: bool; pixels: float64; least = 0) {.raises.} =
  ## `stands`: whether any of them is in the picture. `pixels` is the
  ## picture's height; the nearer someone is, the finer their shape. A
  ## `least` of 1 to 4 starts with a coarser one.
  let scale = pixels * 0.5 / tan(float64(eye.fov) * PI / 360)
  let first = if stands: 0 else: c.firstRider
  var nearest = 0.0
  for i in 0..<c.far.len: c.far[i] = -1
  for i in first..<c.rows.len:
    let p = c.rows[i].place.m[3]
    let y = float64(p[1]) + 0.8 - bow * c.rows[i].sink
    if sight.sees(float64(p[0]), y, float64(p[2]), c.rows[i].tall):
      c.far[i] = max(0.0, float64((eye.at.x - p[0]) * eye.back.x +
        (eye.at.z - p[2]) * eye.back.z) +
        (float64(eye.at.y) - y) * float64(eye.back.y))
      nearest = max(nearest, c.far[i])
  # Each level takes the nearest of those left, but not more than its share.
  var ends = [0.0, 0.0, 0.0, 0.0]
  for level in 0..3:
    if level >= least:
      let (fine, most) = Levels[level]
      let reach = scale / fine
      let start = if level > 0: ends[level - 1] else: 0.0
      var bins = default(array[48, int])
      for f in c.far:
        if f >= start and f < reach: inc bins[int(f / reach * 48)]
      var (sum, k) = (0, 0)
      while k < 48 and sum + bins[k] <= most:
        sum += bins[k]
        inc k
      ends[level] = float64(k) / 48 * reach
  for i in first..<c.rows.len:
    let f = c.far[i]
    if f >= 0:
      let level = if f < ends[0]: 0 elif f < ends[1]: 1 elif f < ends[2]: 2
        elif f < ends[3]: 3 else: 4
      r.draw(Figure(shape: c.figures[level], look: c.look,
        place: c.rows[i].place, shadow: false), [], [c.rows[i].row])
      let hold = Hold(int(c.rows[i].row.z) div 4)
      for p in 0..<HeldBy.len:
        if hold in HeldBy[p] and (hold != Lantern or c.lamps > 0):
          r.draw(Figure(shape: c.props[p], look: c.propLook,
            place: c.rows[i].place, shadow: false), [], [c.rows[i].row])
  for i in 0..<c.owls.len:
    let at = c.owls[i].last
    if sight.sees(at.x, at.y, at.z, 1.4):
      r.draw(Figure(shape: c.owlShape, look: c.owlLook,
        place: c.owls[i].place, shadow: false), [], [c.owls[i].row])
  var flying = false
  for t in c.tosses:
    if t.strength > 0: flying = true
  if flying and stands:
    r.draw(Figure(shape: c.paperShape, look: c.paperLook, shadow: false))
