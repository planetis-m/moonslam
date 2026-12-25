## Choosing a hero: what each can do at the left, all nine along the bottom.
## Used by hero select and by the title's page of heroes.

import std/math
import kit/[input, types]
import ../../game/[defs, texts]
import ../[portraits, widgets]
import title

type
  HeroMenu* = object
    lift: array[HeroKind, float32]
    counted: int

const
  Tile: float32 = 17
  TileStep: float32 = 19
  RowUp: float32 = 24         ## of the faces' tops from the window's lower edge

func rowTop(ui: Ui): float32 = ui.canvas.height - RowUp * ui.u

proc abilityRow(ui: var Ui; s: Scene; hero: HeroKind; slot: Slot; y: float32) =
  let u = ui.u
  let x = Margin * u
  let words = HeroTexts[hero].abilities[slot]
  ui.canvas.disc(vec2(x + 5.5 * u, y + 5.5 * u), 5.5 * u, Paper)
  ui.canvas.icon(iconOf(hero, slot), vec2(x + 5.5 * u, y + 5.5 * u), 7.4 * u, Pen)
  let key = s.keyOf(slot)
  let wide = ui.canvas.key(key, x + 15 * u, y + 2.4 * u, Small * u, Shade)
  ui.canvas.text(words.name, x + 18 * u + wide, y + 2.4 * u, Normal * u, Paper, Left, Bold)
  ui.paragraph(words.text, x + 15 * u, y + 6 * u, Small * u, 80 * u, Paper)

proc info(ui: var Ui; s: Scene; hero: HeroKind) =
  let u = ui.u
  let x = Margin * u
  let words = HeroTexts[hero]
  ui.canvas.wash(WashWide * u, Night.fade(InMenus), u)
  ui.canvas.text(words.name, x, 15 * u, Huge * u, Paper, Left, Heavy)
  if hero in s.golden:
    let long = ui.canvas.wide(words.name, Huge * u, Heavy)
    ui.canvas.icon(Star, vec2(x + long + 6 * u, 14.6 * u), 7 * u, Brass)
  ui.canvas.text(words.motto, x, 23 * u, Normal * u, Shade)
  var y = 29 * u
  y += ui.paragraph(words.ball, x, y, Normal * u, 92 * u, Paper) + 1.6 * u
  y += ui.paragraph(words.passive, x, y, Normal * u, 92 * u, Paper) + 3.5 * u
  for slot in Slot.Q..Slot.R:
    ui.abilityRow(s, hero, slot, y)
    y += 20.5 * u

proc tileOf(ui: Ui; hero: HeroKind): Rect =
  rect((Margin + float32(ord(hero)) * TileStep) * ui.u, ui.rowTop, Tile * ui.u, Tile * ui.u)

proc tiles(h: var HeroMenu; ui: var Ui; s: Scene; chosen: HeroKind; can: set[HeroKind];
    isFixed: bool): HeroKind =
  ## The row of faces; returns the one clicked, or `chosen`.
  let u = ui.u
  result = chosen
  ui.canvas.floorWash(ui.rowTop - 9 * u, Night.fade(InMenus), u)
  for hero in HeroKind:
    let id = Wid(ord(Tile0) + ord(hero))
    let box = ui.tileOf(hero)
    let isChosen = hero == chosen
    let isFree = hero in can or isChosen
    if ui.touch(id, box, isFree and not isFixed): result = hero
    let goal: float32 = if isChosen: 2 else: ui.lights(id)
    if ui.isCalm: h.lift[hero] = goal
    else: h.lift[hero].follow(goal, 20, ui.dt)
    let at = rect(box.x, box.y - h.lift[hero] * u, box.w, box.h)
    # The edge comes, and the frame turns upright, on the way from pointed at to chosen.
    let picked = max(0'f32, h.lift[hero] - 1)
    ui.canvas.framed(hero, at, picked * u, isFree = isFree, askew = 1 - picked)
    if hero in s.golden:
      let corner = vec2(at.x + at.w - 2 * u, at.y + 2.4 * u)
      ui.canvas.icon(Star, corner, 6.6 * u, Night)
      ui.canvas.icon(Star, corner, 4.4 * u, Brass)
  # Arrows go from face to face.
  if not isFixed and result == chosen:
    for i in 0..<ui.input.keys.len:
      let key = ui.input.keys.items[i]
      if key in {Key.Left, Key.Right}:
        const Last = ord(high(HeroKind))
        var next = ord(chosen)
        for tries in 0..Last:
          next = (next + (if key == Key.Left: Last else: 1)) mod (Last + 1)
          if result == chosen and HeroKind(next) in can and HeroKind(next) != chosen:
            result = HeroKind(next)

proc pointed(ui: Ui; otherwise: HeroKind): HeroKind =
  ## The hero whose face the mouse is on.
  result = otherwise
  for hero in HeroKind:
    if ui.hovers(ui.tileOf(hero)): result = hero

proc drawHeroes*(h: var HeroMenu; ui: var Ui; s: Scene) =
  ## The page over the title.
  let u = ui.u
  ui.info(s, ui.pointed(s.hero))
  let next = h.tiles(ui, s, s.hero, {low(HeroKind)..high(HeroKind)}, false)
  if next != s.hero: add ui.answer.asks, Ask(kind: ChooseHero, hero: next)
  if ui.mainButton(Back, "Done", "Enter",
      rect((Margin + 9 * TileStep + 6) * u, ui.rowTop + u, 62 * u, 14.5 * u)): ask ui, Close

proc team(ui: var Ui; s: Scene) =
  let u = ui.u
  let right = s.width - 14 * u
  var y = 26 * u
  for seat in 0..<MaxHeroes:
    let p = s.picks[seat]
    if not p.isHidden and len(p.name) > 0:
      let name = if seat == int(s.me): "You" else: p.name
      let doing = if p.hasHero: HeroTexts[p.hero].name else: "Choosing"
      let long = max(ui.canvas.wide(name, Normal * u, Bold), ui.canvas.wide(doing, Small * u))
      let at = vec2(right, y)
      ui.canvas.stroke(vec2(right - 4 * u, y), vec2(right - long - 14 * u, y), 12 * u,
        Night.fade(InPlay), 131 + seat, 0.4)
      if p.hasHero:
        ui.canvas.framed(p.hero, rect(at.x - 7 * u, at.y - 7 * u, 14 * u, 14 * u), 0.6 * u,
          if p.isLocked: Paper else: Ours)
      else:
        ui.canvas.disc(at, 7.6 * u, Night)
        ui.canvas.ring(at, 7 * u, 0.6 * u, Shade)
      ui.canvas.text(name, right - 11 * u, y - 2.3 * u, Normal * u, Paper, Right, Bold)
      ui.canvas.text(doing, right - 11 * u, y + 2.7 * u, Small * u, Shade, Right)
      y += 18 * u

func waitsFor(s: Scene): string =
  ## A person who hasn't locked a hero yet.
  result = ""
  for seat in 0..<MaxHeroes:
    if s.picks[seat].isHuman and not s.picks[seat].isLocked and seat != int(s.me):
      result = s.picks[seat].name

proc drawSelect*(h: var HeroMenu; ui: var Ui; s: Scene) =
  let u = ui.u
  var mine = Pick()
  if s.me != Nobody: mine = s.picks[int(s.me)]
  let chosen = if mine.hasHero: mine.hero else: s.hero
  ui.info(s, ui.pointed(chosen))
  team ui, s
  let next = h.tiles(ui, s, chosen, s.canPick, mine.isLocked)
  if next != chosen: add ui.answer.asks, Ask(kind: PickHero, hero: next)
  for seat in 0..<MaxHeroes:
    # Who has taken a face.
    let p = s.picks[seat]
    if p.hasHero and not p.isHidden and seat != int(s.me) and p.hero notin s.canPick:
      ui.canvas.text(p.name, (Margin + float32(ord(p.hero)) * TileStep + Tile / 2) * u,
        ui.rowTop + (Tile + 3) * u, Small * u, Shade, Center)
  let x = (Margin + 9 * TileStep + 4) * u
  let box = rect(x, ui.rowTop + u, 62 * u, 14.5 * u)
  if mine.isLocked:
    let name = s.waitsFor
    let y = box.y + box.h / 2
    ui.canvas.frame(rect(x, box.y, box.w, box.h), Paper, 0.6 * u)
    if len(name) == 0: ui.canvas.text("Here we go", x + 7 * u, y, Large * u, Paper, Left, Bold)
    else:
      ui.canvas.text("Waiting for", x + 7 * u, y - 2.6 * u, Small * u, Shade)
      ui.canvas.text(name, x + 7 * u, y + 2.6 * u, Normal * u, Paper, Left, Bold)
  elif ui.mainButton(Lock, "Play", "Enter", box):
    ask ui, Lock
    play ui, UiLock
  let seconds = int(ceil(max(0'f32, s.selectLeft)))
  ui.canvas.number(seconds, x + 74 * u, box.y + box.h / 2, 7 * u,
    if seconds <= 5: Paper else: Shade, Center)
  if seconds != h.counted and seconds in 1..3 and not mine.isLocked: play ui, UiCount
  h.counted = seconds
  if ui.row(Leave, "Leave", max(x + 88 * u, s.width - 30 * u),
      box.y + box.h / 2, size = Normal): ask ui, Leave
