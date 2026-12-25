## Three cards to choose from in the morning, along the bottom of the window.

import std/math
import kit/types
import ../../core/points
import ../../game/[defs, state]
import ../widgets
import itemcard

type
  Cards* = object
    hand: List[HandSize, ItemKind]
    age: float32
    taken: int                ## its place, or -1
    takenAge: float32
    isThere: bool

const
  Gap: float32 = 16
  DealTime: float32 = 0.24
  DropTime: float32 = 0.2
  TakenTime: float32 = 0.55

proc reset*(c: var Cards) = c = Cards(taken: -1)

proc hear*(c: var Cards; s: Scene; e: Event) =
  if e.kind == CardTaken and e.unit == int8(s.me):
    for i in 0..<c.hand.len:
      if ord(c.hand.items[i]) == int(e.count): c.taken = i
    c.takenAge = 0

proc lean(ui: var Ui; box: Rect; zoom, turn: float32) =
  ## Scales and turns a card about its middle, until `canvas.plain`.
  let middle = vec2(box.x + box.w / 2, box.y + box.h / 2)
  about ui.canvas, middle.x, middle.y, zoom
  ui.canvas.axis = middle
  ui.canvas.lean = turn

proc burst(ui: var Ui; box: Rect; age: float32) =
  ## Flies out behind the card that is taken.
  let size = easeOut(age / 0.16)
  for (more, color) in [(6'f32 * ui.k, Pen), (0'f32, Paper)]:
    ui.canvas.start
    for i in 0..<36:
      let turn = float32(i) * Pi / 18
      let far = (if i mod 2 == 0: 1.02'f32 + 0.1 * sin(float32(i) * 2.4) else: 0.8) * size
      point ui.canvas, box.x + box.w / 2 + cos(turn) * (box.w * 0.72 * far + more),
        box.y + box.h / 2 + sin(turn) * (box.h * 0.72 * far + more)
    fillShape ui.canvas, color

proc draw*(c: var Cards; ui: var Ui; s: Scene) =
  let k = ui.k
  let isThere = s.you.hand.len > 0 and s.you.where == Sky
  if isThere and not c.isThere:
    c.age = 0
    c.taken = -1
  c.isThere = isThere
  if isThere: c.hand = s.you.hand
  c.age += ui.dt
  c.takenAge += ui.dt
  let isGoing = not isThere and c.taken >= 0 and c.takenAge < TakenTime
  if isThere or isGoing:
    let count = c.hand.len
    let left = ui.canvas.width / 2 - (float32(count) * (Wide + Gap) - Gap) / 2 * k
    let top = ui.canvas.height - (High + 22) * k
    let away = (High + 80) * k
    for i in 0..<count:
      let id = Wid(ord(Card0) + i)
      let side = float32(i) - float32(count - 1) / 2
      var box = rect(left + float32(i) * (Wide + Gap) * k, top, Wide * k, High * k)
      if isThere:
        if ui.touch(id, box) and c.age > 0.25:
          add ui.answer.asks, Ask(kind: TakeCard, item: c.hand.items[i])
        # Dealt from the middle, one after the other, each turning into place.
        let comes = if ui.isCalm: 0'f32 else: 1 - easeOut((c.age - float32(i) * 0.06) / DealTime)
        let lit = ui.lights(id)
        box.x -= side * 0.6 * box.w * comes
        box.y += away * comes - 12 * k * lit
        lean ui, box, (1 + 0.05 * lit) * (1 - 0.05 * ui.presses(id)), 0.35 * comes -
          (if ui.isCalm: 0'f32 else: 0.022 * lit)
        card ui, c.hand.items[i], box.x, box.y, i + 1
      elif i != c.taken and not ui.isCalm and c.takenAge < DropTime:
        let gone = c.takenAge / DropTime
        box.y += away * gone * gone
        lean ui, box, 1, (if i < c.taken: -0.3'f32 else: 0.3) * gone
        card ui, c.hand.items[i], box.x, box.y, i + 1
      ui.canvas.plain
    if isGoing:
      # Over the others.
      var box = rect(left + float32(c.taken) * (Wide + Gap) * k, top - 12 * k, Wide * k, High * k)
      ui.canvas.opacity = unit((TakenTime - c.takenAge) / 0.15)
      if not ui.isCalm:
        lean ui, box, 1, 0
        burst ui, box, c.takenAge
        lean ui, box, stamp(c.takenAge, 1.3, 0.12), -0.05
      card ui, c.hand.items[c.taken], box.x, box.y, c.taken + 1
      ui.canvas.opacity = 1
      ui.canvas.plain
