## An item's card: on `cards`, and where one is pointed at. Its picture comes
## from `tools/cards.txt`; the kind of item shows in its colour.

import kit/types
import ../../game/[defs, texts]
import ../widgets

const
  Wide*: float32 = 236
  High*: float32 = 296
  # The picture is larger than the card: somebody may stick out of it.
  Beside: float32 = 10
  Above: float32 = 30
  Below: float32 = 10
  Longest: float32 = 42       ## about half a long word

proc card*(ui: var Ui; item: ItemKind; x, y: float32; key = 0) =
  ## With the number of the key that takes it, or the item's sign.
  let k = ui.k
  card ui.canvas, item, rect(x - Beside * k, y - Above * k, (Wide + 2 * Beside) * k,
    (High + Above + Below) * k)
  let corner = vec2(x + 21 * k, y + 27 * k)
  if key > 0: number ui.canvas, key, corner.x, corner.y, 15 * k, Pen, Center
  else: icon ui.canvas, iconOf(item), corner, 18 * k, Pen
  let middle = x + Wide / 2 * k
  text ui.canvas, ItemTexts[item].name, middle, y + 211 * k, 25 * k, Pen, Center, Heavy
  var room = (Wide - 28) * k
  let long = ui.canvas.wide(ItemTexts[item].text, Regular * k)
  # Two lines of about the same length, if it takes two.
  if long > room: room = min(room, long / 2 + Longest * k)
  paragraph ui, ItemTexts[item].text, middle, y + 225 * k, Regular * k, room, Pen, Center, Medium

proc sign*(ui: var Ui; item: ItemKind; at: Vec2; r: float32; isReady = true) =
  ## A small one, in the colour of its kind.
  disc ui.canvas, at, r + 1.5 * ui.k, Night
  disc ui.canvas, at, r, if isReady: CardColors[Items[item].card] else: Rest
  icon ui.canvas, iconOf(item), at, 1.36 * r, if isReady: Paper else: Paper.fade(0.5)
