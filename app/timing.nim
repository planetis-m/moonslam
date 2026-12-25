## How long the parts of a frame take, for `--timing`.

import std/[algorithm, monotimes, syncio, times]

type
  Span* {.pure.} = enum
    Simulating, Posing, Interface, Hearing, Drawing, Waiting, Frame

  Timing* = object
    isWanted, isOn: bool      ## on once everything is loaded
    opened, start, mark: MonoTime
    shown, loaded: float32    ## seconds from the start, 0 before
    late: int                 ## pipelines that the loading screen waited for
    times: array[Span, seq[float32]] ## milliseconds, for each frame

func milliseconds(d: Duration): float32 = float32(d.inNanoseconds) * 1e-6

func seconds*(d: Duration): float32 = float32(float64(d.inNanoseconds) * 1e-9)

proc openTiming*(isWanted: bool): Timing =
  Timing(isWanted: isWanted, opened: getMonoTime())

proc shows*(t: var Timing) =
  ## After each picture; the first counts.
  if t.shown == 0: t.shown = seconds(getMonoTime() - t.opened)

proc loads*(t: var Timing; late: int) =
  ## Everything is loaded; a frame had to wait for `late` pipelines so far.
  t.loaded = seconds(getMonoTime() - t.opened)
  t.late = late
  t.isOn = t.isWanted

proc begin*(t: var Timing) =
  t.start = getMonoTime()
  t.mark = t.start

proc lap*(t: var Timing; span: Span) =
  ## What has passed since the last mark went into `span`.
  if t.isOn:
    let now = getMonoTime()
    add t.times[span], milliseconds(now - t.mark)
    t.mark = now

proc finish*(t: var Timing) =
  if t.isOn: add t.times[Frame], milliseconds(getMonoTime() - t.start)

proc report*(t: var Timing; late: int) =
  ## `late`: see `loads`, now at the end.
  echo "milliseconds: average, 99th percentile, worst of ", len(t.times[Frame]), " frames"
  for span in Span:
    if len(t.times[span]) > 0:
      var sum: float64 = 0
      var worst = 0
      for i in 0..<len(t.times[span]):
        sum += float64(t.times[span][i])
        if t.times[span][i] > t.times[span][worst]: worst = i
      let most = t.times[span][worst]
      sort t.times[span]
      echo span, ": ", sum / float64(len(t.times[span])), "  ",
        t.times[span][len(t.times[span]) * 99 div 100], "  ", most, " in frame ", worst
  echo "seconds of loading: ", t.loaded, ", until the first picture: ", t.shown
  echo "pipelines that a frame had to wait for: ", t.late, " while loading, ",
    late - t.late, " after it"
