## Every bone any hero has. A hero uses some of them; `Body.bones` lists which,
## in the order of its model's file.
##
## Bones that belong together follow one another, so that code can count on from
## the first: the parts of an arm or a leg, the links of a chain.

type
  Bone* {.pure.} = enum
    # the trunk
    Hips, Waist, Chest, Neck, Head,
    # arms, each six bones in this order
    ShoulderL, UpperL, ForeL, HandL, MittL, ThumbL,
    ShoulderR, UpperR, ForeR, HandR, MittR, ThumbR,
    ShoulderL2, UpperL2, ForeL2, HandL2, MittL2, ThumbL2,
    ShoulderR2, UpperR2, ForeR2, HandR2, MittR2, ThumbR2,
    # legs, each four
    ThighL, ShinL, FootL, ToeL,
    ThighR, ShinR, FootR, ToeR,
    ThighL2, ShinL2, FootL2, ToeL2,
    ThighR2, ShinR2, FootR2, ToeR2,
    # shared by several heroes
    Tail0, Tail1, Tail2, Tail3, Tail4, Tail5,
    EarL0, EarL1, EarL2,
    EarR0, EarR1, EarR2,
    Bird,
    # Digby
    Belly, Nose, Card, Mug, Cage,
    Cord0, Cord1,
    Engine, Drill, Canary,
    # Halley
    Hair0, Hair1, Fringe0,
    Scarf0, Scarf1, Scarf2, Scarf3, Scarf4, Scarf5, Scarf6, Scarf7, Scarf8, Scarf9, Scarf10,
    Scarf11, Scarf12, Scarf13, Scarf14,
    Board,
    # Khep
    Charm,
    FeelerL0, FeelerL1, FeelerL2,
    FeelerR0, FeelerR1, FeelerR2,
    Beard0, Beard1, Sash0, Sash1,
    CaseL, CaseR, WingL, WingR, Disc,
    # Laika
    Tanks, Tag, BallPouch, Gun,
    # Mira
    Fan, Knot,
    SilkL0, SilkL1, SilkL2, SilkL3, SilkL4, SilkL5,
    SashL0, SashL1, SashL2, SashL3,
    SilkR0, SilkR1, SilkR2, SilkR3, SilkR4, SilkR5,
    SashR0, SashR1, SashR2, SashR3,
    Fan0, Fan1, Fan2, Fan3, Fan4, Fan5, Fan6, Mask,
    # Moss
    Shell, Shrooms,
    Tree0, Tree1, Tree2, Tree3, Tree4,
    TashL0, TashL1, TashL2,
    TashR0, TashR1, TashR2,
    Bow0, Bow1,
    FlagA0, FlagB0, FlagC0, FlagD0, FlagE0, FlagF0, FlagG0,
    BrowL, BrowR, Horn, Acorn, Lily, Bud,
    # Newt
    Pack, Tree,
    CoatL0, CoatL1, CoatL2,
    CoatR0, CoatR1, CoatR2,
    GillL0, GillL1, GillR0, GillR1,
    AppleA0, AppleB0, AppleC0, AppleD0, AppleE0, AppleG0, Bob0,
    Glasses, Pebble, Cup, Core,
    # Nox
    Pendant,
    TrailA0, TrailA1, TrailA2,
    TrailB0, TrailB1, TrailB2,
    TrailC0, TrailC1, TrailC2,
    TrailD0, TrailD1, TrailD2,
    TrailE0, TrailE1, TrailE2,
    TrailF0, TrailF1, TrailF2,
    TrailG0, TrailG1, TrailG2,
    TrailH0, TrailH1, TrailH2,
    # Thump
    EndL0, EndL1, EndL2,
    EndR0, EndR1, EndR2,
    Sprout0, Sprout1, Hide

const
  ArmBones* = [ShoulderL, ShoulderR, ShoulderL2, ShoulderR2]  ## where each arm begins
  LegBones* = [ThighL, ThighR, ThighL2, ThighR2]

func `+`*(b: Bone; steps: int): Bone {.inline.} = Bone(ord(b) + steps)
