## What the puppet is told every frame.

import maths, moves

type
  PuppetFlag* {.pure.} = enum
    Flung    ## in the air against its will
    Dazed
    Held     ## rooted to the spot
    Posing   ## seen close up in a menu

  Snapshot* = object
    ## Where a character is and what it does, in its own size: a big one's
    ## places and speeds are divided by how big it is.
    time*: Seconds
    at*: Vec3
    v*: Vec3                    ## along the ground
    yaw*: float32
    aim*: float32               ## the way it looks while it acts
    act*: Move
    t*: float32                 ## how long it has been doing it
    dur*: float32               ## how long the move takes; 0 its own length
    hit*: float32               ## when the blow lands; 0 the move's own time
    n*: int                     ## how many times it has done it
    flags*: set[PuppetFlag]
    landIn*: float32 = -1       ## seconds until it lands, if known
