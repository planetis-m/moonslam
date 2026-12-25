## Single damped springs. Steps are exact, not integrated: any goal gives the
## same motion at any rate.

import std/math
import maths

type
  Ease* = object
    ## A number that follows its goal and never overshoots.
    x*, v*: float32
    known: bool

  Swing* = object
    ## A number that may swing past its goal: what hangs, flaps or rolls.
    x*, v*: float32

func startAt*(x: float32; v: float32 = 0): Ease = Ease(x: x, v: v, known: true)
  ## Begins there. Without it an `Ease` begins at its first goal.

func follow*(e: var Ease; goal, pace, dt: float32) =
  ## Goes on for `dt` seconds.
  if not e.known:
    e.known = true
    e.x = goal
  let off = e.x - goal
  let fade = exp(-pace * dt)
  let speed = e.v + pace * off
  e.x = goal + (off + speed * dt) * fade
  e.v = (e.v - speed * pace * dt) * fade

func eased*(e: var Ease; goal, dt: float32; time: float32 = 0.2): float32 =
  ## Goes on, getting there in about `time` seconds, and returns the number.
  follow e, goal, 5.5 / time, dt
  result = e.x

func eased*(e: var Ease; on: bool; dt: float32; time: float32 = 0.2): float32 =
  ## The same, to 1 or to 0.
  e.eased(one(on), dt, time)

func swingAt*(x: float32): Swing = Swing(x: x, v: 0)

func follow*(s: var Swing; goal, pace, damp, dt: float32): float32 {.discardable.} =
  ## Goes on for `dt`: `pace` in radians a second; `damp` 1 never swings past.
  let off = s.x - goal
  let decay = damp * pace
  let fade = exp(-decay * dt)
  if damp >= 1:
    let speed = s.v + pace * off
    s.x = goal + (off + speed * dt) * fade
    s.v = (s.v - decay * dt * speed) * fade
  else:
    let wave = pace * sqrt(1 - damp * damp)
    let aside = (s.v + decay * off) / wave
    let (n, c) = (sin(wave * dt), cos(wave * dt))
    s.x = goal + (off * c + aside * n) * fade
    s.v = ((aside * wave - decay * off) * c - (off * wave + decay * aside) * n) * fade
  result = s.x
