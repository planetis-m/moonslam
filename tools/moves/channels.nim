## The numbers a pose is made of. Each has a spring of its own; a move sets
## goals for the first `Posed` of them, the engine for the rest.

import ../../rig/maths

type
  Tuning* = object
    ## How a channel moves when nothing says otherwise.
    hz*, damp*: float32
    lag*: float32  ## how far it trails the hips; 0 leads

const
  ArmParts* = 9
  HipSide* = 0
  HipUp* = 1
  HipAhead* = 2
  HipTurn* = 3
  HipLean* = 4
  HipTilt* = 5
  ChestTurn* = 6
  ChestLean* = 7
  ChestTilt* = 8
  HeadTurn* = 9
  HeadNod* = 10
  HeadTilt* = 11
  ArmL* = 12
  ArmR* = 21
  Squash* = 30
  Spin* = 31
  Flip* = 32
  Drop* = 33
  Tremble* = 34
  Look* = 35
  FaceAt* = 36
  LegAt* = 41      ## out, up, ahead and toe of each leg
  Arm2* = 57
  Posed* = 75
  SwayX* = 75
  SwayY* = 76
  SwayZ* = 77
  HipYaw* = 78
  ChestYaw* = 79
  HeadYaw* = 80
  PaceX* = 81
  PaceZ* = 82
  TiltX* = 83
  TiltZ* = 84
  GiveX* = 85
  GiveZ* = 86
  HangAt* = 87     ## ahead and out of each arm
  FreeAt* = 95
  Busy* = 99
  InAir* = 100
  Sag* = 101
  OverLeg* = 102
  RestSide* = 103
  FootAt* = 104    ## heel, yaw, how free, and the dangle's x, y, z of each foot
  FlatAt* = 128
  Gait* = 132
  Cadence* = 133
  Puff* = 134
  IdleAt* = 135
  TenseAt* = 136
  PressAt* = 140
  LieAt* = 144
  AwayAt* = 156
  ClearAt* = 168
  MeetAt* = 180
  Chin* = 182
  Cheat* = 183
  Channels* = 184    ## in whole vectors

  # an arm's channels, in order
  SwingA* = 0
  SwingB* = 1
  Bend* = 2
  Twist* = 3
  Wrist* = 4
  Palm* = 5
  Shrug* = 6
  Reach* = 7
  Grip* = 8

  ArmAt* = [ArmL, ArmR, Arm2, Arm2 + ArmParts]

type
  Pose* = array[Posed, float32]
  Lane* = array[Channels, float32]
    ## One number for each channel.

func tuned(hz, damp, lag: float32): Tuning = Tuning(hz: hz, damp: damp, lag: lag)

func armTuning(part, arm: int): Tuning =
  let n = float32(arm) * 0.15
  case part
  of SwingA: tuned(2.9, 0.54, 3 + n)
  of SwingB: tuned(3, 0.52, 3.2 + n)
  of Bend: tuned(3.2, 0.5, 4 + n)
  of Twist: tuned(3, 0.7, 3.4)
  of Wrist: tuned(4, 0.38, 5 + n)
  of Palm: tuned(3.6, 0.6, 4.8)
  of Shrug: tuned(3.4, 0.6, 2.4 + n)
  of Reach: tuned(3.4, 0.6, 2.6 + n)
  else: tuned(5, 0.6, 5.2)

func footTuning(part, foot: int): Tuning =
  let n = float32(foot) * 0.3
  case part
  of 0: tuned(8, 0.86, 0)
  of 1: tuned(7, 0.9, 0)
  of 2: tuned(7, 0.96, 0)
  else: tuned(4.6 + n, 0.5, 0)

func tuningOf(channel: int): Tuning =
  case channel
  of HipSide, HipAhead: tuned(3, 0.62, 0)
  of HipUp: tuned(3.2, 0.6, 0)
  of HipTurn: tuned(3.5, 0.68, 0)
  of HipLean: tuned(3.3, 0.66, 0.3)
  of HipTilt: tuned(3.3, 0.66, 0.5)
  of ChestTurn: tuned(3.3, 0.6, 1.2)
  of ChestLean: tuned(3, 0.62, 1.4)
  of ChestTilt: tuned(3, 0.62, 1.6)
  of HeadTurn: tuned(4.4, 0.66, 1)
  of HeadNod: tuned(3.9, 0.6, 2)
  of HeadTilt: tuned(3.7, 0.58, 2.2)
  of ArmL .. Squash - 1: armTuning((channel - ArmL) mod ArmParts, (channel - ArmL) div ArmParts)
  of Squash: tuned(3.8, 0.36, 0.2)
  of Spin: tuned(3.4, 0.75, 0)
  of Flip: tuned(3, 0.72, 0)
  of Drop: tuned(3.2, 0.7, 0)
  of Tremble, Look: tuned(3, 0.95, 0)
  of FaceAt: tuned(6, 0.9, 0)
  of FaceAt + 1, FaceAt + 2: tuned(6, 0.85, 0)
  of FaceAt + 3: tuned(5, 0.9, 0)
  of FaceAt + 4: tuned(5, 0.95, 0)
  of LegAt .. Arm2 - 1:
    let n = float32((channel - LegAt) div 4) * 0.3
    case (channel - LegAt) mod 4
    of 0: tuned(3.4, 0.6, 1.5 + n)
    of 1: tuned(3.4, 0.58, 1.3 + n)
    of 2: tuned(3.4, 0.58, 1.6 + n)
    else: tuned(4, 0.5, 2.5 + n)
  of Arm2 .. Posed - 1: armTuning((channel - Arm2) mod ArmParts, 2 + (channel - Arm2) div ArmParts)
  of SwayX, SwayZ: tuned(2.9, 0.66, 0)
  of SwayY: tuned(3.9, 0.54, 0)
  of HipYaw: tuned(3.3, 0.8, 0)
  of ChestYaw: tuned(3.9, 0.74, 0)
  of HeadYaw: tuned(5.4, 0.76, 0)
  of PaceX, PaceZ: tuned(4.6, 0.96, 0)
  of TiltX, TiltZ: tuned(2.7, 0.56, 0)
  of GiveX, GiveZ: tuned(2.6, 0.66, 0)
  of HangAt .. FreeAt - 1:
    let odd = float32((channel - HangAt) div 2 and 1)
    if ((channel - HangAt) and 1) == 0: tuned(1.6 + odd * 0.35, 0.4, 0)
    else: tuned(1.8 + odd * 0.3, 0.38, 0)
  of FreeAt .. Busy - 1: tuned(4.2, 0.96, 0)
  of Busy: tuned(4.5, 0.96, 0)
  of InAir: tuned(6, 0.96, 0)
  of Sag: tuned(7, 0.9, 0)
  of OverLeg: tuned(3.2, 0.8, 0)
  of RestSide: tuned(1.15, 0.6, 0)
  of FootAt .. FlatAt - 1: footTuning((channel - FootAt) mod 6, (channel - FootAt) div 6)
  of FlatAt .. Gait - 1: tuned(6.5, 0.9, 0)
  of Gait: tuned(5.5, 0.95, 0)
  of Cadence: tuned(5, 0.96, 0)
  of Puff: tuned(0.5, 0.97, 0)
  of IdleAt: tuned(0.75, 0.97, 0)
  of TenseAt .. PressAt - 1: tuned(2.6, 0.97, 0)
  of PressAt .. LieAt - 1: tuned(21, 0.95, 0)
  of LieAt .. AwayAt - 1: tuned(13, 0.95, 0)
  of AwayAt .. MeetAt - 1: tuned(15, 0.95, 0)
  of MeetAt, MeetAt + 1: tuned(18, 0.95, 0)
  else: tuned(1.6, 0.9, 0)

func tunings(): array[Channels, Tuning] =
  result = default(array[Channels, Tuning])
  for i in 0..<Channels: result[i] = tuningOf(i)

let Tunings* = tunings()

func ownPace*(channel: int): float32 {.inline.} =
  ## In radians a second.
  Tau * Tunings[channel].hz

func pelvisYaw*(x: Lane): float32 {.inline.} =
  ## Which way the pelvis faces.
  x[HipYaw] + x[HipTurn] + x[Spin]
