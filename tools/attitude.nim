## Poses a figure by hand for a picture, from its rest pose. Places and ways
## are the figure's own, in metres: `x` to its left, `y` up from where it
## stands, `z` ahead. The lines work one after the other:
##
## - `turn BONE X Y Z`: about the bone's own axes, in degrees
## - `curl BONE COUNT X Y Z`: the same for each link of a chain
## - `shift BONE X Y Z`
## - `aim BONE X Y Z SHARE`: turns its front to a place
## - `point BONE NEXT X Y Z`: turns it so that a bone further out lies that way
##   from it
## - `hand ARM X Y Z  FINGERSXYZ  BACKXYZ`: the palm there, the fingers and the
##   back of the hand that way; arm 0 is the left one
## - `foot LEG X Y Z  TOESXYZ  UPXYZ  KNEEXYZ`: the ankle there
## - `board X Y Z  NOSEXYZ  TOPXYZ`: the middle of Halley's
## - `grow BONE SIZE`
## - `face LIDS BROWS MOUTH CORNERS GAZEX GAZEY EFFORT DAZE`
## - `tilt X Y Z`: in the end, all of it about the hips, in degrees

import std/[parseutils, strutils, syncio]
import kit/geometry
import ../core/points
import ../rig/[bones, character, limbs, maths, rigging]

const
  PoseWords* = ["turn", "curl", "shift", "aim", "point", "hand", "foot", "board", "grow", "face",
    "tilt"]
  BoardMiddle = Vec3(x: 0.02, y: 1, z: -0.47)

proc number*(words: seq[string]; i: int): float32 =
  var x = 0.0
  if i >= len(words) or parseFloat(words[i], x) == 0: quit "a number is missing: " & words.join(" ")
  result = float32(x)

proc vector(words: seq[string]; i: int): Vec3 =
  vec3(words.number(i), words.number(i + 1), words.number(i + 2))

proc boneOf(name: string): Bone =
  result = Hips
  var isKnown = false
  for bone in Bone:
    if $bone == name:
      result = bone
      isKnown = true
  if not isKnown: quit "there is no bone " & name

proc strike*(c: var Character; lines: seq[seq[string]]; at, face: Vec3;
    bones: var openArray[Mat4]) =
  ## Poses it where it stands and writes its bones.
  c.performer.puppet.rig = initRig(c.performer.puppet.rig.skeleton)
  var limbs = initLimbs()
  var tilt = vec3(0, 0, 0)
  for i in 0..<len(lines):
    let words = lines[i]
    case words[0]
    of "turn":
      let by = words.vector(2)
      turn c.performer.puppet.rig, boneOf(words[1]), by.x, by.y, by.z
    of "curl":
      let by = words.vector(3)
      for n in 0..<int(words.number(2)):
        turn c.performer.puppet.rig, boneOf(words[1]) + n, by.x, by.y, by.z
    of "shift": move c.performer.puppet.rig, boneOf(words[1]), words.vector(2)
    of "aim":
      aim c.performer.puppet.rig, boneOf(words[1]), words.vector(2), share = words.number(5)
    of "point":
      let bone = boneOf(words[1])
      point c.performer, bone, boneOf(words[2]), c.performer.puppet.rig.at(bone) + words.vector(3)
    of "hand":
      let fingers = unit(words.vector(5))
      grip c.performer, limbs, int(words.number(1)), words.vector(2), fingers,
        unit(words.vector(8).across(fingers)), 1
    of "foot":
      let toes = unit(words.vector(5))
      step c.performer, limbs, int(words.number(1)), words.vector(2), toes,
        unit(words.vector(8).across(toes)), words.vector(11), 1
    of "board":
      let nose = unit(words.vector(4))
      let top = unit(words.vector(7).across(nose))
      # at rest the nose is up and the top looks ahead
      let axes = Axes(x: cross(nose, top), y: nose, z: top)
      let rest = c.performer.puppet.rig.skeleton.rest[Board] - BoardMiddle
      put c.performer.puppet.rig, Board, Place(axes: axes, at: words.vector(1) + axes * rest)
    of "grow": scale c.performer.puppet.rig, boneOf(words[1]), words.number(2)
    of "face":
      let first = if c.hero == Thump: 1 else: 0 # after what the drum's skin reads
      c.performer.numbers[first] = vec4(words.number(1), words.number(2), words.number(3),
        words.number(4))
      c.performer.numbers[first + 1] = vec4(words.number(5), words.number(6), words.number(7),
        words.number(8))
    else: tilt = words.vector(1)
  let hips = c.performer.puppet.rig.at(Hips)
  whole c.performer.puppet.rig, place(at) * turnAbout(vec3(0, 1, 0), yawOf(face)) * place(hips) *
    turnXYZ(tilt.x * Degree, tilt.y * Degree, tilt.z * Degree) * place(hips * -1)
  if c.hero == Halley:
    for i in 0..<len(c.halley.rope):
      let link = c.performer.puppet.rig.joints[Scarf0 + i]
      c.halley.rope[i] = link.at
      c.halley.wide[i] = link.axes.x
  write c.performer.puppet.rig, bones

proc movedPart*(lines: seq[seq[string]]; n: int; joint: Vec3): Mat4 =
  ## Where the lines `part N  X Y Z  TURNX TURNY TURNZ SIZE` bring part `n` of
  ## an item, which turns about `joint`.
  var place = place(joint)
  for i in 0..<len(lines):
    if int(lines[i].number(1)) == n:
      let turn = lines[i].vector(5)
      let size = lines[i].number(8)
      place = turnXYZ(turn.x * Degree, turn.y * Degree, turn.z * Degree)
      place.axes = place.axes.scaled(vec3(size, size, size))
      place.at = joint + lines[i].vector(2)
  result = matrix(place * place(vec3(-joint.x, -joint.y, -joint.z)))
