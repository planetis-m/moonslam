## Motions that go round without end: the run, and the small habits of
## standing. Each channel is a smooth closed curve through its beats.

import std/[algorithm, math]
import ../../rig/[figure, maths, moves]
import channels, routines, script

type
  Knot = object
    ## A stretch of a curve: its value is a cubic of the time since `at`.
    at, a, b, c, d: float32

  Curve = object
    channel: int
    knots: seq[Knot]           # by the time they come, 0 to 1

  Cycle* = object
    length*: float32
    mean*: Pose
    has*: array[Posed, bool]   ## the channels the motion has a say in
    curves: seq[Curve]

  Row = object
    at: float32
    says: array[Posed, Say]
    goal: Pose

func toNext(k: seq[Knot]; i: int): float32 =
  result = fraction(k[(i + 1) mod len(k)].at - k[i].at + 1)
  if result == 0: result = 1

proc smoothen(k: var seq[Knot]) =
  ## Makes the knots' values a closed cubic spline.
  let n = len(k)
  func rise(k: seq[Knot]; i: int): float32 {.nimcall.} =
    (k[(i + 1) mod len(k)].a - k[i].a) / toNext(k, i)
  # solved for the second derivatives, a row a knot
  var rows = newSeq[seq[float32]](n)
  for i in 0..<n:
    var row = newSeq[float32](n + 1)
    let before = (i + n - 1) mod n
    row[before] += toNext(k, before)
    row[i] += 2 * (toNext(k, before) + toNext(k, i))
    row[(i + 1) mod n] += toNext(k, i)
    row[n] = 6 * (rise(k, i) - rise(k, before))
    rows[i] = row
  for c in 0..<n:
    # the greatest number of each row is on the diagonal, so no rows are swapped
    for r in 0..<n:
      if r != c:
        let share = rows[r][c] / rows[c][c]
        for e in c..n: rows[r][e] -= share * rows[c][e]
  for i in 0..<n:
    let next = (i + 1) mod n
    let bend = rows[i][n] / rows[i][i]
    let bend1 = rows[next][n] / rows[next][next]
    let time = toNext(k, i)
    k[i].b = rise(k, i) - time * (2 * bend + bend1) / 6
    k[i].c = bend / 2
    k[i].d = (bend1 - bend) / (6 * time)

proc addRows(rows: var seq[Row]; m: Routine; length, later: float32) =
  for i in 0..<len(m.beats):
    add rows, Row(at: fraction(m.beats[i].when0 / length + later), says: m.beats[i].says,
      goal: m.beats[i].goal)

func byTime(a, b: Row): int =
  if a.at < b.at: -1 elif a.at > b.at: 1 else: 0

proc cycleOf*(name, text: string; b: Body; ease: Pose; strides: bool): Cycle =
  ## Reads the motion. One of `strides` is half a stride; the other half is the
  ## same mirrored.
  let s = readScript(name, beatLines(text))
  result = Cycle(length: (if strides: 1'f32 else: s.length))
  var rows: seq[Row] = @[]
  addRows rows, compile(s, None, b, false, ease), result.length, 0
  var half = strides
  for i in 0..<len(rows): half = half and rows[i].at < 0.499
  if half: addRows rows, compile(s, None, b, true, ease), result.length, 0.5
  sort rows, byTime
  for c in 0..<Posed:
    var curve = Curve(channel: c)
    var still = true
    for i in 0..<len(rows):
      if rows[i].says[c] == Goal:
        add curve.knots, Knot(at: rows[i].at, a: rows[i].goal[c])
        still = still and abs(rows[i].goal[c] - curve.knots[0].a) < 1e-6
    if len(curve.knots) > 0:
      result.has[c] = true
      if still:
        result.mean[c] = curve.knots[0].a
      else:
        smoothen curve.knots
        var mean: float32 = 0
        for i in 0..<len(curve.knots):
          let k = curve.knots[i]
          let t = toNext(curve.knots, i)
          mean += t * (k.a + t * (k.b / 2 + t * (k.c / 3 + t * k.d / 4)))
        for i in 0..<len(curve.knots): curve.knots[i].a -= mean
        result.mean[c] = mean
        add result.curves, curve

func locate(c: Curve; phase: float32): (int, float32) =
  ## The knot before `phase`, and how long ago it was.
  var i = len(c.knots) - 1
  while i >= 0 and c.knots[i].at > phase: dec i
  result = if i < 0: (len(c.knots) - 1, phase + 1 - c.knots[len(c.knots) - 1].at)
    else: (i, phase - c.knots[i].at)

func value(c: Curve; phase: float32): float32 =
  let (i, t) = c.locate(phase)
  template k: untyped = c.knots[i]
  result = k.a + t * (k.b + t * (k.c + t * k.d))

func add*(c: Cycle; pose: var Lane; weights: Pose; phase, lag: float32) =
  ## Adds the motion's departure from its mean to the pose.
  for n in 0..<len(c.curves):
    let e = c.curves[n].channel
    if weights[e] != 0:
      pose[e] += weights[e] * c.curves[n].value(fraction(phase - lag * Tunings[e].lag))

func value*(c: Cycle; channel: int; phase: float32): float32 =
  result = 0
  for n in 0..<len(c.curves):
    if c.curves[n].channel == channel: return c.curves[n].value(fraction(phase))

func bend*(c: Cycle; channel: int; phase: float32): float32 =
  ## The curve's second derivative.
  result = 0
  for n in 0..<len(c.curves):
    if c.curves[n].channel == channel:
      let (i, t) = c.curves[n].locate(fraction(phase))
      return 2 * c.curves[n].knots[i].c + 6 * t * c.curves[n].knots[i].d
