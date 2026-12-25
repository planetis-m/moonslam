## Lets the solver play a hero's gaits and moves, and writes down what its
## bones do.

import std/math
import ../../rig/[character, clips, figure, maths, moves, rigging]
import heroes/[digby, halley, khep, laika, mira, moss, newt, nox, thump]
import bank, channels, footwork, manners, moveset, routines, solver

const
  Dt: float32 = 0.0333333333   # a frame
  Fine = 240                   # steps a second when it looks for a stride
  Paces: array[GaitKind, float32] = [0'f32, 0, 0, -3, 1.5, 3, 4.5, 6, 7.5, 10]
  Strides = 32                 # frames of a stride, but for the last
  Meets = 30                   # frames in which the end of standing meets its beginning
  MostWrist: float32 = 1.2     # radians
  Grows: float32 = 0.05        # seconds before a blow in which its hand grows
  Shrinks: float32 = 0.1       # and after it

proc solverOf(hero: HeroKind): MoveSet =
  let shape = hero.shapeOf
  let narrow = hero.temperOf.narrow
  result = case hero
    of Digby: newMoveSet(shape, narrow, DigbyBearing, HeavyMoves, DigbyMoves)
    of Halley: newMoveSet(shape, narrow, HalleyBearing, LightMoves, HalleyMoves)
    of Khep: newMoveSet(shape, narrow, KhepBearing, HeavyMoves, KhepMoves)
    of Laika: newMoveSet(shape, narrow, LaikaBearing, [], LaikaMoves)
    of Mira: newMoveSet(shape, narrow, MiraBearing, LightMoves, MiraMoves)
    of Moss: newMoveSet(shape, narrow, MossBearing, HeavyMoves, MossMoves)
    of Newt: newMoveSet(shape, narrow, NewtBearing, [], NewtMoves)
    of Nox: newMoveSet(shape, narrow, NoxBearing, LightMoves, NoxMoves)
    of Thump: newMoveSet(shape, narrow, ThumpBearing, HeavyMoves, ThumpMoves)

proc record(p: Puppet; at: Vec3): Motion =
  ## The pose, seen from `at`.
  let b = p.model.body
  result = default(Motion)
  for i in 0..<b.turnsOf:
    let bone = boneAt(i)
    let axes = p.rig.joints[bone].axes
    result.turns[i] = quatOf(if bone == Hips: axes
      else: p.rig.joints[p.rig.skeleton.parent[bone]].axes.transposed * axes)
  for i in 0..<len(b.arms):
    # no wrist bends further than it can, whatever the hand lies on
    let hand = 5 + i * 6 + 3
    let along = unit(b.joint(b.arms[i].first + 3, b.arms[i].first + 2))
    let way = axesOf(result.turns[hand]) * along
    let bend = arccos(clamp(dot(along, way), -1, 1))
    if bend > MostWrist:
      result.turns[hand] = quatOf(aboutVector(unit(cross(way, along)) * (bend - MostWrist))) *
        result.turns[hand]
  for i in 0..<len(b.legs):
    let first = b.legs[i].first
    let hip = p.rig.at(first)
    let foot = p.rig.joints[first + 2].axes
    result.legs[i] = LegPose(ball: p.rig.at(first + 3) - at,
      knee: unit((p.rig.at(first + 1) - hip).across(unit(p.rig.at(first + 2) - hip))),
      foot: quatOf(foot), toe: quatOf(foot.transposed * p.rig.joints[first + 3].axes),
      down: one(p.feet.each[i].mode == Down))
  template extra: untyped = result.extra
  extra.hips = p.rig.at(Hips) - at
  extra.tall = p.rig.joints[Hips].size.y
  for i in 0..<5: extra.face[i] = p.springs.shown[FaceAt + i]
  extra.big = [1'f32, 1, 1, 1]
  for i in 0..<Trails: extra.trails[i] = p.springs.shown[LegAt + i]

# -----------------------------------------------------------------------------
# Gaits

proc between(a, b: Motion; share: float32; body: Body): Motion =
  result = default(Motion)
  for k in 0..<body.turnsOf: result.turns[k] = nlerp(a.turns[k], b.turns[k], share)
  for k in 0..<len(body.legs): result.legs[k] = mix(a.legs[k], b.legs[k], share)
  result.extra = mix(a.extra, b.extra, share)

proc standing(m: MoveSet; g: GaitKind): Clip =
  ## Standing, idling or hanging in the air.
  result = Clip(repeats: -1)
  var p = initPuppet(m)
  var s = Snapshot(time: 1)
  if g == Air: s.at.y = 4
  let frames = if g == Idle: 240 else: 30
  let before = if g == Idle: 90 else: 30
  var all: seq[Motion] = @[]
  for i in 0..before + frames:
    s.time += Dt
    update p, s
    add all, p.record(s.at)
  for i in before..before + frames:
    # its end goes over into what came before its beginning
    let share = smooth(float32(i - before - frames + Meets) / float32(Meets))
    add result, all[i].between(all[max(0, i - frames)], share, m.body), m.body
  result.length = float32(frames) / FrameRate

proc running(m: MoveSet; hero: HeroKind; speed: float32; off: var float32): Clip =
  ## One stride. They differ a little: takes the one that ends most as it
  ## began; `off` is by how much it doesn't.
  result = Clip(repeats: -1, speed: speed)
  let b = m.body
  var p = initPuppet(m)
  if hero == Laika and speed > 2:
    # she gallops
    p.gait.gallop = 0.36
    p.gait.behind = 0.2
  var s = Snapshot(time: 1)
  s.v.z = speed
  var all: seq[Motion] = @[]
  var phases: seq[Vec3] = @[]       # of the stride and of the body
  var gone: seq[float32] = @[]      # strides so far
  var starts, wraps: seq[int] = @[]
  for i in 0..<Fine * 12:
    s.at.z += speed / float32(Fine)
    s.time += 1 / Seconds(Fine)
    update p, s
    add all, p.record(s.at)
    add phases, vec3(fraction(p.feet.phase + p.feet.rate * float32(s.time - p.t)), p.going.at, 0)
    add gone, (if i > 0: gone[i - 1] else: 0'f32) + p.feet.rate / float32(Fine)
    # a stride begins as the first foot comes down
    if i > Fine * 2:
      if len(b.legs) > 0 and all[i].legs[0].down > all[i - 1].legs[0].down: add starts, i
      if phases[i].x < phases[i - 1].x - 0.5: add wraps, i
  if len(starts) < 3: starts = wraps
  var (first, last) = (0, 0)
  off = 1e9
  for i in 0..<len(starts) - 1:
    let (a, z) = (starts[i], starts[i + 1])
    var much = length(all[a].extra.hips - all[z].extra.hips) +
      max(0'f32, abs(gone[z] - gone[a] - 1) - 0.12)
    for k in 0..<b.turnsOf: much += 1 - abs(dot(all[a].turns[k], all[z].turns[k]))
    if much < off:
      off = much
      first = a
      last = z
  for i in 0..Strides:
    let late = float32(i) / float32(Strides)
    let at = float32(first) + float32(last - first) * late
    let low = min(int(at), last - 1)
    var now = between(all[low], all[low + 1], at - float32(low), b)
    # what the end is off is spread over all of it
    for k in 0..<b.turnsOf:
      now.turns[k] = nlerp(QuatIdentity, all[first].turns[k] * all[last].turns[k].inverse, late) *
        now.turns[k]
    for k in 0..<len(b.legs):
      template leg: untyped = now.legs[k]
      template a: untyped = all[first].legs[k]
      template z: untyped = all[last].legs[k]
      leg.ball += (a.ball - z.ball) * late
      leg.knee += (a.knee - z.knee) * late
      leg.foot = nlerp(QuatIdentity, a.foot * z.foot.inverse, late) * leg.foot
      leg.toe = nlerp(QuatIdentity, a.toe * z.toe.inverse, late) * leg.toe
    now.extra.hips += (all[first].extra.hips - all[last].extra.hips) * late
    add result, now, b
  result.length = float32(last - first) / float32(Fine)
  result.phase = phases[first].x
  result.cycle = phases[first].y

proc gait(m: MoveSet; hero: HeroKind; g: GaitKind): Clip =
  if Paces[g] == 0: result = m.standing(g)
  else:
    var least: float32 = 0
    result = m.running(hero, Paces[g], least)
    if least > 0.05:
      # it is between two ways of walking there
      for other in [0.2'f32, -0.2, 0.4, -0.4, 0.6, -0.6, 0.8, -0.8]:
        var off: float32 = 0
        let c = m.running(hero, Paces[g] + other, off)
        if off < least:
          least = off
          result = c
    if len(m.body.legs) > 0: stride result, m.body, 1

# -----------------------------------------------------------------------------
# Moves

proc beatTime(m: Routine; beat: int): float32 =
  m.beats[beat].whenHit * m.hit + m.beats[beat].whenEnd * m.length + m.beats[beat].when0

proc bake(m: MoveSet; act: Move): Clip =
  template text: untyped = m.moves[m.move(act)]
  let all = (1 shl len(m.body.legs)) - 1
  let beats = len(text.beats)
  result = Clip(length: text.length, hit: text.hit, repeats: -1, lands: text.lands,
    turns: text.turns)
  # it is in the air while it wants all feet off the ground
  var (up, down) = (1e9'f32, -1'f32)
  for k in 0..<beats:
    if text.beats[k].lifted == all:
      up = min(up, if k > 0: beatTime(text, k - 1) else: 0'f32)
      down = max(down, beatTime(text, k))
  if text.lands: down = text.hit
  var long = text.length
  if text.repeats >= 0:
    let last = beatTime(text, beats - 1)
    let from1 = if text.repeats > 0: beatTime(text, text.repeats - 1) else: 0'f32
    result.repeats = last
    long = if last - from1 < 0.05: last + 2 else: 2 * last - from1
    if down >= last - 0.05: down = 1e8
  elif not text.lands: long += 0.25
  var p = initPuppet(m)
  var s = Snapshot(time: 1)
  for k in 0..<30:
    s.time += Dt
    update p, s
  for k in 0..int(ceil(long * FrameRate)):
    let t = float32(k) / FrameRate
    s.time += Dt
    s.act = if t <= text.length or text.repeats >= 0: act else: None
    s.t = t
    if down > 1e7: s.at.y = clamp((t - up) * 6, 0, 1.5)
    elif down > up:
      let u = clamp((t - up) / (down - up), 0, 1)
      s.at.y = 6 * u * (1 - u)
      s.landIn = if u < 1: max(0'f32, down - t) else: -1'f32
    update p, s
    var now = p.record(s.at)
    let much = smooth(if t < text.hit: 1 - (text.hit - t) / Grows
      else: 1 - (t - text.hit) / Shrinks)
    for i in 0..<4: now.extra.big[i] = 1 + text.big[i] * much
    add result, now, m.body
  if text.repeats >= 0: result.length = float32(result.frames - 1) / FrameRate

proc clipsOf*(hero: HeroKind): ClipSet =
  let m = hero.solverOf
  result = ClipSet()
  for g in GaitKind: result.gaits[g] = m.gait(hero, g)
  for act in Move:
    if act != None and m.has(act): result.moves[act] = m.bake(act)

proc bakedModels*(): HeroModels =
  ## All heroes ready to move without a file, for tests.
  result = heroModels()
  for hero in HeroKind: result[hero].clips = hero.clipsOf
