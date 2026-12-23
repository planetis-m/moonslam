## After the match: the verdict across the window, then the podium.

import std/math
import kit/[input, types]
import ../../game/texts
import ../[verdict, widgets]
import title

const
  BadgeAt: float32 = 0.8      ## seconds on the podium until the badge falls
  NoteAt: float32 = 0.62      ## seconds until what was missing is told
  NoteSize: float32 = 5.6

func missing(s: Scene): string =
  case s.windows[1]
  of 1: "One slam short."
  of 2: "Two slams short."
  else: "Our base is gone."

func hasWon(s: Scene): bool = s.winner == s.team

proc drawVerdict*(ui: var Ui; s: Scene) =
  ## In the upper third: below it the picture shows the core that fell.
  let u = ui.u
  let middle = s.width / 2
  let high = s.height * 0.2
  let y = s.height * 0.225
  let age = if ui.isCalm: Settled else: s.age
  if ui.isCalm: ui.canvas.opacity = unit(s.age / 0.12)
  ui.canvas.verdict s.hasWon, middle, y, high, age
  if not s.hasWon and age >= NoteAt:
    let text = s.missing
    let right = middle + 2 * high
    let left = right - ui.canvas.wide(text, NoteSize * u, Bold)
    let low = y + 0.66 * high + 5 * u
    let pull = easeOut((age - NoteAt) / NewsIn)
    ui.canvas.stroke(vec2(left - 4 * u, low), vec2(mix(left, right + 4 * u, pull), low), 9.5 * u,
      Night.fade(InPlay), 141, 0.5)
    if pull >= 1: ui.canvas.text(text, right, low, NoteSize * u, Paper, Right, Bold)
  ui.canvas.opacity = 1
  if s.age > 0.6 and (ui.input.down or ui.wentDown(Key.Return)): ui.ask SkipVerdict

func deedsOf(r: Row): tuple[count: int, one, many: string] =
  ## The best a player has done.
  if r.score.slams > 0: (int(r.score.slams), "slam", "slams")
  elif r.score.crabs > 0: (int(r.score.crabs), "crab", "crabs")
  elif r.score.kills > 0: (int(r.score.kills), "knock-out", "knock-outs")
  else: (0, "", "")

proc drawName(ui: var Ui; s: Scene; at: Vec2; r: Row) =
  let u = ui.u
  let y = at.y + 8 * u
  let deed = deedsOf(r)
  let words = if deed.count == 1: deed.one else: deed.many
  let isMine = r.seat == int8(s.me)
  let long = ui.canvas.wide(r.name, Large * u, Bold)
  let star = if r.isBest: 7 * u else: 0'f32
  let left = at.x - (long + star) / 2
  ui.canvas.stroke(vec2(left - 4 * u, y), vec2(left + long + star + 4 * u, y), 9.5 * u,
    Night.fade(InPlay), 151 + int(r.seat), 0.45)
  if r.isBest: ui.canvas.icon(Star, vec2(left + 2.4 * u, y - 0.2 * u), 5.6 * u, Brass)
  ui.canvas.text(r.name, left + star, y, Large * u, Paper, Left, if isMine: Heavy else: Bold)
  if deed.count > 0:
    let size = Normal * u
    let digits = numberWidth(deed.count, 0.72 * size)
    let wide = ui.canvas.wide(words, size) + digits + 1.6 * u
    let low = y + 9 * u
    let x = at.x - wide / 2
    ui.canvas.stroke(vec2(x - 3 * u, low), vec2(x + wide + 3 * u, low), 7 * u, Night.fade(InPlay),
      161 + int(r.seat), 0.45)
    ui.canvas.number(deed.count, x, low, 0.72 * size, Paper)
    ui.canvas.text(words, x + digits + 1.6 * u, low, size, Paper)
  if isMine and s.isFirstWin and s.age > BadgeAt:
    # The first win with a hero falls onto the name once.
    let fall = if ui.isCalm: 1'f32 else: unit((s.age - BadgeAt) / 0.25)
    let zoom = if ui.isCalm: 1'f32 else: stamp(s.age - BadgeAt - 0.25, 1.15)
    let badge = vec2(left - 9 * u, y - 60 * u * (1 - fall * fall))
    ui.canvas.disc(badge, 5.6 * u * zoom, Night)
    ui.canvas.disc(badge, 5 * u * zoom, Brass)
    ui.canvas.icon(markOf(r.hero), badge, 7 * u * zoom, Pen)
    if fall >= 1:
      const Text = "Your first win with "
      let name = HeroTexts[r.hero].name
      let size = Normal * u
      let wide = ui.canvas.wide(Text, size) + ui.canvas.wide(name, size, Bold)
      let low = y + 18 * u
      ui.canvas.stroke(vec2(at.x - wide / 2 - 3 * u, low), vec2(at.x + wide / 2 + 3 * u, low),
        7 * u, Night.fade(InPlay), 171, 0.45)
      ui.canvas.text(Text, at.x - wide / 2, low, size, Brass)
      ui.canvas.text(name, at.x + wide / 2, low, size, Brass, Right, Bold)

proc drawPodium*(ui: var Ui; s: Scene) =
  let u = ui.u
  let x = Margin * u
  for place in 0..2:
    if s.podiumSeats[place] >= 0 and not s.podium[place].isBehind and not s.showsTable:
      for i in 0..<s.rows.len:
        if s.rows[i].seat == s.podiumSeats[place]: ui.drawName(s, s.podium[place].at, s.rows[i])
  let come = if ui.isCalm: 1'f32 else: easeOut(s.age / PageTime)
  let wide = 96 * u
  ui.canvas.x = -wide * 1.1 * (1 - come)
  ui.canvas.wash(wide, Night.fade(InMenus), u)
  ui.canvas.verdict(s.hasWon, x + (if s.hasWon: 26'f32 else: 27.4'f32) * u, 21.5 * u, 15 * u,
    hasInk = false)
  if not s.hasWon: ui.canvas.text(s.missing, x, 36.5 * u, Normal * u, Shade)
  if ui.mainButton(Again, "Again", "Enter", rect(x - 4 * u, 43 * u, 80 * u, 14.5 * u)):
    ui.ask Again
  if ui.row(Roster, "Heroes", x, 68 * u): ui.open Roster
  if ui.row(Wid.Table, "Table", x, 77.5 * u, s.keys[Control.Table], isOn = s.showsTable):
    ui.ask ToggleTable
  if ui.row(Leave, "Leave", x, 87 * u): ui.ask Leave
  ui.canvas.x = 0
