## Who stands in hero select, without a window.

import ../checks
import ../../game/defs
import ../../picture/seen
import ../../app/porch

const FrameTime: float32 = 1'f32 / 60

proc testPorch*() =
  ## Halley hovers on her board, and never strikes with the arm that holds it.
  var stand = Stand()
  var seen = default(Snapshot)
  show stand, Halley
  var rides = 0
  var was: float32 = 0
  for i in 0..<60 * 60:
    fill stand, FrameTime, seen
    let she = seen.units[0]
    check she.act notin {Act.Attack, Act.CastQ}
    if i > 60: check abs(she.h - was) < 0.1, "a jump at frame " & $i
    was = she.h
    if she.look[0] == 1: inc rides
  check rides > 60 * 8
