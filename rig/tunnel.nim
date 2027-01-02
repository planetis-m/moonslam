## Going under the ground and out again: head first down a hole, through the
## moon, and up on the other side. Digby digs; others get dragged along.

import std/math
import kit/springs
import ../core/kinds
import actor, maths, pose, rigging

type
  Dive* = object
    ## The way through. `lead` is where the digger went in, for those it drags.
    at*: Seconds                ## when it began,
    late*: float32              ## and how long before we were told
    from1*, to*: Vec3
    high*: float32
    hasLead*: bool
    lead*: Vec3

  Tunnel* = object
    used*: bool                 ## has been in one; its height is ours from then on
    on: bool
    d: Dive
    keeps, stay: Spring
    known, whole: bool          ## `yaw0` and `full` are set
    full, yaw, yaw0, along: float32
    waits: bool
    spot: Vec3
    was, speed, by, shown: float32

const
  Frame: float32 = 0.016666667
  Deep: float32 = 7
  Shallow: float32 = 6
  OutHigh: float32 = 2
  OutTime: float32 = 0.3
  Aside: float32 = 2.3
  After: float32 = 0.32

func busy*(t: Tunnel; now: Seconds): bool =
  t.on and now >= t.d.at and now < t.d.at + 1 + After

func way*(t: Tunnel): lent Dive = t.d
  ## Its last way, begun by the performer's own clock.

proc through(t: Tunnel): bool = length(t.d.from1 - t.d.to) > 0

func soon*(t: Tunnel; now: Seconds; start: float32): bool =
  ## Whether a way through began about `start` seconds ago.
  t.on and t.keeps.x == 1 and abs(now - t.d.at - start) < 0.5

proc dive*(t: var Tunnel; d: Dive) =
  if not t.used:
    t.used = true
    t.shown = d.high
  t.on = true
  t.d = d
  t.keeps = startAt(1)
  t.stay = startAt(1)
  t.known = false
  t.whole = false
  t.yaw = 0
  t.along = 0
  t.waits = false

proc wayOut*(e: Actor; now: Seconds): Dive =
  ## The way through, from how it falls right now.
  let still = length(e.v.x, e.v.z) < 0.3
  let gone = arctan2(-e.at.y * Pi * (if still: 2'f32 else: 1), -e.v.y) / Pi
  let share = 1 - 2 * smoother(gone)
  let rate = -60 * gone * gone * (1 - gone) * (1 - gone)
  let start = if still: flat(e.at)
    else: flat(e.at * share + e.v * rate) * (1 / (share * share + rate * rate))
  result = Dive(at: now - gone, late: 0, from1: start, to: (if still: start else: -start), high: 0)

func since(t: Tunnel; now: Seconds): float32 =
  ## How long it has been under way; what we were told late is caught up.
  let gone = float32(now - t.d.at)
  let late = min(t.d.late, 0.3)
  result = if late != 0: max(0'f32, gone - late * (1 - smooth((gone - late) / (0.55 - late))))
    else: gone

proc height(t: Tunnel; e: Actor; now: Seconds; all: bool): float32 =
  ## How high it is drawn; with `all`, as if nothing let go of it.
  result = e.at.y
  if t.busy(now) and e.posing == InPlay:
    let through = t.through
    let long = if through: 1'f32 else: 1 - Frame
    let gone = t.since(now)
    let out1 = (gone - long) / OutTime
    if (gone >= long / 2 or all) and out1 <= 1:
      if out1 < 0:
        result -= ((if through: Deep else: Shallow) * sin(Pi * gone / long) + e.at.y) *
          (if all: 1'f32 else: t.keeps.x)
      else:
        result += max(0'f32, 4 * OutHigh * out1 * (1 - out1) - e.at.y) * smooth(e.at.y + 2)

proc surface*(t: var Tunnel; e: Actor; now: Seconds; p: var Puppet; snapshot: var Snapshot) =
  ## Before the puppet moves: it leaves the ground when it comes out of it.
  let high = t.height(e, now, false)
  t.used = true
  let off = high - t.was
  let speed = if e.dt > 0: off / e.dt else: t.speed
  var by = t.by
  if by != 0:
    if t.was > 0.5 * e.size:
      lift p
      by = 0
    elif e.dt > 0 and (off < -0.02 or (off == 0 and high == 0)):
      lift p
      by = 0
  elif t.was < -1 and off > 1e-4 and speed < 14 and (Under in e.flags or t.busy(now)):
    by = 0.3 - t.was
    lift p
  let shown = if high < 0 and by == 0: t.shown * exp(-20 * e.dt) else: max(0'f32, high + by)
  if shown != max(0'f32, e.at.y): snapshot.at.y = shown / e.size
  t.was = high
  t.speed = speed
  t.by = by
  t.shown = shown

proc turnsOver*(r: var Rig; e: Actor; yaw, first, over, last, up: float32; to: Vec3) =
  ## Turns it by `first` about the vertical, `over` degrees head over heels
  ## and `last` about the vertical again, about a point `up` above its feet,
  ## and moves it.
  let middle = e.at + vec3(0, up, 0)
  let ahead = heading(yaw)
  whole r, place(middle + to) * turnAbout(Upright.y, last) *
    turnAbout(vec3(ahead.z, 0, -ahead.x), over * Degree) * turnAbout(Upright.y, first) *
    place(-middle)

proc keep(t: var Tunnel; e: Actor; now: Seconds): float32 =
  ## How much the way through still says where it is.
  let gone = float32(now - t.d.at)
  let gives = not t.d.hasLead and e.posing == InPlay and e.at.y > -0.3 and gone < 0.8 and
    (gone > (if t.through: 0.2'f32 else: 0.6) or Stun in e.flags or Air in e.flags)
  if t.keeps.x == 1 and not gives:
    result = 1
  else:
    follow t.keeps, 0, 16, e.dt
    result = t.keeps.x

proc tumble*(t: var Tunnel; e: Actor; now: Seconds; p: var Puppet; top: float32; dragged: bool) =
  ## After the puppet has moved: the dive itself.
  if t.busy(now):
    let i = t.since(now)
    let much = t.keep(e, now)
    let high = t.height(e, now, true)
    let up = 0.42 * top * e.size
    let yaw = p.hipYaw
    let way = t.d.to - t.d.from1
    let far = length(way.x, way.z) > 6
    if t.through and t.speed > 1 and e.at.y > -6.4 and e.at.y < -0.5:
      let gone = 1 - arcsin(-e.at.y / Deep) / Pi
      t.d.at += (now - gone - t.d.at) * (1 - exp(-12 * e.dt))
    if not t.known:
      t.known = true
      t.yaw = yaw
      t.yaw0 = yaw
      t.along = if far: yaw + wrapAngle(yawOf(way) - yaw) else: yaw
    t.yaw += wrapAngle(yaw - t.yaw)
    let dips = 172 * smooth(i / 0.22)
    let level = one(far) * smooth((i - 0.24) / 0.2)
    let rises = smooth((i - 0.76) / 0.26)
    let over = if dragged:
        dips - one(far) * 82 * (level - rises) + 188 * smooth((i - 0.94) / 0.38)
      elif far or i < 0.5 or much < 1: (dips - 82 * level) * (1 - rises)
      else: 0'f32
    let turn = (t.along - t.yaw0 + Tau * 2) * smooth(i / 0.42) +
      (t.yaw - t.along + Tau * (if dragged: 1'f32 else: 2)) * smooth((i - 0.8) / 0.52) -
      (t.yaw - t.yaw0)
    let first = one(far) * Tau * 2 * smooth((i - 0.26) / 0.62)
    let free = max(up + t.d.high + (5 * i - 36 * i * i) * e.size, up + high)
    const Floor: float32 = -2.3
    let at = if far: 0.5 * (free + Floor + sqrt((free - Floor) * (free - Floor) + 0.12)) else: free
    var to = flat(t.d.from1 - e.at) * (1 - smooth((i - 0.2) / 0.2))
    if t.d.hasLead and far:
      # beside the digger, from where that one went in to the opposite
      let k = smooth((i - 0.26) / 0.14) * (1 - smooth((i - 0.72) / 0.2))
      let lead = flat(t.d.lead)
      to += (lead * (1 - 2 * smoother(i)) + unit(lead) * Aside - flat(e.at) - to) * k
    if not t.waits and i > 1.01 and i < 1 + OutTime and abs(e.at.y) < 0.01 and t.stay.x == 1:
      t.waits = true
      t.spot = flat(e.at)
    if t.waits:
      follow t.stay, one(e.at.y <= 0.01 and t.stay.x >= 1), 20, e.dt
      to += flat(t.spot - e.at) * (t.stay.x * (1 - smooth((i - 1.2) / 0.12)))
    if much < 1 and not t.whole:
      t.whole = true
      t.full = Tau * nearest(turn / Tau)
    turnsOver p.rig, e, yaw, first * much, over * much,
      (if much < 1: t.full + (turn - t.full) * much else: turn), up,
      vec3(to.x, at - e.at.y - up, to.z) * much
    if much < 0.003: t.on = false
