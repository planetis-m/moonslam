## Every bone's place in the world. The solver writes them; then a hero's own
## code turns, moves and aims single bones, and whatever hangs from a bone
## comes along.

import figure, maths

type
  Joint* = object
    axes*: Axes                ## how it is turned, without its size
    at*: Vec3
    size*: Vec3                ## how far what is drawn on it is stretched

  Joints* = array[Bone, Joint]

  Rig* = object
    skeleton*: Skeleton
    joints*: Joints

proc initRig*(s: Skeleton): Rig =
  result = Rig(skeleton: s, joints: default(Joints))
  for b in Bone:
    result.joints[b] = Joint(axes: Upright, at: s.rest[b], size: vec3(1, 1, 1))

proc place*(j: Joint): Place {.inline.} = Place(axes: j.axes, at: j.at)

proc at*(r: Rig; bone: Bone): Vec3 {.inline.} = r.joints[bone].at

proc at*(r: Rig; bone: Bone; v: Vec3): Vec3 =
  ## A point given in the bone's own axes and size.
  let j = r.joints[bone]
  result = j.at + j.axes * times(v, j.size)

proc at*(r: Rig; bone: Bone; x, y, z: float32): Vec3 {.inline.} = r.at(bone, vec3(x, y, z))

proc place*(r: Rig; bone: Bone): Place {.inline.} = r.joints[bone].place

proc carry(j: var Joint; by: Place) {.inline.} =
  j.at = by * j.at
  j.axes = by.axes * j.axes

proc whole*(r: var Rig; by: Place) =
  ## Moves every bone.
  for i in 0..<len(r.skeleton.order): carry r.joints[r.skeleton.order[i]], by

proc stretchAll*(r: var Rig; by, at: Vec3) =
  ## Moves every bone's place by `by` along the world's axes and then `at`,
  ## and stretches its axes the same way.
  whole r, Place(axes: Upright.scaled(by), at: at)

proc carry(r: var Rig; bone: Bone; by: Place) =
  ## Moves the bone and all that hangs from it.
  var moved = {bone}
  for i in 0..<len(r.skeleton.order):
    let b = r.skeleton.order[i]
    if r.skeleton.parent[b] in moved or b == bone:
      incl moved, b
      carry r.joints[b], by

proc put*(r: var Rig; bone: Bone; to: Place; share: float32 = 1) =
  ## Puts the bone, and all that hangs from it, there, or part of the way.
  if share > 0:
    let now = r.place(bone)
    carry r, bone, (if share < 1: toward(now, to, share) else: to) * now.inverse

proc turn*(r: var Rig; bone: Bone; x, y, z: float32; share: float32 = 1) =
  ## Turns the bone about its own axes, in degrees.
  let k = Degree * share
  put r, bone, r.place(bone) * turnXYZ(x * k, y * k, z * k)

proc move*(r: var Rig; bone: Bone; by: Vec3) =
  ## Moves the bone along its own axes.
  carry r, bone, place(r.joints[bone].axes * by)

proc aim*(r: var Rig; bone: Bone; at: Vec3; axis = Vec3(x: 0, y: 0, z: 1); share: float32 = 1) =
  ## Turns the bone so that `axis` points at a place.
  let now = r.place(bone)
  let to = at - now.at
  if share > 0 and dot(to, to) >= 1e-8:
    let turn = rotationBetween(unit(now.axes * axis), unit(to))
    let part = if share < 1: slerp(QuatIdentity, turn, share) else: turn
    put r, bone, Place(axes: axesOf(part) * now.axes, at: now.at)

proc scale*(r: var Rig; bone: Bone; size: float32) =
  ## Makes the bone and all that hangs from it bigger.
  let about = r.at(bone)
  var grown = {bone}
  for i in 0..<len(r.skeleton.order):
    let b = r.skeleton.order[i]
    if r.skeleton.parent[b] in grown or b == bone:
      incl grown, b
      r.joints[b].at = about + (r.joints[b].at - about) * size
      r.joints[b].size = r.joints[b].size * size

proc stretch*(r: var Rig; bone: Bone; by: Vec3) =
  ## Stretches what is drawn on this bone alone.
  r.joints[bone].size = times(r.joints[bone].size, by)

proc resize*(r: var Rig; origin: Vec3; size: float32; to: Vec3) =
  ## Makes all of it `size` as big and moves `origin` to `to`.
  for i in 0..<len(r.skeleton.order):
    let b = r.skeleton.order[i]
    r.joints[b].at = to + (r.joints[b].at - origin) * size
    r.joints[b].size = r.joints[b].size * size

# -----------------------------------------------------------------------------
# Matrices to draw with

proc skinning*(r: Rig; bone: Bone): Place =
  ## Takes a point of the bone's rest pose to where it is now.
  let axes = r.joints[bone].axes.scaled(r.joints[bone].size)
  result = Place(axes: axes, at: r.joints[bone].at - axes * r.skeleton.rest[bone])

proc write*(r: Rig; into: var openArray[Mat4]) =
  ## Writes one matrix a bone, in the order of the model's file.
  for i in 0..<len(r.skeleton.order): into[i] = r.skinning(r.skeleton.order[i]).matrix
