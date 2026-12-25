## What a hero wears: which place on the body each item gets, and how it
## moves there. `dress` when the items change; every frame, after the
## character's `update`, `live` moves an item's parts and `hang` writes the
## matrices of one of its seats. The looks are in `gfx/worn.nim`.

import std/math
import ../core/[kinds, pools]
import actor, character, figure, maths, performer, rigging, springs

const
  MostParts = 12               ## of one item
  MostSeats = 4                ## a thing on each of Moss's feet
  MostWorn = 5

type
  Spot* {.pure.} = enum
    ## Places on a body.
    Back, BackL, BackR, Rump, HipL, HipR, Chest, ShoulderL, ShoulderR, Ear, Slung, Sword,
    Hand, Round, Feet, Soles

  Want {.pure.} = enum
    ## Where an item would like to be.
    OnBack, OnRump, OnHip, OnShoulder, OnFeet, AtEar, InHand, UnderSoles, AllRound,
    Slinging, LikeSword

  Seat = object
    ## A place in the body's rest pose, turned in degrees.
    bone: Bone
    at: Vec3
    yaw, up, roll: float32
    size: float32
    girth: Vec3                ## of the belly, for what goes round it; or nothing

  ItemPart* = object
    ## A moving part of an item: a bone of its shape.
    at*: Vec3
    parent*: int               ## -1 at the top

  ItemParts* = array[ItemKind, seq[ItemPart]]
    ## Of all items. One without any has a single part.

  Dangle = object
    ## What hangs loosely lags behind, in metres.
    off, v: Vec3
    at, went: Vec3             ## where it hangs from, and how fast that moved
    born: bool

  WornSeat* = object
    ## One place where an item is drawn.
    spot*: Spot
    mirrored*: bool
    bone: Bone
    rel: Place                 ## from the bone, in the rest pose
    fit: Vec4
    swing: Dangle

  PartPose = object
    turn, move, grow: Vec3     ## the turn in degrees

  Glide {.pure.} = enum
    Ready, Flame, Straight, Full, Eyes, Back, Up, Whole

  WornThing* = object
    ## An item as it is worn.
    kind*: ItemKind
    seats*: List[MostSeats, WornSeat]
    parts: List[MostParts, ItemPart]
    t: Seconds
    dt, ready, left, charge, speed: float32
    full, pace, size: Ease
    glides: array[Glide, Ease]
    poses: array[MostParts + 1, PartPose]
    shown: Vec4
    world: array[MostParts, Place]
    born: bool
    run, still, roll, next, dark: float32 ## the skates
    behind: Vec3
    canopy: Vec3               ## where the open parachute's cloth drags
    drags: bool
    wasReady: float32

  WornTold* = object
    ## What an item must know besides its hero's body.
    every*: float32            ## how long it takes to be ready again, or 0
    left*: float32 = -1        ## seconds until then, if the player knows
    used*: float32 = 1e9       ## seconds since it was last seen used
    tapped*: float32 = 1e9     ## since the double tap was got ready
    onGround*: bool
    itself*: bool              ## not a copy of the hero who has it
    umbrella*: bool            ## its umbrella can still catch something
    canJump*: bool             ## the hero's ability on Space is ready
    rocket*, unseen*: bool     ## the skates burn; nothing but eyes is seen
    pace*: float32             ## how fast the hero runs
    chute*: float32 = 1.5      ## how long the parachute carries them
    hasAim*: bool
    aim*: Vec3                 ## what the double tap hits, or the thorns' way
    cameraUp*, cameraBack*: Vec3

  JetFlame* = object
    ## A flame behind a skate, from `at` along `way`.
    at*, way*: Vec3
    wide*, long*: float32

  WornSet* = object
    ## All that one hero wears.
    things*: List[MostWorn, WornThing]
    flames*: List[MostSeats, JetFlame] ## to be drawn this frame
    sparks*: List[2, Vec3]     ## where sparks fly off a skate
    gleams*: List[2, Vec3]     ## where an umbrella has just become ready
    hero: HeroKind
    was: List[MostWorn, ItemKind]
    first: bool

  Room = object
    ## What an item takes at a spot: half its width, up, down and out.
    wide, up, down, out1: float32

  Box = object
    middle, half: Vec3
    axes: array[3, Vec3]

  Search = object
    hero: HeroKind
    wants: List[MostWorn, Want]
    taken, best: List[MostWorn, Spot]
    cost: float32

const
  AllParts = MostParts         # the pose of all together
  LooseLength: float32 = 0.42
  Damping: float32 = 0.22
  Hidden: float32 = -90        # how high up what isn't seen is
  NoRoom: float32 = 1e9
  Wants: array[ItemKind, Want] = [OnRump, OnHip, LikeSword, OnBack, OnShoulder, OnShoulder, AtEar,
    OnHip, Slinging, AllRound, OnBack, OnFeet, OnHip, OnFeet, UnderSoles, OnBack, InHand,
    OnBack]
  Rows: array[Spot, int] = [0, 1, 1, 2, 3, 3, 4, 5, 5, 6, 7, 8, 9, 10, 11, 11]
    # of `Seats`; what is on the right mirrors the left
  Flipped = {BackR, HipR, ShoulderR}
  Rooms: array[Spot, Room] = [
    Room(wide: 0.45, up: 0.48, down: 0.48, out1: 0.42),
    Room(wide: 0.42, up: 0.45, down: 0.45, out1: 0.4),
    Room(wide: 0.42, up: 0.45, down: 0.45, out1: 0.4),
    Room(wide: 0.4, up: 0.26, down: 0.26, out1: 0.46),
    Room(wide: 0.24, up: 0.04, down: 0.58, out1: 0.34),
    Room(wide: 0.24, up: 0.04, down: 0.58, out1: 0.34),
    Room(wide: 0.2, up: 0.04, down: 0.38, out1: 0.24),
    Room(wide: 0.18, up: 0.56, down: 0, out1: 0.4),
    Room(wide: 0.18, up: 0.56, down: 0, out1: 0.4),
    Room(), Room(), Room(), Room(), Room(), Room(), Room()]
  Apart = {Ear..Soles}         # nothing else gets in their way

template seat(b: Bone; px, py, pz, turned, raised, big: float32; rolled: float32 = 0;
    belly: Vec3 = Zero): Seat =
  Seat(bone: b, at: Vec3(x: px, y: py, z: pz), yaw: turned, up: raised, roll: rolled, size: big,
    girth: belly)

const
  Seats: array[HeroKind, array[12, Seat]] = [
    # back, left back, rump, left hip, chest, left shoulder, ear, slung, sword, hand,
    # round, left foot
    [ # halley
      seat(Chest, 0.38, 1.12, -0.66, 150, 22, 1.22),
      seat(Chest, 0.36, 0.88, -0.5, 146, 14, 0.8),
      seat(Hips, 0, 0.54, -0.5, 180, 8, 1.1),
      seat(Hips, 0.48, 0.68, 0.16, 106, 17, 1.18),
      seat(Chest, 0.05, 1.02, 0.31, 4, 8, 0.9),
      seat(Chest, 0.55, 1.12, 0.12, 14, 8, 1.24, -54),
      seat(Head, 0.47, 1.7, 0.02, 84, 12, 1),
      seat(Chest, 0, 0.98, -0.46, 180, 14, 0.95, -48),
      seat(Hips, 0.34, 0.76, 0.04, 138, -11, 1.05),
      seat(MittR, -0.72, 0.51, 0, 0, 0, 1, -36),
      seat(Chest, 0, 0.96, 0, 0, 0, 1, 0, Vec3(x: 0.36, y: 0.36, z: 0.33)),
      seat(FootL, 0.205, 0, 0.01, 0, 0, 1)],
    [ # thump
      seat(Chest, 0.42, 1.62, -0.98, 156, 10, 1.25),
      seat(Chest, 0.62, 1.62, -0.88, 140, 10, 1.05),
      seat(Hips, 0, 0.92, -0.92, 180, 4, 1.2),
      seat(Hips, 0.62, 1.3, 0.74, 42, 4, 1.05),
      seat(Hips, 0, 1.02, 0.9, 0, 6, 1.1),
      seat(Chest, 1, 2.02, 0.3, 0, 0, 1.2, -8),
      seat(Head, 0.98, 2.28, 0.42, 66, 14, 1.35),
      seat(Chest, 0, 1.42, -1.02, 180, 6, 1.35, -44),
      seat(Hips, 1, 0.94, 0.1, 150, -10, 1.45),
      seat(MittR, -1.64, 0.5, 0, 0, 0, 2.3, -21),
      seat(Chest, 0, 1.45, 0, 0, 0, 1, 0, Vec3(x: 0.95, y: 0.9, z: 0.95)),
      seat(FootL, 0.43, 0, 0.02, 0, 0, 1.5)],
    [ # moss
      seat(Shell, 0, 0.98, -0.88, 180, 26, 1),
      seat(Shell, 0.8, 0.96, -0.42, 118, 22, 0.95),
      seat(Hips, 0, 0.62, -0.98, 180, 6, 0.95),
      seat(Shell, 0.78, 1, 0.44, 60, 14, 1),
      seat(Chest, 0, 0.86, 1.62, 0, 20, 0.8),
      seat(Shell, 0.6, 1.18, 0.46, 0, 0, 1, -22),
      seat(Head, 0.46, 1.52, 1.42, 80, 14, 1.05),
      seat(Shell, 0, 1.06, -0.84, 180, 34, 1.15, -62),
      seat(Hips, 0.72, 0.72, -0.5, 146, -10, 1.15),
      seat(Tree4, 0.26, 2.46, -0.36, 0, 0, 1.2),
      seat(Shell, 0, 0.74, 0, 0, 0, 1, 0, Vec3(x: 1.06, y: 0.5, z: 1.06)),
      seat(FootL, 0.5, 0, 0.64, 0, 0, 0.95)],
    [ # digby
      seat(Waist, 0, 1, -0.62, 180, 14, 1),
      seat(Waist, 0.42, 0.98, -0.52, 144, 12, 0.88),
      seat(Hips, 0, 0.62, -0.8, 180, 4, 0.9),
      seat(Hips, 0.64, 0.76, 0.02, 92, 6, 1),
      seat(Waist, 0.1, 0.96, 0.66, 8, 14, 0.9),
      seat(Chest, 0.52, 1.16, -0.06, 0, 0, 1, -20),
      seat(Head, -0.49, 1.62, 0, -86, 6, 1.05),
      seat(Waist, 0, 0.96, -0.56, 180, 12, 1, -46),
      seat(Hips, 0.6, 0.76, 0.05, 146, -12, 1.1),
      seat(MittL, 1, 0.39, -0.02, 0, 0, 1.45, 44),
      seat(Waist, 0, 0.82, -0.02, 0, 0, 1, 0, Vec3(x: 0.74, y: 0.5, z: 0.7)),
      seat(FootL, 0.33, 0, 0.02, 0, 0, 1.05)],
    [ # khep
      seat(Chest, 0, 1.6, -0.42, 180, 44, 0.9),
      seat(Chest, 0.62, 1.42, -0.56, 138, 30, 0.8),
      seat(Waist, 0, 0.62, -1.02, 180, 10, 0.9),
      seat(Hips, 0.66, 0.98, -0.04, 68, 16, 1.22),
      seat(Chest, 0.05, 1.1, 0.4, 4, 10, 0.85),
      seat(Chest, 0.54, 1.52, -0.02, 0, 0, 0.95, -20),
      seat(Head, 0.4, 1.88, -0.12, 62, 0, 1, -20),
      seat(Chest, 0, 1.46, -0.44, 180, 40, 1, -58),
      seat(Hips, 0.44, 0.76, 0.06, 138, -10, 1.15),
      seat(MittR, -1.02, 0.66, 0.1, 0, 0, 1.15, -33),
      seat(Waist, 0, 0.98, -0.04, 0, 0, 1, 0, Vec3(x: 0.44, y: 0.4, z: 0.42)),
      seat(FootL, 0.23, 0, -0.02, 0, 0, 0.95)],
    [ # laika
      seat(Tanks, 0, 0.84, -0.8, 180, 16, 0.9),
      seat(Tanks, 0.46, 0.8, -0.66, 142, 14, 0.8),
      seat(Hips, 0, 0.5, -0.74, 180, 8, 0.8),
      seat(Hips, 0.38, 0.74, 0.02, 92, 8, 0.95),
      seat(Chest, 0, 0.84, 0.36, 0, 14, 0.85),
      seat(Chest, 0.52, 0.98, -0.08, 0, 0, 0.95, -44),
      seat(Neck, 0.3, 1.76, -0.42, 40, 18, 1.05, -36),
      seat(Tanks, 0, 0.8, -0.78, 180, 14, 0.92, -50),
      seat(Hips, 0.38, 0.72, 0.06, 140, -12, 1),
      seat(MittL, 0.63, 0.44, 0, 0, 0, 1.15, 24),
      seat(Waist, 0, 0.78, 0, 0, 0, 1, 0, Vec3(x: 0.35, y: 0.34, z: 0.33)),
      seat(FootL, 0.19, 0, 0, 0, 0, 0.98)],
    [ # nox
      seat(Chest, 0, 0.86, -0.52, 180, 20, 0.95),
      seat(Chest, 0.42, 0.84, -0.44, 142, 18, 0.85),
      seat(Hips, 0, 0.52, -0.72, 180, 22, 0.85),
      seat(Hips, 0.6, 0.72, 0.1, 84, 12, 0.95),
      seat(Chest, 0.02, 0.82, 0.52, 0, 16, 0.85),
      seat(Chest, 0.5, 1.04, -0.02, 0, 0, 0.95, -34),
      seat(Head, 0.59, 1.48, 0.06, 84, 8, 1),
      seat(Chest, 0, 0.9, -0.48, 180, 20, 0.95, -48),
      seat(Hips, 0.55, 0.82, 0, 144, -12, 1.05),
      seat(MittR, -0.92, 0.5, 0.08, 0, 0, 1.45, -42),
      seat(Chest, 0, 0.84, 0.02, 0, 0, 1, 0, Vec3(x: 0.6, y: 0.44, z: 0.56)),
      seat(Hips, 0.3, 0.02, 0.42, 0, 0, 0.95)],
    [ # mira
      seat(Fan, 0, 1.6, -0.52, 180, 72, 0.78),
      seat(Fan, 0.56, 1.6, -0.4, 160, 74, 0.7),
      seat(Fan, 0, 1.4, -0.74, 180, 58, 0.85),
      seat(Waist, 0.46, 1.16, 0.1, 82, 10, 0.8),
      seat(Chest, 0, 1.4, 0.13, 0, 8, 0.6),
      seat(Chest, 0.22, 1.5, 0.04, 0, 0, 0.8, -52),
      seat(Head, 0.15, 1.94, 0, 86, 14, 0.85),
      seat(Fan, 0, 1.56, -0.4, 180, 70, 0.9, -52),
      seat(Waist, 0.28, 1.14, 0.05, 140, -24, 1),
      seat(MittR, -0.68, 1.08, 0, 0, 0, 0.72, -50),
      seat(Chest, 0, 1.38, 0, 0, 0, 1, 0, Vec3(x: 0.17, y: 0.2, z: 0.15)),
      seat(FootL, 0.13, 0, 0, 0, 0, 0.72)],
    [ # newt
      seat(Pack, 0, 0.8, -0.72, 180, 12, 0.85),
      seat(Pack, 0.42, 0.82, -0.52, 132, 12, 0.78),
      seat(Hips, 0, 0.44, -0.6, 180, 10, 0.85),
      seat(Hips, 0.56, 0.82, -0.06, 72, 17, 1.17),
      seat(Chest, 0, 0.8, 0.32, 0, 10, 0.75),
      seat(Chest, 0.5, 0.96, -0.08, 14, 0, 1, -60),
      seat(Head, 0.4, 1.5, 0.18, 72, 28, 0.95),
      seat(Pack, 0, 0.86, -0.68, 180, 10, 0.9, -46),
      seat(Hips, -0.36, 0.64, 0.05, -142, -11, 1),
      seat(MittR, -0.7, 0.47, 0, 0, 0, 1.05, -42),
      seat(Waist, 0, 0.72, 0, 0, 0, 1, 0, Vec3(x: 0.36, y: 0.34, z: 0.33)),
      seat(FootL, 0.18, 0, 0.03, 0, 0, 0.98)]]
  HindFoot = seat(FootL2, 0.5, 0, -0.3, 0, 0, 0.95) # Moss has four

func looseness(kind: ItemKind): float32 =
  ## How often it swings in a second, or 0.
  case kind
  of Superball: 1.5'f32
  of Sender: 1.3
  of BigLunch: 1.6
  else: 0

# -----------------------------------------------------------------------------
# Finding room for everything

type Choices = List[7, (Spot, float32)]

func listed(spots: openArray[(Spot, float32)]): Choices =
  result = Choices()
  for i in 0..<len(spots): add result, spots[i]

func choices(want: Want): Choices =
  ## The places an item takes, its own first, and how much it minds each.
  case want
  of OnBack: listed([(Spot.Back, 0'f32), (BackL, 1'f32), (BackR, 1.1'f32),
    (Rump, 3'f32), (HipR, 5'f32), (HipL, 5.1'f32), (Chest, 7'f32)])
  of OnRump: listed([(Rump, 0'f32), (Back, 2'f32), (BackR, 3'f32),
    (BackL, 3.1'f32), (HipR, 6'f32), (HipL, 6.1'f32)])
  of OnHip: listed([(HipL, 0'f32), (HipR, 0.1'f32), (Chest, 2'f32),
    (Rump, 3'f32), (BackR, 4'f32), (BackL, 4.1'f32)])
  of OnShoulder: listed([(ShoulderR, 0'f32), (ShoulderL, 1'f32), (HipL, 4'f32),
    (HipR, 4.1'f32)])
  of OnFeet: listed([(Feet, 0'f32), (HipR, 2'f32), (HipL, 2.1'f32),
    (BackR, 3'f32), (BackL, 3.1'f32), (Rump, 5'f32)])
  of AtEar: listed([(Ear, 0'f32)])
  of InHand: listed([(Hand, 0'f32)])
  of UnderSoles: listed([(Soles, 0'f32)])
  of AllRound: listed([(Round, 0'f32)])
  of Slinging: listed([(Slung, 0'f32)])
  of LikeSword: listed([(Sword, 0'f32)])

func hookOf(spot: Spot): float32 =
  ## How far above its middle a thing hangs there.
  case spot
  of HipL, HipR: 0.27'f32
  of Chest: 0.17
  of ShoulderL, ShoulderR: -0.28
  else: 0

func hookOf(want: Want): float32 =
  case want
  of OnHip: 0.27'f32
  of OnShoulder: -0.28
  else: 0

func otherSide(s: Seat): Seat =
  result = s
  if s.bone in {FootL, FootL2}: result.bone = s.bone + 4
  result.at.x = -s.at.x
  result.yaw = -s.yaw
  result.roll = -s.roll

func seatAt(hero: HeroKind; spot: Spot): Seat =
  result = Seats[hero][Rows[spot]]
  if spot in Flipped: result = otherSide(result)

proc grown(p: Place; size: float32): Place {.inline.} =
  Place(axes: p.axes.scaled(vec3(size, size, size)), at: p.at)

proc place(s: Seat): Place =
  Place(axes: turned(s.yaw * Degree, -s.up * Degree, s.roll * Degree), at: s.at).grown(s.size)

proc boxAt(hero: HeroKind; spot: Spot): Box =
  let room = Rooms[spot]
  let s = seatAt(hero, spot)
  let p = s.place
  let ahead = if spot in {ShoulderL, ShoulderR}: 0'f32 else: room.out1 / 2
  result = Box(middle: p * vec3(0, (room.up - room.down) / 2, ahead),
    half: vec3(room.wide, (room.up + room.down) / 2, room.out1 / 2) * s.size,
    axes: [unit(p.axes.x), unit(p.axes.y), unit(p.axes.z)])

proc overlap(a, b: Box): bool =
  ## Whether the two get in each other's way by more than a little.
  let off = b.middle - a.middle
  proc reach(b: Box; axis: Vec3): float32 {.nimcall.} =
    abs(dot(b.axes[0], axis)) * b.half.x + abs(dot(b.axes[1], axis)) * b.half.y +
      abs(dot(b.axes[2], axis)) * b.half.z
  for i in 0..<15:
    let axis = if i < 3: a.axes[i] elif i < 6: b.axes[i - 3]
      else: cross(a.axes[(i - 6) div 3], b.axes[(i - 6) mod 3])
    let size = length(axis)
    if size >= 0.001 and abs(dot(off, axis)) > a.reach(axis) + b.reach(axis) - 0.1 * size:
      return false
  result = true

proc fitTogether(hero: HeroKind; a, b: Spot): bool =
  if a == b: false
  elif a in Apart or b in Apart: true
  else: not overlap(boxAt(hero, a), boxAt(hero, b))

proc tries(s: var Search; at: int; cost: float32) =
  if cost < s.cost:
    if at == s.wants.len:
      s.best = s.taken
      s.cost = cost
    else:
      let choices = choices(s.wants.items[at])
      for n in 0..<choices.len:
        let (spot, much) = choices.items[n]
        var fits = true
        for i in 0..<s.taken.len:
          if fits: fits = fitTogether(s.hero, spot, s.taken.items[i])
        if fits:
          # Digby's drill is on that shoulder
          let more = if s.hero == Digby and spot == ShoulderR: 2'f32 else: 0
          let before = s.taken.len
          add s.taken, spot
          tries s, at + 1, cost + much + more
          s.taken.len = before

proc spotsFor(hero: HeroKind; items: openArray[ItemKind]): List[MostWorn, Spot] =
  ## The places that suit the items best together. Empty when there is no room
  ## for all.
  var s = Search(hero: hero, cost: NoRoom)
  for item in items: add s.wants, Wants[item]
  tries s, 0, 0
  result = s.best

proc seatsAt(hero: HeroKind; want: Want; spot: Spot; rest: Skeleton): List[MostSeats, WornSeat] =
  result = List[MostSeats, WornSeat]()
  const Plain = Vec4(x: 1, y: 1, z: 1, w: 0)
  proc sits(spot: Spot; bone: Bone; at: Place; mirrored: bool; fit: Vec4;
      rest: Skeleton): WornSeat {.nimcall.} =
    WornSeat(spot: spot, bone: bone, mirrored: mirrored, fit: fit,
      rel: Place(axes: at.axes, at: at.at - rest.rest[bone]))
  if spot in {Feet, Soles}:
    for i in 0..<(if hero == Moss: 2 else: 1):
      let foot = if i == 0: seatAt(hero, Feet) else: HindFoot
      let other = otherSide(foot)
      add result, sits(spot, foot.bone, foot.place, false, Plain, rest)
      add result, sits(spot, other.bone, other.place, true, Plain, rest)
  else:
    let s = seatAt(hero, spot)
    let p = s.place
    if want == OnFeet:
      # shoes that find no foot hang from their laces
      const Hung = [Vec3(x: -0.02, y: -0.23, z: 0.1), Vec3(x: 0.03, y: -0.29, z: 0.29)]
      const Yaws = [-84'f32, -100]
      const Rolls = [10'f32, -7]
      for i in 0..1:
        let at = p * Place(axes: aboutAxis(Upright.z, Rolls[i] * Degree) *
          aboutAxis(Upright.y, Yaws[i] * Degree), at: Hung[i] - vec3(0, hookOf(spot), 0))
        add result, sits(spot, s.bone, at.grown(0.85), i > 0, Plain, rest)
    else:
      let own = Rooms[choices(want).items[0][0]]
      let room = Rooms[spot]
      var size: float32 = 1
      if room.wide > 0 and own.wide > 0:
        size = min(1'f32, min(room.wide / own.wide,
          min((room.up + room.down) / (own.up + own.down), room.out1 / own.out1)))
      let at = (p * place(vec3(0, hookOf(want) * size - hookOf(spot), 0))).grown(size)
      var fit = Plain
      if s.girth.x > 0:
        fit = vec4(s.girth.x, s.girth.y, s.girth.z,
          clamp(sqrt((s.girth.x + s.girth.z) / 0.72), 0.7, 1.7))
      add result, sits(spot, s.bone, at, want == InHand and s.at.x < 0, fit, rest)

proc initWornSet*(hero: HeroKind): WornSet =
  WornSet(hero: hero, first: true)

proc dress*(w: var WornSet; body: Performer; items: openArray[ItemKind]; parts: ItemParts) =
  ## Puts on exactly these. A new item grows; what the hero wears as it
  ## appears is there at once.
  var same = len(items) == w.was.len
  for i in 0..<len(items):
    if same: same = items[i] == w.was.items[i]
  if not same:
    w.was.len = 0
    for item in items: add w.was, item
    let spots = spotsFor(w.hero, items)
    var now = List[MostWorn, WornThing]()
    for i in 0..<spots.len:
      var thing = WornThing(kind: items[i], size: startAt(one(w.first)), charge: 1, ready: 1,
        wasReady: 1, behind: -body.actor.face)
      for part in 0..<MostParts: thing.world[part] = place(Zero)
      for old in 0..<w.things.len:
        if w.things.items[old].kind == items[i]: thing = w.things.items[old]
      thing.seats = seatsAt(w.hero, Wants[items[i]], spots.items[i], body.rig.skeleton)
      thing.parts.len = 0
      for part in parts[items[i]]: add thing.parts, part
      if thing.parts.len == 0: add thing.parts, ItemPart(parent: -1)
      add now, thing
    w.things = now
    if now.len > 0: w.first = false

# -----------------------------------------------------------------------------
# How each item moves

proc ease(e: var WornThing; what: Glide; goal: float32; time: float32 = 0.2): float32 =
  e.glides[what].eased(goal, e.dt, time)

proc ease(e: var WornThing; what: Glide; on: bool; time: float32 = 0.2): float32 =
  e.glides[what].eased(on, e.dt, time)

proc turn(e: var WornThing; part: int; x: float32; y: float32 = 0; z: float32 = 0) =
  e.poses[part].turn += vec3(x, y, z)

proc move(e: var WornThing; part: int; x, y: float32; z: float32 = 0) =
  e.poses[part].move += vec3(x, y, z)

proc grow(e: var WornThing; part: int; x, y, z: float32) =
  e.poses[part].grow = times(e.poses[part].grow, vec3(x, y, z))

proc grow(e: var WornThing; part: int; size: float32) = e.grow(part, size, size, size)

proc show(e: var WornThing; x: float32; y: float32 = 0; z: float32 = 0; w: float32 = 0) =
  e.shown = vec4(x, y, z, w)

func sways(e: WornThing; pace: float32; offset: float32 = 0): float32 = wave(e.t, pace, offset)
  ## A sine at `pace` radians a second.

func partsOf*(e: WornThing): int = e.parts.len

func placeOf*(e: WornThing; part: int): Place = e.world[part]
  ## Where a part was drawn last, at its first seat.

func springy(x: float32): float32 =
  ## Goes a little too far and comes back.
  let t = clamp(x, 0, 1) - 1
  result = 1 + 2.7 * t * t * t + 1.7 * t * t

proc anglesOf(q: Quat): Vec3 =
  ## The turns about x, y and z that `turnXYZ` takes, in degrees.
  let m = axesOf(q)
  let y = arcsin(clamp(m.z.x, -1, 1))
  result = (if abs(m.z.x) < 0.999999: vec3(arctan2(-m.z.y, m.z.z), y, arctan2(-m.y.x, m.x.x))
    else: vec3(arctan2(m.y.z, m.y.y), y, 0)) * (1 / Degree)

proc pointUp(e: var WornThing; part: int; way: Vec3; share: float32 = 1) =
  ## Turns the part's y axis from the thing's towards a way in the world.
  let v = unit(way).seenFrom(e.world[0].axes) * (1 / length(e.world[0].axes.y))
  let k = share / Degree
  turn e, part, arctan2(v.z, v.y) * k, 0, -arcsin(clamp(v.x, -1, 1)) * k

proc begin(e: var WornThing; told: WornTold; actor: Actor) =
  e.dt = actor.dt
  e.t += e.dt
  if told.every == 0:
    e.left = 0
    e.charge = 1
  else:
    e.left = max(0'f32, if told.left >= 0: told.left else: told.every - told.used)
    e.charge = 1 - min(1'f32, e.left / told.every)
  let goal = one(if e.kind != Umbrella: e.left <= 0
    elif told.onGround: told.umbrella
    else: e.ready > 0.5)
  let speed = length(flat(actor.v))
  if not e.born:
    e.born = true
    e.full = startAt(goal)
    e.pace = startAt(speed)
  follow e.full, goal, 22, e.dt
  e.ready = e.full.x
  follow e.pace, speed, 14, e.dt
  e.speed = e.pace.x
  follow e.size, 1, 16, e.dt
  for i in 0..<len(e.poses): e.poses[i] = PartPose(turn: Zero, move: Zero, grow: vec3(1, 1, 1))
  show e, 0

proc moonboots(e: var WornThing; told: WornTold) =
  let since = told.used
  let bounce = if since < 0.6: sin(since * (5 * Tau / 2)) * (1 - since / 0.6) else: 0'f32
  show e, e.ease(Ready, told.canJump)
  grow e, 1, 1, 1 + 0.5 * bounce, 1
  move e, 1, 0, -0.05 * max(0'f32, bounce)

proc skates(e: var WornThing; told: WornTold; p: Performer;
    flames: var List[MostSeats, JetFlame]; sparks: var List[2, Vec3]) =
  const
    Most: float32 = 5
    Pause: float32 = 0.2
    Wide: float32 = 0.3
  let n = p.actor
  if n.where != Ground: e.run = 0
  elif length(flat(n.v)) > told.pace * 0.5:
    e.run = min(Most, e.run + e.dt)
    e.still = 0
  else:
    e.still += e.dt
    if e.still > Pause: e.run = 0
  e.roll = wrap(e.roll + e.speed * e.dt / 0.145, Tau)
  let burn = e.ease(Flame, (if told.rocket: 1'f32 elif e.run > 0.3: 0.1 + 0.32 * e.run / Most
    else: 0), (if told.rocket: 0.16'f32 else: 0.3))
  let wide = 0.45 + 0.75 * min(1'f32, burn * 1.6) + 0.25 * max(0'f32, burn - 0.42)
  let long = (if burn < 0.42: burn * 1.5 else: 0.63 + 2.4 * (burn - 0.42)) *
    (1 + 0.1 * e.sways(47) + 0.06 * e.sways(71))
  let straight = e.ease(Straight, told.rocket)
  let free = told.rocket or straight > 0.03
  if burn > 0.03 and not free: grow e, 1, wide, wide, long
  else: grow e, 1, 0
  show e, burn, one(told.rocket), e.roll
  if e.run > 0.1 and e.run < 1.5:
    e.next -= e.dt
    if e.next < 0:
      e.next = 0.11
      add sparks, e.world[0] * vec3(0.3, 0.03, -0.14)
  let face = flat(n.face)
  e.behind -= (face + e.behind) * (1 - exp(-e.dt * 16))
  e.dark = clamp(e.dark + e.dt * (if told.unseen: 6'f32 else: -5), 0, 1)
  let aside = vec3(-e.behind.z, 0, e.behind.x) * Wide
  if told.rocket and e.dark > 0.4:
    # in the dark only the flames are seen
    for side in [-1'f32, 1]:
      add flames, JetFlame(at: n.at + vec3(0, 0.4, 0) +
        (vec3(face.z, 0, -face.x) * (side * 0.6) - face * 0.3) * n.size,
        way: unit(e.behind + aside * side), wide: 0.94 * wide * n.size, long: 0.59 * long * n.size)
  elif free and burn > 0.03:
    for k in 0..<e.seats.len:
      let bone = e.seats.items[k].bone
      let side = if e.seats.items[k].mirrored: -1'f32 else: 1
      let ahead = p.rig.place(bone).axes * e.seats.items[k].rel.axes.z
      let size = length(ahead) * p.rig.joints[bone].size.x
      var at = p.rig.at(bone, e.seats.items[k].rel * vec3(side * 0.43, 0.43, -0.42))
      at.y += (n.at.y + 0.2 * n.size - at.y) * 0.7 * straight
      let way = unit(ahead) * (straight - 1) +
        (e.behind + aside * side + vec3(0, 0.05, 0)) * straight
      add flames, JetFlame(at: at, way: unit(way), wide: 0.94 * wide * size,
        long: 0.59 * long * size)

proc glove(e: var WornThing; hero: HeroKind; p: Performer) =
  ## Its palm stays towards where the hero faces.
  let side = if e.seats.items[0].mirrored: -1'f32 else: 1
  let rel = e.seats.items[0].rel.axes
  let hand = p.rig.place(e.seats.items[0].bone).axes * rel
  let ahead = unit(vec3(p.actor.face.x, 0.2, p.actor.face.z))
  let across = unit(cross(Upright.y, ahead))
  let goal = quatOf(Axes(x: across, y: cross(ahead, across), z: ahead))
  let now = quatOf(Axes(x: unit(hand.x), y: unit(hand.y), z: unit(hand.z)))
  let turn = anglesOf(slerp(QuatIdentity, inverse(now) * goal, 0.88))
  turn e, 0, turn.x, side * turn.y, side * turn.z
  grow e, 0, min(1'f32, sqrt(1.15 / length(rel.x))) * (if hero == Moss: 0.8'f32 else: 1)

proc soup(e: var WornThing) =
  let full = e.ease(Full, (if e.left > 0: 0.85 * e.charge else: 1.1'f32), 0.3)
  let t = e.ready
  show e, full, float32(e.t)
  turn e, 1, 5 * e.sways(0.9) * t, 0, 5 * e.sways(0.9, Tau / 4) * t + 34 * (1 - t)
  let steam = if t < 0.05: 0'f32 else: t * (0.9 + 0.1 * e.sways(1.3))
  grow e, 2, steam, t * (0.88 + 0.14 * e.sways(0.9)), steam
  turn e, 2, 0, float32(e.t * 40), 5 * e.sways(1.3)

proc cardboard(e: var WornThing; id: int) =
  let up = e.ready
  let down = 80 * (1 - up)
  let blinks = wrap(float32(e.t) + float32(id) * 1.3, 3.7) < 0.13
  show e, e.ease(Eyes, not blinks and up > 0.5, 0.06)
  turn e, 1, 0, 0, down - 28 * up - 3 * e.sways(1.3)
  turn e, 2, 0, 0, 28 * up - down + 3 * e.sways(1.3, 1)
  turn e, 3, 62 * up - down + 3 * e.sways(1.3, 2)
  turn e, 4, down - 30 * up
  let kick = 26 * e.sways(7) * min(1'f32, e.speed / 4)
  turn e, 5, kick
  turn e, 6, -kick
  for leg in 5..6: grow e, leg, (if up < 0.05: 0'f32 else: up)
  grow e, AllParts, 1, 1, 0.22 + 0.78 * up

proc backfire(e: var WornThing; told: WornTold) =
  let since = told.used
  let kick = if since < 1: 20 * exp(-8 * since) * sin(50 * since) else: 0'f32
  let shake = 0.096 * e.speed * e.sways(31)
  turn e, 1, shake - kick, 0.6 * kick
  turn e, 2, -shake - kick, -0.6 * kick
  if since < 0.4:
    let size = 1 + 0.22 * exp(-10 * since)
    grow e, 1, size
    grow e, 2, size
  show e, (if since < 3: min(1'f32, since * 20) * exp(-1.6 * since) else: 0)

proc superball(e: var WornThing; told: WornTold) =
  let since = told.used
  if since < 0.7:
    let squash = 0.34 * exp(-6 * since) * sin(26 * since)
    grow e, 1, 1 + squash, 1 - squash, 1 + squash

proc hotTrail(e: var WornThing; told: WornTold) =
  ## The torch's flame burns upwards in the picture.
  let flare = exp(-2.2 * told.used)
  let size = 1 + 0.07 * e.sways(11)
  pointUp e, 1, told.cameraUp * 0.5 + vec3(0, 0.75, 0)
  grow e, 1, size + 0.5 * flare, size + 0.8 * flare, size + 0.5 * flare
  show e, flare, min(1'f32, e.speed / 9)

proc piano(e: var WornThing) =
  let back = e.ease(Back, e.left <= 0.4, 0.45)
  let gone = 1 - back
  if back < 0.02: grow e, 1, 0
  else:
    move e, 1, 0, 1.6 * gone * gone, 0.25 * gone
    grow e, 1, 0.5 + 0.5 * back
    turn e, 1, 0, 0, 14 * gone
  if back > 0.98: grow e, 2, 0
  else:
    turn e, 2, -7 * e.sways(2.3) - 2 * e.speed, 0, 5 * e.sways(1.7)
    grow e, 2, 1 - back * back

proc doubleTap(e: var WornThing; told: WornTold) =
  ## A boxing glove on a spring.
  let since = told.used
  let side = if e.seats.items[0].spot in {HipL, ShoulderL}: 1'f32 else: -1
  let up = e.ease(Up, since > told.tapped or since < 0.26, 0.16)
  let hits = if since < 0.26: smooth(since / 0.05) * (1 - smooth((since - 0.09) / 0.17)) else: 0'f32
  let waits = up * (1 - hits)
  var long: float32 = 3
  turn e, 1, -16 * waits
  grow e, 1, 1 + 0.18 * up
  if hits > 0 and told.hasAim:
    let way = told.aim - e.world[0].at
    pointUp e, 1, way, hits
    let far = (length(way) - 0.4) / (1.18 * length(e.world[0].axes.y))
    long = clamp((far - 0.345) / 0.3 - 1, 0.2, 5)
  let down = 1 - up
  show e, side * (2.1 * down + 0.12 * down * e.sways(3.1, e.speed) +
    waits * (0.5 + 0.05 * e.sways(47))), 1 + 0.12 * down * e.sways(4.3) - 0.42 * waits + long * hits

proc eviction(e: var WornThing; told: WornTold) =
  ## The sheet turns towards the camera.
  let back = e.ease(Back, told.used >= 1.1, 0.35)
  if back < 0.02:
    grow e, 1, 0
    grow e, 2, 0
  else:
    grow e, 1, back
    turn e, 1, 40 * (1 - back) + min(6'f32, 0.7 * e.speed) * (0.6 + 0.4 * e.sways(9)), 0,
      3 * e.sways(1.3)
    let own = e.world[0].axes
    let front = unit(vec3(0, 0.88, -0.47))
    let sheet = Axes(x: -Upright.x, y: unit(vec3(0, 0.47, 0.88)), z: front)
    let to = unit(front + unit(told.cameraBack.seenFrom(own)) * 3)
    let up = unit(across(unit(told.cameraUp.seenFrom(own)) * 1.5 + Upright.y, to))
    let turn = anglesOf(quatOf(Axes(x: cross(up, to), y: up, z: to) * sheet.transposed))
    let side = if e.seats.items[0].mirrored: -1'f32 else: 1
    turn e, 2, turn.x, side * turn.y, side * turn.z

proc straw(e: var WornThing; told: WornTold) =
  let since = told.used - 0.2
  if since > 0 and since < 0.5:
    let stretch = 0.09 * exp(-7 * since) * sin(30 * since)
    grow e, 0, 1 - stretch, 1 + 1.5 * stretch, 1 - stretch

proc umbrella(e: var WornThing; hero: HeroKind; told: WornTold; gleams: var List[2, Vec3]) =
  ## Closed, on a strap; the open one is an effect.
  let since = told.used
  let there = if since < 1: 0'f32 else: smooth(e.ready)
  let strap = if since < 0.6 and told.itself: smooth((since - 0.46) / 0.14) else: 1 - there
  let shakes = 0.5 + min(1'f32, e.speed / 8)
  let (shift, tilt) = case hero
    of Halley: (0.42'f32, 24'f32)
    of Thump: (0.3'f32, -8'f32)
    of Laika: (0.12'f32, 6'f32)
    of Nox: (0.3'f32, 18'f32)
    of Newt: (0.14'f32, 0'f32)
    else: (0'f32, 0'f32)
  turn e, AllParts, 0, 0, -tilt
  move e, 0, 0, shift
  let wide = 0.6 + 0.4 * there
  grow e, 1, wide, there, wide
  turn e, 1, 0, 220 * (1 - there)
  grow e, 2, strap
  turn e, 2, 5 * shakes * e.sways(5.1), 7 * shakes * e.sways(3.3, 1), 4 * shakes * e.sways(7.7)
  grow e, 3, max(there, strap)
  turn e, 3, 0, 0, 180 * (1 - there)
  if e.wasReady < 0.9 and e.ready >= 0.9 and told.onGround and told.itself:
    add gleams, e.world[3] * vec3(0.15, 0.9, 0.17)
  e.wasReady = e.ready

proc parachute(e: var WornThing; hero: HeroKind; told: WornTold) =
  ## The pack; the open canopy is an effect.
  const Open = [-152'f32, 172, 140, -140]
  const Late = [1.2'f32, 0.7, 0, 0.35]
  let since = told.used
  let packs = if since < 1: 0'f32 else: e.ease(Whole, e.left <= 0, 0.7)
  for flap in 0..<4:
    let n = float32(flap)
    let open = if since < 1: 1 - exp(-since * 13) * cos(since * 21)
      else: 1 - smooth(packs * 2.2 - Late[flap])
    let turn = Open[flap] * open * (1 + 0.03 * e.sways(2.1 + n * 0.4, n * 2) * clamp(open, 0, 1))
    if flap < 2: turn e, 1 + flap, turn
    else: turn e, 1 + flap, 0, turn
  let pack = e.world[0]
  let closed = smooth(packs * 3 - 2)
  let tilt: float32 = if hero == Halley: 54 elif hero == Newt: 60 else: 0
  grow e, 5, closed
  turn e, 5, arctan2(pack.axes.z.y, pack.axes.y.y) / Degree + 6 * e.sways(2.3) + 2.2 * e.speed,
    14 * e.sways(1.1), tilt + 7 * e.sways(1.7, 1)
  grow e, 7, closed
  turn e, 7, 0, 0, 9 * e.sways(3.1)
  let cloth = (1 - smooth(packs * 2.4)) * smooth((since - told.chute - 0.35) / 0.3)
  grow e, 6, cloth
  if cloth > 0:
    # the cloth trails on the ground
    let size = max(1e-6'f32, length(pack.axes.x))
    let away = unit(flat(pack.axes.z))
    let aside = vec3(away.z, 0, -away.x)
    let drag = if e.drags: e.canopy - pack.at else: away
    let turn = clamp(arctan2(dot(drag, aside), dot(drag, away)), -1.2, 1.2)
    e.canopy = flat(pack.at) + (away * cos(turn) + aside * sin(turn)) * (1.4 * size)
    e.drags = true
    show e, pack.axes.x.y / size, pack.axes.z.y / size, pack.at.y / size, turn

proc sender(e: var WornThing; told: WornTold) =
  let since = told.used
  let there = if since < 1: 0'f32 else: smooth(e.ready)
  let swung = if since < 1: springy(since / 0.16) else: 1 - there
  turn e, 0, 4 * swung - 38
  turn e, 1, -168 * swung + 5 * swung * e.sways(2.2, min(6'f32, e.speed) * 2)
  grow e, 0, 1, 1, 0.3 + 0.7 * max(there, 1 - since / 0.9)

proc cactus(e: var WornThing; hero: HeroKind; told: WornTold) =
  const Order: array[HeroKind, float32] = [0, 1, 2, 3, 4, 5, 6, 7, 8]
  let since = told.used
  var (yaw, shoots, shake) = (0'f32, 0'f32, 0'f32)
  if since < 0.75 and told.hasAim:
    let late = 1 - clamp(since / 0.05, 0, 1)
    shoots = (1 - late * late * late) * (1 - smooth((since - 0.28) / 0.45)) *
      (1 + 0.25 * sin(since * 60) * exp(-since * 9))
    shake = 9 * shoots * sin(since * 40)
    let aim = flat(told.aim)
    if shoots > 0: yaw = arctan2(dot(aim, e.world[0].axes.x), dot(aim, e.world[0].axes.z))
  show e, yaw, 1.25 * shoots, Order[hero]
  turn e, 1, 2.5 * e.sways(1.9), 0, 3 * e.sways(1.3, 2) + shake
  turn e, 2, 2.5 * e.sways(1.7, 1), 0, 3 * e.sways(1.5) - shake

proc leadBoots(e: var WornThing; hero: HeroKind; told: WornTold; p: Performer) =
  let size = case hero
    of Digby: vec3(1.3, 1.35, 1.5)
    of Moss: vec3(1.35, 1.2, 1.4)
    of Khep: vec3(1.3, 1.25, 1.35)
    of Laika: vec3(1.35, 1.25, 1.35)
    of Mira: vec3(1.4, 1.3, 1.4)
    else: vec3(1.25, 1.2, 1.25)
  grow e, AllParts, size.x, size.y, size.z
  move e, AllParts, 0.07, 0
  let since = told.used
  let clonk = if since < 0.6: (1 - exp(-since * 60)) * exp(-since * 7) else: 0'f32
  let open = if since < 1: max(0'f32, springy((since - 0.16) / 0.2)) else: 1 - smooth(e.ready)
  var steps: float32 = 0
  for i in 0..<p.puppet.feet.n:
    let down = p.puppet.feet.each[i].since
    steps += exp(-down * 13) * (1 - exp(-down * 50))
  steps *= min(1'f32, e.speed / 3)
  let wide = 1 + 0.32 * clonk + 0.24 * steps
  let turn = open * (88 + 8 * min(1'f32, e.speed / 6) * e.sways(11))
  turn e, 1, -turn
  show e, turn * Degree
  grow e, 2, (if open > 0: min(1'f32, 0.4 + open) else: 0)
  grow e, 0, wide, 1 - 0.18 * clonk - 0.3 * steps, wide

proc bigLunch(e: var WornThing) =
  ## The burger's layers slide about.
  let tilt = 1.6 * e.sways(2.1)
  var up: float32 = 0.09
  for layer in 0..<5:
    let n = float32(layer)
    move e, 2 + layer, 0.018 * sin(n * 2.6) + up * 0.02 * tilt, up, 0.014 * cos(n * 4.1)
    turn e, 2 + layer, 0, 0, -tilt * n * 0.5
    up += 0.105
  move e, 1, up * 0.02 * tilt, up
  turn e, 1, 0, 0, -tilt * 1.4

proc live*(w: var WornSet; i: int; body: Performer; id: int; told: WornTold) =
  ## Moves the parts of thing `i`. `id` is the hero who has it.
  template e: untyped = w.things.items[i]
  let hero = w.hero
  begin e, told, body.actor
  case e.kind
  of Moonboots: moonboots e, told
  of Skates: skates e, told, body, w.flames, w.sparks
  of Glove: glove e, hero, body
  of Soup: soup e
  of Cardboard: cardboard e, id
  of Backfire: backfire e, told
  of Superball: superball e, told
  of HotTrail: hotTrail e, told
  of Piano: piano e
  of DoubleTap: doubleTap e, told
  of Eviction: eviction e, told
  of Straw: straw e, told
  of Umbrella: umbrella e, hero, told, w.gleams
  of Parachute: parachute e, hero, told
  of Sender: sender e, told
  of Cactus: cactus e, hero, told
  of LeadBoots: leadBoots e, hero, told, body
  of BigLunch: bigLunch e

# -----------------------------------------------------------------------------
# Where it hangs

proc step(d: var Dangle; to: Vec3; often, dt: float32): Vec3 =
  let way = to - d.at
  if not d.born or abs(way.x) + abs(way.z) > 3:
    d = Dangle(off: Zero, v: Zero, at: to, went: Zero, born: true)
  elif dt > 0:
    let pace = often * Tau
    let decay = Damping * pace
    let wave = pace * sqrt(1 - Damping * Damping)
    let fade = exp(-decay * dt)
    let c = fade * cos(wave * dt)
    let s = fade * sin(wave * dt) / wave
    let goes = way * (1 / dt)
    let goal = goes * -0.016
    let v = d.v - (goes - d.went)
    let off = d.off - goal
    d.at = to
    d.went = goes
    d.off = goal + off * c + (v + off * decay) * s
    d.v = v * c - (v * decay + off * (pace * pace)) * s
  result = d.off

proc poseOf(p: PartPose; joint: Vec3; side: float32): (Place, bool) =
  ## A part's pose about its joint, and whether it is to be seen.
  let seen = p.grow.x * p.grow.y * p.grow.z != 0
  let size = if seen: p.grow else: vec3(0.001, 0.001, 0.001)
  let turn = turnXYZ(p.turn.x * Degree, side * p.turn.y * Degree, side * p.turn.z * Degree)
  let axes = turn.axes.scaled(size)
  let flip = vec3(side, 1, 1)
  result = (Place(axes: axes, at: times(joint + p.move, flip) - axes * times(joint, flip)), seen)

proc dangled(d: var Dangle; at: Place; often, dt: float32): Place =
  ## Turned as far as it lags behind.
  let size = length(at.axes.y)
  let long = size * LooseLength
  let down = at.axes.y * (-1 / size)
  var hangs = unit(down - Upright.y)
  let off = d.step(at.at + hangs * long, often, dt)
  let far = length(off) / (0.8 * long)
  hangs = hangs * long + off * (1 / sqrt(1 + far * far))
  # not into the body
  let out1 = unit(at.axes.z)
  let into = dot(hangs, out1)
  if into < 0: hangs -= out1 * into
  result = Place(axes: axesOf(rotationBetween(down, unit(hangs))) * at.axes, at: at.at)

proc hang*(w: var WornSet; i, seat: int; body: Performer; bones: var openArray[Mat4]): int =
  ## Writes one matrix for each part of the thing's shape, from the shape to
  ## the world, and returns how many. Those of a `mirrored` seat mirror it.
  template e: untyped = w.things.items[i]
  template s: untyped = w.things.items[i].seats.items[seat]
  let joint = body.rig.joints[s.bone]
  let size = (joint.size.x + joint.size.y + joint.size.z) / 3 * max(0.001'f32, e.size.x)
  var at = joint.place * Place(axes: s.rel.grown(size).axes, at: times(s.rel.at, joint.size))
  let often = looseness(e.kind)
  if often > 0: at = s.swing.dangled(at, often, e.dt)
  let mirrored = s.mirrored
  let side = if mirrored: -1'f32 else: 1
  let (whole, seen) = poseOf(e.poses[AllParts], Zero, side)
  at = at * whole
  result = e.parts.len
  var world = default(array[MostParts, Place])
  for n in 0..<result:
    let part = e.parts.items[n]
    let (pose, isSeen) = poseOf(e.poses[n], part.at, side)
    world[n] = (if part.parent < 0: at else: world[part.parent]) * pose
    var final = world[n]
    if mirrored: final.axes.x = -final.axes.x
    if not (seen and isSeen): final.at.y = Hidden
    bones[n] = final.matrix
  if seat == 0: e.world = world

proc numbersOf*(w: WornSet; i, seat: int; body: Performer): array[3, Vec4] =
  ## What the thing's look reads; see `wornNumbers`.
  [w.things.items[i].shown, w.things.items[i].seats.items[seat].fit,
    vec4(min(0.02'f32, (body.rig.at(Hips).y - 0.15) * 4), 0, 0, 0)]
