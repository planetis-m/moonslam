## Plays the game as somebody would: keys and mouse go through the real window
## (SDL's offscreen one) and the real loop. Needs Vulkan. Keeps its profile in a
## folder of its own.

import std/[dirs, envvars, files, math, opt, paths, strutils, syncio]
from kit/input import Key
import kit/types
import kit/ffi/[sdl_core, sdl_video]
import ../checks
import ../../core/[points, pools, screens]
import ../../game/[defs, state]
import ../../picture/figures
import ../../match/match
import ../../ui/[canvas, scene, screen]
import ../../app/[controls, desk, flow, main, options, play, pointer, profile]

const
  FrameTime: float32 = 1'f32 / 60
  Home = "nimcache/tapp-home"

# What a hand does

proc sendKey(key: Key; isDown: bool) =
  var e = default(SDL_Event)
  e.key.`type` = if isDown: SDL_EVENT_KEY_DOWN else: SDL_EVENT_KEY_UP
  e.key.scancode = SDL_Scancode(ord(key))
  e.key.down = isDown
  check SDL_PushEvent(addr e)

proc sendWindow(kind: SDL_EventType) =
  var e = default(SDL_Event)
  e.`type` = uint32(kind)
  check SDL_PushEvent(addr e)

proc sendMouse(at: Vec2) =
  var e = default(SDL_Event)
  e.motion.`type` = SDL_EVENT_MOUSE_MOTION
  e.motion.x = at.x
  e.motion.y = at.y
  check SDL_PushEvent(addr e)

proc sendButton(at: Vec2; isDown: bool) =
  var e = default(SDL_Event)
  e.button.`type` = if isDown: SDL_EVENT_MOUSE_BUTTON_DOWN else: SDL_EVENT_MOUSE_BUTTON_UP
  e.button.button = 1
  e.button.down = isDown
  e.button.x = at.x
  e.button.y = at.y
  check SDL_PushEvent(addr e)

proc turns(p: var Program; count: int) {.raises.} =
  for i in 0..<count: turn p, FrameTime

proc tap(p: var Program; key: Key) {.raises.} =
  sendKey key, true
  turn p, FrameTime
  sendKey key, false
  turns p, 2

func placeOf(c: Canvas; text: string): Vec2 =
  ## Of the first that says it.
  result = Vec2(x: -1, y: -1)
  for i in 0..<len(c.commands):
    if c.commands[i].kind == Text and c.commands[i].text == text:
      return Vec2(x: c.commands[i].box.x + 4, y: c.commands[i].box.y)

proc click(p: var Program; at: Vec2) {.raises.} =
  sendMouse at
  turns p, 2
  sendButton at, true
  turn p, FrameTime
  sendButton at, false
  turns p, 2

proc click(p: var Program; text: string) {.raises.} =
  turns p, 40
  let at = p.ui.canvas.placeOf(text)
  check at.x >= 0, "nowhere: " & text
  click p, at

proc reaches(p: var Program; screen: Screen; seconds: int): bool {.raises.} =
  ## Whether it comes there in time. The window is minimized meanwhile: then
  ## nothing is drawn, and it goes fast.
  sendWindow SDL_EVENT_WINDOW_MINIMIZED
  var left = seconds * 60
  while p.game.flow.screen != screen and left > 0:
    turn p, FrameTime
    dec left
  sendWindow SDL_EVENT_WINDOW_RESTORED
  turns p, 3
  result = p.game.flow.screen == screen

func atPage(p: Program; page: Page): bool = p.game.scene.shows(page)

proc options(): Options =
  Options(seed: some(5'u32), fineness: some(Fineness.Fast))

proc open(o: Options): Program {.raises.} =
  result = openProgram(o)
  for kind in PointerKind: check result.pointer.cursors[kind] != nil
  check SDL_SetWindowSize(result.desk.window, 960, 600)
  turn result, FrameTime
  check len(result.ui.canvas.commands) > 0 # the first picture shows something
  var left = 30000
  while result.isLoading and left > 0:
    turn result, FrameTime
    SDL_Delay 1
    dec left
  check not result.isLoading

proc changeHeroes(p: var Program; kind: AskKind; times: int) {.raises.} =
  ## To and fro as fast as a player might: nobody is there twice, and nobody
  ## tumbles about as if knocked out. Digby is left out: his drill turns him over.
  const Heroes = [HeroKind.Thump, Halley, Thump, Newt, Thump,
    Khep]
  const Stays = [3, 9, 24, 45, 75, 110]
  for n in 0..<times:
    add p.game.answer.asks, Ask(kind: kind, hero: Heroes[n mod len(Heroes)])
    for i in 0..<Stays[(n div 3 + n) mod len(Stays)]:
      turn p, FrameTime
      var counts = default(array[FigureKind, int])
      var first = 0
      for k in 0..<len(p.picture.bodies.posed.figures):
        let body = p.picture.bodies.posed.figures[k].body
        if body <= Newt:
          inc counts[body]
          check counts[body] == 1, "twice there: " & $ord(body)
          # The way up of its hips.
          let up = p.picture.bodies.posed.bones[first].m[1]
          check up[1] > 0.3 * sqrt(up[0] * up[0] + up[1] * up[1] + up[2] * up[2]), "tumbles: " & $ord(body)
        first += p.picture.bodies.posed.figures[k].bones

# The menus

proc playMenus(p: var Program) {.raises.} =
  ## Every page by keys and by mouse.
  check p.game.flow.screen == Title
  let settings = p.game.settings
  click p, "Settings"
  check p.atPage(Settings)
  click p, "Mouse"
  check p.game.settings.scheme == Mouse
  click p, "Less"
  click p, "Good"
  check p.game.settings.isCalm and p.game.settings.fineness == Good
  click p, "Credits"
  check p.atPage(Credits)
  tap p, Key.Escape
  turns p, 40
  tap p, Key.Escape
  check p.game.flow.pages.len == 0
  add p.game.answer.asks, Ask(kind: AskKind.Change, settings: settings)
  click p, "How it works"
  check p.atPage(How)
  click p, "Back"
  check p.game.flow.pages.len == 0
  click p, "Heroes"
  check p.atPage(Roster)
  let first = p.game.scene.hero
  changeHeroes p, ChooseHero, 18
  add p.game.answer.asks, Ask(kind: ChooseHero, hero: first)
  turns p, 30
  tap p, Key.Right
  turns p, 30
  check p.game.scene.hero == Thump
  tap p, Key.Escape
  turns p, 30

# Matches

proc playGuided(p: var Program) {.raises.} =
  ## The first Play: the guided match, left and joined again.
  tap p, Key.Return
  check p.game.flow.screen == Play and p.game.scene.isGuided
  turns p, 60
  tap p, Key.Escape
  check p.atPage(Pause)
  let tick = p.game.match.tick
  turns p, 30
  check p.game.match.tick == tick
  click p, "Leave"
  check p.game.flow.screen == Title and p.game.flow.pages.len == 0
  turns p, 30
  tap p, Key.Return
  check p.game.flow.screen == Play and p.game.scene.isGuided, "it wasn't over"

proc playKeys(p: var Program) {.raises.} =
  ## Hero select and a match with every key.
  check p.game.flow.screen == Select
  turns p, 30
  tap p, Key.Right
  turns p, 20
  check p.game.match.seats[0].hero != p.game.scene.hero
  tap p, Key.Return
  check p.reaches(Play, 40)
  turns p, 30
  tap p, Key.Digit1
  check p.game.scene.you.items.len == 1
  check not p.atPage(Pause)
  # A click asks where to land; then to the ground.
  click p, vec2(500, 280)
  var left = 60 * 30
  while p.game.scene.you.where != Ground and left > 0:
    turn p, FrameTime
    dec left
  check left > 0
  sendKey Key.D, true
  turns p, 10
  check p.game.match.inputs[0].walk == Along
  sendKey Key.D, false
  turns p, 2
  check p.game.match.inputs[0].walk == Stand
  sendMouse vec2(700, 300)
  turns p, 2
  check p.pointer.kind == PointerKind.Ring
  for key in [Key.Q, Key.Space, Key.E]:
    tap p, key
    turns p, 50
  sendButton vec2(700, 300), true
  turns p, 60
  sendButton vec2(700, 300), false
  sendKey Key.Tab, true
  turns p, 10
  check p.game.scene.showsTable
  sendKey Key.Tab, false
  turns p, 2
  check not p.game.scene.showsTable
  # Held keys are let go when another window takes them.
  sendKey Key.D, true
  turns p, 5
  sendWindow SDL_EVENT_WINDOW_FOCUS_LOST
  turns p, 3
  check p.atPage(Pause) and p.game.controls.held == {}
  check p.pointer.kind == PointerKind.Arrow
  sendKey Key.D, false
  tap p, Key.Escape
  check p.game.flow.pages.len == 0
  # Another size: narrow, wide, small.
  for size in [vec2(700, 900), vec2(1600, 500), vec2(400, 300), vec2(960, 600)]:
    check SDL_SetWindowSize(p.desk.window, cint(size.x), cint(size.y))
    turns p, 5
    check p.desk.width == size.x and p.desk.height == size.y
    check p.game.scene.width == size.x

type Moment {.pure.} = enum
  ## When the match is paused.
  Sky, Walking, MoonDrops, MoonRolls, Slam, KnockedOut

func isNow(p: Program; moment: Moment): bool =
  let you = p.game.match.world.heroes[p.game.scene.me].where
  let moon = p.picture.fx.seen.moon.phase
  result = case moment
    of Moment.Sky: you == Where.Sky
    of Moment.Walking: you == Where.Ground
    of Moment.MoonDrops: moon == MoonPhase.Drop
    of Moment.MoonRolls: moon == MoonPhase.Play
    of Moment.Slam: moon == MoonPhase.Slam
    of Moment.KnockedOut: you == Where.Sky and p.game.match.world.tick > 60 * 30

proc pauseHere(p: var Program; moment: string) {.raises.} =
  ## Until it goes on, every frame shows the same, whatever the player does.
  const Times = [0.014'f32, 0.019, 0.016, 0.007] # as a real window gives them
  let settings = p.game.settings
  tap p, Key.Escape
  check p.atPage(Page.Pause)
  let bones = p.picture.bodies.posed.bones
  let eye = p.picture.fx.eye
  let now = p.picture.fx.now
  for frame in 0..<60:
    case frame
    of 10: sendMouse vec2(700, 200)
    of 20: add p.game.answer.asks, Ask(kind: AskKind.Open, page: Page.Settings)
    of 30:
      var other = settings
      other.fineness = Good
      other.isCalm = not settings.isCalm
      add p.game.answer.asks, Ask(kind: AskKind.Change, settings: other)
    of 40: sendWindow SDL_EVENT_WINDOW_FOCUS_LOST
    of 45: check SDL_SetWindowSize(p.desk.window, 700, 900)
    of 50: add p.game.answer.asks, Ask(kind: AskKind.Change, settings: settings)
    of 52: sendKey Key.F11, true
    of 54: sendKey Key.F11, false
    of 56: sendKey Key.F11, true
    of 57: sendKey Key.F11, false
    of 58: check SDL_SetWindowSize(p.desk.window, 960, 600)
    else: discard
    turn p, Times[frame mod 4]
    check p.picture.fx.now == now, moment
    check p.picture.fx.eye.aspect == p.desk.width / p.desk.height, moment
    check p.picture.fx.eye.at == eye.at and p.picture.fx.eye.back == eye.back, moment
    check len(p.picture.bodies.posed.bones) == len(bones), moment
    for b in 0..<len(bones):
      for i in 0..3:
        for k in 0..3: check p.picture.bodies.posed.bones[b].m[i][k] == bones[b].m[i][k], "a bone moves, " & moment
  tap p, Key.Escape
  tap p, Key.Escape
  check p.game.flow.pages.len == 0
  check p.picture.fx.now > now and p.picture.fx.now < now + 0.1

proc playPauses(p: var Program) {.raises.} =
  ## A match paused at moments when much moves.
  check p.game.flow.screen == Select
  changeHeroes p, PickHero, 9
  tap p, Key.Return
  check p.reaches(Play, 40)
  turns p, 30
  for moment in Moment:
    sendWindow SDL_EVENT_WINDOW_MINIMIZED
    if moment == Moment.Walking: sendKey Key.D, true
    var left = 60 * 60 * 5
    while not p.isNow(moment) and left > 0:
      if left mod 60 < 2: sendButton vec2(500, 280), left mod 60 == 1 # asks to land
      turn p, FrameTime
      dec left
    check left > 0, "never: " & $moment
    sendWindow SDL_EVENT_WINDOW_RESTORED
    turns p, 12
    pauseHere p, $moment
  sendKey Key.D, false

proc finish(p: var Program): int {.raises.} =
  ## Up to the podium. The memory that is then in use.
  let before = p.game.profile.matches
  check p.reaches(Verdict, 60 * 30), "no end"
  turns p, 60
  tap p, Key.Return
  check p.game.flow.screen == Podium
  turns p, 40
  tap p, Key.Tab
  check p.game.scene.showsTable
  tap p, Key.Tab
  check p.game.profile.matches == before + 1
  result = getOccupiedMem()

proc playEvening(p: var Program) {.raises.} =
  ## Three matches in a row, and the memory after each.
  playGuided p
  discard p.finish
  check p.game.profile.hasPlayed
  click p, "Again"
  playKeys p
  let second = p.finish
  click p, "Again"
  playPauses p
  let third = p.finish
  # Now and then a list of what is drawn grows for its fullest frame yet; the
  # largest step seen in six matches was 37 KB.
  check third <= second + 64 * 1024, "memory grows: " & $second & " to " & $third
  click p, "Leave"
  check p.game.flow.screen == Title

# Files

proc playWithoutFiles() {.raises.} =
  ## A missing file is an error, not a crash.
  let here = paths.getCurrentDir()
  setCurrentDir path"nimcache"
  var isRaised = false
  try:
    var p = openProgram(options())
    close p
  except: isRaised = true
  setCurrentDir here
  check isRaised

proc damageProfile() {.raises.} =
  let file = profileFile()
  for text in ["", "{", "[1, 2]", "{\"hero\": \"Nobody\"}", "\x00\xFF garbage"]:
    writeFile file, text
    let p = openProfile(file)
    check p.hero == Halley and not p.hasPlayed and p.settings.volume == 0.8, text
    check readFile($file & ".damaged") == text

proc quitAndKeep(p: var Program) {.raises.} =
  ## What was chosen is there the next time.
  var settings = p.game.settings
  settings.isCalm = true
  settings.fineness = Good
  settings.scheme = Mouse
  add p.game.answer.asks, Ask(kind: AskKind.Change, settings: settings)
  turns p, 30
  let hero = p.game.scene.hero
  click p, "Quit"
  turn p, FrameTime
  check p.desk.isClosed
  close p
  let kept = openProfile(profileFile())
  check kept.hasPlayed and kept.hero == hero and kept.settings.isCalm
  check kept.settings.fineness == Good and kept.settings.scheme == Mouse

proc testWindow*() {.raises.} =
  ## Whether there is a graphics card for it.
  putEnv "SDL_VIDEO_DRIVER", "offscreen"
  putEnv "SDL_AUDIO_DRIVER", "dummy"
  putEnv "XDG_DATA_HOME", $paths.getCurrentDir() & "/" & Home
  let file = profileFile()
  check ($file).contains(Home), "the profile can't be kept apart here"
  playWithoutFiles()
  damageProfile()
  var p = open(options())
  turns p, 30
  playMenus p
  playEvening p
  quitAndKeep p
  removeDir path(Home)
