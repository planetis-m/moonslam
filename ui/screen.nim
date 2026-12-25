## The whole interface: reads one `Scene` and draws it into the renderer's flat
## layer, and answers what the player has asked for.

{.feature: "staticContracts".}

import std/paths
import kit/[input, types]
import ../core/screens
import ../game/defs
import ../gfx/renderer
import hud/play
import menu/[comic, ending, heroes, pages, title]
import painter, widgets

type
  Interface* = object
    ui: Ui
    painter: Painter
    play: Play
    heroes: HeroMenu
    pages: Pages
    screen: Screen
    page: Page
    depth: int                ## how many pages lay there
    pageAge: float32

const
  LeastWide: float32 = 760
  LeastHigh: float32 = 440

proc openUi*(art, drawings: Path): Interface {.raises.} =
  ## Without a renderer: it draws into `canvas` only.
  Interface(ui: Ui(canvas: openCanvas(art, drawings)))

proc openInterface*(r: var Renderer; art, drawings: Path): Interface {.raises.} =
  result = openUi(art, drawings)
  result.painter = openPainter(r, result.ui.canvas, art)

proc close*(i: var Interface) = close(i.painter)

func canvas*(i: Interface): lent Canvas = i.ui.canvas
  ## What the last frame has drawn.

proc drawPage(i: var Interface; s: Scene; page: Page) =
  # It comes in from the left, but for the heroes, whose row stands below, and
  # the comic, which covers all.
  if page notin {Page.Roster, How} and not i.ui.isCalm:
    i.ui.canvas.x = -(1 - easeOut(i.pageAge / PageTime)) * 0.4 * i.ui.canvas.width
  case page
  of Pause: i.ui.drawPause
  of Settings: i.pages.drawSettings(i.ui, s)
  of Credits: i.pages.drawCredits(i.ui)
  of How: i.ui.drawHow(s, i.pageAge)
  of Roster: i.heroes.drawHeroes(i.ui, s)
  i.ui.canvas.x = 0

proc drawStage(i: var Interface; s: Scene) =
  let isCovered = s.pages.len > 0
  case s.screen
  of Loading: drawLoading i.ui, s
  of Title:
    if not isCovered: drawTitle i.ui, s
  of Select:
    if not isCovered: i.heroes.drawSelect(i.ui, s)
  of Play: i.play.draw(i.ui, s, isCovered)
  of Verdict:
    if not isCovered: drawVerdict i.ui, s
  of Podium:
    if not isCovered:
      i.play.drawTable(i.ui, s, (96 * i.ui.u + s.width) / 2)
      drawPodium i.ui, s

proc escape(i: var Interface; s: Scene) =
  if s.pages.len > 0:
    ask i.ui, Close
    play i.ui, UiBack
  elif s.screen == Play: open i.ui, Pause
  elif s.screen == Select: ask i.ui, Leave

proc update*(i: var Interface; s: Scene; input: UiInput; answer: var Answer) =
  ## One frame, into `canvas`.
  i.ui.begin(s, input)
  if s.screen != i.screen:
    if s.screen == Play: i.play.reset
    i.screen = s.screen
  let depth = s.pages.len
  let page = if depth > 0: s.pages.items[depth - 1] else: Pause
  if depth != i.depth or page != i.page:
    i.pageAge = 0
    i.pages.top
    i.ui.closeField
    i.depth = depth
    i.page = page
  i.pageAge += s.dt
  if s.width < LeastWide or s.height < LeastHigh:
    i.ui.canvas.fill(rect(0, 0, s.width, s.height), Night)
    i.ui.paragraph("This window is too small to play in. Make it larger.", 24, 24, 17,
      s.width - 48, Paper)
  else:
    if i.ui.wentDown(Key.Escape) and not i.ui.isEditing: escape i, s
    i.ui.hasKeys = depth == 0 and s.screen != Play
    if i.ui.hasKeys and s.screen != Select: i.ui.moveFocus
    drawStage i, s
    if depth > 0:
      i.ui.hasKeys = true
      if page notin {Page.Roster, Credits}: i.ui.moveFocus
      i.drawPage(s, page)
      # Nothing below a page may be clicked.
      i.ui.answer.hasMouse = true
  i.ui.finish
  answer = i.ui.answer

proc draw*(i: var Interface; r: var Renderer; s: Scene; input: UiInput;
    answer: var Answer) {.raises.} =
  ## Between the renderer's `begin` and `finish`.
  i.update(s, input, answer)
  i.painter.show(r, i.ui.canvas)
