## Everything about a hero that never changes, shared by all who play it: the
## body, the temper and its clips.

import std/[math, paths]
import clips, figure, maths, moves

type
  Model* = ref object
    body*: Body
    temper*: Temper
    clips*: ClipSet               ## empty until it is loaded
    flat*, lieLow*: float32       ## how far to turn over to lie, and how low

proc lying(b: Body): (float32, float32) =
  ## How far to turn over to lie flat, and how low the hips then are.
  if len(b.legs) > 2:
    result = (0'f32, -max(0'f32, b.high - b.halfHips.y - 0.04))
  else:
    template rest(bone: Bone): Vec3 = b.skeleton.rest[bone]
    let pivot = b.high * 1.24
    var balls: seq[Vec3] = @[]          # height, how far ahead, radius
    template ball(at: Vec3; r: float32) = add balls, vec3(at.y, at.z, r)
    ball rest(Hips), b.halfHips.z
    ball rest(Chest), max(b.shape.lie, b.halfRibs.z)
    ball rest(Head) + b.skull, b.halfHead.z
    var firm = {Hips..Head}
    for l in b.shape.lumps:
      if l.on in firm:
        incl firm, l.bone
        ball l.at, l.thick
    var best: float32 = 1e9
    result = (0'f32, 0'f32)
    for step in 0..32:
      let over = -0.2 + 0.02 * float32(step)
      let (c, s) = (cos(over - Pi / 2), sin(over - Pi / 2))
      var lowest: float32 = 1e9
      for i in 0..<len(balls):
        lowest = min(lowest, pivot + (balls[i].x - pivot) * c - balls[i].y * s - balls[i].z)
      let cost = ((rest(Chest).y + rest(Head).y) / 2 - pivot) * c - lowest + 0.6 * over * over
      if cost < best:
        best = cost
        result = (over - Pi / 2, -lowest)

template gaits*(m: Model): untyped = m.clips.gaits
template moves*(m: Model): untyped = m.clips.moves

func has*(m: Model; act: Move): bool {.inline.} = m.clips.moves[act].frames > 0

proc newModel*(shape: FigureShape; temper: Temper; clips: ClipSet): Model =
  let b = bodyOf(shape, temper.narrow)
  let (flat, low) = lying(b)
  result = Model(body: b, temper: temper, clips: clips, flat: flat, lieLow: low)

proc stiffened*(m: Model): Model =
  ## The same hero as a cardboard cut-out moves it.
  var shape = m.body.shape
  for i in 0..<len(shape.chains):
    template chain: untyped = shape.chains[i]
    chain.root = max(chain.root, 7'f32)
    chain.tip = max(chain.tip, 7'f32)
    chain.damp = 1.2
    chain.weight *= 0.2
    chain.air = 0
    chain.flutter = 0
    chain.wind = Zero
  result = newModel(shape, Temper(gives: 0.4 * m.temper.gives, narrow: m.temper.narrow, blink: 1e9,
    eyes: 0, shows: 0), m.clips)
