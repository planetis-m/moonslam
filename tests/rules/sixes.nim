## Six of each hero, who cast whenever they can: nobody leaves the arena, and
## no list is too small.

import ../[checks, field]
import ../../core/[points, pools]
import ../../game/[arena, defs, spawn, state, step, turn]

proc command(w: var World; h: UnitId) =
  let foe = w.units[(h + 3) mod MaxHeroes].p
  let goal = if w.units[MoonPlace].alive: w.units[MoonPlace].p else: Point()
  w.heroes[h].input = Input(walk: To, way: goal, aim: foe, attack: true)
  if (w.tick + int32(h) * 17) mod 60 == 0:
    w.heroes[h].input.casts = {Slot(1 + int(w.tick div 60 + int32(h)) mod 3)}

proc testSixOf*(kind: HeroKind) =
  const Gardeners: array[3, HeroKind] = [Moss, Nox, Laika] # six hedges are too many
  let why = "six " & $kind
  var w = newWorld(5)
  for h in 0..<MaxHeroes:
    addHero w, h, (if kind == Moss: Gardeners[h mod 3] else: kind), (if h < 3: 0'i8 else: 1'i8)
  for i in 0..<9000:
    for h in 0..<MaxHeroes: command w, h
    step w
    check w.settled == w.hits.len, why
    for h in 0..<MaxHeroes:
      check insideBy(w.units[h].p) > 0 and w.units[h].hp >= 0 and w.units[h].h > -8, why
  check w.missed == 0, why
  check w.kills[0] + w.kills[1] > 0, why
