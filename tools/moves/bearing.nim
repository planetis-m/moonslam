## How a hero stands, runs and idles; the solver makes the gaits of it.

type
  Bearing* = object
    ## How it moves. 1 is ordinary.
    quick*: float32 = 1
    loose*: float32 = 1
    drag*: float32 = 1
    weight*: float32 = 1
    cadence*: float32 = 1
    ground*: float32 = 1
    lift*: float32 = 1
    reach*: float32 = 1
    heels*: float32 = 1
    lands*: float32 = 1
    bounce*: float32 = 1
    sway*: float32 = 1
    twist*: float32 = 1
    swing*: float32 = 1
    lean*: float32 = 1
    low*: float32 = 0
    wide*: float32 = 1
    stagger*: float32 = 1
    toesOut*: float32 = 0.2
    breath*: float32 = 1
    restless*: float32 = 1
    chin*: float32 = 13
    stand*: string = "it 0 | hips lean 1 | chest lean 1 | head nod -2 | hands out .28 down .84 fwd .16 elbow 22 palm 10 grip .4"
    run*: string = """
      land .0   | hips turn -18 tilt -2 down .035 lean 8  | chest turn 30 lean 15 tilt 3  | head nod -13 | hand in .04 up .06 fwd .74 elbow 22 grip .95 palm 20 | off out .5 down .5 back .52 elbow 12 grip .95 palm 20 | body squash .012
      low  .12  | hips turn -13 tilt -6 down .115 lean 11 | chest turn 25 lean 21 tilt 6  | head nod -17 | hand in .1 up .2 fwd .78 | off out .54 down .36 back .64 | body squash .05
      high .34  | hips turn 6 tilt -2 up .1 lean 6        | chest turn -10 lean 11 tilt 1 | head nod -9  | hand out .34 down .74 fwd .1 | off out .26 down .5 fwd .16 | body stretch .045"""
    air*: string = "it 0 | chest lean 6 | head nod 6 | hand out .45 up .5 fwd .4 elbow 14 grip .3 | off out .55 down .5 back .5 elbow 14 grip .3 | leg up .3 fwd .28 toe 5 | offleg up .06 back .28 toe 50"
    idle*: seq[string] = @[]
