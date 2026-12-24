## All that a bot remembers: its character, what it sees, wants and has planned.
## A plain value, like the `World` it plays in.
##
## Each bot has its own chance, so that what one does never changes another's
## luck, nor that of the match.

import ../core/[chance, points, pools, ticks]
import ../game/[defs, state]
import foresee, nav, team

const
  MostFoes* = 8               ## enemies in sight, decoys among them
  MostPresses* = 2

type
  Mood* {.pure.} = enum
    Walk, Fight, Chase, Push, Flee, Ball

  Job* = object
    kind*: JobKind = NoJob
    unit*: MaybeUnit = Nobody    ## whom to join or hunt
    at*: Point
    score*: float32
    since*: int32

  BoutStep* {.pure.} = enum
    Trade, Done, Lead, Turn

  Bout* = object
    ## A fight with one enemy: trade blows, let go, lead them to friends, turn.
    foe*: MaybeUnit = Nobody     ## `Nobody` for no fight
    since*: int32 = Never     ## the first blow
    last*, at*: int32         ## the last blow, and when the step began
    step*: BoutStep
    isLost*: bool

  Notice* = object
    ## A danger the bot has seen: when it reacts, whether, and how late it hops.
    id*: DangerId
    at*, lead*: int32
    will*: bool

  Press* = object
    ## A key that will be pressed in a moment.
    slot*: Slot
    aim*: Point
    at*: int32
    follows*: MaybeUnit = Nobody ## the aim goes along with it, from `was`
    was*: Point

  Body* = object
    ## An enemy whose place is known.
    p*: Point
    r*: float32

  Spot* = object
    ## Somewhere to go to, or to stay away from, for a while.
    at*: Point
    until*: int32

  Belief* = object
    ## A decoy, and how long the bot falls for it.
    prop*: Handle
    until*: int32

  BanksAt* = object
    foe*: MaybeUnit = Nobody
    at*: int32
    list*: Banks

  Bot* = object
    me*: HeroId
    skill*: float32           ## 1 is the normal strength
    seed*: uint32
    chance*: Chance
    fear*, taste*, bold*: float32 ## its character
    # What it wants
    mood*: Mood
    job*, before*: Job        ## `before` it fled
    foe*: MaybeUnit = Nobody
    bout*: Bout
    odds*: float32
    isHot*: bool              ## it goes for the foe instead of keeping away
    isAtPeace*: bool          ## it hits no heroes
    isRapt*: bool             ## by the moon
    # What it sees
    foes*: List[MostFoes, UnitId] ## nearest first, like `friends`
    friends*: List[2, UnitId]
    others*: List[3, Body]    ## enemies, also those seen a moment ago
    beliefs*: List[4, Belief]
    dangers*: Dangers
    notices*: array[48, Notice] ## the oldest is replaced
    noticed*: int
    alarmAt*: int32 = Never   ## when it sees that its core is in danger
    aimedAtMe*: array[MaxHeroes, int32] = [Never, Never, Never, Never, Never, Never]
    # Fights
    calmUntil*, spareUntil*: int32 ## no new fights; not even easy ones
    lastFoe*: MaybeUnit = Nobody
    soreBy*: MaybeUnit = Nobody
    soreAt*: int32 = Never
    soreCount*: int32
    sparedAt*: int32 = Never  ## since when it leaves a foe to a player
    # Places
    isLed*: bool              ## it leads a chaser to `ledTo`
    ledTo*: Point
    leaves*: Spot             ## it has given up there
    nook*, errand*: Spot      ## to hide; and where the hero's brain sends it
    ranTo*: MaybeUnit = Nobody
    ranAt*: int32 = Never
    fledAt*: int32 = Never
    # Walking
    feet*: Feet
    way*, heading*: Point     ## zero while it stands; `heading` turns after `way`
    weave*: float32 = 1
    weaveUntil*, strollUntil*: int32
    stroll*, miss*: Point
    sense*: float32           ## how wrong it judges the moon
    spot*: Point              ## for noticing that it is stuck
    spotAt*, unstickUntil*: int32
    turnedAt*, stoodAt*: int32 = Never
    clearAt*: int32           ## the last free line to the foe
    # Hands
    cursor*: Point
    target*: MaybeUnit = Nobody
    targetAt*: int32
    presses*: List[MostPresses, Press]
    beatAt*, beatOf*: int32   ## it attacks a little later than it could
    kickedAt*: int32 = Never
    banks*: array[3, BanksAt]
    # The clock
    planAt*, stepAt*, thinkAt*: int32
    landedAt*: int32
    dives*: bool

# Chance

func roll*(b: var Bot): float32 = b.chance.roll

func gauss*(b: var Bot): float32 =
  ## Around 0, at most 2.445 away from it.
  (b.roll + b.roll + b.roll - 1.5) * 1.63

func reaction*(b: var Bot): int32 =
  ticks(clamp(0.48 - 0.2 * b.skill, 0.15, 0.5) * (0.8 + b.roll * 0.5))

func newBot*(me: HeroId; skill: float32; seed: uint32): Bot =
  ## `seed` gives it its character and all its luck.
  result = Bot(me: me, skill: skill, seed: seed, chance: Chance(seed: seed))
  result.fear = clamp(0.13 + 0.17 * min(1.1'f32, skill) + (result.roll - 0.5) * 0.1, 0.08, 0.36)
  result.taste = result.roll
  result.bold = result.roll

# Questions about units. A decoy counts as the hero it looks like.

func isWeak*(b: Bot): bool = b.skill < 0.5

func heroOf*(w: World; u: MaybeUnit): HeroId =
  if u >= FirstProp: w.props.items[u - FirstProp].owner else: asHero(u)

func isMelee*(w: World; u: UnitId): bool = Heroes[w.heroes[heroOf(w, u)].kind].attack.isMelee

func share*(w: World; u: UnitId): float32 = w.units[u].hp / w.units[u].stats.maxHp
  ## Of its health.

func reachOf*(w: World; u: UnitId): float32 =
  ## How far away it can hit a hero.
  Heroes[w.heroes[heroOf(w, u)].kind].range + w.units[u].r + 0.9

func strength*(w: World; h: HeroId; life: float32): float32 =
  ## What a hero with that much health adds to a fight.
  result = 0.25 + 0.75 * min(1.2'f32, life / Heroes[w.heroes[heroOf(w, h)].kind].hp)

func wasHurtBy*(w: World; u, by: UnitId; age: int32): bool =
  w.tick - w.units[u].hurtBy[heroOf(w, by)] < age

func gapTo*(w: World; friend: UnitId): float32 =
  ## How far to keep from a friend.
  result = if w.heroes[friend].isHuman: 3.4 else: 2.6

func isStuck*(w: World; u: UnitId): bool = w.units[u].flags * {Stun, Air} != {}

func pushesMoon*(w: World; h: HeroId): bool =
  ## Whether Khep can roll it by walking now.
  w.heroes[h].kind == Khep and not w.heroes[h].letsMoonBe and
    (w.moon.owner == w.units[h].team or w.tick >= w.moon.looseUntil)
