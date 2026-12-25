## Named places on bones and gear, so that things are held by their grips and
## not placed by offsets: a thing is put with one of its sockets where it
## belongs, and a hand reaches for another.

import bones, limbs, maths, performer, rigging

type
  Socket* = object
    ## A place on a bone, as the bone is at rest. A palm lies on it with the
    ## fingers along `z` and the back of the hand along `y`.
    bone*: Bone
    at*: Place

proc socket*(bone: Bone; gear: Place; at, fingers, off: Vec3): Socket =
  ## `gear` leads from the bone at rest to the thing's own axes, in which the
  ## rest is given.
  let y = unit(off)
  let z = unit(fingers.across(y))
  Socket(bone: bone, at: gear.inverse * Place(axes: Axes(x: cross(y, z), y: y, z: z), at: at))

proc at*(r: Rig; s: Socket): Place =
  ## Where it is now.
  let j = r.joints[s.bone]
  result = j.place * Place(axes: s.at.axes, at: times(s.at.at, j.size))

proc seat*(r: var Rig; s: Socket; on: Place; share: float32 = 1) {.inline.} =
  ## Moves the socket's bone so that the socket lies on a place.
  put r, s.bone, on * s.at.inverse, share

proc hold*(p: var Performer; l: var Limbs; arm: int; s: Socket; share: float32; kind = 0;
    elbow = Zero) =
  ## Lays a hand on it, the elbow along `elbow` as in `grip`.
  let on = p.rig.at(s)
  grip p, l, arm, on.at, on.axes.z, on.axes.y, share, kind, elbow
