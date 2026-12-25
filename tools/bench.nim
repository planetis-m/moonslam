## Times the renderer on fixed scenes in a window of 1920x1080, drawn as the
## quality Good does unless `scale` says how many pixels a point gets, without a
## window. All variants take turns frame by frame, so what else the computer
## does hits them alike:
##
##   bench [Scene ...] [scale=1.25] [parts] [FOLDER]
##
## Prints, per scene, the lower quartile and the median of whole frames, how
## long the processor took, each stretch of the frame timed by itself (SDL has
## no clock on the card, so these include sending it), and what is saved by
## leaving parts out. With another folder of compiled shaders it compares those
## with the usual ones.

import std/[algorithm, cmdline, parseutils, paths, strutils, syncio]
import kit/sdl
import ../gfx
import scenes

type
  Variant = object
    name: string
    skip: set[Part]
    other, timed: bool

  Sample = object
    whole, processor: seq[float64]

const
  Warmup = 60
  Rounds = 40
  Rest = 8'u32  # seconds before each scene: a hot machine lowers its clock

proc milliseconds(since: uint64): float64 =
  float64(SDL_GetPerformanceCounter() - since) * 1000 /
    float64(SDL_GetPerformanceFrequency())

proc sorted(times: seq[float64]): seq[float64] =
  result = times
  sort result

func rounded(x: float64): float64 =
  let whole = int(abs(x) * 100 + 0.5)
  result = float64(whole) / 100
  if x < 0: result = -result

proc quartile(times: seq[float64]): float64 =
  let all = sorted(times)
  result = rounded(all[len(all) div 4])

proc median(times: seq[float64]): float64 =
  let all = sorted(times)
  result = rounded(all[len(all) div 2])

proc measure(r, other: var Renderer; show, otherSet: Set; scene: Scene;
    variants: seq[Variant]) {.raises.} =
  var samples = newSeq[Sample](len(variants))
  var stretches = default(array[Stretch, seq[float64]])
  start show, scene
  start otherSet, scene
  var turn = 0
  for frame in 0..<Warmup + Rounds * len(variants):
    let v = if frame < Warmup: frame mod len(variants) else: turn
    if frame >= Warmup: turn = (turn + 1) mod len(variants)
    let begun = SDL_GetPerformanceCounter()
    var processor = 0.0
    if variants[v].other:
      put otherSet, other, scene, frame
      finish other, otherSet.eye, 1 / 60, scene.corner
      processor = milliseconds(begun)
      wait other
    else:
      r.skip = variants[v].skip
      r.timed = variants[v].timed
      put show, r, scene, frame
      finish r, show.eye, 1 / 60, scene.corner
      processor = milliseconds(begun)
      wait r
      if r.timed and frame >= Warmup:
        for s in Stretch: add stretches[s], r.spent[s]
    if frame >= Warmup:
      add samples[v].whole, milliseconds(begun)
      add samples[v].processor, processor
  let base = quartile(samples[0].whole)
  echo scene, ": ", base, " ms, median ", median(samples[0].whole),
    ", processor ", median(samples[0].processor)
  for v in 1..<len(variants):
    let time = quartile(samples[v].whole)
    if variants[v].timed:
      var line = "  "
      for s in Stretch:
        add line, $s & " " & $quartile(stretches[s]) & "  "
      echo line
    elif variants[v].other:
      echo "  ", variants[v].name, ": ", time, ", median ",
        median(samples[v].whole)
    else:
      echo "  without ", variants[v].name, ": saves ", rounded(base - time)
  let c = r.counts
  echo "  ", c.figures, " figures, ", c.drawCalls, " calls, ", c.triangles,
    " triangles, ", c.strokes, " strokes, ", c.shadowTriangles, " in shadows"

proc prepared(r: var Renderer) =
  while r.prepareNext(): SDL_Delay(1)

proc main() {.raises.} =
  if not SDL_Init(SDL_INIT_VIDEO): raise Failure
  var wanted: seq[Scene] = @[]
  var folder = ""
  var scale = 1.25
  var parts = false
  for i in 1..paramCount():
    let word = paramStr(i)
    if word == "parts": parts = true
    elif word.startsWith("scale="): discard parseFloat(word, scale, 6)
    elif word.find('/') >= 0: folder = word
    for s in Scene:
      if $s == word: add wanted, s
  if len(wanted) == 0:
    for s in MainScenes: add wanted, s

  var r = openRenderer(Width, Height, Shaders)
  apply r, Middling, scale, 1
  let begun = SDL_GetPerformanceCounter()
  let show = openSet(r)
  echo "opened in ", rounded(milliseconds(begun)), " ms"
  let pipes = r.pipelines.count
  let piped = SDL_GetPerformanceCounter()
  prepared r
  echo pipes, " pipelines in ", rounded(milliseconds(piped)), " ms"

  var variants = @[Variant(name: "all")]
  if len(folder) > 0: add variants, Variant(name: "with " & folder, other: true)
  if parts:
    add variants, Variant(name: "stretches", timed: true)
    for part in Part: add variants, Variant(name: $part, skip: {part})
  var other = openRenderer(if len(folder) > 0: Width else: 64,
    if len(folder) > 0: Height else: 64,
    if len(folder) > 0: path(folder) else: Shaders)
  apply other, Middling, scale, 1
  # Without a folder nothing is drawn with it.
  let otherSet = if len(folder) > 0: openSet(other) else: show
  if len(folder) > 0: prepared other
  for scene in wanted:
    SDL_Delay(Rest * 1000)
    measure r, other, show, otherSet, scene, variants
  close other
  close r
  SDL_Quit()

try: main()
except ErrorCode as e: quit "bench: " & $e & " " & $SDL_GetError()
