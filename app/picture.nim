## The picture of a match: takes what happens in each tick, and draws any moment
## between the last two. It lives as long as the program; `restart` readies it
## for the next match.

import std/paths
import kit/types
import ../core/[points, pools]
import ../game/[defs, spawn, state]
import ../gfx/[lighting, quality, renderer]
import ../picture/[announcer, buildings, draw, effects, follow, poses, seen, stage]

export follow, effects, poses.heights

type
  Part {.pure.} = enum
    ## What is opened, one after another.
    Arena, Blows, Figures, Pipelines, Done

  Moving = ref Effects        ## a new one for each match

  Picture* = ref object
    ## Large, therefore on the heap; there is one.
    fx*: Moving
    follow*: Follow
    views*: Views
    stage: Stage
    painter: Painter
    buildings: Buildings
    stadium: Stadium
    figures: Figures
    bodies*: Bodies
    next: Part
    pipelines: int            ## to open while loading
    isWet: bool               ## the stadium is still being painted in
    openFor: float32          ## seconds since everything is
    isShown*: bool            ## has begun a picture since `restart`

proc newMoving(now: float32): Moving =
  # GAP: this takes 600 KB of stack, because Nimony builds an array of objects there
  # before it copies it to the heap;
  # https://github.com/planetis-m/nimony-bugs-llms/issues/1148
  # On its own, so that nothing else is called meanwhile.
  result = Moving(now: now)
  result[].reserve

proc newPicture*(art: Path): Picture =
  ## Nothing is open yet; `openNext` reads it from the folder `art`.
  let figures = initFigures(art)
  result = Picture(figures: figures, bodies: openBodies(figures), fx: newMoving(0))

func isOpen*(p: Picture): bool = p.next == Done
  ## Before, all but the stadium works already; tests stay without it.

proc restart*(p: Picture; me: MaybeUnit; team: int8; aspect: float32; seed: uint32) =
  ## Before the first tick of a match, seen by hero `me` or, with `Nobody` and
  ## `NoTeam`, by a spectator.
  p.fx = newMoving(p.fx.now)
  p.isShown = false
  p.views = Views()
  p.buildings = Buildings()
  p.stadium = Stadium()
  let isCalm = p.follow.camera.reduceMotion
  p.follow = newFollow(team, aspect, me == Nobody)
  p.follow.camera.reduceMotion = isCalm
  p.follow.shakes = not isCalm
  if p.isOpen:
    rest p.stage, 0, int(seed mod 1000)
    p.bodies = openBodies(p.figures)

# Opening

proc dry*(p: Picture) = p.openFor = 60
  ## Ends the painting-in at the next picture.

proc openNext*(p: Picture; r: var Renderer; art: Path) {.raises.} =
  ## One more thing, so that the loading screen can move on.
  var isDone = true
  case p.next
  of Arena: p.stage = openStage(r, art)
  of Blows:
    p.painter = r.openPainter(art)
  of Figures:
    isDone = not p.figures.openNext(r)
    if isDone:
      prepare p.figures, r
      p.pipelines = r.toPrepare
  of Pipelines:
    # Up to a few hundred milliseconds each on a computer's first run.
    isDone = not r.prepareNext
  of Done: isDone = false
  if isDone:
    inc p.next
    p.isWet = p.isOpen

proc progress*(p: Picture; r: Renderer): float32 =
  case p.next
  of Arena: 0'f32
  of Blows: 0.1
  of Figures: 0.2 + 0.4 * p.figures.progress
  of Pipelines: 1 - 0.4 * float32(r.toPrepare) / float32(max(1, p.pipelines))
  of Done: 1

# A match

proc take*(p: Picture; w: World; me: MaybeUnit; team: int8) =
  ## After each tick.
  take p.views, w, me, team
  if p.isOpen: hear p.bodies, p.fx[], p.views
  hear p.fx[], p.views
  hear p.buildings, p.views.now.events
  if p.isOpen: hear p.stadium, p.stage, p.fx[], p.views.now.events

proc takeNobody*(p: Picture; loser = NoTeam) =
  ## After `restart` for the quiet stadium; the core of `loser` is gone.
  var w = newWorld(1)
  if loser != NoTeam:
    w.windows[loser] = 0
    w.units[coreOf(loser)].alive = false
    w.units[coreOf(loser)].hp = 0
  # The picture lies between two ticks.
  for tick in 0..1: take p, w, Nobody, NoTeam

proc begin*(p: Picture; share, dt: float32; cursor: Cursor) =
  ## The moment `share` of a tick after the last but one; `dt` seconds have
  ## passed since the last picture. Until `finish`, more can be put into `fx`.
  between p.views, share, p.fx.seen
  follow p.follow, p.fx[], dt, cursor
  begin p.fx[], p.fx.now + dt, dt
  p.isShown = true

proc hold*(p: Picture; aspect: float32) =
  ## Instead of `begin` and `finish` while the match is paused: the last picture
  ## stays. Nothing is worked out again, so nothing has to stand still by itself.
  p.fx.dt = 0
  p.follow.sky.dt = 0
  p.fx.eye.aspect = aspect

proc beginStill*(p: Picture; dt: float32) =
  ## The same for the quiet stadium. The caller adds who stands there to
  ## `fx.seen`, and says with `fx.eye` and `fx.focus` from where it is seen.
  between p.views, 1, p.fx.seen
  p.fx.night = 0
  begin p.fx[], p.fx.now + dt, dt

proc finish*(p: Picture; r: var Renderer; finest: Quality) =
  update p.buildings, p.fx[]
  if p.isOpen: update p.bodies, p.fx[]
  p.fx[].draw
  if p.isOpen:
    p.openFor += p.fx.dt
    let goal = float32(Detail[finest])
    let step = 0.12 * p.fx.dt
    p.stage.detail += clamp(goal - p.stage.detail, -step, step)
    update p.stadium, p.stage, r, p.fx[]
  lightSky p.follow, p.fx[]

proc draw*(p: Picture; r: var Renderer) {.raises.} =
  ## Between the renderer's `begin` and `finish`.
  if p.isWet:
    p.isWet = p.stage.paintIn(r, p.openFor)
  draw p.stage, r
  draw p.buildings, p.stage, r, p.fx[]
  draw p.figures, r, p.bodies.posed
  paint p.painter, r, p.fx[]
  light r.lighting, p.follow.sky
