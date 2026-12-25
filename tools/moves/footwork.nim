## The feet of a run: each stands as fast as the ground goes by, pushes off,
## kicks up behind, passes under the hip and reaches out for its next place.

import std/math
import ../../rig/[bones, clips, figure, maths, rigging]

type
  Key = object
    ## Where the ball of a foot is in a swing, in leg lengths from the hip's
    ## place on the ground, and how far the heel is up.
    at, z, y, heel: float32

const
  Ahead: float32 = 0.52        ## a foot lands so far ahead, in leg lengths,
  Behind: float32 = 0.76       ## and leaves the ground so far behind
  MostStretch: float32 = 1.2   ## of a leg that stands
  LongestStand: float32 = 0.6  ## of a stride

proc curve(a, b, slopeA, slopeB, t: float32): float32 =
  ## From `a` to `b` while `t` goes from 0 to 1.
  let u = 1 - t
  result = a * (u * u * (1 + 2 * t)) + b * (t * t * (3 - 2 * t)) + slopeA * (t * u * u) -
    slopeB * (t * t * u)

proc along(keys: array[5, Key]; at, speed: float32): Key =
  ## The swing at `at`, 0 to 1. Its ends go along with the ground, at `speed`.
  var i = 0
  while i < 3 and at > keys[i + 1].at: inc i
  let (a, b) = (keys[i], keys[i + 1])
  let long = b.at - a.at
  let t = (at - a.at) / long
  proc slope(keys: array[5, Key]; i: int; speed: float32): Key {.nimcall.} =
    if i == 0: Key(z: -speed, y: 1.5, heel: 2)
    elif i == 4: Key(z: -speed, y: -2.2, heel: 0)
    else:
      let k = 1 / (keys[i + 1].at - keys[i - 1].at)
      Key(z: (keys[i + 1].z - keys[i - 1].z) * k, y: (keys[i + 1].y - keys[i - 1].y) * k,
        heel: (keys[i + 1].heel - keys[i - 1].heel) * k)
  let (s, e) = (slope(keys, i, speed), slope(keys, i + 1, speed))
  result = Key(at: at, z: curve(a.z, b.z, s.z * long, e.z * long, t),
    y: max(0'f32, curve(a.y, b.y, s.y * long, e.y * long, t)),
    heel: curve(a.heel, b.heel, s.heel * long, e.heel * long, t))

proc hipsOf(c: Clip; b: Body; leg: int): seq[Vec3] =
  ## Where the leg begins, frame by frame.
  result = @[]
  for i in 0..<c.frames:
    var m = default(Motion)
    sample c, float32(i) / FrameRate, b, m
    add result, m.extra.hips + axesOf(m.turns[0]) * b.joint(b.legs[leg].first, Hips)

proc reaches(b: Body; leg: int; hip, ball: Vec3; heel: float32): bool =
  ## Whether the leg gets a foot there without stretching much.
  let first = b.legs[leg].first
  let ankle = ball - axesOf(rotation(Upright.x, heel)) * b.joint(first + 3, first + 2)
  result = length(ankle - hip) < MostStretch * b.legLength

proc stride*(c: var Clip; b: Body; lift: float32) =
  ## Gives the legs of a gait a clean stride. When each comes down, and where
  ## its lane is, stays as it was.
  let frames = c.frames - 1
  let legs = len(b.legs)
  let long = b.legLength
  let speed = abs(c.speed)
  let forward: float32 = if c.speed < 0: -1 else: 1
  let runs = smooth((speed - 1) / 5)
  let step = speed * c.length / float32(frames)  # over the ground, in a frame
  for leg in 0..<legs:
    template now(i: int): untyped = c.legs[(i mod frames) * legs + leg]
    var first = 0
    for i in 1..<frames:
      if now(i).down > 0.5 and now(i + frames - 1).down <= 0.5: first = i
    let hips = c.hipsOf(b, leg)
    var home: float32 = 0
    for i in 0..<frames: home += hips[i].z / float32(frames)
    let middle = now(first + 1)
    let x = middle.ball.x
    let low = middle.ball.y
    let yaw = yawOf(axesOf(middle.foot).z)
    let off = 0.55 + 0.35 * runs    # the heel as it pushes off
    # stands as long as the leg can reach
    var stands = min(int((Ahead + Behind) * long / step + 0.5), int(LongestStand * float32(frames)))
    var (sweep, front) = (0'f32, 0'f32)
    while true:
      sweep = step * float32(stands)
      front = sweep * (Ahead / (Ahead + Behind))
      let comes = vec3(x, low, home + forward * front)
      let goes = vec3(x, low, home + forward * (front - sweep))
      if stands <= 2 or (b.reaches(leg, hips[first], comes, -0.12) and
          b.reaches(leg, hips[(first + stands) mod frames], goes, off)):
        break
      dec stands
    let swing = float32(frames - stands)
    let high = lift * (0.2 + 0.8 * runs)
    let (from1, to) = ((front - sweep) / long, front / long)
    let keys = [Key(at: 0, z: from1, y: 0, heel: off),
      Key(at: 0.24, z: from1 - 0.12 * runs, y: 0.5 * high, heel: 0.7 + 0.75 * runs),
      Key(at: 0.55, z: 0.12, y: 0.52 * high, heel: 0.35 + 0.45 * runs),
      Key(at: 0.82, z: to + 0.16 * runs, y: 0.3 * high, heel: -0.1 - 0.15 * runs),
      Key(at: 1, z: to, y: 0, heel: -0.12)]
    for i in 0..<frames:
      var k: Key
      let down = i <= stands
      if down:
        let t = float32(i) / float32(stands)
        k = Key(at: t, z: to - t * sweep / long, y: 0,
          heel: -0.12 * (1 - smooth(t / 0.25)) + keys[0].heel * smooth((t - 0.35) / 0.65))
      else:
        k = keys.along(float32(i - stands) / swing, step * swing / long)
      if forward < 0: k.heel = max(0'f32, k.heel * 0.6)
      let foot = rotation(Upright.y, yaw) * rotation(Upright.x, k.heel)
      let flat = if down: max(0'f32, k.heel) else: 0.35 * max(0'f32, k.heel)
      now(first + i) = LegPose(
        ball: vec3(x, low + k.y * long, home + forward * k.z * long),
        knee: unit(vec3(sideOf(leg) * 0.12, 0, 1)), foot: foot,
        toe: rotation(Upright.x, -flat), down: (if down and i < stands: 1'f32 else: 0))
    c.legs[frames * legs + leg] = c.legs[leg]
