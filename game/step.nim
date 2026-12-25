## The tick. This is the whole order; each line is a system that says itself what
## it does.

{.feature: "staticContracts".}

import ../core/[chance, pools]
import combat, day, defs, field, rules, sight, state, turn

proc sweepAll(w: var World) =
  sweep w.shots
  sweep w.zones
  sweep w.waves
  sweep w.walls
  sweep w.tracks
  sweep w.props

proc step*(w: var World) =
  inc w.tick
  # By chance, so that over a match it favours nobody.
  w.eastFirst = w.chance.pick(2) == 1
  w.hits.len = 0
  w.settled = 0
  w.events.len = 0
  for u in 0..<MaxUnits:
    w.units[u].prev = w.units[u].p
    w.units[u].prevH = w.units[u].h
  endWalls w
  stepDay w
  settle w
  shade w
  for u in 0..<MaxUnits:
    if w.units[u].alive: refresh w, u
  if w.tick mod LookEvery == 0: look w
  for i in 0..<MaxHeroes:
    w.stepHero(if w.eastFirst: MaxHeroes - 1 - i else: i)
  settle w
  stepCrab w
  stepCrowd w
  stepProps w
  settle w
  stepShots w
  stepTracks w
  settle w
  stepWaves w
  stepZones w
  settle w
  sweepAll w
