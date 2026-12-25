## The hero that "Cardboard You" sets up, as its own side sees it: a picture
## of the hero from the front, printed on a board with a strut and two
## wheels. `tools/models/cutting` makes them out of the heroes' bodies.

import std/math
import kit/geometry
import ../core/kinds
import ../rig/[character, maths]

const
  Lift*: float32 = 0.13   ## of the picture over the ground
  Lean*: float32 = 0.3

  BoardHeights: array[HeroKind, float32] = [2.596'f32, 3.065, 2.634, 2.442, 3.117, 2.638,
    2.868, 2.482, 2.487]
    ## How high each hero's picture reaches; `bake_models` measures it.

func foldAt*(high: float32): float32 = Lift + (high - Lift) * 0.45
  ## How high a torn board is folded whose picture reaches so high.

func foldOf*(hero: HeroKind): float32 = foldAt(BoardHeights[hero])

func heightOf*(hero: HeroKind): float32 = BoardHeights[hero]

func boardName*(hero: HeroKind; torn: bool): string =
  ## Of its two models in `art/baked`, which add `_print` and `_card`.
  "board_" & hero.fileName & (if torn: "_torn" else: "")

# How it stands

type
  Stand* = object
    ## Where a board is and how it leans.
    at*: Vec3
    yaw*: float32
    lean*: float32 = Lean
    roll*: float32
    size*: float32 = 1
    bend*: float32             ## of a torn one, at its fold

proc placeOf*(s: Stand): Place =
  result = place(s.at) * turnAbout(vec3(0, 1, 0), s.yaw) * turnAbout(vec3(1, 0, 0), -s.lean) *
    turnAbout(vec3(0, 0, 1), s.roll)
  result.axes = result.axes.scaled(vec3(s.size, s.size, s.size))

proc topOf*(s: Stand; fold: float32): Place =
  ## The part above the fold.
  s.placeOf * place(vec3(0, fold, 0)) * turnAbout(vec3(1, 0, 0), s.bend) *
    place(vec3(0, -fold, 0))
