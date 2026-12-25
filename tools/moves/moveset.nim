## Everything about a hero that never changes, shared by all who play it: the
## body, its bearing and the moves worked out for that body.

import std/[math, strutils, syncio]
import ../../rig/[figure, maths, moves]
import bearing, channels, common_moves, cycle, movetext, routines, script

type
  MoveSet* = ref object
    body*: Body
    bearing*: Bearing
    stand*, running*, inAir*: Pose
    run*: Cycle
    habits*: seq[Cycle]
    moves*: seq[Routine]
    index, mirror: array[Move, int]  # into `moves`, or -1

  Layers = seq[seq[MoveText]]
    ## Every hero's moves, those of its manner, its own: the last one counts.

proc stillPose(name, text: string; b: Body; ease: Pose): Pose =
  let m = compile(readScript(name, beatLines(text)), None, b, false, ease)
  result = ease
  for c in 0..<Posed:
    if m.beats[0].says[c] == Goal: result[c] = m.beats[0].goal[c]
  result[Look] = 1

func find(layers: Layers; act: Move; top: int): (int, int) =
  ## The topmost of the first `top` layers that has the act, and where in it.
  for n in countdown(top - 1, 0):
    for i in 0..<len(layers[n]):
      if layers[n][i].act == act: return (n, i)
  result = (-1, 0)

proc linesOf(layers: Layers; act: Move; top: int): seq[string] =
  ## The move's lines, those it is `like` worked in.
  let (n, i) = layers.find(act, top)
  if n < 0: quit "there is no move called " & $act
  result = beatLines(layers[n][i].text)
  if result[0].startsWith("like "):
    let base = substr(result[0], 5)
    for a in Move:
      if $a == base:
        let under = linesOf(layers, a, (if a == act: n else: len(layers)))
        return patched($act, under, result[1..^1])
    quit "move " & $act & ": there is no move called " & base

func has*(m: MoveSet; act: Move): bool {.inline.} = m.index[act] >= 0

func move*(m: MoveSet; act: Move; mirrored = false): int {.inline.} =
  ## Where the move is in `moves`; only moves that take turns are mirrored.
  if mirrored and m.mirror[act] >= 0: m.mirror[act] else: m.index[act]

proc newMoveSet*(shape: FigureShape; narrow: float32; bearing: Bearing;
    manner, own: openArray[MoveText]): MoveSet =
  let b = bodyOf(shape, narrow)
  let stand = stillPose("stand", bearing.stand, b, default(Pose))
  result = MoveSet(body: b, bearing: bearing, stand: stand, running: stand,
    inAir: stillPose("air", bearing.air, b, stand),
    run: cycleOf("run", bearing.run, b, stand, true))
  for c in 0..<Posed:
    if result.run.has[c]: result.running[c] = result.run.mean[c]
  for text in bearing.idle: add result.habits, cycleOf("idle", text, b, stand, false)
  var layers: Layers = @[@CommonMoves, @[], @[]]
  for m in manner: add layers[1], m
  for m in own: add layers[2], m
  for act in Move:
    result.index[act] = -1
    result.mirror[act] = -1
    if layers.find(act, len(layers))[0] >= 0:
      let s = readScript($act, linesOf(layers, act, len(layers)))
      result.index[act] = len(result.moves)
      add result.moves, compile(s, act, b, false, stand)
      if s.turns:
        result.mirror[act] = len(result.moves)
        add result.moves, compile(s, act, b, true, stand)
