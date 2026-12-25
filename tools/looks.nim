## Pictures of a fight: of two heroes in a sandbox one presses keys, and each
## wanted tick is saved.
##
##   looks FOLDER HERO FOE me|him KEYS AIMX,AIMZ TICKS [FOEX,FOEZ] [night] [eclipse] [won] [hedge]
##         [at=X,Z] [high=22] [focus=X,Z] [day] [items=Skates,Piano] [frail]
##         [moon=X,Z] [roll=X,Z]
##   looks out Nox Moss me 0:Q,40:A 20,7 5,10,20,30 -3,7
##
## HERO, who acts, stands at (-9, 7), and FOE at FOEX,FOEZ. With `me` the player
## is HERO, with `him` FOE. KEYS are Q, S (space), R, A (one attack) and B (attacks
## for 3 s), each at its tick. The camera looks from the south at the middle
## between the two, or at `focus`. With `day` the crab and the moon come as in
## a match; `items` are HERO's; a `frail` FOE falls to the first hit. With `moon`
## it is night and the moon lies there, or rolls as fast as `roll` says. The
## pictures are FOLDER/<HERO>-<tick>.png.
##
## Run it with SDL_VIDEO_DRIVER=offscreen from the game's folder.

import std/[cmdline, math, paths, strutils, syncio]
import kit/[sdl, types]
import ../core/[points, pools]
import ../game/[arena, defs, spawn, state, step, turn]
import ../picture/[announcer, buildings, draw, effects, follow, poses, seen, stage]
import ../picture/heroes/moss
import ../gfx
import staging

const
  Width = 1280
  Height = 720
  Tick: float32 = 1'f32 / 60

type
  Press = object
    at: int
    key: char

proc placeOf(s: string): Point =
  let parts = s.split(',')
  if len(parts) != 2: quit "not a place: " & s
  result = point(numberOf(parts[0]), numberOf(parts[1]))

proc heroOf(s: string): HeroKind =
  result = Halley
  var isKnown = false
  for hero in HeroKind:
    if $hero == s:
      result = hero
      isKnown = true
  if not isKnown: quit "no such hero: " & s

proc itemOf(s: string): ItemKind =
  result = Backfire
  var isKnown = false
  for item in ItemKind:
    if $item == s:
      result = item
      isKnown = true
  if not isKnown: quit "no such item: " & s

func pressed(presses: seq[Press]; t: int; aim: Point): Input =
  result = Input(aim: aim)
  for press in presses:
    let since = t - press.at
    case press.key
    of 'Q':
      if since == 0: incl result.casts, Q
    of 'S':
      if since == 0: incl result.casts, Space
    of 'R':
      if since == 0: incl result.casts, R
    of 'A':
      if since >= 0 and since < 6: result.attack = true
    else:
      if since >= 0 and since < 180: result.attack = true

proc main() {.raises.} =
  if paramCount() < 7: quit "looks FOLDER HERO FOE me|him KEYS AIMX,AIMZ TICKS [FOEX,FOEZ]"
  let hero = heroOf(paramStr(2))
  let foe = heroOf(paramStr(3))
  let isMine = paramStr(4) == "me"
  let aim = placeOf(paramStr(6))
  var presses: seq[Press] = @[]
  for part in paramStr(5).split(','):
    let press = part.split(':')
    add presses, Press(at: int(numberOf(press[0])), key: press[1][0])
  var ticks: seq[int] = @[]
  for part in paramStr(7).split(','): add ticks, int(numberOf(part))
  var heroAt = point(-9, 7)
  var foeAt = point(-3, 7)
  var isNight, isEclipsed, hasWon, standsHedge, hasDay, hasFocus, isFrail = false
  var items: seq[ItemKind] = @[]
  var focus, roll = point(0, 0)
  var moonAt = point(0, -4)
  var high: float32 = 22
  for i in 8..paramCount():
    if paramStr(i) == "night": isNight = true
    elif paramStr(i) == "eclipse": isEclipsed = true # as for who joins during one
    elif paramStr(i).startsWith("at="): heroAt = placeOf(paramStr(i).substr(3))
    elif paramStr(i) == "hedge": standsHedge = true # as in hero select
    elif paramStr(i) == "frail": isFrail = true
    elif paramStr(i) == "day": hasDay = true
    elif paramStr(i).startsWith("focus="):
      focus = placeOf(paramStr(i).substr(6))
      hasFocus = true
    elif paramStr(i).startsWith("items="):
      for part in paramStr(i).substr(6).split(','): add items, itemOf(part)
    elif paramStr(i).startsWith("moon="):
      moonAt = placeOf(paramStr(i).substr(5))
      isNight = true
    elif paramStr(i).startsWith("roll="): roll = placeOf(paramStr(i).substr(5))
    elif paramStr(i) == "won": hasWon = true
    elif paramStr(i).startsWith("high="): high = numberOf(paramStr(i).substr(5))
    else: foeAt = placeOf(paramStr(i))
  let caster: MaybeUnit = if isMine: 0 else: 3
  var w = newWorld(5)
  w.isSandbox = not hasDay
  enter w, caster, hero, (if isMine: 0'i8 else: 1'i8), heroAt
  enter w, 3 - caster, foe, (if isMine: 1'i8 else: 0'i8), foeAt
  for i in 0..<len(items):
    add w.heroes[caster].items, items[i]
    incl w.heroes[caster].has, items[i]
  if hasWon:
    w.over = true
    w.winner = 0
    w.windows[1] = 0
  if isNight: raiseMoon w, moonAt, roll
  if not SDL_Init(SDL_INIT_VIDEO): quit "no video"
  let art = path("art")
  var r = openRenderer(Width, Height, path("gfx/shaders/spv"))
  let painter = r.openPainter(art)
  var figures = initFigures(art)
  while figures.openNext(r): discard
  prepare figures, r
  var bodies = openBodies(figures)
  var stage = openStage(r, art)
  if hasWon: focus = point(38, 0)
  elif not hasFocus: focus = (heroAt + foeAt) * 0.5
  var eye = lookingAt(vec3(focus.x, high, focus.z + high * 0.75), focus.at, 40,
    float32(Width) / float32(Height))
  if hasWon:
    # From where the camera ends.
    eye = lookingAt(vec3(Cores[1].x - 33, 23, 24), vec3(Cores[1].x, 6, 0), 38, eye.aspect)
  var views = default(Views)
  var fx = Effects(focus: focus, eye: eye)
  var buildings = Buildings()
  var stadium = Stadium()
  var camera = newFollow(0, eye.aspect)
  rest stage, (if isNight: 1'f32 else: 0), 5
  for t in -30..ticks[len(ticks) - 1]:
    w.heroes[caster].input = pressed(presses, t, aim)
    w.heroes[3 - caster].input = Input(aim: w.units[3 - caster].p)
    if isFrail and w.units[3 - caster].alive: w.units[3 - caster].hp = 1
    if isEclipsed: w.eclipseUntil = w.tick + 60
    step w
    take views, w, 0, 0
    hear bodies, fx, views
    hear fx, views
    hear buildings, views.now.events
    hear stadium, stage, fx, views.now.events
    between views, 1, fx.seen
    follow camera, fx, Tick
    fx.eye = eye
    fx.focus = focus
    begin fx, fx.now + Tick, Tick
    update buildings, fx
    update bodies, fx
    draw fx
    if standsHedge: standHedge fx, point(-12, 5), point(-6, 5), float32(t) * Tick, 0
    update stadium, stage, r, fx
    var isWanted = false
    for i in 0..<len(ticks):
      if ticks[i] == t: isWanted = true
    if isWanted:
      begin r
      draw stage, r
      draw buildings, stage, r, fx
      draw figures, r, bodies.posed
      paint painter, r, fx
      lightSky camera, fx
      light r.lighting, camera.sky
      var pixels = r.finishAndRead(eye, float64(Tick))
      saveSolid paramStr(1) & "/" & $hero & "-" & $t & ".png", pixels, Width, Height
  echo "saved ", len(ticks)

try: main()
except: echo "failed: ", fromCString(SDL_GetError())
