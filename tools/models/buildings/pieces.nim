## What the core and the lighthouses share: their inks and parts, bricks, turned
## pieces and the lamp that looks around.

import kit/geometry
import ../../../gfx/shapes
import ".."/[forms, meshes, outlines, vectors]

export forms, meshes, outlines, vectors, Shape, ShapeBone

type
  Paint* {.pure.} = enum
    ## In the order of the look's inks.
    Honey, DarkHoney, Pale, Terracotta, Sand, Wood, Slate, DarkSlate, PaleSlate, Ice, Violet, Brass,
    Bronze, Gold, Steel, Iron, Moss, DarkMoss, Leaf, Fern, Mustard, Cream, Skin, Leather, Plum,
    Rubber, Lamp, White, Team, DeepTeam

  Part* {.pure.} = enum
    ## Where one stands for several, theirs follow it.
    Base = 1, Drum = 2, Deck = 6, Rail = 7, Neck = 8, Stump = 9, Door = 20, Pane = 21, Jamb = 22,
    Cap = 23, Stem = 24, Eye = 30, Lid = 31, Gills = 32, Port = 33, Socket = 34, Crest = 36,
    Brick = 40, Flag = 50, Candle = 60, Flame = 61, Glass = 70, Shutter = 80, Slope = 90,
    Wall = 100, Post = 101, Cornice = 102, Rib = 103, Hub = 104, Cog = 105, Hoop = 106, Ray = 107,
    Keel = 108, Jet = 109, Hall = 110, Pier = 111

const EyeSize* = 0.9

template look*(paint: Paint; part: Part; nth = 0): Ink = ink(ord(paint), ord(part) + nth)

proc bone*(name: string; at: V): ShapeBone =
  ShapeBone(name: name, parent: -1, at: vec3(float32(at[0]), float32(at[1]), float32(at[2])))

func around*(turn, up, away: float64): V =
  ## A place `away` from the middle axis; `turn` in degrees.
  let a = radians(turn)
  result = [sin(a) * away, up, cos(a) * away]

func outwards*(turn, up, away: float64; lean = 0.0): Frame =
  ## There, looking away from the axis and leaning to a side, in degrees.
  let ahead = around(turn, 0, 1)
  let a = radians(lean)
  result = looking(around(turn, up, away), ahead, Up * cos(a) + cross(Up, ahead) * sin(a))

func blockOf*(half: V): seq[Side] = boulder(half, 0, chips = 0)
  ## A box with all its corners.

proc brick*(m: var Mesh; turn, up, away: float64; half: V; seed: int; lean = 0.0; chips = 3) =
  ## A chipped stone in a round wall.
  stone m, boulder(half, seed, chips, min(half[0], half[1]) * 0.5), round = 0.035, steps = 1,
    on = outwards(turn, up, away, lean)

proc spun*(m: var Mesh; profile: seq[Spot]; n: int; round = 0.05; step = 0.8; up = false) =
  ## A turned piece with straight sides; a corner bends by `step` at a time.
  lathe m, profile, n, round, 0.45 / step, up

proc flame*(m: var Mesh; profile: seq[Spot]; n: int) =
  m.look = look(Lamp, Flame)
  lathe m, profile, n

proc lamp*(m: var Mesh; height, boltsAt, boltSize: float64; metal: Paint; hex = false) =
  ## The eye with its socket behind it and a bolt on each side.
  let middle: V = [0.0, height, 0.0]
  m.look = look(Lamp, Eye)
  ball m, middle, EyeSize, 64, [0.0, 0.0, 1.0]
  m.look = look(metal, Socket)
  lathe m, @[[EyeSize * 0.96, -0.16], [EyeSize + 0.06, -0.1], [EyeSize + 0.05, 0.08],
    [EyeSize * 0.72, 0.64], [0.001, EyeSize + 0.05]], 32, on = standing(middle, [0.0, -0.62, -0.78])
  for s in [-1.0, 1.0]: bolt m, [s * boltsAt, height, 0.0], [s, 0.0, 0.0], boltSize, hex, 14
