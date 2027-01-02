## Digby: a drill for a hand, an engine, a lamp and a canary. Goes under.

import std/math
import kit/springs
import ../../core/kinds
import ../[actor, bones, maths, model, moves, performer, pose, rigging, tunnel]
import digby_figure

export DigbyShape, DigbyTemper

type
  DigbyParts* = object
    turned: float32            ## how far round the drill is
    born, diving, wasUnder: bool
    dived, leapt: float32      ## how high it was when it went under, or leapt
    bitGone: float32           ## how long the drill's bit has been away
    was: Move
    ahead: Vec3
    chest, yaw, pitch, head, under: Spring
    walks, heat, held, quick, revs, goes, lamp, busy, fear: Spring
    rest: float32
    slipped: Seconds

  Aiming = object
    ## Where the drill points: how far round, how high, how fast.
    on: bool
    level: bool                ## its height is as when nothing happens
    round, up, pace: float32

const
  Along = Vec3(x: -0.9135454576426009, y: -0.4067366430758002, z: 0)
    ## The way the drill points at rest: 66 degrees.
  Resting: float32 = -30
  Reach: float32 = 2.24
  DrillLong: float32 = 1.7
  FirstHabit: float32 = 2.6
  HabitEvery: float32 = 8.7
  Habits = [Lost, Lamp, Tug]
  # the leap down
  LeapOver: float32 = 158
  LeapTime: float32 = 0.27
  LeapUp: float32 = 9
  LeapPull: float32 = 41
  LeapAhead: float32 = 0.55
  LeapGone: float32 = 0.36

proc initDigby*(): DigbyParts =
  result = default(DigbyParts)
  result.born = true
  result.bitGone = 9
  result.yaw = startAt(Resting)
  result.pitch = startAt(-14)
  result.head = startAt(0)
  result.under = startAt(0)
  result.slipped = LongAgo

proc digbyRule*(p: var Performer; d: var DigbyParts): (bool, Move) =
  let e = p.actor
  p.digs = true
  surface p.tunnel, e, p.t, p.puppet, p.now
  if e.act == R:
    let now = p.now.time
    let gone = e.actT - 0.4
    if now - 1 > gone and not p.tunnel.soon(p.t, gone) and
        (gone > 0.45 or (e.at.y > -0.3 and e.flags * {Stun, Air} != {})):
      d.slipped = now - e.actT
    if abs(d.slipped - now + e.actT) < 0.1: return (true, None)
  if e.act == Attack and e.actT < e.actDur + 0.4:
    return (if p.choose(Rip, (p.now.n and 1) == 1): (true, Rip) else: (false, None))
  let rests = (e.act == None or e.actT > 4) and e.posing == InPlay and e.at.y < 0.05 and
    e.flags == {} and length(p.now.v) < 0.3
  d.rest = if rests: d.rest + e.dt else: 0'f32
  if not rests:
    result = if p.doing in Habits: (true, None) else: (false, None)
  else:
    let time = d.rest - FirstHabit
    let round = floor(time / HabitEvery)
    let habit = Habits[if round < 0: 0 else: (int(round) + e.seat) mod 3]
    let gone = time - round * HabitEvery
    result = (true, if time > 0 and gone < p.puppet.model.moves[habit].length: habit else: None)

func points(act: Move; time, hit: float32): Aiming =
  func to(round, up, pace: float32): Aiming = Aiming(on: true, round: round, up: up, pace: pace)
  func away(round, pace: float32): Aiming = Aiming(on: true, level: true, round: round, pace: pace)
  let since = time - hit
  result = case act
    of Attack: (if since < 0.3: to(2, -6, 34) else: to(-30, -12, 14))
    of Rip:
      (if time < hit * 0.45: to(-22, -26, 34) elif since < 0.26: to(8, 26, 46)
       else: to(-30, -12, 14))
    of Q:
      (if time < hit * 0.6: to(-14, 50, 32) elif since < 0.06: to(0, -56, 60)
       elif since < 0.3: to(-10, 34, 30) elif since < 0.72: to(-16, 6, 14) else: to(-30, -8, 14))
    of Space: to(0, 80, 40)
    of Space2:
      (if time < 0.42: to(-30, -8, 20) elif since < 0.1: to(0, 84, 30)
       elif since < 0.32: to(-50, 40, 22) else: away(Resting, 14))
    of R:
      (if time < hit * 0.8: to(-80, 18, 24) elif since < 0.05: to(4, -34, 44)
       elif since < 1.1: to(0, 80, 40) elif since < 1.34: to(-60, 34, 22) else: away(Resting, 14))
    of Hop:
      (if time < 0.2: to(-14, -74, 44) elif time < 0.42: to(-44, -14, 20) else: away(Resting, 16))
    of Fall:
      (if since < -0.3: to(0, 80, 40) elif since < 0.5: to(-6, -52, 26) else: away(Resting, 12))
    of Win: to(-24 - 62 * sin((time - 0.3) / 1.32 * Tau), 56, 16)
    of Lose: (if time < 0.8: to(-20, 4, 20) else: away(-24, 8))
    of Tug:
      (if time < 0.7: to(-6, 4, 26) elif time < 1.1: to(-24, 0, 16) elif time < 1.4: to(0, 8, 26)
       elif time < 1.9: to(-40, 6, 14) else: away(Resting, 12))
    of PoseStill: to(-74, 44, 6)
    else: Aiming(level: true, pace: 16)

func turns(p: Performer; act: Move; heat, walks: float32): (float32, float32) =
  ## How fast the drill turns, in rounds a second, and how soon it does.
  let time = p.now.t
  let since = time - p.now.hit
  let helpless = p.puppet.helpless or p.puppet.airborne
  if act == Lose: result = if time < 0.7: (3 + 3 * sin(26 * time), 0.05'f32) else: (0'f32, 0.5'f32)
  elif Stun in p.actor.flags:
    result = (max(0'f32, 4 * wave(p.t, 9) * wave(p.t, 3.7)), 0.05'f32)
  elif p.puppet.sinceHit < 0.3: result = (0.4'f32, 0.05'f32)
  elif act == Attack or act == Rip:
    result = if since < 0.24: (10'f32, 0.05'f32) else: (2.5'f32, 0.4'f32)
  elif act == Q:
    result = if since < 0: (12'f32, 0.08'f32) elif since < 0.5: (0'f32, 0.05'f32)
      elif since < 0.95: (7'f32, 0.08'f32) else: (1.5'f32, 0.5'f32)
  elif act == R:
    result = if since < 1.3: (6 + 5 * clamp(time / p.now.hit, 0, 1), 0.1'f32) else: (2'f32, 0.6'f32)
  elif act == Space or Under in p.actor.flags: result = (9'f32, 0.12'f32)
  elif act == Space2: result = if since < 0.3: (11'f32, 0.1'f32) else: (1'f32, 0.6'f32)
  elif act == Fall: result = if since < 0.4: (8'f32, 0.2'f32) else: (1'f32, 0.6'f32)
  elif act == Hop: result = if time < 0.2: (9'f32, 0.05'f32) else: (2'f32, 0.4'f32)
  elif act == Win: result = (7'f32, 0.4'f32)
  elif act == Tug: result = if time < 1.5: (6'f32, 0.1'f32) else: (0.7'f32, 0.5'f32)
  elif helpless: result = (6'f32, 0.3'f32)
  else:
    result = (0.45 + 1.1 * walks + 4 * heat +
      17 * max(0'f32, wave(p.t, 1.37) * wave(p.t, 0.61) - 0.86), 0.2'f32)

proc aimsDrill(p: var Performer; d: var DigbyParts; act: Move; hit: float32;
    idle: bool; walks: float32) =
  let e = p.actor
  let aims = if act != None: points(act, p.now.t, hit)
    elif Root in e.flags and not p.puppet.helpless:
      Aiming(on: true, round: -46 + 34 * wave(p.t, 8.4), up: -4 - 20 * wave(p.t, 8.4), pace: 12)
    else: Aiming(level: true, pace: 16)
  let held = d.held.eased(aims.on or idle, e.dt, (if idle: 0.34'f32 else: 0.13))
  let chest = p.puppet.chestYaw
  if d.born: d.chest = startAt(chest)
  follow d.chest, d.chest.x + wrapAngle(chest - d.chest.x), 20, e.dt
  let still = 1 - 0.6 * walks
  let high = (0.2 + still * 0.08 * wave(p.t, 1.9, 2) +
    walks * 0.09 * sin(p.puppet.feet.phase * 2 * Tau)) * e.size
  let pace = d.quick.eased(aims.pace, e.dt, 0.06)
  let round = if aims.on: aims.round
    else: Resting + still * (7 * wave(p.t, 1.3) + 4 * wave(p.t, 2.9, 1))
  let up = if aims.level:
      arcsin(clamp((e.at.y + high - p.rig.at(ForeR).y) / (Reach * e.size), -0.9, 0.9)) / Degree
    else: aims.up
  follow d.yaw, round, pace, e.dt
  follow d.pitch, up, pace, e.dt
  if held > 0.001:
    let turn = d.chest.x + d.yaw.x * Degree
    let pitch = d.pitch.x * Degree
    let goal = heading(turn) * cos(pitch) + vec3(0, sin(pitch), 0)
    for bone in [ForeR, HandR]:
      let now = p.rig.place(bone).axes * Along
      let against = (1 - dot(now, goal)) / 2
      let both = held * (1 - held)
      let straight = both * (1 - against * against)
      # the long way round goes in front, not through the body
      let front = vec3(-cos(d.chest.x), 0, sin(d.chest.x)) * (2 * both * against * against)
      let way = now * ((1 - held) * (1 - held) + straight) + goal * (held * held + straight) + front
      aim p.rig, bone, p.rig.at(bone) + way, Along

proc turnsDrill(p: var Performer; d: var DigbyParts; act: Move; hit, heat, walks: float32) =
  let e = p.actor
  let habit = act in Habits
  let (fast, soon) = p.turns(act, heat, walks)
  let revs = d.revs.eased(fast, e.dt, soon)
  let shakes = (0.5 + 2.4 * clamp(revs / 8, 0, 1)) * clamp(revs * 4, 0, 1)
  d.turned = wrap(d.turned + revs * Tau * e.dt, Tau)
  turn p.rig, Engine, shakes * wave(p.t, 57), 0, shakes * wave(p.t, 43, 1)
  # the bit is shot away, and a new one grows
  if act == Q:
    if d.was != Q or p.now.t < hit: d.bitGone = 9
    if p.now.t >= hit: d.bitGone = p.now.t - hit
  elif d.bitGone < 9: d.bitGone += e.dt * (if act != None and not habit: 4'f32 else: 1)
  d.was = act
  let grown = if d.bitGone < 9: smooth((d.bitGone - 0.52) / 0.3) else: 1'f32
  put p.rig, Drill, p.rig.place(Drill) * turnAbout(Along, d.turned)
  let way = p.rig.place(Drill).axes * Along
  # it goes no deeper than into whom it hits
  let tip = p.rig.at(Drill)
  let sticks = (act == Attack or act == Rip) and p.now.t > hit - 0.04 and e.hasTarget
  let goes = d.goes.eased((if sticks:
      clamp((length(flat(e.target - tip)) + 0.15) /
        (DrillLong * e.size * max(0.3'f32, length(flat(way)))), 0.45, 1)
    else: 1'f32), e.dt, 0.07)
  if grown < 1 or goes < 0.999:
    # shorter along itself, and thinner while a new bit grows
    let thick = 0.25 + 0.75 * grown
    let long = Along * (grown * goes - thick)
    put p.rig, Drill, p.rig.place(Drill) * Place(axes: Axes(x: vec3(thick, 0, 0) + long * Along.x,
      y: vec3(0, thick, 0) + long * Along.y, z: vec3(0, 0, thick)), at: Zero)
  if grown < 0.02: scale p.rig, Drill, 0

proc digbyParts*(p: var Performer; d: var DigbyParts) =
  let e = p.actor
  let act = p.moving
  let habit = act in Habits
  let busy = act != None and not habit
  let walks = d.walks.eased(length(p.now.v) > 0.9, e.dt, 0.3)
  let heat = d.heat.eased(e.values[0], e.dt, 0.12)
  let hit = if p.now.hit == 0 and act != None: p.puppet.model.moves[act].hit else: p.now.hit
  let idle = not busy and e.at.y < 0.05 and not p.puppet.helpless and Stun notin e.flags
  aimsDrill p, d, act, hit, idle, walks
  d.born = false
  turnsDrill p, d, act, hit, heat, walks
  let flickers = act == Lamp and p.now.t < 1.2
  let light = if act == Lose: 0'f32
    elif flickers: (if sin(p.now.t * 41) * sin(p.now.t * 23) > 0.1: 0.12'f32 else: 0.55)
    else: 1
  let shines = if e.posing != InPlay or not e.partner.there: 1'f32 else: e.partner.values[0]
  p.numbers[2] = vec4(heat, d.lamp.eased(shines * light, e.dt,
    (if act == Lamp: 0.03'f32 else: 0.12)), 0, 0)
  # the head follows the beam
  let beam = if e.partner.there: wrapAngle(yawOf(e.partner.face) - p.puppet.hipYaw) / Degree
    else: 0'f32
  let free = d.busy.eased((if busy: 0.35'f32 elif habit: 0 else: 1), e.dt, 0.3)
  follow d.head, 70 * tanh(beam / 70), 9, e.dt
  if e.partner.there and not p.puppet.helpless:
    turn p.rig, Neck, 0, d.head.x * 0.35 * free, 0
    turn p.rig, Head, 0, d.head.x * 0.45 * free, 0
  let afraid = d.fear.eased(busy or p.puppet.sinceHit < 1.5 or Stun in e.flags or e.at.y > 0.3,
    e.dt, 0.12)
  let peeps = if wave(p.t, 0.9) > 0: max(0'f32, wave(p.t, 7.3)) else: 0'f32
  move p.rig, Canary, vec3(0, 0.035 * peeps * (1 - afraid) - 0.03 * afraid +
    0.006 * afraid * wave(p.t, 61), 0)
  turn p.rig, Canary, 0, (1 - afraid) * 40 * wave(p.t, 0.7) + afraid * 9 * wave(p.t, 47), 0
  # the leap head first into the ground
  let leaps = p.since(Space)
  if leaps < e.dt * 1.5:
    d.leapt = max(0'f32, e.at.y)
    d.ahead = flat(e.at) + e.face * LeapAhead
    d.diving = true
    d.under = startAt(1)
  follow d.under, one(Under in e.flags), 16, e.dt
  let top = p.puppet.model.body.shape.top
  if d.diving and leaps >= 0 and leaps <= LeapGone + 0.12:
    let high = (1 - smooth((leaps - LeapGone) / 0.1)) * d.under.x
    let over = smooth(leaps / LeapTime) * d.under.x
    turnsOver p.rig, e, p.puppet.hipYaw, 0, LeapOver * over, 0, 0.42 * top * e.size,
      flat(d.ahead - e.at) * over +
      vec3(0, high * (d.leapt + (LeapUp * leaps - LeapPull * leaps * leaps) * e.size - e.at.y), 0)
  let digs = act == R and p.now.t > hit - 0.04 and p.now.t < hit + 1
  if not (Under in e.flags and d.diving) and e.at.y < -0.05 and not d.wasUnder and digs and
      not p.tunnel.busy(p.t):
    if p.t > e.dt * 1.5:
      let late = min(max(p.now.t - hit, e.dt) + (if e.wayShut: 0'f32 else: 0.0166667), 0.4)
      dive p.tunnel, Dive(at: p.t - late, late: late, from1: flat(e.at),
        to: (if e.wayShut: flat(e.at) else: -flat(e.at)), high: d.dived)
    else: dive p.tunnel, wayOut(e, p.t)
  d.wasUnder = e.at.y < -0.05
  d.dived = max(0'f32, e.at.y)
  tumble p.tunnel, e, p.t, p.puppet, top, false
  if act == Fall and p.now.t < hit + 0.02:
    whole p.rig, p.tip(0, 172 + 188 * smooth((p.now.t - hit + 0.4) / 0.38), 0.42 * top * e.size)
