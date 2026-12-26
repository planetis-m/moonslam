## The renderer, drawn offscreen and read back. Its shapes are made here.

import std/[colors, math, paths, syncio]
import checks
import kit/[geometry, sdl]
from ../core/kinds import ItemKind
import ../core/points
from ../game/arena import TheArena
import ../gfx
from ../gfx/device import ShaderFormat
import ../gfx/floorturns
from ../gfx/crowd import Watched
from ../picture/stage import Stage, Scoreboard, openStage, rest, update, draw
from ../picture/effects import Effects, begin

const
  Width = 480
  Height = 320
  Orange = Color(0xFF8000FF'u32)
  Cyan = Color(0x4FD8FFFF)

func near(a, b: float32; by: float32 = 1e-3): bool = abs(a - b) <= by

func pixel(picture: seq[uint8]; x, y: int): array[3, int] =
  let i = (y * Width + x) * 4
  result = [int(picture[i]), int(picture[i + 1]), int(picture[i + 2])]

func isNear(c: array[3, int]; r, g, b, by: int): bool =
  abs(c[0] - r) <= by and abs(c[1] - g) <= by and abs(c[2] - b) <= by

func differing(a, b: seq[uint8]): int =
  ## Pixels that changed visibly.
  result = 0
  for i in 0..<Width * Height:
    var d = 0
    for k in 0..2: d += abs(int(a[i * 4 + k]) - int(b[i * 4 + k]))
    if d > 24: inc result

proc pixelAt(picture: seq[uint8]; eye: Eye; p: Vec3): array[3, int] =
  let s = onScreen(eye, p)
  result = picture.pixel(int((s.x + 1) * 0.5 * float32(Width)),
    int((1 - s.y) * 0.5 * float32(Height)))

proc box(w, h, d: float32): Shape =
  ## A box standing on the ground.
  var positions, normals: seq[Vec3] = @[]
  var triangles: seq[uint32] = @[]
  for axis in 0..2:
    for side in 0..1:
      let s: float32 = if side == 1: 1 else: -1
      let first = uint32(positions.len)
      for k in 0..3:
        let a: float32 = if k == 1 or k == 2: 1 else: -1
        let b: float32 = if k > 1: 1 else: -1
        var p = [0'f32, 0'f32, 0'f32]
        var n = [0'f32, 0'f32, 0'f32]
        p[axis] = s
        p[(axis + 1) mod 3] = a * s
        p[(axis + 2) mod 3] = b
        n[axis] = s
        add positions, vec3(p[0] * w, (p[1] + 1) * h, p[2] * d)
        add normals, vec3(n[0], n[1], n[2])
      for i in [0'u32, 1'u32, 2'u32, 0'u32, 2'u32, 3'u32]:
        add triangles, first + i
  result = plainShape(positions, normals, triangles)

proc floorTestShape(): Shape =
  let up = vec3(0, 1, 0)
  result = plainShape(@[vec3(-30, 0, -30), vec3(-30, 0, 30), vec3(30, 0, 30),
    vec3(30, 0, -30)], @[up, up, up, up],
    @[0'u32, 1'u32, 2'u32, 0'u32, 2'u32, 3'u32])

proc moved(x, y, z: float32): Mat4 = translation(vec3(x, y, z))

proc checkCamera() =
  var c = openCamera(1.5)
  c.cut(point(3, 4))
  c.update(0, point(3, 4), 0, point(0, 0), false,
    MoonAt(p: point(0, 0), h: 0), false)
  # Picking undoes projecting.
  let spot = onScreen(c.eye, vec3(5, 0, 1))
  let back = c.pick(spot.x, spot.y)
  check near(float32(back.x), 5, 0.01) and near(float32(back.z), 1, 0.01)

proc checkShift() =
  ## A shifted lens moves every point by the same amount, and back.
  var eye = lookingAt(vec3(0, 12, 14), vec3(1, 0, 0), 35, 1.5)
  let p = vec3(2, 1, -3)
  let before = onScreen(eye, p)
  eye.shiftX = 0.4
  eye.shiftY = -0.25
  let after = onScreen(eye, p)
  check near(after.x, before.x + 0.4) and near(after.y, before.y - 0.25)
  check near(after.z, before.z)
  let clip = projection(eye) * viewMatrix(eye) * vec4(p.x, p.y, p.z, 1)
  check near(clip.x / clip.w, after.x) and near(clip.y / clip.w, after.y)
  let back = unprojection(eye) * vec4(after.x, after.y, clip.z / clip.w, 1)
  check near(back.x / back.w, p.x, 0.01) and near(back.y / back.w, p.y, 0.01)
  check near(back.z / back.w, p.z, 0.01)
  let way = normalize(p - eye.at) - rayThrough(eye, after.x, after.y)
  check length(way) < 1e-3

proc checkShapes() {.raises.} =
  let s = box(1, 1, 1)
  check s.vertices.len == 24
  # All twelve edges of a box are drawn, once each.
  check strokes(s, s.triangles).len == 12
  var refused = false
  try: discard parseShape("not a model")
  except ErrorCode: refused = true
  check refused

proc checkTempo() =
  let steps = stepsFor(1.0, 1920.0 * 1080)
  # Six frames that take the card 30 ms: down to the first step that fits.
  var t = openTempo(steps)
  check t.at == 0
  for i in 1..5: check not t.frame(1.0 / 30, 1.0 / 60, 0.001, card = 0.03)
  check t.frame(1.0 / 30, 1.0 / 60, 0.001, card = 0.03)
  check t.at == 4
  # 4 ms each: up again, but it is slow to retry what failed.
  var firstUp = 0
  for i in 1..60 * 60:
    if t.frame(1.0 / 60, 1.0 / 60, 0.001, card = 0.004) and firstUp == 0:
      firstUp = i
      check t.at == 1
  check firstUp > 8 * 60 and firstUp < 12 * 60
  check t.at == 0
  # What a machine managed last time is where it starts.
  check openTempo(steps, steps[5].work).at == 5

proc checkPictures(r: var Renderer) {.raises.} =
  let block1 = r.openShape(box(1, 1, 1))
  let floor = r.openShape(box(30, 0.05, 30))
  let look = r.openLook(Look(inks: @[Tones(light: Orange,
    shade: shadeOf(Orange))], sides: @[0]))
  let plain = r.openLook(Look(inks: @[Tones(light: Orange,
    shade: shadeOf(Orange))]))
  let paper = r.openLook(Look(inks: @[Tones(light: colWhite,
    shade: Color(0x9080C0FF'u32))]))
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0.5, 0), 35, 1.5)
  let day = Sky(now: 1, dt: 1, focus: point(0, 0))
  r.lighting.light(day)

  # Nothing but the sky.
  r.begin()
  let empty = r.finishAndRead(eye, 0.016)

  # A block in the middle covers it, in its own hue.
  r.begin()
  r.draw(Figure(shape: block1, look: plain))
  let one = r.finishAndRead(eye, 0.016)
  check r.counts.figures == 1
  check differing(empty, one) > 1500
  let c = one.pixelAt(eye, vec3(0, 2, 0))
  check c[0] > c[2], $c[0] & " " & $c[1] & " " & $c[2]
  check isNear(one.pixel(4, 4), empty.pixel(4, 4)[0], empty.pixel(4, 4)[1],
    empty.pixel(4, 4)[2], 12)

  # It throws a shadow on the floor.
  r.begin()
  r.draw(Figure(shape: floor, look: paper, place: moved(0, -0.1, 0)))
  r.draw(Figure(shape: block1, look: plain, shadow: false))
  let bare = r.finishAndRead(eye, 0.016)
  r.begin()
  r.draw(Figure(shape: floor, look: paper, place: moved(0, -0.1, 0)))
  r.draw(Figure(shape: block1, look: plain))
  let shaded = r.finishAndRead(eye, 0.016)
  check r.counts.shadowTriangles > 0
  check differing(bare, shaded) > 200

  # The team colours the ink named in `sides`.
  r.begin()
  r.draw(Figure(shape: block1, look: look, team: Cyan))
  let ours = r.finishAndRead(eye, 0.016)
  let t = ours.pixelAt(eye, vec3(0, 2, 0))
  check t[2] > t[0]

  # Copies share one call, and figures out of sight take none.
  r.begin()
  for i in 0..<300:
    r.draw(Figure(shape: block1, look: plain, shadow: false,
      place: moved(float32(i mod 20) - 10, 0, float32(i div 20) - 7)))
  r.draw(Figure(shape: block1, look: plain, place: moved(500, 0, 0)))
  discard r.finishAndRead(eye, 0.016)
  check r.counts.figures == 301
  check r.counts.drawCalls == 2, $r.counts.drawCalls  # surfaces and lines
  check r.counts.triangles <= 300 * 12

  # Every way of drawing a figure works: outlined, fading, glass, hidden.
  for fade in Fade:
    r.begin()
    r.draw(Figure(shape: block1, look: look, team: Cyan, outline: true,
      fade: fade, faded: 0.5))
    let half = r.finishAndRead(eye, 0.016)
    check differing(half, empty) > 300, $ord(fade)
  r.walls = @[Blocker(a: point(-3, 3), b: point(3, 3), radius: 0.5, height: 6)]
  let wall = r.openShape(box(3, 3, 0.5))
  r.begin()
  r.draw(Figure(shape: wall, look: paper, place: moved(0, 0, 3)))
  let screen = r.finishAndRead(eye, 0.016)
  for yours in [false, true]:
    r.begin()
    r.draw(Figure(shape: wall, look: paper, place: moved(0, 0, 3)))
    r.draw(Figure(shape: block1, look: look, team: Cyan, outline: true,
      yours: yours))
    let through = r.finishAndRead(eye, 0.5)
    check differing(screen, through) > 50, "hidden figure not drawn"

proc checkEffects(r: var Renderer) {.raises.} =
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 35, 1.5)
  r.begin()
  let empty = r.finishAndRead(eye, 0.016)
  # A burst of eight points in the air, a third of its life gone.
  let pop = r.openEffect("pop", 6)
  let red = float32(0xFF0000)
  r.begin()
  addEffect r, Air, pop, [vec4(0, 1, 0, 0), vec4(0, 0, 0, 0), vec4(0, 0, 0, 0),
    vec4(1.5, 0, 0.3, 8), vec4(0, 1, 0.1, 0), vec4(red, red, red, red)]
  check differing(empty, r.finishAndRead(eye, 0.016)) > 100

proc checkHud(r: var Renderer) {.raises.} =
  var hud = openHud(r)
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 35, 1.5)
  r.begin()
  r.addRect(hud, rect(20, 30, 100, 40), Color(0x00FF00FF))
  r.addRect(hud, rect(200, 30, 100, 40), Color(0x0000FFFF), 12,
    Border(width: 4, color: colWhite))
  let p = r.finishAndRead(eye, 0.016)
  check isNear(p.pixel(70, 50), 0, 255, 0, 1)
  check isNear(p.pixel(250, 50), 0, 0, 255, 1)
  check isNear(p.pixel(202, 50), 255, 255, 255, 2)
  # Rounded away.
  check not isNear(p.pixel(201, 31), 255, 255, 255, 8)

  # Letters cover part of their box, in their colour, and keep to the clip.
  let face = hud.openFace([path("art/fonts/instrument-sans-560.ttf")])
  let style = TextStyle(face: face, size: 30, color: Color(0x00FF00FF))
  let size = r.measure(hud, "HHH", style)
  check size > 30 and size < 120
  for clipped in [false, true]:
    hud.clip = if clipped: rect(0, 0, 5, 5) else: Rect()
    r.begin()
    r.addText(hud, "HHH", 20, 100, style)
    let q = r.finishAndRead(eye, 0.016)
    var green = 0
    for y in 100..<140:
      for x in 20..<20 + int(size):
        if isNear(q.pixel(x, y), 0, 255, 0, 2): inc green
    check (green > 200) != clipped, $green
  hud.close()

proc reach(picture: seq[uint8];
    wanted: proc(c: array[3, int]): bool {.nimcall.}): array[4, int] =
  ## Left, top, right and bottom of the pixels that are `wanted`.
  result = [Width, Height, -1, -1]
  for y in 0..<Height:
    for x in 0..<Width:
      if wanted(picture.pixel(x, y)):
        result = [min(result[0], x), min(result[1], y), max(result[2], x),
          max(result[3], y)]

proc checkText(r: var Renderer) {.raises.} =
  let faces = newFaces()
  let face = faces.openFace([path("art/fonts/instrument-sans-560.ttf")])
  # Widths grow with the size and need no renderer.
  let wide = faces.measure(face, "How it works", 100)
  check wide > 400 and wide < 900
  check near(faces.measure(face, "How it works", 10), wide / 10, 1e-2)
  check near(faces.measure(face, "How it works", 100, 2), wide + 22, 1e-2)
  check faces.measure(face, "", 100) == 0

  var hud = openHud(r, faces)
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 35, 1.5)
  func green(c: array[3, int]): bool {.nimcall.} =
    c[1] > 200 and c[0] < 60 and c[2] < 60
  func red(c: array[3, int]): bool {.nimcall.} =
    c[0] > 128 and c[1] < 60 and c[2] < 60
  # An outline is even around its letter.
  for size in [40'f32, 100'f32]:
    r.begin()
    r.addRect(hud, rect(0, 0, 480, 320), Color(0x0000FFFF))
    r.addText(hud, "H", 100, 60, TextStyle(face: face, size: size,
      stroke: 12, color: Color(0x00FF00FF), strokeColor: Color(0xFF0000FF'u32)))
    let p = r.finishAndRead(eye, 0.016)
    let (a, b) = (p.reach(green), p.reach(red))
    for side in 0..3:
      let gap = abs(a[side] - b[side])
      check gap >= 5 and gap <= 7, $size & " side " & $side & ": " & $gap
  hud.close()

proc checkHudShapes(r: var Renderer) {.raises.} =
  var hud = openHud(r)
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 35, 1.5)
  const (Green, Black) = (Color(0x00FF00FF), Color(0x000000FF))
  r.begin()
  r.addRect(hud, rect(0, 0, 480, 320), Black)
  r.addTriangle(hud, vec2(20, 20), vec2(60, 20), vec2(20, 60), Green)
  # A square with a square hole, both the same way round.
  let ring = [vec2(100, 20), vec2(140, 20), vec2(140, 60), vec2(100, 60),
    vec2(110, 30), vec2(130, 30), vec2(130, 50), vec2(110, 50)]
  r.addShape(hud, ring, Green, [4, 8], EvenOdd)
  var beside: seq[Vec2] = @[]
  for p in ring: add beside, vec2(p.x + 60, p.y)
  r.addShape(hud, beside, Green, [4, 8], NonZero)
  # A quarter of a ring, from the top to the right.
  r.addArc(hud, vec2(260, 40), 10, 20, 0, 0.25, Green)
  r.addRect(hud, rect(300, 20, 100, 40), Black, colWhite, way = Across)
  # Its last column is covered by half.
  r.addShape(hud, [vec2(420, 20), vec2(430.5, 20), vec2(430.5, 40),
    vec2(420, 40)], colWhite)
  # Turned a quarter about its corner, and twice as large.
  hud.pose = Pose(about: vec2(100, 100), turn: float32(PI / 2), zoom: 2)
  r.addRect(hud, rect(100, 100, 20, 5), Green)
  hud.pose = Pose()
  r.clipTo(hud, rect(200, 100, 40, 40), 20)
  r.addRect(hud, rect(180, 80, 100, 100), Green)
  hud.clipToAll()
  r.addRect(hud, rect(300, 100, 10, 10), Green)
  let p = r.finishAndRead(eye, 0.016)
  func isGreen(p: seq[uint8]; x, y: int): bool =
    isNear(p.pixel(x, y), 0, 255, 0, 1)
  func isBlack(p: seq[uint8]; x, y: int): bool =
    isNear(p.pixel(x, y), 0, 0, 0, 1)
  check p.isGreen(25, 25) and p.isBlack(55, 55)
  check isNear(p.pixel(30, 49), 0, 128, 0, 2), "a slanted edge"
  check p.isGreen(105, 40) and p.isBlack(120, 40) and p.isBlack(150, 40)
  check p.isGreen(180, 40), "no hole without the even-odd rule"
  check p.isGreen(270, 29) and p.isBlack(270, 51) and p.isBlack(250, 29)
  check p.isBlack(262, 37), "inside the ring"
  check isNear(p.pixel(350, 40), 128, 128, 128, 3)
  check p.pixel(310, 25)[0] < 40 and p.pixel(390, 25)[0] > 215
  check isNear(p.pixel(430, 30), 128, 128, 128, 2) and p.isBlack(431, 30)
  check p.isGreen(95, 135) and p.isBlack(105, 135) and p.isBlack(95, 142)
  check p.isGreen(220, 120) and p.isBlack(203, 103) and p.isGreen(305, 105)
  hud.close()

proc checkCovered(r: var Renderer) {.raises.} =
  ## Your figure shows through one that stands before it, others don't; parts
  ## of a group have a single line around them.
  let shape = r.openShape(box(1, 1, 1))
  proc plainInk(r: var Renderer; color: Color): LookId {.raises.} =
    r.openLook(Look(inks: @[Tones(light: color, shade: color)], lift: 1,
      hasPen: false))
  let green = r.plainInk(Color(0x20C020FF))
  let grey = r.plainInk(Color(0x808080FF'u32))
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 30, 1.5)
  var seen: array[3, int] = [0, 0, 0]
  for k in 0..2:
    r.begin()
    r.draw(Figure(shape: shape, look: green, outline: true, yours: k > 0,
      team: Cyan, place: moved(0, 0, -1)))
    r.draw(Figure(shape: shape, look: grey, outline: true, team: Orange,
      place: moved(0, 0, if k == 2: -3.2'f32 else: 1.2'f32)))
    let p = r.finishAndRead(eye, 0.016)
    for i in 0..<Width * Height:
      if int(p[i * 4 + 1]) > int(p[i * 4]) + 60 and
          int(p[i * 4 + 1]) > int(p[i * 4 + 2]) + 60: inc seen[k]
  # Uncovered, covered but yours, covered.
  check seen[2] > seen[0] + 300, $seen[2] & " " & $seen[0]
  check abs(seen[1] - seen[2]) < seen[2] div 6, $seen[1] & " " & $seen[2]

  # Two overlapping boxes: the line where they meet goes when they belong
  # together.
  var lines: array[2, int] = [0, 0]
  for k in 0..1:
    r.begin()
    for x in [-0.6'f32, 0.6'f32]:
      r.draw(Figure(shape: shape, look: grey, outline: true, team: Cyan,
        group: if k == 1: 7 else: 0, place: moved(x, if x > 0: 0.5'f32 else: 0'f32, 0)))
    let p = r.finishAndRead(eye, 0.016)
    for i in 0..<Width * Height:
      if int(p[i * 4 + 2]) > int(p[i * 4]) + 90: inc lines[k]
  check lines[1] > 100 and lines[0] > lines[1] + 20, $lines[0] & " " & $lines[1]

proc checkPaintingIn(r: var Renderer) {.raises.} =
  ## Plain and cheap looks start as bare paper and end as they were.
  let shape = r.openShape(box(1, 1, 1))
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 30, 1.5)
  for cheap in [false, true]:
    let look = r.openLook(Look(inks: @[Tones(light: Color(0x2040C0FF),
      shade: Color(0x2040C0FF))], lift: 1, plain: true, cheap: cheap,
      hasPen: false))
    proc middle(r: var Renderer; shape: ShapeId; look: LookId; eye: Eye): int {.raises.} =
      r.begin()
      r.draw(Figure(shape: shape, look: look))
      let p = r.finishAndRead(eye, 0.016)
      result = int(p[(Height div 2 * Width + Width div 2) * 4])
    let dry = r.middle(shape, look, eye)
    r.paintIn(look, vec4(0, -9, 0.75, 0.5))
    let bare = r.middle(shape, look, eye)
    r.paintIn(look, vec4(0, 2.6, 0.75, 0.5))
    let done = r.middle(shape, look, eye)
    r.paintIn(look, Dry)
    let after = r.middle(shape, look, eye)
    check bare > 200 and dry < 120, $bare & " " & $dry
    check abs(done - dry) < 12 and after == dry, $done & " " & $after

proc checkPreparing(threads: bool) {.raises.} =
  ## Pipelines are opened on worker threads, or one a call without them, and
  ## looks that draw alike share theirs.
  var r = openRenderer(64, 64, path("gfx/shaders"))
  if not threads: r.pipelines.threads = 0
  let before = r.toPrepare
  let look = r.openLook(lookOf(Pebble))
  r.prepare(look, skinned = false)
  let all = r.toPrepare
  check all >= before + 2
  r.prepare(look, skinned = false)
  let same = r.openLook(lookOf(Pebble))
  r.prepare(same, skinned = false)
  check r.toPrepare == all, "asked for twice"
  let isMore = r.prepareNext()
  # The threads may have opened them all by now.
  if not threads: check isMore and r.toPrepare == all - 1
  while r.prepareNext(): SDL_Delay(1)
  check r.toPrepare == 0 and not r.prepareNext()
  check r.pipelines.late == 0
  r.close()

proc checkOpenFloor(r: var Renderer) {.raises.} =
  ## Below an opening of the floor a figure shows, and only there.
  let ground = r.openShape(floorTestShape())
  let shape = r.openShape(box(1, 1, 1))
  let floor = r.openLook(lookOf(Floor))
  let look = r.openLook(Look(inks: @[Tones(light: Orange,
    shade: shadeOf(Orange))], hasPen: false))
  let eye = lookingAt(vec3(0, 20, 1), vec3(0, 0, 0), 35, 1.5)
  let numbers = newSeq[Vec4](35)
  var pictures: seq[seq[uint8]] = @[]
  for k in 0..3:
    r.begin()
    r.draw(Figure(shape: ground, look: floor, shadow: false), [], numbers)
    for outline in [false, true]:
      # Two boxes whose tops are a metre below the ground.
      r.draw(Figure(shape: shape, look: look, outline: outline, team: Cyan,
        place: moved(if outline: 3'f32 else: -3'f32, -3, 0)))
    if k == 1:
      r.openFloor(point(-3, 0), 3)
      r.openFloor(point(3, 0), 3)
    elif k == 2: r.openFloor(point(-6, 0), point(1, 0), 0, 6, 3)
    elif k == 3: r.openFloor(point(-6, -3), point(0, -3), point(-6, 3))
    add pictures, r.finishAndRead(eye, 0.016)
  proc isOrange(c: array[3, int]): bool = c[0] > c[2] + 60
  for x in [-3'f32, 3'f32]:
    check pictures[0].pixelAt(eye, vec3(x, -1, 0)) != pictures[1].pixelAt(eye, vec3(x, -1, 0))
    check isOrange(pictures[1].pixelAt(eye, vec3(x, -1, 0))), "a box in a hole"
  check isOrange(pictures[2].pixelAt(eye, vec3(-3, -1, 0)))
  check pictures[2].pixelAt(eye, vec3(3, -1, 0)) == pictures[0].pixelAt(eye, vec3(3, -1, 0))
  check pictures[1].pixelAt(eye, vec3(0, 0, 5)) == pictures[0].pixelAt(eye, vec3(0, 0, 5))
  check isOrange(pictures[3].pixelAt(eye, vec3(-3.6, -1, -0.6)))
  check pictures[3].pixelAt(eye, vec3(-1, 0, 2)) == pictures[0].pixelAt(eye, vec3(-1, 0, 2))

proc checkFloorTurns(r: var Renderer) {.raises.} =
  ## A disc of the floor starts and ends its turn without a jump, and lies open
  ## only between its radii and up to the arena's edge.
  let pieces = openFloorPieces(r)
  let ground = r.openShape(floorTestShape())
  let floor = r.openLook(lookOf(Floor))
  let numbers = newSeq[Vec4](35)
  proc shown(r: var Renderer; eye: Eye; turns: openArray[FloorTurn]): seq[uint8] {.closure, raises.} =
    r.begin()
    r.draw(Figure(shape: ground, look: floor, shadow: false), [], numbers)
    r.draw(pieces, turns, numbers)
    result = r.finishAndRead(eye, 0.016)
  let eye = lookingAt(vec3(3, 20, 1), vec3(3, 0, 0), 35, 1.5)
  let bare = r.shown(eye, [])
  let p = point(3, 0)
  proc turning(p: Point; angle: float32): FloorTurn =
    FloorTurn(p: p, r: 4, inner: 1.75, angle: angle, color: Cyan)
  proc open(p: Point; r, inner: float32): FloorTurn =
    FloorTurn(p: p, r: r, inner: inner, over: true)
  let first = r.shown(eye, [turning(p, 0)])
  let half = r.shown(eye, [turning(p, Pi / 2)])
  let last = r.shown(eye, [turning(p, Pi)])
  let over = r.shown(eye, [open(p, 4, 1.75)])
  check differing(bare, first) == 0, "the disc jumps up"
  check differing(bare, half) > 20000, "no hole"
  check differing(bare, last) > 8000, "the same side again"
  check differing(last, over) < 500, "it jumps as it lands"
  for x in [-2'f32, 3, 7.5]:           # outside, inside the inner radius, outside
    check over.pixelAt(eye, vec3(x, 0, 0)) == bare.pixelAt(eye, vec3(x, 0, 0))
  # A closed one takes no place among the four that are drawn.
  check r.shown(eye, [open(p, 4, 3.99)]) == bare
  let five = [open(p, 4, 3.99), open(p, 1, 0), open(p, 1, 0), open(p, 1, 0), open(p, 1, 0),
    open(p, 1, 0)]
  discard r.shown(eye, five)
  check r.counts.figures == 5
  # A metre from the edge.
  let e = TheArena.edges[0]
  let at = offset(point(0, 0), e.normal, 1 - e.d)
  let there = lookingAt(vec3(at.x, 20, at.z + 1), vec3(at.x, 0, at.z), 35, 1.5)
  let (a, b) = (r.shown(there, []), r.shown(there, [open(at, 4, 0)]))
  for k in [-1.2'f32, -0.8, 3.8, 4.3]:
    let q = offset(at, e.normal, k)
    let v = vec3(q.x, 0, q.z)
    check (a.pixelAt(there, v) != b.pixelAt(there, v)) == (abs(k) < 4 and k > -1), $k

proc checkCorner(r: var Renderer) {.raises.} =
  ## A second view of the frame covers its box and nothing else.
  var hud = openHud(r)
  let shape = r.openShape(box(1, 1, 1))
  let look = r.openLook(lookOf(Plain))
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 35, 1.5)
  let there = lookingAt(vec3(40, 8, 8), vec3(40, 1, 0), 35, 1.5)
  var pictures: array[3, seq[uint8]] = [@[], @[], @[]]
  for k in 0..2:
    r.begin()
    r.draw(Figure(shape: shape, look: look))
    if k < 2: r.draw(Figure(shape: shape, look: look, place: moved(40, 0, 0)))
    r.addRect(hud, rect(300, 40, 20, 20), Color(0x00FF00FF))
    # Partly beyond the right edge.
    pictures[k] = if k == 0: r.finishAndRead(eye, 0.016)
      else: r.finishAndRead(eye, 0.016,
        Corner(eye: there, box: rect(290, 20, 210, 140)))
  check isNear(pictures[1].pixel(310, 50), 0, 255, 0, 1), "under the HUD"
  var inside, box1 = 0
  for y in 0..<Height:
    for x in 0..<Width:
      let (a, b) = (pictures[0].pixel(x, y), pictures[1].pixel(x, y))
      if x >= 290 and y >= 20 and y < 160:
        if a != b: inc inside
        if b != pictures[2].pixel(x, y): inc box1
      else: check a == b, "changed outside the corner"
  check inside > 500, $inside
  check box1 > 1000 and box1 < 150 * 140, $box1
  hud.close()

proc checkLooks(r: var Renderer) {.raises.} =
  let block1 = r.openShape(box(1, 1, 1))
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 35, 1.5)
  r.lighting.light(Sky(now: 1, dt: 1, focus: point(0, 0)))
  var numbers = newSeq[Vec4](80)
  for i in 0..<numbers.len: numbers[i] = vec4(0, 0, 0, 0)
  # Each material's shaders are there and the GPU takes them.
  for m in Material:
    let skinned = m <= Sputnik or m in {Mira, Moss, Newt, Nox, Thump,
      Moon, Tower, Core, Crab, WarmCrab, Works, Around, Notice,
      OpenUmbrella}
    let known = lookOf(m)
    let look = r.openLook(known)
    check known.sides.len <= 2
    for ink in known.sides: check ink < known.inks.len
    let single = known.hasPen and not known.cheap and not known.plain
    r.prepare(look, skinned, outline = single, fades = single)
  # A look's shared numbers reach the frame that follows.
  let around = r.openLook(lookOf(Gong))
  r.share(around, numbers)
  r.begin()
  r.draw(Figure(shape: block1, look: around), [], [vec4(0, 1, 99, 0)])
  discard r.finishAndRead(eye, 0.016)
  check r.counts.figures == 1

proc checkSoftWalls(r: var Renderer) {.raises.} =
  # Someone else's figure behind a wall is a silhouette in its team's colour;
  # behind something soft it keeps its own.
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 40, 1.5)
  let look = r.openLook(Look(inks: @[Tones(light: Color(0x20C020FF),
    shade: Color(0x20C020FF))], lift: 1))
  let grey = r.openLook(lookOf(Pebble))
  let figure = r.openShape(box(1, 1, 1))
  let wall = r.openShape(box(4, 2, 0.4))
  var green: array[2, int] = [0, 0]
  for i in 0..1:
    r.walls = @[Blocker(a: point(-2, 1.4), b: point(2, 1.4), radius: 0.3,
      height: 2.1, soft: i == 1)]
    r.lighting.light(Sky(now: 1, dt: 0.016))
    r.begin()
    r.draw(Figure(shape: wall, look: grey, place: moved(0, 1, 1.4)))
    r.draw(Figure(shape: figure, look: look, place: moved(0, 0.5, 0),
      outline: true, team: Color(0xFF5A4EFF'u32)))
    let picture = r.finishAndRead(eye, 0.016)
    for k in 0..<Width * Height:
      let red = int(picture[k * 4])
      if int(picture[k * 4 + 1]) > red + 60: inc green[i]
  check green[1] > green[0] + 100
  r.walls = @[]
  # What hides the others for one frame doesn't hide itself.
  var bare: array[2, int] = [0, 0]
  for i in 0..1:
    r.lighting.light(Sky(now: 1, dt: 0.016))
    r.begin()
    hide r, Blocker(a: point(0, 0), b: point(0, 0), radius: 1, height: 2,
      group: 7, soft: i == 0)
    r.draw(Figure(shape: figure, look: look, place: moved(0, 0.5, 0),
      outline: true, group: if i == 0: 7 else: 8, team: Color(0xFF5A4EFF'u32)))
    let picture = r.finishAndRead(eye, 0.016)
    for k in 0..<Width * Height:
      if int(picture[k * 4 + 1]) > int(picture[k * 4]) + 60: inc bare[i]
  check bare[0] > 100
  # Your own shows in full, also when an effect was drawn in the air before it.
  let effect = r.openEffect("pop", 6)
  let unseen = default(array[6, Vec4])
  var yours: array[2, int] = [0, 0]
  r.walls = @[Blocker(a: point(-2, 1.4), b: point(2, 1.4), radius: 0.3, height: 2.1)]
  for i in 0..1:
    r.lighting.light(Sky(now: 1, dt: 0.016))
    r.begin()
    r.draw(Figure(shape: wall, look: grey, place: moved(0, 1, 1.4)))
    r.draw(Figure(shape: figure, look: look, place: moved(0, 0.5, 0),
      outline: true, yours: true, team: Color(0xFF5A4EFF'u32)))
    if i == 1: r.addEffects(Air, effect, unseen, 1)
    let picture = r.finishAndRead(eye, 0.016)
    for k in 0..<Width * Height:
      if int(picture[k * 4 + 1]) > int(picture[k * 4]) + 60: inc yours[i]
  r.walls = @[]
  check yours[0] > 100 and abs(yours[1] - yours[0]) < 20

proc checkPaint(r: var Renderer) {.raises.} =
  # Painting in starts from bare paper and ends with the figure as it is.
  let eye = lookingAt(vec3(0, 3, 5), vec3(0, 0.5, 0), 40, 1.5)
  let look = r.openLook(Look(inks: @[Tones(light: Color(0x2040E0FF),
    shade: Color(0x2040E0FF))], lift: 1))
  let figure = r.openShape(box(2, 1, 1))
  var blue: array[3, int] = [0, 0, 0]
  for i in 0..2:
    let far: float32 = if i == 0: -9 elif i == 1: 3 else: 99
    r.lighting.light(Sky(now: 1, dt: 0.016))
    r.begin()
    r.draw(Figure(shape: figure, look: look, wet: vec4(1, far, 0.5, 0.5)))
    let p = pixelAt(r.finishAndRead(eye, 0.016), eye, vec3(0.3, 1, 0.1))
    blue[i] = p[2] - p[0]
  check blue[0] < 40
  check blue[1] > 100 and blue[2] > 100

proc checkItems(r: var Renderer) {.raises.} =
  # Every worn look draws a shape with a bone, straight and mirrored.
  let eye = lookingAt(vec3(0, 6, 8), vec3(0, 0, 0), 40, 1.5)
  let shape = rigid(box(0.4, 0.4, 0.4))
  let straight = r.openShape(shape)
  let mirrored = r.openShape(turned(shape))
  r.lighting.light(Sky(now: 1, dt: 0.016))
  r.begin()
  for w in ItemKind:
    let look = r.openLook(lookOf(w))
    let x = float32(ord(w)) * 0.4 - 3.4
    var mirror = moved(x, 0.3, 1)
    mirror.m[0][0] = -1
    r.draw(Figure(shape: straight, look: look, outline: true),
      [moved(x, 0.3, 0)], wornNumbers())
    r.draw(Figure(shape: mirrored, look: look, outline: true), [mirror],
      wornNumbers())
  discard r.finishAndRead(eye, 0.016)
  check r.counts.figures == 36

proc checkStage(r: var Renderer) {.raises.} =
  # The whole arena, day and night.
  let art = path("art")
  var s = openStage(r, art)
  for night in [0'f32, 1'f32]:
    s.rest(night)
    var cam = openCamera(1.5)
    cam.snapFar(1.0)
    cam.cut(point(0, 0))
    cam.update(0.016, point(0, 0), 0, point(0, 0), false,
      MoonAt(p: point(0, 0), h: 0), true)
    var fx = Effects(eye: cam.eye, night: night)
    var triangles: seq[int] = @[]
    for detail in [1'f32, 0.35'f32]:
      s.detail = detail
      begin fx, 5, 0.016
      s.update(r, fx, Watched(now: 5, dt: 0.016, night: float64(night)), [],
        Scoreboard(homeward: 12, isFriendly: true))
      r.lighting.light(Sky(now: 5, dt: 0.016, night: float64(night), far: 1))
      r.begin()
      s.draw(r)
      discard r.finishAndRead(cam.eye, 0.016)
      check r.counts.figures > 1000
      add triangles, r.counts.triangles
    check triangles[1] <= triangles[0]

proc main() {.raises.} =
  checkCamera()
  checkShift()
  checkShapes()
  checkTempo()
  if not SDL_Init(SDL_INIT_VIDEO):
    echo "skip: no video driver"
    return
  if not SDL_GPUSupportsShaderFormats(ShaderFormat, nil):
    echo "skip: no GPU that takes the shaders"
    return
  var r = openRenderer(Width, Height, path("gfx/shaders"))
  checkPictures(r)
  checkEffects(r)
  checkHud(r)
  checkText(r)
  checkHudShapes(r)
  checkCovered(r)
  checkPaintingIn(r)
  checkOpenFloor(r)
  checkFloorTurns(r)
  checkCorner(r)
  checkLooks(r)
  checkSoftWalls(r)
  checkPaint(r)
  checkItems(r)
  checkStage(r)
  r.close()
  checkPreparing(threads = false)
  checkPreparing(threads = true)
  echo "ok"

try: main()
except ErrorCode as e: quit "failed: " & $e & ", " & $SDL_GetError()
