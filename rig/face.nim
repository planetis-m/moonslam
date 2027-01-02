## What a face shows: lids, brows and mouth from the pose and from feelings
## that come and go, where the eyes look, and blinking.

import std/math
import kit/springs
import ../core/chance
import figure, maths

type
  Mood* {.pure.} = enum
    Calm = "calm", Proud = "proud", Surprised = "surprised", Furious = "furious", Hurt = "hurt",
    Happy = "happy", Straining = "straining", Dizzy = "dizzy", Asleep = "asleep"

  FacePart* {.pure.} = enum
    Lids, Brows, Mouth, Corners, GazeX, GazeY, Effort, Daze

  FaceLook* = array[FacePart, float32]

  Feeling = object
    shows: Spring
    much: float32
    until: Seconds

  Face* = object
    shown*: FaceLook
    awake*: bool               ## never blinks, for a portrait
    chance*: Chance
    parts: array[FacePart, Spring]
    feelings: array[Mood, Feeling]
    t, blinkAt: Seconds
    twice: bool

const
  Moods*: array[Mood, FaceLook] = [
    [0'f32, 0, 0, 0, 0, 0, 0, 0],
    [0.25'f32, 0.15, 0, 0.6, 0, 0.35, 0, 0],
    [-1'f32, -0.6, 0.6, 0, 0, 0, 0, 0],
    [0.15'f32, 1, 0.55, -0.7, 0, 0, 0.8, 0],
    [0.8'f32, -1, 0.35, -1, 0, -0.3, 0.7, 0],
    [0.45'f32, -0.25, 0.7, 1, 0, 0.1, 0, 0],
    [0.35'f32, 0.6, 0.2, -0.8, 0, 0, 1, 0],
    [-0.2'f32, -0.5, 0.3, -0.2, 0, 0, 0, 1],
    [1'f32, 0, 0.1, 0.1, 0, 0, 0, 0]]
  Paces: FaceLook = [26'f32, 17, 20, 15, 34, 34, 16, 9]
  BlinkTime: float32 = 0.17

proc initFace*(temper: Temper; seed: int): Face =
  result = default(Face)
  result.chance.seed = uint32(seed * 977 + 1)
  for part in FacePart: result.parts[part] = startAt(0)
  for mood in Mood: result.feelings[mood].shows = startAt(0)
  result.blinkAt = 0.4 + result.chance.roll * temper.blink

proc feel*(f: var Face; temper: Temper; mood: Mood; much, time: float32) =
  ## Shows a mood for a while, on top of what the pose shows.
  let shows = min(1'f32, much * temper.shows)
  if f.t >= f.feelings[mood].until:
    f.feelings[mood].much = shows
    f.feelings[mood].until = f.t + time
  else:
    f.feelings[mood].much = max(f.feelings[mood].much, shows)
    f.feelings[mood].until = max(f.feelings[mood].until, f.t + time)

proc blink*(f: var Face) =
  if f.t > f.blinkAt + BlinkTime: f.blinkAt = f.t

proc blinks(f: var Face; temper: Temper) =
  let since = if f.awake: 0'f32 else: float32(f.t - f.blinkAt)
  if since > BlinkTime:
    f.twice = not f.twice and f.chance.roll > 0.78
    f.blinkAt = f.t + (if f.twice: 0.06'f32 else: temper.blink * (0.45 + 1.1 * f.chance.roll))
  elif since > 0 and f.shown[Lids] < 1:
    let shut = if since < 0.06: smoother(since / 0.06)
      else: 1 - smoother((since - 0.075) / (BlinkTime - 0.075))
    f.shown[Lids] += (1 - f.shown[Lids]) * shut * (1 - clamp(f.parts[Daze].x, 0, 1))

proc update*(f: var Face; temper: Temper; dt: float32; pose: array[5, float32]; axes: Axes;
    eyes, target: Vec3; looks, dazed: bool) =
  ## Moves the face on. `axes` are the head's; `target` counts if it `looks`.
  f.t += dt
  var goal: FaceLook = [pose[0], pose[1], pose[2], pose[3], 0, 0, pose[4], one(dazed)]
  if looks:
    let to = (target - eyes).seenFrom(axes)
    let seen = clamp((to.z / (length(to) + 1e-6) + 0.35) / 0.5, 0, 1)
    goal[GazeX] = clamp(arctan2(to.x, to.z) / 0.75, -1, 1) * seen
    goal[GazeY] = clamp(arctan2(to.y, length(to.x, to.z)) / 0.75, -1, 1) * seen
  for mood in Mood:
    let on = f.t < f.feelings[mood].until
    if on: follow f.feelings[mood].shows, f.feelings[mood].much, 22, dt
    else: follow f.feelings[mood].shows, 0, 7, dt
    let much = f.feelings[mood].shows.x
    if much > 0.001:
      for part in [Lids, Brows, Mouth, Corners, Effort]:
        goal[part] += (Moods[mood][part] - goal[part]) * much
      goal[GazeY] += Moods[mood][GazeY] * much
  for part in FacePart:
    follow f.parts[part], goal[part], Paces[part], dt
    f.shown[part] = f.parts[part].x
  blinks f, temper
  for part in FacePart:
    f.shown[part] = clamp(f.shown[part], (if part in {Mouth, Effort, Daze}: 0'f32 else: -1), 1)
