## Where the stands around the arena are, and how the near ones bow down so
## that they don't hide the game.

{.feature: "staticContracts".}

import std/math
import ../core/points
import ../core/stadium

type
  StandKind* {.pure.} = enum
    Long, Short, Slant

  StandSide* = object
    ## The stand behind one of the stadium's edges.
    kind*: StandKind
    x*, z*: float64       ## the middle of the edge
    nx*, nz*: float64     ## outwards
    tx*, tz*: float64     ## along it
    half*: float64
    steps*: seq[float64]  ## where the stairs are

const
  Slope* = 0.41421356237309503  ## tan(22.5 degrees), the corners' mitre
  TowerOut* = 8.2               ## the domes at the corners
  Low* = 2.3                    ## what is lower doesn't bow
  FlatShare* = 0.24             ## how much is left of the height
  BowFrom = 14.0
  BowTo = 31.0

proc buildSides(): array[8, StandSide] =
  result = default(array[8, StandSide])
  for i in 0..<8:
    let e = TheArena.edges[i]
    let middle = lerp(e.a, e.b, 0.5)
    let (nx, nz) = (-float64(e.normal.x), -float64(e.normal.z))
    let kind =
      if abs(e.normal.x) < 0.1: Long
      elif abs(e.normal.z) < 0.1: Short
      else: Slant
    result[i] = StandSide(kind: kind, x: float64(middle.x),
      z: float64(middle.z), nx: nx, nz: nz, tx: nz, tz: -nx,
      half: float64(distance(e.a, e.b)) / 2,
      steps:
        case kind
        of Long: @[-32.5, -20.0, -7.9, 7.9, 20.0, 32.5]
        of Short: @[-5.1, 5.1]
        of Slant: @[0.0])

let StandSides*: array[8, StandSide] = buildSides()

func spot*(s: StandSide; along, out0: float64): Point =
  point(float32(s.x + s.tx * along + s.nx * out0),
    float32(s.z + s.tz * along + s.nz * out0))

func corner*(s: StandSide; out0: float64): Point =
  s.spot(s.half + Slope * out0, out0)

func rowHeight*(row: int): float64 = 2.5 + float64(row) * 0.95
func rowBack*(row: int): float64 =
  2.8 + (float64(row) + 0.56) * 1.08

func bowAt*(z, mirror, bow: float64): float64 =
  ## How far a stand at `z` bows, when the near one bows by `bow`.
  let t = clamp((z * mirror - BowFrom) / (BowTo - BowFrom), 0.0, 1.0)
  result = bow * (t * t * (3 - 2 * t))

func bowedHeight*(y, bow: float64): float64 =
  if y > Low: Low + (y - Low) * (1 - bow * (1 - FlatShare)) else: y
