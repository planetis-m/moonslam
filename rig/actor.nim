## What a character's rig is told every frame. The caller fills an `Actor`
## from the match.

{.feature: "staticContracts".}

import ../core/kinds
import maths, moves

type
  Posing* {.pure.} = enum
    ## Shown off in a menu instead of playing.
    InPlay, Full, Front, Portrait

  TourWave* = object
    ## One ring of Thump's tour.
    n*: int                     ## which of the tour's drum beats it is, from 1
    radius*: float32            ## below 0 before it starts
    speed*: float32

  Partner* = object
    ## Something of the hero's own out on the pitch: Digby's beam, Laika's
    ## satellite and so on.
    there*: bool
    id*: int
    at*, face*: Vec3
    r*: float32
    values*: array[4, float32]
    own*: bool                  ## this one's, not somebody else's

  Actor* = object
    ## One character this frame.
    dt*: float32
    at*, v*: Vec3
    face*: Vec3 = Vec3(x: 0, y: 0, z: 1)
    size*: float32 = 1
    act*: Move                  ## Attack, Q, Space, R, Q2, Space2, R2, Land, or None
    actT*, actDur*: float32     ## since when, and for how long
    where*: Where = Ground
    flags*: set[Flag]         ## the unit's
    values*: array[4, float32]  ## the hero's own numbers
    hp*, maxHp*: float32 = 1000
    seat*: int
    camera*: Vec3 = Vec3(x: 0, y: 30, z: 20)
    # what an attack takes
    interval*: float32 = 1
    windup*: float32 = 0.25
    windups*: array[3, float32] ## of Q, Space and R; 0 none
    # what there is to look at
    hasTarget*: bool            ## whom it last attacked is still there
    target*: Vec3
    hasFoe*: bool               ## the nearest foe on the ground within 13 m
    foe*: Vec3                  ## its head
    hasNear*: bool              ## Nox: the nearest other hero of either side within 15 m
    near*: Vec3
    hasMoon*: bool              ## there is a moon, high or low
    moon*: Vec3                 ## its lowest point
    moonDown*: bool             ## it has left its place high up: eyes follow it
    gazes*: bool                ## given a point to look at, for menus
    gaze*: Vec3
    partner*: Partner
    returning*: Partner         ## Khep's ball rolling home; `values[0]` is its speed
    mine*: bool                 ## the player at this machine plays it
    fetches*: bool              ## Laika: a satellite of its own nearby waits to be fetched
    wayShut*: bool              ## Digby: the far side is by a core, so it can't cross
    waves*: array[4, TourWave]  ## Thump's own on the pitch; radius 0 and `n` 0 for none
    posing*: Posing
    rests*: Move = PoseStill    ## what it does while idle in `Front`: PoseStill, Win, Lose, Wave
