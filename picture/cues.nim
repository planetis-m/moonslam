## Which sound belongs to what: a `case` or a row for every kind of thing, effect
## and hero, so that a new one doesn't compile until it has a sound or says that
## it has none. When they are heard is up to `director`.

import std/opt
import ../game/defs
import ../sound/names

type
  Line* {.pure.} = enum
    ## What heroes say.
    Hello, Glad, Hurt, Down

const
  Casts*: array[HeroKind, array[Slot, SoundName]] = [ ## `Basic` is the attack
    [HalleyAttack, HalleyQ, HalleySpace, HalleyR],
    [ThumpAttack, ThumpQ, ThumpSpace, ThumpR],
    [MossAttack, MossQ, MossSpace, MossR],
    [DigbyAttack, DigbyQ, DigbySpace, DigbyR],
    [KhepAttack, KhepQ, KhepSpace, KhepR],
    [LaikaAttack, LaikaQ, LaikaSpace, LaikaR],
    [NoxAttack, NoxQ, NoxSpace, NoxR],
    [MiraAttack, MiraQ, MiraSpace, MiraR],
    [NewtAttack, NewtQ, NewtSpace, NewtR]]
  Blows*: array[HeroKind, SoundName] = [HalleyHit, ThumpHit, MossHit, DigbyHit, KhepHit,
    LaikaHit, NoxHit, MiraHit, NewtHit]
  Lines*: array[HeroKind, array[Line, SoundName]] = [
    [HalleyVoiceHello, HalleyVoiceGlad, HalleyVoiceHurt, HalleyVoiceDown],
    [ThumpVoiceHello, ThumpVoiceGlad, ThumpVoiceHurt, ThumpVoiceDown],
    [MossVoiceHello, MossVoiceGlad, MossVoiceHurt, MossVoiceDown],
    [DigbyVoiceHello, DigbyVoiceGlad, DigbyVoiceHurt, DigbyVoiceDown],
    [KhepVoiceHello, KhepVoiceGlad, KhepVoiceHurt, KhepVoiceDown],
    [LaikaVoiceHello, LaikaVoiceGlad, LaikaVoiceHurt, LaikaVoiceDown],
    [NoxVoiceHello, NoxVoiceGlad, NoxVoiceHurt, NoxVoiceDown],
    [MiraVoiceHello, MiraVoiceGlad, MiraVoiceHurt, MiraVoiceDown],
    [NewtVoiceHello, NewtVoiceGlad, NewtVoiceHurt, NewtVoiceDown]]
  CastSounds* = {DigbyAttack, DigbyQ, DigbySpace, DigbySpaceAgain, DigbyR, HalleyAttack,
    HalleyQ, HalleyQAgain, HalleySpace, HalleyR, KhepAttack, KhepQ, KhepQAgain, KhepSpace,
    KhepSpaceAgain, KhepR, LaikaAttack, LaikaQ, LaikaSpace, LaikaR, MiraAttack, MiraQ,
    MiraSpace, MiraSpaceAgain, MiraR, MossAttack, MossQ, MossSpace, MossR, NewtAttack, NewtQ,
    NewtSpace, NewtR, NoxAttack, NoxAmbush, NoxQ, NoxSpace, NoxR, ThumpAttack, ThumpQ,
    ThumpSpace, ThumpR}
  VoiceSounds* = {DigbyVoiceHello..DigbyVoiceDown, HalleyVoiceHello..HalleyVoiceDown,
    KhepVoiceHello..KhepVoiceDown, LaikaVoiceHello..LaikaVoiceDown,
    MiraVoiceHello..MiraVoiceDown, MossVoiceHello..MossVoiceDown,
    NewtVoiceHello..NewtVoiceDown, NoxVoiceHello..NoxVoiceDown,
    ThumpVoiceHello..ThumpVoiceDown}

# What each kind sounds like. `none` is silent on purpose.

func soundOf*(fx: Fx): Opt[SoundName] =
  case fx
  of CoreFallIn: some(CoreFallin)
  of CoreImpact: some(SoundName.CoreImpact)
  of CoreMoonDrop: some(MoonDown)
  of CorePopOut: some(CorePopout)
  of CoreReturn: some(SoundName.CoreReturn)
  of CoreVent: some(SoundName.CoreVent)
  of HalleyMount: some(SoundName.HalleyMount)
  of ThumpDunk: some(SoundName.ThumpDunk)
  of ThumpLand: some(SoundName.ThumpLand)
  of MossAlarm: some(SoundName.MossAlarm)
  of MossBloom: some(SoundName.MossBloom)
  of MossBonk: some(SoundName.MossBonk)
  of MossMend: some(SoundName.MossMend)
  of MossSave: some(SoundName.MossSave)
  of MossTrample: some(SoundName.MossTrample)
  of DigbyBurst: some(SoundName.DigbyBurst)
  of DigbyOut: some(SoundName.DigbyOut)
  of DigbyPop: some(SoundName.DigbyPop)
  of KhepBump: some(SoundName.KhepBump)
  of KhepBurst: some(SoundName.KhepBurst)
  of KhepFlat: some(SoundName.KhepFlat)
  of KhepGrow: some(SoundName.KhepGrow)
  of KhepMerge: some(SoundName.KhepMerge)
  of KhepOff: some(SoundName.KhepOff)
  of KhepTurn: some(SoundName.KhepTurn)
  of LaikaBoom: some(SoundName.LaikaBoom)
  of LaikaFetch: some(SoundName.LaikaFetch)
  of LaikaTow: some(SoundName.LaikaTow)
  of LaikaZap: some(SoundName.LaikaZap)
  of NoxLand: some(SoundName.NoxLand)
  of MiraCrack: some(SoundName.MiraCrack)
  of MiraShatter: some(SoundName.MiraShatter)
  of MiraTurn: some(SoundName.MiraTurn)
  of NewtBonk: some(SoundName.NewtBonk)
  of NewtBurst: some(SoundName.NewtBurst)
  of NewtLand: some(SoundName.NewtLand)
  of NewtSlam: some(SoundName.NewtSlam)
  of ItemBackfire: some(SoundName.ItemBackfire)
  of ItemCactus: some(SoundName.ItemCactus)
  of ItemCardboard: some(SoundName.ItemCardboard)
  of ItemCardboardGone: some(SoundName.ItemCardboardGone)
  of ItemDoubleTapHit: some(ItemDoubletapHit)
  of ItemEviction: some(SoundName.ItemEviction)
  of ItemLeadBoots: some(ItemLeadboots)
  of ItemMoonboots: some(SoundName.ItemMoonboots)
  of ItemParachute: some(SoundName.ItemParachute)
  of ItemPianoCrash: some(SoundName.ItemPianoCrash)
  of ItemSender: some(SoundName.ItemSender)
  of ItemSkatesBump: some(SoundName.ItemSkatesBump)
  of ItemSoup: some(SoundName.ItemSoup)
  of ItemStraw: some(SoundName.ItemStraw)
  of ItemSuperball: some(SoundName.ItemSuperball)
  of ItemUmbrella: some(SoundName.ItemUmbrella)
  # The cast, the attack or an event of its own is heard instead.
  of CoreSlam, HalleyBend, HalleyDash, HalleyShower, ThumpFist, MossBramble, MossHedge,
      MossSpin, DigbyDive, DigbyDrill, DigbyJab, KhepIgnite, KhepKick, KhepMount, KhepShove,
      LaikaJet, LaikaLaunch, NoxClaw, NoxEclipse, NoxMark, MiraGlide, MiraSwap, NewtFloat,
      ItemDoubleTap: none[SoundName]()

func gapOf*(fx: Fx): float64 =
  ## Seconds between two of one maker, for those that come often.
  if fx in {Fx.ItemStraw, ItemCactus}: 5.0
  elif fx == LaikaZap: 2.0
  else: 0.0

func flightOf*(kind: ShotKind): Opt[SoundName] =
  case kind
  of HalleyComet: some(HalleyCometFly)
  of ThumpRipple: some(ThumpRippleFly)
  of MossSeed: some(MossSeedFly)
  of DigbyBit: some(DigbyBitFly)
  of KhepBall: some(KhepBallFly)
  of NoxCrescent: some(NoxCrescentFly)
  of MiraShard: some(MiraShardFly)
  of NewtApple: some(NewtAppleFly)
  of HalleyBolt, MossAcorn, LaikaRay, MiraBolt, NewtPellet: none[SoundName]()

func strikeOf*(kind: ShotKind): Opt[SoundName] =
  ## Where it ends on somebody.
  case kind
  of HalleyComet: some(HalleyCometHit)
  of ThumpRipple: some(ThumpRippleHit)
  of MossSeed: some(MossSeedHit)
  of DigbyBit: some(DigbyBitHit)
  of NoxCrescent: some(NoxCrescentHit)
  of MiraShard: some(MiraShardHit)
  # The hit itself is heard, or what the ball and the apple do then.
  of HalleyBolt, MossAcorn, LaikaRay, MiraBolt, NewtPellet, KhepBall, NewtApple:
    none[SoundName]()

func warningOf*(kind: ZoneKind): Opt[SoundName] =
  case kind
  of CoreLanding: some(CoreLandingWarn)
  of CoreShadow: some(CoreShadowWarn)
  of CoreHole: some(CoreHoleWarn)
  of DigbyUp: some(DigbyUpWarn)
  of KhepSun: some(KhepSunWarn)
  of LaikaCrash: some(LaikaCrashWarn)
  of MiraFlip: some(MiraFlipWarn)
  of NewtBoom: some(NewtBoomWarn)
  of NewtLetGo: some(NewtLetgoWarn)
  of NewtFall: some(NewtFallWarn)
  of ItemPiano: some(ItemPianoWarn)
  # Whoever comes down there has been heard to leap or to cast.
  of ThumpFlop, MossFlower, DigbyGrab, NoxPounce, ItemParachuteSpot: none[SoundName]()

func strikeOf*(kind: ZoneKind): Opt[SoundName] =
  case kind
  of CoreHole: some(CoreHoleGo)
  of KhepSun: some(KhepSunGo)
  of NewtLetGo: some(NewtLetgoGo)
  # An effect or a hit is heard then.
  of CoreLanding, CoreShadow, ThumpFlop, MossFlower, DigbyUp, DigbyGrab, LaikaCrash,
      NoxPounce, MiraFlip, NewtBoom, NewtFall, ItemPiano, ItemParachuteSpot:
    none[SoundName]()

func soundOf*(kind: WaveKind): SoundName =
  case kind
  of ThumpBass: SoundName.ThumpBass
  of ThumpRing: SoundName.ThumpRing
  of ThumpFlop: SoundName.ThumpFlop
  of ThumpTour: SoundName.ThumpTour

func loopOf*(kind: PropKind): Opt[SoundName] =
  case kind
  of LaikaSputnik: some(LaikaSputnikLoop)
  of LaikaEcho: some(LaikaEchoLoop)
  of DigbyBeam, KhepBall, KhepStar, MiraSelf, ItemCardboard: none[SoundName]()

func loopOf*(kind: TrackKind): Opt[SoundName] =
  case kind
  of ItemHotTrail: some(ItemHottrailLoop)
  of HalleyTrail, DigbyRidge, LaikaScorch: none[SoundName]()

func stepOf*(hero: HeroKind): Opt[SoundName] =
  case hero
  of Halley: some(StepHalley)
  of Thump: some(StepThump)
  of Moss: some(StepMoss)
  of Digby: some(StepDigby)
  of Khep: some(StepKhep)
  of Laika: some(StepLaika)
  of Mira: some(StepMira)
  of Newt: some(StepNewt)
  of Nox: none[SoundName]()   # a cat

func castAgain*(hero: HeroKind; slot: Slot): SoundName =
  if hero == Halley and slot == Q: HalleyQAgain
  elif hero == Khep and slot == Q: KhepQAgain
  elif hero == Digby and slot == Space: DigbySpaceAgain
  elif hero == Khep and slot == Space: KhepSpaceAgain
  elif hero == Mira and slot == Space: MiraSpaceAgain
  else: Casts[hero][slot]
