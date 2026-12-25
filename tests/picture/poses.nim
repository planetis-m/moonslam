## The bodies in whole fights of bots: who is in sight is drawn, no bone goes
## astray, feet step, and nothing is left over. Needs a GPU for the shapes.

import std/[paths, syncio]
import ../[checks, field]
import kit/sdl
import ../../core/[points, pools]
import ../../game/[defs, spawn, state, step, turn]
import ../../picture/[draw, effects, figures, poses, seen]
import ../../bots/[bot, think]
import ../../gfx

const
  Tick: float32 = 1'f32 / 60
  Sides = [[HeroKind.Khep, Mira, Laika, Digby, Moss,
    Newt], [Nox, Halley, Thump, Khep,
    Mira, Digby]]

type
  Fight = ref object         ## too big for the stack
    w: World
    bots: Bots
    views: Views
    fx: Effects
    bodies: Bodies

  Tally = object
    steps, paper, boards: int

proc give(w: var World; h: HeroId; item: ItemKind) =
  add w.heroes[h].items, item
  incl w.heroes[h].has, item

proc start(figures: Figures; round: int): Fight =
  result = Fight(w: newWorld(uint32(round) + 3), bots: newBots(uint32(round) + 3,
    [1'f32, 1, 1, 1, 1, 1]), bodies: openBodies(figures))
  reserve result.fx
  for h in 0..<MaxHeroes:
    addHero result.w, h, Sides[round mod 2][h], (if h < 3: 0'i8 else: 1'i8)
    for i in 0..<ItemSlots:
      give result.w, h, ItemKind((h * 5 + i * 4 + round) mod 18)

proc play(f: Fight; me: UnitId) =
  step f.w
  take f.views, f.w, me, f.w.units[me].team
  hear f.bodies, f.fx, f.views
  hear f.fx, f.views
  between f.views, 1, f.fx.seen
  f.fx.focus = f.fx.seen.units[me].p
  f.fx.eye = lookingAt((f.fx.focus + point(0, 16)).at(22), f.fx.focus.at, 40, 1.6)
  begin f.fx, f.fx.now + Tick, Tick
  update f.bodies, f.fx
  draw f.fx

proc step(f: Fight; me: UnitId) =
  var inputs = default(array[MaxHeroes, Input])
  decide f.bots, f.w, inputs
  for h in 0..<MaxHeroes: f.w.heroes[h].input = inputs[h]
  play f, me

proc look(f: Fight; t: var Tally) =
  let posed = f.bodies.posed
  var first = 0
  for i in 0..<len(posed.figures):
    let figure = posed.figures[i]
    for b in first..<first + figure.bones:
      for x in 0..3:
        for y in 0..3:
          let v = posed.bones[b].m[x][y]
          check abs(v) < 1000, "a bone goes astray: " & $(b - first) & " of body " &
            $ord(figure.body) & ", item " & $ord(figure.item) & ", tick " & $f.w.tick
    first += figure.bones
  for i in 0..<len(posed.numbers):
    let v = posed.numbers[i]
    check v.x == v.x and v.y == v.y and v.z == v.z and v.w == v.w, "a number is none"
  for u in 0..<MaxHeroes:
    let unit = f.fx.seen.units[u]
    if unit.isSeen and unit.where == Ground:
      var isDrawn = false
      for i in 0..<len(posed.figures):
        if posed.figures[i].figure.group == u + 1: isDrawn = true
      check isDrawn, "somebody in sight isn't drawn"
  for i in 0..<len(posed.figures):
    if posed.figures[i].body == Board: inc t.boards
  for i in 0..<f.bodies.treads.len:
    for foot in 0..<min(4, f.bodies.treads.items[i].feet):
      if f.bodies.treads.items[i].landed[foot]: inc t.steps
  for i in FirstProp..MaxUnits - 1:
    if f.fx.seen.units[i].isSeen and f.fx.seen.units[i].isPaper: inc t.paper
  check f.bodies.kept < 40, "something is left over"

proc copies(figures: Figures; me: UnitId) =
  ## Hero 4 leaves a copy: a hero to foes, a board to friends, and a board that
  ## falls when it is gone.
  let f = figures.start(0)
  f.w = newWorld(5)
  f.w.isSandbox = true
  for h in [HeroId(0), 4]: enter f.w, h, Thump, point((if h < 3: -4'f32 else: 4'f32), 8)
  give f.w, 4, Cardboard
  var t = Tally()
  var isGone = false
  for tick in 0..<900:
    let jumps = tick in 60..65
    f.w.heroes[4].input = Input(aim: point(8, 14), casts: if jumps: {Space} else: {})
    for i in 0..<f.w.props.top:
      if f.w.units[FirstProp + i].alive: # hero 0 stays near it
        f.w.units[0].p = f.w.units[FirstProp + i].p + point(-2, 0)
        f.w.units[0].prev = f.w.units[0].p
    play f, me
    look f, t
    for i in 0..<f.views.now.events.len:
      let e = f.views.now.events.items[i]
      if e.kind == FxShown and e.fx == ItemCardboardGone:
        isGone = true
        if me == 0: check t.boards <= 1, "a foe's copy is a board"
  check isGone, "the copy goes"
  check t.boards > 10, "a board falls"
  if me == 0: check t.paper > 60, "a foe's copy looks like a hero"
  else: check t.paper == 0
  var left = 0
  for i in 0..<len(f.bodies.posed.figures):
    if f.bodies.posed.figures[i].body == Board: inc left
  check left == 0, "a board stays"

proc fight(figures: Figures; round: HeroId) =
  let f = figures.start(round)
  var t = Tally()
  var memory: int64 = 0
  for tick in 0..<6000:
    step f, round
    look f, t
    if tick == 60: memory = getOccupiedMem()
  check getOccupiedMem() == memory, "a match allocates"
  check t.steps > 600 and t.boards > 0, $t.steps & " steps, " & $t.boards & " boards"

proc testPoses*(r: var Renderer) {.raises.} =
  var figures = initFigures(path"art")
  while figures.openNext(r): discard
  check figures.progress == 1
  copies figures, 0
  copies figures, 4
  var memory: int64 = 0
  for round in 0..2:
    fight figures, round
    if round == 1: memory = getOccupiedMem()
  check getOccupiedMem() < memory + 4096, "matches leave something behind"
