## What a player hears of a match, as `picture/director` tells it. The
## sounds are made up, so the test needs no other files, and nobody plays them.

import std/[opt]
import ../checks
import ../../core/[points, pools, screens]
import ../../game/[defs, spawn, state]
import ../../sound/[bank, music, names, ramps, sounds, specs]
import ../../picture/[cues, director, kept, seen]
import ../../match/match

const
  Me: UnitId = 0
  Friend: UnitId = 1
  Foe: UnitId = 3
  Frame: float32 = 1'f32 / 60

func madeUp(): Bank =
  ## A short take of every sound, a long one of the loops.
  result = newBank()
  var noise = newSeq[int16](Rate)
  for i in 0 ..< noise.len: noise[i] = int16((i * 7919) mod 20000 - 10000)
  for name in SoundName:
    let frames = if Specs[name].loop > 0: Rate else: Rate div 10
    result.add name, Take(first: 0, frames: int32(frames), channels: 1, rate: 1,
      gain: 1 / 32768, fade: 0, fades: 0), noise.toOpenArray(0, frames - 1),
      newSeq[float32](20)

type Stage = object
  ## A player, a friend and a foe who stand close together.
  s: Sounds
  d: Director
  v: Views

proc newStage(): Stage {.raises.} =
  result = Stage(s: newSounds(madeUp()), d: newDirector(), v: Views())
  result.s.noting = true
  result.v.now.tick = 1
  result.v.now.me = Me
  result.v.now.team = 0
  result.v.now.windows = [CoreWindows, CoreWindows]
  result.v.now.lastSlam.team = 1
  result.v.now.moon.lands = 1.4
  for u in [Me, Friend, Foe]:
    result.v.now.units[u] = UnitSeen(kind: HeroUnit, isSeen: true, alive: true, hp: 1000,
      maxHp: 1000, team: if u == Foe: 1 else: 0, where: Ground,
      hero: if u == Foe: Nox else: Halley, p: point(float32(u), 0))
  result.d.show result.s, Play

proc tick(g: var Stage) =
  ## The next tick, with the events that have been added to `now`.
  g.v.now.tick = g.v.was.tick + 1
  g.d.hear g.s, g.v, Point()
  g.v.was = g.v.now
  g.v.now.events.len = 0

proc frame(g: var Stage) =
  var mix = default(Stereo)
  g.d.update g.s, g.v, SoundFrame(), [], Frame
  for i in 0..1: g.s.mixBlock mix

proc settled(): Stage {.raises.} =
  ## Hellos are over and forgotten.
  result = newStage()
  for i in 0 ..< 200:
    result.tick
    result.frame
  result.s.requests.shrink 0

proc calmDown(g: var Stage; empty: Snapshot) =
  ## For the next event: nobody does anything for a while.
  let tick = g.v.now.tick
  g.v.now = empty
  g.v.now.tick = tick
  g.v.was = g.v.now
  for i in 0 ..< 40:
    g.tick
    g.frame
  g.s.requests.shrink 0

func hears(g: Stage; name: SoundName; isLoop = false): bool =
  result = false
  for i in 0 ..< g.s.requests.len:
    if g.s.requests[i].name == name and g.s.requests[i].loop == isLoop: result = true

# Every kind

proc testEvents() {.raises.} =
  const Silent = {CastRefused, CardTaken, CrabsTurned, MoonFlipped, MoonFedUp, DawnBroke}
  var g = settled()
  let empty = g.v.now
  for kind in EventKind:
    g.calmDown empty
    g.s.band.go Sky
    var e = Event(kind: kind, unit: int8(Foe), other: int8(Friend), at: point(2, 0), amount: 9,
      slot: Q, fx: ThumpLand)
    case kind
    of MoonTurned: e.count = int16(ord(Drop))
    of HeroFalling: e.unit = int8(Me)
    of ShotBounced, ShotBanked: e.count = 1
    of ShotEnded:
      e.shot = Handle(index: 3, generation: 1)
      e.fate = Struck
      g.v.was.shots.add ShotSeen(handle: e.shot, kind: HalleyComet)
    else: discard
    let before = g.s.voices.count
    g.v.now.events.add e
    g.tick
    if kind == HeroFalling: check g.s.band.scene == Day, "falling"
    elif kind == ShotBounced:
      # It is a note of the band's chord, which `requests` doesn't list.
      check g.s.voices.count > before, "bounced"
    else: check (g.s.requests.len == 0) == (kind in Silent), $kind

proc testEffects() {.raises.} =
  var g = settled()
  let empty = g.v.now
  for fx in Fx:
    g.calmDown empty
    g.v.now.events.add Event(kind: FxShown, fx: fx, unit: int8(Foe), at: point(2, 0))
    g.tick
    case soundOf(fx)
    of Some(name): check g.hears(name) and g.s.requests.len == 1, $fx
    of None(): check g.s.requests.len == 0, $fx
  g.calmDown empty
  g.v.now.events.add Event(kind: FxShown, fx: NoxClaw, unit: int8(Foe), count: 1)
  g.tick
  check g.hears(NoxAmbush)

# Things that last

proc testLoops() {.raises.} =
  ## Every loop starts with its thing and falls silent after it.
  var g = settled()
  let before = g.s.voices.count
  var expected: seq[SoundName] = @[KhepSunLoop, ThumpBassWave, LaikaSputnikLoop,
    ItemHottrailLoop, CrabLoop, ItemSkatesLoop, MoonRollLoop]
  let empty = g.v.now
  for kind in ShotKind:
    g.v.now.shots.add ShotSeen(handle: Handle(index: int16(ord(kind)), generation: 1),
      kind: kind, by: int8(Foe), team: 1)
    case flightOf(kind)
    of Some(name): expected.add name
    of None(): discard
  let one = Handle(index: 1, generation: 1)
  g.v.now.zones.add ZoneSeen(handle: one, kind: KhepSun, by: int8(Foe), team: 1, r: 3)
  g.v.now.waves.add WaveSeen(handle: one, kind: ThumpBass, by: int8(Foe), front: 2,
    strength: 1)
  g.v.now.tracks.add TrackSeen(handle: one, kind: ItemHotTrail, by: int8(Foe), grows: true)
  g.v.now.units[FirstProp] = UnitSeen(kind: PropUnit, isSeen: true, alive: true,
    prop: LaikaSputnik, handle: one, owner: int8(Foe))
  g.v.now.units[CrabPlace] = UnitSeen(kind: CrabUnit, isSeen: true, alive: true)
  g.v.now.crab.hauls = true
  g.v.now.units[Foe].flags = {Rocket}
  g.v.now.moon.phase = Play
  g.v.now.units[MoonPlace] = UnitSeen(kind: MoonUnit, isSeen: true, alive: true, v: point(5, 0))
  g.tick
  g.frame
  for name in expected: check g.hears(name, isLoop = true), $name
  for i in 0 ..< 60:
    g.tick
    g.frame
  # Most are an enemy's, and drowned by the moon.
  check g.s.voices.count > before
  let tick = g.v.was.tick
  g.v.now = empty
  g.v.was = empty
  g.v.was.tick = tick
  g.s.requests.shrink 0
  for i in 0 ..< 400:
    g.tick
    g.frame
  # The crowd calms down for longer than that.
  check g.s.voices.count <= before + 1, "a loop goes on"

proc testZones() {.raises.} =
  ## A warning, then the strike; none if it is called off.
  for isCalledOff in [false, true]:
    var g = settled()
    let empty = g.v.now.zones
    var zone = ZoneSeen(handle: Handle(index: 1, generation: 1), kind: KhepSun, r: 3, team: 1,
      by: int8(Foe), wait: 0.5)
    g.v.now.zones.add zone
    g.tick
    check g.hears(KhepSunWarn) and not g.hears(KhepSunGo)
    if isCalledOff: g.v.now.zones = empty
    else: g.v.now.zones.items[0].wait = 0
    g.tick
    check g.hears(KhepSunGo) != isCalledOff
    check g.hears(KhepSunGone) == isCalledOff

proc testSteps() {.raises.} =
  ## Others are heard only by who hides.
  var g = settled()
  let treads = [Tread(unit: Me, speed: 5, feet: 2, landed: [true, false, false, false]),
    Tread(unit: Friend, speed: 5, feet: 2, landed: [false, true, false, false])]
  g.d.update g.s, g.v, SoundFrame(), treads, Frame
  var steps = 0
  for i in 0 ..< g.s.requests.len:
    if g.s.requests[i].name in {StepHalley, StepGrass}: inc steps
  check steps == 1
  g.v.now.units[Me].flags = {Invisible}
  for i in 0 ..< 60:
    g.tick
    g.frame
  check g.hears(MeHide)
  g.s.requests.shrink 0
  g.d.update g.s, g.v, SoundFrame(), treads, Frame
  steps = 0
  for i in 0 ..< g.s.requests.len:
    if g.s.requests[i].name in {StepHalley, StepGrass}: inc steps
  check steps == 2

proc testHiding() {.raises.} =
  ## An attack gives the player away, and so do light and a foe who comes close.
  var g = settled()
  g.v.now.units[Me].flags = {Invisible}
  g.tick
  check g.hears(MeHide)
  g.v.now.events.add Event(kind: Attacked, unit: int8(Me), other: int8(Nobody))
  g.tick
  g.s.requests.shrink 0
  for i in 0 ..< 240:
    g.tick
    g.frame
  check g.hears(MeHide)
  g.v.now.units[Me].flags = {Invisible, InLight}
  g.tick
  check g.hears(MeSeen)
  g.v.now.units[Me].flags = {Invisible}
  for i in 0 ..< 240:
    g.tick
    g.frame
  g.s.requests.shrink 0
  g.v.now.isNoticed = true
  g.tick
  check g.hears(MeSeen)

proc testThreats() {.raises.} =
  ## One sound for each way that is shown, though the aim becomes a shot.
  var g = settled()
  var view = SoundFrame()
  view.ways.add Way(key: 7, wide: 0.5, soon: 0.2)
  for i in 0 ..< 40:
    if i == 10: view.ways.items[0].key = 3
    g.d.update g.s, g.v, view, [], Frame
  view.ways.items[0] = Way(key: 1, isWave: true, along: 1)
  g.d.update g.s, g.v, view, [], Frame
  var shots, waves = 0
  for i in 0 ..< g.s.requests.len:
    if g.s.requests[i].name == CoreIncoming: inc shots
    if g.s.requests[i].name == CoreRumble: inc waves
  check shots == 1 and waves == 1

proc testPause() {.raises.} =
  ## Nothing lasting is asked for but the crowd, and the clock goes on.
  var g = settled()
  g.v.now.units[Foe].flags = {Rocket}
  g.tick
  let before = g.s.now
  for i in 0 ..< 60: g.frame
  check g.hears(ItemSkatesLoop, isLoop = true)
  let voices = g.s.voices.count
  var mix = default(Stereo)
  for i in 0 ..< 60:
    g.d.update g.s, g.v, SoundFrame(isPaused: true), [], Frame
    for k in 0..1: g.s.mixBlock mix
  check g.s.voices.count < voices and g.s.now > before

proc testNight() {.raises.} =
  ## The music follows the moon, and hears of the last windows and of the heat.
  var g = settled()
  check g.s.band.scene == Scene.Day and not g.s.band.final and g.s.band.heat == 0
  g.v.now.windows = [2, 1]
  g.v.now.moon.warned = true
  g.v.now.moon.left = 5
  g.v.now.events.add Event(kind: MoonSoon, count: 1)
  for i in 0 ..< 180:
    g.tick
    g.frame
  check g.s.band.scene == Scene.Dusk and g.s.band.final
  g.v.now.moon.phase = MoonPhase.Drop
  g.v.now.events.add Event(kind: MoonTurned, unit: int8(Nobody),
    count: int16(ord(MoonPhase.Drop)))
  for i in 0 ..< 120:
    g.tick
    g.frame
  check g.s.band.scene == Scene.Moon
  # Far from a core, near it, and then unknown.
  g.v.now.moon.phase = MoonPhase.Play
  g.v.now.moon.side = 1
  g.v.now.moon.hitsIn = 9
  g.tick
  g.frame
  check g.s.band.heat == 0
  g.v.now.moon.hitsIn = 6.5
  g.tick
  g.frame
  check abs(g.s.band.heat - 0.5) < 1e-6
  g.v.now.moon.hitsIn = 2
  for i in 0 ..< 120:
    g.tick
    g.frame
  check g.s.band.heat == 1 and g.hears(CrowdStamp)
  g.v.now.moon.isHidden = true
  g.tick
  g.frame
  check g.s.band.heat == 0
  # A window more on each side, and the day comes back.
  g.v.now.windows = [2, 2]
  g.v.now.moon.phase = MoonPhase.Up
  g.v.now.moon.warned = false
  for i in 0 ..< 360:
    g.tick
    g.frame
  check g.s.band.scene == Scene.Day and not g.s.band.final

proc testVerdict() {.raises.} =
  var g = settled()
  g.v.now.events.add Event(kind: CoreSlammed, unit: int8(Me), other: 10, count: 0)
  g.v.now.events.add Event(kind: MatchOver, count: 0)
  g.tick
  check g.hears(Slam) and g.hears(SlamGood) and g.hears(UiWin) and not g.hears(UiLose)
  var strokes = 0
  for i in 0 ..< g.s.requests.len:
    if g.s.requests[i].name == SlamCount: inc strokes
  check strokes == CoreWindows
  # Another match may follow, whose ticks start anew.
  g.d.show g.s, Title
  g.d.show g.s, Play
  g.s.requests.shrink 0
  g.v.was.tick = 0
  g.v.now.events.add Event(kind: HeroKilled, unit: int8(Me), other: int8(Foe), count: 2)
  g.tick
  check g.hears(Kill) and g.hears(Streak2)

# A whole match

func isSame(a, b: World): bool =
  result = a.tick == b.tick and a.chance.seed == b.chance.seed and a.kills == b.kills
  for u in 0 ..< MaxUnits:
    if a.units[u].p != b.units[u].p or a.units[u].hp != b.units[u].hp or
        a.units[u].flags != b.units[u].flags:
      result = false

func botMatch(): MatchSetup =
  result = MatchSetup(seed: 7, selectFor: 0)
  for i in 0 ..< MaxSeats:
    result.seats[i].hasHero = true
    result.seats[i].hero = [Halley, Thump, Moss, Nox,
      Khep, Digby][i]

proc testSpectator() {.raises.} =
  ## One who only watches hears both teams.
  var played = newMatch(botMatch())
  var g = Stage(s: newSounds(madeUp()), d: newDirector(), v: Views())
  g.s.noting = true
  g.d.show g.s, Play
  var heard: array[6, int] = [0, 0, 0, 0, 0, 0]
  for i in 0 ..< 1500:
    played.decide
    played.stepMatch
    g.v.take played.world, Nobody, NoTeam
    g.s.requests.shrink 0
    g.d.hear g.s, g.v, Point()
    g.frame
    for k in 0 ..< g.s.requests.len:
      let by = g.s.requests[k].options.by
      if by in 0..5: inc heard[by]
  for u in 0..5: check heard[u] > 0, $u

proc testMatch() {.raises.} =
  ## A minute with bots: only seen enemies are heard, the match goes on as it
  ## does without a listener, nothing is allocated and no command to the mixer is lost.
  # Everybody is told of a knock-out and sees the mark of a landing.
  const News = {Flung, Kill..KillTheirs, CoreLandingWarn} + VoiceSounds
  var played = newMatch(botMatch())
  var alone = newMatch(botMatch())
  var g = Stage(s: newSounds(madeUp()), d: newDirector(), v: Views())
  g.s.requests = newSeqOfCap[Request](4096)
  g.d.show g.s, Play
  var mix = default(Stereo)
  var heard = 0
  var grown: int64 = 0
  for i in 0 ..< 3600:
    played.decide
    played.stepMatch
    alone.decide
    alone.stepMatch
    g.v.take played.world, Me, 0
    g.s.noting = i mod 2 == 0
    g.s.requests.shrink 0
    let memory = getOccupiedMem()
    g.d.hear g.s, g.v, g.v.now.units[Me].p
    g.d.update g.s, g.v, SoundFrame(focus: g.v.now.units[Me].p), [], Frame
    if i > 600 and not g.s.noting: grown += getOccupiedMem() - memory
    for k in 0..1: g.s.mixBlock mix
    for k in 0 ..< g.s.requests.len:
      let by = g.s.requests[k].options.by
      inc heard
      if by in 3..5 and not g.v.now.units[by].isSeen and not g.v.was.units[by].isSeen and
          g.s.requests[k].name notin News:
        check false, "a hidden one is heard: " & $g.s.requests[k].name & " at tick " & $i
  check heard > 250, $heard
  check isSame(played.world, alone.world), "listening changes the match"
  check grown == 0, "listening allocates"
  check g.s.load.missed == 0

proc testDirector*() {.raises.} =
  testEvents()
  testEffects()
  testLoops()
  testZones()
  testSteps()
  testHiding()
  testThreats()
  testPause()
  testNight()
  testVerdict()
  testSpectator()
  testMatch()
