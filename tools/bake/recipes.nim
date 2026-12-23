## What each sound is made of: recordings from the clip packs, laid over each
## other. The names in quotes are clips of `packs.json`.

import ../../sound/names
import score

const Chimes: array[3, string] = ["D5", "B4", "E5"]

func windup*(name: SoundName): float64 =
  ## Seconds between a hero's button and the move it belongs to.
  case name
  of ThumpQ: 0.28
  of ThumpR: 0.8
  of DigbyQ: 0.18
  of DigbyR: 0.4
  of MiraQ: 0.18
  of MiraR: 0.2
  of KhepQ: 0.2
  of KhepR: 0.3
  of HalleyQ: 0.16
  of HalleyR: 0.3
  of NewtQ: 0.2
  of NewtR: 0.2
  of NoxQ: 0.14
  of NoxR: 0.25
  of MossQ: 0.2
  of MossR: 0.35
  of LaikaQ: 0.18
  of LaikaR: 0.3
  else: 0

func perform*(s: var Score; name: SoundName) =
  ## Writes the recipe of a sound into `s`.
  case name
  of WallKnock:
    s.clip("walls/tock")
  of Bank1:
    s.clip("walls/one", v = 1 + s.take)
  of Bank2:
    s.clip("walls/two", v = 1 + s.take)
  of Bank3:
    s.clip("walls/crit", v = 1 + s.take)
  of CoreGong:
    s.clip("walls/gong", v = 1 + s.take)
  of CrowdMurmurLoop:
    s.clip("crowd/murmur", v = 1, loop = true)
  of CrowdBuzzLoop:
    s.clip("crowd/buzz", v = 1, loop = true)
  of CrowdStamp:
    for i in 0 ..< 10:
      let at = s.random(0, 0.05)
      let pan = s.random(-0.8, 0.8)
      let pitch = s.random(-3, 3)
      s.clip("crowd/stamp", at = at, pan = pan, pitch = pitch,
        vol = s.random(0.4, 1))
  of CrowdOhh:
    s.clip("crowd/ohh")
  of CrowdGroan, CrowdSigh:
    s.clip("crowd/groan")
  of CrowdCheer:
    s.clip("crowd/cheer")
  of CrowdLaugh:
    s.clip("crowd/laugh")
  of CrowdRoar:
    s.clip("crowd/roar")
  of HitLight:
    s.clip("fight/light")
  of HitHeavy:
    s.clip("fight/punch")
  of HitTick:
    s.clip("fight/match")
  of HitBuild:
    s.clip("fight/build")
  of HitShield:
    s.clip("fight/shield")
  of Block:
    s.clip("fight/block")
  of MeHit:
    s.clip("fight/me")
  of MeBig:
    s.clip("fight/big")
  of MeHeart:
    s.clip("fight/heart", v = 1)
  of MeDead:
    s.clip("fight/dead", v = 1)
    s.clip("fight/sorry", at = 0.2, v = 1, vol = 0.8)
  of Heal:
    s.clip("fight/heal", v = 1)
  of Cleared:
    s.clip("walls/note", note = "D5", v = 2, vol = 0.8)
    s.clip("walls/note", at = 0.08, note = "A5", v = 4)
  of Kill:
    s.clip("fight/homer", v = 1 + s.take mod 3)
    s.clip("fight/chord", at = 0.1, v = 1, vol = 0.65)
  of KillOurs:
    s.clip("fight/ours", v = 1)
  of KillTheirs:
    s.clip("fight/theirs", v = 1)
  of Flung:
    s.clip("fight/fling", at = 0.12)
  of CoreTwinkle:
    s.clip("fight/ting", v = 1, note = "A6")
  of Streak2:
    s.clip("fight/streak", v = 1, note = "D5")
  of Streak3:
    s.clip("fight/streak", v = 1, note = "F#5")
  of Streak4:
    s.clip("fight/streak", v = 1, note = "A5")
  of Streak5:
    s.clip("fight/streak", v = 1, note = "D6")
    s.clip("moon/good", at = 0.2, v = 1, vol = 1.2)
  of Air, RoleTankSpace, RoleMarksmanSpace, RoleSupportSpace,
      RoleBruiserSpace, RoleSkirmisherSpace, RoleAssassinSpace,
      RoleMageSpace, RoleControllerSpace:
    s.clip("fight/spring")
  of Stun:
    s.clip("fight/dizzy")
  of Root:
    s.clip("fight/root")
  of Fizzle:
    s.clip("fight/fizz")
  of Hop, RoleTankAttack, RoleMarksmanAttack, RoleSupportAttack,
      RoleBruiserAttack, RoleSkirmisherAttack, RoleAssassinAttack,
      RoleMageAttack, RoleControllerAttack:
    s.clip("fight/hop")
  of Tp:
    s.clip("fight/beam", hit = true)
  of CrabOurs:
    s.clip("moon/crab-up", v = 1 + s.take)
  of CrabTheirs:
    s.clip("moon/crab-down", v = 1 + s.take)
  of Siren:
    s.clip("moon/siren", v = 1)
  of LightsOut:
    s.clip("moon/switch")
  of MoonFall:
    s.clip("moon/fall", v = 1)
  of MoonLand:
    s.clip("moon/land", v = 1)
  of CoreShadowWarn:
    s.clip("moon/fall", v = 1, pitch = 3)
  of MoonDown:
    s.clip("moon/down", v = 1)
  of MoonBlow:
    s.clip("moon/blow", note = "D4")
  of MoonTap:
    s.clip("moon/tap", note = "D5")
  of MoonRollLoop:
    s.clip("moon/roll", v = 1, loop = true)
    s.clip("moon/roll", v = 2, loop = true, vol = 0.8)
  of MoonWall:
    s.clip("moon/wall")
  of MoonPost:
    s.clip("moon/post", v = 1)
  of MoonSaveGood:
    s.clip("moon/save-up", v = 1 + s.take)
  of MoonSaveBad:
    s.clip("moon/save-down", v = 1 + s.take)
  of MoonSqueeze:
    s.clip("moon/toy")
    s.clip("moon/toy", at = 0.17, vol = 0.8)
  of MoonTick:
    s.clip("moon/tick", v = 1)
  of MoonTalk:
    s.clip("moon/talk")
  of MoonTalkLong:
    s.clip("moon/mutter")
  of Slam:
    s.clip("moon/slam", at = 0.07, v = 1)
  of SlamGood:
    s.clip("moon/good", v = 1)
  of SlamBad:
    s.clip("moon/bad", v = 1)
  of SlamCount:
    s.clip("moon/bell", v = 1)
  of DownCore:
    s.clip("moon/ruin", v = 1)
  of RoleTankQ, RoleMarksmanQ, RoleSupportQ, RoleBruiserQ, RoleSkirmisherQ,
      RoleAssassinQ, RoleMageQ, RoleControllerQ:
    s.clip("fight/fling", at = s.wind, hit = true)
  of RoleTankR, RoleMarksmanR, RoleSupportR, RoleBruiserR, RoleSkirmisherR,
      RoleAssassinR, RoleMageR, RoleControllerR:
    s.clip("fight/fling", vol = 0.4, hit = true)
    s.clip("fight/big", at = s.wind)
  of StepHalley:
    s.clip("steps/halley")
  of StepThump:
    s.clip("steps/thump")
  of StepMoss:
    s.clip("steps/moss")
  of StepLaika:
    s.clip("steps/laika")
  of StepKhep:
    s.clip("steps/khep")
  of StepMira:
    s.clip("steps/mira")
  of StepNewt:
    s.clip("steps/newt")
  of StepDigby:
    s.clip("steps/digby")
  of StepGrass:
    s.clip("steps/grass")
  of MeHide:
    s.clip("steps/hide")
  of MeSeen:
    s.clip("steps/seen", v = 1)
  of MeLeave:
    s.clip("steps/leave")
  of UiOver:
    s.clip("ui/over", v = 1)
  of UiClick:
    s.clip("ui/click", v = 1)
  of UiBack:
    s.clip("ui/back", v = 1)
  of UiNo:
    s.clip("ui/no", v = 1)
  of UiTip:
    s.clip("ui/tip", v = 1)
  of UiLock:
    s.clip("ui/lock", v = 1)
  of UiCount:
    s.clip("ui/count", v = 1)
  of UiGo:
    s.clip("ui/go", v = 1)
  of UiReady:
    s.clip("ui/ready", v = 1)
  of UiWin:
    s.clip("ui/win", v = 1)
  of UiLose:
    s.clip("ui/lose", v = 1)
  of CoreLandingWarn:
    s.clip("world/come")
  of CoreImpact:
    s.clip("world/thump")
  of CrabLoop:
    s.clip("world/creak", v = 1, loop = true, vol = 0.5)
    var t = 0.1
    while t < 6.6:
      let at = t + s.random(0, 0.08)
      s.clip("world/foot", at = at, vol = s.random(0.7, 1))
      t += 0.7
  of CrabHit:
    s.clip("world/shell")
  of CoreVent:
    s.clip("world/steam")
  of CoreHoleWarn:
    s.clip("world/slab")
  of CoreHoleGo:
    s.clip("world/cave-in")
  of CoreFallin:
    s.clip("world/tumble")
  of CorePopout:
    s.clip("world/cork")
  of CoreReturn:
    s.clip("walls/back")
  of CoreIncoming:
    s.clip("world/near")
  of CoreRumble:
    s.clip("world/rumble", v = 1, soft = 1.3, fade = 0.05)
  of AirDayLoop:
    s.clip("world/day", v = 1, loop = true)
  of AirNightLoop:
    s.clip("world/night", v = 1, loop = true)
  of AirSkyLoop:
    s.clip("world/sky", v = 1, loop = true)
  of DigbyAttack:
    s.clip("digby/jab", hit = true)
  of DigbyHit:
    s.clip("digby/hit", hit = true)
  of DigbyQ:
    s.clip("digby/whizz", at = s.wind, hit = true)
  of DigbyBitFly:
    s.clip("digby/bore", loop = true)
  of DigbyBitHit:
    s.clip("digby/up", hit = true)
  of DigbyPop:
    s.clip("digby/pop", hit = true)
  of DigbySpace:
    s.clip("digby/dive", hit = true)
  of DigbyBurrow:
    s.clip("digby/under", loop = true)
  of DigbySpaceAgain:
    s.clip("digby/turn", hit = true)
  of DigbyUpWarn:
    s.clip("digby/rise")
  of DigbyBurst:
    s.clip("digby/burst", hit = true)
  of DigbyR:
    s.clip("digby/plunge", at = s.wind, hit = true)
  of DigbyOut:
    s.clip("digby/out", hit = true)
  of DigbyVoiceHello:
    s.clip("digby/hello")
  of DigbyVoiceGlad:
    s.clip("digby/glad")
  of DigbyVoiceHurt:
    s.clip("digby/hurt")
  of DigbyVoiceDown:
    s.clip("digby/down")
  of HalleyAttack:
    s.clip("halley/star")
  of HalleyHit:
    s.clip("halley/pop")
  of HalleyQ:
    s.clip("halley/comet", at = s.wind, hit = true)
  of HalleyCometFly:
    s.clip("halley/fizz", loop = true)
  of HalleyCometHit:
    s.clip("halley/burst", hit = true)
  of HalleyQAgain:
    s.clip("halley/bend")
  of HalleySpace:
    s.clip("halley/jump")
  of HalleyMount:
    s.clip("halley/moon")
  of HalleyR:
    s.clip("halley/shower", at = s.wind, hit = true)
  of HalleyVoiceHello:
    s.clip("halley/oh")
  of HalleyVoiceGlad:
    let order: array[3, int] =
      if s.take mod 2 == 0: [2, 1, 3] else: [1, 2, 3]
    for i in 0..2:
      s.clip("halley/laugh", at = 0.33 * float64(i), v = order[i], dur = 0.3,
        fade = 0.03)
  of HalleyVoiceHurt:
    s.clip("halley/ow")
  of HalleyVoiceDown:
    s.clip("halley/down")
  of KhepAttack, KhepSpaceAgain:
    s.clip("khep/shove", hit = true)
  of KhepHit:
    s.clip("khep/hit", hit = true)
  of KhepQ:
    s.clip("khep/kick", at = s.wind, hit = true)
  of KhepBallFly, KhepRide:
    s.clip("khep/roll", loop = true)
  of KhepFlat:
    s.clip("khep/flat", hit = true)
  of KhepQAgain:
    s.clip("khep/knock", v = 1, hit = true)
    s.clip("khep/knock", at = 0.14, v = 2, hit = true)
    s.clip("khep/knock", at = 0.28, v = 3, hit = true)
  of KhepTurn:
    s.clip("khep/skid", hit = true)
  of KhepMerge:
    s.clip("khep/home", hit = true)
  of KhepGrow:
    s.clip("khep/knock", v = 1, hit = true)
  of KhepBurst:
    s.clip("khep/burst", hit = true)
  of KhepSpace:
    s.clip("khep/mount", hit = true)
  of KhepBump:
    s.clip("khep/flat", hit = true, pitch = 2)
  of KhepOff:
    s.clip("khep/leap", at = 0.42, hit = true)
  of KhepPush:
    s.clip("khep/grind", loop = true)
  of KhepR:
    s.clip("khep/knock", v = 1, vol = 0.4, hit = true)
    s.clip("khep/knock", at = 0.5 * s.wind, v = 2, vol = 0.4 + 0.15,
      hit = true)
    s.clip("khep/gong", at = s.wind, hit = true)
  of KhepSunWarn:
    s.clip("khep/swell")
  of KhepSunGo:
    s.clip("khep/ignite", hit = true)
  of KhepSunLoop:
    s.clip("khep/fire", loop = true)
  of KhepSunGone:
    s.clip("khep/out")
  of KhepVoiceHello:
    s.clip("khep/hello")
  of KhepVoiceGlad:
    s.clip("khep/glad")
  of KhepVoiceHurt:
    s.clip("khep/hurt")
  of KhepVoiceDown:
    s.clip("khep/down")
  of LaikaAttack:
    s.clip("laika/ray")
  of LaikaHit:
    s.clip("laika/zap")
  of LaikaQ:
    s.clip("laika/launch", at = s.wind, hit = true)
  of LaikaSputnikLoop, LaikaEchoLoop:
    s.clip("laika/hum", loop = true)
  of LaikaFetch:
    s.clip("laika/charge")
  of LaikaZap:
    s.clip("laika/pew")
  of LaikaTow:
    s.clip("laika/lock", hit = true)
  of LaikaSpace:
    s.clip("laika/jet")
  of LaikaR:
    s.clip("laika/signal", at = s.wind, hit = true)
    s.clip("laika/send", at = s.wind, hit = true)
    s.clip("laika/howl", at = s.wind, hit = true, vol = 0.6)
  of LaikaCrashWarn:
    s.clip("laika/fall")
  of LaikaBoom:
    s.clip("laika/crash")
  of LaikaVoiceHello:
    s.clip("laika/bark")
  of LaikaVoiceGlad:
    s.clip("laika/arf")
  of LaikaVoiceHurt:
    s.clip("laika/bark", pitch = 4, dur = 0.24, fade = 0.06)
  of LaikaVoiceDown:
    s.clip("laika/whine", dur = 1.1, fade = 0.25)
  of MiraAttack:
    s.clip("mira/ting")
  of MiraHit:
    s.clip("mira/chip")
  of MiraQ:
    s.clip("mira/fling", at = s.wind, hit = true)
  of MiraShardFly:
    s.clip("mira/glide", loop = true)
  of MiraShardHit:
    s.clip("mira/smash")
  of MiraCrack:
    s.clip("mira/crack")
  of MiraShatter:
    s.clip("mira/shatter")
  of MiraSpace:
    s.clip("mira/up")
  of MiraSpaceAgain:
    s.clip("mira/back")
  of MiraR:
    s.clip("mira/bell", at = s.wind, hit = true)
  of MiraFlipWarn:
    s.clip("mira/floor")
  of MiraTurn:
    s.clip("mira/turn")
  of MiraVoiceHello:
    s.clip("mira/mm", pitch = -4)
  of MiraVoiceGlad:
    s.clip("mira/laugh")
  of MiraVoiceHurt:
    s.clip("mira/ah")
  of MiraVoiceDown:
    s.clip("mira/down")
  of MossAttack:
    s.clip("moss/acorn")
  of MossHit:
    s.clip("moss/tok")
  of MossQ:
    s.clip("moss/seed", at = s.wind, hit = true)
  of MossSeedFly:
    s.clip("moss/whirl", loop = true)
  of MossSeedHit:
    s.clip("moss/burst")
  of MossTrample:
    s.clip("moss/smash", hit = true)
  of MossSpace:
    s.clip("moss/spin")
  of MossBonk:
    s.clip("moss/shell")
  of MossSave:
    s.clip("moss/save")
  of MossR:
    s.clip("moss/hedge", at = s.wind, hit = true)
  of MossMend, MossBloom:
    s.clip("moss/chime", v = 1, note = Chimes[s.take mod 3])
  of MossAlarm:
    s.clip("moss/frog")
  of MossVoiceHello:
    s.clip("moss/hello")
  of MossVoiceGlad:
    s.clip("moss/glad")
  of MossVoiceHurt:
    s.clip("moss/hurt")
  of MossVoiceDown:
    s.clip("moss/down", pitch = -3)
  of NewtAttack:
    s.clip("newt/bloop")
  of NewtHit:
    s.clip("newt/splat")
  of NewtFallWarn:
    s.clip("newt/whistle")
  of NewtBonk:
    s.clip("newt/bonk")
  of NewtQ:
    s.clip("newt/toss", at = s.wind, hit = true)
  of NewtAppleFly:
    s.clip("newt/roll", loop = true)
  of NewtBoomWarn:
    s.clip("newt/fuse")
  of NewtBurst:
    s.clip("newt/burst")
  of NewtSpace:
    s.clip("newt/float")
  of NewtLand:
    s.clip("newt/land")
  of NewtR:
    s.clip("newt/letgo", at = s.wind, hit = true)
  of NewtLetgoWarn:
    s.clip("newt/rise")
  of NewtLetgoGo:
    s.clip("newt/off")
  of NewtSlam:
    s.clip("newt/slam")
  of NewtVoiceHello:
    s.clip("newt/hello")
  of NewtVoiceGlad:
    s.clip("newt/glad")
  of NewtVoiceHurt:
    s.clip("newt/hurt")
  of NewtVoiceDown:
    s.clip("newt/down")
  of NoxAttack:
    s.clip("nox/claw")
  of NoxHit:
    s.clip("nox/slash")
  of NoxAmbush:
    s.clip("nox/rip")
  of NoxQ:
    s.clip("nox/crescent", at = s.wind, hit = true)
  of NoxCrescentFly:
    s.clip("nox/whirl", loop = true, v = 1)
  of NoxCrescentHit:
    s.clip("nox/ring")
  of NoxSpace:
    s.clip("nox/cloak")
  of NoxLand:
    s.clip("nox/land")
  of NoxAgain:
    s.clip("nox/claws")
  of NoxHide:
    s.clip("nox/melt")
  of NoxR:
    s.clip("nox/eclipse", at = s.wind, hit = true)
  of NoxDawn:
    s.clip("nox/melt", back = true, dur = 0.75, soft = 0.12, fade = 0.05)
  of NoxVoiceHello:
    s.clip("nox/meow")
  of NoxVoiceGlad:
    s.clip("nox/meow", pitch = (if s.take > 0: 2.0 else: 3.0), dur = 0.6,
      fade = 0.1)
  of NoxVoiceHurt:
    s.clip("nox/yowl", pitch = float64(s.take * 2))
  of NoxVoiceDown:
    s.clip("nox/meow", pitch = -4)
  of ThumpAttack:
    s.clip("thump/swing", hit = true)
  of ThumpHit:
    s.clip("thump/hit", hit = true)
  of ThumpRing:
    s.clip("thump/ring", hit = true)
  of ThumpQ:
    s.clip("thump/jump", dur = s.wind, fade = 0.05)
  of ThumpBass:
    s.clip("thump/stomp", hit = true)
  of ThumpBassWave, ThumpRippleFly:
    s.clip("thump/rumble", loop = true)
  of ThumpRippleHit:
    s.clip("thump/crack", hit = true)
  of ThumpDunk:
    s.clip("thump/dunk", hit = true)
  of ThumpSpace:
    s.clip("thump/leap", hit = true)
  of ThumpLand, ThumpFlop:
    s.clip("thump/flop", hit = true)
  of ThumpR:
    const Beats: array[6, float64] = [0.21, 0.4, 0.56, 0.7, 0.82, 0.92]
    s.clip("thump/swing", vol = 0.35, pitch = -3)
    s.clip("thump/roll", vol = 0.7, dur = s.wind, fade = 0.05)
    for i in 0..5:
      s.clip("thump/drum", at = Beats[i] * s.wind,
        vol = 0.3 + 0.14 * float64(i), dur = (1 - Beats[i]) * s.wind + 0.08,
        fade = 0.08)
  of ThumpTour:
    s.clip("thump/tour", hit = true)
  of ThumpVoiceHello:
    s.clip("thump/hello")
  of ThumpVoiceGlad:
    s.clip("thump/glad")
  of ThumpVoiceHurt:
    s.clip("thump/hurt")
  of ThumpVoiceDown:
    s.clip("thump/down")
  of ItemBackfire:
    s.clip("items/backfire")
  of ItemSuperball:
    s.clip("items/boing")
  of ItemHottrailLoop:
    s.clip("items/fire", loop = true)
  of ItemPianoWarn:
    s.clip("items/whistle")
  of ItemPianoCrash:
    s.clip("items/piano")
  of ItemDoubletapHit:
    s.clip("items/spring")
  of ItemEviction:
    s.clip("items/kick")
    s.clip("items/wee", at = 0.06, vol = 0.5)
    s.clip("items/stamp", at = 0.43, vol = 0.7)
  of ItemStraw:
    s.clip("items/straw")
  of ItemSender:
    s.clip("items/paper", hit = true)
  of ItemUmbrella:
    s.clip("items/umbrella")
    s.clip("items/shut", at = 0.45, vol = 0.25)
  of ItemUmbrellaReady:
    s.clip("items/shut")
  of ItemCactus:
    s.clip("items/twang")
  of ItemParachute:
    s.clip("items/chute", at = 0.145, hit = true)
  of ItemLeadboots:
    s.clip("items/clonk")
  of ItemMoonboots:
    s.clip("items/jump", hit = true)
  of ItemSkatesLoop:
    s.clip("items/jet", loop = true)
  of ItemSkatesBump:
    s.clip("items/bump")
  of ItemCardboard:
    s.clip("items/box")
  of ItemCardboardGone:
    s.clip("items/flop")
  of ItemSoup:
    s.clip("items/pot", vol = 0.6)
    s.clip("items/gulp", at = 0.38)
  of Wall68:
    s.clip("walls/note", note = "Ab4", v = 1)
  of Wall71:
    s.clip("walls/note", note = "B4", v = 1)
  of Wall74:
    s.clip("walls/note", note = "D5", v = 2)
  of Wall77:
    s.clip("walls/note", note = "F5", v = 3)
  of Wall80:
    s.clip("walls/note", note = "Ab5", v = 3)
  of Wall83:
    s.clip("walls/note", note = "B5", v = 5)
  of Wall86:
    s.clip("walls/note", note = "D6", v = 5)
  of Wall89:
    s.clip("walls/note", note = "F6", v = 6)
  of Wall92:
    s.clip("walls/note", note = "Ab6", v = 6)
  of Wall95:
    s.clip("walls/note", note = "B6", v = 7)
