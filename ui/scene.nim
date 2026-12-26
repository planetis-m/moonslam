## All that the interface knows, and all that it can ask for. `app/shown` fills
## one `Scene` each frame; the interface draws it and fills one `Answer`, which
## `obey` in `app/play` carries out before the next frame.
##
## Plain data: no `World`, nothing to call back. Places are given in the window's
## points, 0,0 at its top left; `lens` puts any other place of the field there.
## Times are seconds: `left` until something, `age` since. What the player may not
## know isn't in here. Arrays of two teams have ours first.

import kit/[input, types]
import ../core/[points, pools, screens]
import ../game/[defs, state]
import ../sound/[names, pieces]
export points, pools

type
  Page* {.pure.} = enum
    ## What can lie over a screen, one upon the other.
    Pause, Settings, Credits, How, Roster

  # What the player has set, kept in the profile

  Scheme* {.pure.} = enum
    ## What the hero walks with.
    Keyboard, Mouse

  Fineness* {.pure.} = enum
    Automatic, Fast, Good, Best

  Settings* = object
    scheme*: Scheme
    castOnPress*: bool
    volume*: float32 = 0.8
    music*: float32 = 0.5
    band*: Style = Brass
    isCalm*: bool             ## the picture doesn't shake, the interface doesn't move
    fineness*: Fineness
    edgeWarnings*: bool = true
    aimLine*: bool = true

  Control* {.pure.} = enum
    ## What a key or button means in the match.
    Up, Down, Left, Right, Attack, Q, Space, R, Card1, Card2, Card3, Confirm, Table

  # What happened in the window since the last frame

  UiInput* = object
    mouse*: Vec2              ## in points
    isHere*: bool             ## the mouse is over the window
    moved*, isDown*: bool     ## the left button, like the next two
    down*, up*: bool          ## it went down or up
    wheel*: float32           ## steps down
    keys*: List[16, Key]      ## that went down, in order
    repeats*: set[Key]        ## those of them that only repeat
    typed*: string            ## while a field is edited; at most a few letters

  # The match

  Lens* = object
    ## From the field to the window: three rows of the camera's matrix.
    x*, y*, w*: Vec4
    middle*: Vec2             ## of the picture

  Mark* = object
    ## A place in the window, or outside it.
    at*: Vec2
    isBehind*: bool           ## the eye: `at` only tells the direction, for an arrow

  Pick* = object
    ## A seat during hero select.
    name*: string
    hero*: HeroKind
    hasHero*, isLocked*, isHuman*: bool
    isHidden*: bool           ## an enemy's: the rest is empty

  Body* = object
    ## A hero for bars, names and arrows.
    hero*: HeroKind
    team*: int8
    where*: Where
    isSeen*: bool             ## else only `hero`, `team` and `outFor` hold
    isPointed*: bool          ## the mouse is on it
    foot*, top*: Mark         ## on the floor, and just above the head
    hp*, maxHp*, shield*: float32
    outFor*: float32          ## seconds until it is back, 0 on the field

  OtherBody* = object
    ## Something else with a health bar: what can be broken, and cardboard copies.
    isCopy*: bool             ## an enemy's looks like a hero, `hero`
    hero*: HeroKind
    team*: int8
    top*: Mark
    hp*, maxHp*: float32

  You* = object
    ## What only the player knows of their own hero.
    where*: Where
    skyLeft*: float32
    hasLand*: bool
    land*, free*: Mark        ## where the hero comes down; what a click would choose
    left*, cooldown*: array[Slot, float32]
    recast*: array[Slot, float32] ## seconds in which the key can be used again
    refused*: set[Slot]       ## can't be used now for another reason than time
    aiming*: Slot             ## the key held down, or `Basic`
    waits*: Slot              ## asked for and about to happen, or `Basic`
    hand*: List[HandSize, ItemKind] ## cards to choose from, best first
    items*: List[ItemSlots, ItemKind]
    itemLeft*: array[ItemSlots, float32]
    isCovered*, isSpotted*: bool ## in grass or invisible; and seen all the same

  Ball* = object
    ## The moon.
    phase*: MoonPhase
    at*, top*: Mark           ## its middle, and just above it
    track*: float32           ## -1 at our core, 1 at theirs
    left*: float32            ## until the phase ends
    lands*: float32           ## until it lands, while it is up or falls
    goal*: int8 = NoTeam      ## whose core it rolls to, and when it is there
    hitsIn*: float32
    owner*: int8 = NoTeam     ## who hit it last
    isHidden*, isFed*: bool   ## by an enemy's eclipse; past all kicks

  CrabMark* = object
    top*: Mark
    team*: int8 = NoTeam      ## that it pulls for
    isUp*, isAwake*: bool
    hp*, maxHp*: float32
    share*: array[2, float32] ## what each team has done to it, 0 to 1

  ThreatKind* {.pure.} = enum
    Shot, Wave, Zone, Moon

  Threat* = object
    ## Something about to hit the player, in the picture or not.
    kind*: ThreatKind
    at*: Mark
    left*: float32

  Row* = object
    ## A line of the table, in the order in which they are shown.
    seat*: int8
    name*: string
    hero*: HeroKind
    team*: int8
    isHuman*, isBest*: bool
    score*: Score
    items*: List[ItemSlots, ItemKind]
    outFor*: float32

  Todo* {.pure.} = enum
    ## What a new player should do now.
    Nothing, WakeMoon, HitMoon, StopMoon, BeatCrab, WinCrabBack, MoonComes

  Lesson* {.pure.} = enum
    ## A key to be taught, beside the player's hero.
    Nothing, Kick, JumpOff, JumpOnMoon, Hit, Walk, UseQ, UseSpace, UseR, Land, TakeCard

  Scene* = object
    # Always
    width*, height*: float32  ## of the window, in points
    now*, dt*: float32        ## the picture's clock
    screen*: Screen
    age*: float32             ## seconds in this screen
    pages*: List[4, Page]     ## the last one lies on top
    settings*: Settings
    keys*: array[Control, string] ## what to call them, "" for none
    name*: string             ## the player's
    hero*: HeroKind           ## the player's favourite
    golden*: set[HeroKind]    ## heroes with a win
    loaded*: float32          ## 0 to 1, while `Loading`
    loadingText*: int         ## in `LoadingTexts`
    # Hero select
    picks*: array[MaxHeroes, Pick] ## by seat
    canPick*: set[HeroKind]
    selectLeft*: float32
    # A match, from `Select` on
    me*: MaybeUnit = Nobody      ## the player's seat, and place in `bodies`
    team*: int8               ## the player's: "ours" is this one, not team 0
    isGuided*, isSpectator*: bool
    lens*: Lens
    windows*: array[2, int32] ## left in each core, of `CoreWindows`
    ball*: Ball
    bodies*: array[MaxHeroes, Body] ## by seat
    things*: List[16, OtherBody]
    crab*: CrabMark
    threats*: List[8, Threat]
    you*: You
    todo*: Todo
    lesson*: Lesson
    showsTable*: bool         ## Tab is held, or the podium's table is open
    rows*: array[MaxHeroes, Row] ## ours first
    events*: List[MaxEvents, Event] ## of all ticks since the last frame, only
                              ## what the player may know; `lens` finds their `at`
    knockOuts*: array[MaxHeroes, KnockOut] ## `HeroKilled` tells of `other`'s
    lastSlam*: LastSlam       ## of the last `CoreSlammed`
    corner*: Rect             ## where the small picture of a core is; no width: none
    # The end
    winner*: int8 = NoTeam
    isFirstWin*: bool         ## the first with this hero
    podium*: array[3, Mark]   ## below the feet of `podiumSeats`, from the left
    podiumSeats*: array[3, int8]

  AskKind* {.pure.} = enum
    Play,                     ## from the title: hero select, or the guided match
    Again,                    ## from the podium
    Leave,                    ## to the title
    Quit,
    Open,                     ## `page`
    Close,                    ## the page on top
    PickHero,                 ## `hero`, in hero select
    Lock,
    ChooseHero,               ## `hero` as the favourite, from the title
    TakeCard,                 ## `item`
    SkipVerdict,
    ToggleTable,              ## on the podium
    Change,                   ## `settings`, all of them
    Rename                    ## `name`

  Ask* = object
    kind*: AskKind
    page*: Page
    hero*: HeroKind
    item*: ItemKind
    settings*: Settings
    name*: string

  Answer* = object
    asks*: List[8, Ask]
    sounds*: List[8, SoundName]
    hasMouse*: bool           ## the pointer is on something: a click doesn't play
    isTyping*: bool           ## a field is edited: keys don't play

const
  MaxName* = 16               ## letters

func shows*(s: Scene; page: Page): bool =
  ## Whether it lies on top.
  s.pages.len > 0 and s.pages.items[s.pages.len - 1] == page

func through*(lens: Lens; p: Point; h: float32 = 0): Mark =
  ## Where the place `h` above `p` is in the window.
  let w = lens.w.x * p.x + lens.w.y * h + lens.w.z * p.z + lens.w.w
  let k = 1 / (if abs(w) < 1e-4: 1e-4'f32 else: w)
  result = Mark(isBehind: w <= 0, at: Vec2(
    x: (lens.x.x * p.x + lens.x.y * h + lens.x.z * p.z + lens.x.w) * k,
    y: (lens.y.x * p.x + lens.y.y * h + lens.y.z * p.z + lens.y.w) * k))
  if result.isBehind:
    # The picture turns such places around its middle.
    result.at.x = 2 * lens.middle.x - result.at.x
    result.at.y = 2 * lens.middle.y - result.at.y
