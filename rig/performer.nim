## What a character remembers and how it takes an `Actor` each frame: its
## speed, which move it does, its aim, its eyes. The hero's own code runs in
## between; `character` puts it all together. Blows, casts and hops are told
## once, when they happen.

import std/math
import ../core/[chance, kinds]
import actor, face, figure, maths, model, moves, pose, rigging, springs, tunnel

type
  Choice = object
    began: Seconds
    yes: bool

  Looking = enum
    ## What the eyes are on.
    Nothing, TheMoon, AFoe, TheCamera, ASpot

  Performer* = object
    ## What every hero's rig keeps besides the puppet. Times are by `t`, those
    ## of moves by `now.time`.
    puppet*: Puppet
    face*: Face
    actor*: Actor               ## as of this frame
    now*: Snapshot
    born*: bool
    isShown*: bool              ## in its last frame there was something to draw
    t*: Seconds
    big*: float32               ## how many times its figure's size it stands
    size: Ease
    digs*: bool                 ## its own code sees to its tunnels
    # the move
    doing*: Move                ## it was last told to do
    act: Move                   ## the unit's
    actT: float32
    began*, last: Seconds       ## the unit's act; and the last one that was something
    since1: Seconds             ## of the move
    count: int                  ## of attacks
    fell: Seconds               ## when it began to fall from the sky, or `Always`
    over: Move                  ## how the match ended
    overAt, posedAt: Seconds
    ownAt, ownFrom: Seconds
    ownOf: Move
    pressed: array[Move, Seconds]
    chosen: array[Move, Choice]
    aim: float32
    aimed, blowAt, hopAt: Seconds
    sailed: bool
    # where it goes
    at: Vec3
    v*: Vec3                    ## how fast
    walked: Vec3                ## all the way it came, in its own size
    gone: Vec3                  ## since its speed was last measured
    goneFor, before: float32
    lastV: Vec3
    on, hasFloor: bool
    floor, rise: float32
    stand*, drifts*: Vec3       ## how far off it stands from the unit, in its own size
    shift*: Vec3                ## where its feet are drawn
    tunnel*: Tunnel
    # its looks
    looking: Looking
    eyesOn: Seconds
    spot: Vec3
    called*: Seconds            ## when somebody last called it
    flash: Seconds
    bright: float32
    numbers*: array[4, Vec4]    ## what the hero's look reads, in its order
    stiff*: bool                ## a cardboard copy: its face never changes
    # what befell it
    flung*: Seconds             ## when it was knocked off the map, or `Always`
    rose: Seconds               ## when it began to fly off, or `Always`
    foot, goal: Vec3
    chuteAt: Seconds            ## when its parachute opened, and for how long
    chuteFor: float32
    flatAt: Seconds             ## when something heavy fell on it, and how flat it got
    flatness: float32

const
  HopTime: float32 = 0.5
  HopHeight: float32 = 1.3
  AimKept: float32 = 0.7
  FallTime: float32 = 1.2
  FallHeight: float32 = 70
  FarHeight: float32 = 14
  RiseTime: float32 = 1.9
  RiseHeight: float32 = 27
  RiseTurns: float32 = 2

template rig*(p: Performer): untyped = p.puppet.rig

proc initPerformer*(m: Model; seed: int): Performer =
  ## `seed` tells apart those with the same figure: the unit's id.
  let seedling = abs(seed) mod 31
  result = Performer(puppet: initPuppet(m, seedling), face: initFace(m.temper, seedling),
    big: m.body.shape.big, began: LongAgo, last: LongAgo, fell: LongAhead, ownFrom: LongAgo,
    aimed: LongAgo, blowAt: LongAgo, hopAt: LongAgo, called: LongAgo, flash: LongAgo, bright: 1,
    flung: LongAhead, rose: LongAhead, chuteAt: LongAgo, flatAt: LongAgo)
  for a in Move: result.pressed[a] = LongAgo

func since*(p: Performer; at: Seconds): float32 {.inline.} = float32(p.t - at)

func since*(p: Performer; act: Move): float32 =
  ## Seconds since the ability was cast.
  p.since(p.pressed[act])

func isFlung*(p: Performer): bool = p.flung != LongAhead

proc tip*(p: Performer; roll, pitch, up: float32): Place =
  ## Turns the whole figure about a point above its feet, in degrees; for
  ## `whole`.
  let ahead = heading(p.puppet.hipYaw)
  let middle = vec3(p.actor.at.x, p.at.y + up, p.actor.at.z)
  result = place(middle) * turnAbout(ahead, roll * Degree) *
    turnAbout(vec3(ahead.z, 0, -ahead.x), pitch * Degree) * place(-middle)

func moving*(p: Performer): Move =
  ## What it does, or None once the move is over.
  result = None
  let model = p.puppet.model
  if model.has(p.doing):
    if model.moves[p.doing].repeats >= 0 or
        p.now.t < (if p.now.dur != 0: p.now.dur else: model.moves[p.doing].length):
      result = p.doing

func strides*(p: Performer; phase: var float32; pace: float32) =
  ## Moves a hero's own phase on with the feet, and at `pace` towards theirs.
  let feet = p.puppet.feet
  let dt = p.actor.dt
  phase = fraction(phase + feet.rate * dt)
  phase = fraction(phase + nearFraction(feet.phase - phase) * (1 - exp(-pace * dt)))

proc choose*(p: var Performer; act: Move; yes: bool): bool =
  ## Decides once for each thing the unit does.
  if p.chosen[act].began != p.began: p.chosen[act] = Choice(began: p.began, yes: yes)
  result = p.chosen[act].yes

# -----------------------------------------------------------------------------
# News

proc onCast*(p: var Performer; act: Move) =
  p.pressed[act] = p.t
  p.face.blink

proc onAttack*(p: var Performer) = p.blowAt = p.t

proc onHop*(p: var Performer) = p.hopAt = p.t

proc feels*(p: var Performer; mood: Mood; much, time: float32) =
  feel p.face, p.puppet.model.temper, mood, much, time

proc onHit*(p: var Performer; damage: float32; way: Vec3; steady, light: bool) =
  ## `steady` damage comes bit by bit; `way` may be nothing.
  let share = damage / max(200'f32, p.actor.maxHp)
  let bright = if light: 0.35'f32 else: clamp(0.3 + 6 * share, 0.3, 1)
  if not steady and (p.since(p.flash) > 0.32 or bright > p.bright + 0.15):
    p.flash = p.t
    p.bright = bright
  if dot(way, way) > 0:
    hit p.puppet, way, clamp(0.35 + 5 * share, 0.35, 1.7) * (if steady: 0.25'f32 else: 1) *
      (if light: 0.45'f32 else: 1)
  if not steady or p.face.chance.roll > 0.7:
    feels p, Hurt, (if light: 0.4'f32 else: min(1'f32, 0.55 + 4 * share)),
      (if steady: 0.12'f32 else: 0.24 + min(0.3'f32, 2 * share))

proc onKill*(p: var Performer) = feels p, Happy, 1, 1.7

proc onCalled*(p: var Performer) =
  ## Somebody points at it in the menu: it looks at the camera.
  p.called = p.t
  p.looking = TheCamera
  p.eyesOn = p.t + 1.3
  p.face.blink
  feels p, Happy, 0.6, 0.9

proc onDrill*(p: var Performer; own, goes: bool; hole, out1, digger: Vec3) =
  ## Digby's drill opens a hole under it; when it `goes` through the moon,
  ## `out1` is where it comes out. `digger` is where Digby went in, `own`
  ## says that it is Digby.
  if not (own and p.tunnel.busy(p.t)):
    let late = (if own and p.doing == R: clamp(p.now.t - p.now.hit, 0, 0.38) else: 0'f32) +
      (if goes: 0.0167'f32 else: 0)
    dive p.tunnel, Dive(at: p.t - late, late: late, from1: hole, to: (if goes: out1 else: hole),
      high: max(0'f32, p.actor.at.y), hasLead: not own, lead: digger)

proc onSwept*(p: var Performer; digger: Vec3) =
  ## Digby's drive through the moon takes it along while it is under ground.
  if p.actor.at.y < -1 and not p.tunnel.busy(p.t):
    var way = wayOut(p.actor, p.t)
    way.hasLead = true
    way.lead = digger
    dive p.tunnel, way

proc trade*(a, b: var Performer) =
  ## The two change bodies, for a jump to where the other one was.
  let later = b.now.time - a.now.time
  swap a.puppet, b.puppet
  swap a.at, b.at
  swap a.v, b.v
  swap a.lastV, b.lastV
  swap a.walked, b.walked
  swap a.before, b.before
  swap a.rise, b.rise
  proc shifted(p: var Performer; by: Seconds) {.nimcall.} =
    p.began += by
    p.last += by
    p.ownAt += by
    p.ownFrom += by
    p.overAt += by
    p.posedAt += by
    for act in Move: p.chosen[act].began += by
    if p.fell != LongAhead: p.fell += by
    p.now.time += by
    p.gone = Zero
    p.goneFor = 0
  shifted a, later
  shifted b, -later

proc onOver*(p: var Performer; won: bool) =
  p.over = if won: Win else: Lose
  p.overAt = p.now.time

proc onFlattened*(p: var Performer; flat: float32 = 0.6) =
  ## Something heavy falls on it.
  p.flatAt = p.t
  p.flatness = flat

proc onClonk*(p: var Performer; way: Vec3) =
  ## Its lead boots come down as it is pushed that way.
  hit p.puppet, way, 0.85

proc onParachute*(p: var Performer; time: float32) =
  ## Hangs from an open parachute for `time` seconds.
  p.chuteAt = p.t
  p.chuteFor = time

proc squash*(p: var Performer) =
  ## Bends the finished pose: flat and wide under something heavy, then
  ## wobbling back; and swinging under a parachute.
  let hit = p.since(p.flatAt)
  if hit >= 0 and hit <= 1.2:
    let tall = max(0.2'f32,
      1 - p.flatness * min(1'f32, hit / 0.035) * exp(-6.5 * hit) * cos(17 * hit))
    let wide = 1 / sqrt(tall)
    let size = vec3(wide, tall, wide)
    stretchAll p.rig, size, p.actor.at - times(p.actor.at, size)
  let hangs = p.since(p.chuteAt)
  if hangs >= 0 and hangs < p.chuteFor:
    func sway(t, long: float32): float32 {.nimcall.} =
      sin(t * 5.4 + 0.5) * smooth(t / 0.35) * smooth((long - t) / 0.35)
    whole p.rig, p.tip(12 * sway(hangs, p.chuteFor), 5 * sway(hangs * 0.8 + 0.3, p.chuteFor),
      3 * p.actor.size)

func flashes*(p: Performer): float32 =
  ## How white a hit makes it now, 0 to 1.
  p.bright * (1 - smoother((p.since(p.flash) - 0.06) / 0.1))

# -----------------------------------------------------------------------------
# Which move it does

func acts(p: Performer): bool =
  p.actor.act in {Attack, Q, Space, R, Q2, Space2, R2} and p.actor.actT < p.actor.actDur and
    p.doing != None

proc targetAim(p: Performer): (bool, float32) =
  result = (false, 0'f32)
  let e = p.actor
  if e.hasTarget and p.since(p.blowAt) <= 0.8 and p.act in {Attack, None}:
    let way = yawOf(e.target - e.at)
    if abs(wrapAngle(way - yawOf(e.face))) < 1.2 or e.actT > e.actDur: result = (true, way)

func sails(p: var Performer): bool =
  ## Whether something throws it through the air.
  let e = p.actor
  let up = e.at.y > 1.5 and e.v.y > 4 and not p.hasFloor
  let already = p.doing == Sail
  p.sailed = already and (p.sailed or e.at.y < 0.05)
  result = (e.act in {None, Land} or e.actT >= e.actDur + 0.1) and
    Air notin e.flags and Stun notin e.flags and
    (if already: p.puppet.sinceHit < 0.5 and not (up and p.sailed) else: up)

proc begins*(p: var Performer) =
  ## Notices that the unit does something new. The hero's own rule for what
  ## move that is runs after this, `does` after the rule.
  let e = p.actor
  if e.where == Falling and p.fell == LongAhead: p.fell = p.now.time + p.now.landIn - FallTime
  if e.act != p.act or e.actT < p.actT - 0.02 or not p.born:
    if e.act == Attack: inc p.count
    p.act = e.act
    p.began = p.now.time - e.actT
    if e.act != None: p.last = p.began
  p.actT = e.actT

func windupOf(e: Actor; act: Move): float32 =
  ## When the blow of an attack or an ability falls, or 0.
  case act
  of Attack:
    let beats = e.interval / e.windup
    let long = e.actDur - 0.25
    if long < 0.02 or e.actDur > long * beats + 0.002: e.actDur / beats else: long
  of Q: e.windups[0]
  of Space: e.windups[1]
  of R: e.windups[2]
  else: 0'f32

proc does*(p: var Performer; ruled: bool; own: Move) =
  ## Picks the move: a fall, the end of the match, the hero's `own` if its
  ## rule gave one, or what the unit does.
  let e = p.actor
  let now = p.now.time
  let model = p.puppet.model
  let acts = e.act != None
  var act = if e.act == Land and e.actT > 0.25: None else: e.act
  var began = p.began
  var (hit, dur) = (0'f32, 0'f32)
  if p.fell != LongAhead and e.where != Falling and
      ((acts and e.act != Land) or length(p.now.v) > 1.2 or now - p.fell > 3.4):
    p.fell = LongAhead
  let falls = p.fell != LongAhead
  if falls:
    act = Fall
    began = p.fell
    hit = FallTime
    dur = FallTime + model.moves[Fall].length - model.moves[Fall].hit
  elif p.over != None:
    act = p.over
    began = p.overAt
  var has = ruled and p.over == None and not falls
  var move = own
  if not (has and own != None) and p.over == None and not falls and p.sails:
    has = true
    move = Sail
  if has:
    if move != p.doing or (e.act == p.ownOf and p.began > p.ownFrom + 0.04):
      p.ownAt = if acts and e.actT < 0.25: p.began else: now
      p.ownOf = e.act
      p.ownFrom = p.began
    act = move
    began = p.ownAt
  let hops = p.since(p.hopAt)
  if hops < (if p.doing == Hop: 0.75'f32 else: 0.4) and now - hops > p.last and e.at.y < 0.3 and
      (act == None or (acts and e.actT > e.actDur + 0.15 and p.over == None and
        not falls and not has)):
    act = Hop
    began = now - hops
    hit = HopTime
    dur = 0.75
  if act != None and hit == 0 and model.has(act):
    let blow = e.windupOf(if not has: act elif acts and began == p.began: e.act else: None)
    if blow > 0 and not model.moves[act].lands:
      hit = blow
      dur = max(blow + model.moves[act].length - model.moves[act].hit, 0.1)
  if act == None and e.posing == Front and model.has(e.rests):
    act = e.rests
    if p.doing != act: p.posedAt = now
    began = p.posedAt
  if act != p.doing or began > p.since1 + 0.04:
    p.since1 = began
    p.now.n = p.count
  p.doing = act
  p.now.act = act
  p.now.t = if act != None: max(0'f32, float32(now - began)) else: 0'f32
  p.now.dur = dur
  p.now.hit = hit

# -----------------------------------------------------------------------------
# Where it is

proc drawnAt(at, camera: Vec3): Vec3 =
  ## Where something high up is drawn: not too near the camera.
  let off = at - camera
  let far = max(0.01'f32, length(off))
  let square = (far * far) / (FarHeight * FarHeight)
  let kept = FarHeight * sqrt(sqrt(1 + square * square))
  result = at + off * ((kept - far) / far * smoother((at.y - 5) / 9))

proc leave(p: var Performer) =
  ## Is gone; the next time it appears it starts afresh.
  p.hasFloor = false
  p.on = false
  p.rose = LongAhead
  p.flung = LongAhead
  if p.born:
    p.born = false
    p.puppet = initPuppet(p.puppet.model, p.puppet.seedling)
    p.doing = None
    p.act = None
    p.fell = LongAhead
    p.hopAt = LongAgo

proc takeOver*(p, other: var Performer) =
  ## A new performer goes on with the body of another, which starts afresh.
  ## For the copy of a hero that is knocked off the map.
  if other.born:
    swap p.puppet, other.puppet
    swap p.face, other.face
    p.now = other.now
    p.size = startAt(other.size.x)
    p.t = other.t
    p.flash = other.t
    p.flung = other.t
    p.born = true
    p.aim = other.aim
    p.at = other.at
    p.on = other.on
    p.hasFloor = other.hasFloor
    p.floor = other.floor
    p.rise = other.rise
    p.walked = other.walked
    p.lastV = other.lastV
    p.before = other.before
    other.leave

proc rises*(p: var Performer; e: var Actor): bool =
  ## Knocked out, it flies up and out of the picture. Changes `e` to say so,
  ## and returns false once there is nothing left to draw.
  result = true
  if e.where == Sky:
    if p.born and p.rose == LongAhead:
      p.rose = p.t + e.dt
      p.flung = p.rose
      p.foot = p.at
      p.goal = p.at
    let gone = (p.since(p.rose) + e.dt) / RiseTime
    result = p.born and gone < 1
    if result:
      p.goal += (vec3(e.at.x, RiseHeight, e.at.z) - p.goal) * (1 - exp(-5 * e.dt))
      let sky = e
      e = p.actor
      e.dt = sky.dt
      e.camera = sky.camera
      e.where = Ground
      e.act = None
      e.flags = e.flags * {Invisible} + {Air}
      e.at = p.foot + (vec3(p.goal.x, RiseHeight, p.goal.z) - p.foot) *
        (1 - (1 - gone) * (1 - gone) * (1 - gone))
    else:
      p.t += e.dt
      p.leave

proc measure(p: var Performer; off: Vec3; dt: float32) =
  ## Finds its speed from how far it went.
  p.walked += off * (1 / p.big)
  p.gone += off
  p.goneFor += dt
  if p.goneFor > 0.0025:
    if length(p.gone) < 2.5 + 40 * p.goneFor:
      let v = p.gone * (1 / p.goneFor)
      let change = v - p.lastV
      # half a frame on, as it speeds up now
      p.v = v
      if p.before > 0:
        p.v += change * (p.goneFor / (p.before + p.goneFor) *
          min(1'f32, 2 / (length(change) + 1e-6)))
      p.lastV = v
      p.before = p.goneFor
    else:
      p.before = 0
      p.lastV = p.v
    p.gone = Zero
    p.goneFor = 0

proc goes*(p: var Performer; e: Actor; hasFloor: bool; floor: float32) =
  ## Follows the unit: its place, speed and height. `floor` is what it stands
  ## on when that isn't the ground, such as Halley's board.
  p.actor = e
  p.t += e.dt
  follow p.size, e.size, 9, e.dt
  p.big = p.size.x * p.puppet.model.body.shape.big
  let hop = min(1'f32, p.since(p.hopAt) / HopTime)
  let hops = 4 * HopHeight * hop * (1 - hop)
  let stands = hasFloor and e.where == Ground and not p.isFlung
  let on = stands and (p.hasFloor or not p.born)
  let high = (if on: floor else: e.at.y) + hops
  if p.born:
    measure p, flat(e.at - p.at), e.dt
  else:
    p.v = flat(e.v)
    p.lastV = p.v
    p.walked = flat(e.at)
    p.before = 0
    p.gone = Zero
    p.goneFor = 0
  if stands and p.hasFloor and e.dt > 0: p.rise = (floor - p.floor) / e.dt
  if on != p.on:
    p.on = on
    if p.born and p.hasFloor: p.puppet.lift
  p.hasFloor = stands
  p.floor = floor
  p.at = vec3(e.at.x, high, e.at.z)
  p.now.time += (if p.born: e.dt else: 1 + e.dt)
  p.now.at = p.walked + vec3(0, (if on: hops else: max(0'f32, high)) / p.big, 0)
  p.now.v = p.v * (1 / p.big)
  p.shift = drawnAt(p.at, e.camera)
  p.now.landIn = if e.where == Falling: FallTime * (1 - cbrt(max(0'f32, 1 - high / FallHeight)))
    else: -1'f32

proc poses*(p: var Performer) =
  ## Aims, and has the puppet pose itself in the world.
  let e = p.actor
  let faces = yawOf(e.face)
  let (has, way) = p.targetAim
  if p.acts:
    p.aim = if has: way else: faces
    p.aimed = p.t
  elif p.since(p.aimed) > AimKept or not p.born: p.aim = faces
  elif p.act == Attack and has: p.aim = way
  p.now.yaw = faces
  p.now.aim = p.aim
  p.now.flags = {}
  if Air in e.flags: incl p.now.flags, Flung
  if Stun in e.flags: incl p.now.flags, Dazed
  if Root in e.flags: incl p.now.flags, Held
  if e.posing != InPlay: incl p.now.flags, Posing
  if p.tunnel.used and not p.digs: surface p.tunnel, e, p.t, p.puppet, p.now
  var now = p.now
  now.at += flat(p.stand)
  now.v += flat(p.drifts)
  update p.puppet, now
  resize p.rig, p.now.at, p.big, p.shift
  if p.tunnel.used and not p.digs:
    tumble p.tunnel, e, p.t, p.puppet, p.puppet.model.body.shape.top, true
  if p.isFlung:
    # knocked off the map: it turns head over heels
    let gone = p.since(p.flung)
    let turns = if p.rose == LongAhead: 5.5 * gone * gone + 2.5 * gone
      else: Tau * RiseTurns * (1 - (1 - gone / RiseTime) * (1 - gone / RiseTime))
    whole p.rig, turnAround(p.rig.at(Hips), unit(vec3(e.face.z, 0.35, -e.face.x)), turns)
  p.born = true

# -----------------------------------------------------------------------------
# Its face

proc picks(p: var Performer) =
  ## Finds something new to look at.
  template chance: untyped = p.face.chance
  let e = p.actor
  let lively = p.puppet.model.temper.eyes
  let what = chance.roll
  p.looking = Nothing
  p.eyesOn = p.t + (0.35 + 1.3 * chance.roll) / (0.5 + 0.5 * lively)
  let near = e.moonDown and length(flat(e.moon - e.at)) < 26
  if e.posing != InPlay: p.looking = if what < 0.62 or p.face.awake: TheCamera else: ASpot
  elif near and what < 0.34: p.looking = TheMoon
  elif what < 0.7: p.looking = AFoe
  elif what < 0.7 + 0.2 * lively: p.looking = ASpot
  if p.looking == ASpot:
    p.spot.x = chance.roll * 2 - 1
    p.spot.y = chance.roll * 0.9 - 0.4
    p.spot.z = 0.6 + chance.roll

proc looks*(p: var Performer) =
  ## Picks something to look at and moves the face on.
  let e = p.actor
  let body = p.puppet.model.body
  let head = if body.shape.faceOnChest: Chest else: Head
  let eyes = if body.shape.faceOnChest:
      p.rig.at(head, 0, body.shape.face.up - body.shape.chest.up,
        body.shape.face.ahead - body.shape.chest.ahead)
    else: p.rig.at(head, body.skull)
  var has = not p.stiff
  var to = e.gaze
  if p.acts or p.since(p.aimed) < 0.25:
    to = eyes + heading(p.aim) * 6 - vec3(0, 0.5, 0)
  elif not e.gazes:
    if p.t > p.eyesOn: p.picks
    case p.looking
    of Nothing: has = false
    of TheMoon: to = e.moon + vec3(0, 2, 0)
    of AFoe:
      has = has and e.hasFoe
      to = e.foe
    of TheCamera: to = e.camera
    of ASpot: to = p.rig.at(Chest, p.spot.x * 4, p.spot.y * 3 + 0.6, p.spot.z * 4)
  p.face.awake = e.posing == Portrait
  update p.face, p.puppet.model.temper, e.dt, p.puppet.face, p.rig.place(head).axes, eyes, to,
    has, not p.stiff and (Stun in e.flags or p.isFlung)

proc plainNumbers*(p: var Performer) =
  ## What most looks read: 0 the face, 1 the gaze.
  let f = p.face.shown
  p.numbers[0] = vec4(f[Lids], f[Brows], f[Mouth], f[Corners])
  p.numbers[1] = vec4(f[GazeX], f[GazeY], f[Effort], f[Daze])
