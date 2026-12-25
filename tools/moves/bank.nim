## Damped springs. Steps are exact, not integrated: any goal gives the same
## motion at any rate.
##
## `Springs` is a bank of them, one a channel, each chasing its goal through a
## short lag so that speed, acceleration and jerk stay smooth.

import std/math
import ../../rig/maths
import channels

const
  Rate* = 240                      ## ticks of the rig a second
  Step*: float32 = 1 / float32(Rate)

type
  Flow = array[9, float32]
    ## Takes a channel's place from its goal, speed and acceleration to what
    ## they are some time later.

  Springs* = object
    x*, v*, a*: Lane               ## place, speed, acceleration at this tick
    x1*, v1, a1: Lane              ## at the next
    shown*: Lane                   ## where each is now, between the two
    goal*, force*: Lane
    pace*, damp, follow*: Lane     ## speed, damping, how fast the goal is taken in
    lag: Lane
    flow: array[9, Lane]

func flowed(pace, decay, follow, time: float32): Flow =
  let hold = pace * pace
  let square = hold - decay * decay
  let wave = sqrt(square)
  let share = 1 / ((follow - decay) * (follow - decay) + square)
  let slow = exp(-follow * time)
  let fade = exp(-decay * time)
  let c = fade * cos(wave * time)
  let s = fade * sin(wave * time) / wave
  result = default(Flow)
  for from1 in 0..<3:
    let x = one(from1 == 0)
    let v = one(from1 == 1)
    let a = one(from1 == 2)
    # a slow part that follows the goal and a wave around it
    let p = (a + 2 * decay * v + hold * x) * share
    let q = x - p
    let r = v + follow * p + decay * q
    let l = r - decay * q
    let m = -(decay * r + square * q)
    result[from1] = p * slow + q * c + r * s
    result[3 + from1] = -follow * p * slow + l * c + m * s
    result[6 + from1] = follow * follow * p * slow + (m - decay * l) * c -
      (square * l + decay * m) * s

proc tune*(s: var Springs; e: int; pace, damping, follow: float32) =
  ## Sets how fast channel `e` swings (radians a second), how much of the
  ## swing is damped (1 is all) and how fast it notices a new goal.
  let damp = min(0.985'f32, damping)
  if s.pace[e] != pace or s.damp[e] != damp or s.follow[e] != follow:
    s.pace[e] = pace
    s.damp[e] = damp
    s.follow[e] = follow
    s.lag[e] = (follow + 2 * damp * pace) / (follow * pace * pace)
    let flow = flowed(pace, damp * pace, follow, Step)
    for i in 0..<9: s.flow[i][e] = flow[i]

proc initSprings*(): Springs =
  result = default(Springs)
  for e in 0..<Channels: tune result, e, 20, 0.7, 60

func flowOf(s: Springs; e: int; time: float32): Flow =
  flowed(s.pace[e], s.damp[e] * s.pace[e], s.follow[e], time)

func later*(s: Springs; e: int; time: float32): float32 =
  ## Where channel `e` will be in `time` seconds if its goal stays.
  let f = s.flowOf(e, time)
  result = s.goal[e] + f[0] * (s.x[e] - s.goal[e]) + f[1] * s.v[e] + f[2] * s.a[e]

proc arrive*(s: var Springs; e: int; target, time: float32) =
  ## Sets the goal so that channel `e` passes `target` after `time` seconds.
  let f = s.flowOf(e, time)
  s.goal[e] = (target - f[0] * s.x[e] - f[1] * s.v[e] - f[2] * s.a[e]) / (1 - f[0])

proc tick*(s: var Springs) =
  ## Works out where every channel is one step from now.
  for e in 0..<Channels:
    let goal = s.goal[e] + s.force[e] * s.lag[e]
    let x = s.x[e] - goal
    let v = s.v[e]
    let a = s.a[e] + s.force[e]
    s.x1[e] = goal + s.flow[0][e] * x + s.flow[1][e] * v + s.flow[2][e] * a
    s.v1[e] = s.flow[3][e] * x + s.flow[4][e] * v + s.flow[5][e] * a
    s.a1[e] = s.flow[6][e] * x + s.flow[7][e] * v + s.flow[8][e] * a - s.force[e]

proc next*(s: var Springs) =
  ## Moves on to the tick worked out last.
  s.x = s.x1
  s.v = s.v1
  s.a = s.a1

proc peek*(s: var Springs; time: float32) =
  ## Fills `shown` with the state `time` seconds after the current tick.
  let t = time / Step
  let late = t * t * (3 - 2 * t)
  let from1 = t * (1 - t) * (1 - t) * Step
  let to = t * t * (t - 1) * Step
  for e in 0..<Channels:
    s.shown[e] = s.x[e] + (s.x1[e] - s.x[e]) * late + s.v[e] * from1 + s.v1[e] * to

proc put*(s: var Springs; e: int; x: float32) =
  ## Puts channel `e` at rest at `x`.
  s.x[e] = x
  s.x1[e] = x
  s.shown[e] = x
  s.goal[e] = x
  s.v[e] = 0
  s.v1[e] = 0
  s.a[e] = 0
  s.a1[e] = 0
  s.force[e] = 0

proc shift*(s: var Springs; e: int; by: float32) =
  ## Moves the channel and its goal, keeping its motion: whole turns, mostly.
  s.x[e] += by
  s.x1[e] += by
  s.shown[e] += by
  s.goal[e] += by
