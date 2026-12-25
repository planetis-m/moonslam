## The score table: on Tab, and after the match.

import std/math
import kit/types
import ../../game/[defs, texts]
import ../widgets
import itemcard

type
  Shown = array[4, int32]

  Table* = object
    age: float32
    was: array[MaxHeroes, Shown]
    changedAt: array[MaxHeroes, array[4, float32]]

const
  Across: float32 = 860
  Tall: float32 = 396
  Places: array[4, float32] = [330, 416, 520, 640]
  Heads: array[4, string] = ["Crabs", "Slams", "Knock-outs", "Knocked out"]
  Items0: float32 = 728
  ItemStep: float32 = 28

func shown(r: Row): Shown = [r.score.crabs, r.score.slams, r.score.kills, r.score.deaths]

proc reset*(t: var Table) = t = Table()

proc row(t: var Table; ui: var Ui; s: Scene; i: int; x, y: float32) =
  let k = ui.k
  let r = s.rows[i]
  let color = s.colorOf(r.team)
  let isMine = r.seat == int8(s.me)
  let isOut = r.outFor > 0
  let ink = if isOut: Shade else: Paper
  let weight = if isMine: Heavy else: Medium
  let long = ui.canvas.wide(r.name, Named * k, weight)
  let face = vec2(x + 34 * k, y)
  let left = x + 68 * k
  if isMine:
    ui.canvas.stroke(vec2(left, y + 15 * k), vec2(left + long, y + 15 * k), 4 * k, color, 71, 1.6)
  ui.canvas.faceDisc(r.hero, face, 17 * k, color, 2.4 * k)
  if isOut:
    ui.canvas.disc(face, 17 * k, Night.fade(0.7))
    ui.canvas.number(int(ceil(r.outFor)), face.x, face.y, 15 * k, Paper, Center)
  ui.canvas.text(r.name, left, y - (if isMine: k else: 0'f32), Named * k, ink, Left, weight)
  var after = left + long + 10 * k
  if r.isBest:
    ui.canvas.icon(Star, vec2(after + 8 * k, y - k), 18 * k, Brass)
    after += 26 * k
  if r.name != HeroTexts[r.hero].name and after < x + 230 * k:
    ui.canvas.text(HeroTexts[r.hero].name, after, y, Tiny * k, Shade, Left, Book)
  let numbers = r.shown
  let seat = int(r.seat)
  for n in 0..3:
    if numbers[n] != t.was[seat][n]:
      # Not all at once when the table opens.
      if t.age > 0.1: t.changedAt[seat][n] = ui.now
      t.was[seat][n] = numbers[n]
    let at = x + Places[n] * k
    if t.changedAt[seat][n] > 0 and not ui.isCalm:
      ui.canvas.about(at, y, stamp(ui.now - t.changedAt[seat][n], 1.25))
    ui.canvas.number(int(numbers[n]), at, y, 16 * k, if numbers[n] == 0: Shade.fade(0.75) else: ink,
      Center)
    plain ui.canvas
  for n in 0..<r.items.len:
    ui.sign(r.items.items[n], vec2(x + (Items0 + float32(n) * ItemStep) * k, y), 12 * k)

proc draw*(t: var Table; ui: var Ui; s: Scene; middle: float32) =
  ## `middle` of the panel, from the window's left.
  let k = ui.k
  t.age += ui.dt
  let most = max(0'f32, ui.canvas.width - (Across + 12) * k)
  let x = clamp(floor(middle - Across / 2 * k), 0'f32, most)
  let y = floor((ui.canvas.height - Tall * k) * 0.46)
  ui.canvas.opacity = if ui.isCalm: 1'f32 else: unit(t.age / 0.08)
  ui.canvas.panel(rect(x, y, Across * k, Tall * k), Night.fade(OnTable), k)
  let head = y + 26 * k
  for n in 0..3:
    ui.canvas.text(Heads[n], x + Places[n] * k, head, Tiny * k, Shade, Center, Book)
  ui.canvas.text("Cards", x + (Items0 - 12) * k, head, Tiny * k, Shade, Left, Book)
  ui.canvas.stroke(vec2(x + k, y + 52 * k), vec2(x + k, y + 192 * k), 12 * k, Ours, 91, 0.9)
  ui.canvas.stroke(vec2(x + k, y + 230 * k), vec2(x + k, y + 370 * k), 12 * k, Theirs, 97, 0.9)
  ui.canvas.line(vec2(x + 20 * k, y + 211 * k), vec2(x + (Across - 20) * k, y + 211 * k),
    Shade.fade(0.45), 1.6 * k)
  var pointed = Soup
  var under = vec2(-1, -1)    # where that item is, if any is pointed at
  for i in 0..<MaxHeroes:
    if s.rows[i].seat >= 0:
      let isTheirs = i >= MaxHeroes div 2
      let at = y + (if isTheirs: 252'f32 + float32(i - 3) * 48 else: 74'f32 + float32(i) * 48) * k
      t.row(ui, s, i, x, at)
      for n in 0..<s.rows[i].items.len:
        let px = x + (Items0 + float32(n) * ItemStep) * k
        if ui.hovers(rect(px - 14 * k, at - 14 * k, 28 * k, 28 * k)):
          pointed = s.rows[i].items.items[n]
          under = vec2(px, at)
  ui.canvas.opacity = 1
  if under.x >= 0:
    ui.card(pointed, clamp(under.x - Wide / 2 * k, 12 * k, ui.canvas.width - (Wide + 12) * k),
      min(under.y + 46 * k, ui.canvas.height - (High + 12) * k))
