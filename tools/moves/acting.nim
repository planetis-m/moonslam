## Plays a move: when each channel sets off for its next goal and when it
## should be there.
##
## Channels that lag more in life set off later, so that a blow runs from the
## hips to the hand.

import std/math
import ../../rig/[figure, maths, moves]
import bank, channels, moveset, routines, script, state, stride

const
  LimbPace: float32 = 22       # metres a second an arm or the shoulders can go
  BiteStop: float32 = 0.12
  Shoulders = 4
  # how far a channel swings past, for its way
  Overshoot: array[Feel, float32] = [0.13'f32, 0.02, 0.1, 0.07, 0.02, 0.2, 0.1]

func limitOf(channel: int): int =
  ## The arm whose reach limits how fast a channel can go, `Shoulders` when it
  ## is the trunk's, or -1.
  result = if channel == ChestTurn: Shoulders else: -1
  for a in 0..<4:
    if channel >= ArmAt[a] and channel < ArmAt[a] + 4: result = a

# -----------------------------------------------------------------------------
# When. Beats count on through repeats.

func row(m: Routine; beat: int): int {.inline.} =
  if beat < len(m.beats): beat else: m.repeats + (beat - len(m.beats)) mod (len(m.beats) - m.repeats)

func rounds(m: Routine; beat: int): int {.inline.} =
  ## How often it has started over by then.
  if beat < len(m.beats): 0 else: (beat - len(m.beats)) div (len(m.beats) - m.repeats) + 1

func offset(a: Acting; m: Routine; beat: int): float32 {.inline.} =
  if beat < 0: 0'f32
  else: m.beats[beat].whenHit * a.hit + m.beats[beat].whenEnd * a.stop + m.beats[beat].when0

func time*(a: Acting; m: Routine; beat: int): Seconds =
  ## When a beat comes.
  if beat < 0:
    result = a.t0
  elif beat < len(m.beats):
    result = a.t0 + a.offset(m, beat)
  elif m.repeats < 0:
    result = LongAhead
  else:
    let length = a.offset(m, len(m.beats) - 1) - a.offset(m, m.repeats - 1)
    result = a.t0 + a.offset(m, m.row(beat)) + float32(m.rounds(beat)) * length

func mention(m: Routine; e, after: int): int =
  ## The next beat that says something of channel `e`, or -1.
  result = -1
  let last = if m.repeats < 0: len(m.beats)
    else: after + 1 + len(m.beats) + (len(m.beats) - m.repeats)
  for i in after + 1..<last:
    if m.beats[m.row(i)].says[e] != Nothing: return i

func span(a: Acting; m: Routine; beat: int): float32 {.inline.} =
  float32(a.time(m, beat) - a.time(m, beat - 1))

func arrives(a: Acting; m: Routine; e, beat: int): Seconds =
  if beat < 0:
    result = a.t0
  else:
    let early = max(0'f32, 1 - Tunings[e].lag / 4.2)
    result = a.time(m, beat) - min(0.06'f32, a.span(m, beat) * 0.4) * (early * early * early)

func departs(a: Acting; m: Routine; e, beat: int; drag: float32): Seconds =
  if beat < 0: LongAhead
  else: a.arrives(m, e, beat - 1) + min(Tunings[e].lag * 0.014 * drag, a.span(m, beat) * 0.4)

proc begin*(a: var Acting; m: Routine; move: int; t0: Seconds; hit, stop: float32; now: Seconds;
    drag: float32) =
  a.move = move
  a.t0 = t0
  a.hit = hit
  a.stop = stop
  a.cur = 0
  a.due = a.time(m, 0)
  for e in 0..<Posed:
    a.has[e] = false
    a.moving[e] = false
    var beat = m.mention(e, -1)
    # skips what should have been under way by now
    while beat >= 0:
      let next = m.mention(e, beat)
      if a.departs(m, e, next, drag) > now: break
      beat = next
    a.beat[e] = beat
    a.next[e] = a.departs(m, e, beat, drag)

proc retime*(a: var Acting; m: Routine; hit, stop: float32; now: Seconds; drag: float32) =
  ## Moves the blow and the end while the move runs.
  a.hit = hit
  a.stop = stop
  a.due = a.time(m, a.cur)
  for e in 0..<Posed:
    if a.moving[e]:
      if a.arrives(m, e, a.beat[e]) > now + 0.03:
        a.moving[e] = false
        a.next[e] = now
    elif a.beat[e] >= 0:
      a.next[e] = a.departs(m, e, a.beat[e], drag)

proc again*(a: var Acting; m: Routine; e: int; now: Seconds): bool =
  ## Sets a channel that is on its way off anew; false if it isn't.
  result = a.moving[e]
  if result and a.arrives(m, e, a.beat[e]) > now + 0.03:
    a.moving[e] = false
    a.next[e] = now

proc halt*(a: var Acting) =
  a.move = -1
  for e in 0..<Posed:
    a.next[e] = LongAhead
    a.has[e] = false
    a.moving[e] = false

func beatAt*(a: Acting; m: Routine; time: Seconds): int =
  result = 0
  while result < len(m.beats) - 1 and a.time(m, result) <= time: inc result

func heading*(a: Acting; m: Routine): int =
  ## The beat the move is on its way to, or -1 after the last.
  if m.repeats < 0 and a.cur >= len(m.beats): -1 else: m.row(a.cur)

func needs(b: Body; m: Routine; limit, beat: int; x: Lane): float32 =
  ## The least time the limb needs to get to a beat.
  template gap(e: int): float32 =
    (if m.beats[beat].says[e] == Goal: m.beats[beat].goal[e] - x[e] else: 0'f32)
  template reach(arm: int): float32 =
    (if arm < len(b.arms): b.arms[arm].upper + b.arms[arm].fore + b.arms[arm].palm else: 0'f32)
  if limit == Shoulders:
    result = max(reach(0), reach(1)) * abs(gap(ChestTurn)) / LimbPace
  else:
    let first = ArmAt[limit]
    result = if limit >= len(b.arms): 0'f32
      else: (reach(limit) * length(gap(first + SwingA), gap(first + SwingB)) +
        0.5 * b.arms[limit].fore * abs(gap(first + Bend))) / LimbPace

func gained(m: Routine; e: int): float32 =
  ## How much a channel gains in one round of the repeat.
  var (before, last) = (0'f32, 0'f32)
  for i in 0..<len(m.beats):
    if m.beats[i].says[e] == Goal:
      last = m.beats[i].goal[e]
      if i < m.repeats: before = last
  result = last - before

# -----------------------------------------------------------------------------
# What it does to the springs

proc clench(p: var Puppet; arm: int; time: float32) =
  let pace = clamp(4.5 / time, 12, 90)
  tune p.springs, TenseAt + arm, pace, 0.97, 3 * pace
  p.springs.goal[TenseAt + arm] = 1
  p.clenched[arm] = p.t + time + 0.08

proc settleAt(p: var Puppet; e: int; goal, way: float32; feel: Feel) =
  ## Lets a channel swing out round the goal it has just reached.
  if feel == Bite:
    p.springs.v[e] *= BiteStop
    p.springs.a[e] = 0
  let loose = p.model.bearing.loose
  let room = max(0.02'f32, abs(way) * Overshoot[feel]) * loose
  tune p.springs, e, clamp(0.52 * abs(p.springs.v[e]) / room,
    min(p.springs.pace[e], ownPace(e) * 1.3), 75), 1 - min(0.8'f32, 0.4 * loose),
    max(p.springs.follow[e], 60'f32)
  p.springs.goal[e] = goal

proc release*(p: var Puppet; e: int; feel: Feel; time: float32) =
  ## Lets a channel go home, without unwinding whole turns.
  if e == Spin or e == Flip:
    let turns = nearest((p.springs.x[e] + p.springs.v[e] * 0.12) / Tau)
    if turns != 0:
      shift p.springs, e, -turns * Tau
      if e == Spin:
        for i in 0..<p.feet.n: shift p.springs, FootAt + i * 6 + 1, -turns * Tau
  tune p, e, feel, time

proc depart(p: var Puppet; m: Routine; e: int) =
  ## Sends channel `e` off to its next goal.
  let beat = p.play.beat[e]
  let row = m.row(beat)
  let feel = m.beats[row].feel[e]
  let leaves = m.beats[row].says[e] == Leave
  var left = max(0.03'f32, float32(p.play.arrives(m, e, beat) - p.t))
  var goal = m.beats[row].goal[e]
  let limit = limitOf(e)
  if limit >= 0 and not leaves and feel notin {Slam, Bite}:
    let least = needs(p.model.body, m, limit, row, p.springs.x)
    if least > left:
      # too far to go in time: take longer, or stop short
      let until = p.play.departs(m, e, m.mention(e, beat), p.model.bearing.drag) - p.t
      if until > least: left = least
      else: left = max(left, float32(until))
      if least > left: goal = mix(p.springs.x[e], goal, left / least)
  if e == Spin or e == Flip: goal += float32(m.rounds(beat)) * m.gained(e)
  if e == HipUp and goal > 0 and not p.airborne: goal *= 1 - min(1'f32, p.pace)
  p.play.moving[e] = true
  p.play.next[e] = p.t + max(1'f32, nearest(left / Step)) * Step
  p.play.has[e] = not leaves
  if leaves:
    release p, e, feel, left
  else:
    p.play.goal[e] = goal
    p.play.way[e] = goal - p.springs.x[e]
    tune p, e, feel, left
    arrive p.springs, e, goal, float32(p.play.next[e] - p.t)
    if feel == Bite:
      for arm in 0..<4:
        if e == ArmAt[arm]: clench p, arm, left

proc arrive(p: var Puppet; m: Routine; e: int) =
  ## Channel `e` is where it was going.
  let beat = p.play.beat[e]
  p.play.moving[e] = false
  if p.play.has[e]:
    settleAt p, e, p.play.goal[e], p.play.way[e], m.beats[m.row(beat)].feel[e]
  else:
    base p, e
  let next = m.mention(e, beat)
  p.play.beat[e] = next
  p.play.next[e] = p.play.departs(m, e, next, p.model.bearing.drag)

proc run*(p: var Puppet) =
  ## Moves the act on to now.
  if p.play.move >= 0:
    let model = p.model
    template m: untyped = model.moves[p.play.move]
    while p.play.due <= p.t and (m.repeats >= 0 or p.play.cur < len(m.beats)):
      inc p.play.cur
      p.play.due = p.play.time(m, p.play.cur)
    var busy = false
    for e in 0..<Posed:
      let now = p.t + 1e-6
      if now >= p.play.next[e]:
        if p.play.moving[e]: arrive p, m, e
        if now >= p.play.next[e]: depart p, m, e
      busy = busy or p.play.has[e]
    if m.repeats < 0 and not busy and p.play.cur >= len(m.beats) and
        p.t > p.play.time(m, len(m.beats) - 1) + 0.25:
      p.play.move = -1
