## How a character is built and how it carries itself: measures, the skeleton
## that follows from them, and the table of its temper.

import std/math
import bones, maths

export bones

type
  Slot* = object
    ## A height, and how far ahead of the middle.
    up*, ahead*: float32

  ArmShape* = object
    root*, wide*, y*, z*: float32  ## collar and shoulder, from the middle
    upper*, fore*, palm*, hand*: float32
    away*: float32 = 35            ## degrees from hanging straight down

  LegPair* = object
    wide*, front*: float32
    phase*: float32

  LegShape* = object
    thigh*, shin*, ankle*, heel*, ball*, toe*, wide*: float32

  Bowl* = object
    ## A glass the chain stays inside.
    at*: Vec3
    r*, head*: float32

  ChainShape* = object
    first*, on*: Bone
    links*: range[1..15]
    at*, dir*: Vec3
    length*: float32
    curl*: float32
    root*, tip*: float32         ## stiffness at either end, Hz
    damp*: float32
    weight*: float32 = 0.3
    air*: float32 = 0.5
    flutter*: float32
    wind*: Vec3
    clear*: float32
    inside*: Bowl

  LumpShape* = object
    ## Something soft or loose that swings on one bone. On the hips it hangs,
    ## elsewhere it stands.
    bone*, on*: Bone
    at*: Vec3
    thick*, hz*, damp*: float32
    give*: Vec3

  Extra* = object
    ## A bone that only follows another.
    bone*, on*: Bone
    at*: Vec3

  FigureShape* = object
    big*: float32 = 1
    hips*, waist*, chest*, neck*, head*: Slot
    top*: float32
    lie*: float32
    hover*: float32 = -1         ## height for one without legs
    halfWide*, halfDeep*: float32  ## of the trunk
    skullAt*: Slot
    skullHalf*: Vec3 = Vec3(x: -1, y: 0, z: 0)  ## below 0: worked out from the height
    face*: Slot
    faceOnChest*: bool
    arms*: seq[ArmShape]         ## left and right, then a second pair
    legs*: seq[LegPair]
    leg*: LegShape
    chains*: seq[ChainShape]
    lumps*: seq[LumpShape]
    own*: seq[Extra]

  Temper* = object
    ## How it shows what it feels. 1 is ordinary.
    gives*: float32 = 1          ## to a blow
    narrow*: float32 = 1         ## how close together the feet run
    blink*: float32 = 3.4        ## seconds between two
    eyes*: float32 = 1           ## how lively they are
    shows*: float32 = 1          ## how much of a feeling

  # ---------------------------------------------------------------------------
  # What the engine works with

  Skeleton* = ref object
    order*: seq[Bone]            ## the bones it has, as the model's file has them: parents first
    has*: set[Bone]
    parent*: array[Bone, Bone]   ## the root's is itself
    rest*: array[Bone, Vec3]     ## where each is in the rest pose

  Arm* = object
    side*: float32               ## 1 left, -1 right
    on*: Bone                    ## the trunk joint it grows from
    first*: Bone                 ## its shoulder; upper, fore, hand, mitt, thumb follow
    collar*, joint*: Vec3
    upper*, fore*, palm*, hand*: float32
    thickUpper*, thickFore*: float32
    nimble*: float32
    rest*: Vec3                  ## which way it points in the rest pose, as a left arm

  Leg* = object
    at*: Vec3
    side*: float32
    phase*: float32
    wide*, ahead*: float32       ## how far out and forward it stands
    lane*: float32               ## how far out it runs
    first*: Bone                 ## its thigh; shin, foot, toe follow

  Body* = object
    shape*: FigureShape
    skeleton*: Skeleton
    arms*: seq[Arm]
    legs*: seq[Leg]
    legLength*: float32
    halfHips*, halfBelly*, halfRibs*, halfHead*: Vec3
    skull*: Vec3                 ## the head's middle, from the head joint
    boot*: Boot
    high*: float32

  Boot* = object
    toe*, round*, heel*, wide*: float32
    shaft*: float32              ## from the ball's middle up to the ankle

func slot*(up: float32; ahead: float32 = 0): Slot = Slot(up: up, ahead: ahead)

func isLeft*(limb: int): bool {.inline.} = (limb and 1) == 0
  ## Arms and legs come in pairs, the left one first.

proc add(s: Skeleton; bone, parent: Bone; at: Vec3) =
  add s.order, bone
  incl s.has, bone
  s.parent[bone] = parent
  s.rest[bone] = at

proc skeletonOf(f: FigureShape): Skeleton =
  result = Skeleton()
  let slots = [f.hips, f.waist, f.chest, f.neck, f.head]
  for i in 0..<5:
    add result, Hips + i, Hips + max(0, i - 1), vec3(0, slots[i].up, slots[i].ahead)
  for i in 0..<len(f.arms):
    let arm = f.arms[i]
    let side = sideOf(i)
    let first = ArmBones[i]
    let along = vec3(sin(arm.away * Degree) * side, -cos(arm.away * Degree), 0)
    let joint = vec3(arm.wide * side, arm.y, arm.z)
    let wrist = joint + along * (arm.upper + arm.fore)
    add result, first, (if i < 2: Chest else: Waist), vec3(arm.root * side, arm.y, arm.z)
    add result, first + 1, first, joint
    add result, first + 2, first + 1, joint + along * arm.upper
    add result, first + 3, first + 2, wrist
    add result, first + 4, first + 3, wrist + along * arm.palm
    add result, first + 5, first + 3, wrist + along * (arm.palm * 0.55) +
      vec3(0, 0, arm.hand * 0.75)
  for i in 0..<len(f.legs) * 2:
    let pair = f.legs[i div 2]
    let first = LegBones[i]
    let hip = vec3(pair.wide * sideOf(i), f.leg.ankle + f.leg.shin + f.leg.thigh, pair.front)
    add result, first, Hips, hip
    add result, first + 1, first, vec3(hip.x, hip.y - f.leg.thigh, hip.z)
    add result, first + 2, first + 1, vec3(hip.x, f.leg.ankle, hip.z)
    add result, first + 3, first + 2, vec3(hip.x, 0, hip.z + f.leg.ball)
  for l in f.lumps: add result, l.bone, l.on, l.at
  for c in f.chains:
    let bend = aboutAxis(Upright.x, c.curl * Degree)
    var way = unit(c.dir) * (c.length / float32(c.links))
    var at = c.at
    for n in 0..<c.links:
      add result, c.first + n, (if n > 0: c.first + (n - 1) else: c.on), at
      at += way
      way = bend * way
  for o in f.own: add result, o.bone, o.on, o.at

proc armOf(f: FigureShape; i: int; s: Skeleton): Arm =
  let e = f.arms[i]
  let on = if i < 2: Chest else: Waist
  let thick = min(e.hand, 0.46'f32)
  let origin = s.rest[on]
  result = Arm(side: sideOf(i), on: on, first: ArmBones[i],
    collar: vec3(e.root, e.y, e.z) - origin, joint: vec3(e.wide, e.y, e.z) - origin,
    upper: e.upper, fore: e.fore, palm: e.palm, hand: e.hand,
    thickUpper: thick * 0.5, thickFore: thick * 0.58, nimble: min(1'f32, 0.45 / e.palm),
    rest: vec3(sin(e.away * Degree), -cos(e.away * Degree), 0))

func legOf(f: FigureShape; i: int; long, narrow: float32): Leg =
  let pair = f.legs[i div 2]
  let four = len(f.legs) > 1
  let fore = pair.front >= 0
  let ahead: float32 = if four and fore: 0.26 elif four: -0.26 elif i.isLeft: 0.11 else: -0.12
  let track: float32 = if four and fore: 0.6 elif four: 1.35 else: 0.42
  let x = pair.wide * sideOf(i)
  result = Leg(at: Vec3(x: x, y: f.leg.ankle + f.leg.shin + f.leg.thigh, z: pair.front),
    side: sideOf(i), phase: fraction(2 - pair.phase - (if i.isLeft: 0'f32 else: 0.5)),
    wide: long * (if four: 0.32'f32 else: 0.15), ahead: long * ahead, lane: x * track * narrow,
    first: LegBones[i])

proc bodyOf*(f: FigureShape; narrow: float32): Body =
  ## `narrow` is the temper's: how close together the feet run.
  let s = skeletonOf(f)
  var arms: seq[Arm] = @[]
  for i in 0..<len(f.arms): add arms, armOf(f, i, s)
  let long: float32 = if len(f.legs) > 0: f.leg.thigh + f.leg.shin else: 0.65
  var legs: seq[Leg] = @[]
  for i in 0..<len(f.legs) * 2: add legs, legOf(f, i, long, narrow)
  let (wide, deep) = (f.halfWide, f.halfDeep)
  let head = clamp((f.top - f.head.up) / 2, 0.2, 0.5)
  let given = f.skullHalf.x >= 0
  let round = clamp(f.leg.ankle * 0.3, 0.025, 0.06)
  result = Body(shape: f, skeleton: s, arms: arms, legs: legs, legLength: long,
    halfHips: vec3(wide * 0.95, max(wide * 0.5, (f.waist.up - f.hips.up) * 0.8), deep * 0.95),
    halfBelly: vec3(wide * 0.92, max(wide * 0.5, (f.chest.up - f.waist.up) * 0.8), deep * 0.95),
    halfRibs: vec3(wide, max(wide * 0.62, (f.neck.up - f.chest.up) * 0.62), deep),
    halfHead: (if given: f.skullHalf else: vec3(head * 0.8, head * 0.85, head * 0.8)),
    skull: (if given: vec3(0, f.skullAt.up - f.head.up, f.skullAt.ahead - f.head.ahead)
      else: vec3(0, head * 0.9, 0)),
    boot: Boot(toe: f.leg.ball, round: round, heel: f.leg.heel, wide: f.leg.wide,
      shaft: f.leg.ankle - round),
    high: (if len(f.legs) > 0 or f.hover < 0: f.hips.up else: f.hover))

proc joint*(b: Body; bone, on: Bone): Vec3 {.inline.} =
  ## From one bone to another in the rest pose.
  b.skeleton.rest[bone] - b.skeleton.rest[on]

func crouch*(b: Body): float32 =
  ## How low the hips can go.
  result = if len(b.legs) > 0: b.high - b.legs[0].at.y + b.shape.leg.ankle + 0.5 * b.legLength
    else: min(b.high * 0.5, b.halfHips.y + 0.1)
