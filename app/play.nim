## What the program is doing, apart from its window and card: the match, the
## player's hand in it, the screen it is on, and the answers to the interface.

import std/[opt, paths]
from kit/input import Key
import kit/types
import ../core/[points, pools, screens, ticks]
import ../game/[defs, state, texts, turn]
import ../gfx/[quality, renderer]
import ../match/[match, tutorial]
import ../ui/[scene, widgets]
import aim, controls, corewatch, desk, ear, flow, leads, lessons, options, picture, porch, profile,
  shown

type
  Game* = object
    options*: Options
    profile*: Profile
    file*: Opt[Path]          ## where the profile is kept; none keeps nothing
    settings*: Settings       ## the profile's, or for this run the command line's
    hero: HeroKind            ## likewise
    flow*: Flow
    match*: Match
    me: MaybeUnit                ## the player's seat, or `Nobody`
    isFirst: bool             ## the guided match
    isCoached: bool           ## one with advice
    controls*: Controls
    input*: UiInput
    scene*: Scene
    answer*: Answer
    seed: uint32
    unspent: float32          ## ticks that haven't been simulated yet, below 1
    now*: float32
    hand: Hand
    lessons: Lessons
    guides: Guides
    inset*: CoreWatch
    stand: Stand
    heights: array[HeroKind, float32]

const
  Player: MaybeUnit = 0
  MostTicks = 6               ## in a frame; after a longer one the match falls behind
  VerdictFor: float32 = 7     ## then comes the podium, or with bots the next match
  CoachedMatches = 3
  InsetWide: float32 = 300    ## the small picture of a core, in zoomed points
  InsetHigh: float32 = 188
  InsetAside: float32 = 20
  FootRoom: float32 = 34      ## what the interface covers, in its units
  NameRoom: float32 = 30
  TitleWide: float32 = 118
  PodiumWide: float32 = 101  ## and a little air

func aspect(d: Desk): float32 = d.width / d.height

func isInMatch(g: Game): bool = g.flow.screen in {Screen.Play, Verdict}
  ## Whether the picture shows the match rather than the quiet stadium.

func isPlayed(g: Game): bool = g.me != Nobody

proc keep(g: Game) =
  let file = g.file
  case file
  of Some(at): save g.profile, at
  of None(): discard

proc showProfile(g: var Game) =
  ## What seldom changes in the scene.
  g.scene.settings = g.settings
  g.scene.name = g.profile.name
  g.scene.hero = g.hero
  g.scene.golden = g.profile.golden
  g.scene.keys = keyNames(g.settings.scheme)

proc openGame*(options: Options; file: Opt[Path]; seed: uint32): Game =
  ## Loading.
  result = Game(options: options, file: file, seed: seed, me: Nobody,
    match: newMatch(MatchSetup()))
  case file
  of Some(at): result.profile = openProfile(at)
  of None(): discard
  result.settings = result.profile.settings
  result.settings.fineness = options.fineness.get(result.settings.fineness)
  result.hero = options.hero.get(result.profile.hero)
  result.heights = heights()
  result.scene.loadingText = int(seed mod uint32(len(LoadingTexts)))
  showProfile result

# From screen to screen

proc enter(g: var Game; ear: nil Ear; screen: Screen) =
  enter g.flow, screen
  drop g.controls
  forget g.controls
  if ear != nil: show ear, screen

proc quieten(g: var Game; p: Picture; d: Desk; loser: int8) =
  ## The stadium without a match; the core of `loser` is gone.
  restart p, Nobody, NoTeam, d.aspect, g.seed
  takeNobody p, loser

proc goTitle(g: var Game; p: Picture; ear: nil Ear; d: Desk) =
  quieten g, p, d, NoTeam
  enter g, ear, Title

proc beginPlay(g: var Game; p: Picture; ear: nil Ear; d: Desk) =
  ## The heroes are chosen.
  restart p, g.me, (if g.isPlayed: teamOf(int(g.me)) else: NoTeam), d.aspect, g.seed
  dry p
  g.hand = Hand()
  g.guides = Guides()
  g.inset = CoreWatch()
  g.lessons = Lessons(learnt: g.profile.learnt)
  g.scene.events.len = 0
  enter g, ear, Play

proc beginMatch(g: var Game; p: Picture; ear: nil Ear; d: Desk; isFirst = false) =
  ## With bots at once, or first the hero select; `isFirst`: the guided match.
  g.seed += 1
  g.unspent = 0
  g.isFirst = isFirst
  g.isCoached = g.isFirst or (g.profile.matches < CoachedMatches and not g.options.bots)
  g.me = if g.options.bots: Nobody else: Player
  let name = if len(g.profile.name) > 0: g.profile.name else: "You"
  if g.isFirst: g.match = newMatch(tutorialSetup(g.seed, name))
  else:
    var setup = MatchSetup(seed: g.seed, botSkill: if g.isPlayed: g.profile.botSkill else: 1)
    if g.isPlayed: setup.seats[Player] = SeatSetup(name: name, isHuman: true, hero: g.hero)
    else:
      setup.selectFor = 0
      if g.options.hero.isSome: setup.seats[Player] = SeatSetup(hasHero: true, hero: g.hero)
    g.match = newMatch(setup)
  if g.isPlayed and not g.isFirst:
    quieten g, p, d, NoTeam
    pick g.match, int(Player), g.hero
    enter g, ear, Select
  else: beginPlay g, p, ear, d

proc start*(g: var Game; p: Picture; ear: nil Ear; d: Desk) =
  ## Everything is loaded.
  if g.options.bots: beginMatch g, p, ear, d
  else: goTitle g, p, ear, d

proc finishMatch(g: var Game; ear: nil Ear) =
  let hasWon = g.isPlayed and g.match.world.winner == g.scene.team
  g.scene.isFirstWin = false
  if g.isPlayed:
    g.profile.learnt = g.lessons.learnt
    g.scene.isFirstWin = g.profile.finished(g.match.world.heroes[g.me].kind, hasWon, g.isFirst)
    keep g
  enter g, ear, Verdict

proc goPodium(g: var Game; p: Picture; ear: nil Ear; d: Desk) =
  let winner = g.match.world.winner
  var heroes = default(array[MaxHeroes, HeroKind])
  for h in 0..<MaxHeroes: heroes[h] = g.match.world.heroes[h].kind
  openPodium g.stand, heroes, g.me, g.scene.team, winner == g.scene.team
  g.scene.podiumSeats = g.stand.seats
  g.scene.showsTable = false
  quieten g, p, d, 1 - winner
  enter g, ear, Podium

# What the interface asks

proc change(g: var Game; settings: Settings) =
  let was = g.profile.settings.fineness
  let isForThisRun = settings.fineness == g.settings.fineness
  g.settings = settings
  g.profile.settings = settings
  # What the command line said isn't the player's choice.
  if isForThisRun: g.profile.settings.fineness = was
  drop g.controls
  keep g

proc takeCard(g: var Game; item: ItemKind) =
  if g.isPlayed and g.flow.screen == Play: takeItem g.match.world, asHero(g.me), item

proc obey*(g: var Game; p: Picture; ear: nil Ear; d: var Desk) =
  ## Carries out the last frame's answer.
  let count = g.answer.asks.len
  for i in 0..<count:
    let ask = g.answer.asks.items[i]
    case ask.kind
    of Play: beginMatch g, p, ear, d, isFirst = not g.profile.hasPlayed
    of Again: beginMatch g, p, ear, d
    of Leave:
      if g.isInMatch and g.isPlayed:
        g.profile.learnt = g.lessons.learnt
        keep g
      if g.options.bots: d.isClosed = true # the title is for players
      else: goTitle g, p, ear, d
    of Quit: d.isClosed = true
    of Open:
      open g.flow, ask.page
      drop g.controls
    of Close: close g.flow
    of PickHero:
      if g.flow.screen == Select and g.match.pick(int(Player), ask.hero) and ear != nil:
        introduce ear, ask.hero
    of Lock:
      if g.flow.screen == Select: lock g.match, int(Player)
    of ChooseHero:
      g.hero = ask.hero
      g.profile.hero = ask.hero
      if ear != nil: introduce ear, ask.hero
      keep g
    of TakeCard: takeCard g, ask.item
    of SkipVerdict:
      if g.flow.screen == Verdict: goPodium g, p, ear, d
    of ToggleTable: g.scene.showsTable = not g.scene.showsTable
    of Change: change g, ask.settings
    of Rename:
      g.profile.name = cleaned(ask.name)
      keep g
  g.answer.asks.len = 0       # it stays as it is while the window is hidden
  if count > 0: showProfile g
  setTyping d, g.answer.isTyping

proc readKeys*(g: var Game) =
  ## Those that work without a match.
  if g.flow.screen == Podium and g.flow.pages.len == 0:
    for i in 0..<g.input.keys.len:
      let key = g.input.keys.items[i]
      if key == Key.Tab and key notin g.input.repeats:
        g.scene.showsTable = not g.scene.showsTable

proc loseKeys*(g: var Game) =
  ## Another window has them: a match waits.
  drop g.controls
  if g.flow.isPlaying and g.isPlayed: open g.flow, Pause

# Ticks

proc useKeys(g: var Game) =
  ## Those that aren't the hero's.
  let hand = g.match.world.heroes[g.me].hand
  var chosen = -1
  if Card1 in g.controls.taps or Confirm in g.controls.taps: chosen = 0
  if Card2 in g.controls.taps: chosen = 1
  if Card3 in g.controls.taps: chosen = 2
  if chosen >= 0 and chosen < hand.len: takeCard g, hand.items[chosen]
  if Attack in g.controls.taps and g.match.world.heroes[g.me].where == Sky:
    askLanding g.hand

proc hear(g: var Game; p: Picture; ear: nil Ear) =
  ## What the tick has brought.
  if ear != nil: hear ear, p.views, p.fx[]
  hear g.scene, p.views.now.events
  if g.isPlayed:
    hear g.lessons, p.views.now.events, g.match.world, asHero(g.me), p.fx.now
    if not g.profile.hasPlayed:
      for i in 0..<p.views.now.events.len:
        if p.views.now.events.items[i].kind == CoreSlammed:
          g.profile.hasPlayed = true
          keep g

proc tick(g: var Game; p: Picture; ear: nil Ear; d: Desk) =
  let isPlaying = g.flow.screen == Play
  if isPlaying and g.isPlayed:
    useKeys g
    let helps = not g.guides.isLeading
    g.match.inputs[g.me] = g.hand.inputFor(g.match.world, p.fx[], g.me, g.controls, helps)
    if g.match.tutorial.chapter in {Waiting, Asleep}:
      # The first blow can't miss.
      g.match.inputs[g.me].aim = g.match.world.units[MoonPlace].p
  forget g.controls
  decide g.match
  stepMatch g.match
  if g.flow.screen == Select and g.match.phase != Select:
    beginPlay g, p, ear, d
  if g.isInMatch:
    take p, g.match.world, g.me, if g.isPlayed: teamOf(int(g.me)) else: NoTeam
    hear g, p, ear
  if isPlaying and g.match.phase == Over: finishMatch g, ear

proc simulate*(g: var Game; p: Picture; ear: nil Ear; d: Desk; dt: float32) =
  if g.flow.screen in {Screen.Select, Play, Verdict} and not g.flow.isPaused:
    g.unspent += dt * float32(TickRate)
    var count = int(g.unspent)
    g.unspent -= float32(count)
    if count > MostTicks: count = MostTicks
    for i in 0..<count: tick g, p, ear, d
  if g.flow.screen == Verdict and g.flow.age > VerdictFor:
    if g.isPlayed: goPodium g, p, ear, d
    else: beginMatch g, p, ear, d

# The picture

proc moveOn(g: var Game; p: Picture; r: var Renderer; dt: float32; finest: Quality) =
  let isFree = g.flow.isPlaying and g.isPlayed
  begin p, g.unspent, dt, Cursor(x: g.input.mouse.x / g.scene.width * 2 - 1,
    y: 1 - g.input.mouse.y / g.scene.height * 2, on: isFree and g.input.isHere)
  g.hand.at = p.follow.aim
  if g.isPlayed:
    let w = addr g.match.world
    var ready: set[Slot] = {}
    for slot in Slot:
      if w.heroes[g.me].readyAt[slot] <= w.tick: incl ready, slot
    let aiming = if g.controls.isAiming(g.now): g.controls.aiming else: Basic
    draw g.guides, p.fx[], g.match.world, g.hand.at, aiming, ready, g.settings.aimLine, isFree
    if g.isCoached: update g.lessons, g.match.world, p.fx[], asHero(g.me), g.match.tutorial.chapter
  finish p, r, finest
  update g.inset, p.fx[], InsetWide / InsetHigh

proc showMatch(g: var Game; p: Picture; r: var Renderer; dt: float32; finest: Quality) =
  p.follow.camera.reduceMotion = g.settings.isCalm
  p.follow.shakes = not g.settings.isCalm
  p.follow.camera.eye.aspect = g.scene.width / g.scene.height
  if g.flow.isPlaying: wheel p.follow.camera, float64(g.input.wheel)
  if g.flow.isPaused and p.isShown: hold p, g.scene.width / g.scene.height
  else: moveOn g, p, r, dt, finest
  let k = toZoom(g.scene.width, g.scene.height)
  g.scene.corner =
    if g.inset.isShown and g.flow.screen == Play:
      rect(g.scene.width - (InsetWide + InsetAside) * k,
        g.scene.height - (InsetHigh + InsetAside) * k, InsetWide * k, InsetHigh * k)
    else: rect(0, 0, 0, 0)
  g.scene.isGuided = g.isCoached
  g.scene.showsTable = Table in g.controls.held and g.flow.isPlaying
  showMatch g.scene, g.match, p.fx[], g.heights, g.hand.at, g.controls, g.lessons

proc showStand(g: var Game; p: Picture; r: var Renderer; dt: float32; finest: Quality) =
  let u = toUnits(g.scene.width, g.scene.height)
  let page = if g.flow.pages.len > 0: g.flow.pages.items[g.flow.pages.len - 1] else: Pause
  beginStill p, dt
  p.bodies.isPosing = true
  if g.flow.screen == Podium and page != Roster:
    fillPodium g.stand, dt, p.fx.seen
    p.fx.eye = g.stand.lookAtPodium(g.heights, g.settings.isCalm, Room(
      width: g.scene.width, height: g.scene.height, left: PodiumWide * u, under: NameRoom * u))
  else:
    g.stand.isClose = g.flow.screen == Select or page == Roster
    let shown = if g.flow.screen == Select: g.match.seats[Player].hero else: g.hero
    show g.stand, shown
    fill g.stand, dt, p.fx.seen
    showOff g.stand, p.fx[]
    let room = Room(width: g.scene.width, height: g.scene.height, left: TitleWide * u,
      under: FootRoom * u)
    p.fx.eye = g.stand.look(dt, g.heights[shown], g.settings.isCalm, room)
    let greets = g.stand.point(g.input.mouse, g.input.moved, g.answer.hasMouse, room)
    if greets != Nobody and p.isOpen: call p.bodies, greets
    p.bodies.gazer = g.stand.gazer
    p.bodies.gaze = g.stand.gaze(p.fx.eye)
  p.fx.focus = PorchFocus
  finish p, r, finest
  g.scene.corner = rect(0, 0, 0, 0)
  g.scene.lens = lensOf(p.fx.eye, g.scene.width, g.scene.height)
  for i in 0..2: g.scene.podium[i] = g.scene.lens.through(g.stand.foot(i))
  if g.flow.screen == Select:
    g.scene.me = Player
    g.scene.team = teamOf(int(Player))
    showSelect g.scene, g.match, Player

proc show*(g: var Game; p: Picture; r: var Renderer; dt: float32; finest: Quality) =
  ## Works out the picture and what the interface reads. A match that is
  ## paused keeps its last picture.
  if g.isInMatch: showMatch g, p, r, dt, finest
  else: showStand g, p, r, dt, finest

proc showProgram*(g: var Game; d: Desk; dt, loaded: float32) =
  ## The part of the scene that is there on every screen.
  g.scene.width = d.width
  g.scene.height = d.height
  g.scene.now = g.now
  g.scene.dt = dt
  g.scene.screen = g.flow.screen
  g.scene.age = g.flow.age
  g.scene.pages = g.flow.pages
  g.scene.loaded = loaded
