## What every look is made of. An effect is a plain record in a fixed ring whose
## newest entry overwrites the oldest, or it is drawn anew each frame from
## `Effects.seen`. `draw` says which hero's proc draws what; this knows none.
##
## Four ways to show something:
## - `burst`, `spray`, `throw`, `light`: start it and forget it.
## - A proc of the hero, called each frame for each wave, zone or shot. For
##   `EndFor` after it has ended it is called on, with `gone` from 0 to 1.
## - `start` a `Moment`: the hero's proc draws it each frame until it is over.
## - A field in `kept`, for the few that remember more.
##
## Times are seconds on the picture's clock. How loud something may be comes
## from a `Voice`: ask for one and hand it on.

import std/[colors, math]
import kit/geometry
import ../core/[chance, points, pools]
import ../gfx/[camera, palette]
import kept, seen, things
export colors, types, palette, chance, kept, seen, things

const MaxFlights* = 96

type
  FlightId* = range[0..MaxFlights - 1]

  Ring*[N: static int; T] = object
    items*: array[N, T]
    ends*: array[N, float32]
    next*: range[0..N - 1]
    len*: range[0..N]

  Row4* = array[4, Vec4]      ## as each shader reads one copy
  Row5* = array[5, Vec4]
  Row6* = array[6, Vec4]
  Row7* = array[7, Vec4]

  Voice* = object
    ## For whom an effect is: 1 for what hits the player, 0.2 for strangers far off.
    loud*: float32
    size*: float32            ## what to multiply sizes by
    room*: float32            ## what the crowd around it leaves, 0 for nothing

  BurstKind* {.pure.} = enum
    ## In pop.vert's order.
    Pop, Glint, Swoosh, Puff, Splat, Crack, Hoop, Drop

  Burst* = object
    kind*: BurstKind
    at*: Vec3
    r*: float32
    color*, second*: Color    ## black `second`: from `color`
    core*: Color = Cream
    dir*: Vec3                ## the way it points or flies
    up*: Vec3                 ## given, it lies in a plane with this normal
    dur*: float32             ## 0: the usual
    delay*: float32
    points*: float32          ## 0: the usual. A swoosh's half angle
    start*: float32           ## a hoop's first radius, as a share of `r`
    stretch*: float32 = 1
    pull*: float32 = 0.5      ## metres it is drawn nearer to the eye
    go*: float32              ## metres it moves along `dir`

  BitKind* {.pure.} = enum
    ## In bit.vert's order.
    Soft, Spark, Star, Smoke, Ring, Leaf, Shard, Bubble, Flame, Dust

  Spray* = object
    ## A handful of bits.
    kind*: BitKind
    count*: int
    at*, dir*: Vec3           ## without `dir` they fly all around
    color*, second*: Color
    size*, life*: float32     ## 0: the kind's own
    speed*: float32 = 3
    up*, radius*: float32
    spread*: float32 = 0.5    ## half angle around `dir`

  Throw* = object
    ## Lumps of stone that fly up, bounce twice and lie.
    p*: Point
    count*: int
    color*: Color
    size*: float32 = 0.35
    speed*: float32 = 2.4
    up*: float32 = 5
    radius*: float32

  LumpLeg* = object
    since*: float32
    p*, v*: Vec3
    turn*, spin*: float32

  Lump* = object
    born*, size*, rest*: float32
    legs*: array[4, LumpLeg]
    axis*: Vec3
    light*, shade*: Color

  LightSpot* = object
    at*: Vec3
    reach*, power*, born*, dur*: float32
    color*: Color

  MomentKind* {.pure.} = enum
    ## What outlasts the event or the thing it belongs to.
    CoreSpikes, CoreRocket,
    HalleyDash, HalleyShower,
    ThumpWindUp, ThumpLand, ThumpDunk,
    MossWindUp, MossBird, MossHedge, MossBramble,
    DigbyJab, DigbyBit, DigbyPop, DigbyDive, DigbyUp, DigbyBurst, DigbyWhirl, DigbyTunnel,
    DigbyDrill, DigbyOut,
    KhepWindUp, KhepPrint, KhepShove, KhepBump, KhepTurn, KhepSize, KhepFlat, KhepIgnite,
    LaikaLaunch, LaikaFetch, LaikaZap, LaikaTow, LaikaCrash,
    NoxWindUp, NoxClaw, NoxLand, NoxMark, NoxEclipse,
    MiraApart, MiraCrack, MiraShatter, MiraSwap, MiraGlide, MiraTurn,
    NewtBonk, NewtLetGo,
    ItemBackfire, ItemPianoCrash, ItemEviction, ItemStraw, ItemUmbrella, ItemParachute,
    ItemRipCord, ItemSender, ItemSent, ItemCactus, ItemMoonboots, ItemSoup, ItemGlovePrint,
    HitFall

  Moment* = object
    ## Something short that its hero's proc draws until it is over.
    kind*: MomentKind
    by*, to*: MaybeUnit = Nobody
    team*: int8 = NoTeam
    nth*: int32
    thing*: Handle            ## the thing it belonged to
    voice*: Voice
    p*, dir*: Point
    h*, r*, amount*, seed*: float32
    born*, dur*: float32      ## set by `start`
    ribbons*: array[3, int32]

  RibbonPoint* = object
    p*: Vec3
    at*, way*: float32

  Ribbon* = object
    ## A brush stroke behind something that moves. It dries up by itself.
    id*: int32
    width*, life*, seed*, way*: float32
    color*, core*: Color
    points*: array[48, RibbonPoint]
    len*: int32

  Tremor* = object
    ## A wave through the floor's stones, for one frame.
    p*: Point
    dir*: Point = Point(x: 0, z: 1)
    half*: float32 = Pi
    front*, high*, wide*: float32

  Glow* = object
    ## Light on what is near, for one frame.
    at*: Vec3
    radius*, strength*: float32
    color*: Color

  Rank* {.pure.} = enum
    ## What lies over what on the ground.
    Under, Fill, Calm, Ours, Danger, Aim, Me

  Area* = object
    ## `w` as `Zone.width`: a ring's inner radius, a cone's half angle, a
    ## strip's half width.
    shape*: ZoneShape
    p*: Point
    dir*: Point = Forward
    r*, w*: float32
    notch*: float32           ## of a cone: how far its foot is cut in

  Hatch* = object
    ## How `fill` prints an area.
    ink*: Color
    wash*: Color = Umber
    lines*, tint*: float32    ## strength of the engraving and of the wash
    inner*: float32           ## `lines` inside `front`
    front*: float32           ## 0 to 1: how far the inner part reaches
    coast*, flash*: float32
    angle*: float32 = 0.62    ## of the lines, which `slide` moves
    slide*: float32
    rank*: Rank = Fill

  Line* = object
    ## How `edge` draws an outline.
    ink*: Color
    width*: float32
    least*: float32 = 2.4     ## width in pixels it never goes below
    dash*: float32
    on*: float32 = 0.62       ## share of a dash that is drawn
    dark*: float32 = 0.8      ## its own outline
    k*: float32 = 1
    rank*: Rank = Ours

  # What `brushes` draws

  HeadKind* {.pure.} = enum
    ## Shapes that are held for a frame, by pop.vert's numbers.
    Hoop = 6, Comet = 8, Bolt, Sun, Orb, Spit, Charge, Halo, Wave

  Held* = object
    ## A shape for one frame, like a `Burst` that doesn't end.
    kind*: HeadKind = HeadKind.Orb
    at*: Vec3
    r*: float32
    color*, second*: Color    ## black `second`: from `color`
    core*: Color = Cream
    side*: Color              ## its outline; black: from `color`
    dir*, up*: Vec3           ## as in `Burst`
    points*: float32          ## a shot's bounces; a hoop's points, 7 are usual
    start*: float32           ## a hoop's first radius, as a share of `r`
    stretch*: float32 = 1
    pull*: float32 = 0.5
    seed*, loud*: float32     ## `loud`: how thick the warning outline is
    heat*: float32 = 1        ## of a shot's head; 0 is pale
    grown*: float32           ## of a charge or a hoop, 0 to 1

  StrokeKind* {.pure.} = enum
    ## In stroke.vert's order.
    Brush, Flame, Beam, Slip, Wedge

  StrokeEnd* {.pure.} = enum
    ## How a piece ends, in stroke.vert's order.
    Start, Finish, Flat, Loud, TurnsIn, TurnsOut

  StrokeLook* = object
    kind*: StrokeKind
    width*: float32           ## from the middle to the edge
    life*: float32 = 1        ## seconds until a brush runs dry
    length*: float32          ## how far the stroke has come at its tip
    light*, shade*, deep*: Color
    core*: Color = Cream
    seed*: float32
    more*, much*: float32     ## flame: its length and heat; slip: speed, loudness
    ahead*: float32           ## how far the tip has gone beyond the last piece

  Stain* {.pure.} = enum
    ## In decal.frag's order.
    Scorch, Crack, Splat, Glow, Swirl, Petals, Glass, Ripple

  Spot* = object
    ## A stain on the ground.
    kind*: Stain
    p*: Point
    dir*: Point               ## without: any
    r*, dur*: float32
    color*: Color
    glow*: float32
    born*, seed*: float32     ## set by `stain`

  Runner* = object
    ## A ragged ring that runs outwards from `start` to `r`.
    p*: Point
    start*: float32 = 0.2
    r*, dur*: float32
    color*: Color
    width*: float32 = 0.16
    glow*: float32
    born*, seed*, teeth*: float32 ## set by `run`

  Ray* = object
    ## A beam that dries up within `dur`.
    a*, b*: Vec3
    width*, dur*: float32
    color*: Color
    born*, seed*, loud*: float32 ## set by `ray`

  Charge* = object
    ## It grows in a hero's hand, or `high` above their feet, while a cast winds up.
    dur*: float32
    r*: float32 = 0.75
    color*, second*: Color
    high*: float32
    born*: float32            ## set by `charge`

  FlightPoint* = object
    p*: Vec3
    at*, way*: float32

  Flight* = object
    ## How a shot has come: its corners and its tip, or each frame's place if it
    ## bends. `brushes.fly` keeps it.
    shot*: Handle
    isOn*, isBent*, isFlat*, hasCorner*: bool
    points*: array[24, FlightPoint]
    len*: range[0..24]
    look*: StrokeLook
    corner*, p*, dir*: Point
    born*, seenAt*, hitAt*, endedAt*: float32
    was*, bounces*, turns*, shed*, vivid*, loud*, speed*, size*: float32
    color*: Color

  Danger = object
    key: int32
    eta, k: float32
    turn: int32

  Taken = object
    p: Point
    size: float32

  Gone*[T] = object
    ## A thing of the match that has just ended.
    it*: T
    since*: float32

  Hole* = object
    ## A place where the floor is open for one frame: a disc, or with a `half`
    ## a trench from `start` to `finish` along `dir`.
    p*, dir*: Point
    r*: float32
    start*, finish*, half*: float32

  FloorDisc* = object
    ## A disc of the floor that Mira turns over, as gfx/floorturns has it.
    p*: Point
    r*, inner*, angle*: float32
    isOver*: bool
    color*: Color

  Paving* = object
    ## Where Digby bursts through: seven slabs around `p`, turned by `turn`,
    ## each swung up by its angle.
    p*: Point
    turn*: float32
    tilts*: array[7, float32]

  SignKind* {.pure.} = enum
    ## In pin.vert's order.
    Star, Drop, Wing, Flame, Root, Plus, Chevron, Eyes, Arrow, Shard, Shut, Stem

  Sign* = object
    ## A small drawing above somebody that faces the eye.
    kind*: SignKind
    at*: Vec3
    size*: float32            ## from the middle to the edge
    ink*, shade*: Color       ## black `shade`: from `ink`
    turn*: float32
    k*: float32 = 1           ## how far a root has grown, a flame's step, open eyes
    least*: float32           ## pixels it never gets smaller than
    wide*: float32 = 1        ## below 0 mirrors it
    pull*: float32 = 0.25     ## metres it is drawn nearer to the eye
    dx*, dy*: float32         ## moves it across the picture, in metres

  Sweep* = object
    ## How far an eclipse has spread over the light.
    isOn*: bool
    p*: Point
    r*: float32

  Frame* = object
    ## What this frame shows besides the rings, emptied by `begin`.
    areas*: array[Rank, List[128, Row6]]
    strokes*: List[512, Row7]
    prints*: array[Print, seq[Vec4]] ## up to `MostRows` each
    lost*: array[Print, int]  ## copies that found no room
    things*: List[256, Thing]
    holes*: List[48, Hole]
    discs*: List[4, FloorDisc]
    pavings*: List[8, Paving]
    sweep*: Sweep
    held*: List[140, Row6]
    stains*: List[64, Row4]
    tremors*: List[32, Tremor]
    glows*: List[64, Glow]

  Effects* = object
    seen*: Snapshot           ## the match at this moment
    now*, dt*, night*: float32
    ears*, drift*: Point      ## where the player is, and how they move
    focus*: Point             ## the middle of the picture
    eye*: Eye
    listens*: bool            ## the player stands on the ground
    calm*: float32            ## 0..1: nothing threatens while a core falls
    shook*: float32           ## what the camera has yet to shake
    chance*: Chance           ## its own, never the match's
    turn: int32
    bursts*: Ring[160, Row6]
    bits*: Ring[1024, Row5]
    lumps*: Ring[96, Lump]
    lights*: Ring[24, LightSpot]
    moments*: Ring[48, Moment]
    ribbons*: array[48, Ribbon]
    ribbonCount: int32
    goneWaves*: Ring[16, Gone[WaveSeen]]
    goneZones*: Ring[16, Gone[ZoneSeen]]
    goneShots*: Ring[16, Gone[ShotSeen]]
    goneTracks*: Ring[16, Gone[TrackSeen]]
    goneWalls*: Ring[MaxWalls, Gone[WallSeen]]
    goneProps*: Ring[16, Gone[UnitSeen]]
    hands*: array[MaxHeroes, Vec3] ## where heroes hold their casts, from the rig
    hasHand*: Bits            ## whose hands it knows in this frame
    balls*: array[MaxHeroes, Vec3] ## the middle of Khep's ball, the same way
    hasBall*: Bits
    suns*: array[4, SunKept]
    halley*: array[MaxHeroes, HalleyKept]
    moss*: array[MaxHeroes, MossKept]
    digby*: array[MaxHeroes, DigbyKept]
    khep*: array[MaxHeroes, KhepKept]
    laika*: array[MaxHeroes, LaikaKept]
    nox*: array[MaxHeroes, NoxKept]
    newt*: array[MaxHeroes, NewtKept]
    items*: ItemsKept
    hits*: HitsKept
    threats*: ThreatsKept
    moon*: MoonKept
    finale*: FinaleKept
    word*: List[8, Row4]      ## what a great blow shouts
    wordEnds*: float32
    spots*: Ring[64, Spot]
    runners*: Ring[24, Runner]
    rays*: Ring[24, Ray]
    charges*: array[MaxHeroes, Charge]
    flights*: array[MaxFlights, Flight]
    crowd: Ring[24, Taken]
    dangers: List[24, Danger]
    inks: array[128, Ink]     ## worked out already, by a hash of the colour
    inkKeys: array[128, uint32]
    frame*: Frame

const
  EndFor*: float32 = 0.16     ## how long an ended thing is drawn on
  MostRows = 4096             ## of one hero's shader in a frame
  Friend* = Color(0x4FD8FFFF)
  Foe* = Color(0xFF5A4EFF'u32)
  Neither* = Color(0xC9BFD6FF'u32)
  White* = Color(0xFFFFFFFF'u32)
  Cream* = Color(0xFFFBE6FF'u32)
  Dark* = Color(0x2A0F3AFF)   ## the outline of most effects
  Umber* = Color(0x1A0929FF)  ## the outline of marks
  Sand* = Color(0xF3E3C4FF'u32)
  Earth* = Color(0xE6CFA8FF'u32)
  Gold* = Color(0xFFC83AFF'u32)
  None* = Color(0)
  CrowdBudget: float32 = 12
  CrowdNear: float32 = 22
  UsualDur: array[BurstKind, float32] = [0.3, 0.2, 0.26, 0.6, 0.45, 0.42, 0.42, 0.5]
  MostSize: array[BurstKind, float32] = [2.1, 1.5, 9, 1.3, 1.7, 1.7, 3, 0.6]
  MostDur: array[BurstKind, float32] = [0.26, 0.2, 0.24, 0.55, 0.4, 0.34, 0.34, 0.45]
  OwnBit: array[BitKind, array[5, float32]] = [ # size, life, gravity, drag, spin
    [0.12, 0.5, 0.6, 1.5, 0], [0.075, 0.38, 0.9, 2.4, 0], [0.22, 0.6, 0.7, 1.8, 5],
    [0.42, 0.8, -0.1, 3, 0.5], [0.4, 0.4, 0, 2, 0], [0.2, 1.3, 0.35, 2.2, 3],
    [0.2, 0.9, 1, 0.8, 9], [0.2, 1.1, -0.25, 1.6, 0], [0.3, 0.45, -0.7, 2.5, 0],
    [0.3, 0.6, 0.05, 4, 0.6]]

# Small numbers and vectors

func at*(p: Point; h: float32 = 0): Vec3 = Vec3(x: p.x, y: h, z: p.z)
func ground*(v: Vec3): Point = Point(x: v.x, z: v.z)
func vec*(x, y, z, w: float32): Vec4 = Vec4(x: x, y: y, z: z, w: w)

func ink*(c: Color; w: float32): Vec4 =
  result = vec(c)
  result.w = w

func packed*(c: Color): float32 = float32(uint32(c) shr 8)
  ## As the shaders' `rgb24` reads it.

proc far*(a, b: Vec3): float32 = sqrt(dot(b - a, b - a))
func isNone*(a: Vec3): bool = a.x == 0 and a.y == 0 and a.z == 0
proc upright*(a: Vec3): Vec3 =
  ## `a` one long; straight up when it has no length.
  let l = sqrt(dot(a, a))
  result = if l < 1e-6: Vec3(x: 0, y: 1, z: 0) else: a * (1 / l)


# Rings

func add*[N: static int; T](ring: var Ring[N, T]; item: T; ends: float32) =
  ring.items[ring.next] = item
  ring.ends[ring.next] = ends
  ring.next = (ring.next + 1) mod N
  if ring.len < N: inc ring.len

func alive*[N: static int; T](ring: Ring[N, T]; now: float32): int =
  result = 0
  for i in 0..<ring.len:
    if now < ring.ends[i]: inc result

proc roll*(fx: var Effects): float32 = fx.chance.roll

# Colours

proc inkFor*(fx: var Effects; c: Color): Ink =
  let i = int((uint32(c) * 2654435761'u32) shr 25)
  if fx.inkKeys[i] != uint32(c):
    fx.inkKeys[i] = uint32(c)
    fx.inks[i] = inkOf(c)
  result = fx.inks[i]

func isFriend*(fx: Effects; team: int8): bool =
  if fx.seen.team == NoTeam: team == 0 else: team == fx.seen.team

func isFoe*(fx: Effects; team: int8): bool = team == NoTeam or not fx.isFriend(team)

func isMine*(fx: Effects; by: MaybeUnit): bool = by != Nobody and by == fx.seen.me

func teamOf*(fx: Effects; u: MaybeUnit): int8 =
  ## Who isn't known is a foe.
  if u != Nobody: fx.seen.units[u].team
  elif fx.seen.team == NoTeam: NoTeam
  else: 1 - fx.seen.team

func teamColor*(fx: Effects; team: int8): Color =
  if team == NoTeam: Neither elif fx.isFriend(team): Friend else: Foe

func ownerColor*(fx: Effects; u: MaybeUnit): Color = fx.teamColor(fx.teamOf(u))

func dangerColor*(fx: Effects; team: int8; by: MaybeUnit): Color =
  ## Red for foes, white for the player's own, blue for friends.
  if fx.isFoe(team): Foe elif fx.isMine(by): White else: Friend

proc sideInk*(fx: var Effects; team: int8; by: MaybeUnit): Ink =
  fx.inkFor(fx.dangerColor(team, by))

func seedOf*(handle: Handle): float32 =
  ## 0 to 1, the same as long as the thing lasts.
  fraction(float32(handle.generation) * 0.618 + float32(handle.index) * 0.377)

func heroAt*(fx: Effects; u: MaybeUnit): bool =
  ## Whether the player sees the hero `u` on the ground.
  u != Nobody and u < MaxHeroes and fx.seen.units[u].isSeen and
    fx.seen.units[u].alive and fx.seen.units[u].where == Ground

# How loud

func sizeFor*(loud: float32): float32 =
  result = 0.4 + 0.6 * loud
  if loud > 1: result = 1

func loudness*(fx: Effects; p: Point; by = Nobody; to = Nobody): float32 =
  if fx.isMine(to): result = 1
  elif fx.isMine(by): result = if to != Nobody: 0.9 else: 0.75
  else: result = 0.42 - 0.22 * smooth((distance(p, fx.ears) - 5) / 17)

func plainVoice*(fx: Effects; p: Point; by = Nobody; to = Nobody): Voice =
  ## Without a look at the crowd, for what is drawn each frame.
  let loud = fx.loudness(p, by, to)
  result = Voice(loud: loud, size: sizeFor(loud), room: 1)

func fixedVoice*(loud: float32): Voice = Voice(loud: loud, size: sizeFor(loud), room: 1)
  ## For what everybody follows, wherever it is.

proc voice*(fx: var Effects; p: Point; r, dur: float32; by = Nobody; to = Nobody): Voice =
  ## For a new effect about `r` wide. Quiet ones give way where much is shown
  ## already, or stay away.
  result = fx.plainVoice(p, by, to)
  let size = r * result.size
  if result.loud < 0.85:
    var full: float32 = 0
    for i in 0..<fx.crowd.len:
      if fx.now < fx.crowd.ends[i] and within(fx.crowd.items[i].p, p, CrowdNear):
        full += fx.crowd.items[i].size
    result.room = sqrt(unit((CrowdBudget * result.loud - full) / (size * size)))
    if result.room < 0.5: result.room = 0
  let taken = size * result.room
  add fx.crowd, Taken(p: p, size: taken * taken), fx.now + dur

func countFor(fx: var Effects; voice: Voice; count: int): int =
  if voice.room == 0: result = 0
  elif count < 4: result = if fx.chance.roll < voice.loud * 1.3: count else: 0
  else: result = max(1, int(float32(count) * (0.1 + 0.4 * voice.loud) + 0.5))

func keyOf*(kind: int; handle: Handle): int32 =
  ## Tells dangers apart; `kind` is 0 for waves, 1 for zones, 2 for shots.
  int32(kind) shl 24 or int32(handle.index) shl 16 or int32(handle.generation)

proc danger*(fx: var Effects; key: int32; eta: float32): float32 =
  ## How loud a threat that strikes in `eta` seconds is, or `Far` for one that
  ## misses: 1 for the two nearest, 0 for the others, eased between frames.
  let t = if fx.listens: eta else: Far
  var i = 0
  while i < fx.dangers.len and fx.dangers.items[i].key != key: inc i
  if i == fx.dangers.len:
    add fx.dangers, Danger(key: key, eta: t, k: -1, turn: fx.turn - 1)
    if i == fx.dangers.len: return 0
  var before = 0
  if t < Far:
    for j in 0..<fx.dangers.len:
      let eta = fx.dangers.items[j].eta
      if j != i and (eta < t or (eta == t and j < i)): inc before
  let isNear = t < Far and before < 2
  var k = fx.dangers.items[i].k
  if k < 0: k = if isNear: 1 else: 0
  elif fx.dangers.items[i].turn != fx.turn:
    k = unit(k + fx.dt * (if isNear: 12'f32 else: -5'f32))
  fx.dangers.items[i] = Danger(key: key, eta: t, k: k, turn: fx.turn)
  result = smooth(k)

func quiet*(fx: Effects; dist: float32): float32 =
  ## How visible the outline of a danger that isn't pressing stays.
  let away = if fx.listens: smooth((dist - 9) / 3) else: 0'f32
  result = 0.34 * (1 - fx.calm) * (1 - away)

# Start it and forget it

func dimmed(c: Color; r, g, b: float32): Color =
  ## Dust takes the colour of the night.
  func part(x: uint8; by: float32): uint8 {.nimcall.} =
    uint8(clamp(float32(x) * by + 0.5, 0, 255))
  result = rgb(part(c.r, r), part(c.g, g), part(c.b, b))

func usualPoints(kind: BurstKind): float32 =
  case kind
  of Pop: result = 11
  of Swoosh: result = 1.2
  of Crack: result = 5
  of Hoop: result = 7
  of Glint, Puff, Splat, Drop: result = 0

proc burst*(fx: var Effects; voice: Voice; b: Burst) =
  ## A drawn shape that pops up and vanishes.
  let much = max(1'f32, voice.loud)
  let reach = max(1'f32, b.start)
  var r = b.r
  if b.kind == Swoosh:
    if voice.loud <= 0.3: r = 0
  else:
    r *= min(1'f32, MostSize[b.kind] * much / (b.r * reach)) * voice.size * voice.room
    if fx.seen.me != Nobody and voice.loud < 1 and within(ground(b.at), fx.ears, 1.75):
      r = min(r, 1.05 / reach)
  if r <= 0: return
  let dur = min(if b.dur > 0: b.dur else: UsualDur[b.kind], MostDur[b.kind] * sqrt(much)) *
    (0.6 + 0.4 * min(1'f32, voice.loud))
  let ink = fx.inkFor(b.color)
  var light = ink.light
  var shade = if b.second == None: ink.shade else: b.second
  if b.kind == Puff:
    light = dimmed(light, 1 - fx.night * 0.24, 1 - fx.night * 0.288, 1 - fx.night * 0.104)
    shade = dimmed(shade, 1 - fx.night * 0.373, 1 - fx.night * 0.413, 1 - fx.night * 0.261)
  var x = b.dir
  var y = Vec3()
  if not isNone(b.up):
    let up = upright(b.up)
    if isNone(x): x = if abs(up.y) > 0.9: vec3(1, 0, 0) else: vec3(0, 1, 0)
    x = upright(x - up * dot(x, up))
    y = cross(up, x)
  add fx.bursts, [vec(b.at.x, b.at.y, b.at.z, fx.now + b.delay),
    vec(x.x, x.y, x.z, float32(ord(b.kind))), vec(y.x, y.y, y.z, floor(fx.roll * 1021)),
    vec(r, dur, 0, if b.points == 0: usualPoints(b.kind) else: b.points),
    vec(if b.kind == Hoop and b.start == 0: 0.15'f32 else: b.start, b.stretch, b.pull,
      b.go * r / b.r),
    vec(packed(light), packed(shade), packed(b.core),
      packed(if b.color == Friend or b.color == Foe: ink.deep else: Dark))], fx.now + b.delay + dur

proc spray*(fx: var Effects; voice: Voice; s: Spray) =
  ## Bits that fly off; the shader moves them.
  let own = OwnBit[s.kind]
  let first = fx.inkFor(s.color)
  let second = if s.second == None: first else: fx.inkFor(s.second)
  let size = (if s.size == 0: own[0] else: s.size) * (0.4 + 0.6 * voice.size)
  let life = (if s.life == 0: own[1] else: s.life) * voice.size
  let d = upright(s.dir)
  let side = upright(cross(d, if abs(d.y) > 0.9: vec3(1, 0, 0) else: vec3(0, 1, 0)))
  let up = cross(side, d)
  let count = fx.countFor(voice, s.count)
  for i in 0..<count:
    var fly: Vec3
    if isNone(s.dir):
      let a = (float32(i) + fx.roll) / float32(count) * Pi * 2
      let t = if s.at.y > 0.5: fx.roll * 1.5 - 0.5 else: fx.roll * 0.8
      let n = sqrt(max(0'f32, 1 - t * t))
      fly = vec3(cos(a) * n, t, sin(a) * n)
    else:
      let e = 1 - (1 - cos(s.spread)) * fx.roll
      let t = sqrt(max(0'f32, 1 - e * e))
      let a = fx.roll * Pi * 2
      fly = d * e + side * (cos(a) * t) + up * (sin(a) * t)
    fly = fly * (s.speed * (0.45 + 0.55 * fx.roll))
    fly.y += s.up * (0.5 + 0.6 * fx.roll)
    let big = size * (0.65 + 0.7 * fx.roll)
    let start = offset(ground(s.at), headingDir(fx.roll * Pi * 2), s.radius * sqrt(fx.roll))
    let lasts = life * (0.6 + 0.6 * fx.roll)
    let spin = own[4] * (if fx.roll < 0.5: -1'f32 else: 1'f32) * (0.6 + 0.8 * fx.roll)
    add fx.bits, [vec(start.x, s.at.y, start.z, fx.now), vec(fly.x, fly.y, fly.z, lasts),
      vec(big, big, own[2] * 7, own[3]),
      vec(float32(ord(s.kind)), floor(fx.roll * 4093), spin, if own[2] > 0: 1'f32 else: 0'f32),
      vec(packed(first.light), packed(first.shade), packed(second.light),
        packed(second.shade))], fx.now + lasts

proc thrown(leg: LumpLeg; low: float32; isLast: bool): LumpLeg =
  ## Where and how a lump goes on after it has hit the ground.
  let t = (leg.v.y + sqrt(leg.v.y * leg.v.y + 14 * max(0'f32, leg.p.y - low))) * (1'f32 / 7)
  result = LumpLeg(since: leg.since + t, turn: leg.turn + leg.spin * t,
    p: vec3(leg.p.x + leg.v.x * t, low, leg.p.z + leg.v.z * t))
  if not isLast:
    result.v = vec3(leg.v.x * 0.5, (7 * t - leg.v.y) * 0.34, leg.v.z * 0.5)
    result.spin = leg.spin * 0.55

proc throw*(fx: var Effects; voice: Voice; t: Throw) =
  let ink = fx.inkFor(t.color)
  let count = fx.countFor(voice, t.count)
  for n in 0..<count:
    let dir = headingDir((float32(n) + fx.roll) / float32(count) * Pi * 2)
    let big = fx.roll
    let size = t.size * voice.size * (0.55 + 0.8 * big * big)
    let low = size * 0.28
    let start = offset(t.p, dir, t.radius).at(max(low, 0.2))
    let v = (dir * (t.speed * (0.45 + 0.75 * fx.roll))).at(t.up * (0.6 + 0.6 * fx.roll))
    var lump = Lump(born: fx.now, size: size, rest: fx.roll * 6.3, light: ink.light,
      shade: ink.shade, axis: upright(vec3(fx.roll - 0.5, fx.roll * 0.6 - 0.3, fx.roll - 0.5)))
    lump.legs[0] = LumpLeg(p: start, v: v, spin: 3 + 6 * fx.roll)
    for i in 1..3: lump.legs[i] = thrown(lump.legs[i - 1], low, i == 3)
    add fx.lumps, lump, fx.now + lump.legs[3].since + 0.7 + 0.9 * fx.roll

proc light*(fx: var Effects; voice: Voice; at: Vec3; reach: float32; color: Color;
    power: float32 = 1; dur: float32 = 0.25) =
  ## A light that goes out by itself. Only what concerns the player shines.
  if voice.loud > 0.6:
    add fx.lights, LightSpot(at: at, born: fx.now, dur: dur, color: color, power: power *
      min(1'f32, voice.loud), reach: min(reach * 0.7, 4.2) * voice.size), fx.now + dur

proc shake*(fx: var Effects; strength: float32) = fx.shook = max(fx.shook, strength)

proc shake*(fx: var Effects; strength: float32; at: Point) =
  ## Less when `at` is far from the middle of the picture.
  shake fx, strength * max(0'f32, 1 - distance(at, fx.focus) / (8 + 30 * strength))

proc start*(fx: var Effects; m: Moment; dur: float32) =
  var one = m
  one.born = fx.now
  one.dur = dur
  add fx.moments, one, fx.now + dur

proc stop*(fx: var Effects; kind: MomentKind; by: MaybeUnit; to = Nobody) =
  ## Ends such moments of `by`, and only those at `to` if that is somebody.
  for i in 0..<fx.moments.len:
    if fx.moments.items[i].kind == kind and fx.moments.items[i].by == by and
        (to == Nobody or fx.moments.items[i].to == to): fx.moments.ends[i] = fx.now

# Strokes that follow something

proc ribbon*(fx: var Effects; voice: Voice; width, life: float32; color: Color;
    core = None): int32 =
  ## A new stroke, for `push`.
  inc fx.ribbonCount
  result = fx.ribbonCount
  fx.ribbons[int(result) mod len(fx.ribbons)] = Ribbon(id: result, width: width / 2 * voice.size,
    life: life * voice.size, color: color, core: core, seed: fx.roll * 97)

proc push*(fx: var Effects; id: int32; p: Vec3) =
  ## Leads the stroke on to `p`, each frame. Does nothing once another has its place.
  let i = int(id) mod len(fx.ribbons)
  if id == 0 or fx.ribbons[i].id != id: return
  var last = int(fx.ribbons[i].len) - 1
  if last > 0:
    # A step shorter than the stroke is wide is folded into the next one.
    let a = fx.ribbons[i].points[last - 1]
    let b = fx.ribbons[i].points[last]
    if far(b.p, a.p) < max(0.1'f32, fx.ribbons[i].width * 0.5) and b.at - a.at < 0.05:
      dec last
  var way: float32 = 0
  if last >= 0:
    way = fx.ribbons[i].points[last].way + far(fx.ribbons[i].points[last].p, p)
  if last == high(fx.ribbons[i].points):
    for j in 0..<last: fx.ribbons[i].points[j] = fx.ribbons[i].points[j + 1]
    dec last
  fx.ribbons[i].points[last + 1] = RibbonPoint(p: p, at: fx.now, way: way)
  fx.ribbons[i].len = int32(last + 2)
  fx.ribbons[i].way = way

proc drawRibbon*(fx: var Effects; i: int) =
  let life = fx.ribbons[i].life
  let count = int(fx.ribbons[i].len)
  var first = 0
  while first < count - 1 and fx.now - fx.ribbons[i].points[first + 1].at > life: inc first
  if count - first < 2 or fx.now - fx.ribbons[i].points[count - 1].at > life: return
  let ink = fx.inkFor(fx.ribbons[i].color)
  let core = if fx.ribbons[i].core == None: ink.light else: fx.ribbons[i].core
  let deep = if fx.ribbons[i].color == Friend or fx.ribbons[i].color == Foe: ink.deep else: Dark
  let how = vec(fx.ribbons[i].way, 0, 0, fx.ribbons[i].seed)
  let colors = vec(packed(ink.light), packed(ink.shade), packed(core), packed(deep))
  var before = Vec3()
  for j in first + 1..<count:
    let a = fx.ribbons[i].points[j - 1]
    let b = fx.ribbons[i].points[j]
    let along = b.p - a.p
    let into = upright(along) + before
    var next = upright(along)
    if j + 1 < count: next = next + upright(fx.ribbons[i].points[j + 1].p - b.p)
    before = upright(along)
    var ends: float32 = 0     # stroke.vert's flags: 1 for the start, 2 for the tip
    if j == first + 1: ends += 1
    if j == count - 1: ends += 2
    add fx.frame.strokes, [vec(a.p.x, a.p.y, a.p.z, a.way), vec(b.p.x, b.p.y, b.p.z, b.way),
      vec(into.x, into.y, into.z, fx.now - a.at), vec(next.x, next.y, next.z, fx.now - b.at),
      vec(fx.ribbons[i].width, 0, life, ends), how, colors]

# For this frame only

proc glow*(fx: var Effects; at: Vec3; radius: float32; color: Color; strength: float32 = 1) =
  add fx.frame.glows, Glow(at: at, radius: radius, color: color, strength: strength)

proc tremor*(fx: var Effects; t: Tremor) =
  if t.high >= 0.01 and t.front > 0: add fx.frame.tremors, t

proc reserve*(fx: var Effects) =
  ## Room for as many copies as there may be, so that play allocates nothing.
  for print in Print: fx.frame.prints[print] = newSeqOfCap[Vec4](MostRows)

proc print*[N: static int](fx: var Effects; print: Print; rows: array[N, Vec4]) =
  ## One copy of a hero's own shader. Left out when there are too many.
  if len(fx.frame.prints[print]) + N <= MostRows:
    for i in 0..<N: add fx.frame.prints[print], rows[i]
  else: inc fx.frame.lost[print]

proc show*(fx: var Effects; thing: Thing) = add fx.frame.things, thing

proc open*(fx: var Effects; hole: Hole) = add fx.frame.holes, hole
  ## Leaves a piece of the floor out; what is drawn on the ground lies over it.

proc handOf*(fx: Effects; u: MaybeUnit): Vec3 =
  ## Where a hero in sight holds what they cast.
  if u in fx.hasHand: result = fx.hands[u]
  else:
    let p = fx.seen.units[u].p
    let face = fx.seen.units[u].face
    result = vec3(p.x + face.x * 0.35 - face.z * 0.8, fx.seen.units[u].h + 1.25,
      p.z + face.z * 0.35 + face.x * 0.8)

proc fill*(fx: var Effects; a: Area; h: Hatch) =
  add fx.frame.areas[h.rank], [vec(a.p.x, a.p.z, a.dir.x, a.dir.z), vec(a.r, a.w,
    if a.notch > 0: -a.notch else: h.flash, 1),
    ink(h.ink, 1), ink(h.wash, 0), vec(h.lines, h.inner, h.front, float32(ord(a.shape))),
    vec(h.tint, h.slide, h.coast, h.angle)]

proc edge*(fx: var Effects; a: Area; l: Line) =
  if l.width <= 0 or l.k <= 0.004: return
  var dash = l.dash
  if dash > 0 and a.shape in {ZoneShape.Circle, Ring}:
    let around = Pi * 2 * a.r
    dash = around / max(1'f32, floor(around / dash + 0.5))
  add fx.frame.areas[l.rank], [vec(a.p.x, a.p.z, a.dir.x, a.dir.z), vec(a.r, a.w, -a.notch, 0),
    ink(l.ink, l.k), ink(Umber, 0), vec(l.width, l.least, 0, float32(ord(a.shape)) + 8),
    vec(dash, 0, l.dark, l.on)]

# Dangers on the ground

func areaOf*(zone: ZoneSeen): Area =
  Area(shape: zone.shape, p: zone.p, dir: zone.dir, r: zone.r, w: zone.width)

func fillOf*(zone: ZoneSeen): float32 =
  ## How near the strike is, 0 to 1.
  if zone.delay > 0: unit(1 - zone.wait / zone.delay) else: 1

func gap*(a: Area; p: Point): float32 =
  ## How far `p` is outside, negative inside.
  let at = relative(a.p, a.dir, p)
  let far = distance(a.p, p)
  result = case a.shape
    of Circle: far - a.r
    of Ring: max(far - a.r, a.w - far)
    of Strip: max(abs(at.side) - a.w, abs(at.along - a.r / 2) - a.r / 2)
    of Cone: max(far - a.r, abs(at.side) * cos(a.w) - at.along * sin(a.w))

func timeInside*(fx: Effects; a: Area; least: float32): float32 =
  ## When the player walks into it, `Far` if not within 0.8 s.
  result = Far
  for i in countdown(4, 0):
    let t = float32(i) * 0.2
    if a.gap(offset(fx.ears, fx.drift, t)) < 0.72: result = max(t, least)

func timeUntil*(fx: Effects; wave: WaveSeen): float32 =
  ## Seconds until the wave reaches the player, `Far` if it won't.
  let far = distance(wave.p, fx.ears)
  result = Far
  if not wave.canHit or wave.front > far + 1 or far > wave.reach + 1: return
  if wave.half < 3.1 and far > 1 and
      abs(turnAngle(wave.dir, fx.ears - wave.p)) > wave.half + 0.9 / far: return
  result = wave.wait + max(0'f32, far - wave.front) / wave.speed

proc pressing*(fx: var Effects; wave: WaveSeen; gone: float32): float32 =
  ## How sure an enemy's wave hits the player, 0 to 1. Call it once a frame.
  if fx.isFoe(wave.team):
    result = fx.danger(keyOf(0, wave.handle), if gone > 0: Far else: fx.timeUntil(wave))
  else: result = 0

proc pressing*(fx: var Effects; shot: ShotSeen; gone: float32): float32 =
  ## The same for a shot that flies straight on.
  let at = relative(shot.p, shot.dir, fx.ears)
  let hits = gone == 0 and at.along > -1 and abs(at.side) < shot.r + 0.95
  if fx.isFoe(shot.team):
    result = fx.danger(keyOf(2, shot.handle),
      if hits: max(0'f32, at.along) / shot.speed else: Far)
  else: result = 0

proc outline*(fx: var Effects; wave: WaveSeen; k: float32) =
  ## The thin edge of an enemy's wave that isn't pressing.
  let front = wave.front + wave.thick / 2
  edge fx, Area(shape: if wave.half > 3.1: Circle else: Cone, p: wave.p,
    dir: wave.dir, r: front, w: wave.half), Line(ink: Foe, width: 0.03, least: 1.6, dark: 0.3,
    rank: Danger, k: k * fx.quiet(abs(distance(fx.ears, wave.p) - wave.front)))

func passes*(fx: Effects; wave: WaveSeen): bool =
  ## Whether it reaches the player in this frame.
  let far = distance(wave.p, fx.ears) - 1
  result = wave.front > far and wave.front - wave.speed * fx.dt <= far

proc warn*(fx: var Effects; zone: ZoneSeen; gone: float32): float32 {.discardable.} =
  ## The usual mark of a zone that is about to strike: hatched red from foes, an
  ## outline from friends. Says how loud it is.
  let area = areaOf(zone)
  let fill = fillOf(zone)
  let left = 1 - gone
  let first = 1 + 1.1 * exp((zone.wait - zone.delay) * 16)
  let dash: float32 = if gone > 0: 0.55 else: 0
  let on = if gone > 0: left * left else: 0.62'f32
  let far = area.gap(fx.ears)
  if fx.isFoe(zone.team):
    let ink = fx.inkFor(Foe)
    result = fx.danger(keyOf(1, zone.handle), if gone > 0: Far
      else: fx.timeInside(area, max(0'f32, zone.wait)))
    let near = smooth((1.3 - far) / 0.8)
    let wide = if zone.shape == Strip: zone.width else: zone.r
    let much = left * result * (1 - 0.3 * smooth((wide - 3) / 3))
    let struck = if zone.wait <= 0: exp(zone.wait * 11) * result else: 0'f32
    let soon = if fill < 1: unit(1 - zone.wait / 0.4) else: 0'f32
    let press = soon * soon * result
    if much > 0.01:
      let lines = 0.44 * much
      fill fx, area, Hatch(ink: ink.light, wash: ink.shade, lines: lines,
        coast: min(1.2'f32, wide * 0.5), tint: 0.13 * near * much + 0.22 * press * left,
        inner: if fill >= 1: lines else: 0.6 * press * left,
        front: if fill >= 1: 0'f32 else: max(0.001'f32, fill))
      if struck > 0.03:
        fill fx, area, Hatch(ink: ink.light, lines: 0.7 * struck * left,
          inner: 0.7 * struck * left, flash: 0.7 * struck)
    edge fx, area, Line(ink: Foe, dash: dash, on: on, rank: Danger, dark: 0.3 + 0.5 * result,
      width: (0.03 + 0.045 * result + 0.03 * max(near * result, press)) * first * left,
      least: 1.6 + 1.8 * result + near * result, k: blend(fx.quiet(far), 1, result))
  else:
    result = fx.loudness(zone.p, zone.by)
    let isOwn = result > 0.7
    var line = Line(ink: fx.dangerColor(zone.team, zone.by), dash: dash, on: on)
    if isOwn:
      line.width = 0.05 * first * left
      line.k = if fill < 1: 1'f32 else: 0.4'f32
    else:
      line.width = 0.032 * first * left
      line.least = 1.5
      line.k = 0.24
      line.dark = 0.3
      line.rank = Calm
    edge fx, area, line
    if isOwn and fill > 0 and fill < 1 and zone.shape in {ZoneShape.Circle, Cone}:
      var inner = area
      inner.r *= fill
      line.width = 0.02 * left
      line.least = 1.7
      line.dark = 0.5
      edge fx, inner, line

# Frames

proc begin*(fx: var Effects; now, dt: float32) =
  ## Starts a frame, once `seen`, `focus`, `eye` and `night` are this frame's.
  fx.now = now
  fx.dt = dt
  inc fx.turn
  let me = fx.seen.me
  fx.listens = fx.heroAt(me) and fx.seen.moon.phase notin {MoonPhase.Slam, Back}
  fx.ears = fx.focus
  fx.drift = Point()
  if fx.heroAt(me):
    fx.ears = fx.seen.units[me].p
    if fx.seen.units[me].v.length < 12: fx.drift = fx.seen.units[me].v
  fx.calm = unit(fx.calm + dt * (if fx.seen.moon.phase == Slam: 5'f32 else: -5'f32))
  for i in countdown(fx.dangers.len - 1, 0):
    if fx.dangers.items[i].turn < fx.turn - 1: remove fx.dangers, i
  for rank in Rank: fx.frame.areas[rank].len = 0
  fx.frame.strokes.len = 0
  for print in Print: shrink fx.frame.prints[print], 0
  fx.frame.things.len = 0
  fx.frame.holes.len = 0
  fx.frame.discs.len = 0
  fx.frame.pavings.len = 0
  fx.frame.sweep = Sweep()
  fx.frame.held.len = 0
  fx.frame.stains.len = 0
  fx.frame.tremors.len = 0
  fx.frame.glows.len = 0
  fx.shook = 0

func lasting*(fx: Effects): int =
  ## How much is alive in all rings.
  result = fx.bursts.alive(fx.now) + fx.bits.alive(fx.now) + fx.lumps.alive(fx.now) +
    fx.lights.alive(fx.now) + fx.moments.alive(fx.now) + fx.goneWaves.alive(fx.now) +
    fx.goneZones.alive(fx.now) + fx.goneShots.alive(fx.now) + fx.goneTracks.alive(fx.now) +
    fx.goneWalls.alive(fx.now) + fx.goneProps.alive(fx.now) + fx.spots.alive(fx.now) +
    fx.runners.alive(fx.now) + fx.rays.alive(fx.now)
  for i in 0..high(fx.flights):
    if fx.flights[i].isOn: inc result
