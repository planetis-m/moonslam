## The numbers of the rules, and the names that only they use: tuning, items and
## heroes. Numbers that only one hero or item uses stand at the top of its own
## module, the words the player reads in `texts`.
##
## Distances are in meters, times in ticks. Shares like 0.35 mean 35 %.

import ../core/[kinds, points, ticks]

export kinds

const
  MaxHeroes* = 6
  MaxUnits* = 64
  ItemSlots* = 5
  HandSize* = 3               ## cards to choose from

  # Where each unit sits in `World.units`. Heroes are 0..5.
  MoonPlace*: UnitId = 6
  FirstBuilding*: UnitId = 7  ## of a team: its core, then two lighthouses
  BuildingsEach*: UnitId = 3
  CrabPlace*: UnitId = 13
  FirstProp*: UnitId = 14
  MaxProps* = MaxUnits - FirstProp

  # How much else the world holds
  MaxShots* = 64
  MaxZones* = 64
  MaxWaves* = 32
  MaxWalls* = 40              ## two hedges can take 34
  MaxTracks* = 128
  MaxLights* = 64
  MaxHits* = 256              ## a tick
  MaxEvents* = 128            ## a tick

  NoTeam*: int8 = 2           ## the moon's and a free crab's
  Never*: int32 = -36000      ## a moment long before the match

  # The day
  FirstSkyFor* = ticks(8)     ## in the sky before the first landing and at dawn, at most
  SoonFor* = ticks(0.3)       ## until they fall, once all cards are taken
  GroundFor* = ticks(28)      ## from the landing until the moon is announced, at most
  DawnAfter* = ticks(1.1)     ## the slam
  CalmAfter* = ticks(3)       ## without a hit a hero starts to heal
  CalmHeal*: float32 = 0.12   ## of all health, a second

  # Sight
  SightLit*: float32 = 22     ## how far off somebody in the light is seen
  SightDark*: float32 = 11    ## somebody in the dark
  SightEyes*: float32 = 18    ## only the eyes of a hero in the dark
  SightClose*: float32 = 4.5  ## somebody invisible, or in grass where the viewer isn't
  SightEclipse*: float32 = 8  ## in place of `SightDark` in an enemy's eclipse
  SightShot*: float32 = 7     ## an enemy so near to a bank shot of ours is seen
  MoonLight*: float32 = 11    ## how far it lights the night, like the next two
  LighthouseLight*: float32 = 14
  CoreLight*: float32 = 16
  RevealFor* = ticks(1)       ## after an attack
  LookEvery*: int32 = 4       ## ticks between two looks at who sees whom

  # Landing from the sky
  LandingFor* = ticks(1.2)
  LandingRadius*: float32 = 4
  LandingDamage*: float32 = 110
  LandingAirFor* = ticks(0.5)
  LandingFromCore*: float32 = 14 ## nobody lands closer to the enemy's

  # Thrown and held
  AirLongest* = ticks(0.7)
  AirPause* = ticks(3)        ## before the next throw
  AirGravity*: float32 = 44
  HoldLongest* = ticks(0.7)

  # The hop
  HopFor* = ticks(0.5)
  HopAgainAfter* = ticks(1)
  HopEarly* = ticks(0.5)      ## a wave that arrives within this time can be hopped
  ClearFor* = ticks(0.5)

  # Bank shots
  BankSpeed*: float32 = 26
  BankRange*: float32 = 100
  BankBounces*: int32 = 4
  BankPerBounce*: float32 = 0.2 ## share of damage that a bounce adds
  BankMost*: float32 = 0.6    ## that all bounces add
  BankPad*: float32 = 0.35    ## how thick a shot is where it meets walls

  # Slower while attacking
  SwingShare*: float32 = 0.6  ## the part of the time between two attacks that is slower
  SwingWalk*: float32 = 0.7   ## share of speed then
  CastWalk: float32 = 0.4     ## the same in a windup, if the ability has no `walk`

  # The crab and its rope
  HaulSpeed*: float32 = 0.8   ## meters a second
  HaulReach*: float32 = 8     ## how far past the middle it hauls
  HaulThere*: float32 = 0.5   ## seconds from there until the moon is announced
  CrabHp*: float32 = 3400
  CrabRadius*: float32 = 1.9
  CrabCalmAfter* = ticks(4)   ## without a hit it starts to heal
  CrabHeal*: float32 = 0.1    ## of all health, a second
  CrabCross*: float32 = 5     ## seconds that it faces whoever hurt it
  CrabHurtBy*: array[MaxHeroes, float32] = [3.2, 2.1, 1.5, 1.05, 0.85, 0.75]
    ## what counts of a hit when 1, 2, ... heroes are at it
    ## Together that is 3.2, 4.2, 4.5, 4.2, 4.25, 4.5: from two on, more heroes hardly
    ## beat it faster.
  CrabTogether* = ticks(2)    ## heroes whose hits are no further apart are at it together
  CrabFreshFor* = ticks(4)    ## after it has changed sides
  CrabKeeps*: float32 = 0.25  ## share of health that it keeps for that long

  # Crowding
  CrowdNear*: float32 = 0.94  ## share of both radii at which heroes push
  CrowdSoft*: float32 = 3.5   ## speed for each meter of overlap
  CrowdMost*: float32 = 1.3   ## speed at most
  CrowdHard*: float32 = 16    ## `CrowdSoft` of the crab
  CrowdRock*: float32 = 9     ## `CrowdMost` of the crab

  # Vents and holes
  VentRadius*: float32 = 1.4
  VentFor* = ticks(1.25)
  VentPeak*: float32 = 7
  VentAgainAfter* = ticks(1.2) ## after the landing
  HoleRadius*: float32 = 1.5
  HoleFor* = ticks(0.45)
  HoleDepth*: float32 = 7

  # Buildings
  LighthouseRadius*: float32 = 1.5
  CoreRadius*: float32 = 3.2
  CoreWindows*: int32 = 3

  # The moon
  MoonHeight*: float32 = 80   ## while it is up
  MoonWarnFor* = ticks(8)     ## announced, but still up
  MoonDropFor* = ticks(1.4)
  MoonSlamFor* = ticks(2.2)
  MoonBackFor* = ticks(2.4)   ## on its way up again
  MoonPatience* = ticks(45)   ## of play, until it is fed up and marches to a core
  DayFor*: int32 = LandingFor + GroundFor + MoonWarnFor
  MoonMarch*: float32 = 15    ## its speed then
  MoonNudge*: float32 = 1.2   ## a kick by one comet of Halley's shower
  MoonTap*: float32 = 0.5     ## a basic attack's, for each second between two of them
  KickAbility*: float32 = 6.5 ## speed that a kick adds to a moon at rest
  KickUltimate*: float32 = 12
  MoonWeight*: float32 = 16   ## at this speed a kick the same way adds nothing
  MoonHelp*: float32 = 0.35   ## how far a blow is turned toward the enemy's core
  MoonSave*: float32 = 18     ## meters from a core within which turning it back is a save
  MoonWalk*: float32 = 3.4    ## the fastest that Khep rolls it by walking
  MoonLooseFor* = ticks(3)    ## after a kick an enemy Khep can't roll it
  MoonFlipGap*: float32 = 44  ## Mira drops it no closer to the enemy's core
  MoonNapFor* = ticks(4)      ## after a flip, without a slope
  MoonFollow*: float32 = 0.35 ## how far a shot's blow is turned along its way
  MoonAtop*: float32 = 1.1    ## a blow from so near its middle sends it straight on
  MoonTop*: float32 = 22      ## the fastest a kick can make it
  MoonGlide*: float32 = 0.95  ## seconds in which it slows to 37 %; `GlideTick` in
                              ## `moon` is worked out from this by hand
  MoonDrag*: float32 = 0.5    ## speed it loses a second besides
  MoonBounce*: float32 = 0.82 ## share of speed left after a wall
  MoonLead*: float32 = 5      ## speed it gains a second toward the middle strip
  MoonDangerous*: float32 = 4 ## the speed from which it hurts
  MoonHurt*: float32 = 40     ## damage, to which each meter a second adds:
  MoonHurtPerSpeed*: float32 = 6
  MoonAirFor* = ticks(0.6)
  MoonDropRadius*: float32 = 4.5
  MoonDropDamage*: float32 = 60
  MoonPart*: float32 = 0.3    ## share of a team's work that makes a helper in a slam
  MoonLeast*: float32 = 1.5   ## and the least, in meters

  # The slope that grows under a rolling moon, as the speed it settles at
  SlopeStart*: float32 = 1.2  ## when the moon has landed
  SlopeFar*: float32 = 0.1    ## more for each meter from the middle
  SlopeGrow*: float32 = 0.04  ## more for each second
  SlopeMost*: float32 = 6
  SlopeStill*: float32 = 0.4  ## so near the middle there is none

type
  HeroId* = range[0..MaxHeroes - 1] ## the `UnitId` of a hero

  # Places in the pools of `World`
  PropId* = range[0..MaxProps - 1]
  ShotId* = range[0..MaxShots - 1]
  ZoneId* = range[0..MaxZones - 1]
  WaveId* = range[0..MaxWaves - 1]
  WallId* = range[0..MaxWalls - 1]
  TrackId* = range[0..MaxTracks - 1]

  CardKind* {.pure.} = enum
    Attack, Guard, Trick

  Role* {.pure.} = enum
    Tank, Bruiser, Mage, Marksman, Controller, Assassin, Support, Skirmisher

  Slot* {.pure.} = enum
    Basic, Q, Space, R

  UnitKind* {.pure.} = enum
    HeroUnit, MoonUnit, LighthouseUnit, CoreUnit, CrabUnit, PropUnit

  BuffKind* {.pure.} = enum
    ## Of one kind a unit has one from each hero.
    Stunned, Rooted, Slowed, Echoed, SpedUp, Shown, Pricked, Slipstream, BallFire,
    HalleyShower, MossSpin, DigbyDig, DigbyTrip, KhepFlat, KhepGlow, KhepRide, KhepRoll,
    LaikaCharge, LaikaHome, LaikaJet, NoxHidden, NoxMark, MiraBack, MiraFlip,
    NewtFall, NewtFloat, NewtOver,
    CardboardLooks, TrailBurn, ParachuteFloat, SkatesLit, UmbrellaOpen

  ShieldKind* {.pure.} = enum
    Plain, KhepSun

  MotionKind* {.pure.} = enum
    ## A unit is in flight unless it is `Free`. `Carried` ones are moved by
    ## somebody else's rules until those let go.
    Free, Leap, Dash, Knock, Vent, Fall, Tunnel, Carried

  Landing* {.pure.} = enum
    ## What happens where a flight ends.
    Nothing, FromSky, IntoHole, ThumpFlop, DigbyTrip, NoxPounce

  Again* {.pure.} = enum
    ## What a key does when it is pressed a second time.
    Nothing, HalleyBend, HalleyJumpOff, DigbyRise, KhepCallBack, KhepHopOff, MiraTradeBack,
    NewtLight

  Cut* {.pure.} = enum
    ## What stops whatever a hero is doing.
    Held, Felled, Dawn

  HurtKind* {.pure.} = enum
    Arena, Basic, Ability, Item

  Cause* {.pure.} = enum
    ## What did it, if not the key of `Hit.origin`. The news name it, and Mira's
    ## tabs keep hits apart by it.
    Unnamed, ByMoon, ByHotTrail, ByPiano, ByEviction, ByCactus, BySkates, ByLanding

  ShotKind* {.pure.} = enum
    HalleyBolt, HalleyComet, ThumpRipple, MossAcorn, MossSeed, DigbyBit, KhepBall,
    LaikaRay, NoxCrescent, MiraBolt, MiraShard, NewtPellet, NewtApple

  ShotFate* {.pure.} = enum
    AtWall, Struck, OutOfRange, Gone, Home

  ZoneKind* {.pure.} = enum
    CoreLanding, CoreShadow, CoreHole, ThumpFlop, MossFlower, DigbyUp, DigbyGrab, KhepSun,
    LaikaCrash, NoxPounce, MiraFlip, NewtBoom, NewtLetGo, NewtFall, ItemPiano,
    ItemParachuteSpot

  WaveKind* {.pure.} = enum
    ThumpBass, ThumpRing, ThumpFlop, ThumpTour

  TrackKind* {.pure.} = enum
    HalleyTrail, DigbyRidge, LaikaScorch, ItemHotTrail

  WallKind* {.pure.} = enum
    MossHedge

  PropKind* {.pure.} = enum
    DigbyBeam, KhepBall, KhepStar, LaikaSputnik, LaikaEcho, MiraSelf, ItemCardboard

  LightKind* {.pure.} = enum
    Loose, Sun, Sputnik

  ZoneShape* {.pure.} = enum
    ## A zone's area. `Zone.width` is the inner radius of a ring, the half angle
    ## of a cone and the half width of a strip.
    Circle, Cone, Strip, Ring

  Affects* {.pure.} = enum
    Enemies, Allies, Everyone

  Act* {.pure.} = enum
    ## What a body does. The rig has a `Move` for each.
    Idle, Attack, CastQ, CastSpace, CastR, AgainQ, AgainSpace, AgainR, Land, Win, Lose

  Sight* {.pure.} = enum
    ## How a team sees a unit: `Eyes` is only a pair of eyes in the dark.
    Unseen, Eyes, Seen

  EventKind* {.pure.} = enum
    FxShown, UnitHit, HitBlocked, Healed, ShotBanked, ShotBounced, ShotEnded, CastRefused,
    CastStopped, HasCast, Attacked, Airborne, Teleported, WaveCleared, Hopped, HeroFalling,
    HeroKilled, CardTaken, RopeTaken, CrabsTurned, MoonSoon, MoonTurned, MoonHit, MoonFlipped,
    MoonThudded, MoonFedUp, GoalSaved, Squeezed, PostRung, CoreSlammed, DawnBroke,
    MatchOver

  EventMark* {.pure.} = enum
    Dot, Shielded, Banked, OffMoon, Repeated, Awake

  Fx* {.pure.} = enum
    ## Effects that are over by themselves. What shots, zones, waves, tracks and
    ## props look like follows from their kinds.
    CoreFallIn, CoreImpact, CoreMoonDrop, CorePopOut, CoreReturn, CoreSlam, CoreVent,
    HalleyBend, HalleyDash, HalleyMount, HalleyShower,
    ThumpDunk, ThumpFist, ThumpLand,
    MossAlarm, MossBloom, MossBonk, MossBramble, MossHedge, MossMend, MossSave, MossSpin,
    MossTrample,
    DigbyBurst, DigbyDive, DigbyDrill, DigbyJab, DigbyOut, DigbyPop,
    KhepBump, KhepBurst, KhepFlat, KhepGrow, KhepIgnite, KhepKick, KhepMerge, KhepMount,
    KhepOff, KhepShove, KhepTurn,
    LaikaBoom, LaikaFetch, LaikaJet, LaikaLaunch, LaikaTow, LaikaZap,
    NoxClaw, NoxEclipse, NoxLand, NoxMark,
    MiraCrack, MiraGlide, MiraShatter, MiraSwap, MiraTurn,
    NewtBonk, NewtBurst, NewtFloat, NewtLand, NewtSlam,
    ItemBackfire, ItemCactus, ItemCardboard, ItemCardboardGone, ItemDoubleTap,
    ItemDoubleTapHit, ItemEviction, ItemLeadBoots, ItemMoonboots, ItemParachute,
    ItemPianoCrash, ItemSender, ItemSkatesBump, ItemSoup, ItemStraw, ItemSuperball,
    ItemUmbrella

  Aiming* {.pure.} = enum
    Myself, Line, Circle, Cone

  Reach* {.pure.} = enum
    ## How far a line goes: `range`, until a bank shot ends, or to the edge.
    Fixed, Bank, Edge

  Damage* = object
    ## `ratio` of the hero's power comes on top.
    base*, ratio*: float32

  Mods* = object
    ## What items and heroes add to a hero's numbers. `speed` is a share, and
    ## `space` how much further SPACE goes.
    power*, maxHp*, armor*, haste*, speed*, lifesteal*, range*, size*, space*: float32

  Stats* = object
    ## A unit's numbers once everything is added.
    power*, armor*, haste*, speed*, lifesteal*, range*: float32
    maxHp*, size*, space*: float32 = 1
    interval*: int32 = 60     ## between basic attacks

  AbilityDef* = object
    damage*: Damage
    cooldown*, windup*, recover*: int32
    walk*: float32 = CastWalk ## share of speed during the windup
    aiming*: Aiming
    reach*: Reach
    range*, radius*, width*: float32
    half*: float32            ## angle of a cone
    speed*: float32           ## of what flies, for the aiming picture
    later*: int32             ## until it strikes
    under*, across*: bool     ## a line below the walls, or across the aim

  BasicAttack* = object
    ## A basic attack: a melee arc, or a shot.
    isMelee*: bool
    shot*: ShotKind
    windup*: int32
    half*: float32 = degrees(60) ## angle of the arc
    speed*: float32 = 32
    width*: float32 = 0.45

  HeroDef* = object
    ## Numbers as they are at the one level the game has.
    role*: Role
    color*: uint32            ## 0xRRGGBB
    hp*, power*, armor*, speed*, range*: float32
    radius*: float32 = 0.9
    interval*: int32
    attack*: BasicAttack
    abilities*: array[Slot, AbilityDef] ## `Basic` has none; see `attack`
    build*: array[4, ItemKind] ## what bots want, best first

  ItemDef* = object
    card*: CardKind
    rest*: int32              ## after it has worked
    mods*: Mods

const
  Items*: array[ItemKind, ItemDef] = [
    Backfire: ItemDef(card: Attack, mods: Mods(power: 22, haste: 15)),
    Superball: ItemDef(card: Attack, mods: Mods(power: 22)),
    HotTrail: ItemDef(card: Attack, mods: Mods(power: 20, maxHp: 150)),
    Piano: ItemDef(card: Attack, rest: ticks(6), mods: Mods(power: 26, haste: 12)),
    DoubleTap: ItemDef(card: Attack, mods: Mods(power: 28, haste: 12)),
    Eviction: ItemDef(card: Attack, mods: Mods(power: 26)),
    Straw: ItemDef(card: Attack, mods: Mods(power: 25)),
    Sender: ItemDef(card: Guard, rest: ticks(8), mods: Mods(armor: 25, maxHp: 220)),
    Umbrella: ItemDef(card: Guard, rest: ticks(18), mods: Mods(maxHp: 250)),
    Cactus: ItemDef(card: Guard, mods: Mods(armor: 35)),
    Parachute: ItemDef(card: Guard, rest: ticks(600), mods: Mods(maxHp: 420, armor: 20)),
    LeadBoots: ItemDef(card: Guard, mods: Mods(armor: 20)),
    BigLunch: ItemDef(card: Guard, mods: Mods(maxHp: 550, size: 0.2)),
    Moonboots: ItemDef(card: Trick, mods: Mods(speed: 0.1, space: 0.3)),
    Skates: ItemDef(card: Trick, mods: Mods(speed: 0.06, power: 18)),
    Cardboard: ItemDef(card: Trick, rest: ticks(15), mods: Mods(maxHp: 100, haste: 10)),
    Glove: ItemDef(card: Trick, mods: Mods(maxHp: 170)),
    Soup: ItemDef(card: Trick, rest: ticks(25), mods: Mods(maxHp: 120, haste: 10))]

  Heroes*: array[HeroKind, HeroDef] = [
    Halley: HeroDef(role: Marksman, color: 0xffd23f,
      hp: 992, power: 86.2, armor: 27.4, speed: 6, range: 10.5, interval: ticks(0.92),
      attack: BasicAttack(shot: HalleyBolt, windup: ticks(0.13), speed: 28, width: 0.4),
      abilities: [AbilityDef(cooldown: 0),
        AbilityDef(damage: Damage(base: 128, ratio: 0.8), cooldown: ticks(6), windup: ticks(0.16),
          recover: ticks(0.1), walk: 0.6, aiming: Line, reach: Bank, width: 1.3),
        AbilityDef(cooldown: ticks(14), aiming: Line, range: 7, width: 1),
        AbilityDef(cooldown: ticks(40), windup: ticks(0.3), walk: 0.7, radius: 2)],
      build: [Straw, Superball, Backfire, Moonboots]),
    Thump: HeroDef(role: Tank, color: 0xf0d2a0,
      hp: 1288, power: 90.8, armor: 49.2, speed: 5.7, range: 2.7, radius: 1.05,
      interval: ticks(1.22),
      attack: BasicAttack(isMelee: true, windup: ticks(0.2), half: degrees(70)),
      abilities: [AbilityDef(cooldown: 0),
        AbilityDef(damage: Damage(base: 134.4, ratio: 0.65), cooldown: ticks(11),
          windup: ticks(0.28), recover: ticks(0.12), walk: 0.3, aiming: Line, reach: Bank,
          width: 3, speed: 19),
        AbilityDef(damage: Damage(base: 153.6, ratio: 0.65), cooldown: ticks(18), aiming: Circle,
          range: 10, radius: 4),
        AbilityDef(damage: Damage(base: 121.6, ratio: 0.38), cooldown: ticks(40),
          windup: ticks(0.8), recover: ticks(0.3), walk: 0, radius: 4)],
      build: [BigLunch, Cactus, Umbrella, Soup]),
    Moss: HeroDef(role: Support, color: 0x9adf4f,
      hp: 1512, power: 114.4, armor: 51.2, speed: 5.6, range: 8, radius: 1.05,
      interval: ticks(1.05),
      attack: BasicAttack(shot: MossAcorn, windup: ticks(0.18), speed: 21),
      abilities: [AbilityDef(cooldown: 0),
        AbilityDef(damage: Damage(base: 147.2, ratio: 0.65), cooldown: ticks(7.5),
          windup: ticks(0.2), recover: ticks(0.1), aiming: Line, reach: Bank, width: 1.4),
        AbilityDef(damage: Damage(base: 76.8, ratio: 0.4), cooldown: ticks(11), aiming: Line,
          range: 9, width: 2),
        AbilityDef(cooldown: ticks(40), windup: ticks(0.35), recover: ticks(0.2), walk: 0.2,
          aiming: Line, reach: Edge, width: 1.4, across: true)],
      build: [Soup, Glove, Umbrella, Sender]),
    Digby: HeroDef(role: Bruiser, color: 0xcfd84f,
      hp: 1242, power: 107.2, armor: 41.2, speed: 6, range: 2.3, interval: ticks(0.79),
      attack: BasicAttack(isMelee: true, windup: ticks(0.12), half: degrees(45)),
      abilities: [AbilityDef(cooldown: 0),
        AbilityDef(damage: Damage(base: 172.8, ratio: 0.9), cooldown: ticks(10),
          windup: ticks(0.18), recover: ticks(0.1), aiming: Line, reach: Bank, width: 1.4,
          under: true),
        AbilityDef(damage: Damage(base: 134.4, ratio: 0.6), cooldown: ticks(16), radius: 2.8),
        AbilityDef(damage: Damage(base: 358.4, ratio: 1.05), cooldown: ticks(40),
          windup: ticks(0.4), recover: ticks(0.1), walk: 0.5, aiming: Cone, range: 3.5,
          half: degrees(45))],
      build: [DoubleTap, BigLunch, Straw, LeadBoots]),
    Khep: HeroDef(role: Bruiser, color: 0xffa21f,
      hp: 1220, power: 90.6, armor: 44, speed: 5.6, range: 2.4, radius: 0.95,
      interval: ticks(1.15),
      attack: BasicAttack(isMelee: true, windup: ticks(0.16), half: degrees(55)),
      abilities: [AbilityDef(cooldown: 0),
        AbilityDef(damage: Damage(base: 140.8, ratio: 0.7), cooldown: ticks(8.5),
          windup: ticks(0.2), recover: ticks(0.1), aiming: Line, reach: Bank, width: 2),
        AbilityDef(cooldown: ticks(16), aiming: Line, range: 8, width: 1.4),
        AbilityDef(damage: Damage(base: 44.8, ratio: 0.2), cooldown: ticks(40),
          windup: ticks(0.3), radius: 6)],
      build: [BigLunch, Cactus, HotTrail, Umbrella]),
    Laika: HeroDef(role: Skirmisher, color: 0x5dff9b,
      hp: 1122, power: 87.6, armor: 36, speed: 6, range: 5.8, interval: ticks(1.03),
      attack: BasicAttack(shot: LaikaRay, windup: ticks(0.13), speed: 30, width: 0.6),
      abilities: [AbilityDef(cooldown: 0),
        AbilityDef(damage: Damage(base: 79.36, ratio: 0.45), cooldown: ticks(8),
          windup: ticks(0.18), recover: ticks(0.08), aiming: Line, reach: Edge, width: 5.2,
          speed: 20),
        AbilityDef(damage: Damage(base: 38.4, ratio: 0.2), cooldown: ticks(14), aiming: Line,
          range: 8, width: 2.2),
        AbilityDef(damage: Damage(base: 307.2, ratio: 0.7), cooldown: ticks(40),
          windup: ticks(0.3), recover: ticks(0.1), aiming: Circle, range: 30, radius: 5,
          later: ticks(1.4))],
      build: [Straw, Skates, BigLunch, Moonboots]),
    Nox: HeroDef(role: Assassin, color: 0x9a6bff,
      hp: 1110, power: 95.8, armor: 39.8, speed: 6.3, range: 2.2, interval: ticks(0.77),
      attack: BasicAttack(isMelee: true, windup: ticks(0.1), half: degrees(50)),
      abilities: [AbilityDef(cooldown: 0),
        AbilityDef(damage: Damage(base: 121.6, ratio: 0.75), cooldown: ticks(5.5),
          windup: ticks(0.14), recover: ticks(0.08), walk: 0.7, aiming: Line, reach: Bank,
          width: 1.5),
        AbilityDef(damage: Damage(base: 134.4, ratio: 0.8), cooldown: ticks(10), aiming: Circle,
          range: 8, radius: 2),
        AbilityDef(cooldown: ticks(40), windup: ticks(0.25), walk: 0.8, radius: 3)],
      build: [DoubleTap, Eviction, Straw, Skates]),
    Mira: HeroDef(role: Mage, color: 0xf58bff,
      hp: 910, power: 60, armor: 28, speed: 5.9, range: 10, interval: ticks(1.09),
      attack: BasicAttack(shot: MiraBolt, windup: ticks(0.14), speed: 26, width: 0.4),
      abilities: [AbilityDef(cooldown: 0),
        AbilityDef(damage: Damage(base: 89.6, ratio: 0.6), cooldown: ticks(8),
          windup: ticks(0.18), recover: ticks(0.1), walk: 0.5, aiming: Line, reach: Bank,
          width: 1.2),
        AbilityDef(cooldown: ticks(16), aiming: Line, range: 7, width: 1),
        AbilityDef(cooldown: ticks(40), windup: ticks(0.2), walk: 0.5, radius: 6.6)],
      build: [Straw, Superball, Umbrella, Glove]),
    Newt: HeroDef(role: Controller, color: 0x6f7bff,
      hp: 1076, power: 110, armor: 29.4, speed: 5.8, range: 9.5, interval: ticks(1.09),
      attack: BasicAttack(shot: NewtPellet, windup: ticks(0.15), speed: 22, width: 0.42),
      abilities: [AbilityDef(cooldown: 0),
        AbilityDef(damage: Damage(base: 153.6, ratio: 0.85), cooldown: ticks(7),
          windup: ticks(0.2), recover: ticks(0.1), aiming: Line, reach: Bank, width: 2.4,
          speed: 10.5),
        AbilityDef(cooldown: ticks(16), radius: 1.2),
        AbilityDef(damage: Damage(base: 339.2, ratio: 0.9), cooldown: ticks(40),
          windup: ticks(0.2), recover: ticks(0.2), aiming: Circle, range: 12, radius: 7,
          later: ticks(1.1))],
      build: [Soup, Glove, Backfire, Umbrella])]

template isHero*(u: MaybeUnit): bool = u >= 0 and u < MaxHeroes

func asUnit*(u: int): UnitId {.requires: 0 <= u and u < MaxUnits.} = u
  ## For what is somebody for certain.

func asProp*(u: UnitId): PropId {.requires: FirstProp <= u.} = u - FirstProp
  ## The place of a prop in its pool.

func asHero*(owner: MaybeUnit): HeroId {.requires: 0 <= owner and owner < MaxHeroes.} = owner
  ## For what only heroes own.
