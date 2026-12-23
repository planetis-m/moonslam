## Which way an arm points.
##
## An arm points somewhere on a ball. Two numbers say where: how far it swings,
## in radians, away from the way it hangs at ease, along two tangents. Both
## arms are worked out as left ones.

import std/math
import ../../rig/[figure, maths]

type
  ArmWay* = object
    along*, elbow*: Vec3          ## where the arm points, and square to it the elbow

const
  # the way it hangs at ease; one tangent goes out to the side, one up behind
  Ease = Vec3(x: 0.425569, y: -0.749812, z: 0.50663)
  Side = Vec3(x: 0.904926, y: 0.352622, z: -0.238258)
  Up = Vec3(x: 0, y: 0.559857, z: 0.828589)
  Elbow = Vec3(x: 0.475327, y: -0.291184, z: -0.830227)

proc armWay*(a, b, twist: float32): ArmWay =
  ## The arm's direction from its two swings, the elbow turned by `twist`.
  let far = sqrt(a * a + b * b + 1e-12)
  let angle: float32 = if far < 2.6: far else: 2.95 - 0.35 * exp((2.6 - far) / 0.35)
  let c = cos(angle)
  let along = Ease * c + (Side * a + Up * b) * (sin(angle) / far)
  let elbow = Elbow - (Ease + along) * (dot(Elbow, along) / (1 + c + 1e-6))
  result = ArmWay(along: along, elbow: elbow * cos(twist) + cross(along, elbow) * sin(twist))

proc armSwings*(v: Vec3): (float32, float32) =
  ## The two swings that point an arm along `v`.
  let way = unit(v)
  let c = clamp(dot(way, Ease), -1, 1)
  let off = way - Ease * c
  let (a, b) = (dot(off, Side), dot(off, Up))
  let far = length(a, b)
  let k = if far == 0: 0'f32 else: arccos(c) / far
  result = (a * k, b * k)

func shoulderRise*(up: float32): float32 {.inline.} =
  let t = 0.5 + 0.5 * up
  result = 0.62 * t * t

func shoulderReach*(ahead, far: float32): float32 {.inline.} = 0.42 * ahead * far

proc shoulderAt*(arm: Arm; rise, reach: float32): Vec3 =
  ## The shoulder joint once the collar has lifted and swung.
  let v = arm.joint - arm.collar
  let (cr, sr) = (cos(rise), sin(rise))
  let (cs, ss) = (cos(reach), sin(reach))
  let x = v.x * cr - v.y * sr
  result = arm.collar + vec3(x * cs - v.z * ss, v.x * sr + v.y * cr, x * ss + v.z * cs)

func elbowBend*(arm: Arm; far: float32): float32 =
  ## How far the elbow bends to bring the wrist this near the shoulder.
  let (u, f) = (arm.upper, arm.fore)
  result = arccos(clamp((far * far - u * u - f * f) / (2 * u * f), -1, 1))

func elbowOff*(arm: Arm; bend: float32): tuple[far, along, across: float32] =
  ## How far the wrist then is, and where the elbow is seen from the line to
  ## it, in lengths of the upper arm.
  let (u, f) = (arm.upper, arm.fore)
  let far = sqrt(u * u + f * f + 2 * u * f * cos(bend))
  result = (far: far, along: (u + f * cos(bend)) / far, across: f * sin(bend) / far)

func handDrop*(hand, palm, slope: float32): float32 {.inline.} =
  ## How far a hand reaches below its wrist.
  hand * (0.59 + 0.22 * slope) + palm * slope

func handSlope*(hand, palm, drop: float32): float32 {.inline.} =
  (drop - 0.59 * hand) / (palm + 0.22 * hand)

func knuckle*(hand: float32): float32 {.inline.} =
  ## The size a hand counts for when it might touch something.
  softMin(hand, 0.44, 0.03)
