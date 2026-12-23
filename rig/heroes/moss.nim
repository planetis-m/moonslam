## Moss: a tortoise with a tree on its back, four legs and no arms. The tree
## throws; the shell spins.

import std/math
import ../../core/kinds
import ../[actor, bones, face, figure, limbs, maths, model, moves, performer, pose, rigging, springs]
import moss_figure

export MossShape, MossTemper

type
  Spinning {.pure.} = enum
    Still, Spins, Flies, Falls

  Sway = object
    ## How the tree swings: ahead and aside in degrees, and how it grows.
    ahead, aside, grown: float32

  Tree = object
    ## Its own swing: a set course for each move, and springs that take up what
    ## is left when the move changes.
    left: array[3, Ease]
    shown, speed: Sway
    act, doing: Move           ## the course it is on, and the move
    start, last, thrown: Seconds
    hit: float32
    loaded: bool
    acorn, birdWay, ducks, birdUp, droops, bud, beds: Ease
    windX, windZ, tiltX, tiltZ: Ease

  MossParts* = object
    id: int
    tree: Tree
    limbs: Limbs
    pull, stretch, speed, brake, turns: Ease
    spun, hid: bool            ## `hid`: went in because it was thrown, not to spin
    spinAt, inAt, hurtAt, kindAt: Seconds
    phase, hp, rest: float32
    kind: Spinning
    angle, rate, goal: float32
    front, hind, headSoon, head, shellSoon, shell, walks, admires, hears, sleeps, digs: Ease
    wobbles: Ease
    seedShown*: bool           ## it holds a seed: the shape `heroes_moss.seed`
    seedAt*, seedTurn*: Vec3
    seedSize*: float32

const
  SpinTime: float32 = 0.5
  SpinWhole: float32 = 0.7
  SpinRounds: float32 = 3
  Branches = [0.26'f32, 0.24, 0.2, 0.16, 0.14]
  BranchMiddle: float32 = 1.68
  Courses = {Attack, Q, R, Space, Hop}

proc initMoss*(seed: int): MossParts =
  result = default(MossParts)
  result.id = seed
  result.limbs = initLimbs()
  result.hp = 1e9
  result.tree.last = LongAgo
  result.tree.thrown = LongAgo
  result.tree.start = LongAgo
  result.tree.acorn = startAt(1)
  result.spinAt = LongAgo
  result.inAt = LongAgo
  result.hurtAt = LongAgo
  result.kindAt = LongAgo

func rings(time, speed: float32): float32 =
  ## A quick and a slow swing after a blow.
  let slow = 0.24 * speed
  result = (speed - slow) / 45 * exp(-time / 0.075) * sin(45 * time) +
    slow / 18 * exp(-time / 0.36) * sin(18 * time)

func jolts(time, much: float32): float32 =
  let late = max(0'f32, time - 0.05)
  result = if time <= 0: 0'f32 else: much * smoother(time / 0.06) * exp(-late / 0.3) *
    cos(17 * late)

func course(act: Move; time, hit: float32): Sway =
  result = Sway(ahead: 0, aside: 0, grown: 0)
  if time <= 0: return
  const Quarter: float32 = 1.5707963
  let since = time - hit
  case act
  of Attack:
    let strikes = min(0.042'f32, hit * 0.25)
    let draws = hit - strikes
    result.ahead = if time < draws:
        -66 * smoother(time / (draws * 0.8)) -
          1.7 * sin(time * 200) * pulse((time / draws - 0.5) * 2)
      elif time < hit: -66 * cos(Quarter * (time - draws) / strikes)
      else: rings(since, 66 * Quarter / strikes)
  of Q:
    let strikes = min(0.05'f32, hit * 0.26)
    let draws = hit - strikes
    let back = if time < draws: smoother(time / (draws * 0.85))
      elif time < hit: cos(Quarter * (time - draws) / strikes)
      else: 0'f32
    let swings = if time < hit: 0'f32 else: rings(since, Quarter / strikes)
    result.ahead = 30 * swings - 40 * back
    result.aside = 56 * back - 44 * swings
  of R:
    let draws = smoother(time / (hit * 0.5))
    let grows = smoother((time - hit * 0.6) / (hit * 0.4))
    result.ahead = 46 * draws * (1 - grows) - 9 * pulse(since * 2)
    result.aside = 0.6 * rings(max(0'f32, since), 420) - 20 * draws * (1 - grows)
    result.grown = 0.42 * grows * (1 - smoother((since - 0.7) / 0.7)) - 0.12 * draws * (1 - grows)
  of Space:
    let draws = smoother(time / 0.12) * (1 - smoother((time - 0.34) / 0.3))
    result.ahead = -30 * draws
    result.aside = jolts(time - 0.5, 20) - 26 * draws
  of Hop: result.ahead = jolts(since, 16) -
    12 * smoother(time / 0.12) * (1 - smoother((time - 0.2) / 0.2))
  else: discard

func at(s: Sway; i: int): float32 {.inline.} =
  if i == 0: s.ahead elif i == 1: s.aside else: s.grown

proc follows(p: var Performer; d: var Tree) =
  ## Takes up the course of the move and works out how it swings now.
  let dt = p.actor.dt
  let act = p.doing
  let began = if act in Courses: p.t - p.now.t else: LongAgo
  if act != d.doing or (act in Courses and abs(float32(began - d.last)) > 0.05):
    if act in Courses or d.act notin Courses or p.since(d.start) > d.hit:
      let since = if act in Courses: p.now.t else: 0'f32
      d.act = act
      d.start = p.t - since
      d.hit = if p.now.hit != 0: p.now.hit else: 0.1'f32
      d.loaded = (act == Attack or act == Q) and since < d.hit
      let now = course(act, since, d.hit)
      let soon = course(act, since + 0.002, d.hit)
      for i in 0..<3:
        d.left[i] = startAt(d.shown.at(i) - now.at(i),
          d.speed.at(i) - (soon.at(i) - now.at(i)) * 500)
    d.doing = act
    d.last = began
  let now = course(d.act, p.since(d.start), d.hit)
  for i in 0..<3: d.left[i].follow 0, 17, dt
  let shown = Sway(ahead: now.ahead + d.left[0].x, aside: now.aside + d.left[1].x,
    grown: now.grown + d.left[2].x)
  if dt > 0:
    d.speed = Sway(ahead: (shown.ahead - d.shown.ahead) / dt,
      aside: (shown.aside - d.shown.aside) / dt, grown: (shown.grown - d.shown.grown) / dt)
  d.shown = shown

proc bird(p: var Performer; d: var Tree; hidden, walks, step: float32) =
  ## Ducks when the tree swings, and looks about.
  let dt = p.actor.dt
  let act = p.doing
  let since = p.since(d.start) - d.hit
  let throws = d.act == Attack or d.act == Q
  let ducks = d.ducks.eased((throws and since < 0.12) or hidden > 0.4 or act == Fall, dt, 0.13)
  let flaps = if throws: pulse(since - 0.16) else: 0'f32
  let time = p.t / 1.7
  let round = float32(floor(time))
  let looks = scatter(round) > 0.35
  let after = p.now.t - p.now.hit
  let flies = d.birdUp.eased((if act == R and after > 0 and after < 0.9: 1'f32
    elif act == Win: 0.4 else: 0), dt, 0.45)
  let way = if throws and since > 0 and since < 1.2: -130'f32
    elif looks: (scatter(round + 0.5) - 0.5) * 150
    else: d.birdWay.x
  d.birdWay.follow way, 13, dt
  let hops = if looks: 0.03 * pulse(float32(time - floor(time)) * 5) else: 0'f32
  p.rig.move Bird, vec3(0, 0.075 * flaps * abs(sin(since * 17)) + hops +
    flies * (0.34 + 0.08 * wave(p.t, 21)) - 0.11 * ducks, 0)
  p.rig.turn Bird, 14 * walks * sin(2 * step) - 16 * flaps * sin(since * 34), d.birdWay.x,
    12 * flies * wave(p.t, 26)
  p.rig.stretch Bird, vec3(1 + 0.12 * ducks, 1 - 0.22 * ducks, 1 + 0.12 * ducks)

proc lily(p: var Performer; d: var Tree; walks, step: float32) =
  ## It floats in its pond.
  let dt = p.actor.dt
  d.windX.follow p.now.v.x, 5, dt
  d.windZ.follow p.now.v.z, 5, dt
  let late = p.now.v - vec3(d.windX.x, 0, d.windZ.x)
  let ahead = heading(p.now.yaw)
  let side = vec3(ahead.z, 0, -ahead.x)
  d.tiltX.follow -clamp(0.02 * dot(late, side), -0.075, 0.075), 9, dt
  d.tiltZ.follow -clamp(0.02 * dot(late, ahead), -0.075, 0.075), 9, dt
  let (x, z) = (d.tiltX.x, d.tiltZ.x)
  p.rig.move Lily, vec3(x + 0.012 * wave(p.t, 0.8) + 0.02 * walks * sin(step),
    0.008 * wave(p.t, 1.7), z + 0.012 * wave(p.t, 0.63))
  p.rig.turn Lily, 60 * z, 22 * wave(p.t, 0.31), -60 * x

proc brows(p: var Performer) =
  ## Brows and moustache are bones; they show the last frame's face.
  let face = p.face.shown
  let (sad, angry) = (max(0'f32, -face[Brows]), max(0'f32, face[Brows]))
  let (smiles, pouts) = (max(0'f32, face[Corners]), min(0'f32, face[Corners]))
  let browTurn = (0.34 * face[Brows] - 0.1 * sad) / Degree
  let browUp = 0.055 * max(0'f32, -face[Lids]) - 0.03 * max(0'f32, face[Lids]) - 0.05 * angry -
    0.02 * face[Effort]
  let tashTurn = (0.13 * smiles + 0.1 * pouts + 0.1 * face[Mouth]) / Degree
  let curl = (0.34 * smiles + 0.14 * face[Mouth]) / Degree
  for i in 0..<2:
    let side = sideOf(i)
    let brow = if i == 0: BrowL else: BrowR
    let tash = if i == 0: TashL0 else: TashR0
    p.rig.move brow, vec3(0, browUp, 0)
    p.rig.turn brow, 0, 0, side * browTurn
    p.rig.move tash, vec3(0, 0.02 * face[Mouth] - 0.02 * smiles, 0)
    p.rig.turn tash, 0, 0, side * tashTurn
    p.rig.turn tash + 1, 0, 0, side * curl

proc sways(p: var Performer; d: var Tree; hidden, walks, step: float32) =
  p.follows d
  let dt = p.actor.dt
  let act = p.doing
  let since = p.since(d.start)
  let droops = d.droops.eased(act == Lose, dt, 1.2)
  let ahead = d.left[0].x + 1.1 * wave(p.t, 1.13) + 0.8 * wave(p.t, 2.3, 1) +
    walks * 3.5 * sin(2 * step + 0.6) + 34 * droops
  let aside = d.left[1].x + 1.3 * wave(p.t, 0.91, 2) + 0.7 * wave(p.t, 1.9) +
    walks * 8 * sin(step + 2.4) - 14 * droops
  for i in 0..<5:
    let t = course(d.act, since - (float32(i) - BranchMiddle) * 0.006, d.hit)
    p.rig.turn Tree0 + i, Branches[i] * (t.ahead + ahead), 0, Branches[i] * (t.aside + aside)
  p.rig.scale Tree0, 1 + d.shown.grown
  if d.loaded and since >= d.hit:
    d.loaded = false
    d.thrown = p.t
    d.acorn = startAt(0)
  let grows = (act != Q or since >= d.hit + 0.3) and (d.loaded or p.since(d.thrown) > 0.32)
  d.acorn.follow one(grows), (if d.loaded: 40'f32 elif act == Q: 60 else: 11), dt
  p.rig.scale Acorn, max(0'f32, d.acorn.x)
  p.bird d, hidden, walks, step
  p.lily d, walks, step
  p.brows
  let shows = p.actor.posing != InPlay
  let bud = clamp(d.bud.eased((if shows: 0.7'f32 else: p.actor.values[0]), dt, 0.22), 0, 1)
  p.numbers[2] = vec4(bud, 0, 0, 0)
  p.numbers[3] = vec4(d.beds.eased((if shows: 5'f32 else: p.actor.values[1]), dt, 0.5), 0, 0, 0)
  p.rig.scale Bud, 0.65 + 1.35 * bud + 0.05 * smoother((bud - 0.8) * 5) * wave(p.t, 19)

func neckFor(act: Move; time, hit: float32; bored: bool): tuple[pull, stretch, pace: float32] =
  ## How far the neck draws in and reaches out, and how fast.
  func to(pull, stretch, pace: float32): tuple[pull, stretch, pace: float32] =
    (pull: pull, stretch: stretch, pace: pace)
  result = case act
    of Attack:
      (if time < hit * 0.8: to(0.3, 0, 28) elif time < hit + 0.12: to(0, 0, 22)
       elif time < hit + 0.5: to(0, 0.24, 11) else: to(0, 0, 8))
    of Q:
      (if time < hit * 0.7: to(0.34, 0, 26) elif time < hit + 0.3: to(0, 0.2, 20)
        else: to(0, 0.06, 8))
    of R:
      (if time < hit * 0.55: to(0.95, 0, 17) elif time < hit + 0.95: to(0, 0.5, 24)
        else: to(0, 0, 6))
    of Lose: (if time < 0.45: to(0, 0.1, 6) else: to(1, 0, 4))
    of Win, PoseStill: to(0, 0.16, 6)
    else: to(0, (if bored: 0.05'f32 else: 0), 7)

func turnedBy(kind: Spinning; since, fall: float32): (float32, float32) =
  ## How far the shell has turned, and how fast it does.
  case kind
  of Spins:
    let t = clamp(since / SpinWhole, 0, 1)
    let left = 1 - t
    (SpinRounds * Tau * (1 - left * left * left * left * (1 + 4 * t)),
      SpinRounds * Tau * 20 * t * left * left * left / SpinWhole)
  of Flies: (5 * since, 5'f32)
  of Falls:
    let left = 1 - clamp(fall / 1.2, 0, 1)
    (-2 * Tau * left * left, 4 * Tau * left / 1.2)
  of Still: (0'f32, 0'f32)

func sinceKind(d: MossParts; now: Seconds): float32 =
  float32(now - (if d.kind == Spins: d.spinAt else: d.kindAt))

proc spins(p: Performer; d: var MossParts; spinning, falls: bool) =
  ## How far the shell is turned; whatever ends goes on to a whole round.
  let e = p.actor
  let fall = p.now.t
  if spinning and not d.spun:
    let since = p.since(Space)
    d.spinAt = p.t - (if since < SpinTime: since else: SpinTime * (1 - clamp(e.values[2], 0, 1)))
  d.spun = spinning
  let since = p.since(d.spinAt)
  let kind = if Air in e.flags: Flies
    elif falls: Falls
    elif spinning or (d.kind == Spins and since > 0.44 and since < SpinWhole): Spins
    else: Still
  if kind != d.kind:
    d.kind = kind
    d.kindAt = p.t
    d.angle = wrapAngle(d.angle)
    let (far, fast) = turnedBy(kind, d.sinceKind(p.t), fall)
    d.turns = startAt(d.angle - far, d.rate - fast)
    d.goal = Tau * nearest((d.turns.x + d.turns.v / 9) / Tau)
  let (far, fast) = turnedBy(kind, d.sinceKind(p.t), fall)
  d.turns.follow d.goal, 9, e.dt
  d.angle = far + d.turns.x
  d.rate = fast + d.turns.v

proc spinsShell(p: var Performer; d: var MossParts; much: float32) =
  let e = p.actor
  let fast = much * clamp(abs(d.rate) / 22, 0, 1)
  p.rig.put Hips, Place(axes: aboutAxis(Upright.y, p.puppet.hipYaw), at: e.at + vec3(0, 0.33, 0)),
    much
  let wobble = much * d.wobbles.eased((if Air in e.flags: 0.2'f32 else: 0.1), e.dt, 0.3) *
    (1 - 0.6 * fast)
  let axes = aboutAxis(vec3(wave(p.t, 13, 1.5707963), 0, wave(p.t, 13)), wobble) *
    aboutAxis(Upright.y, d.angle)
  p.rig.whole Place(axes: axes, at: e.at - axes * e.at)
  if fast > 0.01:
    # the bunting flies out
    let hips = p.rig.place(Hips).axes
    for i in 0..<7:
      let out1 = heading((27 + 306 * (float32(i) + 0.5) / 7) * Degree)
      let flag = FlagA0 + i
      p.rig.aim flag, p.rig.at(flag) + unit(hips * (out1 + vec3(0, 0.12, 0))) * 5,
        unit(out1 - vec3(0, 0.5, 0)), 0.9 * fast

proc paws(p: var Performer; d: var MossParts; time, share: float32) =
  ## Reaches ahead with a front foot and drags it back over the ground.
  let foot = p.rig.place(FootR)
  let ahead = heading(p.puppet.hipYaw)
  let to = ahead * (0.12 + 0.12 * sin(time)) + Upright.y * (0.08 + 0.08 * cos(time))
  p.step d.limbs, 1, foot.at + to * p.actor.size, unit(foot.axes.z), unit(foot.axes.y),
    ahead, share

proc mossParts*(p: var Performer; d: var MossParts) =
  let e = p.actor
  let dt = e.dt
  let act = p.doing
  let (time, hit) = (p.now.t, p.now.hit)
  let spinning = Hero1 in e.flags
  let falls = act == Fall and time < 1.62
  let flung = Air in e.flags
  if e.hp < d.hp - 0.012 * e.maxHp: d.hurtAt = p.t
  d.hp = e.hp
  p.spins d, spinning, falls
  # legs, tail and head go in, and come out one after the other
  if spinning or falls or flung:
    d.inAt = p.t
    d.hid = not spinning
  let out1 = p.since(d.inAt)
  let soon: float32 = if act == Hop: 0.22 else: 0.13
  func inside(x: var Ease; out1, after, soon, slow, dt: float32; twice: var Ease): float32 =
    let time = 0.55 * (if out1 <= after: soon else: slow)
    x.eased(twice.eased(out1 <= after, dt, time), dt, time)
  let front = d.front.eased(out1 <= 0, dt, (if out1 <= 0: soon else: 0.2'f32))
  let hindFor: float32 = if d.hid: 0.12 else: 0.05
  let hind = d.hind.eased(out1 <= hindFor, dt, (if out1 <= hindFor: soon else: 0.22'f32))
  let head = d.head.inside(out1, (if d.hid: 0.34'f32 else: 0.1), soon,
    (if d.hid: 0.5'f32 else: 0.3), dt, d.headSoon)
  let shell = d.shell.inside(out1, 0.02, soon, 0.26, dt, d.shellSoon)
  let moves = length(p.now.v) > 1 and e.at.y < 0.2
  let walks = d.walks.eased(moves, dt, 0.5)
  p.strides d.phase, 7
  let step = Tau * d.phase
  p.sways d.tree, head, walks, step
  d.seedShown = act == Q and time < hit
  if d.seedShown:
    let grown = clamp(time / hit, 0, 1)
    d.seedAt = p.rig.at(Acorn, 0, 0.12, 0)
    d.seedTurn = vec3(0.3, float32(d.id) * 2.4, 1.2 * grown)
    d.seedSize = max(0.001'f32, (1 + (grown - 1) * (grown - 1) * (2.7 * grown - 1)) * 1.05 * e.size)
  # what it does when nothing happens
  d.rest = if moves or act != None or p.since(d.hurtAt) < 1 or p.since(p.called) < 3 or
      e.flags * {Stun, Root} != {}: 0'f32
    else: d.rest + dt
  let now = wrap(d.rest + 5 * float32(abs(d.id) mod 5), 31)
  let bored = d.rest >= 2.5
  let naps = bored and now > 21 and now < 26.5
  let scrapes = bored and now > 11 and now < 13.1
  let admires = d.admires.eased(bored and now > 6 and now < 9.4, dt, 1)
  let hears = d.hears.eased((bored and now > 14 and now < 16.6) or p.since(p.called) < 1.7, dt,
    0.55)
  let sleeps = d.sleeps.eased(naps, dt, (if naps: 3.2'f32 else: 0.22))
  let digs = d.digs.eased(scrapes, dt, (if scrapes: 0.4'f32 else: 0.13))
  p.paws d, (now - 11) * 9, digs
  if e.posing == Portrait: p.feels Surprised, 0.4, 9
  if bored and now > 6.8 and now < 6.8 + dt: p.feels Proud, 1, 2.2
  if bored and now > 22.4 and now < 22.4 + dt: p.feels Asleep, 1, 4
  if bored and now > 26.5 and now < 26.5 + dt: p.feels Surprised, 0.9, 0.7
  # neck and head
  let speed = dot(p.now.v, heading(p.puppet.hipYaw))
  d.speed.follow speed, 5, dt
  d.brake.follow clamp(0.075 * (speed - d.speed.x), -0.2, 0.26), 11, dt
  var neck = neckFor(act, time, hit, d.rest > 1)
  if p.since(d.hurtAt) < 0.16: neck = (pull: max(neck.pull, 0.5), stretch: 0'f32, pace: 24'f32)
  d.pull.follow neck.pull, neck.pace, dt
  d.stretch.follow neck.stretch + 0.3 * admires + 0.12 * hears - 0.05 * sleeps, neck.pace, dt
  let (pull, stretch) = (d.pull.x, d.stretch.x)
  let peek = pulse((out1 - (if d.hid: 0.4'f32 else: 0.14)) * 2)
  p.rig.move Waist, vec3(walks * 0.1 * sin(step + 0.9),
    walks * 0.03 * sin(2 * step + 0.7) - 0.3 * pull,
    walks * (0.13 + 0.1 * sin(2 * step - 0.6)) + 0.16 * peek - d.brake.x - 0.46 * pull)
  p.rig.scale Waist, 1 - 0.14 * max(0'f32, pull)
  p.rig.move Neck, vec3(0, 0.5 * stretch, 0.1 * stretch)
  p.rig.move Head, vec3(0, 0.5 * stretch, 0)
  p.rig.turn Waist, 14 * sleeps, 40 * admires, 0
  p.rig.turn Chest, 10 * sleeps, 34 * admires, 0
  p.rig.turn Neck, 8 * sleeps - 6 * hears, 26 * admires, -9 * hears
  p.rig.turn Head, 10 * sleeps + 6 * admires + 9 * digs, 30 * admires - 26 * hears, -16 * hears
  p.rig.scale Horn, 1 + 0.4 * hears
  if head > 1e-4:
    p.rig.scale Waist, mix(1, 0.32, head)
    p.rig.move Waist, vec3(0, 0.05, -0.62) * head
    p.rig.scale Tail0, mix(1, 0.4, head)
    p.rig.move Tail0, vec3(0, 0.1, 0.55) * head
  for i in 0..<4:
    let much = if i < 2: front else: hind
    if much > 1e-4:
      p.rig.scale LegBones[i], mix(1, 0.04, much)
      p.rig.move LegBones[i], vec3(0, 0.08 * much, 0)
  if shell > 1e-4 or abs(sin(d.angle / 2)) > 1e-4: p.spinsShell d, shell
