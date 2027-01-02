## Mira: seven mirror blades on her back that open, fan and throw, and a
## mirror image that does everything on the other side of the moon.

import std/math
import kit/springs
import ../../core/kinds
import ../[actor, bones, maths, model, moves, performer, pose, rigging]
import mira_figure

export MiraShape, MiraTemper

type
  MiraParts* = object
    fast, calm: float32
    halt, page, hitAt: Seconds
    runs, seen: bool
    at*: Vec3                  ## where she was drawn last
    shows, over, spin, step, held, hp, hard: float32
    running, dizzy, root, overs, open, up, holds, there, hers: Spring
    opens, lifts: array[7, Spring]

  Blades = object
    ## How they stand during a move: open, up, and each one's lift.
    set1: bool
    open, up, lift: float32

const
  CallTime: float32 = 1.5
  PageTime: float32 = 0.3
  Shown: float32 = 50
  BladeStep: float32 = 28
  Around: float32 = 1.836734694      # all the way round, in steps of the fan
  Dice = [0.1'f32, 0.9, 0.4, 0.75, 0.2, 1, 0.5]
  Abilities = {Attack, Q, Space, R, Q2, Space2, R2}

proc initMira*(): MiraParts =
  result = default(MiraParts)
  result.halt = LongAgo
  result.page = LongAgo
  result.hitAt = LongAgo

func plain(act: Move): Move =
  ## The move of one who runs, for that of one who stands.
  case act
  of StillAttack: Attack
  of StillQ: Q
  of StillSpace: Space
  of StillR: R
  of StillSpace2: Space2
  of StillCall: Call
  of StillPage: Page
  else: act

func still(act: Move): Move =
  case act
  of Attack: StillAttack
  of Q: StillQ
  of Space: StillSpace
  of R: StillR
  of Space2: StillSpace2
  else: None

proc miraRule*(p: var Performer; d: var MiraParts): (bool, Move) =
  let e = p.actor
  let act = if e.act in Abilities: e.act else: None
  let since = if Hero1 in e.flags: (1 - e.values[0]) * CallTime else: 9'f32
  let calls = since < 9
  d.runs = length(p.now.v) > (if d.runs: 0.9'f32 else: 1.6)
  if since < PageTime and p.since(d.page) > 1.6: d.page = p.t
  if p.since(d.page) < 1.15 and e.actT > p.since(d.page):
    return (true, if d.runs: Page else: StillPage)
  if act == Space and p.choose(Glide, Hero2 notin e.flags):
    return (true, if e.actT < 0.85: Glide else: None)
  if act != None and p.puppet.model.has(act) and e.actT < p.puppet.model.moves[act].length:
    let ran = p.choose(StillAttack, d.runs)
    return if act == R and e.actT > 0.62 and calls: (true, if d.runs: Call else: StillCall)
      elif ran: (false, None)
      elif act != Attack or not d.runs: (true, still(act))
      elif e.actT < 0.24: (false, None)
      else: (true, None)
  result = if calls: (true, if d.runs: Call else: StillCall)
    elif p.since(d.halt) < 1.25: (true, Halt)
    elif d.calm > 1.6: (true, Stay)
    elif act != None: (true, None)
    else: (false, None)

func bladesFor(act: Move; since, time: float32): Blades =
  func to(open, up, lift: float32): Blades = Blades(set1: true, open: open, up: up, lift: lift)
  const Asis = Blades(set1: false, open: 0, up: 0, lift: 0)
  result = case act
    of Attack: (if since < -0.02: to(0.36, 16, 0) elif since < 0.3: to(1.12, -4, 8) else: Asis)
    of Q: (if since < -0.02: to(0.62, 0, 0) elif since < 0.42: to(1.12, 8, 16) else: Asis)
    of Space: (if time < 0.3: to(0.03, 64, 0) elif time < 0.85: to(1.16, 0, 8) else: Asis)
    of Space2: (if time < 0.27: to(0.03, 64, 0) elif time < 0.7: to(1.16, 0, 8) else: Asis)
    of Glide: (if time < 0.3: to(0.06, -4, 0) elif time < 0.7: to(1.05, 0, 6) else: Asis)
    of Halt: (if time < 0.12: to(0.7, -8, -8) elif time < 1: to(1.16, 8, 12) else: Asis)
    of Hop:
      (if time < 0.13: to(1.05, 0, -26) elif time < 0.42: to(0.9, 6, 20)
       elif time < 0.6: to(1.05, 0, -12) else: Asis)
    of Fall:
      (if since < -0.07: to(0.02, 84, 0)
        elif since < 1: to(1.24, -6, if since < 0.3: -12'f32 else: 10)
       else: Asis)
    of Land: (if time < 0.4: to(1.16, 0, -10) else: Asis)
    of Tumble: to(0.5, 0, 14)
    of Flat: to(1.12, 0, -4)
    of Win:
      (if time < 1.1: to(0.5, 0, 0) else: to(1 + 0.16 * sin((time - 1.1) * Tau / 1.16), 10, 14))
    of Lose: (if time < 1.2: to(0.8, 20, 0) else: to(0.04, 0, -16))
    else: Asis

proc risesOver(p: var Performer; d: var MiraParts; much: float32) =
  ## The fan rises over her head and turns there.
  let e = p.actor
  let left = if Hero1 in e.flags: e.values[0] else: 1'f32
  d.spin += e.dt * (1.4 + 11 * left * left)
  let fan = p.rig.place(Fan)
  let ahead = unit(flat(p.rig.place(Chest).axes.z))
  var at = p.rig.at(Head, 0, 1.12 + 0.12 * wave(p.t, 2.3), 0)
  at += (e.at + vec3(0, 2.95, 0) - at) * 0.6
  at = fan.at + (at - fan.at) * much - ahead * (1.1 * sin(Pi * much))
  let out1 = if length(flat(e.at)) > 0.5: unit(flat(e.at)) else: e.face
  var turn = aboutAxis(out1, Pi * smooth((p.since(d.page) - PageTime + 0.08) / 0.42)) *
    aboutAxis(Upright.y, d.spin)
  if e.posing != InPlay:
    turn = aboutAxis(vec3(ahead.z, 0, -ahead.x), 0.85) * turn
    at.y -= 0.2 * much
  put p.rig, Fan, Place(axes: toward(fan, Place(axes: turn, at: at), much).axes, at: at)

proc fans(p: var Performer; d: var MiraParts) =
  ## The seven blades.
  let e = p.actor
  let act = if p.puppet.helpless: (if p.puppet.airborne: Tumble else: Flat) else: plain(p.doing)
  let blades = bladesFor(act, p.puppet.sinceHit, p.now.t)
  let runs = d.running.eased((if e.at.y < 0.3: min(1'f32, length(p.now.v) / 5) else: 0'f32), e.dt,
    0.3)
  let calm = 1 - runs
  let dizzy = d.dizzy.eased(Stun in e.flags and not p.puppet.helpless, e.dt, 0.25)
  let rooted = d.root.eased(Root in e.flags and act == None, e.dt, 0.2)
  let over = d.overs.eased(Hero1 in e.flags or p.since(d.page) < 0.75, e.dt, 0.45)
  d.over = over
  # turned so that the camera sees them
  let toEye = e.camera - p.rig.at(Fan)
  let far = length(toEye)
  d.shows = if e.posing != InPlay or far < 2: Shown
    else: 0.63 * arcsin(clamp(dot(toEye, p.rig.place(Chest).axes.z) / far, -1, 1)) / Degree
  let open = d.open.eased((if blades.set1: blades.open
    else: 0.9 - 0.46 * runs + 0.05 * wave(p.t, 1.1) * calm), e.dt, 0.16)
  turn p.rig, Fan, d.shows + d.up.eased(blades.up, e.dt, 0.22), 0, 0
  if over > 0.001: risesOver p, d, over
  let fan = p.rig.place(Fan)
  # it beats a little late to the stride
  strides p, d.step, 9
  let strides = runs * (if blades.set1: 0.3'f32 else: 1)
  # and rattles when she is hurt
  let lost = (d.hp - e.hp) / e.maxHp
  if lost > d.hard * exp(-5.5 * p.since(d.hitAt)):
    d.hitAt = p.t
    d.hard = min(1'f32, 0.02 + 7 * lost)
  d.hp = e.hp
  let hurt = p.since(d.hitAt)
  let rattles = if hurt < 0.9: d.hard * min(1'f32, hurt / 0.03) * exp(-5.5 * hurt) else: 0'f32
  let tugs = max(0'f32, wave(p.now.time - 0.18, 9.6664))
  # a wave runs through them now and then
  let ripple = fraction(float32(p.t * 0.21) + 0.3 * wave(p.t, 0.13)) * 9
  for i in 0..<7:
    let n = float32(i)
    let off = n - 3
    let out1 = abs(off)
    let late = ripple - n
    var opens = d.opens[i].eased(open, e.dt, 0.03 + 0.035 * out1)
    var lifts = d.lifts[i].eased(blades.lift, e.dt, 0.1 + 0.04 * out1)
    if late > 0 and late < 2: lifts += 13 * calm * pulse(late / 2)
    opens = mix(opens, 0.5 + 0.55 * Dice[i], dizzy)
    lifts = mix(lifts, -26 + 34 * wave(p.t, 2.2, n * 2.1), dizzy)
    opens = mix(opens, 0.5 + 0.7 * tugs * tugs, rooted)
    lifts = mix(lifts, -14 + 44 * tugs * tugs, rooted)
    let beat = strides * sin(Tau * (2 * d.step - 0.06 * out1) - 0.7)
    opens += 0.13 * beat
    lifts += 7 * beat + 30 * rattles * sin(hurt * 37 + n * 2.4)
    opens = mix(opens, Around, over)
    lifts *= 1 - over
    let step = off * BladeStep * Degree
    let shut = 1 - opens
    let way = step * opens + 0.18 * rattles * sin(hurt * 43 + n * 1.9)
    let turn = aboutAxis(vec3(cos(way), 0, sin(way)), lifts * Degree) *
      aboutAxis(Upright.y, step * shut)
    let above = (1.5 - out1) * 0.03 + (if i > 3: 0.015'f32 else: 0)
    put p.rig, Fan0 + i, fan * Place(axes: turn, at: vec3(0, above * max(0'f32, shut), 0))

proc holdsOne(p: var Performer; d: var MiraParts) =
  ## She takes one blade in her hand, to throw it or to look into it.
  let e = p.actor
  let since = p.puppet.sinceHit
  let throws = plain(p.doing) == Q
  let stays = if p.doing != Stay: 0'f32
    elif p.now.t < 2.6: p.now.t
    else: wrap(p.now.t - 2.6, 12) + 2.6
  let holds = (throws and since < 0) or (stays > 1.7 and stays < 5) or stays > 13.8
  d.held = d.holds.eased(holds, e.dt, (if throws: 0.07'f32 else: 0.6))
  let there = d.there.eased(not (throws and since > -0.03 and since < 0.5), e.dt,
    (if throws and since < 0.3: 0.05'f32 else: 0.5))
  if d.held > 0.001:
    let way = if throws: unit(e.face + vec3(0, 0.1, 0)) else: unit(e.face * 0.12 + vec3(0, 1, 0))
    let blade = -2 * BladeStep * Degree
    var turn = axesOf(rotationBetween(vec3(sin(blade), 0, -cos(blade)), way))
    if not throws: turn = aboutAxis(way, wrap(float32(p.t * 0.5), Tau)) * turn
    put p.rig, Fan1, Place(axes: turn, at: p.rig.at(MittR, 0, -0.02, 0.03) - way * 0.3), d.held
  if there < 0.999: scale p.rig, Fan1, max(0.001'f32, there)

proc miraParts*(p: var Performer; d: var MiraParts) =
  let e = p.actor
  let speed = length(p.now.v)
  d.at = e.at
  d.seen = true
  d.fast = max(speed, d.fast - 24 * e.dt)
  if speed > 1.8 or e.at.y > 0.1: d.halt = LongAgo
  elif d.fast > 3.4 and d.halt == LongAgo: d.halt = p.t
  d.calm = if speed > 0.3 or (e.act != None and e.actT < e.actDur + 0.1) or e.at.y > 0.1 or
      e.flags - {Invisible, InLight, Revealed} != {} or (p.doing != None and p.doing != Stay): 0'f32
    else: d.calm + e.dt
  fans p, d
  holdsOne p, d
  p.numbers[2] = vec4(0, 0, 0, 0)

# -----------------------------------------------------------------------------
# The mirror image

proc reflect*(p: var Performer; d: var MiraParts; owner: Performer; mirrored: MiraParts;
    there: bool) =
  ## After its own pose, the image takes over the owner's, turned half round
  ## the centre of the pitch. `there` says the owner is to be seen.
  let hers = d.hers.eased(there, p.actor.dt, 0.15)
  p.numbers[2] = vec4(1, 0, 0, 0)
  if hers >= 0.001:
    let round = turnAbout(Upright.y, Pi)
    for i in 0..<p.rig.skeleton.order.len:
      let bone = p.rig.skeleton.order[i]
      let theirs = round * owner.rig.joints[bone].place
      let size = owner.rig.joints[bone].size
      template mine: untyped = p.rig.joints[bone]
      if hers > 0.999: mine = Joint(at: theirs.at, axes: theirs.axes, size: size)
      else:
        let now = toward(mine.place, theirs, hers)
        mine = Joint(at: now.at, axes: now.axes, size: mine.size + (size - mine.size) * hers)
    let blade = p.rig.place(Fan1)
    turn p.rig, Fan, (d.shows - mirrored.shows) * (1 - mirrored.over) * hers, 0, 0
    if mirrored.held > 0.001: put p.rig, Fan1, blade, mirrored.held

proc tradesPlaces*(d, twin: MiraParts; at: Vec3): bool =
  ## Whether she has jumped to where her image was.
  d.seen and twin.seen and length(flat(at - d.at)) > 5 and length(flat(at - twin.at)) < 2.5

proc swapPlaces*(d, twin: var MiraParts) = swap d.at, twin.at
