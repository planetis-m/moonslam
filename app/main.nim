## The program: opens everything, then goes through one loop, a picture a turn.
## A test can turn it too.

import std/[monotimes, opt, paths, syncio, times]
import kit/[files, sdl]
import ../core/[pools, screens]
import ../gfx/renderer
import ../ui/[scene, screen]
import corewatch, desk, ear, flow, options, pace, picture, play, pointer, profile, timing

const
  LongestFrame: float32 = 0.25
  HiddenRest: float32 = 1'f32 / 60 ## between two turns while the window is minimized
  LoadingRest: float32 = 0.004 ## while other threads open pipelines

type
  Program* = object
    options: Options
    art: Path
    desk*: Desk
    pointer*: Pointer
    r*: Renderer
    ui*: Interface
    game*: Game
    picture*: Picture
    ear: nil Ear
    pace: Pace
    times: Timing
    played: float32           ## seconds since everything was loaded

func isLoading*(p: Program): bool = p.game.flow.screen == Loading

proc openProgram*(options: Options; folder: Path): Program {.raises.} =
  ## `folder` has the game's files: `art`, `gfx` and `ui`.
  if not SDL_Init(SDL_INIT_VIDEO or SDL_INIT_AUDIO) and not SDL_Init(SDL_INIT_VIDEO):
    raise Failure
  let art = folder / path"art"
  result = Program(options: options, art: art, picture: newPicture(art),
    times: openTiming(options.timing), desk: openDesk("Moonslam", 1280, 720))
  result.pointer = openPointer(folder)
  result.r = openRenderer(result.desk.window, folder / path"gfx/shaders")
  if options.timing: vsync result.r, false
  result.ui = openInterface(result.r, art, folder / path"ui/drawings.txt")
  var file = none[Path]()
  if not options.bots:
    # Nobody plays then, so nothing is kept.
    try: file = some(profileFile())
    except: discard
  result.game = openGame(options, file,
    options.seed.get(uint32(getMonoTime().ticks and 0xFFFFFF)))
  result.pace = openPace(result.desk)

proc draw(p: var Program) {.raises.} =
  var corner = Corner()
  begin p.r
  if not p.isLoading:
    draw p.picture, p.r
    if p.game.scene.corner.w > 0:
      corner = Corner(eye: p.game.inset.eye, box: p.game.scene.corner)
  lap p.times, Drawing
  draw p.ui, p.r, p.game.scene, p.game.input, p.game.answer
  lap p.times, Interface
  finish p.r, p.picture.fx.eye, float64(p.picture.fx.dt), corner
  if p.options.timing: wait p.r
  lap p.times, Waiting
  shows p.times

proc openNext(p: var Program) {.raises.} =
  openNext p.picture, p.r, p.art
  if p.picture.isOpen:
    p.ear = openEar(p.art)
    start p.game, p.picture, p.ear, p.desk
    loads p.times, p.r.pipelines.late

proc turn*(p: var Program; dt: float32) {.raises.} =
  ## Reads what happened in the window, moves everything on by `dt` seconds and
  ## draws it.
  let isLoading = p.isLoading
  let plays = p.game.flow.isPlaying and not p.game.answer.isTyping
  measure p.desk
  read p.desk, p.game.input, p.game.controls, plays, plays and not p.game.answer.hasMouse,
    p.game.now, p.game.settings
  readKeys p.game
  if p.desk.lostKeys: loseKeys p.game
  obey p.game, p.picture, p.ear, p.desk
  settle p.pace, p.r, p.desk, p.game.settings.fineness
  p.game.now += dt
  p.game.flow.age += dt
  begin p.times
  if isLoading: showProgram p.game, p.desk, dt, p.picture.progress(p.r)
  else:
    simulate p.game, p.picture, p.ear, p.desk, dt
    lap p.times, Simulating
    showProgram p.game, p.desk, dt, 1
    show p.game, p.picture, p.r, dt, p.pace.quality
    lap p.times, Posing
  if not p.desk.isHidden: draw p
  # The ring says that a click attacks.
  let aims = p.game.flow.isPlaying and not p.game.answer.hasMouse and not p.options.bots
  p.pointer.show(if aims: PointerKind.Ring else: PointerKind.Arrow)
  p.game.scene.events.len = 0
  let ear = p.ear
  if ear != nil and not isLoading:
    apply ear, p.game.settings
    update ear, p.picture.views, p.picture.fx[], p.picture.follow.eclipse, p.game.flow.isPaused,
      p.game.answer,
      p.picture.bodies.treads.items.toOpenArray(0, p.picture.bodies.treads.len - 1), dt
    lap p.times, Hearing
  p.game.answer.sounds.len = 0
  # After the drawing: the window shows at once how far it is.
  if isLoading: openNext p
  else:
    finish p.times
    p.played += dt
    if p.options.seconds > 0 and p.played >= p.options.seconds: p.desk.isClosed = true

proc close*(p: var Program) =
  let ear = p.ear
  if ear != nil: close ear
  close p.ui
  close p.r
  close p.desk
  SDL_Quit()

proc run(options: Options) {.raises.} =
  var p = openProgram(options, installFolder())
  var waited: float32 = 0
  var last = getMonoTime()
  while not p.desk.isClosed:
    let start = getMonoTime()
    let took = seconds(start - last)
    last = start
    let isLoading = p.isLoading
    turn p, min(took, LongestFrame)
    if isLoading: last = getMonoTime()
    else: judge p.pace, p.r, p.desk, took - waited, seconds(getMonoTime() - start)
    waited = if p.desk.isHidden: HiddenRest
      elif isLoading: LoadingRest
      elif options.timing: 0'f32
      else: float32(p.pace.every - 1) * p.desk.refresh
    if waited > 0: SDL_DelayNS(uint64(waited * 1e9))
  if options.timing: report p.times, p.r.pipelines.late
  close p

proc main*() =
  let options = readOptions()
  try: run options
  except ErrorCode as e:
    let why = fromCString(SDL_GetError())
    quit "Moonslam can't run: " & $e & (if why.len > 0: ". " & why else: "")
