## All there is of a running match: `World`, a plain value. Copy it, and the
## copy goes its own way.
##
## Times are the tick at which something happens or happened, `Never` when it
## didn't. What lasts has an `until` and is over once `tick >= until`.
##
## A `UnitId` is a place in `World.units`. Heroes, the moon, buildings and the
## crab never change places. A prop's place is used again, so whoever keeps a
## prop longer than an attack takes keeps its `Handle` in `World.props`.

import ../core/[chance, points, pools]
import defs
export points, pools

type
  Origin* = object
    ## Who caused something, and with which press of which key.
    unit*: MaybeUnit = Nobody
    slot*: Slot
    press*: int32             ## no two presses in a match have the same
    strength*: float32 = 1    ## less for a softer repetition
    isCopy*: bool             ## not the press itself but what an item adds

  # Units

  Motion* = object
    ## A flight from `start` to `goal`, in an arc of height `peak`.
    kind*: MotionKind
    landing*: Landing
    passes*: bool             ## through what stands in the way
    eases*: bool              ## slower toward the end
    start*, goal*: Point
    startH*, peak*: float32
    since*, until*: int32
    origin*: Origin

  Buff* = object
    kind*: BuffKind
    by*: MaybeUnit = Nobody
    until*: int32
    flags*: set[Flag]
    speed*, haste*: float32   ## what it adds; slows have a negative `speed`

  Shield* = object
    amount*: float32
    until*: int32

  Unit* = object
    kind*: UnitKind
    alive*: bool
    team*: int8 = NoTeam
    p*, v*, face*: Point
    h*, r*: float32
    prev*: Point              ## at the start of the tick, like `prevH`
    prevH*: float32
    hp*: float32
    stats*: Stats
    shields*: array[ShieldKind, Shield]
    motion*: Motion
    flags*: set[Flag]         ## worked out each tick, mostly from `buffs`
    buffs*: List[12, Buff]
    airSince*, airUntil*, airAgainAt*: int32 = Never
    holds*: int32             ## that came shortly after one another
    heldAt*: int32 = Never
    guardUntil*: int32 = Never ## abilities do nothing to it
    foughtAt*, hurtAt*, revealUntil*: int32 = Never
    hurtBy*: array[MaxHeroes, int32] = [Never, Never, Never, Never, Never, Never]
    act*: Act
    actAt*, actFor*: int32
    look*: array[4, float32]  ## numbers for the picture, up to the hero
    isDark*: bool             ## no light reaches it
    grass*: int8 = -1         ## the patch of tall grass it stands in

  # Heroes

  Walk* {.pure.} = enum
    Stand, Along, To

  Input* = object
    ## What a player or a bot wants this tick.
    walk*: Walk
    way*: Point               ## a direction, or a place to walk to
    aim*: Point
    attack*: bool
    casts*: set[Slot]
    picksLand*: bool          ## a place to land on, for a hero in the sky
    land*: Point

  KeyPress* = object
    ## A press that waits until it can act.
    slot*: Slot               ## `Basic` for none
    aim*: Point
    until*: int32

  Recast* = object
    again*: Again
    since*, until*: int32

  Casting* = object
    ## An ability under way: until `fireAt` the windup, then the rest.
    slot*: Slot               ## `Basic` for none
    aim*: Point
    since*, fireAt*, until*: int32
    fired*: bool
    origin*: Origin

  Strike* = object
    ## A basic attack under way.
    target*: MaybeUnit = Nobody
    aim*: Point
    fireAt*, until*: int32
    fired*: bool
    count*: int32             ## the hero's how manieth
    origin*: Origin

  Score* = object
    kills*, deaths*, crabs*, slams*, kicks*: int32

  ItemState* = object
    ## What a hero's items remember.
    readyAt*: array[ItemKind, int32]
    taps*: int32              ## double tap: attacks since the last double
    tapAgainAt*: int32 = Never
    tap*: Strike              ## the attack to repeat then
    strawAt*: int32 = Never
    leadenAt*: int32 = Never
    blockedPress*: int32      ## what the umbrella keeps out
    skatesFor*, stillFor*: int32 ## ticks of running, and of standing since

  Hero* = object
    ## What only the first six units have. A hero's place is also its seat.
    kind*: HeroKind
    isHuman*: bool
    where*: Where
    input*: Input
    aim*: Point
    score*: Score
    # Keys. `Basic` is the attack.
    readyAt*, cooldown*, press*: array[Slot, int32]
    kickedWith*: array[Slot, int32] ## the press that last kicked the moon
    again*: array[Slot, Recast]
    casting*: Casting
    strike*: Strike
    strikes*: int32
    held*, queued*: KeyPress
    faces*: bool              ## looks at `facesAt` while it attacks
    facesAt*: Point
    # Items
    items*: List[ItemSlots, ItemKind] ## as they came
    has*: set[ItemKind]
    hand*: List[HandSize, ItemKind] ## cards to choose from, best first
    itemState*: ItemState
    # The sky
    skySince*, skyUntil*: int32
    hasLand*, pickedLand*: bool
    land*: Point
    isOpening*, isDawn*: bool ## why it is up there
    unused*: int32            ## knock-outs with SPACE or R still ready
    streak*: int32
    killedAt*: int32 = Never
    # Moving
    hopUntil*, hopAgainAt*, clearUntil*: int32 = Never
    ventAgainAt*, holeAt*: int32 = Never
    drift*: Point             ## what drags it along this tick
    canActCarried*: bool
    letsMoonBe*: bool         ## Khep doesn't push the moon: the first match wants it so

  # What each hero remembers. `rules.cancel` cleans it up.

  HalleyState* = object
    comet*: Handle            ## the shot she rides
    onMoon*: bool
    rideSince*, rideUntil*: int32
    rideFrom*, off*: Point
    way*: Point               ## of the ride so far, with its bounces
    bounces*: int32
    showerUntil*: int32

  ThumpState* = object
    beat*: int32
    flop*: Handle             ## the zone where he comes down
    rolling*: List[3, Handle] ## waves of the tour that go with him until it starts
    tolls*: array[MaxUnits, int8] ## how many waves of the tour hit whom

  MossState* = object
    way*, at*: Point
    walked*: float32
    flowers*: List[8, Handle]
    spinWay*: Point
    spinSince*, spinUntil*: int32
    spinHits*: Bits
    spinKicked*: bool

  Dig* {.pure.} = enum
    No, Down, Rising

  DigbyState* = object
    lamp*: Handle
    lampYaw*, lampGoal*, lampSpin*, lampLit*: float32
    jabs*: array[MaxHeroes, int32] ## in a row on whom
    jabbedAt*: array[MaxHeroes, int32]
    dig*: Dig
    digSince*, digUntil*: int32
    riseV*: Point
    bulge*: Handle            ## the zone he rises in
    outAt*: int32
    grab*: Handle
    grabsMoon*: bool
    goesFar*: bool            ## the last grab goes to the other side

  Orbit* = object
    ## Where a pushed ball is around its hero.
    at*, spin*, side*, gap*: float32

  KhepState* = object
    ball*: Handle
    size*: int32
    grown*: float32
    kickHeading*: float32
    kickedSize*: int32
    rideUp*: float32          ## 0 on the ground to 1 on the ball
    bumped*: Bits
    sun*: Handle
    lit*: float32

  Satellite* = object
    start*, dir*: Point
    length*, speed*, turn*: float32
    pass*: float32            ## seconds from one end to the other
    clock*, rise*, lamp*: float32
    isNear*: bool             ## over Laika
    struckAt*: array[MaxUnits, int32]
    towedPass*: int32 = -1
    origin*: Origin
    dives*: bool
    diveSince*, diveUntil*: int32
    diveFrom*, diveV*, diveTo*: Point
    diveH*, diveRise*, diveArc*: float32

  NoxState* = object
    ambushUntil*, struckAt*: int32
    leap*: Handle             ## the zone where she comes down
    landedAt*, askedAt*: int32
    hitMoon*: bool
    huntUntil*: int32
    hunted*: Bits

  Crack* = object
    at*: int32 = Never
    dir*: Point

  Tab* = object
    ## What one press has done to her and to her image; the greater counts.
    press*: int32
    cause*: Cause
    own*, passed*: float32
    until*: int32

  MiraState* = object
    image*: Handle
    cracks*: array[MaxHeroes, array[2, Crack]] ## by her own and the image's shard
    tabs*: List[16, Tab]
    passing*: bool            ## a hit on the image is reaching her
    flips*: array[2, Handle]
    flipAt*: int32

  Lifted* = object
    unit*: UnitId
    until*: int32
    falls*: bool

  NewtState* = object
    hits*: int32              ## since the last falling apple
    floats*: bool
    floatSince*, floatUntil*, downFor*: int32
    top*: float32
    lifted*: List[12, Lifted]
    dropped*: bool            ## the last lift is over

  # What is on the field besides units

  Shot* = object
    kind*: ShotKind
    hurt*: HurtKind = Ability
    origin*: Origin
    team*: int8               ## not always its owner's first: shots are sent back
    p*, dir*: Point
    h*: float32 = 1.1
    r*: float32 = 0.5
    speed*, damage*: float32
    push*: float32 = -1       ## of the moon; below 0 the slot decides
    slow*: float32            ## comes with its hits, as in `Hit`
    slowAs*: BuffKind = Slowed
    slowFor*, stunFor*, rootFor*, airFor*: int32
    flown*, range*: float32
    bornAt*: int32
    homing*: MaybeUnit = Nobody
    hits*: Bits
    banks*: bool              ## bounces, up to `mostBounces`
    pierces*, under*, stops*: bool ## `stops` at walls when it doesn't bank
    bounces*, turns*: int32
    mostBounces*: int32 = BankBounces
    bankMost*: float32 = BankMost ## bonus from bounces
    ahead*: float32           ## bonus it starts with
    corners*: List[16, Point] ## its way, from the muzzle
    offMoon*: bool
    # What only some kinds use
    spent*: bool              ## its one effect is used up: bend, tie, mark, pop
    side*: int8               ## MiraShard: 1 comes from her image
    heal*: float32            ## MossSeed
    hopping*: Bits            ## DigbyBit, ThumpRipple: who jumps over it now
    size*: int32              ## KhepBall, like the next three
    grown*: float32
    isOwn*, isHomeward*: bool
    boom*: float32            ## NewtApple: damage of the burst
    fuse*: Handle             ## NewtApple: its zone, which moves along

  Zone* = object
    ## Arms at `armAt`, then ticks each `every`, if that isn't 0.
    kind*: ZoneKind
    shape*: ZoneShape
    affects*: Affects
    origin*: Origin
    team*: int8 = NoTeam
    p*, dir*: Point
    r*, width*: float32
    bornAt*, armAt*, until*, every*, nextAt*: int32
    isArmed*: bool
    hitsAir*: bool
    follows*: MaybeUnit = Nobody
    look*: float32            ## a number for the picture

  Wave* = object
    kind*: WaveKind
    origin*: Origin
    team*: int8
    p*, dir*: Point
    half*: float32 = Pi       ## angle; `Pi` is a whole ring
    front*: float32           ## its radius now
    speed*, reach*, damage*: float32
    thick*: float32 = 1.2
    startAt*: int32
    nth*: int32               ## of a series: a tour's waves, or 1 for an encore
    checked*: float32         ## ThumpBass: how far its way is known to be free
    hits*: Bits

  Wall* = object
    kind*: WallKind
    owner*: MaybeUnit = Nobody
    team*: int8               ## that walks through it
    a*, b*, normal*: Point
    half*: float32 = 0.7
    bornAt*, solidAt*, until*: int32
    stopsShots*: bool = true

  Track* = object
    ## A strip on the floor behind a shot or a unit. Its tail follows its head
    ## `life` ticks later, at the same speed.
    kind*: TrackKind
    affects*: Affects
    origin*: Origin
    team*: int8
    p*, dir*: Point
    tail*, head*, half*, speed*: float32
    bornAt*, life*, every*, nextAt*: int32
    shot*: Handle             ## what lays it; at most one of the two
    unit*: MaybeUnit = Nobody
    corner*: int32            ## of the shot's way, where it begins

  Prop* = object
    ## The unit is `World.units[FirstProp + i]`.
    kind*: PropKind
    owner*: HeroId
    bornAt*, until*: int32
    isSolid*, isTarget*: bool
    isDecoy*: bool            ## the enemy takes it for a hero
    isShown*: bool            ## even out of sight
    flags*: set[Flag]         ## it always has
    sight*: float32
    # What only some kinds use
    orbit*: Orbit             ## KhepBall, KhepStar
    rolled*: float32
    size*: int32
    satellite*: Satellite     ## LaikaSputnik, LaikaEcho
    way*, along*: Point       ## ItemCardboard: where it walks, and around what
    alongUntil*, stuckFor*, calmFor*: int32
    frail*: float32           ## ItemCardboard: loses this much more health
    hasStar*: bool            ## ItemCardboard of Khep

  Light* = object
    kind*: LightKind
    owner*: MaybeUnit = Nobody   ## who has one light of a kind, but for `Loose`
    unit*: MaybeUnit = Nobody    ## that carries it
    p*: Point
    r*: float32
    until*: int32

  # The moon and the crab

  Forecast* = object
    ## Which core the moon reaches when nobody touches it, and when.
    side*: int8 = NoTeam      ## neither
    at*, hitsAt*: int32       ## worked out, and expected
    early*: bool              ## from before it has landed
    walls*: int32             ## that stood
    waitFor*: int32
    way*: List[601, Point]    ## every tenth of a second

  Grip* = object
    ## A hero who pushes: `was` is the moon's speed when they began.
    at*: int32 = Never
    was*: Point

  Moon* = object
    ## Its place and speed are in `World.units[MoonPlace]`.
    phase*: MoonPhase
    since*, until*: int32
    warned*, isFed*: bool     ## fed up, it marches to `goal` past all kicks
    napUntil*, looseUntil*, touchedAt*, savedAt*: int32 = Never
    goal*, owner*: int8 = NoTeam
    by*: MaybeUnit = Nobody
    last*: array[2, MaybeUnit] = [Nobody, Nobody] ## of each team on it
    onward*: float32          ## speed after a throw
    isComing*: bool
    grips*: array[MaxHeroes, Grip]
    crushAgainAt*: array[MaxHeroes, int32]
    shadow*: Handle
    slams*: array[2, int32]
    work*: array[MaxHeroes, float32] ## how far each has brought it
    rollsTo*: float32
    lookedAt*: int32          ## when a touch last renewed `ahead`
    ahead*: Forecast

  Crab* = object
    ## Health, place and team are in `World.units[CrabPlace]`.
    turns*: int32
    since*: int32 = Never
    target*: MaybeUnit = Nobody
    share*: array[2, float32]
    work*: array[MaxHeroes, float32]

  # What happened

  Hit* = object
    ## A blow, and what comes with it if it lands.
    origin*: Origin
    target*: UnitId
    kind*: HurtKind = Ability
    cause*: Cause
    damage*, bonus*: float32
    push*: float32 = -1       ## of the moon; below 0 the slot decides
    comesFrom*: Point         ## for the moon, the look and lead boots
    shot*: Handle
    isMelee*, isDot*: bool
    secondary*: bool          ## wakes no items or passives of the dealer
    slow*: float32
    slowAs*: BuffKind = Slowed
    slowFor*, stunFor*, rootFor*, airFor*: int32
    airMost*: int32 = AirLongest
    throw*: Point             ## how far `airFor` also carries it away
    done*: float32            ## set by `hurt`, shields included
    felled*: bool             ## set by `hurt`: it knocked the target out

  Event* = object
    ## A moment the picture, the sound or the news needs. No rule reads it.
    kind*: EventKind
    fx*: Fx                   ## of `FxShown`
    hurt*: HurtKind
    slot*: Slot
    fate*: ShotFate
    marks*: set[EventMark]
    team*: int8 = NoTeam      ## the only one that may know, unless `NoTeam`
    unit*, other*: MaybeUnit = Nobody  ## who did it, and to whom
    count*: int16             ## bounces, attacks, nights, posts, an `ItemKind`
    shot*: Handle
    at*, dir*: Point
    amount*, r*, h*: float32

  KnockOut* = object
    ## How a hero was last knocked out. `HeroKilled` points here.
    killer*: MaybeUnit = Nobody
    helpers*: Bits
    origin*: Origin
    hurt*: HurtKind
    cause*: Cause
    streak*: int32
    flown*: float32
    offMoon*: bool
    way*: List[16, Point]     ## of the bank shot that did it

  LastSlam* = object
    ## `CoreSlammed` points here.
    team*: int8 = NoTeam      ## whose core
    by*: MaybeUnit = Nobody
    helpers*: Bits
    windows*: int32
    isOwn*, isFed*, isKnocked*: bool

  World* = object
    tick*, presses*: int32
    chance*: Chance
    units*: array[MaxUnits, Unit]
    heroes*: array[MaxHeroes, Hero]
    halley*: array[MaxHeroes, HalleyState]
    thump*: array[MaxHeroes, ThumpState]
    moss*: array[MaxHeroes, MossState]
    digby*: array[MaxHeroes, DigbyState]
    khep*: array[MaxHeroes, KhepState]
    nox*: array[MaxHeroes, NoxState]
    mira*: array[MaxHeroes, MiraState]
    newt*: array[MaxHeroes, NewtState]
    moon*: Moon
    crab*: Crab
    shots*: Pool[MaxShots, Shot]
    zones*: Pool[MaxZones, Zone]
    waves*: Pool[MaxWaves, Wave]
    walls*: Pool[MaxWalls, Wall]
    tracks*: Pool[MaxTracks, Track]
    props*: Pool[MaxProps, Prop]
    lights*: List[MaxLights, Light]
    hits*: List[MaxHits, Hit] ## all that landed this tick
    settled*: int             ## how many of them `rules.settle` has seen
    stopped*: Bits            ## heroes interrupted, for `rules` to cancel
    events*: List[MaxEvents, Event] ## of this tick
    # Day and night
    night*: int32
    dawnAt*, downAt*: int32
    hasMoonAt*: bool
    moonAt*: Point            ## where it will fall
    eclipseUntil*: int32
    dimUntil*: array[2, int32] ## a team that sees less
    # Sight
    sight*: array[2, array[MaxUnits, Sight]]
    known*: array[2, Bits]    ## the units each team has made out
    # The score
    kills*: array[2, int32]
    windows*: array[2, int32] = [CoreWindows, CoreWindows]
    knockOuts*: array[MaxHeroes, KnockOut]
    lastSlam*: LastSlam
    over*: bool
    winner*: int8 = NoTeam
    overAt*: int32
    isSandbox*: bool          ## no day and night, no crab
    eastFirst*: bool          ## whose heroes take their turn first in this tick

func other*(team: int8): int8 = 1 - team
func coreOf*(team: int8): UnitId {.requires: 0 <= team and team <= 1.} =
  FirstBuilding + int(team) * BuildingsEach
func unitOf*(prop: Handle): UnitId = asUnit(FirstProp + int(prop.index))
