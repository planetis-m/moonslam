## What grows in the arena, leaf by leaf, as `tools/bake_models` plants it.

import std/[files, paths, syncio]
import kit/[errors, geometry]

type
  Leaf* = object
    ## Mirrors what `looks/leaves.glsl` reads.
    rows*: array[3, Vec4]     ## its axes and its root, in columns
    kind*: float32            ## its kind, and behind the point its dice

  Plants* = object
    ## Those that are drawn together.
    ball*: Vec4               ## around them: a centre and a radius
    thins*: bool              ## tall grass, in random order
    leaves*: seq[Leaf]

  Header = object
    ball: Vec4
    thins, count: int32

proc save*(all: seq[Plants]; file: Path) {.raises.} =
  var f = default(File)
  if not open(f, file, fmWrite): raise IOError
  for p in all:
    var h = Header(ball: p.ball, thins: int32(ord(p.thins)), count: int32(p.leaves.len))
    discard f.writeBuffer(addr h, sizeof(Header))
    discard f.writeBuffer(addr p.leaves[0], p.leaves.len * sizeof(Leaf))
  f.close()

proc loadPlants*(file: Path): seq[Plants] {.raises.} =
  result = @[]
  var f = default(File)
  if not open(f, file, fmRead): fail(IOError, "read " & $file)
  var h = default(Header)
  while f.readBuffer(addr h, sizeof(Header)) == sizeof(Header):
    var p = Plants(ball: h.ball, thins: h.thins == 1, leaves: newSeq[Leaf](int(h.count)))
    let size = p.leaves.len * sizeof(Leaf)
    if f.readBuffer(addr p.leaves[0], size) != size:
      fail(FormatMismatch, "truncated " & $file)
    add result, p
  f.close()
