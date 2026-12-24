## Kinds and names that the rules, the bodies, the pictures and the sounds share.

type
  UnitId* = range[0..63]      ## a place in `World.units`
  MaybeUnit* = range[-1..63]  ## the same, or `Nobody`

  HeroKind* {.pure.} = enum
    Halley, Thump, Moss, Digby, Khep, Laika, Nox, Mira, Newt

  ItemKind* {.pure.} = enum
    Backfire, Superball, HotTrail, Piano, DoubleTap, Eviction, Straw, Sender, Umbrella,
    Cactus, Parachute, LeadBoots, BigLunch, Moonboots, Skates, Cardboard, Glove, Soup

  Where* {.pure.} = enum
    Sky, Falling, Ground

  MoonPhase* {.pure.} = enum
    ## High up in the sky, falling, played with, striking a core, on its way home.
    Up, Drop, Play, Slam, Back

  Flag* {.pure.} = enum
    ## `Hero1` to `Hero3` mean what the hero's own rules say.
    Stun, Root, Slow, Air, Invisible, Revealed, Untouchable, Reflect, Burning, Fast, Ghost,
    Under, UmbrellaUp, Shielded, InLight, Mend, Marked, Hop, Rocket, Hero1,
    Hero2, Hero3

const
  Nobody*: MaybeUnit = -1
  MoonRadius*: float32 = 2.8
