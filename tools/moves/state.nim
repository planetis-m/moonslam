## What one character's rig remembers between frames. The routines that work
## on each part live in `arms`, `feet`, `acting` and `solver`.

import ../../rig/[figure, maths, moves, rigging, snapshot]
import bank, channels, moveset, shoulders

export snapshot

type
  Trunk* = object
    ## The five trunk joints at one moment.
    time*: Seconds
    root*: Vec3
    phase*, breath*: float32
    known*: bool                ## there was one before
    joints*: array[Hips..Head, Place]
    tall*, wide*, ribs*: float32
    pace*, still*: float32      ## of the stride

  Stride* = object
    ## How the run cycle weighs in at one moment.
    pace*: float32              ## 1 at a hero's ordinary speed
    still*: float32             ## 1 standing, 0 running
    at*, lag*: float32          ## where in the cycle, how far channels trail
    weights*: Pose

  # ---------------------------------------------------------------------------

  Guess* = object
    ## Looks a moment ahead of a number that must not grow above 0.
    known*: bool
    last*, pace*: float32

  ArmState* = object
    ## An arm, in the frame of the joint it grows from, as if a left one.
    a*, b*, bend*, twist*, wrist*, palm*, shrug*, reach*, grip*: float32  ## from the pose
    ahead*, aside*: float32     ## how far it hangs behind the body's motion
    away*, clear*: Vec3         ## the turn that keeps it off the head, the way out of the trunk
    way*: ArmWay
    far*, elbow*: float32       ## from the shoulder to the wrist; the elbow's bend
    shoulder*, palmAt*: Vec3
    rise*, swing*: float32      ## the collar's
    height*: float32            ## of the wrist
    upperWay*, foreWay*, handWay*: Vec3
    headDeep*, bodyDeep*: float32  ## how far it is in the head's way, or the hand in the trunk
    headAxis*, bodyWay*: Vec3   ## the ways out
    toHead*, toBody*: Guess
    wasHigh*: float32
    known*: bool
    at*, fast*: Vec3            ## the palm from the character, and how fast it moves

  Arms* = object
    each*: array[4, ArmState]
    pairs*: array[2, Guess]     ## the hands of a pair, before they meet
    gap*: array[2, Vec3]        ## from one to the other

  # ---------------------------------------------------------------------------

  FootMode* {.pure.} = enum
    Down                        ## on the ground, and doesn't move at all
    Swinging                    ## on a curve to where it will land
    Free                        ## hanging from the leg

  Foot* = object
    mode*: FootMode
    at*, v*, acc*: Vec3         ## the ball of the foot at this tick
    at1*, v1*, acc1*: Vec3      ## at the next
    path*: array[3, Vec3]       ## the curve's three highest powers
    hang*, hangV*, hangA*: Vec3 ## where it would be if it only hung from the leg
    shownAt*: Vec3
    shown*: float32             ## the heel's angle as drawn
    heel*, heel0*, heel00*: float32  ## at this tick and the two before
    stretch*: float32           ## of the leg; 1 is straight
    since*: float32             ## it came down, or how long it hangs free
    left*, gone*: float32       ## seconds to the end of the step, and the share done
    high*: float32              ## how high the step is; 0 only reaches for the ground
    aimed*: bool
    source*, to*: Vec3          ## where the step began and ends
    away*: Vec3                 ## where a move wants it, in leg lengths
    kicks*: float32
    asked*: float32             ## a move wants it to step, taking so long
    need*, miss*: float32       ## how far it is from where it belongs, now and soon
    reached*: bool              ## it is stretched out for the ground
    lifted*: bool               ## a move wants it off the ground

  Feet* = object
    each*: array[4, Foot]
    n*: int
    phase*, rate*: float32      ## of the stride
    swing*: float32             ## the share of a stride a foot is in the air
    on*: bool                   ## the stride runs
    lead*, first*: int          ## the foot that steps next while standing; that meets the ground first
    leg*: float32               ## the side it stands on
    early*: float32             ## how long before it lands the feet reach out
    down*: float32              ## how long it has been on the ground
    fell*: float32              ## how fast it was before
    young*, dashed*: bool
    ahead*, back*: float32      ## `back` is 1 when it runs backwards
    tug*: Vec3                  ## how the feet pull the hips

  # ---------------------------------------------------------------------------

  Acting* = object
    ## Plays one move, channel by channel.
    move*: int = -1             ## in the model's `moves`, or -1
    has*, moving*: array[Posed, bool]
    goal*, way*: Pose
    next*: array[Posed, Seconds]
    beat*: array[Posed, int]
    cur*: int
    due*, t0*: Seconds
    hit*, stop*: float32

  Walk* = object
    ## The temper's way of walking, which a hero may change as it goes.
    cadence*, ground*, lift*, reach*, heels*, lands*, wide*, stagger*, toesOut*: float32
    behind*, gallop*: float32

  Puppet* = object
    model*: MoveSet
    rig*: Rig                   ## what is drawn
    springs*: Springs
    feet*: Feet
    arms*: Arms
    play*: Acting
    k*: int                     ## ticks since the start of time
    t*: Seconds                 ## of this tick
    born*: bool
    a*, b*: Snapshot            ## the last two
    va*, vb*: float32           ## how fast it rises at either
    falls*, rises*: bool
    # at this tick
    at*, v*: Vec3
    climb*: float32             ## how fast it rises; `v` is only along the ground
    foreseen*: Vec3             ## where it would be had nothing changed since the last tick
    acc*: Vec3
    airborne*, crashed*: bool
    past*: bool                 ## the tick lies before the latest snapshot
    landIn*: float32
    falling*: float32           ## how hard it falls
    gravity*: float32
    heights*: array[32, float32]  ## of the last ticks
    flown*: int                 ## ticks in the air since its path last broke
    weighed*: bool              ## `gravity` is measured
    drops*: float32             ## how fast it rises by those heights
    yaw*: float32
    way*: float32               ## the pelvis is to face
    aim*, aimWay*: float32      ## the way it acts, and the way the chest is to face
    pace*: float32
    backwards*: bool
    about*: float32             ## which way round it turns, when almost right round
    gait*: Walk
    going*: Stride
    joint*: array[4, Vec3]      ## where the legs start
    trunk*: Trunk               ## at the next tick
    shown*: Trunk               ## in the frame
    y*: Lane                    ## scratch: the channels a trunk is made from
    breath*, breathRate*: float32
    # standing about
    idle*: float32
    glance*, shift*: float32
    glanceAt*, shiftAt*: Seconds
    rolled*: int
    dip*, dipFelt*: float32     ## a push down: what is still to come, and what is there
    clenched*: array[4, Seconds]
    relax*: Seconds
    caught*: array[Posed, bool]
    flipWay*: float32
    # what it means to do
    actName*: Move
    actStart*: Seconds
    actN*: int
    legBeat*: int               ## the beat that last placed the feet, or -1
