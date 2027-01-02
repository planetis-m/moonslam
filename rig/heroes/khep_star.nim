## The ball Khep pushes: how far it is pushed ahead by a blow, and where that
## puts it. The simulation only knows a round thing in front of the hero.

import std/math
import kit/springs
import ../[actor, maths, moves]

type
  Star* = object
    ## The ball now.
    there*: bool
    at*: Vec3                  ## its middle
    r*: float32
    size*: float32             ## 0 to 3
    way*: Vec3                 ## which way it lies from Khep
    far*, low*, up*: float32   ## how far, how high its foot is, and how far Khep is up on it
    home*: float32             ## seconds since it came home

  StarState* = object
    star*: Star
    r, up: Spring
    known: bool
    id: int
    seen, blow, at, jolt: Seconds
    wind: float32
    big: int
    off, offV, hard: float32   ## what a broken push left over

const
  MoonR*: float32 = 2.8
  Back: float32 = -0.16
  Pushes = [1.05'f32, 0.9, 0.74, 0.62]
  Returns: float32 = 0.44
  Settles: float32 = 13

func between(a, b, speedA, speedB, long, time: float32): (float32, float32) =
  ## A smooth way from `a` to `b` with these speeds at its ends: place and speed.
  let t = time / long
  let v = speedA * long
  let w = speedB * long
  let square = 3 * (b - a) - 2 * v - w
  let cube = 2 * (a - b) + v + w
  result = (a + t * (v + t * (square + t * cube)), (v + t * (2 * square + 3 * t * cube)) / long)

func pushed(time, wind: float32; big: int): (float32, float32) =
  ## Drawn back, struck out, and home again.
  let far = Pushes[big]
  let back = Back * (1 - 0.15 * float32(big))
  let turns = wind * 0.55
  let struck = far * 0.62
  let speed = (far - back) / (wind * 0.45 + 0.07) * 1.5
  let stops = wind + 0.09
  result = if time <= 0 or time >= wind + Returns: (0'f32, 0'f32)
    elif time < turns: between(0, back, 0, 0, turns, time)
    elif time < wind: between(back, struck, 0, speed, wind - turns, time - turns)
    elif time < stops: between(struck, far, speed, 0, stops - wind, time - wind)
    else: between(far, 0, 0, 0, wind + Returns - stops, time - stops)

func outBy(s: StarState; now: Seconds): (float32, float32) =
  let (out1, speed) = pushed(float32(now - s.blow), s.wind, s.big)
  let gone = float32(now - s.at)
  let fades = exp(-Settles * gone)
  let left = s.off + s.offV * gone
  result = (out1 + left * fades, speed + (s.offV - Settles * left) * fades)

proc comesHome*(s: var StarState; hard: float32; now: Seconds) =
  ## The ball rolls into its hands.
  if s.known:
    s.jolt = now
    s.hard = 0.2 + 0.05 * hard

proc strikes(s: var StarState; e: Actor; now: Seconds; big: float32) =
  ## Begins a push, or breaks one off, and goes on from where it was.
  let began = now - e.actT
  let hits = e.act == Attack and began > s.blow + 0.05
  let stops = e.act != None and e.act != Attack and e.actT < e.actDur and s.blow > 0
  if hits or stops:
    let (out1, speed) = s.outBy(now)
    if hits:
      let beats = e.interval / e.windup
      let long = e.actDur - 0.25
      s.blow = began
      s.wind = max(0.04'f32, if long < 0.02 or e.actDur > long * beats + 0.002: e.actDur / beats
        else: long)
      s.big = int(clamp(nearest(big), 0, 3))
    else: s.blow = LongAgo
    let (next, nextSpeed) = pushed(float32(now - s.blow), s.wind, s.big)
    s.off = out1 - next
    s.offV = speed - nextSpeed + Settles * s.off
    s.at = now

proc update*(s: var StarState; e: Actor; now: Seconds) =
  let ball = e.partner
  if not ball.there:
    s.star.there = false
    return
  if not s.known or not s.star.there or s.id != ball.id or now > s.seen + 0.5:
    s = StarState(star: Star(there: true, r: ball.r, way: vec3(0, 0, 1), far: 1, home: 99),
      r: startAt(ball.r), up: startAt(e.values[2]), known: true, id: ball.id, seen: LongAgo,
      blow: LongAgo, at: LongAgo, jolt: LongAgo, wind: 0.16, big: 0, off: 0, offV: 0, hard: 0)
  strikes s, e, now, ball.values[0]
  if ball.r < s.r.x - 0.12: s.r = startAt(ball.r)
  let dt = min(0.1'f32, float32(now - s.seen))
  follow s.up, e.values[2], 45, dt
  follow s.r, ball.r, 26, dt
  s.seen = now
  template star: untyped = s.star
  star.r = s.r.x
  star.up = if s.up.x < 0.002: 0'f32 else: s.up.x
  let jolt = float32(now - s.jolt) / 0.085
  let push = s.outBy(now)[0] - (if jolt < 9: s.hard * jolt * jolt * exp(2 - 2 * jolt) else: 0'f32)
  # its own player sees it where the hero pushes it, ahead of the news
  let ahead = e.mine and ball.own
  let off = if ahead: vec3(ball.values[2], 0, ball.values[3]) else: flat(ball.at - e.at)
  let far = length(off)
  star.way = if far > 0.02: off * (1 / far) else: e.face
  let out1 = if ball.own: push * (1 - star.up) else: push
  star.far = far + out1
  star.size = clamp(nearest(ball.values[0]), 0, 3)
  star.low = ball.at.y
  star.home = float32(now - s.jolt)
  star.at = (if ahead: flat(e.at) + off else: flat(ball.at)) + star.way * out1 +
    vec3(0, ball.at.y + star.r, 0)
  if e.hasMoon:
    # rolls round the moon, not into it
    let above = e.moon.y + MoonR - ball.at.y - star.r
    let clear = sqrt(max(0'f32, (MoonR + star.r) * (MoonR + star.r) - above * above))
    let from1 = flat(star.at - e.moon)
    let near = length(from1)
    if near < clear and near > 0.5:
      let ahead1 = dot(star.way, unit(flat(e.moon - e.at)))
      star.at += from1 * ((clear - near) / near * (1 - smooth((ahead1 - 0.35) / 0.5)))
