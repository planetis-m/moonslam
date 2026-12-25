## The display in play: all its parts, drawn from the back to the front.

{.feature: "staticContracts".}

import kit/types
import ../../game/[defs, state]
import ../widgets
import cards, corner, marks, news, strip, table

type
  Play* = object
    marks: Marks
    strip: Strip
    corner: Corner
    news: News
    cards: Cards
    table: Table

proc reset*(p: var Play) =
  ## For a new match.
  reset p.marks
  reset p.strip
  reset p.corner
  reset p.news
  reset p.cards
  reset p.table

proc show(p: var Play; ui: var Ui; s: Scene) =
  p.marks.draw(ui, s)
  drawInset ui, s
  if s.me != Nobody and not s.isSpectator and not (s.you.where == Sky and s.you.hand.len > 0):
    p.corner.draw(ui, s)
  if s.showsTable: p.table.draw(ui, s, ui.canvas.width / 2)
  else:
    reset p.table
    p.cards.draw(ui, s)
  p.strip.draw(ui, s)
  p.news.draw(ui, s, p.strip.low + 6 * ui.k)

proc draw*(p: var Play; ui: var Ui; s: Scene; isCovered: bool) =
  ## Under a page only the picture stays; what happens is still heard.
  for i in 0..<s.events.len:
    let e = s.events.items[i]
    p.marks.hear(s, e)
    p.cards.hear(s, e)
    p.news.hear(ui, s, e)
  if not isCovered: p.show(ui, s)

proc drawTable*(p: var Play; ui: var Ui; s: Scene; middle: float32) =
  ## On the podium.
  if s.showsTable: p.table.draw(ui, s, middle)
  else: reset p.table
