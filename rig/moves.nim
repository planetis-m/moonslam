## The names a character's moves go by.

type
  Move* {.pure.} = enum
    None = "",
    # everyone has these
    Attack = "attack", Q = "q", Space = "space", R = "r", Q2 = "q2", Space2 = "space2", R2 = "r2",
    Fall = "fall", Win = "win", Lose = "lose", Throw = "throw", Sweep = "sweep", Leap = "leap",
    Hop = "hop", Release = "release", Meteor = "meteor", Sail = "sail", Land = "land",
    Dance = "dance", Wave = "wave", PoseStill = "pose", Slump = "slump", Dizzy = "dizzy",
    Rooted = "rooted", Tumble = "tumble", Flat = "flat", Getup = "getup",
    # what only some heroes do
    Ambush = "ambush", Await = "await", Backflip = "backflip", Barrel = "barrel", BigBlow = "big",
    Bow = "bow", Bring = "bring", Call = "call", Catch = "catch", Ceiling = "ceiling",
    Down = "down", Doze = "doze", DropBlow = "drop", Frenzy = "frenzy", Glide = "glide",
    Halt = "halt", Haul = "haul", Jump = "jump", Lamp = "lamp", Lost = "lost", Mount = "mount",
    OverQ = "overQ", Page = "page", Polish = "polish", Ready = "ready", Rest = "rest",
    Ride = "ride", RideAttack = "rideAttack", Rip = "rip", Rise = "rise", Scratch = "scratch",
    Second = "second", Solo = "solo", Stay = "stay", Tap = "tap", Tea = "tea", Toss = "toss",
    Tour2 = "tour2", Tour3 = "tour3", Tug = "tug",
    # Mira standing still
    StillAttack = "still-attack", StillQ = "still-q", StillSpace = "still-space",
    StillR = "still-r", StillSpace2 = "still-space2", StillCall = "still-call",
    StillPage = "still-page"
