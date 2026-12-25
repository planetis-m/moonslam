## Playing matches to their end.

import ../../match/match

const MostTicks* = 60 * 60 * 20 ## twenty minutes

func isOn*(m: Match): bool = m.phase != Over and m.tick < MostTicks

proc play*(m: var Match) =
  ## One tick, in which the bots decide.
  decide m
  stepMatch m
