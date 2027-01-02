## Khep: a beetle with four arms that rolls a ball about, kicks it, rides it
## and hauls the moon.

import std/math
import kit/springs
import ../../core/kinds
import ../[actor, figure, limbs, maths, model, moves, performer, pose, rigging]
import khep_figure, khep_star

export KhepShape, KhepTemper, khep_star

type
  KhepParts* = object
    star*: StarState
    limbs: Limbs
    began, born: bool
    top, still: float32
    moonAt, left: Seconds
    source: Vec3               ## where its ball comes from
    over, sizeOf, atX, atZ: Spring
    push, ride, haul, kickAt, spins: float32
    was: Move
    hp, hum, face: float32
    home: Vec3
    grown: Star                ## the ball while held, and where it was let go
    away: Vec3
    held: float32
    sized, along, goes, rides, hands, heads, press, leans, looks, glance: Spring
    hums, fans, cases, glass, disc, moons, hold, rub, hot, all: Spring
    kick, padX, padZ: Spring
    right, left1, rightLets, leftLets: Spring

  Hands = object
    ## Which of them hold the ball; `says` whether the move decides it.
    says: bool
    right, left: float32

  Paddle = object
    ## Who paddles the ball it rides: an arm, or a leg from 4 on.
    limb: int
    side, ahead, late: float32

const
  Sink: float32 = 0.34
  HaulReach: float32 = 0.62
  HighHands = [1.3'f32, 1.26, 1.2, 1.16]
  LowHands: float32 = 0.92
  Paddles = [Paddle(limb: 0, side: 0.44, ahead: 0.44, late: 0),
    Paddle(limb: 3, side: -0.56, ahead: 0.06, late: 0),
    Paddle(limb: 4, side: 0.42, ahead: -0.42, late: 0),
    Paddle(limb: 1, side: -0.44, ahead: 0.44, late: 0.5),
    Paddle(limb: 2, side: 0.56, ahead: 0.06, late: 0.5),
    Paddle(limb: 5, side: -0.42, ahead: -0.42, late: 0.5)]
  Moonstruck: float32 = 0.25

proc initKhep*(): KhepParts =
  result = default(KhepParts)
  result.limbs = initLimbs()
  result.moonAt = LongAgo
  result.left = LongAgo
  result.born = true
  result.home = vec3(0, 0, 1)

func bySize(size: float32; t: array[4, float32]): float32 =
  ## A number given for each size of ball, and between them.
  let n = int(clamp(size, 0, 2))
  result = mix(t[n], t[n + 1], size - float32(n))

func pace(phase, ground: float32): (float32, float32) =
  ## A limb that pushes back for the part `ground` of its round and then goes
  ## forward: how far ahead it is, and how high.
  if phase < ground: result = (phase / ground - 0.5, 0'f32)
  else:
    let t = (phase - ground) / (1 - ground)
    let speed = (1 - ground) / ground
    let up = sin(Pi * t)
    result = (0.5 + t * (speed + t * (-3 - 3 * speed + t * (2 + 2 * speed))), up * up)

func holds(act: Move; time, hit: float32): Hands =
  func to(right, left: float32): Hands = Hands(says: true, right: right, left: left)
  case act
  of Attack, Catch: to(1, 1)
  of Lose, Win, PoseStill, Polish, Q2: to(1, 0)
  of Q: to(one(time >= hit + 0.42), 0)
  of R: to(one(time >= hit + 1.2), 0)
  of Hop, Land, Fall, Mount, Ride, RideAttack, Space, Space2, Haul, Await, Rest: to(0, 0)
  else: Hands(says: false, right: 1, left: 0)

proc khepFloor*(d: var KhepParts; e: Actor; now: Seconds): (bool, float32) =
  ## What it stands on: the ball while it rides it. Runs before anything else
  ## and moves the ball on.
  update d.star, e, now
  let ball = d.star.star
  result = (false, 0'f32)
  if e.where == Ground and ball.there and ball.up != 0:
    let rides = Hero1 in e.flags
    if ball.r > d.top - 0.02 or rides: d.top = ball.r
    result = (true, e.at.y + ball.up * (ball.low + 2 * d.top - Sink * e.size - e.at.y) +
      2.6 * d.top * d.over.eased(rides, e.dt, 0.12) * ball.up * (1 - ball.up))

proc standsBack(p: var Performer; d: var KhepParts; hauls: bool) =
  ## How far from its place it stands: farther from a big ball, close to the moon.
  let e = p.actor
  let ball = d.star.star
  let size = d.sizeOf.eased((if ball.there: ball.size else: 0'f32), e.dt, 0.5)
  let leans = (p.moving == Q and p.now.t < p.now.hit + 0.25) or p.moving == Rest
  let walks = length(p.now.v) > 0.7 and p.moving == None
  let far = if not ball.there or e.where != Ground or Hero1 in e.flags: 0'f32
    elif leans: bySize(size, [-0.05'f32, -0.16, -0.3, -0.44])
    elif walks: bySize(size, [0.04'f32, 0.24, 0.46, 0.66])
    else: bySize(size, [0.02'f32, 0.14, 0.26, 0.36])
  var to = if ball.there: ball.way * -far else: Zero
  if hauls:
    let toMoon = flat(e.moon - e.at)
    let low = 1.25 * e.size - MoonR - e.moon.y
    to = unit(toMoon) * (max(0'f32, length(toMoon) - sqrt(max(0.5'f32, MoonR * MoonR - low * low)) -
      HaulReach * e.size) / e.size)
  let soon: float32 = if leans: 0.18 else: 0.32
  let stand = vec3(d.atX.eased(to.x, e.dt, soon), 0, d.atZ.eased(to.z, e.dt, soon))
  if not d.began:
    d.began = true
    p.drifts = Zero
  elif e.dt > 0: p.drifts = (stand - p.stand) * (1 / e.dt)
  p.stand = stand

proc khepRule*(p: var Performer; d: var KhepParts): (bool, Move) =
  let e = p.actor
  let ball = d.star.star
  let ground = e.where == Ground
  let rides = ground and Hero1 in e.flags
  let above = ball.there and ball.up != 0 and not rides
  if Hero2 in e.flags and not rides: d.moonAt = p.t
  let hauls = p.since(d.moonAt) < Moonstruck and e.hasMoon and e.at.y == 0
  standsBack p, d, hauls and p.moving == Haul
  if e.act == Attack and e.actT < e.actDur + 0.2:
    return if rides or p.moving == RideAttack: (true, RideAttack) else: (false, None)
  if above: p.now.at.y = max(p.now.at.y, (e.at.y - 0.45 * ball.up) / e.size)
  if e.act == Space2: return (false, None)
  if above and e.values[2] > 0: return (true, Space2)
  if rides and (e.act == None or e.act == Space or e.actT > min(e.actDur, p.since(Space))):
    return (true, if p.since(Space) < 0.3: Mount else: Ride)
  let busy = e.act != None and e.act != Land and e.actT < max(e.actDur, 0.35)
  let comes = e.returning
  if comes.there: d.source = flat(comes.at - e.at)
  if e.flags * {Stun, Air} != {} or not ground or e.at.y > 0.3:
    d.still = 0
    return (false, None)
  let act = if busy: None
    elif ball.there and ball.home < 0.7: Catch
    elif hauls: Haul
    elif comes.there and length(d.source) < 0.42 * max(comes.values[0], 16): Await
    else: None
  let began = p.t - e.actT
  if act != None:
    if e.act != None: d.left = began
    return (true, act)
  if e.act != None and abs(began - d.left) < 0.03: return (true, None)
  d.still = if length(p.now.v) > 0.3 or (e.act != None and e.actT < 1.6) or
      Root in e.flags or e.posing != InPlay or not ball.there: 0'f32
    else: d.still + e.dt
  result = (false, None)
  if d.still > 5:
    let time = wrap(d.still - 5, 40)
    if time < 5: result = (true, Polish)
    elif time > 13 and time < 34: result = (true, Rest)

proc wings(p: var Performer; d: var KhepParts; act: Move) =
  let e = p.actor
  let (time, hit) = (p.now.t, p.now.hit)
  let lands = e.at.y > 0.03 and e.v.y < 0 and e.at.y < -0.13 * e.v.y
  let open = (act == Space2 and not lands and (p.puppet.airborne or time < 0.1)) or
    (act == R and time < hit + 0.5) or (act == Win and time > 0.3)
  let ajar = if act == Hop and not lands and time < 0.45: 0.35'f32
    elif act == Rise: 0.3
    elif act == PoseStill: 0.16
    elif p.puppet.helpless: 0.12 + 0.12 * wave(p.t, 21)
    else: 0
  let hums = d.hums.eased(act == Space2 or act == Rise, e.dt, 0.1)
  let fans = d.fans.eased(act == Win or act == R, e.dt, 0.3)
  d.hum = wrap(d.hum + e.dt * (74 * hums + 7.5 * fans), Tau)
  let beat = (15 * hums + 10 * fans) * sin(d.hum)
  let cases = d.cases.eased((if open: 1'f32 else: ajar), e.dt, (if open: 0.16'f32 else: 0.26))
  let glass = d.glass.eased(open, e.dt, (if open: 0.2'f32 else: 0.18))
  if cases > 0.001:
    turn p.rig, CaseL, 92, 0, 88, cases
    turn p.rig, CaseR, 92, 0, -88, cases
  if glass > 0.001:
    turn p.rig, WingL, 66, beat, 74, glass
    turn p.rig, WingR, 66, -beat, -74, glass
    let wide = vec3(1 + 0.6 * glass, 1 + 0.6 * glass, 1)
    stretch p.rig, WingL, wide
    stretch p.rig, WingR, wide

proc haulMoon(p: var Performer; d: var KhepParts; much: float32) =
  ## Its back to the moon, it walks its feet up the side and drags.
  let e = p.actor
  let size = e.size
  let out1 = unit(flat(e.at - e.moon))
  let side = vec3(-out1.z, 0, out1.x)
  let speed = length(p.now.v)
  let rate = mix(1.2, 2.8, clamp(speed / 3, 0, 1))
  d.haul = fraction(d.haul + rate * e.dt)
  let middle = e.moon + vec3(0, MoonR, 0)
  for i in 0..<2:
    let hand = sideOf(i)
    let half: float32 = if i == 0: 0 else: 0.5
    let (ahead, high) = pace(fraction(d.haul + half), 0.55)
    let hip = p.rig.at(LegBones[i])
    let up = clamp(arcsin(clamp((hip.y + 0.06 * size - middle.y) / MoonR, -0.95, 0.5)) +
      ahead * clamp(speed * 0.55 / rate, 0.1, 0.5) / MoonR * 1.6, -1.2, 0.4)
    let round = hand * 0.15 * size / MoonR
    let on = out1 * (cos(round) * cos(up)) + side * (sin(round) * cos(up)) + vec3(0, sin(up), 0)
    step p, d.limbs, i, middle + on * (MoonR + (0.17 + 0.16 * high) * size),
      out1 * sin(up) - vec3(0, cos(up), 0), on,
      out1 + side * (0.5 * hand) - vec3(0, 0.8, 0), much, 1
    let (reach, lift) = pace(fraction(d.haul + 0.5 - half), 0.55)
    let fingers = unit(out1 + side * (0.3 * hand))
    let palm = flat(p.rig.at(ArmBones[i] + 1)) +
      fingers * ((0.34 + reach * clamp(speed * 0.55 / rate, 0, 0.5)) * size) +
      side * (0.16 * hand * size) + vec3(0, e.at.y + (0.05 + 0.2 * lift) * size, 0)
    grip p, d.limbs, i, palm, fingers, Upright.y, much, 1

proc holding(e, lets: var Spring; goal, dt, time: float32): float32 =
  e.eased(lets.eased(goal, dt, time * 0.62), dt, time * 0.62)

proc holdsBall(p: var Performer; d: var KhepParts; act: Move; size, goes, pushed: float32) =
  ## Its hands roll the ball, each in its turn.
  let e = p.actor
  let ball = d.grown
  let hands = holds(act, p.now.t, p.now.hit)
  let across = vec3(ball.way.z, 0, -ball.way.x)
  let soon: float32 = if act == Q or act == R: 0.09 else: 0.14
  let right = d.right.holding(d.rightLets, (if hands.says: hands.right else: 1'f32), e.dt,
    (if hands.says and hands.right == 0: soon else: 0.24'f32))
  let left = d.left1.holding(d.leftLets,
    (if hands.says: hands.left else: clamp(size * 1.3, 0, 1)), e.dt,
    (if hands.says and hands.left == 0: soon else: 0.24'f32))
  let hold = d.hold.x
  d.held = max(hold * max(right, left), d.rides.x)
  let rubs = d.rub.eased(act == Polish and p.now.t > 1.2 and p.now.t < 3.7, e.dt, 0.4)
  let hot = d.hot.eased(e.values[3], e.dt, 0.3) * (1 - goes) * max(0'f32, wave(p.t, 11)) * 0.16
  let all = d.all.eased(size > 2.4 and (act == None or act == Attack), e.dt, 0.3)
  for arm in [1, 0, 3, 2]:
    let low = arm > 1
    if low and all < 0.001: continue
    let isRight = (arm and 1) == 1
    let side: float32 = if isRight: 1 else: -1
    const Ground: float32 = 0.3
    let phase = if low: 2 * d.push + (if isRight: 0'f32 else: 0.5)
      else: d.push + (if isRight: 0.5'f32 else: 0)
    let (ahead, high) = pace(fraction(phase), Ground)
    let rolls = clamp(pushed * Ground / max(p.puppet.feet.rate, 1.2) / ball.r, -1.1, 1.1)
    let up = arcsin(clamp(((if low: LowHands else: bySize(size, HighHands)) * e.size -
      ball.r) / ball.r, -0.9, 0.9)) + ahead * rolls * (if low: 0.5'f32 else: 1) * goes +
      rubs * (0.36 + 0.24 * wave(p.t, 6.5, 1.5708))
    let out1 = (if low: 0.24'f32 else: mix(0.16, 0.42, max(0'f32, left))) * side *
      clamp(1 / ball.r, 0.4, 1) + rubs * 0.42 * wave(p.t, 6.5)
    let flatWay = -(ball.way * cos(out1) + across * sin(out1))
    let on = flatWay * cos(up) + vec3(0, sin(up), 0)
    let fingers = flatWay * -sin(up) + vec3(0, cos(up), 0)
    let lift = (0.05 + 0.2 * high * goes * min(1'f32, abs(pushed) / 3) + hot) * e.size
    grip p, d.limbs, arm, ball.at + on * (ball.r + lift), fingers, on,
      hold * (if isRight: right else: left) * (if low: all else: 1'f32)

proc kicks(p: var Performer; d: var KhepParts; act: Move) =
  ## With both feet.
  let e = p.actor
  let ball = d.grown
  let (time, hit) = (p.now.t, p.now.hit)
  if act == Q and time < hit + 0.3:
    let t = clamp((time / hit - 0.5) / 0.5, 0, 1)
    d.kickAt = if time < hit: t * t * (0.4 + 0.6 * t)
      else: 1 + 0.25 * sin(Pi * clamp((time - hit) / 0.3, 0, 1))
  if act == Q and time < hit: d.home = ball.way
  let strikes = act == Q and e.values[2] < 0.5 and time > hit * 0.35 and time < hit + 0.08
  let much = d.kick.eased(strikes, e.dt, (if time < hit: 0.06'f32 else: 0.11))
  if much > 0.001:
    let across = vec3(d.home.z, 0, -d.home.x)
    for leg in 0..<2:
      let hip = p.rig.at(LegBones[leg])
      let high = hip.y + 0.02
      let on = clamp((high - ball.at.y) / ball.r, -0.85, 0.85)
      let to = vec3(e.at.x, high, e.at.z) +
        d.home * (0.78 * e.size + ball.r * (1 - sqrt(1 - on * on))) -
        across * (sideOf(leg) * 0.13 * e.size)
      let from1 = hip + d.home * (0.1 * e.size) - vec3(0, 0.2 * e.size, 0)
      step p, d.limbs, leg, from1 + (to - from1) * d.kickAt, vec3(0, -1, 0), -d.home,
        vec3(0, -1, 0) - d.home * 0.4, much

proc paddles(p: var Performer; d: var KhepParts; ahead: Vec3; rides, hands: float32) =
  ## All six on top of the ball it rides.
  let e = p.actor
  let ball = d.grown
  let goes = if e.posing != InPlay: ahead * 5 else: p.now.v
  let v = vec3(d.padX.eased(goes.x, e.dt, 0.22), 0, d.padZ.eased(goes.z, e.dt, 0.22))
  let rate = mix(0.9, 2.7, clamp(length(v) / 5, 0, 1))
  var step = (v + ahead * 0.7) * (0.36 / rate)
  step = step * (1 / max(1'f32, length(step) / 0.95))
  d.ride = fraction(d.ride + rate * e.dt)
  let across = vec3(ahead.z, 0, -ahead.x)
  for i in 0..<Paddles.len:
    let paddle = Paddles[i]
    let (far, high) = pace(fraction(d.ride + paddle.late), 0.36)
    let off = across * (paddle.side * e.size) + ahead * (paddle.ahead * e.size) + step * far
    let out1 = min(0.94'f32, length(off) / ball.r)
    let on = unit(off) * out1 + vec3(0, sqrt(1 - out1 * out1), 0)
    let at = ball.at + on * (ball.r + (0.04 + 0.17 * high) * e.size)
    let toes = unit((ahead + across * (0.35 * signOf(paddle.side))).across(on))
    if paddle.limb >= 4:
      step p, d.limbs, paddle.limb - 4, at + on * (0.13 * e.size), toes, on,
        across * (signOf(paddle.side) * 1.2) - ahead * 0.5 + vec3(0, 0.7, 0), rides, 2
    else: grip p, d.limbs, paddle.limb, at, toes, on, hands, 2

proc khepParts*(p: var Performer; d: var KhepParts) =
  let e = p.actor
  let ball = d.star.star
  let act = p.moving
  if d.born:
    d.born = false
    d.hp = e.hp
    d.face = yawOf(e.face)
  let size = d.sized.eased((if ball.there: ball.size else: 0'f32), e.dt, 0.5)
  let pushed = d.along.eased((if ball.there: dot(p.now.v, ball.way) else: 0'f32), e.dt, 0.18)
  let goes = d.goes.eased(length(p.now.v) > 0.7, e.dt, 0.3)
  let rides = d.rides.eased(e.where == Ground and Hero1 in e.flags and act != Q, e.dt, 0.16)
  let hands = rides * d.hands.eased(act != R, e.dt, 0.12)
  d.face += wrapAngle(yawOf(e.face) - d.face)
  let ahead = heading(d.heads.eased(d.face, e.dt, 0.3))
  # leans into the ball
  let near = if ball.there: 1 - clamp((ball.far - ball.r - 1.5) / 0.8, 0, 1) else: 0'f32
  let press = d.press.eased((if act == None or act == Attack or act == Q2: near else: 0'f32), e.dt,
    0.25)
  let bows = press * mix(bySize(size, [0'f32, 3, 6, 8]), bySize(size, [4'f32, 8, 12, 14]), goes)
  let leans = press * goes * bySize(size, [2'f32, 9, 18, 26]) +
    17 * d.leans.eased(act == Rest and p.now.t > 0.5, e.dt, 0.5)
  if leans > 0.05:
    wholeButFeet p, d.limbs, turnAround(e.at + p.stand * e.size, vec3(ahead.z, 0, -ahead.x),
      leans * Degree)
  turn p.rig, Waist, bows, 0, 0
  if act != Rest: turn p.rig, Neck, -0.55 * bows - 0.5 * leans, 0, 0
  # looks round for the ball that comes back
  let waits = act == Await or (act == Catch and p.now.t < 0.2)
  let looks = d.looks.eased(waits, e.dt, 0.2)
  let round = if waits: clamp(wrapAngle(yawOf(d.source) - yawOf(ahead)) / Degree, -75, 75)
    else: 0'f32
  let glance = d.glance.eased(round, e.dt, (if waits: 0.16'f32 else: 0.4))
  if looks > 0.001:
    turn p.rig, Waist, 0, 0.6 * looks * glance, 0
    turn p.rig, Neck, 0, 0.4 * looks * glance, 0
  wings p, d, act
  # the disc over its head turns with every trick
  if e.act != d.was:
    d.was = e.act
    d.spins += (if e.act == R: 3'f32 elif e.act == Q or e.act == Space2: 1 else: 0)
  if e.hp < d.hp - 0.06 * e.maxHp: d.spins += 1
  d.hp = e.hp
  d.spins = if Stun in e.flags or act == Win: d.spins + e.dt * 1.4 else: ceil(d.spins - 1e-4)
  turn p.rig, Disc, 0, 360 * d.disc.eased(d.spins, e.dt, 0.9), 0
  strides p, d.push, 7
  let hauls = d.moons.eased(act == Haul, e.dt, (if act == Haul: 0.24'f32 else: 0.16))
  if hauls > 0.001 and e.hasMoon: haulMoon p, d, hauls
  let here = ball.there and (d.held < 0.01 or ball.r > d.grown.r - 0.12)
  if here:
    d.grown = ball
    d.away = ball.at - e.at
  else: d.grown.at = e.at + d.away
  proc off(ball: Star; way: Vec3): float32 =
    abs(wrapAngle(yawOf(way) - yawOf(ball.way)))
  let hold = if here and d.grown.r > 0.45 and not p.puppet.helpless and not p.puppet.airborne:
      (if e.posing != InPlay: 1'f32
       else: clamp(1.7 - max(d.grown.off(ahead), d.grown.off(e.face)) * 1.1, 0, 1))
    else: 0'f32
  follow d.hold, hold, (if hold < 0.5: 42'f32 else: 23), e.dt
  if d.grown.r > 0:
    holdsBall p, d, act, size, goes, pushed
    kicks p, d, act
    if rides > 0.001: paddles p, d, ahead, rides, hands
