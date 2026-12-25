## The program around the match without a window or a graphics card: the way
## through its stages, what is kept in the profile, the player's keys, and that
## watching a match doesn't change it.

import std/[opt, paths]
import kit/[input, types]
import ../checks
import ../../core/[points, pools, screens]
import ../../game/[defs, state]
import ../../gfx/[quality, renderer]
import ../../match/match
import ../../ui/scene
import ../../app/[controls, desk, flow, options, picture, play, profile]

const FrameTime: float32 = 1'f32 / 60

type
  Bench = object
    ## The program without what draws.
    g: Game
    p: Picture
    d: Desk
    r: Renderer

proc open(options: Options; seed: uint32 = 5): Bench =
  result = Bench(g: openGame(options, none[Path](), seed), p: newPicture(path"nowhere"),
    d: Desk(width: 1280, height: 720), r: Renderer())
  result.g.profile.hasPlayed = true
  start result.g, result.p, nil, result.d

proc frame(b: var Bench) =
  b.g.now += FrameTime
  b.g.flow.age += FrameTime
  obey b.g, b.p, nil, b.d
  simulate b.g, b.p, nil, b.d, FrameTime
  showProgram b.g, b.d, FrameTime, 1
  show b.g, b.p, b.r, FrameTime, Coarse
  b.g.scene.events.len = 0

proc frames(b: var Bench; count: int) =
  for i in 0..<count: frame b

proc ask(b: var Bench; ask: Ask) =
  add b.g.answer.asks, ask
  frame b

proc play(b: var Bench) =
  ## From the title into a match.
  ask b, Ask(kind: Play)
  ask b, Ask(kind: Lock)
  while b.g.flow.screen == Select: frame b

# The profile

proc testProfile() =
  check cleaned("  Ada  ") == "Ada"
  check len(cleaned("abcdefghijklmnopqrstuvwxyz")) == MaxName
  check len(cleaned("ééééééééééééééééééé")) == 2 * MaxName
  var p = Profile(name: "Ada", hero: Mira, step: 3)
  p.settings.volume = 0.25
  p.settings.scheme = Mouse
  incl p.learnt, Hit
  check p.finished(Mira, true, false) and not p.finished(Mira, true, false)
  check p.step == 5 and p.matches == 2
  check not p.finished(Nox, false, true) and p.step == 5 # the guided match doesn't count
  var isRead = false
  try:
    let q = profileFrom(p.toText)
    isRead = q.name == "Ada" and q.hero == Mira and q.golden == {Mira} and
      q.learnt == {Lesson.Hit} and q.settings.volume == 0.25 and q.settings.scheme == Mouse and q.step == 5
  except: discard
  check isRead
  var isRefused = false
  try: discard profileFrom("{ not json")
  except: isRefused = true
  check isRefused

proc testCommandLineStaysOut() =
  ## `--hero` and `--quality` hold for one run.
  var b = open(Options(hero: some(Nox), fineness: some(Fineness.Fast)))
  frame b
  check b.g.scene.hero == Nox and b.g.settings.fineness == Fast
  check b.g.profile.hero == Halley
  var settings = b.g.scene.settings
  settings.volume = 0.1
  ask b, Ask(kind: Change, settings: settings)
  check b.g.profile.settings.volume == 0.1
  check b.g.profile.settings.fineness == Automatic
  settings.fineness = Best          # now it is the player's choice
  ask b, Ask(kind: Change, settings: settings)
  check b.g.profile.settings.fineness == Best
  ask b, Ask(kind: ChooseHero, hero: Mira)
  check b.g.profile.hero == Mira and b.g.scene.hero == Mira

# The stages

proc testStages() =
  var b = open(Options())
  frames b, 30
  check b.g.flow.screen == Title
  ask b, Ask(kind: Open, page: How)
  check b.g.scene.pages.len == 1
  ask b, Ask(kind: Close)
  ask b, Ask(kind: Play)
  check b.g.flow.screen == Select
  # Nothing is asked twice, even if the interface isn't drawn.
  frames b, 10
  check b.g.match.tick >= 9 and b.g.answer.asks.len == 0
  ask b, Ask(kind: PickHero, hero: Thump)
  frame b
  check b.g.scene.picks[0].hero == Thump and not b.g.scene.picks[0].isLocked
  check b.g.scene.picks[5].isHidden
  ask b, Ask(kind: Lock)
  var waited = 0
  while b.g.flow.screen == Select and waited < 60 * 30:
    frame b
    inc waited
  check b.g.flow.screen == Play and b.g.match.world.heroes[0].kind == Thump
  # A page stops the match, and so does losing the keys.
  ask b, Ask(kind: Open, page: Pause)
  let tick = b.g.match.world.tick
  frames b, 20
  check b.g.match.world.tick == tick
  ask b, Ask(kind: Close)
  loseKeys b.g
  check b.g.flow.isPaused
  ask b, Ask(kind: Close)
  # The player stands still for the rest of it.
  waited = 0
  while b.g.flow.screen == Play and waited < 60 * 60 * 25:
    frame b
    inc waited
  check b.g.flow.screen == Verdict and b.g.profile.matches == 1
  check b.g.scene.winner in 0'i8..1'i8
  frames b, 60 * 8
  check b.g.flow.screen == Podium
  check b.g.scene.podiumSeats[1] == 0
  for i in 0..2:
    check not b.g.scene.podium[i].isBehind
    check b.g.scene.podium[i].at.x > 400 and b.g.scene.podium[i].at.x < 1230
    check b.g.scene.podium[i].at.y > 200 and b.g.scene.podium[i].at.y < 700
  ask b, Ask(kind: ToggleTable)
  check b.g.scene.showsTable
  add b.g.input.keys, Key.Tab
  readKeys b.g
  check not b.g.scene.showsTable
  ask b, Ask(kind: Again)
  check b.g.flow.screen == Select
  ask b, Ask(kind: Leave)
  check b.g.flow.screen == Title
  ask b, Ask(kind: Quit)
  frame b
  check b.d.isClosed

proc testPlayer() =
  var b = open(Options())
  play b
  frames b, 30
  check b.g.scene.you.where == Sky and b.g.scene.you.hand.len == HandSize
  let card = b.g.scene.you.hand.items[1]
  let settings = b.g.settings
  press b.g.controls, Key.Digit2, b.g.now, settings
  release b.g.controls, Key.Digit2, b.g.now, settings
  frames b, 2
  check b.g.scene.you.items.len == 1 and b.g.scene.you.items.items[0] == card
  while b.g.match.world.heroes[0].where != Ground: frame b
  let start = b.g.match.world.units[0].p
  press b.g.controls, Key.D, b.g.now, settings
  frames b, 40
  check b.g.match.world.units[0].p.x > start.x + 2
  release b.g.controls, Key.D, b.g.now, settings
  frames b, 20
  # A tap between two ticks still counts.
  let press = b.g.match.world.heroes[0].press[Slot.Q]
  press b.g.controls, Key.Q, b.g.now, settings
  release b.g.controls, Key.Q, b.g.now, settings
  frames b, 30
  check b.g.match.world.heroes[0].press[Slot.Q] != press
  # What is held shows where it goes, and another key changes the mind.
  press b.g.controls, Key.R, b.g.now, settings
  frames b, 20
  check b.g.scene.you.aiming == R
  press b.g.controls, MouseButton.Left, b.g.now, settings
  release b.g.controls, MouseButton.Left, b.g.now, settings
  release b.g.controls, Key.R, b.g.now, settings
  frame b
  check b.g.scene.you.aiming == Basic and b.g.controls.casts.len == 0

proc testAdviceIsTrue() =
  ## In every frame of a match's first minutes, whatever turns.
  var b = open(Options(hero: some(Halley)), 3)
  play b
  var told: set[Todo] = {}
  for i in 1..60 * 150:
    frame b
    let s = b.g.scene
    incl told, s.todo
    case s.todo
    of StopMoon: check s.ball.phase == MoonPhase.Play and s.ball.goal == s.team
    of HitMoon: check s.ball.phase == MoonPhase.Play and s.ball.goal != s.team
    of BeatCrab, WinCrabBack, MoonComes: check s.ball.phase != MoonPhase.Play
    of Todo.Nothing, WakeMoon: discard
    if s.lesson == JumpOnMoon: check s.ball.phase == MoonPhase.Play and not s.ball.isHidden
  check {StopMoon, HitMoon, BeatCrab} <= told

proc testLeaveBots() =
  var b = open(Options(bots: true))
  ask b, Ask(kind: Leave)
  check b.d.isClosed and b.g.flow.screen == Play

proc testSameMatch() =
  ## The picture and the interface only look on.
  var b = open(Options(bots: true), 11)
  var alone = newMatch(MatchSetup(seed: 12, selectFor: 0))
  while b.g.match.tick < 60 * 120: frame b
  while alone.tick < b.g.match.tick:
    decide alone
    stepMatch alone
  check alone.phase == b.g.match.phase and alone.world.tick == b.g.match.world.tick
  for u in 0..<MaxUnits:
    check alone.world.units[u].p == b.g.match.world.units[u].p
    check alone.world.units[u].hp == b.g.match.world.units[u].hp

proc testNothingAllocated() =
  ## Two minutes of play, after as long to reach what lists grow to.
  var b = open(Options(bots: true), 3)
  frames b, 60 * 120
  let before = getOccupiedMem()
  frames b, 60 * 120
  check getOccupiedMem() == before, $before & " to " & $getOccupiedMem()

proc testGame*() =
  testProfile()
  testCommandLineStaysOut()
  testStages()
  testPlayer()
  testAdviceIsTrue()
  testLeaveBots()
  testSameMatch()
  testNothingAllocated()
