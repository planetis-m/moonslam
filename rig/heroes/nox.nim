## Nox: a cat of the night with a cloak in eight trails that lie down on the
## ground, and who sinks into it.

import std/math
import ../../core/kinds
import ../[actor, face, figure, maths, moves, performer, pose, rigging, springs]
import nox_figure

export NoxShape, NoxTemper

type
  Trail = object
    first: Bone
    out1: Vec3                 # which way it hangs
    leg: int                   # the leg it goes with
    last: Vec3                 # its end, from its last bone
    long: float32

  Glance {.pure.} = enum
    Ahead, AtFoe, AtMoon, AtYou

  Look1 = object
    ## One of the looks about while nothing happens.
    time: float32
    at: Glance
    tilt: float32              # degrees

  NoxParts* = object
    ahead, walked, idle, glance: float32
    trails: array[8, Trail]
    runs, held, turns, tilts, slowX, quickX, slowZ, quickZ, sunk, wake, swell, pupil, fire: Ease

const
  TrailFirst = [TrailA0, TrailB0, TrailC0, TrailD0, TrailE0, TrailF0, TrailG0, TrailH0]
  TrailTurns = [24'f32, 68, 112, 156, 200, 246, 290, 335]
  TrailLengths = [1.04'f32, 1.16, 1.32, 1.56, 1.8, 1.42, 1.2, 1.03]
  Lifts = [0.9'f32, 0.35, -0.3]
  Clears = [0.18'f32, 0.15, 0.07]
  DozeAfter: float32 = 16
  Looks = [Look1(time: 2.2, at: Ahead, tilt: 0), Look1(time: 1.5, at: AtFoe, tilt: 4),
    Look1(time: 1.7, at: AtFoe, tilt: 27), Look1(time: 1.8, at: Ahead, tilt: -8),
    Look1(time: 2.1, at: AtMoon, tilt: -6), Look1(time: 2.4, at: AtYou, tilt: 20),
    Look1(time: 1.4, at: AtYou, tilt: -14)]
  AllLooks: float32 = 13.1

proc initNox*(seed: int): NoxParts =
  proc rim(turn, far, high: float32): Vec3 {.nimcall.} =
    heading(turn * Degree) * far + vec3(0, high, -0.05)
  result = default(NoxParts)
  result.ahead = float32(seed) * 1.7
  for i in 0..<8:
    let turn = TrailTurns[i]
    let last = (rim(turn + 16, TrailLengths[i], 0.12) - rim(turn, 0.62, 0.38)) * (1'f32 / 3)
    result.trails[i] = Trail(first: TrailFirst[i], out1: heading(turn * Degree),
      leg: (if turn < 180: 0 else: 4), last: last, long: length(last.x, last.z))

proc noxRule*(p: var Performer; d: NoxParts): (bool, Move) =
  let e = p.actor
  result = if e.act == Attack and p.choose(Ambush, e.values[1] > 0.5): (true, Ambush)
    elif e.act == None and e.posing == InPlay and d.idle > DozeAfter: (true, Doze)
    else: (false, None)

proc bends(r: var Rig; bone: Bone; axis: Vec3; angle: float32) =
  if abs(angle) >= 1e-4: put r, bone, r.place(bone) * turnAbout(axis, angle)

proc looksAbout(p: Performer; d: var NoxParts): (float32, float32) =
  ## The head's turn and tilt while nothing happens.
  let e = p.actor
  result = (0'f32, 0'f32)
  if d.idle > 1.2 and d.idle < 15.5 and e.posing == InPlay:
    var time = wrap(d.idle - 1.2 + d.ahead, AllLooks)
    var n = 0
    while n < len(Looks) - 1 and time > Looks[n].time:
      time -= Looks[n].time
      inc n
    let there = case Looks[n].at
      of Ahead: false
      of AtFoe: e.hasNear
      of AtMoon: e.hasMoon
      of AtYou: true
    let at = case Looks[n].at
      of Ahead, AtFoe: e.near
      of AtMoon: e.moon
      of AtYou: e.camera
    var turn = if there:
        clamp(wrapAngle(yawOf(at - e.at) - p.puppet.hipYaw) / Degree, -150, 150)
      else: 0'f32
    # not round by the back when it looks from one side to the other
    if turn * d.glance < 0 and abs(turn) > 125: turn = signOf(d.glance) * 150
    d.glance = turn
    result = (turn, Looks[n].tilt)
  else:
    d.glance = 0

proc cloak(p: var Performer; d: var NoxParts; runs: float32) =
  let e = p.actor
  let hips = p.rig.place(Hips).axes
  let v = p.now.v * (1'f32 / 6.3)
  # how far it is behind the body, and swings back
  let late = vec3(d.slowX.eased(v.x, e.dt, 0.75) - d.quickX.eased(v.x, e.dt, 0.1), 0,
    d.slowZ.eased(v.z, e.dt, 0.75) - d.quickZ.eased(v.z, e.dt, 0.1))
  let (lateX, lateZ) = (clamp(dot(late, hips.x), -1.2, 1.2), clamp(dot(late, hips.z), -1.2, 1.2))
  let strides = d.walked * 1.75
  let sunk = 0.78 * d.sunk.eased((if e.at.y < 0.3: e.values[0] else: 0'f32), e.dt, 0.12)
  let lies = if p.puppet.helpless: 0'f32
    else: 1 - clamp((e.at.y - 0.1) * 3, 0, 1)
  if sunk > 0.002: move p.rig, Hips, vec3(0, -sunk, 0)
  for i in 0..<8:
    let t = d.trails[i]
    let out1 = p.puppet.trails[t.leg] + 0.25 * sunk
    let up = p.puppet.trails[t.leg + 1]
    let ahead = p.puppet.trails[t.leg + 2]
    let curl = p.puppet.trails[t.leg + 3]
    let side: float32 = if t.leg == 0: 1 else: -1
    let along = t.out1.x * lateX + t.out1.z * lateZ
    let across = t.out1.z * lateX - t.out1.x * lateZ
    let back = 0.5 - 0.5 * t.out1.z
    let calm = (1 - runs) * (1 - min(1'f32, abs(out1) + abs(up)))
    let low = lies * max(0'f32, 0.38 - p.rig.at(t.first).y + e.at.y)
    let gives = 0.18 * (1 - exp(-low / 0.18))
    if low > gives: put p.rig, t.first, place(vec3(0, low - gives, 0)) * p.rig.place(t.first)
    scale p.rig, t.first,
      max(0.3'f32, 1 + 0.7 * out1 + 0.38 * max(0'f32, along) - 0.1 * max(0'f32, -along))
    let lift = vec3(-t.out1.z, 0, t.out1.x)
    for link in 0..<3:
      let n = float32(link)
      let behind = n * 0.85
      let first = link == 0
      let bone = t.first + link
      let waves = calm * (wave(p.t, 0.9, float32(i) * 0.8 - behind + d.ahead) +
        0.6 * wave(p.t, 1.43, -float32(i) * 1.1 - behind * 1.3))
      bends p.rig, bone, Upright.y, 0.045 * (1 + 1.1 * n) * waves +
        0.1 * (1 + 0.8 * n) * sin(strides - behind - back * 1.2) * back * runs +
        (if first: 0.42'f32 else: 0.1) * across - (if first: 1'f32 else: 0.15) * side * ahead
      bends p.rig, bone, lift, Lifts[link] * up +
        (if first: 0.1 * max(0'f32, along) else: curl + 0.03 * waves)
      # and off the ground
      let tip = if link < 2: p.rig.at(bone + 1) else: p.rig.at(bone, t.last)
      let under = e.at.y + Clears[link] - tip.y
      if lies > 0 and under > -0.25:
        bends p.rig, bone, lift, min(1.2'f32,
          lies * 0.5 * (under + length(under, 0.04)) / (t.long * (1 + 0.7 * out1)))

proc ears(p: var Performer; d: var NoxParts; runs: float32) =
  let face = p.face.shown
  let wake = d.wake.eased(p.actor.values[3] > 0.4 or Hero1 in p.actor.flags, p.actor.dt, 0.14)
  let back = 38 * max(0'f32, face[Brows]) + 26 * runs + 14 * max(0'f32, face[Lids]) - 24 * wake
  let out1 = 46 * max(0'f32, -face[Brows]) + 34 * face[Daze] - 14 * wake
  let time = p.t / 2.9 + d.ahead
  let round = floor(time)
  let chance = scatter(float32(round))
  let twitch = if chance > 0.45: 34 * pulse(float32(time - round) * 2.9 / 0.34) else: 0'f32
  let left = nearFraction(chance * 7) < 0
  for i in 0..<2:
    let first = if i == 0: EarL0 else: EarR0
    let bend = back + (if left == (i == 0): twitch else: 0'f32)
    turn p.rig, first, -bend * 0.7, 0, -sideOf(i) * out1 * 0.7
    turn p.rig, first + 1, -bend * 0.5, 0, -sideOf(i) * out1 * 0.6

proc noxParts*(p: var Performer; d: var NoxParts) =
  let e = p.actor
  let fast = length(p.now.v)
  let runs = d.runs.eased((if e.at.y < 0.3: min(1'f32, fast / 5) else: 0'f32), e.dt, 0.35)
  d.idle = if fast > 0.3 or e.act != None or e.at.y > 0.1 or
      e.flags - {Invisible} != {} or (p.doing != None and p.doing != Doze): 0'f32
    else: d.idle + e.dt
  d.walked += fast * e.dt
  for arm in [UpperL, UpperR]: scale p.rig, arm, 1 + 0.55 * (p.rig.joints[arm + 2].size.x - 1)
  let (turn, tilt) = p.looksAbout(d)
  let time: float32 = if d.idle > 0: 0.42 else: 0.16
  # the head stays while the body spins
  let held = d.held.eased(p.doing == Q, e.dt, 0.1)
  if held > 0.001:
    let head = p.rig.place(Head)
    let spun = wrapAngle(yawOf(head.axes.z) - p.puppet.chestYaw)
    put p.rig, Head, Place(axes: aboutAxis(Upright.y, -held * spun) * head.axes, at: head.at)
  turn p.rig, Head, 0, d.turns.eased(turn, e.dt, time), d.tilts.eased(tilt, e.dt, time)
  cloak p, d, runs
  ears p, d, runs
  # it swells when it strikes from the dark
  let hit = p.puppet.sinceHit
  let swell = (if e.posing != InPlay: 0.1'f32 else: 0.3) *
    d.swell.eased(p.doing == R and hit > -0.04 and hit < 0.6, e.dt, 0.3)
  if swell > 0.001:
    stretchAll p.rig, vec3(1 + swell, 1 + swell, 1 + swell), -e.at * swell
  let pupil: float32 = if p.doing == Space or Hero1 in e.flags: 1
    elif hit > -0.08 and hit < 0.25: -1
    elif Invisible in e.flags: -0.65
    else: 0
  let fire = max(max(0.85 * one(e.values[1] > 0.5), one(e.values[2] > 0)), e.values[3])
  p.numbers[2] = vec4(d.pupil.eased(pupil, e.dt, 0.14), d.fire.eased(fire, e.dt, 0.12), 0, 0)
