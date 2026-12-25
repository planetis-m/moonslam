## A match that somebody watches, without a window.

import ../field
import ../../core/[points, pools]
import ../../game/[defs, moon, spawn, state, step, turn]
import ../../picture/[buildings, draw, effects, follow, seen]

const
  Player*: HeroId = 0
  Rival*: HeroId = 3
  Seats*: array[4, HeroId] = [0, 1, 3, 4]

type Fight* = ref object ## Megabytes, too much for the stack
  w*: World
  views*: Views
  fx*: Effects
  buildings*: Buildings
  follow*: Follow
  now*: float32
  me*: MaybeUnit = Player           ## Nobody for a spectator

proc watch*(w: World): Fight =
  result = Fight(w: w, follow: newFollow(0, 16'f32 / 9))
  reserve result.fx

proc newFight*(heroes: array[4, HeroKind]): Fight =
  ## Two heroes on each side, no day, no crab, and a moon at play.
  result = watch(newWorld(2))
  result.w.isSandbox = true
  for i in 0..3:
    let u = Seats[i]
    enter result.w, u, heroes[i], point(if u < 3: -4'f32 else: 4'f32, float32(i) * 3 - 4.5)
  rollIn result.w, point(0, 12), naps = false

proc look*(f: Fight; frames = 1) =
  ## One tick, with as many pictures.
  take f.views, f.w, f.me, (if f.me == Nobody: NoTeam else: 0'i8)
  hear f.fx, f.views
  hear f.buildings, f.views.now.events
  let dt = 1'f32 / float32(60 * frames)
  for i in 1..frames:
    f.now += dt
    between f.views, float32(i) / float32(frames), f.fx.seen
    follow f.follow, f.fx, dt, Cursor(x: 0.3, y: -0.2, on: true)
    begin f.fx, f.now, dt
    update f.buildings, f.fx
    draw f.fx
    lightSky f.follow, f.fx

proc go*(f: Fight; ticks: int; frames = 1) =
  for i in 0..<ticks:
    step f.w
    look f, frames

proc goQuietly*(f: Fight; ticks: int) =
  ## Looks on while the match stands still.
  for i in 0..<ticks:
    f.w.events.len = 0
    look f

func missed*(fx: Effects): string =
  ## Which list of the frame is too small.
  result = ""
  if fx.frame.strokes.missed > 0: result = "strokes"
  if fx.frame.things.missed > 0: result = "things"
  if fx.frame.held.missed > 0: result = "held"
  if fx.frame.glows.missed > 0: result = "glows"
  if fx.frame.tremors.missed > 0: result = "tremors"
  if fx.frame.holes.missed > 0: result = "holes"
  if fx.frame.stains.missed > 0: result = "stains"
  if fx.frame.discs.missed > 0: result = "discs"
  for print in Print:
    if fx.frame.lost[print] > 0: result = $print
  for rank in Rank:
    if fx.frame.areas[rank].missed > 0: result = $rank

func sameMatch*(a, b: World): bool =
  result = a.tick == b.tick and a.chance.seed == b.chance.seed and a.moon.phase == b.moon.phase and
    a.windows == b.windows and a.waves.top == b.waves.top and a.zones.top == b.zones.top and
    a.shots.top == b.shots.top and a.props.top == b.props.top
  for u in 0..<MaxUnits:
    if a.units[u].p != b.units[u].p or a.units[u].h != b.units[u].h or
        a.units[u].hp != b.units[u].hp or a.units[u].act != b.units[u].act:
      result = false

func sameFrame*(a, b: Effects): string =
  ## What differs.
  result = ""
  if a.lasting != b.lasting: result = "effects"
  if a.frame.sweep.isOn != b.frame.sweep.isOn or a.frame.sweep.p != b.frame.sweep.p or
      a.frame.sweep.r != b.frame.sweep.r:
    result = "sweep"
  if a.frame.things.len != b.frame.things.len: result = "things"
  if a.frame.held.len != b.frame.held.len: result = "held"
  if a.frame.strokes.len != b.frame.strokes.len: result = "strokes"
  if a.frame.glows.len != b.frame.glows.len: result = "glows"
  if a.threats.ways.len != b.threats.ways.len: result = "threats"
  for print in Print:
    if len(a.frame.prints[print]) != len(b.frame.prints[print]): result = $print
    else:
      for i in 0..<len(a.frame.prints[print]):
        if a.frame.prints[print][i] != b.frame.prints[print][i]: result = $print
  for rank in Rank:
    if a.frame.areas[rank].len != b.frame.areas[rank].len: result = $rank
