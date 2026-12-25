## Elbows for soft sleeves.
##
## Some heroes' arms fade from the upper arm's bone to the forearm's over half
## their length, so a bent arm looks like a hose. Their skin is bound anew:
## the fade keeps to the elbow.

import std/paths
import ../rig/[bones, character, figure, maths]
import ../gfx/shapes

const
  Fade: float32 = 0.2  # half the fade's length, in halves of the forearm's thickness

func numberOf(b: Body; bone: Bone): uint8 =
  ## The bone's number in the model's file.
  result = 0
  for i in 0..<b.skeleton.order.len:
    if b.skeleton.order[i] == bone: result = uint8(i)

proc crease(s: var Shape; b: Body) =
  ## Skin that already keeps to one of the two bones stays as it is.
  for arm in b.arms:
    let upper = b.numberOf(arm.first + 1)
    let fore = b.numberOf(arm.first + 2)
    let elbow = b.skeleton.rest[arm.first + 2]
    let along = unit(b.skeleton.rest[arm.first + 3] - elbow)
    let fade = Fade * arm.thickFore
    for i in 0..<s.skinning.len:
      template skin: untyped = s.skinning[i]
      var (u, f) = (-1, -1)
      for k in 0..<4:
        if skin.weights[k] > 0:
          if skin.joints[k] == upper: u = k
          elif skin.joints[k] == fore: f = k
      if u >= 0 and f >= 0:
        let both = float32(skin.weights[u]) + float32(skin.weights[f])
        let far = dot(s.vertices[i].position - elbow, along)
        let share = uint8(both * smooth(0.5 + far / (2 * fade)) + 0.5)
        skin.weights[f] = share
        skin.weights[u] = uint8(both) - share

proc readBody*(art: Path; hero: HeroKind; b: Body; near = false): Shape {.raises.} =
  ## The hero's body with its elbows mended.
  result = readModel(art, "heroes_" & hero.fileName & ".body", near)
  crease result, b
