## The player's own corner, bottom left: health, items and the three abilities.

import std/math
import kit/types
import ../../core/ticks
import ../../game/[defs, texts]
import ../widgets
import itemcard

type
  Corner* = object
    late: float32 = -1        ## the health that trails behind the real one
    wasReady: array[Slot, bool]
    readyAt, press: array[Slot, float32]
    pointed: float32          ## seconds over the same thing

const
  Room: float32 = 30          ## to the window's edge
  Long: float32 = 252         ## of the health stroke
  Low: float32 = 0.25         ## share of health that is told by colour

proc reset*(c: var Corner) = c = Corner()

proc wedge(c: var Canvas; at: Vec2; r, share: float32) =
  ## Covers what is left of the time, clockwise up to the top.
  c.arc(at, 0, r, 1 - unit(share), 1, Night.fade(0.72))

proc ability(corner: var Corner; ui: var Ui; s: Scene; slot: Slot; x, y, r: float32) =
  let k = ui.k
  let left = s.you.left[slot]
  let again = s.you.recast[slot]
  let isReady = (left <= 0 or again > 0) and slot notin s.you.refused
  if isReady and not corner.wasReady[slot]:
    corner.readyAt[slot] = ui.now
    if ui.now > 0.5: play ui, UiReady
  corner.wasReady[slot] = isReady
  corner.press[slot].approach(if s.you.aiming == slot or s.you.waits == slot: 1'f32 else: 0'f32,
    ui.dt / PressTime)
  var zoom = 1 - 0.08 * corner.press[slot]
  if isReady and not ui.isCalm: zoom *= stamp(ui.now - corner.readyAt[slot], 1.08)
  let at = vec2(x, y)
  let icon = iconOf(s.bodies[int(s.me)].hero, slot)
  ui.canvas.disc(at, (r + 2.5 * k) * zoom, Night)
  if isReady:
    ui.canvas.disc(at, r * zoom, Paper)
    ui.canvas.icon(icon, at, r * 1.25 * zoom, Pen)
    # A second press is possible until the ring has closed.
    if again > 0:
      ui.canvas.arc(at, r - 4.5 * k, r, 0, unit(again / 4), Ours)
  else:
    ui.canvas.disc(at, r, Rest)
    ui.canvas.icon(icon, at, r * 1.25, Paper.fade(0.28))
    if left > 0:
      let share = left / max(s.you.cooldown[slot], left)
      ui.canvas.wedge(at, r, share)
      ui.canvas.arc(at, r - 3 * k, r - 0.6 * k, 0, 1 - share, Paper.fade(0.9))
      ui.canvas.number(int(ceil(left)), x, y, r * 0.62, Paper, Center)
  let key = s.keyOf(slot)
  let wide = max(25 * k, ui.canvas.wide(key, Tiny * k, Bold) + 12 * k)
  ui.canvas.fill(rect(x - wide / 2, y + r - 7 * k, wide, 21 * k), Night, 4 * k)
  ui.canvas.text(key, x, y + r + 3.5 * k, Tiny * k, Paper, Center, Bold)

proc health(corner: var Corner; ui: var Ui; s: Scene; x, y: float32) =
  let k = ui.k
  let b = s.bodies[int(s.me)]
  let share = if b.maxHp > 0: unit(b.hp / b.maxHp) else: 0
  if ui.isCalm or corner.late < 0: corner.late = share
  else: corner.late.follow(share, 6, ui.dt)
  let long = Long * k - 16 * k
  let left = x + 5 * k
  # Going up, the new part is shown ahead of the stroke; going down, behind it.
  let shown = min(corner.late, share)
  let ahead = max(corner.late, share)
  ui.canvas.stroke(vec2(x, y), vec2(x + Long * k, y), 27 * k, Night.fade(0.9), 41, 0.5)
  if ahead > shown + 0.005:
    ui.canvas.stroke(vec2(left, y), vec2(left + max(long * ahead, 4 * k), y), 19 * k,
      if share > corner.late: HealGreen else: Shade, 43, 0.35)
  if share > 0:
    ui.canvas.stroke(vec2(left, y), vec2(left + max(long * shown, 4 * k), y), 19 * k,
      if share < Low: Theirs else: Paper, 43, 0.35)
  if b.shield > 0 and b.maxHp > 0:
    ui.canvas.line(vec2(left, y + 8 * k), vec2(left + long * unit(b.shield / b.maxHp), y + 8 * k),
      Ours, 4 * k)
  # On a short stroke the number wouldn't fit any more.
  let isOn = shown > 0.24
  ui.canvas.number(int(ceil(b.hp)), if isOn: left + 10 * k else: left + long * shown + 18 * k, y,
    13.5 * k, if isOn: Pen else: Paper)

proc draw*(corner: var Corner; ui: var Ui; s: Scene) =
  let k = ui.k
  let hero = s.bodies[int(s.me)].hero
  let x = Room * k
  let low = ui.canvas.height - Room * k
  let hy = low - 118 * k
  corner.health(ui, s, x, hy)
  let places = [vec2(0, 0), vec2(x + 34 * k, low - 46 * k), vec2(x + 118 * k, low - 46 * k),
    vec2(x + 210 * k, low - 52 * k)]
  var title = ""
  var text = ""
  for slot in Slot.Q..Slot.R:
    let r = (if slot == Slot.R: 40'f32 else: 33'f32) * k
    let at = places[ord(slot)]
    corner.ability(ui, s, slot, at.x, at.y, r)
    if ui.hovers(rect(at.x - r, at.y - r, r * 2, r * 2)):
      title = HeroTexts[hero].abilities[slot].name
      text = HeroTexts[hero].abilities[slot].text
  let iy = hy - 34 * k
  var pointed = -1            # one of the items
  for i in 0..<s.you.items.len:
    let item = s.you.items.items[i]
    let at = vec2(x + (16 + 38 * float32(i)) * k, iy)
    let left = s.you.itemLeft[i]
    ui.sign(item, at, 15.5 * k, isReady = left <= 0)
    if left > 0:
      ui.canvas.arc(at, 14.6 * k, 17 * k, 0,
        1 - unit(left / max(float32(Items[item].rest) / float32(TickRate), left)), Paper.fade(0.9))
    if ui.hovers(rect(at.x - 17 * k, at.y - 17 * k, 34 * k, 34 * k)):
      title = ItemTexts[item].name
      pointed = i
  if s.you.isCovered:
    let words = if s.you.isSpotted: "They see you" else: "Nobody sees you"
    let y = if s.you.items.len > 0: iy - 34 * k else: iy
    let long = ui.canvas.wide(words, Tiny * k, Bold)
    ui.canvas.stroke(vec2(x, y), vec2(x + long + 24 * k, y), 25 * k, Night.fade(InPlay), 45, 0.5)
    ui.canvas.text(words, x + 11 * k, y, Tiny * k, if s.you.isSpotted: Theirs else: Paper, Left,
      Bold)
  if len(title) > 0: corner.pointed += ui.dt
  else: corner.pointed = 0
  # Not at once: in a fight the mouse only passes.
  if corner.pointed > 0.35:
    if pointed >= 0: ui.card(s.you.items.items[pointed], x, iy - (High + 30) * k)
    else: ui.tip(title, text, x, iy - 24 * k, k)
