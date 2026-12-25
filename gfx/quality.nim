## How finely to draw, and `Tempo`, which finds that out while the game runs:
## it steps down when frames come late and tries a finer step again after a
## calm while. It only decides; `apply` tells the renderer.

import std/math
import renderer

type
  Quality* {.pure.} = enum
    Coarse, Middling, Fine

  Step* = object
    quality*: Quality
    scale*: float64   ## pixels drawn per point of the window
    every*: int       ## screen refreshes per picture
    work*: float64    ## what a picture costs, guessed, in ms

  Tempo* = object
    ## Works in seconds.
    steps*: seq[Step]     ## finest first
    at*: int
    failed: seq[int]      ## how often each step was too much
    card: float64         ## what the graphics card takes
    recent: seq[float64]
    page, slip, heard: float64
    pause, quiet, tight, time, busy, onCard: float64
    far, bad, frames, late, seen: int

const
  Detail*: array[Quality, float64] = [0.35, 0.7, 1.0]
    ## for `Stage.detail`; go there slowly, by 0.12 a second
  ShadowSizes: array[Quality, int] = [2048, 3072, 4096]
  FixedScales: array[Quality, float64] = [1.15, 1.25, 1.5]

func finest(ratio, points: float64): float64 =
  let n = max(min(ratio, 2.0), min(2.0, sqrt(84e5 / points)))
  result = if n < ratio * 1.1: min(n, ratio) else: n

func fixedScale*(q: Quality; ratio, points: float64): float64 =
  ## Pixels per point when the player picked `q`. `ratio` is what the screen
  ## has, `points` the window's area.
  if q == Coarse: min(ratio, FixedScales[q])
  else: min(finest(ratio, points), FixedScales[q])

proc stepsFor*(ratio, points: float64; hz = 60.0): seq[Step] =
  ## What to choose from, finest first.
  let top = finest(ratio, points)
  let fair = min(top, max(1.0, ratio * 0.75))
  let floor0 = max(0.72, min(ratio, 2.0) * 0.5)
  var steps: seq[Step] = @[]
  proc put(steps: var seq[Step]; points: float64; q: Quality; scale: float64;
      every: int) =
    let level = float64(ord(q))
    add steps, Step(quality: q, scale: scale, every: every,
      work: (0.8 + 0.05 * level + (0.48 + 0.02 * level) * scale * scale *
        points * 1e-6) / float64(every))
  proc list(steps: var seq[Step]; points, ratio, top, fair, floor0: float64;
      every, brief: int) =
    var n = top
    while n > fair * 1.04:
      steps.put(points, Fine, n, every)
      n = max(fair, if n > ratio and n * 0.86 < ratio * 1.15: ratio
        else: n * 0.86)
    steps.put(points, Fine, fair, every)
    if brief <= 1:
      var o = fair
      steps.put(points, Middling, o, every)
      if o * 0.86 > floor0:
        o *= 0.86
        steps.put(points, Middling, o, every)
      if brief <= 0:
        while o > floor0 * 1.08:
          steps.put(points, Coarse, o, every)
          o *= 0.86
        steps.put(points, Coarse, floor0, every)
  let usual = if hz >= 200: 4 elif hz >= 100: 2 else: 1
  if usual > 2: steps.list(points, ratio, top, fair, floor0, 1, 2)
  if usual > 1: steps.list(points, ratio, top, fair, floor0, usual div 2, 1)
  steps.list(points, ratio, top, fair, floor0, usual, 0)
  let slow = max(1, int(floor(hz / 30 + 0.5)))
  var e = if slow > usual: max(floor0, fair * 0.86) else: floor0 * 0.86
  while e > 0.77:
    steps.put(points, Coarse, e, slow)
    e *= 0.86
  if slow > usual or floor0 > 0.72: steps.put(points, Coarse, 0.72, slow)
  result = steps

func step*(t: Tempo): Step = t.steps[t.at]

func near(t: Tempo; work: float64): int =
  ## The finest step that costs no more than `work`.
  result = len(t.steps) - 1
  for i in 0..<len(t.steps):
    if t.steps[i].work <= work * 1.02: return i

proc clear(t: var Tempo) =
  t.time = 0
  t.frames = 0
  t.late = 0
  t.busy = 0
  t.onCard = 0
  t.seen = 0

proc wait*(t: var Tempo; seconds: float64) =
  ## Judge nothing for a while, as after loading.
  t.pause = max(t.pause, seconds)
  t.bad = 0
  t.clear()

proc forget(t: var Tempo) =
  t.failed = @[]
  for i in 0..<len(t.steps): add t.failed, 0

proc openTempo*(steps: seq[Step]; work = Inf): Tempo =
  ## `work` is what the machine managed last time, if known.
  result = Tempo(steps: steps, heard: 1 / 60, pause: 3)
  result.at = result.near(work)
  result.forget()

proc turn*(t: var Tempo; steps: seq[Step]) =
  ## The window or the screen changed.
  let work = if t.at > 0: t.step.work else: Inf
  t.steps = steps
  t.at = t.near(work)
  t.forget()
  wait t, 1

func isSure*(t: Tempo): bool = t.pause <= 0 and t.quiet > 5

proc go(t: var Tempo; to: int): bool =
  let old = t.step
  t.at = clamp(to, 0, len(t.steps) - 1)
  t.card *= t.step.work * float64(t.step.every) /
    (old.work * float64(old.every))
  t.quiet = 0
  t.bad = 0
  t.tight = 0
  t.far = 0
  t.recent = @[]
  t.pause = 0.5
  t.clear()
  result = true

proc down(t: var Tempo; load, processor: float64; brief = false): bool =
  let last = len(t.steps) - 1
  let old = t.step
  if t.at >= last: return false
  if not brief: inc t.failed[t.at]
  var a = t.at + (if brief: 2 else: 1)
  if processor > 0.7 and load < 0.6:
    # Fewer pixels don't help the processor.
    while a < last and t.steps[a].quality == old.quality and
        t.steps[a].every == old.every: inc a
  elif load > 1.15:
    while a < last and load * t.steps[a].work / old.work > 0.85: inc a
  result = t.go(a)

proc frame*(t: var Tempo; took, refresh, processor: float64; card = 0.0;
    guess = 0.0): bool =
  ## Tells it about a frame: how long since the last one, the screen's
  ## refresh, and what the processor and the card worked; `guess` if the
  ## card's time isn't known for certain. Whether the step changed.
  let every = refresh * float64(t.step.every)
  let isLate = took > every + refresh * 0.5
  t.page = if t.page > 0: t.page + (processor - t.page) * 0.1 else: processor
  t.slip += (float64(ord(isLate)) - t.slip) * 0.1
  if card > 0:
    t.card = if t.card > 0: t.card + (card - t.card) * 0.2 else: card
    t.far = if card > every * 1.15: t.far + 1 else: 0
  elif guess > 0:
    add t.recent, guess
    if len(t.recent) > 8:
      for i in 1..<len(t.recent): t.recent[i - 1] = t.recent[i]
      shrink t.recent, 8
    t.card = t.recent[0]
    for g in t.recent: t.card = min(t.card, g)
    t.far = if t.card > every * 1.15 and t.slip > 0.2: t.far + 1 else: 0
  if refresh > t.heard * 1.3 or refresh * 1.3 < t.heard:
    let was = t.at
    let share = refresh / t.heard
    t.heard = refresh
    if was > 0: t.at = t.near(t.step.work * share)
    t.forget()
    wait t, 1
    return t.at != was
  if took > 0.25:
    wait t, 1.5
    return false
  t.pause -= took
  if t.pause > 0:
    return t.far > 5 and t.down(t.card / every, 0)
  t.time += took
  inc t.frames
  if isLate: inc t.late
  t.busy += processor
  if card > 0:
    t.onCard += card
    inc t.seen
  if t.time < 0.6 or (t.frames < 20 and t.time < 3): return false

  let late = float64(t.late) / float64(t.frames)
  let busy = t.busy / float64(t.frames) / every
  let known = if t.seen > 2: t.onCard / float64(t.seen) / every else: 0.0
  let load =
    if known > 0: known
    elif len(t.recent) > 5:
      min(t.card, t.time / float64(t.frames)) / every
    else: 1.0
  t.quiet = if late < 0.03: t.quiet + t.time else: 0.0
  t.clear()
  let next = if t.at + 1 < len(t.steps): t.steps[t.at + 1] else: t.step
  if late > (if next.every > t.step.every: 0.3 else: 0.12):
    inc t.bad
    if known > 0.7 or (known == 0 and t.bad > 1) or busy > 0.7 or t.bad > 4:
      return t.down(if known > 0 or load > 1.5: load else: min(load, 1.0),
        busy, known > 0 and known < 0.7 and busy < 0.7)
    return false
  t.tight = if late > 0.015 and known > 0.86: t.tight + 1
    else: max(0.0, t.tight - 0.34)
  if t.tight > 3: return t.down(known, busy)
  t.bad = 0
  if t.at == 0: return false
  let finer = t.steps[t.at - 1]
  let fits = load * (finer.work / t.step.work) < 0.75
  let patience = 8 * pow(
    if finer.every < t.step.every or (known == 0 and not fits): 5.0 else: 2.5,
    float64(t.failed[t.at - 1]))
  if t.quiet < patience or
      busy * float64(t.step.every) > 0.6 * float64(finer.every): return false
  if not fits and not (if known > 0: known < 0.66 and t.quiet > patience * 3
      else: t.quiet > patience * 2): return false
  var to = t.at - 1
  while to > 0 and fits and t.failed[to - 1] == 0 and
      t.steps[to - 1].every == t.step.every and
      load * t.steps[to - 1].work / t.step.work < 0.6: dec to
  result = t.go(to)

proc apply*(r: var Renderer; quality: Quality; scale, ratio: float64) =
  ## Draws with `scale` pixels per point on a screen that has `ratio`.
  r.shadowSize = ShadowSizes[quality]
  r.sharpness = float32(if abs(scale - ratio) < 0.02: 1.0 else: scale / ratio)
