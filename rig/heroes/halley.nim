## Halley: a board on the back that goes under the feet, and a long scarf.

import std/math
import kit/springs
import ../../core/kinds
import ../[actor, figure, limbs, maths, model, moves, performer, rigging, sockets]
import halley_figure

export HalleyShape, HalleyTemper

const
  ScarfBones = 15
  BoardAhead: float32 = 0.1
  Toes = [1.05'f32, 1.35]        ## how far the front and the back foot turn from its nose
  Stance = [0.23'f32, -0.27]     ## and how far along it they stand
  AnkleHigh: float32 = 0.195     ## above the deck
  Tucks: float32 = 1.2           ## the feet go up while the board comes in below
  ShoeAhead: float32 = 0.09      ## from the ankle to the middle of the shoe
  BoardAside: float32 = 0.60     ## how far out its tail stands
  BoardFront: float32 = 0.075    ## and how far in front of the arm
  BoardLean: float32 = 0.09      ## how far its nose leans away from the head
  ShoulderAside: float32 = 0.37  ## where the shoulder is when it leans so
  ShoulderAhead: float32 = -0.05
  ChestTurn: float32 = 0.07      ## and how far round the chest is
  BoardSwing: float32 = 1.8      ## how wide it goes round the shoulder on its way
  PatEvery: float32 = 7.3        ## seconds between two pats on the board
  Draws: float32 = 0.13          ## seconds in which she draws the front hand back, flying off
  Thrusts: float32 = 0.08        ## and in which it shoots ahead

type
  HalleyParts* = object
    holds, rides: Spring
    limbs: Limbs
    held: float32                ## for so long the board stands beside it
    punches: Spring
    flown: float32               ## for so long she has been flying
    rope*, wide*: array[ScarfBones, Vec3]  ## the scarf's middle line and which way it is wide

proc boardRest(): Place =
  ## From the board's bone at rest to the board's own axes: x to its right
  ## edge, y to the nose, z out of its underside.
  Place(axes: turnXYZ(0.34, 0, 0.86).axes, at: vec3(0.02, 1, -0.445)).inverse *
    place(vec3(0.02, 1, -0.43))

let
  BoardRest = boardRest()
  BoardTail = socket(Board, BoardRest, vec3(0, -1, -0.07), vec3(0, 0, 1), vec3(0, 1, 0))
    ## stands on the ground with it
  BoardEdge = socket(Board, BoardRest, vec3(-0.235, 0.05, -0.05), vec3(-0.75, 0.1, 0.45),
    vec3(-0.45, 0, -0.75))
    ## its far edge, for a hand that comes from behind; the fingers go round it
  BoardDeck = socket(Board, BoardRest, vec3(0, 0, -0.04), vec3(0, 1, 0), vec3(0, 0, -1))
    ## between the feet

proc initHalley*(): HalleyParts =
  result = default(HalleyParts)
  result.limbs = initLimbs()

func halleyRule*(p: Performer): (bool, Move) =
  let e = p.actor
  let board = if e.where == Ground: e.values[0] else: 0'f32
  let strikes = e.act == Attack and e.actT < e.actDur + 0.1
  result = (false, None)
  if board == 1 and strikes: result = (true, RideAttack)
  elif board != 0 and (e.act == None or e.act == Space or e.actT > e.actDur):
    result = (true, if board == 2: Barrel elif p.since(Space) < 0.6: Jump else: Ride)
  elif e.act == Space2 and (e.at.y > 3 or p.doing == Backflip): result = (true, Backflip)
  elif strikes and p.since(R) < 6.4: result = (true, Frenzy)

proc onBack(p: var Performer) =
  ## On the back the board turns with the hips, not the chest.
  let chest = p.rig.place(Chest)
  let hips = p.rig.place(Hips).axes
  let turn = -0.95 * yawOf(chest.axes.z.seenFrom(hips))
  put p.rig, Board, turnAround(chest.at, hips.y, turn) * p.rig.place(Board)

func pats(time: float32): float32 =
  ## Now and then the fingers pat the board twice: 0 to 1.
  let t = time - 2.4
  let since = wrap(t, PatEvery)
  result = if t > 0 and since < 0.52: abs(sin(since / 0.52 * Tau)) else: 0'f32

proc byHand(p: var Performer; d: var HalleyParts; much: float32) =
  ## Halley hugs the board, which stands beside the shoulder: the arm goes
  ## round it from behind.
  let e = p.actor
  let side = vec3(-e.face.z, 0, e.face.x)
  let tail = e.at + (side * (BoardAside + BoardSwing * (1 - much)) + e.face * BoardFront) * e.size
  # its tail stands still, the rest goes with the shoulder
  let shoulder = (p.rig.at(UpperR) - e.at) * (1 / e.size)
  let chest = p.rig.place(Chest).axes.z
  let lean = BoardLean + clamp(dot(shoulder, side) - ShoulderAside, -0.1, 0.1)
  let nods = clamp(dot(shoulder, e.face) - ShoulderAhead, -0.1, 0.1) - 0.04
  let turn = clamp(arctan2(dot(chest, side), dot(chest, e.face)) - ChestTurn, -0.3, 0.3)
  let up = unit(vec3(0, 1, 0) + side * lean + e.face * nods)
  let ahead = unit((e.face + side * (0.42 + 0.6 * turn)).across(up))
  seat p.rig, BoardTail, Place(axes: Axes(x: cross(up, ahead), y: up, z: ahead), at: tail), much
  let holds = smooth((much - 0.4) / 0.6)
  hold p, d.limbs, 1, BoardEdge, holds, elbow = side * 0.3 - Upright.y - e.face * 0.6
  turn p.rig, MittR, 0, 0, -12 * pats(d.held) * holds

func flies(p: Performer): bool =
  ## Whether she has the front arm free to point where she flies. In a menu
  ## she only hovers.
  let e = p.actor
  result = e.posing == InPlay and (case p.doing
    of Ride, Jump: true
    of Space: e.at.y > 0.02
    of None: e.at.y > 0.4 and p.puppet.airborne and not p.puppet.helpless
    else: false)

func thrust(time: float32): float32 =
  ## How far the front arm reaches: it is drawn back, shoots out a little too
  ## far and stays there.
  let since = time - Draws - Thrusts
  result = if since < 0: mix(0.45, 0.985, smooth(1 + since / Thrusts))
    else: 0.95 + 0.035 * exp(-14 * since)

proc punch(p: var Performer; d: var HalleyParts; reach, much: float32) =
  ## The front hand leads the way, the elbow below and the wrist straight.
  let arm = p.puppet.model.body.arms[0]
  let way = unit(flat(p.actor.face) + Upright.y * 0.2)
  let up = unit(Upright.y.across(way))
  let bent = sqrt(1 - reach * reach)
  let fingers = way * reach + up * bent
  let back = up * reach - way * bent
  let palm = way * ((arm.upper + arm.fore) * reach) + fingers * arm.palm - back * (arm.hand * 0.55)
  grip p, d.limbs, 0, p.rig.at(UpperL) + palm * p.actor.size, fingers, back, much, 1, elbow = -up

proc underFeet(p: var Performer; d: var HalleyParts; much: float32) =
  ## The board goes where the move has the feet, and they stand across it.
  let e = p.actor
  let (l, r) = (p.rig.at(FootL), p.rig.at(FootR))
  let off = l - r
  let slope = clamp(off.y, -0.3, 0.3) / max(0.2'f32, length(off.x, off.z))
  let nose = unit(e.face + vec3(0, slope * (if dot(e.face, off) < 0: -1'f32 else: 1), 0))
  let up = unit(Upright.y.across(nose))
  let right = cross(nose, up)
  let deck = (l + r) * 0.5 - up * (AnkleHigh * e.size)
  seat p.rig, BoardDeck, Place(axes: Axes(x: -right, y: up, z: nose),
    at: deck + (nose * BoardAhead - flat(nose) * (3.2 * (1 - much))) * e.size), much
  for i in 0..1:
    let toes = nose * cos(Toes[i]) + right * sin(Toes[i])
    let ankle = nose * Stance[i] + up * (AnkleHigh + Tucks * (1 - much)) -
      right * (ShoeAhead * sin(Toes[i]))
    step p, d.limbs, i, deck + ankle * e.size, toes, up, toes, much

proc halleyParts*(p: var Performer; d: var HalleyParts) =
  let e = p.actor
  onBack p
  let holds = d.holds.eased(p.doing == PoseStill, e.dt, 0.4)
  d.held = if p.doing == PoseStill: d.held + e.dt else: 0'f32
  if holds > 0.001: byHand p, d, holds
  let on = e.where == Ground and (e.values[0] == 1 or
    (e.act == Space and e.values[0] == 0 and e.actT < 0.3 and e.at.y > 0.02))
  let rides = d.rides.eased(on, e.dt,
    (if not on: 0.32'f32 elif e.posing == InPlay: 0.13 else: 0.3))
  if rides > 0.001: underFeet p, d, rides
  let flies = p.flies
  let punches = d.punches.eased(flies, e.dt, (if flies: 0.1'f32 else: 0.16))
  if punches > 0.001: punch p, d, thrust(d.flown), punches
  # a blow on the way doesn't begin the flight anew
  d.flown = if punches > 0.001 or p.doing == RideAttack: d.flown + e.dt else: 0'f32
  for i in 0..<ScarfBones:
    let link = p.rig.joints[Scarf0 + i]
    d.rope[i] = link.at
    d.wide[i] = if e.posing != InPlay:
        aboutAxis(link.axes.z, 1.15 * min(1'f32, float32(i) / 5)) * link.axes.x
      else: link.axes.x
