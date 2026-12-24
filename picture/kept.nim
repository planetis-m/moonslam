## What a hero's looks remember from frame to frame, for the few that have to.
## `Effects` holds one of each per seat. It is forgotten when the hero dies or is
## out of sight. Each type belongs to `heroes/<hero>.nim`, and the last ones to
## `items`, `hits`, `threats`, `moonfx` and `finale`.

import kit/types
import ../core/[points, pools]
import ../game/defs

type
  Ail* {.pure.} = enum
    ## What a hero suffers or enjoys, as signs around them.
    Dazed, Stuck, Dragged, Blazing, Hasty, Mending, Shelled, Mirror, Chased, Sneaking, Safe

  HalleyKept* = object
    ribbons*: array[3, int32] ## while she rides a comet
    rides*: bool
    due*: float32             ## stars, to be sprayed when it passes 1

  MossKept* = object
    spins*: float32           ## 0 to 1, eased

  DigbyKept* = object
    ## The heap of earth over him while he is under the ground.
    isKnown*: bool
    p*: Point
    under*, way*: float32     ## seconds since he went down, and metres dug
    high*, gone*, fast*: float32 ## 0 to 1, eased
    dir*: Point
    scars*: array[26, Point]  ## broken ground behind it
    scarredAt*: array[26, float32]
    next*: int
    sinceScar*: float32

  KhepKept* = object
    shown*: float32           ## 0 to 1: the line to the returning ball
    dustAt*: float32

  SunRay* = object
    turn*, long*, open*: float32 ## each eased

  SunKept* = object
    ## Khep's sun. It is in sight even when he isn't, so it is kept by itself.
    zone*: Handle
    p*: Point
    r*, turn*, calm*: float32 ## of the ball; how far it has turned; 1 once it hangs back
    isLit*: bool
    seenAt*: float32
    rays*: array[16, SunRay]

  LaikaKept* = object
    flies*, calls*: float32   ## 0 to 1, eased: her jets, and her howl
    jetAt*: float32           ## when they last started
    calledFor*: float32       ## seconds

  NoxKept* = object
    ribbons*: array[2, int32] ## behind her paws in a leap
    isKnown*, wasHidden*: bool

  NewtKept* = object
    above*: float32           ## 0 to 1: the ring over his head
    was*: Point               ## and his steps in it
    walked*: float32
    isLeft*: bool
    hits*: float32            ## seen in the last frame

  ItemsKept* = object
    umbrella*: array[MaxHeroes, float32] ## 0 to 1: ready again; below 0 while nobody knows

  SignsKept* = object
    ## Each 0 to 1, eased.
    shown*: array[Ail, float32]
    ring*, up*: float32

  HitsKept* = object
    ## Until when each unit shows no further blow, block or heal; it has fallen
    ## a moment ago until `fellUntil`.
    hurtUntil*, guardUntil*, mendUntil*, fellUntil*: array[MaxUnits, float32]
    signs*: array[MaxUnits, SignsKept] ## a copy of cardboard has them too

  Way* = object
    ## A warning on the ground, as last worked out.
    key*: int32
    k*: float32               ## 0 to 1, eased
    isOn*, isWave*: bool
    corners*: List[6, Point]  ## of the way, up to the last leg
    p*, dir*: Point           ## the last leg, or the player before a wave
    along*, wide*, soon*, most*: float32

  Aimed* = object
    ## A foe draws back for a bank shot.
    to*: Point
    at*: float32              ## when it flies; 0 for none

  ThreatsKept* = object
    ways*: List[6, Way]
    aimed*: array[MaxHeroes, Aimed]

  MoonKept* = object
    ## All but the places, the side and the metres are 0 to 1 and eased.
    at*: Point                ## where it will land
    foot*: Vec3               ## its lowest point, as drawn
    shade*, dark*, whose*, lines*: float32
      ## its shadow, that shadow once the moon is announced, whose half it is
      ## over, and the lines that the crab is hauled to
    side*: int8               ## whose core it rolls to
    home*, turn*, long*: float32 ## the way there; the arrow's heading and length
    rolled*, dustAt*, crumbs*: float32 ## metres; metres; bits that are due

  FinaleKept* = object
    age*, next*: float32      ## seconds since the last window broke; when a rocket rises
    paper*: float32           ## leaves that are due
    shot*, leaf*: int         ## the next rocket, and the next leaf's colour
