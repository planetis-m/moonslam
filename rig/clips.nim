## Keyframed motion, 30 frames a second: how the trunk and the arms are
## turned, where the feet stand, and what goes with it. `tools/bake_moves`
## writes the files.

import std/[math, paths, syncio]
import figure, maths, moves

const
  FrameRate*: float32 = 30
  MostTurns* = 5 + 4 * 6               ## the trunk and the arms, in this order
  Trails* = 8

type
  LegPose* = object
    ## Of one leg, seen from the place it stands on.
    ball*: Vec3                ## the ball of the foot
    knee*: Vec3                ## which way the knee points
    foot*, toe*: Quat          ## the toe's from the foot
    down*: float32             ## 1 while it stands

  Extra* = object
    ## What a frame says besides turns.
    hips*: Vec3                ## from the place it stands on
    tall*: float32             ## how far the trunk is stretched
    face*: array[5, float32]
    big*: array[4, float32]    ## the hands' sizes
    trails*: array[Trails, float32]  ## of Nox's cloak

  Clip* = object
    length*, hit*: float32
    repeats*: float32          ## the time it starts over from, or -1
    lands*, turns*: bool       ## `turns`: every other time it is played mirrored
    speed*: float32            ## of a gait: how fast it goes, in metres a second
    phase*, cycle*: float32    ## where in the stride and in the body's round it begins
    frames*: int
    quats*: seq[SmallQuat]     ## frame after frame, its turns one after the other
    legs*: seq[LegPose]
    extras*: seq[Extra]

  SmallQuat = array[4, int16]

  Motion* = object
    ## One moment of a clip, or a mixture.
    turns*: array[MostTurns, Quat]  ## against the parent; the hips' in the world
    legs*: array[4, LegPose]
    extra*: Extra

  GaitKind* {.pure.} = enum
    Still, Idle, Air, Back, Walk, Slow, Run, Fast, Faster, Sprint

  ClipSet* = ref object
    gaits*: array[GaitKind, Clip]
    moves*: array[Move, Clip]  ## `frames` 0 for none

func turnsOf*(b: Body): int = 5 + b.arms.len * 6

func boneAt*(i: int): Bone =
  ## Which bone a turn is of.
  if i < 5: Hips + i else: ArmBones[(i - 5) div 6] + (i - 5) mod 6

proc add*(c: var Clip; m: Motion; b: Body) =
  for i in 0..<b.turnsOf:
    let q = m.turns[i]
    c.quats.add [int16(q.x * 32767), int16(q.y * 32767), int16(q.z * 32767), int16(q.w * 32767)]
  for i in 0..<b.legs.len: c.legs.add m.legs[i]
  c.extras.add m.extra
  inc c.frames

proc nlerp*(a, b: Quat; share: float32): Quat {.inline.} =
  let to = if dot(a, b) < 0: -share else: share
  let keep = 1 - share
  result = Quat(x: a.x * keep + b.x * to, y: a.y * keep + b.y * to, z: a.z * keep + b.z * to,
    w: a.w * keep + b.w * to).normalized

proc mix*(a, b: LegPose; share: float32): LegPose =
  LegPose(ball: mix(a.ball, b.ball, share), knee: mix(a.knee, b.knee, share),
    foot: nlerp(a.foot, b.foot, share), toe: nlerp(a.toe, b.toe, share),
    down: mix(a.down, b.down, share))

proc mix*(a, b: Extra; share: float32): Extra =
  result = Extra(hips: mix(a.hips, b.hips, share), tall: mix(a.tall, b.tall, share))
  for i in 0..<5: result.face[i] = mix(a.face[i], b.face[i], share)
  for i in 0..<4: result.big[i] = mix(a.big[i], b.big[i], share)
  for i in 0..<Trails: result.trails[i] = mix(a.trails[i], b.trails[i], share)

proc sample*(c: Clip; time: float32; b: Body; into: var Motion) =
  let at = clamp(time * FrameRate, 0, float32(c.frames - 1) - 0.001)
  let n = int(at)
  let share = at - float32(n)
  let turns = b.turnsOf
  let legs = b.legs.len
  template quat(i: int): Quat =
    Quat(x: float32(c.quats[i][0]), y: float32(c.quats[i][1]), z: float32(c.quats[i][2]),
      w: float32(c.quats[i][3]))
  for i in 0..<turns: into.turns[i] = nlerp(quat(n * turns + i), quat((n + 1) * turns + i), share)
  for i in 0..<legs: into.legs[i] = mix(c.legs[n * legs + i], c.legs[(n + 1) * legs + i], share)
  into.extra = mix(c.extras[n], c.extras[n + 1], share)

# -----------------------------------------------------------------------------
# Files

type Header = object
  length, hit, repeats, speed, phase, cycle: float32
  lands, turns: bool
  frames, quats, legs: int32

proc put[T](f: var File; x: seq[T]) =
  if x.len > 0: discard f.writeBuffer(addr x[0], x.len * sizeof(T))

proc get[T: HasDefault](f: var File; x: var seq[T]; n: int) =
  x = newSeq[T](n)
  if n > 0: discard f.readBuffer(addr x[0], n * sizeof(T))

proc write(f: var File; c: Clip) =
  var h = Header(length: c.length, hit: c.hit, repeats: c.repeats, speed: c.speed, phase: c.phase,
    cycle: c.cycle, lands: c.lands, turns: c.turns, frames: int32(c.frames),
    quats: int32(c.quats.len), legs: int32(c.legs.len))
  discard f.writeBuffer(addr h, sizeof(Header))
  f.put c.quats
  f.put c.legs
  f.put c.extras

proc read(f: var File; c: var Clip) {.raises.} =
  var h = default(Header)
  if f.readBuffer(addr h, sizeof(Header)) != sizeof(Header): raise ValueError
  c = Clip(length: h.length, hit: h.hit, repeats: h.repeats, lands: h.lands, turns: h.turns,
    speed: h.speed, phase: h.phase, cycle: h.cycle, frames: int(h.frames))
  f.get c.quats, int(h.quats)
  f.get c.legs, int(h.legs)
  f.get c.extras, c.frames

proc save*(s: ClipSet; file: Path) {.raises.} =
  var f = default(File)
  if not open(f, $file, fmWrite): raise IOError
  for g in GaitKind: f.write s.gaits[g]
  for a in Move: f.write s.moves[a]
  f.close()

proc loadClips*(file: Path): ClipSet {.raises.} =
  result = ClipSet()
  var f = default(File)
  if not open(f, $file, fmRead): raise IOError
  for g in GaitKind: f.read result.gaits[g]
  for a in Move: f.read result.moves[a]
  f.close()
