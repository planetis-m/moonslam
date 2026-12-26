## Where the stands' parts are, in metres from an edge of the stadium, and the inks and
## bones of what stands around it.

import ../../../gfx/stands
import ".."/[meshes, outlines, vectors]

export stands

type
  StandInk* {.pure.} = enum
    ## Each comes twice; the second is the darker one.
    Wall = 0, Riser = 2, Tread = 4, Nose = 6, Floor = 8, Steps = 10, Tower = 12, Rock = 14,
    Arches = 16, Scale = 18, Board = 20, Brass = 22

  WorkBone* {.pure.} = enum
    ## The first of each kind that moves on the stands.
    Dome = 0, Hoop = 8, Bell = 11, Gear = 13, Stone = 17

  Paint* {.pure.} = enum
    ## The inks of what stands on the floor. Warm or cool: which half it is in.
    CapWarm, CapCool, SideWarm, SideCool, Brass, Bronze, MossWarm, MossCool, LeafWarm, LeafCool,
    RockWarm, RockCool, Bark, Wood, HatWarm, HatCool, Stem, Gem, Ice, Water, Cloth, Snail, Coil

const
  FirstEdge* = 16              ## the parts of what stands on the floor; the walls are before it
  FirstCover* = 32
  LostPart* = 64
  FirstVent* = 96
  SnailPart* = 120
  VentR* = 1.24

  Front* = 2.8                 ## the wall before the first row
  RowDeep* = 1.08
  RowHigh* = 0.95
  FirstRow* = 2.5              ## how high it is
  GalleryFrom* = 9.280000000000001   ## the wall with the arches behind the last row
  GalleryTo* = 10.38
  GalleryY* = 8.2
  GalleryTop* = 10.7
  RoofEdge* = GalleryTo + 1.25 ## the outer edge of the roof
  TowerR* = 3.1
  TowerY* = 10.4
  StairsLong* = 7.2            ## from the middle to the opening, on a long side
  StairsShort* = 4.4
  StairsHalf* = 0.62

  SlopeOut* = 6.05             ## the leaning board with the name
  SlopeY* = 5.62
  SlopeLean* = 0.84
  SlopeWide* = 6.9
  SlopeHigh* = 2.62
  SlopeR* = 3.3
  SlopeThick* = 0.17

  BellWide* = 2.1              ## the frame a bell hangs in
  BellHigh* = 4.7
  BellOut* = GalleryTo + 0.6
  BellY* = GalleryTop + 3.35

  StoneCount* = 12             ## in one ring
  WorkBones* = 41

  GreatAlong* = 26.25          ## the great banners on the rows of a long side
  GreatHalf* = 5.15
  GreatFrom* = 1               ## the rows they cover
  GreatTo* = 4

  GateY* = 4.75                ## the ring of stones on a short side
  GateIn* = 3.05
  GateOut* = 4.12
  GateHalf* = 0.66
  GateAt* = 5.2
  GateFloor* = 0.95

  PierHalf* = 2.2              ## the bridge behind a gate, and the round end of it
  PierTo* = 24.0
  PierR* = 4.6
  PierAt* = 27.4

  HoopR*: array[3, float64] = [69.5, 74.2, 78.2]     ## the great rings around it all
  HoopHalf*: array[3, float64] = [1.35, 0.95, 1.6]
  HoopHigh*: array[3, float64] = [0.8, 0.9, 0.72]

template look*(paint: Paint; part = 0): Ink = ink(ord(paint), part)

func rowY*(row: float64): float64 = FirstRow + row * RowHigh

func place*(s: StandSide; along, away: float64): Spot =
  ## x and z, as `spot` but not rounded.
  [s.x + s.tx * along + s.nx * away, s.z + s.tz * along + s.nz * away]

func cornerPlace*(s: StandSide; way, away: float64): Spot =
  ## Where the side meets the next one (`way` 1) or the one before (-1).
  s.place(way * (s.half + Slope * away), away)
