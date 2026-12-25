## The character animation: every hero with clips baked here,
## the moon, the crab, Khep's ball and Laika's satellite. Needs no files.

import std/[dirs, math, paths, syncio]
import checks
import ../core/chance
import ../rig/[bones, chains, character, clips, crab, maths, moon, moon_mind,
  moon_moods, pose, rigging, snapshot, springs]
import ../rig/heroes/[khep_ball, laika_sputnik]
import ../tools/moves/bake

const Step: float32 = 1 / 60

func finite(m: Mat4): bool =
  result = true
  for c in 0..3:
    for r in 0..3:
      if not (abs(m.m[c][r]) < 1e6): result = false

proc allFinite(bones: openArray[Mat4]) =
  for i in 0..<len(bones): check finite(bones[i])

proc apart(a, b: Character; bones: set[Bone]): float32 =
  ## How far one of these joints is from the other's, at most.
  result = 0
  for i in 0..<a.bones:
    let bone = a.performer.rig.skeleton.order[i]
    if bone in bones:
      result = max(result, length(a.performer.rig.at(bone) - b.performer.rig.at(bone)))

const
  Trunk = {Hips..Head}
  All = {low(Bone)..high(Bone)}

proc restIsIdentity(model: Model) =
  let p = initPuppet(model, 1)
  var bones = newSeq[Mat4](len(p.rig.skeleton.order))
  write p.rig, bones
  for m in bones:
    for c in 0..3:
      for r in 0..3: check abs(m.m[c][r] - one(c == r)) < 1e-5

proc filesKeepClips(model: Model) {.raises.} =
  let file = path"nimcache/trig.clips"
  createDir path"nimcache"
  save model.clips, file
  let read = loadClips(file)
  removeFile file
  for g in GaitKind:
    check read.gaits[g].frames == model.gaits[g].frames
    check read.gaits[g].speed == model.gaits[g].speed
    check read.gaits[g].quats == model.gaits[g].quats
  for act in Move:
    check read.moves[act].frames == model.moves[act].frames
    check read.moves[act].hit == model.moves[act].hit
    check read.moves[act].quats == model.moves[act].quats

proc standsCalm(hero: HeroKind; model: Model) =
  ## As in hero select it falls in, rests and does its tricks. At any rate of
  ## frames nothing of it goes up and down from one frame to the next. What
  ## swings may for a moment, as when it strikes something.
  const
    Tricks = [Move.Attack, Move.Q, Move.Attack, Move.Space, Move.R]
    Falls: float32 = 0.3       # seconds of the fall that are seen
  for rate in 0..4:
    var c = initCharacter(hero, model, 1)
    var bones = newSeq[Mat4](c.bones)
    var chance = Chance(seed: 7)
    var e = Actor(size: 1, interval: 1, windup: 0.25, windups: [0.25'f32, 0.3, 0.4],
      face: vec3(0, 0, 1), camera: vec3(0, 1.7, 6), posing: Front, rests: PoseStill)
    var was, step = newSeq[float32](c.bones)
    var turns = newSeq[int](c.bones)
    var t: float32 = 0
    var frame = 0
    while t < 20:
      e.dt = case rate
        of 0: Step
        of 1: 0.008 + 0.017 * chance.roll
        of 2: 1'f32 / 144
        of 3: 1'f32 / 240
        else: (if frame mod 2 == 0: 0.008'f32 else: 0.025)
      t += e.dt
      let k = 1 - (Falls - t) / 1.2
      e.where = if k < 1: Falling else: Ground
      e.at.y = if k < 1: 70 * (1 - k * k * k) else: 0
      # a trick every 4 seconds
      let trick = int(t / 4)
      let since = t - float32(trick) * 4
      let acts = trick > 0 and since < 0.9
      e.act = if acts: Tricks[trick - 1] else: None
      e.actT = if acts: since else: 0
      e.actDur = if acts: 0.9 else: 0
      e.gazes = t > 10
      e.gaze = vec3(sin(t * 3), 1.5, 3)
      discard c.update(e, bones)
      for i in 0..<c.bones:
        let bone = c.performer.rig.skeleton.order[i]
        let high = c.performer.rig.at(bone).y
        let now = high - was[i]
        let least: float32 = if bone in Trunk: 0.0005 else: 0.001
        # so far up, and as far down in the next frame
        if now * step[i] < 0 and abs(now) > least and abs(step[i]) > least: inc turns[i]
        else: turns[i] = 0
        check turns[i] < (if bone in Trunk: 5 else: 10), $hero & " shakes: " & $bone
        step[i] = now
        was[i] = high
      inc frame

proc chainsSettle(hero: HeroKind; model: Model) =
  ## Thrown aside in the air, all that springs hold calms down: a soft tail
  ## still sways a little after four seconds, nothing trembles.
  let b = model.body
  let rest = initRig(b.skeleton).joints
  var loose = initLoose(b)
  var before = rest
  place loose, before
  for i in 0..<int(5 / ChainStep):
    let t = float32(i) * ChainStep
    var now = rest
    for bone in Trunk: now[bone].at += vec3(0.4 * smooth(t / 0.15), 5, 0)
    tick loose, b, now, Seconds(t), 0
    draw loose, b, now, 0
    if t > 4:
      for shape in b.shape.chains:
        if shape.root > 0:
          let tip = shape.first + (shape.links - 1)
          check length(now[tip].at - before[tip].at) < 0.02, "a chain of " & $hero & " never rests"
    before = now

proc handsMatch(hero: HeroKind; model: Model) =
  ## Both hands have the same size but for the moment of a blow.
  func plain(clip: Clip; frame: int): bool = clip.extras[frame].big == [1'f32, 1, 1, 1]
  for g in GaitKind:
    for i in 0..<model.gaits[g].frames: check model.gaits[g].plain(i), $hero
  for act in Move:
    let clip = model.moves[act]
    for i in 0..<clip.frames:
      if abs(float32(i) / FrameRate - clip.hit) > 0.11 or clip.lands: check clip.plain(i), $hero
      for size in clip.extras[i].big: check size >= 1 and size <= 1.25, $hero

proc walks(hero: HeroKind; model: Model) =
  ## While it walks or runs, the lower foot is near the ground, and at rest
  ## its toes are on it.
  var p = initPuppet(model, 1)
  var s = Snapshot()
  let legs = len(model.body.legs)
  let ankle = p.rig.skeleton.rest[FootL].y
  let long = length(p.rig.at(ShinL) - p.rig.at(FootL))
  var steps = 0
  for i in 0..<600:
    s.time = 1 + float64(i) * float64(Step)
    s.v.z = if i > 60 and i < 420: 4 else: 0
    s.at.z += s.v.z * Step
    update p, s
    var low: float32 = 9
    for foot in [FootL, FootR]:
      low = min(low, p.rig.at(foot).y)
    check low > ankle * 0.4, $hero
    for k in 0..<legs: steps += int(p.feet.each[k].landed)
    check abs(length(p.rig.at(ShinL) - p.rig.at(FootL)) / long - 1) < 0.3
    if i > 480: check min(p.rig.at(ToeL).y, p.rig.at(ToeR).y) < 0.05
  check steps >= 8 and steps < 120, $hero

proc stand(hero: HeroKind): Actor =
  result = Actor(dt: Step, face: vec3(0, 0, 1), interval: 1, windup: 0.25,
    windups: [0.25'f32, 0.3, 0.4])
  if hero == Khep:
    result.partner = Partner(there: true, id: 4, at: vec3(0, 0, 1.7), r: 1, own: true)

proc feetStayUp(hero: HeroKind; model: Model) =
  ## No foot sinks into the ground in hero select, nor through all that a hero
  ## does while it waits.
  for posing in [InPlay, Front]:
    var c = initCharacter(hero, model, 1)
    var bones = newSeq[Mat4](c.bones)
    var e = stand(hero)
    e.dt = 0.05
    e.posing = posing
    e.rests = PoseStill
    e.camera = vec3(0, 1.7, 6)
    for i in 0..<640:
      check c.update(e, bones)
      for leg in 0..<len(model.body.legs):
        let toe = model.body.legs[leg].first + 3
        check c.performer.rig.at(toe).y > 0, $hero & "'s foot is below the ground"

proc acts(hero: HeroKind; model: Model) =
  ## A move starts from the pose it finds and ends where standing has got to.
  for act in [Attack, Q, Space, R]:
    var c = initCharacter(hero, model, 3)
    var still = initCharacter(hero, model, 3)
    var bones = newSeq[Mat4](c.bones)
    var e = stand(hero)
    for i in 0..<120:
      check c.update(e, bones)
      check still.update(e, bones)
    check apart(c, still, All) == 0
    if act == Attack: onAttack c.performer
    else: onCast c.performer, act
    var most, first: float32 = 0
    for i in 0..<720:
      var a = e
      if i < 36:
        a.act = act
        a.actT = float32(i) * Step
        a.actDur = 0.6
      check c.update(a, bones)
      allFinite bones
      check still.update(e, bones)
      if i == 0: first = apart(c, still, Trunk)
      most = max(most, apart(c, still, All))
    check first < 0.15, $hero
    check most > 0.3, $hero
    # the idle habits start over, so not quite the same
    check apart(c, still, Trunk) < 0.6, $hero

proc randomLife(hero: HeroKind; model: Model) =
  ## Anything may happen in any order; two alike stay alike, also when one is
  ## asked again and again while no time passes.
  var a = initCharacter(hero, model, 5)
  var b = initCharacter(hero, model, 5)
  var one = newSeq[Mat4](a.bones)
  var two = newSeq[Mat4](a.bones)
  var r = Chance(seed: 11)
  var e = stand(hero)
  const Acts = [None, Attack, Q, Space, R, Q2, Space2, R2, Land]
  for i in 0..<4500:
    if i mod 30 == 0:
      e.act = Acts[int(r.roll * 9)]
      e.actT = 0
      e.actDur = 0.2 + r.roll
      e.v = vec3((r.roll - 0.5) * 14, 0, (r.roll - 0.5) * 14)
      e.face = heading(r.roll * Tau)
      e.flags = {}
      for t in Flag:
        if r.roll < 0.1: incl e.flags, t
      e.at.y = if Air in e.flags: r.roll * 3 else: 0
      for k in 0..<4: e.values[k] = r.roll
      e.dt = if r.roll < 0.1: 0.05 else: Step
      let hit = r.roll < 0.2
      if e.act == Attack:
        onAttack a.performer
        onAttack b.performer
      elif e.act in {Q, Space, R}:
        onCast a.performer, e.act
        onCast b.performer, e.act
      if hit: e.hp = max(100'f32, e.hp - 150) else: e.hp = 1000
    e.actT += e.dt
    e.at = e.at + e.v * e.dt
    e.partner.at = flat(e.at) + e.face * 1.7
    let shown = a.update(e, one)
    check b.update(e, two) == shown, $hero
    if shown and i mod 7 < 2:
      var still = e
      still.dt = 0
      for k in 0..2: check b.update(still, two)
    if shown:
      allFinite one
      for k in 0..<len(one):
        for col in 0..3:
          for row in 0..3: check one[k].m[col][row] == two[k].m[col][row]

proc mirrors(model: Model) =
  ## Mira's image does the same half round the centre, and a jump to where it
  ## stood keeps both bodies in place.
  var c = initCharacter(Mira, model, 3)
  var bones = newSeq[Mat4](c.bones)
  var others = newSeq[Mat4](c.bones)
  var e = stand(Mira)
  e.at.x = 6
  e.v.z = 4
  for i in 0..<60:
    e.at = e.at + e.v * Step
    check c.update(e, bones)
  var twin = initReflection(c)
  for i in 0..<120:
    e.at = e.at + e.v * Step
    check c.update(e, bones)
    check twin.updateReflection(c, mirrored(e), true, others)
    allFinite others
  template at(c: Character; bone: Bone): Vec3 = c.performer.rig.at(bone)
  for bone in [Hips, Head, FootL, MittR]:
    let sum = at(c, bone) - mirrored(Actor(at: at(twin, bone))).at
    check length(sum) < 1e-4
  let there = at(twin, Head)
  e = mirrored(e)
  jump c, twin, e.at
  check c.update(e, bones)
  check length(at(c, Head) - there) < 0.3
  check twin.updateReflection(c, mirrored(e), true, others)
  allFinite others

proc springsSettle() =
  for damp in [0.2'f32, 0.6, 1]:
    var s = Swing(x: 3, v: -20)
    for i in 0..<1200: follow s, 1, 10, damp, Step
    check abs(s.x - 1) < 1e-5
    check abs(s.v) < 1e-5

proc moonRolls() =
  var m = initMoon(1)
  var roll = MoonRoll()
  let eye = vec3(0, 20, 30)
  face roll, unit(eye)
  var bones = newSeq[Mat4](MoonBones)
  var x: float32 = 0
  var r = Chance(seed: 3)
  var mood = Polite
  for i in 0..<3600:
    if i mod 50 == 0:
      mood = MoonMood(int(r.roll * 30))
      hit m.dent, vec3(1, 0, 0), r.roll * 0.3
    let v: float32 = if i < 1800: 8 * sin(float32(i) / 90) else: 0
    x += v * Step
    let at = vec3(x, MoonRadius, 0)
    let to = unit(eye - at)
    step roll, Step, vec3(v * Step, 0, 0), vec3(v, 0, 0), to, to, one(v == 0)
    go m.face, mood, default(FaceParts), 1, Step
    update m, MoonView(dt: Step, at: at, turn: roll.q, look: eye, full: 1, legs: r.roll,
      eye: eye, right: vec3(1, 0, 0)), bones
    allFinite bones
    let q = roll.q
    check abs(q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w - 1) < 1e-5
  # at rest it looks at the camera, and the dents are gone
  check dot(m.turned.z, unit(eye - vec3(x, MoonRadius, 0))) > 0.99

proc moonFeels() =
  var m = initMind(3)
  let heroes = [MoonHero(id: 1, at: vec3(3, 0, 4), ground: true)]
  var e = Plight(phase: Play, at: vec3(0, 2.8, 0), you: vec3(0, 20, 30), ahead: vec3(9, 2.8, 0))
  step m, e, heroes, Step
  check m.mood == Bound
  e.wall = 0.2
  step m, e, heroes, Step
  check m.mood == Brace
  feel m, Wince, 0.5, 2
  feel m, Laugh, 0.5, 1                    # of a lower rank
  step m, e, heroes, Step
  check m.mood == Wince
  e.phase = Drop
  e.age = 1
  step m, e, heroes, Step
  check m.mood == Scream
  check m.look == e.ahead
  for phase in MoonPhase:
    e.phase = phase
    for i in 0..<900:
      e.age = float32(i) * Step
      step m, e, heroes, Step
      check length(m.look) < 100

proc crabWorks() =
  var v = CrabView(dt: Step, face: vec3(0, 0, 1), team: Neutral, tie: vec3(0, 39, 0),
    ring: vec3(0, 0, -20))
  var c = initCrab(4, v)
  var bones = newSeq[Mat4](CrabBones)
  let heroes = [CrabHero(id: 1, team: 0, at: vec3(3, 0, 2), ground: true)]
  for i in 0..<3000:
    v.now += float64(Step)
    v.awake = i > 200 and i < 600
    v.v.x = if v.awake: 4 else: 0
    v.at.x += v.v.x * Step
    v.team = if i > 700 and i < 2000: 0 else: Neutral
    v.going = v.team == 0
    v.dug = i > 2200 and i < 2600
    check c.update(v, heroes, bones)
    allFinite bones
  leave c
  var left = 0
  while c.update(v, heroes, bones): inc left
  check left > 5 and left < 20

proc carriedThings() =
  var ball = initBall(5)
  var bones = newSeq[Mat4](BallBones)
  for i in 0..<300:
    roll ball, vec3(0.1, 0, 0.05), 1
    pose ball, BallLook(at: vec3(0, 1, 0), r: 0.3 + float32(i) * 0.008,
      burst: float32(i mod 50) / 50, camera: vec3(0, 20, 20)), float64(i) / 60, bones
    allFinite bones
  var satellite = initSputnik(5)
  var parts = newSeq[Mat4](SputnikBones)
  for i in 0..<600:
    pose satellite, SputnikLook(dt: Step, at: vec3(0, 2, float32(i) * 0.05), yaw: float32(i) * 0.1,
      open: float32(i div 100 mod 2), falling: i > 400, fall: vec3(0, -1, 0)), float64(i) / 60,
      parts
    allFinite parts

proc main() {.raises.} =
  springsSettle()
  let models = bakedModels()
  filesKeepClips models[Digby]
  for hero in HeroKind:
    let model = models[hero]
    handsMatch hero, model
    restIsIdentity model
    if len(model.body.legs) > 0: walks hero, model
    feetStayUp hero, model
    chainsSettle hero, model
    standsCalm hero, model
    acts hero, model
    randomLife hero, model
  mirrors models[Mira]
  moonRolls()
  moonFeels()
  crabWorks()
  carriedThings()
  echo "ok"

try: main()
except: quit "can't write or read the clips"
