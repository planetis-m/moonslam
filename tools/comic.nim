## Draws the comic on "How it works": poses the game's own figures, takes
## pictures of them from cameras of its own, and prints those on a page with
## frames, speed lines, halftone and sound words.
##
##   comic SCRIPT FOLDER [NAME ...]
##
## Run it with SDL_VIDEO_DRIVER=offscreen from the game's folder; `comic.txt` is the
## script of the game's page. Words are divided by spaces, colours are RRGGBB
## or RRGGBBAA, places are pixels of the page. A script has scenes:
##
## - `scene NAME WIDTH HEIGHT` begins one; these lines say what is in it:
## - `night SHARE`, `pen SCALE`: how dark it is, how thick the ink
## - `eye X Y Z  TOX TOY TOZ  FOV ROLL`: from where, whereto; `ROLL` in degrees
## - `hero HERO TEAM  X Z HEIGHT  FACEX FACEZ  ACT AGE`
##   and below it, to pose it by hand, the lines of `attitude`
## - `wear ITEM ...`: what the last hero has on; only for one who acts
## - `item ITEM X Y Z  TURNX TURNY TURNZ SIZE  A B C D`: an item as heroes wear
##   it, by itself; `A` to `D` are what its look shows, see `gfx/worn`
## - `part N  X Y Z  TURNX TURNY TURNZ SIZE`: moves a part of the last item
## - `thing MODEL X Y Z  TURNX TURNY TURNZ SIZE  A`: a model of an item's effect,
##   named as in `picture/things`
## - `crab X Z  FACEX FACEZ  TEAM HAULS HEALTH`
## - `moon PHASE AGE  X Z HEIGHT  VX VZ`
## - `after SECONDS`: how long all has stood there before
## - `hide WHAT ...`: leaves out `stage`, `buildings`, `effects`, `crab`, `moon`
##   or a hero by its number
## - `layer NAME SCENE WHAT ...` is the same scene with nothing but that
##
## and frames, each a picture of its own that knows its place on the page:
##
## - `frame NAME  X Y WIDTH HEIGHT` begins one; what follows is printed on it
## - `clip X Y ...` keeps to the inside of a shape, until `unclip`
## - `fill COLOR X Y ...`, `line COLOR WIDTH X Y ...`
## - `rim COLOR WIDTH SCENE X Y`: a line around the figures of a scene
## - `oval COLOR X Y WIDE HIGH`, `hatch COLOR X Y WIDE HIGH GAP WIDTH`: that oval
##   filled with slanted lines
## - `curve COLOR WIDTH X Y ...`: an open line with round ends
## - `picture SCENE X Y`, `cut SCENE X Y`: all of a scene, or its figures only
## - `shape SCENE X Y`: the figures all black, to judge a pose by
## - `star COLOR X Y NEAR FAR POINTS SEED WIDE`
## - `rays COLOR X Y NEAR FAR WIDTH COUNT SEED FIRST LAST`
## - `streaks COLOR X Y WAYX WAYY SPREAD WIDTH COUNT SEED`
## - `dots COLOR X Y TOX TOY CELL`
## - `word TEXT X Y HIGH TURN GROWS COLOR EDGE WIDTH DROP`
## - `card ITEM X Y WIDE TURN`
## - `use BLOCK`: what stands in the script between `block NAME` and `end`

import std/[cmdline, math, parseutils, paths, strutils, syncio]
import kit/ffi/stb
import kit/[geometry, sdl]
import ../core/[points, pools]
import ../game/[arena, defs, state]
from ../rig/character import initCharacter
from ../rig/clothes import ItemPart
from ../rig/maths import Degree, matrix, scaled, turnXYZ
import ../gfx/[looks, shapes, worn]
from ../picture/stage import Stage, openStage, rest, draw
import ../picture/[announcer, buildings, draw, effects, figures, follow, poses, seen, things]
import ../gfx
import attitude, sheet, staging

const
  FrameWords = ["frame", "clip", "unclip", "fill", "line", "picture", "cut", "shape", "star",
    "rays", "streaks", "dots", "word", "card", "rim", "oval", "hatch", "curve"]
  Tick: float32 = 1'f32 / 60
  Pen = Color(0x2A0F3BFF)
  Friend = Color(0x4FD8FFFF)

type
  Actor = object
    ## A hero of the scene; `starts` seconds before the picture its act begins.
    unit: UnitSeen
    starts: float32
    slot: Slot
    pose: seq[seq[string]]    ## lines for `attitude`; without them it acts

  Prop = object
    ## An item by itself, or a model of its effect.
    isWorn: bool
    item: ItemKind
    model: Model
    place: Mat4
    moves: seq[seq[string]]   ## of its parts
    shown: Vec4

  What {.pure.} = enum
    Ground, Towers, Marks, Hauler, Ball

  Scene = object
    name: string
    width, height: int
    night, pen, after: float32
    eye: Eye
    heroes: seq[Actor]
    props: seq[Prop]
    crab, moon: UnitSeen
    phase: MoonPhase
    moonAge: float32
    hauls: bool
    shown: set[What]          ## and the heroes in `shows`
    shows: set[int8]
    pixels, empty: seq[uint8] ## once drawn, and without all figures

func slotOf(act: Act): Slot =
  case act
  of CastQ, AgainQ: Q
  of CastSpace, AgainSpace: Space
  of CastR, AgainR: R
  else: Basic

proc heroOf(words: seq[string]): Actor =
  result = Actor(unit: UnitSeen(kind: HeroUnit, isSeen: true, alive: true, where: Ground,
    size: 1, hp: 900, maxHp: 900))
  for kind in HeroKind:
    if $kind == words[1]: result.unit.hero = kind
  for act in Act:
    if $act == words[8]: result.unit.act = act
  result.unit.team = int8(words.number(2))
  result.unit.p = point(words.number(3), words.number(4))
  result.unit.h = words.number(5)
  result.unit.face = normalized(point(words.number(6), words.number(7)))
  result.unit.r = Heroes[result.unit.hero].radius
  result.starts = words.number(9)
  result.slot = slotOf(result.unit.act)
  let def = Heroes[result.unit.hero].abilities[result.slot]
  let windup = if result.slot == Basic: Heroes[result.unit.hero].attack.windup else: def.windup
  result.unit.actFor = max(0.5'f32, float32(windup + def.recover) / 60 + 0.25)
  if result.unit.h > 0.1: incl result.unit.flags, Hop

proc propOf(words: seq[string]): Prop =
  result = Prop(isWorn: words[0] == "item")
  var isKnown = false
  if result.isWorn:
    for item in ItemKind:
      if $item == words[1]:
        result.item = item
        isKnown = true
  else:
    for model in Model:
      if ($model).endsWith(words[1]):
        result.model = model
        isKnown = true
  if not isKnown: quit "there is no " & words[1]
  let size = words.number(8)
  var place = turnXYZ(words.number(5) * Degree, words.number(6) * Degree,
    words.number(7) * Degree)
  place.axes = place.axes.scaled(vec3(size, size, size))
  place.at = vec3(words.number(2), words.number(3), words.number(4))
  result.place = matrix(place)
  if len(words) > 9: result.shown.x = words.number(9)
  if len(words) > 10: result.shown.y = words.number(10)
  if len(words) > 11: result.shown.z = words.number(11)
  if len(words) > 12: result.shown.w = words.number(12)

proc show(s: var Scene; what: string; isOn: bool) =
  const Names: array[What, string] = ["stage", "buildings", "effects", "crab", "moon"]
  var isKnown = false
  for part in What:
    if what == Names[part]:
      isKnown = true
      if isOn: incl s.shown, part
      else: excl s.shown, part
  if not isKnown:
    var u = 0
    if parseInt(what, u) == 0: quit "there is no " & what
    if isOn: incl s.shows, int8(u)
    else: excl s.shows, int8(u)

proc find(scenes: seq[Scene]; name: string): int =
  result = len(scenes) - 1
  while result >= 0 and scenes[result].name != name: dec result
  if result < 0: quit "there is no scene " & name

proc readScript(file: string): seq[Scene] {.raises.} =
  result = @[]
  for line in linesOf(file):
    var words: seq[string] = @[]
    for word in line.split(' '):
      if len(word) > 0: add words, word
    if len(words) == 0 or words[0].startsWith("#"): discard
    elif words[0] == "scene":
      add result, Scene(name: words[1], width: int(words.number(2)), height: int(words.number(3)),
        pen: 1.5, after: 1.5, crab: UnitSeen(kind: CrabUnit),
        moon: UnitSeen(kind: MoonUnit, p: point(0, 0), h: MoonHeight), phase: Up,
        shown: {low(What)..high(What)}, shows: {0'i8, 1, 2, 3, 4, 5})
    elif words[0] == "layer":
      var one = result[result.find(words[2])]
      one.name = words[1]
      one.shown = {}
      one.shows = {}
      for i in 3..<len(words): show one, words[i], true
      add result, one
    elif words[0] in FrameWords: discard
    elif words[0] in PoseWords:
      let s = len(result) - 1
      add result[s].heroes[len(result[s].heroes) - 1].pose, words
    else:
      let s = len(result) - 1
      case words[0]
      of "night": result[s].night = words.number(1)
      of "pen": result[s].pen = words.number(1)
      of "after": result[s].after = words.number(1)
      of "hide":
        for i in 1..<len(words): show result[s], words[i], false
      of "eye":
        var eye = lookingAt(vec3(words.number(1), words.number(2), words.number(3)),
          vec3(words.number(4), words.number(5), words.number(6)), words.number(7),
          float32(result[s].width) / float32(result[s].height))
        eye.near = 0.3
        let turn = words.number(8) * Pi / 180
        let (right, up) = (eye.right, eye.up)
        eye.right = right * cos(turn) + up * sin(turn)
        eye.up = up * cos(turn) - right * sin(turn)
        result[s].eye = eye
      of "hero": add result[s].heroes, heroOf(words)
      of "part": add result[s].props[len(result[s].props) - 1].moves, words
      of "wear":
        for i in 1..<len(words):
          for item in ItemKind:
            if $item == words[i]: add result[s].heroes[len(result[s].heroes) - 1].unit.worn, item
      of "item", "thing": add result[s].props, propOf(words)
      of "crab":
        result[s].crab = UnitSeen(kind: CrabUnit, isSeen: true, alive: true, where: Ground,
          size: 1, r: CrabRadius, p: point(words.number(1), words.number(2)),
          face: normalized(point(words.number(3), words.number(4))), team: int8(words.number(5)),
          hp: words.number(7), maxHp: 1)
        result[s].hauls = words.number(6) > 0
      of "moon":
        for phase in MoonPhase:
          if $phase == words[1]: result[s].phase = phase
        result[s].moonAge = words.number(2)
        result[s].moon.p = point(words.number(3), words.number(4))
        result[s].moon.h = words.number(5)
        result[s].moon.v = point(words.number(6), words.number(7))
      else: quit "unknown: " & line

proc put(s: Scene; views: var Views; left: float32) =
  ## Everybody `left` seconds before the picture.
  views.was = views.now
  views.now.events.len = 0
  views.now.team = 0
  views.now.windows = [3'i32, 3]
  for team in 0..1:
    let core = coreOf(int8(team))
    views.now.units[core] = UnitSeen(kind: CoreUnit, team: int8(team), isSeen: true, alive: true,
      p: Cores[team], hp: 3, maxHp: 3, size: 1)
    for i in 0..1:
      views.now.units[core + 1 + i] = UnitSeen(kind: LighthouseUnit, team: int8(team),
        isSeen: true, alive: true, p: Lighthouses[team][i], hp: 1, maxHp: 1, size: 1)
  for i in 0..<len(s.heroes):
    let actor = s.heroes[i]
    views.now.units[i] = actor.unit
    let age = actor.starts - left
    views.now.units[i].age = age
    if age < 0:
      views.now.units[i].act = Idle
      views.now.units[i].age = 9 + age
    elif age < Tick and actor.unit.act notin {Idle, Win, Lose}:
      let kind = if actor.slot == Basic: Attacked else: HasCast
      add views.now.events, Event(kind: kind, slot: actor.slot, unit: i, at: actor.unit.p,
        dir: actor.unit.face, other: if s.crab.isSeen: CrabPlace else: MoonPlace)
  views.now.units[CrabPlace] = s.crab
  views.now.crab = CrabSeen(isAwake: true, hauls: s.hauls, room: 20)
  let age = s.moonAge - left
  views.now.units[MoonPlace] = s.moon
  views.now.units[MoonPlace].isSeen = true
  views.now.units[MoonPlace].alive = true
  views.now.units[MoonPlace].size = 1
  views.now.moon.phase = s.phase
  views.now.moon.age = age
  views.now.moon.lands = 20
  if s.phase == Slam:
    if age < 0:
      # On its way there.
      views.now.moon.phase = Play
      views.now.moon.age = 9
      views.now.units[MoonPlace].p = s.moon.p + s.moon.v * age
    else:
      views.now.units[MoonPlace].v = Point()
      if age < Tick:
        add views.now.events, Event(kind: CoreSlammed, unit: 0, at: Cores[1])
        add views.now.events, Event(kind: FxShown, fx: CoreSlam, at: s.moon.p,
          dir: normalized(s.moon.p - Cores[1]))

proc keepShown(s: Scene; posed: var Posed) =
  ## Leaves only the figures that the scene shows, with a dark line around them.
  var n = 0
  for i in 0..<len(posed.figures):
    let who = int8(posed.figures[i].figure.group - 1)
    let isShown = if posed.figures[i].body == Moon: Ball in s.shown
      elif who == int8(CrabPlace): Hauler in s.shown
      else: who in s.shows
    if isShown:
      posed.figures[n] = posed.figures[i]
      posed.figures[n].figure.edge = Pen
      inc n
  shrink posed.figures, n

proc strikePoses(s: Scene; figures: Figures; posed: var Posed) =
  ## Puts those who are posed by hand in place of those who act.
  var bones = newSeq[Mat4](MostBones)
  for i in 0..<len(s.heroes):
    if len(s.heroes[i].pose) > 0:
      let unit = s.heroes[i].unit
      let hero = unit.hero
      var figure = Figure()
      var n = 0
      for k in 0..<len(posed.figures):
        if posed.figures[k].figure.group == i + 1:
          if posed.figures[k].body == bodyOf(hero): figure = posed.figures[k].figure
        else:
          posed.figures[n] = posed.figures[k]
          inc n
      shrink posed.figures, n
      var c = initCharacter(hero, figures.models[hero], i + 1)
      strike c, s.heroes[i].pose, unit.p.at(unit.h), unit.face.at, bones
      add posed, c, bones, figure

type
  Studio = object
    ## What all scenes of one size share.
    r: Renderer
    painter: Painter
    stage: Stage
    figures: Figures
    models: array[Model, ShapeId]
    looks: array[Model, LookId]
    joints: array[Model, int] ## bones, which nobody moves
    width, height: int
    pen: float32

func materialOf(model: Model): Material =
  ## Of those that belong to items.
  case model
  of SuperballBall: BouncyBall
  of PianoFall: FallenPiano
  of PianoLid: FallenLid
  of EvictionPaper: Notice
  of EvictionBoot: KickBoot
  of SenderLetter: FlyingLetter
  of SenderMark: LetterSeal
  of UmbrellaOpen: OpenUmbrella
  of ParachuteCanopy: Canopy
  of ParachuteHandle: RipCord
  of CactusSpine: FlyingSpine
  of MoonbootsPrint: GoldenPrint
  of Model.GlovePrint: PalmPrint
  of SoupBowl: FlyingBowl
  of SkatesFlame: JetFlame
  else: Plain

proc openStudio(s: Scene): Studio {.raises.} =
  let art = path("art")
  var r = openRenderer(s.width, s.height, path("gfx/shaders/spv"))
  r.pixelsPerPoint = s.pen
  let painter = r.openPainter(art)
  let stage = openStage(r, art)
  var figures = initFigures(art, near = true)
  while figures.openNext(r): discard
  prepare figures, r
  result = Studio(painter: painter, stage: stage, figures: figures, width: s.width,
    height: s.height, pen: s.pen, r: ensureMove(r))
  for model in SuperballBall..SkatesFlame:
    let shape = readShape(art / path("models/" & $model & ".shape.glb"),
      art / path("cuts/" & $model & ".shape.cut"), near = true)
    result.joints[model] = len(shape.bones)
    result.models[model] = result.r.openShape(shape)
    result.looks[model] = result.r.openLook(lookOf(materialOf(model)))

proc addProps(s: Scene; o: Studio; posed: var Posed) =
  ## Those that heroes wear are figures like them.
  let joints = o.figures.joints
  for i in 0..<len(s.props):
    let prop = s.props[i]
    if prop.isWorn:
      var parts = newSeq[Mat4](0)
      for n in 0..<max(1, len(joints[prop.item])):
        var joint = ItemPart(parent: -1)
        if n < len(joints[prop.item]): joint = joints[prop.item][n]
        add parts, (if joint.parent < 0: prop.place else: parts[joint.parent]) *
          movedPart(prop.moves, n, joint.at)
      add posed, Drawn(body: Item, item: prop.item, figure: Figure(team: Friend,
        edge: Pen, outline: true, group: 20 + i)), parts, len(parts),
        wornNumbers(live = prop.shown)

proc drawThings(s: Scene; o: var Studio) {.raises.} =
  var resting: seq[Mat4] = @[]
  for i in 0..<MostBones: add resting, matrix(turnXYZ(0, 0, 0))
  for i in 0..<len(s.props):
    let prop = s.props[i]
    if not prop.isWorn:
      draw o.r, Figure(shape: o.models[prop.model], look: o.looks[prop.model], place: prop.place,
        team: Friend), resting.toOpenArray(0, o.joints[prop.model] - 1),
        [prop.shown, Vec4(), Vec4(), Vec4()]

proc draw(s: var Scene; o: var Studio) {.raises.} =
  rest o.stage, s.night, 5
  if Ground notin s.shown: shrink o.r.walls, 0
  var bodies = openBodies(o.figures)
  var views = Views()
  var fx = Effects(night: s.night)
  var buildings = Buildings()
  var stadium = Stadium()
  var follow = newFollow(0, 1.6)
  let steps = int(s.after / Tick)
  for step in 0..steps:
    put s, views, float32(steps - step) * Tick
    hear bodies, fx, views
    hear fx, views
    hear buildings, views.now.events
    hear stadium, o.stage, fx, views.now.events
    fx.seen = views.now
    fx.night = s.night
    fx.focus = ground(s.eye.at - s.eye.back * 12)
    fx.eye = s.eye
    begin fx, fx.now + Tick, Tick
    update buildings, fx
    update bodies, fx
    draw fx
    update stadium, o.stage, o.r, fx
    lightSky follow, fx
  strikePoses s, o.figures, bodies.posed
  keepShown s, bodies.posed
  addProps s, o, bodies.posed
  for isEmpty in [false, true]:
    begin o.r
    if Ground in s.shown: draw o.stage, o.r
    if not isEmpty:
      if Towers in s.shown: draw buildings, o.stage, o.r, fx
      draw o.figures, o.r, bodies.posed
      drawThings s, o
      if Marks in s.shown: paint o.painter, o.r, fx
    light o.r.lighting, follow.sky
    if isEmpty: s.empty = o.r.finishAndRead(fx.eye, float64(Tick))
    else:
      s.pixels = o.r.finishAndRead(fx.eye, float64(Tick))
      for i in 0..<len(s.pixels) div 4: s.pixels[i * 4 + 3] = 255

proc drawAll(scenes: var seq[Scene]; wanted: seq[bool]) {.raises.} =
  ## One studio after the other, as each holds a renderer of its own.
  var isDone = newSeq[bool](len(scenes))
  for first in 0..<len(scenes):
    if wanted[first] and not isDone[first]:
      var o = openStudio(scenes[first])
      for i in first..<len(scenes):
        if wanted[i] and not isDone[i] and scenes[i].width == o.width and
            scenes[i].height == o.height and scenes[i].pen == o.pen:
          draw scenes[i], o
          isDone[i] = true
      close o.r

# The page

type
  Letter = object
    glyph: char
    wide: float32
    path: string              ## points of its loops, divided by |

const
  ## 100 high, cut like the title's.
  Letters = [Letter(glyph: 'S', wide: 78,
      path: "78 0 22 0 0 20 0 44 18 60 54 60 54 78 0 78 0 100 58 100 78 82 78 56 60 40 24 40 " &
        "24 22 78 22"),
    Letter(glyph: 'L', wide: 66, path: "0 0 24 0 24 78 66 78 66 100 0 100"),
    Letter(glyph: 'A', wide: 104,
      path: "0 100 38 0 66 0 104 100 79 100 72 80 32 80 25 100|52 24 39 60 65 60"),
    Letter(glyph: 'M', wide: 114,
      path: "0 100 0 0 26 0 57 54 88 0 114 0 114 100 91 100 91 44 65 88 49 88 23 44 23 100"),
    Letter(glyph: 'B', wide: 84,
      path: "0 0 60 0 78 16 78 38 66 48 84 60 84 82 64 100 0 100|24 20 24 40 54 40 54 20|24 " &
        "60 24 80 59 80 59 60"),
    Letter(glyph: 'O', wide: 92,
      path: "24 0 68 0 92 24 92 76 68 100 24 100 0 76 0 24|34 23 24 33 24 67 34 77 58 77 68 " &
        "67 68 33 58 23"),
    Letter(glyph: 'N', wide: 90, path: "0 100 0 0 24 0 67 62 67 0 90 0 90 100 66 100 23 38 23 100"),
    Letter(glyph: 'K', wide: 88,
      path: "0 0 24 0 24 38 56 0 86 0 46 46 88 100 58 100 24 56 24 100 0 100"),
    Letter(glyph: 'T', wide: 80, path: "0 0 80 0 80 22 52 22 52 100 28 100 28 22 0 22"),
    Letter(glyph: '!', wide: 28, path: "0 0 28 0 23 64 5 64|3 74 25 74 25 100 3 100")]

proc colorOf(text: string): Dye =
  var x = 0
  if parseHex(text, x) == 0: quit "not a colour: " & text
  result = dyeOf(Color(uint32(if len(text) == 6: x * 256 + 255 else: x)))

proc pointsOf(words: seq[string]; first: int): seq[Vec2] =
  result = @[]
  var i = first
  while i + 1 < len(words):
    add result, vec2(words.number(i), words.number(i + 1))
    i += 2

proc moved(o: Loops; by: Vec2): Loops =
  result = o
  for i in 0..<len(result.points): result.points[i] = result.points[i] + by

proc print(s: var Paper; words: seq[string]) =
  ## A sound word: each letter `GROWS` times as large as the one before.
  let at = vec2(words.number(2), words.number(3))
  let turn = words.number(5) * Pi / 180
  var high = words.number(4)
  var x: float32 = 0
  var shape = Loops()
  for i in 0..<len(words[1]):
    for letter in Letters:
      if letter.glyph == words[1][i]:
        let k = high / 100
        let tilt = (lot(i, 7) - 0.5) * 0.16
        for part in letter.path.split('|'):
          var loop = pointsOf(part.split(' '), 0)
          for n in 0..<len(loop):
            let p = rotate(loop[n], vec2(letter.wide / 2, 50), tilt)
            loop[n] = rotate(at + vec2(x + p.x * k, (p.y - 50) * k), at, turn)
          loop shape, loop
        x += (letter.wide + 9) * k
    high *= words.number(6)
  let edge = colorOf(words[8])
  let width = words.number(9)
  let drop = words.number(10)
  for i in 0..int(drop / 3):
    let by = shape.moved(vec2(float32(i) * 3 * 0.6, float32(i) * 3))
    line s, by, width, edge
    fill s, by, edge, isEvenOdd = true
  fill s, shape, colorOf(words[7]), isEvenOdd = true

proc printCard(s: var Paper; words: seq[string]) {.raises.} =
  ## One of the interface's, from `art/cards`, with bars for its words.
  const
    Wide: float32 = 472       # the card in its picture
    Middle = Vec2(x: 256, y: 356)
  let at = vec2(words.number(2), words.number(3))
  let k = words.number(4) / Wide
  let turn = words.number(5) * Pi / 180
  var file = "art/cards/" & words[1] & ".png"
  var w, h, n = 0.cint
  let raw = stbi_load(file.toCString, addr w, addr h, addr n, 4)
  if raw == nil: quit "can't read " & file
  var pixels = newSeq[uint8](int(w) * int(h) * 4)
  copyMem addr pixels[0], raw, len(pixels)
  stbi_image_free raw
  sprite s, pixels, int(w), int(h), Middle, at, k, turn
  for bar in [rect(136, 468, 240, 34), rect(96, 530, 320, 16), rect(126, 562, 260, 16)]:
    var corners = @[vec2(bar.x, bar.y), vec2(bar.x + bar.w, bar.y),
      vec2(bar.x + bar.w, bar.y + bar.h), vec2(bar.x, bar.y + bar.h)]
    for i in 0..<4: corners[i] = rotate(at + (corners[i] - Middle) * k, at, turn)
    fill s, corners, dyeOf(Pen)

proc linesOf(file: string): seq[string] {.raises.} =
  ## The script's, with every `use` replaced by the lines of its block.
  result = @[]
  let lines = readFile(file).split('\n')
  var isBlock = false
  for line in lines:
    if line.startsWith("block "): isBlock = true
    elif line == "end": isBlock = false
    elif isBlock: discard
    elif line.startsWith("use "):
      let head = "block " & line.substr(4)
      var isFound = false
      var isInside = false
      for other in lines:
        if other == head:
          isFound = true
          isInside = true
        elif other == "end": isInside = false
        elif isInside: add result, other
      if not isFound: quit "there is no " & head
    else: add result, line

proc drawFrames(file, folder: string; scenes: var seq[Scene]; wanted: seq[string])
    {.raises.} =
  var s = newPaper(1, 1)
  var name = ""
  proc keep(s: Paper; folder, name: string) =
    if len(name) > 0:
      var pixels = s.bytes
      save folder & "/" & name & ".png", pixels, s.width, s.height
      echo name
  for line in linesOf(file):
    var words: seq[string] = @[]
    for word in line.split(' '):
      if len(word) > 0: add words, word
    if len(words) > 0 and words[0] in FrameWords:
      if words[0] == "frame":
        keep s, folder, name
        name = if len(wanted) == 0 or words[1] in wanted: words[1] else: ""
        if len(name) > 0:
          s = newPaper(int(words.number(4)), int(words.number(5)))
          s.left = vec2(words.number(2), words.number(3))
      elif len(name) > 0:
        case words[0]
        of "clip": clipTo s, pointsOf(words, 1)
        of "unclip": unclip s
        of "fill": fill s, pointsOf(words, 2), colorOf(words[1])
        of "line": line s, pointsOf(words, 3), words.number(2), colorOf(words[1])
        of "shape":
          let i = scenes.find(words[1])
          picture s, scenes[i].pixels, scenes[i].empty, scenes[i].width, scenes[i].height,
            int(words.number(2)), int(words.number(3)), isBlack = true
        of "picture", "cut":
          let i = scenes.find(words[1])
          let none: seq[uint8] = @[]
          picture s, scenes[i].pixels, (if words[0] == "cut": scenes[i].empty else: none),
            scenes[i].width, scenes[i].height, int(words.number(2)), int(words.number(3))
        of "rim":
          let i = scenes.find(words[3])
          rim s, scenes[i].pixels, scenes[i].empty, scenes[i].width, scenes[i].height,
            int(words.number(4)), int(words.number(5)), words.number(2), colorOf(words[1])
        of "oval": fill s, oval(vec2(words.number(2), words.number(3)), words.number(4),
          words.number(5)), colorOf(words[1])
        of "hatch": hatch s, vec2(words.number(2), words.number(3)), words.number(4),
          words.number(5), words.number(6), words.number(7), colorOf(words[1])
        of "curve": curve s, pointsOf(words, 3), words.number(2), colorOf(words[1])
        of "star":
          let points = star(vec2(words.number(2), words.number(3)), words.number(4),
            words.number(5), int(words.number(6)), int(words.number(7)), words.number(8))
          fill s, points, colorOf(words[1])
        of "rays":
          rays s, vec2(words.number(2), words.number(3)), words.number(4), words.number(5),
            words.number(6), int(words.number(7)), int(words.number(8)), colorOf(words[1]),
            words.number(9), words.number(10)
        of "streaks":
          streaks s, vec2(words.number(2), words.number(3)), vec2(words.number(4),
            words.number(5)), words.number(6), words.number(7), int(words.number(8)),
            int(words.number(9)), colorOf(words[1])
        of "dots":
          dots s, vec2(words.number(2), words.number(3)), vec2(words.number(4), words.number(5)),
            words.number(6), colorOf(words[1])
        of "word": print s, words
        else: printCard s, words
  keep s, folder, name

proc main() {.raises.} =
  if paramCount() < 2: quit "comic SCRIPT FOLDER [NAME ...]"
  var scenes = readScript(paramStr(1))
  if not SDL_Init(SDL_INIT_VIDEO): raise Failure
  var wanted: seq[string] = @[]
  for i in 3..paramCount(): add wanted, paramStr(i)
  var isNeeded = newSeq[bool](len(scenes))
  var frame = ""
  for line in linesOf(paramStr(1)):
    let words = line.split(' ')
    if words[0] == "frame": frame = words[1]
    elif words[0] in ["picture", "cut", "shape", "rim"] and (len(wanted) == 0 or frame in wanted):
      isNeeded[scenes.find(words[if words[0] == "rim": 3 else: 1])] = true
  for i in 0..<len(scenes):
    if scenes[i].name in wanted: isNeeded[i] = true
  drawAll scenes, isNeeded
  for i in 0..<len(scenes):
    if scenes[i].name in wanted:
      save paramStr(2) & "/" & scenes[i].name & ".png", scenes[i].pixels, scenes[i].width,
        scenes[i].height
      echo scenes[i].name
  drawFrames paramStr(1), paramStr(2), scenes, wanted
  SDL_Quit()

try: main()
except ErrorCode as e: quit "comic: " & $e & " " & fromCString(SDL_GetError())
