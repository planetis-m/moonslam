## Pictures of a night: the moon, the crab, the cores and lighthouses and the
## stadium around them, without heroes' bodies. Each wanted moment is saved.
##
##   nights FOLDER day|night|slam|end SECONDS X,Z [high=30] [team=1]
##
## - `day`: the crab is hauled, then the moon is announced after 6 s and lands.
## - `night`: the moon rolls from X,Z and is kicked after 2 s.
## - `slam`: it rolls into the core of team 1; `end`: into its last window.
##
## The camera looks from the south at X,Z, or at the moon with `follow`, and
## flies back from the core that fell once the match is over. SECONDS
## are divided by commas. Run it with SDL_VIDEO_DRIVER=offscreen from the game's folder.

import std/[cmdline, math, paths, strutils, syncio]
import kit/[sdl, types]
import ../core/[points, pools, ticks]
import ../game/[arena, defs, moon, spawn, state, step, turn]
import ../picture/[announcer, buildings, draw, effects, seen, stage]
import ../gfx
import staging

const
  Width = 1280
  Height = 720
  Tick: float32 = 1'f32 / 60

proc main() {.raises.} =
  if paramCount() < 4: quit "nights FOLDER day|night|slam|end SECONDS X,Z [high=30] [team=1]"
  let scene = paramStr(2)
  var ticks: seq[int] = @[]
  for part in paramStr(3).split(','): add ticks, int(numberOf(part) * 60)
  let xz = paramStr(4).split(',')
  let start = point(numberOf(xz[0]), numberOf(xz[1]))
  var high: float32 = 30
  var team: int8 = 0
  var follows = false
  for i in 5..paramCount():
    if paramStr(i).startsWith("high="): high = numberOf(paramStr(i).substr(5))
    elif paramStr(i) == "team=1": team = 1
    elif paramStr(i) == "follow": follows = true
  var w = newWorld(5)
  enter w, 0, Thump, 0, start + point(-6, 5)
  enter w, 3, Thump, 1, start + point(7, 5)
  case scene
  of "day":
    w.moon.until = w.tick + ticks(14)
    w.hasMoonAt = false
  of "night": raiseMoon w, start, Point()
  else:
    if scene == "end": w.windows[1] = 1
    w.units[coreOf(1)].hp = float32(w.windows[1])
    raiseMoon w, Cores[1] - point(13, 3), point(9, 2)
  if not SDL_Init(SDL_INIT_VIDEO): quit "no video"
  let art = path("art")
  var r = openRenderer(Width, Height, path("gfx/shaders/spv"))
  let painter = r.openPainter(art)
  var stage = openStage(r, art)
  var night: float32 = if scene == "day": 0 else: 1
  var views = default(Views)
  var fx = Effects(night: night)
  var buildings = Buildings()
  var stadium = Stadium()
  var sky = Sky(dt: float64(Tick), far: 1, lamps: @[], shades: @[], eyes: @[])
  rest stage, night, 5
  var spent = 0.0
  var endedFor: float32 = 0
  for t in 0..ticks[ticks.len - 1]:
    step w
    if scene == "day" and t == 60: w.units[CrabPlace].team = 0
    if scene == "night" and t == 120: discard w.kickMoon(0, point(0.8, 1), 14)
    if scene == "night" and t == 20:
      hole w, start + point(1, 8), ticks(0.6), ticks(4), Origin(unit: 0)
    if scene == "night" and t == 30:
      add w, Zone(kind: CoreLanding, origin: Origin(unit: 3), team: 1, p: start + point(5, 6),
        r: LandingRadius, armAt: w.tick + 60, until: w.tick + 60)
    take views, w, 0, team
    hear fx, views
    hear buildings, views.now.events
    hear stadium, stage, fx, views.now.events
    between views, 1, fx.seen
    if fx.seen.moon.phase in {MoonPhase.Drop, Play, Slam}: night = 1
    fx.night = blend(fx.night, night, 0.05)
    let focus = if follows: fx.seen.units[MoonPlace].p else: start
    let side: float32 = if team == 1: -1 else: 1
    fx.focus = focus
    fx.eye = lookingAt(vec3(focus.x, high, focus.z + side * high * 0.75), focus.at, 40,
      float32(Width) / float32(Height))
    if scene == "end" and w.over: # as `follow` ends a match
      endedFor += Tick
      let k = smooth((endedFor - 1.5) / 6)
      let core = Cores[1]
      fx.focus = core
      fx.eye = lookingAt(vec3(core.x - 17 - 16 * k, 8 + 15 * k, core.z + side * (15 + 9 * k)),
        vec3(core.x - 3 * k, 3.5 - 2 * k, core.z), 38, float32(Width) / float32(Height))
    begin fx, fx.now + Tick, Tick
    let before = SDL_GetTicksNS()
    update buildings, fx
    spent += float64(SDL_GetTicksNS() - before)
    draw fx
    update stadium, stage, r, fx
    var isWanted = false
    for i in 0..<ticks.len:
      if ticks[i] == t: isWanted = true
    if isWanted:
      begin r
      draw stage, r
      draw buildings, stage, r, fx
      paint painter, r, fx
      sky.now = float64(fx.now)
      sky.night = float64(fx.night)
      sky.focus = focus
      sky.moonShines = fx.night > 0.5
      let moon = w.units[MoonPlace]
      sky.moon = MoonAt(p: moon.p, h: float64(moon.h))
      light r.lighting, sky
      var pixels = r.finishAndRead(fx.eye, float64(Tick))
      saveSolid paramStr(1) & "/" & scene & "-" & $t & ".png", pixels, Width, Height
  echo "saved ", ticks.len, ", buildings took us a frame: ",
    spent / 1000 / float64(ticks[ticks.len - 1] + 1)

try: main()
except: echo "failed: ", fromCString(SDL_GetError())
