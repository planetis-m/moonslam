## Checks the clips that `bake_moves` made, for whoever writes a new move. Run
## it from the repository's root:
##
##     check_moves arms [HERO ...]
##     check_moves wrists [HERO ...]
##     check_moves feet [HERO ...]
##     check_moves strip FILE.png HERO:MOVE[:FROM[:STEP]] ...
##
## - `arms` lists the clips in which both arms are straight out to the sides, a
##   letter a frame: `T` for such arms, `=` for feet that hang side by side in
##   the air, `#` for both. A body that lies flat in the air counts too, so look
##   at it before you change it.
## - `wrists` lists the clips in which a hand bends more than `MostBend` degrees
##   against its forearm, and how far the elbow bends.
## - `feet` sends the heroes through awkward courses at 60 frames a second and
##   prints how fast a planted foot moves over the ground, on average and at
##   worst, and in how many frames a foot glides low over it. Nox has none to
##   see.
## - `strip` draws a row of pictures for each hero, `STEP` frames of a 60th
##   second apart (3), from the second `FROM` (0) on, seen as in the game.
##   MOVE is an act, such as `leap`, or a course, such as `Reverses`.
##
##     check_moves strip out.png halley:leap mira:Straight:0:2 --front
##
## `--front` looks from the front as the menus do, `--art:FOLDER` takes the
## clips from another folder.

import std/[cmdline, math, parseutils, paths, strutils, syncio]
import kit/ddcore
import kit/ffi/stb
import ../rig/[character, clips, figure, maths, rigging]
import ../gfx/shapes
import ../picture/creases

const
  Art = "art"
  MostBend: float32 = 60
  Dt: float32 = 1 / 60
  Before = 60                  ## frames in which a course settles
  After = 180
  Cell = 290                   ## pixels of a picture's side
  Columns = 8
  Width = Cell * Columns
  Ground = 60                  ## pixels under the feet

type
  Course {.pure.} = enum
    ## What a hero is sent through.
    Straight, Turns, Spin, Reverses, Stops, Blows, CutShort, Landing, Hops

  Run = object
    ## A hero on a course or in an act.
    c: Character
    e: Actor
    yaw: float32
    bones: seq[Mat4]

  Slide = object
    ## How far feet moved that should stand.
    sum, worst: float32
    planted, gliding: int

  Sheet = object
    yaw, tilt: float32
    rows: int
    pixels: seq[uint8]
    depth: seq[float32]

# -----------------------------------------------------------------------------
# Clips

proc armWay(b: Body; m: Motion; arm: int): Vec3 =
  ## From the shoulder to the wrist, as the chest has it.
  let first = b.arms[arm].first
  let turn = 5 + arm * 6
  let upper = m.turns[turn] * m.turns[turn + 1]
  let fore = upper * m.turns[turn + 2]
  result = unit(axesOf(upper) * b.joint(first + 2, first + 1) +
    axesOf(fore) * b.joint(first + 3, first + 2))

proc isLevel(left, right: Vec3): bool =
  abs(left.y) < 0.5 and abs(right.y) < 0.5 and left.x > 0.6 and right.x < -0.6 and
    abs(left.y - right.y) < 0.3 and abs(left.z - right.z) < 0.4

proc hangs(b: Body; m: Motion): bool =
  ## Whether the feet are side by side in the air.
  if b.legs.len < 2: return false
  for i in 0..<b.legs.len:
    if m.legs[i].down >= 0.5: return false
  let apart = m.legs[0].ball - m.legs[1].ball
  result = abs(apart.y) < 0.08 and abs(apart.z) < 0.1

proc checkArms(hero: HeroKind; b: Body; name: string; clip: Clip) =
  if b.arms.len < 2: return
  var frames = ""
  var level = 0
  for i in 0..<clip.frames:
    var m = default(Motion)
    clip.sample float32(i) / FrameRate, b, m
    let isT = isLevel(b.armWay(m, 0), b.armWay(m, 1))
    let hangs = b.hangs(m)
    if isT: inc level
    frames.add (if isT and hangs: '#' elif isT: 'T' elif hangs: '=' else: '.')
  if level > 2:
    echo align(hero.fileName, 7), " ", alignLeft(name, 13), align($level, 4), " of ",
      alignLeft($clip.frames, 5), frames

proc between(a, b: Vec3): float32 = arccos(clamp(dot(a, b), -1, 1)) / Degree

proc checkWrists(hero: HeroKind; b: Body; name: string; clip: Clip) =
  for arm in 0..<b.arms.len:
    let first = b.arms[arm].first
    let along = unit(b.joint(first + 2, first + 1))
    var worst, most: float32 = 0
    var least: float32 = 180
    var over = 0
    for i in 0..<clip.frames:
      var m = default(Motion)
      clip.sample float32(i) / FrameRate, b, m
      let elbow = between(along.seenFrom(axesOf(m.turns[7 + arm * 6])), along)
      let bend = between(axesOf(m.turns[8 + arm * 6]) * along, along)
      least = min(least, elbow)
      most = max(most, elbow)
      worst = max(worst, bend)
      if bend > MostBend: inc over
    if over > 0:
      echo align(hero.fileName, 7), " ", alignLeft(name, 13), " arm ", arm, ": ", int(worst),
        " degrees, over in ", over, " of ", clip.frames, " frames; elbow ", int(least), " to ",
        int(most)

# -----------------------------------------------------------------------------
# Courses

proc initRun(hero: HeroKind; model: Model): Run =
  result = Run(c: initCharacter(hero, model, 3), e: Actor(dt: Dt, interval: 1,
    windup: 0.25, windups: [0.25'f32, 0.3, 0.4], camera: vec3(0, 30, 20)))
  result.bones = newSeq[Mat4](result.c.bones)

proc acts(r: var Run; act: Move; t, start, long: float32) =
  ## Does `act` from `start` on, for `long` seconds.
  if t >= start and t < start + long:
    r.e.act = act
    r.e.actT = t - start
    r.e.actDur = long
    if t - start < Dt * 0.9:
      if act == Attack: r.c.performer.onAttack
      else: r.c.performer.onCast act

proc rises(r: var Run; share, high, long: float32) =
  ## Flies in a curve; `share` of it is over.
  let flies = share > 0 and share < 1
  r.e.at.y = if flies: 4 * high * share * (1 - share) else: 0
  r.e.v.y = if flies: 4 * high * (1 - 2 * share) / long else: 0

proc step(r: var Run; speed: float32) =
  let way = heading(r.yaw)
  r.e.face = way
  r.e.v.x = way.x * speed
  r.e.v.z = way.z * speed
  r.e.at.x += r.e.v.x * Dt
  r.e.at.z += r.e.v.z * Dt
  discard r.c.update(r.e, r.bones)

proc follow(r: var Run; course: Course; t: float32) =
  ## Goes on by a frame, `t` seconds after the start.
  var speed: float32 = 6
  r.e.act = None
  case course
  of Straight: discard
  of Turns:
    r.yaw = if t < 0.4: 0'f32 elif t < 1: (t - 0.4) * 4 elif t < 1.6: 2.4'f32
      else: 2.4 - (t - 1.6) * 3
  of Spin:
    speed = 0
    if t > 0 and t < 0.5: r.yaw = t * 6
    elif t > 1.2 and t < 1.7: r.yaw = 3 - (t - 1.2) * 6
  of Reverses: r.yaw = if t >= 0.7 and t < 1.5: Pi else: 0'f32
  of Stops:
    if (t >= 0.5 and t <= 1.2) or t >= 2.1: speed = 0
  of Blows:
    r.acts Attack, t, 0, 0.55
    r.acts Attack, t, 0.9, 0.55
    r.acts Q, t, 1.8, 0.7
  of CutShort:
    if t < 1.35: speed = 0
    r.acts Q, t, 0, 0.7
    if t >= 0.2: r.acts R, t, 0.2, 1
    if t >= 0.45: r.acts Attack, t, 0.45, 0.55
  of Landing:
    speed = if t < 1: 4 else: 0
    if t < 1: r.rises t / 0.8, 3, 0.8
    else: r.rises (t - 1.4) / 0.5, 1.2, 0.5
  of Hops:
    if t >= 0.55: speed = 0
    r.rises t / 0.5, 1.4, 0.5
  r.step speed

proc measure(hero: HeroKind; model: Model; course: Course): Slide =
  result = Slide()
  let b = model.body
  var r = initRun(hero, model)
  var was = default(array[4, Vec3])
  var since = default(array[4, float32])
  for i in 0..<Before + After:
    r.follow course, float32(i - Before) * Dt
    for leg in 0..<b.legs.len:
      let toe = b.legs[leg].first + 3
      let at = r.c.performer.rig.at(toe)
      let low = (b.skeleton.rest[toe].y + 0.025) * b.shape.big
      let speed = length(vec3(at.x - was[leg].x, 0, at.z - was[leg].z)) / Dt
      let stood = r.c.performer.puppet.feet.each[leg].since
      if i > Before div 2 and at.y < low and was[leg].y < low:
        if stood > since[leg]:
          inc result.planted
          result.sum += speed
          result.worst = max(result.worst, speed)
        else: inc result.gliding
      was[leg] = at
      since[leg] = stood

proc checkFeet(hero: HeroKind; model: Model) =
  for course in Course:
    let s = measure(hero, model, course)
    echo align(hero.fileName, 7), " ", alignLeft($course, 9), " planted ",
      formatFloat(float64(s.sum / float32(max(s.planted, 1))), ffDecimal, 2), " m/s, worst ",
      formatFloat(float64(s.worst), ffDecimal, 2), ", ", s.planted, " frames; gliding ", s.gliding

# -----------------------------------------------------------------------------
# Pictures

proc addRow(s: var Sheet) =
  for i in 0..<Width * Cell:
    s.pixels.add 245'u8
    s.pixels.add 240'u8
    s.pixels.add 230'u8
    s.depth.add -1e9'f32
  inc s.rows

proc skinned(shape: Shape; i: int; bones: seq[Mat4]): Vec3 =
  ## Where a vertex is.
  let p = shape.vertices[i].position
  result = Zero
  for k in 0..<4:
    let weight = float32(shape.skinning[i].weights[k]) / 255
    if weight > 0:
      template m: untyped = bones[int(shape.skinning[i].joints[k])].m
      result += vec3(m[0][0] * p.x + m[1][0] * p.y + m[2][0] * p.z + m[3][0],
        m[0][1] * p.x + m[1][1] * p.y + m[2][1] * p.z + m[3][1],
        m[0][2] * p.x + m[1][2] * p.y + m[2][2] * p.z + m[3][2]) * weight

proc lineGround(s: var Sheet; column: int; middle: Vec3; zoom: float32) =
  ## Lines half a metre apart, which show whether a foot stands. `middle` is
  ## the hero, whom the picture follows.
  let (c, si, high, low) = (cos(s.yaw), sin(s.yaw), cos(s.tilt), sin(s.tilt))
  proc isLine(x: float32): bool {.nimcall.} = abs(x * 2 - floor(x * 2 + 0.5)) < 0.02
  for y in 0..<Cell:
    for x in 0..<Cell:
      let across = float32(x - Cell div 2) / zoom
      let down = (float32(y - Cell + Ground) / zoom - middle.y * high) / low
      if isLine(across * c + down * si + middle.x) or isLine(down * c - across * si + middle.z):
        let o = (((s.rows - 1) * Cell + y) * Width + column * Cell + x) * 3
        for k in 0..<3: s.pixels[o + k] = 170

proc draw(s: var Sheet; shape: Shape; bones: seq[Mat4]; column: int; middle: Vec3; zoom: float32) =
  ## Every bone and ink has a colour of its own.
  let (c, si, high, low) = (cos(s.yaw), sin(s.yaw), cos(s.tilt), sin(s.tilt))
  let left = column * Cell
  let top = (s.rows - 1) * Cell
  var seen = newSeq[Vec3](shape.vertices.len)
  for i in 0..<seen.len:
    let p = shape.skinned(i, bones) - middle
    let ahead = p.x * si + p.z * c
    seen[i] = vec3(float32(left + Cell div 2) + (p.x * c - p.z * si) * zoom,
      float32(top + Cell - Ground) - (p.y * high - ahead * low) * zoom,
      (p.y * low + ahead * high) * zoom)
  for k in 0..<shape.triangles.len div 3:
    let first = int(shape.triangles[k * 3])
    let a = seen[first]
    let u = seen[int(shape.triangles[k * 3 + 1])] - a
    let v = seen[int(shape.triangles[k * 3 + 2])] - a
    let area = u.x * v.y - u.y * v.x
    if abs(area) < 1e-6: continue
    let n = unit(cross(u, v))
    let light = 0.35'f32 + 0.65'f32 * min(1'f32, abs(n.z * 0.8 + n.y * 0.5 + n.x * 0.3))
    let bone = float32(shape.skinning[first].joints[0])
    let ink = float32(shape.vertices[first].part[0])
    let color = [sin(bone * 2.4 + ink), sin(bone * 1.7 + 2 + ink * 2),
      sin(bone * 3.1 + 4 + ink * 3)]
    for y in max(top, int(floor(a.y + min(0'f32, min(u.y, v.y)))))..
        min(top + Cell - 1, int(ceil(a.y + max(0'f32, max(u.y, v.y))))):
      for x in max(left, int(floor(a.x + min(0'f32, min(u.x, v.x)))))..
          min(left + Cell - 1, int(ceil(a.x + max(0'f32, max(u.x, v.x))))):
        let (px, py) = (float32(x) + 0.5 - a.x, float32(y) + 0.5 - a.y)
        let along = (px * v.y - py * v.x) / area
        let aside = (u.x * py - u.y * px) / area
        if along >= 0 and aside >= 0 and along + aside <= 1:
          let depth = a.z + along * u.z + aside * v.z
          let o = y * Width + x
          if depth > s.depth[o]:
            s.depth[o] = depth
            for i in 0..<3:
              s.pixels[o * 3 + i] = uint8((0.55'f32 + 0.45'f32 * color[i]) * light * 255)

proc number(s: string): float32 =
  var x = 0.0
  if parseFloat(s, x) == 0: quit "not a number: " & s
  result = float32(x)

proc heroOf(name: string): HeroKind =
  result = Halley
  var isKnown = false
  for hero in HeroKind:
    if hero.fileName == name:
      result = hero
      isKnown = true
  if not isKnown: quit "no such hero: " & name

proc drawStrip(s: var Sheet; row: string; art: Path) {.raises.} =
  let parts = row.split(':')
  if parts.len < 2: quit "not HERO:MOVE: " & row
  let hero = heroOf(parts[0])
  var course = Straight
  var act = None
  var isCourse = false
  for each in Course:
    if $each == parts[1]:
      course = each
      isCourse = true
  for each in Move:
    if $each == parts[1]: act = each
  if not isCourse and act == None: quit "no such move: " & parts[1]
  let start = if parts.len > 2: number(parts[2]) else: 0'f32
  let step = if parts.len > 3: max(1, int(number(parts[3]))) else: 3
  let model = heroModel(hero)
  model.loadMoves hero, art
  var shape = readShape(path(Art & "/models/heroes_" & hero.fileName & ".body.glb"),
    path(Art & "/cuts/heroes_" & hero.fileName & ".body.cut"))
  shape.crease model.body
  let zoom = 175 / (model.body.shape.top * model.body.shape.big)
  var r = initRun(hero, model)
  if act in {PoseStill, Win, Lose, Wave}:
    r.e.posing = Front
    r.e.rests = act
    r.e.camera = vec3(0, 2, 6)
  s.addRow
  let first = Before + int(start / Dt + 0.5)
  for i in 0..<first + step * (Columns - 1) + 1:
    let t = float32(i - Before) * Dt
    if isCourse: r.follow course, t
    else:
      r.e.act = None
      if r.e.posing == InPlay: r.acts act, t, 0, model.moves[act].length
      r.step 0
    if i >= first and (i - first) mod step == 0:
      let column = (i - first) div step
      s.lineGround column, r.e.at, zoom
      s.draw shape, r.bones, column, r.e.at, zoom

proc save(s: var Sheet; file: string) =
  var name = file
  if stbi_write_png(name.toCString, cint(Width), cint(s.rows * Cell), 3, addr s.pixels[0],
      cint(Width * 3)) == 0: quit "can't write " & file
  echo "saved ", file

# -----------------------------------------------------------------------------

proc main() {.raises.} =
  var art = path(Art)
  var sheet = Sheet(yaw: 0.9, tilt: 0.75)
  var words: seq[string] = @[]
  for arg in commandLineParams():
    if arg.startsWith("--art:"): art = path(arg.substr(6))
    elif arg == "--front":
      sheet.yaw = -0.35
      sheet.tilt = 0.12
    else: words.add arg
  let check = if words.len > 0: words[0] else: ""
  case check
  of "arms", "wrists", "feet":
    for i in 1..<words.len: discard heroOf(words[i])
    for hero in HeroKind:
      if words.len > 1 and hero.fileName notin words: continue
      let model = heroModel(hero)
      model.loadMoves hero, art
      if check == "feet":
        if hero != Nox: checkFeet hero, model
        continue
      template each(name: string; clip: Clip) =
        if check == "arms": checkArms hero, model.body, name, clip
        else: checkWrists hero, model.body, name, clip
      for gait in GaitKind: each $gait, model.gaits[gait]
      for act in Move:
        if model.moves[act].frames > 0: each $act, model.moves[act]
  of "strip":
    if words.len < 3: quit "check_moves strip FILE.png HERO:MOVE[:FROM[:STEP]] ..."
    for i in 2..<words.len: sheet.drawStrip words[i], art
    sheet.save words[1]
  else: quit "check_moves arms|wrists|feet|strip ...; the lines at the top of its file say more"

try: main()
except: quit "can't read the clips or models in art"
