## The title, and the page before it, while the game loads.

import kit/types
import ../../game/texts
import ../[logo, portraits, widgets]

const
  Margin*: float32 = 12         ## where all menus begin, in units
  WashWide*: float32 = 118
  LogoTop: float32 = 11
  LogoWide: float32 = 98
  LineAt: float32 = 65        ## the line of text under the logo
  HowToWin = "Hit the moon into THEIR base. Three slams win."

proc drawLoading*(ui: var Ui; s: Scene) =
  let u = ui.u
  ui.canvas.fill(rect(0, 0, s.width, s.height), Night)
  ui.canvas.logo(Margin * u, LogoTop * u, LogoWide * u, s.loaded, 0)
  ui.canvas.text(LoadingTexts[s.loadingText], Margin * u, LineAt * u, Normal * u, Paper)

proc drawTitle*(ui: var Ui; s: Scene) =
  let u = ui.u
  let x = Margin * u
  let isSmall = s.width < 960 or s.height < 590
  let step = (if isSmall: 8'f32 else: 9.5'f32) * u
  ui.canvas.wash(WashWide * u, Night.fade(InMenus), u)
  ui.canvas.logo(x, LogoTop * u, LogoWide * u, age = if ui.isCalm: Landed else: s.age)
  if not isSmall: ui.canvas.text(HowToWin, x, LineAt * u, Normal * u, Paper)
  let isReady = s.loaded >= 1
  if ui.mainButton(Play, if isReady: "Play" else: LoadingTexts[s.loadingText], "Enter",
      rect(x - 4 * u, (if isSmall: 60'f32 else: 76.8'f32) * u, 84 * u, 14.5 * u), isReady,
      s.loaded): ask ui, Play
  var y = (if isSmall: 84'f32 else: 101'f32) * u
  if ui.row(Roster, "Heroes", x, y): open ui, Roster
  let face = vec2(x + 32 * u, y)
  ui.canvas.framed(s.hero, rect(face.x - 4.4 * u, face.y - 4.4 * u, 8.8 * u, 8.8 * u), 0.4 * u)
  ui.canvas.text(HeroTexts[s.hero].name, face.x + 7.5 * u, y, Normal * u, Paper)
  if s.hero in s.golden:
    let long = ui.canvas.wide(HeroTexts[s.hero].name, Normal * u)
    ui.canvas.icon(Star, vec2(face.x + 11 * u + long, y - 0.2 * u), 4.6 * u, Brass)
  y += step
  if ui.row(How, "How it works", x, y): open ui, How
  y += step
  if ui.row(Settings, "Settings", x, y): open ui, Settings
  y += step
  if ui.row(Quit, "Quit", x, y): ask ui, Quit
