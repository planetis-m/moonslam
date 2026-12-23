## Fixed scenes for `bench` and `pictures`: the stadium, six heroes in a row and
## the moon, without a match. The same frame number gives the same picture.

import std/[colors, paths]
from kit/ddcore import Mat4, Mat4Identity
import kit/types
import ../core/[points, pools]
from ../game/arena import TheArena, Cores, Lighthouses
from ../game/spawn import newWorld
from ../rig/maths import NoTurn
import ../rig/moon
from ../gfx/crowd import Someone, Watched, MoonIs, Happening, react
from ../gfx/greenery import Walker
from ../gfx/placing import standing
from ../picture/stage import Stage, Scoreboard, openStage, rest, update, draw, paintIn
from ../picture/buildings import Buildings, update, draw
from ../picture/effects import Effects, FloorDisc, begin
from ../picture/seen import Views, take, between
import ../gfx

type
  Scene* {.pure.} = enum
    NearDay, NearNight, FarDay, FarNight, South, NorthNight, Holes, Crowded,
    InCorner, Dusk, Fading, Opening

  Doll = object
    shape: ShapeId
    look: LookId
    bones: seq[Mat4]

  Set* = ref object
    ## Everything that is opened once. Large, therefore on the heap.
    stage*: Stage
    dolls: seq[Doll]
    moon: Doll
    face: MoonRig
    camera: Camera
    views: Views
    fx: Effects
    buildings: Buildings

const
  Shaders* = path"gfx/shaders/spv"
  Art* = path"art"
  MainScenes* = [NearDay, NearNight, FarDay, FarNight]
  Width* = 1920
  Height* = 1080
  Step: float64 = 1.0 / 60
  Friend = Color(0x4FD8FFFF)
  Foe = Color(0xFF5A4EFF'u32)
  Golden = Color(0xF6BD2EFF'u32)
  MoonSpot = Point(x: 4, z: 0)

func isFar*(s: Scene): bool = s in {FarDay, FarNight}

func nightOf(s: Scene): float64 =
  case s
  of NearNight, FarNight, NorthNight, InCorner: 1.0
  of Dusk: 0.5
  else: 0.0

func middleOf(s: Scene): Point =
  case s
  of FarDay, FarNight: Point(x: 0, z: 0)
  of South: Point(x: -20, z: 26)
  of NorthNight: Point(x: 15, z: -24)
  else: Point(x: -3, z: 4)

proc openSet*(r: var Renderer; art = Art): Set {.raises.} =
  proc doll(r: var Renderer; art: Path; name: string; m: Material): Doll
      {.nimcall, raises.} =
    let s = readShape(art / path("models/" & name & ".glb"),
      art / path("cuts/" & name & ".cut"))
    result = Doll(shape: r.openShape(s), look: r.openLook(lookOf(m)),
      bones: newSeq[Mat4](s.bones.len))
    for i in 0..<s.bones.len: result.bones[i] = Mat4Identity
    r.prepare(result.look, skinned = true, outline = true, fades = true)
  result = Set(stage: openStage(r, art), dolls: @[],
    moon: r.doll(art, "render_moon_moon.shape", Moon),
    face: initMoon(1), camera: openCamera(16 / 9))
  for (name, m) in [("digby", Digby), ("halley", Halley), ("khep", Khep),
      ("mira", Mira), ("moss", Moss), ("nox", Nox)]:
    result.dolls.add r.doll(art, "heroes_" & name & ".body", m)
  for w in TheArena.walls:
    r.walls.add Blocker(a: w.a, b: w.b, radius: float64(w.r), height: 2.4)

proc moonNumbers(face: MoonRig): seq[Vec4] =
  result = newSeq[Vec4](49)
  result[0] = face.at
  result[1] = face.light
  result[2] = face.face.lids
  result[3] = face.face.wrinkles
  result[4] = face.gaze[0]
  result[5] = face.gaze[1]
  result[6] = face.spin
  for i in 7..8: result[i] = vec4(0.85, 0.85, 0.95, float32(i - 7))
  let turned = face.turned
  result[12] = vec4(turned.x.x, turned.x.y, turned.x.z, 0)
  result[13] = vec4(turned.y.x, turned.y.y, turned.y.z, 0)
  result[14] = vec4(turned.z.x, turned.z.y, turned.z.z, 0)
  for i in 0..<5:
    result[15 + i] = vec4(face.face.upper[i].x, face.face.upper[i].y, 0, 0)
    result[20 + i] = vec4(face.face.lower[i].x, face.face.lower[i].y, 0, 0)
  for i in 25..<37: result[i] = vec4(1, 1, 1, 1)

proc start*(s: Set; scene: Scene) =
  s.camera = openCamera(16 / 9)
  s.camera.snapFar(if scene.isFar: 1.0 else: 0.0)
  s.camera.cut(middleOf(scene))
  s.stage.rest float32(nightOf(scene))
  s.face = initMoon(1)
  # A match that never moves on: only its buildings show.
  s.views.take newWorld(5), 0, 0
  s.views.between 1, s.fx.seen
  s.fx.night = float32(nightOf(scene))
  s.buildings = Buildings()

proc eye*(s: Set): Eye = s.camera.eye

proc corner*(scene: Scene): Corner =
  ## The small second view, which only one scene has.
  if scene == InCorner:
    let core = Cores[1]
    let eye = lookingAt(vec3(core.x - 6, 7, 13), vec3(core.x, 1.5, 0), 34, 1.6)
    result = Corner(eye: eye, box: rect(1380, 560, 480, 300))
  else: result = Corner()

proc put*(s: Set; r: var Renderer; scene: Scene; frame: int) {.raises.} =
  ## Moves the scene to `frame` and adds it, for `r.finish(s.eye, 1/60)`.
  let middle = middleOf(scene)
  let night = nightOf(scene)
  let now = 40 + float64(frame) * Step
  s.camera.update(Step, middle, 0, point(0, 0), false,
    MoonAt(p: MoonSpot, h: 0), true)
  var people: seq[Someone] = @[]
  var walkers: seq[Walker] = @[]
  for i in 0..<s.dolls.len:
    var p = point(middle.x + float32(i) * 2.6 - 6.5, middle.z - 1.5)
    if scene == Crowded:
      case i
      of 1: p = point(middle.x, middle.z - 1.2)
      of 2: p = point(middle.x - 1.4, middle.z + 0.3)
      of 4: p = point(middle.x + 0.9, middle.z + 0.7)
      else: discard
    people.add Someone(p: p, team: i div 3)
    walkers.add Walker(id: i, p: p, v: point(4, 0), startles: true)
  let watched = Watched(now: now, dt: Step, night: night, team: 0,
    moon: MoonIs.Playing, moonAt: vec3(4, 2.8, 0), moonAge: 9, heroes: people)
  if frame == 2: s.stage.crowd.react(Happening.Slam, true, MoonSpot)
  s.fx.eye = s.eye
  s.fx.focus = s.camera.focus
  s.fx.begin float32(now), float32(Step)
  let holes = scene == Holes
  if holes:
    s.fx.frame.discs.add FloorDisc(p: point(-9, -2), r: 5.2, inner: 1.75,
      angle: 0.9, color: Friend)
    s.fx.frame.discs.add FloorDisc(p: point(3, 8), r: 5, inner: 2, isOver: true)
  s.buildings.update s.fx
  s.stage.update(r, s.fx, watched, walkers, Scoreboard(homeward: float32(47.5 - now),
    isFriendly: true, left: 9, health: [0.8'f32, 0.4'f32]))
  var lamps: seq[Lamp] = @[]
  for team in 0..1:
    lamps.add Lamp(kind: Core, p: Cores[team])
    for p in Lighthouses[team]:
      lamps.add Lamp(kind: Lighthouse, p: p)

  r.begin()
  r.lighting.light(Sky(now: now, dt: Step, night: night, focus: s.camera.focus,
    far: s.camera.far, moon: MoonAt(p: MoonSpot, h: 2.8), moonShines: true,
    lamps: lamps))
  if scene == Opening: discard s.stage.paintIn(r, 1.4)
  s.stage.draw(r)
  if holes: r.openFloor(people[0].p, 2.2)
  s.buildings.draw s.stage, r, s.fx

  let e = s.eye
  s.face.update(MoonView(dt: float32(Step), at: vec3(4, 2.8, 0), turn: NoTurn,
    look: e.at, eye: e.at, right: e.right), s.moon.bones)
  r.draw(Figure(shape: s.moon.shape, look: s.moon.look, clear: Moon,
    outline: true, team: Golden), s.moon.bones, moonNumbers(s.face))
  const Still = [Vec4(), Vec4(), Vec4(x: 0, y: 1, z: 0, w: 0), Vec4()]
  for i in 0..<s.dolls.len:
    let low = if i == 0 and holes: -1.6 else: 0.0
    let fades = scene == Fading and i >= 2 and i <= 4
    r.draw(Figure(shape: s.dolls[i].shape, look: s.dolls[i].look,
      place: standing(float64(people[i].p.x), low, float64(people[i].p.z), 0), outline: true,
      yours: i == 1, team: if i < 3: Friend else: Foe,
      fade: if i == 2: Gone elif i == 3: Glass else: Hidden,
      faded: if fades: 0.6 else: 0, flash: if fades and i == 4: 0.5 else: 0),
      s.dolls[i].bones, Still)
