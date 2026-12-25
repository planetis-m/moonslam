## Decides what is heard of a match: turns what the player may know into sounds,
## the crowd and the music. It reads `Views` and changes nothing in them.
##
## - `show` when the program's screen changes
## - `hear` after each tick, once `seen.take` has run
## - `update` once a frame, with or without a tick; it also runs the sounds
##
## `hear` has what happens: events, and things that come and go. `update` has what
## lasts: loops, which stop when nobody asks for them, volumes and the mood.
## The interface plays its own sounds with `sounds.play`. Times are seconds on the
## sound's clock.

import std/[math, opt]
import ../core/[points, pools, screens, ticks]
import ../game/[arena, defs, state]
import ../sound/[music, names, sounds, voices]
import cues, kept, seen

const LongAgo = -99.0

type
  SoundFrame* = object
    ## The picture in this frame.
    focus*: Point             ## the middle of it
    height*: float32 = 29.5   ## of the camera
    night*, eclipse*: float32 ## 0..1, how dark it is drawn
    isPaused*: bool
    ways*: List[6, Way]       ## `Effects.threats.ways`: what is about to hit the player

  Tread* = object
    ## The steps of a drawn hero or cardboard copy in this frame.
    unit*: MaybeUnit
    speed*: float32           ## metres a second that it is drawn to walk
    feet*: int
    landed*: array[4, bool]   ## the feet that have just come down
    isAirborne*: bool

  Person = object
    ## What the director remembers of a hero.
    spokeAt, criedAt, ultimateAt, landedAt: float64 = LongAgo
    pain, painAt: float64     ## health lost of late, as a share
    greets: bool              ## has said hello

  Director* = object
    screen: Screen = Title
    tick: int32               ## the last one heard
    people: array[MaxHeroes, Person]
    toldHello: array[HeroKind, float64]
    warnings: array[MaxZones, VoiceId] ## of zones that haven't struck
    voice, hello, thud, blow, beat, verdict: VoiceId
    talksUntil: float64       ## no other hero speaks before
    warned: List[6, int32]    ## keys of the ways shown in the last frame
    hiddenFor, foundUntil: float64
    bareUntil: float64        ## the player's attack has given them away
    isHidden, wasFound: bool
    hot, mood, stands: float64 ## 0..1: the fight, eased, and the crowd on its feet
    high: float64             ## 0..1: the player is up in the sky
    aimSide: int8             ## whose core the moon rolls to
    aimSince: float64
    aimLeft: int              ## seconds, as last counted
    beatAt, stampAt, otherStepAt: float64
    heldUntil: float64        ## the music doesn't change by itself before
    isOver: bool
    hasGuest: bool            ## a hero is shown in select and will say hello
    guest: HeroKind
    guestAt: float64

const
  Stranger = -2               ## made a sound, but the player can't tell who
  Ground = Ground             # also a word of the arena
  TapBelow: float32 = 3       ## kicks of the moon that are mere touches
  SignAfterSlam = 0.95
  TollAfterSlam = 1.9
  TollEvery = 0.55
  EndAfter = 3.7              ## the last slam
  MusicAfterEnd = 2.4
  WaysFor: float32 = 0.85     ## seconds that a way is drawn ahead
  TwinkleAfter: float32 = 1.5 ## a hero is flung out of sight
  TalkOne = 6.0               ## between two lines of a hero
  TalkAll = 2.5               ## and of anybody
  TalkHurt = 12.0
  MuchPain = 0.2
  LowHealth: float32 = 0.25
  StepGap = 0.12
  StepGapOthers = 0.11
  StepNoFeet = 0.38           ## of a hero without feet, heard in grass
  Rumours = {Kill..KillTheirs, Streak2..Streak5, CrabOurs, CrabTheirs, CrabLoop, CrabHit}

# Small questions

func clamped(x: float64; low = 0.0; high = 1.0): float64 = max(low, min(high, x))
func spot(p: Point): Spot = (x: p.x, z: p.z)
func keyOf(h: Handle): int = int(h.index) + int(h.generation) * 1024

func at(p: Point; by: int = Nobody; vol = 1.0; yours = false): PlayOptions =
  PlayOptions(placed: true, spot: spot(p), by: by, vol: float32(vol), yours: yours)

func maker(by: MaybeUnit): int = (if by == Nobody: Stranger else: int(by))

func isMe(s: Snapshot; u: int): bool = u != Nobody and u == s.me
func ourTeam(s: Snapshot): int8 = (if s.team == NoTeam: 0'i8 else: s.team)

func placeOf(v: Views; u: int): Point =
  ## Of one that may have been knocked out in this tick.
  if v.now.units[u].isSeen: v.now.units[u].p else: v.was.units[u].p

func isStanding(u: UnitSeen): bool = u.isSeen and u.alive and u.where == Ground

func amIn(s: Snapshot): bool = s.me != Nobody and s.units[s.me].isStanding
  ## Whether the player's hero is on the field.

func isAway(s: Snapshot): bool =
  s.me != Nobody and (not s.units[s.me].alive or s.units[s.me].where == Sky)

func isUnder(s: Snapshot; z: ZoneSeen): bool =
  ## Whether the player stands in an enemy's zone.
  s.amIn and z.team != s.team and within(s.units[s.me].p, z.p, z.r + 1)

func isAimedAtMe(s: Snapshot; by: MaybeUnit; aim: Point): bool =
  ## Whether an enemy's cast goes the player's way.
  if s.amIn and s.units[by].team != s.team:
    let way = relative(s.units[by].p, direction(s.units[by].p, aim), s.units[s.me].p)
    result = way.along > -1.5 and way.along < 24 and abs(way.side) < 2.2
  else: result = false

func isYoung(s: Sounds; id: VoiceId; age: float64): bool = s.now - s.voices.starts(id) < age

func excite(d: var Director; level: float64) = d.stands = max(d.stands, level)

proc play(s: var Sounds; cue: Opt[SoundName]; o: PlayOptions): VoiceId {.discardable.} =
  case cue
  of Some(name): result = s.play(name, o)
  of None(): result = VoiceId()

# Heroes speak

proc say(d: var Director; s: var Sounds; v: Snapshot; who: MaybeUnit; line: Line; p: Point;
    delay = 0.0): bool {.discardable.} =
  ## Unless this one or somebody else has just spoken.
  result = false
  let at = s.now + delay
  let isTired =
    case line
    of Hurt: at - max(d.people[who].spokeAt, d.people[who].criedAt) < TalkOne or
      at - d.people[who].criedAt < TalkHurt
    of Down: false
    of Hello, Glad: at - d.people[who].spokeAt < TalkOne
  let cutsIn = line == Down and (v.isMe(who) or s.voices.madeBy(d.voice) == who)
  if not d.isOver and not isTired and (at >= d.talksUntil or cutsIn) and
      at - d.people[who].ultimateAt >= TalkAll:
    var o = PlayOptions(by: who, delay: float32(delay))
    if not v.isMe(who):
      o.placed = true
      o.spot = spot(p)
    let voice = s.play(Lines[v.units[who].hero][line], o)
    if voice.isSome:
      hush s.voices, d.voice, 0.08
      d.voice = voice
      d.talksUntil = at + TalkAll
      if line == Hurt: d.people[who].criedAt = at
      else: d.people[who].spokeAt = at
      result = true

proc ache(d: var Director; s: var Sounds; v: Snapshot; who: MaybeUnit; share: float32; by: int;
    focus: Point) =
  ## A hero cries out when much hurts at once or little is left.
  let now = s.now
  let left = v.units[who].hp / v.units[who].maxHp
  let pain = d.people[who].pain * exp((d.people[who].painAt - now) / 0.3) + float64(share)
  d.people[who].pain = pain
  d.people[who].painAt = now
  let isLow = left > 0 and left < LowHealth and left + share >= LowHealth
  let cries =
    if v.isMe(who): pain > MuchPain or isLow
    else: isLow and (v.isMe(by) or within(v.units[who].p, focus, 14))
  if cries: say d, s, v, who, Hurt, v.units[who].p, 0.06

# Hits

proc heroHit(d: var Director; s: var Sounds; v: Snapshot; e: Event; focus: Point) =
  let u = e.other
  let share = if v.units[u].maxHp > 0: e.amount / v.units[u].maxHp else: 0'f32
  let isDot = Dot in e.marks
  let isShielded = Shielded in e.marks
  if u < MaxHeroes and v.units[u].isSeen and not isShielded: ache d, s, v, u, share, e.unit, focus
  let near =
    if v.isMe(u) or v.isMe(e.unit): 0.12
    elif within(e.at, focus, 16): 0.05
    else: 0.0
  d.hot = min(1.3, d.hot + near * (if isDot: 0.2 else: 1 + 2 * float64(share)))
  if v.isMe(u):
    if isDot:
      if s.gate("tick", 0.5): play s, HitTick, PlayOptions(vol: 1.5)
    elif isShielded: play s, HitShield, PlayOptions(vol: 1.3)
    elif share > 0.17 and s.gate("me", 0.12):
      play s, MeBig, PlayOptions(vol: min(1.15'f32, 0.55 + share * 1.4))
    elif (share > 0.03 or s.gate("scratch", 1)) and s.gate("me", 0.08):
      play s, MeHit, PlayOptions(vol: min(1.1'f32, 0.5 + share * 5))
  elif isDot:
    if s.gate("tick", 0.5, u + 1): play s, HitTick, at(e.at, maker(e.unit))
  elif isShielded: play s, HitShield, at(e.at, maker(e.unit))
  else:
    var name = if share > 0.1: HitHeavy else: HitLight
    if e.hurt == Basic and e.unit.isHero:
      name = Blows[v.units[e.unit].hero]
    play s, name, at(e.at, maker(e.unit),
      min(1.15, 0.65 + float64(share) * 2.4) * (if v.isMe(e.unit): 1.25 else: 1.0))

proc unitHit(d: var Director; s: var Sounds; v: Snapshot; e: Event; focus: Point) =
  if e.other == Nobody: return # the player can't tell whom
  let by = maker(e.unit)
  case v.units[e.other].kind
  of HeroUnit: heroHit d, s, v, e, focus
  of LighthouseUnit, CoreUnit:
    if e.unit != Nobody and s.now >= s.gateOpens("slam"):
      play s, HitBuild, at(e.at, by, clamped(0.6 + e.amount / 250))
  of CrabUnit:
    if e.unit != Nobody and s.gate("crab hit", if v.isMe(e.unit): 0.8 else: 1.4):
      play s, CrabHit, at(e.at, by, clamped(0.65 + e.amount / 300))
  of PropUnit, MoonUnit:
    if e.unit != Nobody: play s, HitLight, at(e.at, by, clamped(0.65 + e.amount / 300))

proc heroKilled(d: var Director; s: var Sounds; v: Snapshot; e: Event) =
  let fallen = e.other
  let isOurs = v.units[fallen].team != v.ourTeam
  let out1 = v.knockOuts[fallen]
  let isMine = v.me != Nobody and (v.isMe(e.unit) or v.me in out1.helpers)
  play s, Flung, (if v.isMe(fallen): at(e.at, vol = 0.7) else: at(e.at, fallen))
  play s, CoreTwinkle, PlayOptions(vol: 0.5, delay: TwinkleAfter)
  d.stands = 1
  if d.isOver: return
  if isMine: say d, s, v, v.me, Glad, v.units[v.me].p, 0.9
  else: say d, s, v, fallen, Down, e.at
  if v.me == Nobody:
    play s, KillOurs, at(e.at, vol = 0.8)
    crowd s, Ohh, 0.7, 0.1
  elif v.isMe(fallen):
    play s, MeDead
    dip s.voices, Music, 0.85, 1.6
    crowd s, Ohh, 0.8, 0.1
  else:
    s.play(if isMine: Kill elif isOurs: KillOurs else: KillTheirs)
    if e.count > 1:
      play s, SoundName(ord(Streak2) + min(5, int(e.count)) - 2), PlayOptions(delay: 0.55,
        vol: if v.isMe(e.unit): 1 elif isOurs: 0.75 else: 0.5)
    # The way has a corner for each bounce between its two ends.
    let isGreat = isOurs and (out1.offMoon or out1.way.len > 3 or e.count > 2)
    crowd s, (if isOurs: Cheer else: Groan),
      (if isMine: 0.9 else: 0.6) * (if isGreat: 1.4 else: 1.0), if isMine: 0.42 else: 0.12

# The moon

proc moonSoon(s: var Sounds; v: Snapshot) =
  const Aside: array[3, float32] = [0, -14, 14]
  let ears = s.voices.ears
  for i in 0..2:
    play s, LightsOut, PlayOptions(placed: true,
      spot: (x: ears.x + Aside[i] * ears.side, z: ears.z), delay: float32(i) * 0.5,
      vol: if i > 0: 0.7 else: 1)
  signal s, 3, Siren, 2, 0.12
  crowd s, Ohh, 0.8, 2
  want s.band, Dusk
  moonFalls s.band, float64(v.moon.left)

proc moonTurned(d: var Director; s: var Sounds; v: Snapshot; phase: MoonPhase) =
  case phase
  of Drop:
    let lands = float64(v.moon.lands)
    play s, MoonFall, PlayOptions(ends: float32(lands - 0.07))
    signal s, 3, MoonLand, 1, lands
    holdGate s, "land", s.now + lands + 0.6
    hush s.band, 0.2
    go s.band, Moon, lands
    d.heldUntil = s.now + lands
  of Back:
    if not d.isOver:
      go s.band, Sky, 1.9
      d.heldUntil = 0
  of Up, Play, Slam: discard

proc moonHit(d: var Director; s: var Sounds; v: Snapshot; e: Event) =
  if e.amount < TapBelow:
    if (if v.isMe(e.unit): s.gate("my tap", 0.12) else: s.gate("tap", 1.6)):
      play s, MoonTap, at(e.at, maker(e.unit))
  elif s.gate("blow", 0.06):
    if s.isYoung(d.blow, 1.2): hush s.voices, d.blow, 0.15
    var o = at(e.at, maker(e.unit), clamped(0.7 + e.amount / 20, 0, 1.3) *
      (if s.signalEnds > s.now: 0.7 else: 1.0))
    o.pitch = float32(s.rallyPitch)
    d.blow = s.play(MoonBlow, o)
  excite d, 0.5

proc goalSaved(d: var Director; s: var Sounds; v: Snapshot; e: Event) =
  let isOurs = e.unit != Nobody and v.units[e.unit].team == v.ourTeam
  if s.isYoung(d.blow, 0.1): hush s.voices, d.blow, 0.01
  if s.isYoung(d.beat, 0.1): hush s.voices, d.beat, 0.01
  let name = if isOurs: MoonSaveGood else: MoonSaveBad
  play s, name
  holdSignal s, 2, name, 0.7
  crowd s, (if isOurs: Cheer else: Groan), 0.9, 0.5
  if v.isMe(e.unit): say d, s, v, v.me, Glad, e.at, 1

proc coreSlammed(d: var Director; s: var Sounds; v: Snapshot; e: Event) =
  let side = v.lastSlam.team
  let isBad = side == v.team
  holdGate s, "slam", s.now + 0.4
  d.stands = 1
  silence s.voices, 0.03, {UiOver..UiLose}
  dip s.voices, Crowd, 1, 0.12
  play s, Slam, PlayOptions(vol: 1.35)
  crowd s, (if isBad: Sigh else: Roar), 1, 0.35
  hush s.band, 0.03
  d.heldUntil = s.now + 12
  signal s, 4, (if isBad: SlamBad else: SlamGood), 3, SignAfterSlam
  # A stroke for each window that the core has lost.
  for i in 0 ..< max(1, int(CoreWindows) - int(e.count)):
    play s, SlamCount, PlayOptions(delay: float32(TollAfterSlam + float64(i) * TollEvery))
  dip s.voices, Crowd, 0.45, 2.75, SignAfterSlam
  if v.me != Nobody and not v.lastSlam.isOwn and
      (v.lastSlam.by == v.me or v.me in v.lastSlam.helpers):
    say d, s, v, v.me, Glad, v.units[v.me].p, EndAfter

proc matchOver(d: var Director; s: var Sounds; v: Snapshot; winner: int8) =
  ## Quiet, then the band plays for the winner or the loser.
  if d.isOver: return
  let hasWon = v.team == NoTeam or v.team == winner
  d.isOver = true
  play s, DownCore, PlayOptions(delay: 0.45)
  cut s.voices, Rumours + VoiceSounds
  d.verdict = s.play(if hasWon: UiWin else: UiLose, PlayOptions(delay: float32(EndAfter)))
  d.heldUntil = s.now + EndAfter + MusicAfterEnd
  hush s.band, 0.3
  go s.band, (if hasWon: Scene.Win else: Scene.Lose), EndAfter + MusicAfterEnd
  crowd s, (if hasWon: Roar else: Sigh), 1, 1.35

# Events

func isGong(p: Point; r: float32): bool =
  result = false
  for i in 0..<len(TheArena.gongs):
    if within(TheArena.gongs[i].a, p, TheArena.gongs[i].r + r): result = true

proc shown(s: var Sounds; v: Snapshot; e: Event) =
  let gap = gapOf(e.fx)
  # The end of the moon's fall has its own sound.
  let isLate = e.fx == CoreMoonDrop and not s.gate("land", 0.5)
  if not isLate and (gap == 0 or s.gate("fx", gap, ord(e.fx) * 64 + int(e.unit) + 1)):
    play s, soundOf(e.fx), (if e.fx == CoreMoonDrop: PlayOptions()
      else: at(e.at, maker(e.unit), yours = v.isMe(e.other)))
  # A blow out of the shade.
  if e.fx == NoxClaw and e.count == 1: play s, NoxAmbush, at(e.at, maker(e.unit))

proc shotEnded(s: var Sounds; v: Views; e: Event) =
  let i = find(v.was.shots, e.shot)
  if i < 0: return
  let shot = v.was.shots.items[i]
  case e.fate
  of Struck: play s, strikeOf(shot.kind), at(e.at, maker(shot.by))
  of AtWall:
    if shot.banks: play s, WallKnock, at(e.at, maker(shot.by), 0.5)
    if isGong(e.at, 0.6): play s, CoreGong, at(e.at, maker(shot.by), 0.4)
  of OutOfRange, Gone, Home: discard

proc happens(d: var Director; s: var Sounds; v: Views; e: Event; focus: Point) =
  let by = e.unit
  if v.now.isMe(by):
    if e.kind == Attacked or e.kind == HasCast:
      d.bareUntil = max(d.bareUntil, s.now + float64(e.amount + seconds(RevealFor)))
    elif e.kind == UnitHit and Dot notin e.marks:
      d.bareUntil = max(d.bareUntil, s.now + float64(seconds(RevealFor)))
  case e.kind
  of FxShown: shown s, v.now, e
  of HasCast:
    let hero = v.now.units[by].hero
    let name = if Repeated in e.marks: castAgain(hero, e.slot) else: Casts[hero][e.slot]
    play s, name, at(v.placeOf(by), by, yours = v.now.isAimedAtMe(by, e.at))
    if e.slot == R:
      excite d, 0.7
      d.people[by].ultimateAt = s.now
  of Attacked:
    var o = at(v.placeOf(by), by, yours = v.now.isMe(e.other))
    o.delay = e.amount
    play s, Casts[v.now.units[by].hero][Slot.Basic], o
  of CastStopped:
    cut s.voices, CastSounds, by = by, within = 0.8
    play s, Fizzle, at(e.at, by)
  of UnitHit: unitHit d, s, v.now, e, focus
  of HitBlocked:
    play s, Block, at(v.placeOf(e.other), int(e.other))
  of Healed:
    if s.gate("heal", 1.1, int(e.other)):
      play s, Heal, at(e.at, int(e.other), clamped(0.5 + e.amount / 120))
  of ShotBounced:
    bounce s, int(e.count), spot(e.at), maker(e.unit), e.other == Nobody and isGong(e.at, 1.6)
  of ShotBanked:
    if e.other != Nobody:
      let level = s.bank(int(e.count), spot(e.at), maker(e.unit),
        involved = v.now.isMe(e.unit) or v.now.isMe(e.other), near = within(e.at, focus, 26))
      excite d, 0.25 * float64(level)
  of ShotEnded: shotEnded s, v, e
  of Airborne:
    play s, SoundName.Air, (if v.now.isMe(e.other): PlayOptions() else: at(e.at, int(e.other)))
  of Teleported: play s, Tp, at(e.at, by)
  of WaveCleared:
    play s, Cleared, (if v.now.isMe(by): PlayOptions() else: at(e.at, by, 0.7))
  of Hopped: play s, Hop, at(e.at, by)
  of HeroFalling:
    if v.now.isMe(by) and (s.band.scene == Sky or s.band.scene == Select):
      go s.band, Day, float64(seconds(LandingFor))
  of HeroKilled: heroKilled d, s, v.now, e
  of RopeTaken:
    signal s, 1, (if e.count == int16(v.now.ourTeam): CrabOurs else: CrabTheirs), 0.7
    if v.now.isMe(by): say d, s, v.now, by, Glad, v.now.units[by].p, 1
  of MoonSoon: moonSoon s, v.now
  of MoonTurned: moonTurned d, s, v.now, MoonPhase(e.count)
  of MoonHit: moonHit d, s, v.now, e
  of MoonThudded:
    if e.amount > 5.5: d.thud = s.play(MoonWall, at(e.at, vol = clamped(0.3 + e.amount / 14)))
  of PostRung:
    if s.isYoung(d.thud, 0.1): hush s.voices, d.thud, 0.01
    let isFresh = s.gate("post", 7)
    play s, MoonPost, PlayOptions(vol: if isFresh: 1 else: 0.6)
    holdSignal s, 2, MoonPost, 0.6
    if isFresh: crowd s, Ohh, 1, 0.5
  of GoalSaved: goalSaved d, s, v.now, e
  of Squeezed:
    play s, MoonSqueeze, at(e.at, by)
    crowd s, Laugh, 0.9, 0.35
  of CoreSlammed: coreSlammed d, s, v.now, e
  of MatchOver: matchOver d, s, v.now, int8(e.count)
  # The interface answers the player's keys and cards; the rest is only seen.
  of CastRefused, CardTaken, CrabsTurned, MoonFlipped, MoonFedUp, DawnBroke: discard

# Things that come and go

proc zoneCame(d: var Director; s: var Sounds; v: Snapshot; zone: ZoneSeen) =
  if zone.wait > 0:
    var o = at(zone.p, maker(zone.by), yours = v.isUnder(zone))
    o.ends = max(0.05'f32, zone.wait)
    if zone.kind == CoreLanding and v.isMe(zone.by): o.placed = false
    d.warnings[zone.handle.index] = s.play(warningOf(zone.kind), o)

proc hearZones(d: var Director; s: var Sounds; v: Views) =
  for i in 0..<v.now.zones.len:
    let zone = v.now.zones.items[i]
    let j = find(v.was.zones, zone.handle)
    if j < 0: zoneCame d, s, v.now, zone
    if zone.wait <= 0 and (j < 0 or v.was.zones.items[j].wait > 0):
      play s, strikeOf(zone.kind), at(zone.p, maker(zone.by), yours = v.now.isUnder(zone))
  for i in 0..<v.was.zones.len:
    let zone = v.was.zones.items[i]
    if find(v.now.zones, zone.handle) < 0:
      # Some strike in the tick in which they end.
      if zone.wait > 1.5 * TickTime: hush s.voices, d.warnings[zone.handle.index], 0.15
      elif zone.wait > 0:
        play s, strikeOf(zone.kind), at(zone.p, maker(zone.by), yours = v.now.isUnder(zone))
      if zone.kind == KhepSun: play s, KhepSunGone, at(zone.p, maker(zone.by))

proc hearWaves(s: var Sounds; v: Views) =
  for i in 0..<v.now.waves.len:
    let wave = v.now.waves.items[i]
    let j = find(v.was.waves, wave.handle)
    if wave.wait <= 0 and (j < 0 or v.was.waves.items[j].wait > 0):
      var o = at(wave.p, maker(wave.by), clamped(wave.strength, 0.3, 1.4))
      if wave.strength < 1: o.far = 0.6
      play s, soundOf(wave.kind), o

proc hearHeroes(s: var Sounds; v: Views) =
  ## What starts on a hero without an event.
  for u in 0..<MaxUnits:
    if v.now.units[u].kind == HeroUnit and v.now.units[u].isStanding and v.was.units[u].isSeen and
        v.was.units[u].handle == v.now.units[u].handle:
      let fresh = v.now.units[u].flags - v.was.units[u].flags
      let o = at(v.now.units[u].p, if v.now.isMe(u): Nobody else: u)
      if Stun in fresh: play s, SoundName.Stun, o
      if Root in fresh: play s, SoundName.Root, o
      if UmbrellaUp in fresh: play s, ItemUmbrellaReady, at(v.now.units[u].p, u)
  if v.now.amIn and v.now.units[v.now.me].hero == Nox:
    let was = v.was.units[v.now.me].look
    let look = v.now.units[v.now.me].look
    if look[3] > 0.5 and was[3] <= 0.5 and s.gate("nox again", 0.4): play s, NoxAgain
    if look[0] > 0.5 and was[0] <= 0.5 and s.gate("nox hide", 5): play s, NoxHide
    if look[2] <= 0 and was[2] > 0 and s.gate("nox dawn", 0.4): play s, NoxDawn

proc greet(d: var Director; s: var Sounds; v: Snapshot) =
  ## The player's hero says hello on landing, the others after it.
  let hasGreeted = v.me == Nobody or d.people[v.me].greets
  for u in 0..<MaxHeroes:
    if v.units[u].isStanding:
      if d.people[u].landedAt < 0: d.people[u].landedAt = s.now
      if not d.people[u].greets and s.now < d.people[u].landedAt + 4 and
          (v.isMe(u) or hasGreeted):
        # The others try only once.
        let isHeard = d.say(s, v, u, Hello, v.units[u].p, 0.4)
        d.people[u].greets = isHeard or not v.isMe(u)

proc hide(d: var Director; s: var Sounds; v: Snapshot) =
  ## Whether the player is hidden, as far as they can know it.
  var isCovered, isFound = false
  if v.amIn and not d.isOver:
    let flags = v.units[v.me].flags
    isCovered = Invisible in flags or grassAt(v.units[v.me].p) >= 0
    isFound = isCovered and (v.isNoticed or Revealed in flags or InLight in flags)
  if not isCovered: d.hiddenFor = s.now
  if isFound and (d.isHidden or s.now - d.hiddenFor > 0.16): d.foundUntil = s.now + 0.6
  if not isCovered: d.foundUntil = 0
  let found = s.now < d.foundUntil
  let hidden = isCovered and not isFound and not found and s.now >= d.bareUntil
  if hidden and not d.isHidden:
    play s, MeHide, PlayOptions(vol: if s.gate("hide", 2.5): 1 else: 0.5)
  elif found and not d.wasFound:
    play s, MeSeen, PlayOptions(vol: if s.gate("seen", 2.5): 1 else: 0.5)
  elif not isCovered and d.isHidden:
    play s, MeLeave, PlayOptions(vol: if s.gate("leave", 2.5): 1 else: 0.5)
  d.isHidden = hidden
  d.wasFound = found

# From outside

proc newDirector*(): Director =
  result = Director(aimSide: NoTeam, aimLeft: 9, high: 1)
  for hero in HeroKind: result.toldHello[hero] = LongAgo

proc begin(d: var Director; s: var Sounds) =
  ## Forgets the last match.
  let screen = d.screen
  d = newDirector()
  d.screen = screen
  restart s

proc hear*(d: var Director; s: var Sounds; v: Views; focus: Point) =
  ## After each tick; `focus` is the middle of the picture.
  if v.now.tick <= d.tick or d.tick == 0: begin d, s
  d.tick = v.now.tick
  s.voices.me = v.now.me
  for i in 0..<v.now.events.len: happens d, s, v, v.now.events.items[i], focus
  if v.was.tick > 0:
    if not d.isOver:
      hearZones d, s, v
      hearWaves s, v
    hearHeroes s, v
  greet d, s, v.now
  hide d, s, v.now

proc show*(d: var Director; s: var Sounds; screen: Screen) =
  ## Which screen is on, as often as you like.
  if screen != d.screen:
    let was = d.screen
    d.screen = screen
    case screen
    of Title:
      silence s.voices, 0.4, {UiOver..UiLose}
      hush s.voices, d.verdict, 0.2
      if was in {Screen.Play, Verdict, Podium}: go s.band, Title, 0.4
      else: want s.band, Title
    of Select: want s.band, Select
    of Play:
      # The next match counts its ticks from the start.
      d.tick = 0
      d.heldUntil = 0
      want s.band, Sky
    of Loading, Verdict, Podium: discard

proc introduce*(d: var Director; s: var Sounds; hero: HeroKind) =
  ## The player points at a hero in select, who says hello, but not again soon.
  if not d.hasGuest or d.guest != hero:
    hush s.voices, d.hello, 0.1
    d.hasGuest = true
    d.guest = hero
    d.guestAt = s.now + 0.25

proc greetGuest(d: var Director; s: var Sounds) =
  if d.screen != Select: d.hasGuest = false
  elif d.hasGuest and s.now >= d.guestAt and s.now >= d.toldHello[d.guest] + TalkOne:
    d.guestAt = high(float64)
    d.hello = s.play(Lines[d.guest][Hello], PlayOptions(front: true))
    d.toldHello[d.guest] = s.now

# What lasts

proc keepThings(s: var Sounds; v: Snapshot) =
  const Steps: array[4, float64] = [0.0, 5, 7, 12] # semitones a bounce
  for i in 0..<v.shots.len:
    let shot = v.shots.items[i]
    case flightOf(shot.kind)
    of Some(name):
      var o = at(shot.p, maker(shot.by), 1 + 0.15 * float64(shot.bounces))
      o.pitch = float32(pow(2, Steps[min(3, int(shot.bounces))] / 12))
      loop s, name, keyOf(shot.handle), o
    of None(): discard
  for i in 0..<v.zones.len:
    let zone = v.zones.items[i]
    if zone.kind == KhepSun and zone.wait <= 0:
      loop s, KhepSunLoop, keyOf(zone.handle), at(zone.p, maker(zone.by))
  for i in 0..<v.waves.len:
    let wave = v.waves.items[i]
    if wave.kind == ThumpBass and wave.wait <= 0:
      # It is heard from its nearest point.
      let ears = point(s.voices.ears.x, s.voices.ears.z)
      let p = offset(wave.p, direction(wave.p, ears), min(wave.front, distance(wave.p, ears)))
      loop s, ThumpBassWave, keyOf(wave.handle), at(p, maker(wave.by))
  for i in 0..<v.tracks.len:
    let track = v.tracks.items[i]
    if track.grows:
      case loopOf(track.kind)
      of Some(name):
        loop s, name, keyOf(track.handle),
          at(offset(track.p, track.dir, track.head), maker(track.by))
      of None(): discard

proc keepUnits(s: var Sounds; v: Snapshot) =
  const Pitches: array[4, float32] = [1.15, 1, 0.88, 0.78] # by the size of Khep's ball
  for u in 0..<MaxUnits:
    let unit = v.units[u]
    case unit.kind
    of HeroUnit:
      if unit.isStanding:
        if Rocket in unit.flags: loop s, ItemSkatesLoop, u, at(unit.p, u)
        if unit.hero == Digby and Under in unit.flags: loop s, DigbyBurrow, u, at(unit.p, u)
        if unit.hero == Khep and not unit.isPaper:
          if Hero1 in unit.flags:
            var o = at(unit.p, u)
            o.pitch = Pitches[max(0, min(3, int(unit.look[0])))]
            loop s, SoundName.KhepRide, u, o
          if Hero2 in unit.flags:
            loop s, KhepPush, u, at(v.units[MoonPlace].p, u,
              clamped(v.units[MoonPlace].v.length / 7, 0.3))
    of PropUnit:
      if unit.isSeen and unit.alive:
        case loopOf(unit.prop)
        of Some(name): loop s, name, keyOf(unit.handle), at(unit.p, maker(unit.owner))
        of None(): discard
    of CrabUnit:
      if unit.alive and v.crab.hauls:
        loop s, CrabLoop, 0, at(unit.p, vol = clamped(0.6 + unit.v.length / 2))
    of MoonUnit, LighthouseUnit, CoreUnit: discard

func side(v: Snapshot): int8 =
  ## Whose core the moon rolls to, if the player may know.
  if v.moon.phase == Play and not v.moon.isHidden: v.moon.side else: NoTeam

proc keepMoon(d: var Director; s: var Sounds; v: Snapshot) =
  ## Its rumble, and the last five seconds before a core.
  let speed = float64(v.units[MoonPlace].v.length)
  if v.moon.phase == Play and speed > 0.4:
    let share = clamped(speed / 13)
    var o = at(v.units[MoonPlace].p, vol = 0.25 + 0.85 * pow(share, 0.7))
    o.pitch = float32(0.85 + 0.35 * share)
    loop s, MoonRollLoop, 0, o
  let left = int(ceil(v.moon.hitsIn))
  if v.side != d.aimSide:
    d.aimSide = v.side
    d.aimSince = s.now
    d.aimLeft = 9
  elif d.aimSide != NoTeam and s.now > d.aimSince + 1:
    if left in 1..5 and left < d.aimLeft and s.gate("beat", 0.85):
      let after = max(s.voices.starts(d.blow) + 0.25, s.signalEnds)
      d.beat = s.play(MoonTick, PlayOptions(delay: float32(clamped(after - s.now, 0, 0.6))))
    d.aimLeft = left

proc keepSelf(d: var Director; s: var Sounds; v: Snapshot) =
  ## The heartbeat of a player with little health left, on the music's beat.
  if v.amIn and not d.isOver:
    let health = float64(v.units[v.me].hp / v.units[v.me].maxHp)
    if health > 0 and health < 0.3:
      let isDying = health < 0.15
      let beat = s.band.nextBeat(if isDying: 8.0 else: 16.0)
      if beat > d.beatAt + (if isDying: 0.7 else: 1.3) and beat - s.now < 0.12:
        d.beatAt = beat
        play s, MeHeart, PlayOptions(delay: float32(beat - s.now),
          vol: float32(0.6 + 0.5 * (1 - health / 0.3)))

proc feel(d: var Director; s: var Sounds; v: Snapshot; view: SoundFrame; dt: float64) =
  ## The tension: it picks the music and moves the crowd.
  let isIn = v.amIn
  let place = if isIn: v.units[v.me].p else: view.focus
  var threat = 0.0
  for u in 0..<MaxHeroes:
    if v.units[u].isStanding and (v.me == Nobody or v.units[u].team != v.team):
      threat += clamped((17 - distance(v.units[u].p, place)) / 7)
  if v.me != Nobody:
    for i in 0..<v.eyes.len: threat += clamped((17 - distance(v.eyes.items[i].p, place)) / 7)
  d.hot = max(0.0, d.hot - dt * (0.13 + 0.12 * d.hot))
  let isHurt = isIn and v.units[v.me].hp < v.units[v.me].maxHp * 0.3
  let tension =
    if v.me != Nobody and not isIn: 0.0
    else: clamped(min(0.4, threat * 0.17) + d.hot * 0.55 + (if isHurt: 0.12 else: 0.0))
  d.mood += (tension - d.mood) * (1 - exp(-dt / (if tension > d.mood: 0.6 else: 3.5)))
  let isSoon = v.moon.phase == Up and v.moon.warned
  let heat = if v.side != NoTeam: clamped((9 - float64(v.moon.hitsIn)) / 5) else: 0.0
  let isFinal = v.windows[0] == 1 or v.windows[1] == 1
  s.band.heat = heat
  s.band.final = isFinal
  if s.now >= d.heldUntil and not d.isOver:
    s.band.want(
      if v.moon.phase in {MoonPhase.Play, Drop, Slam}: Scene.Moon
      elif isSoon: Dusk
      elif v.me != Nobody and not isIn and s.band.scene != Day: Sky
      else: Day)
  d.stands = max(0.0, d.stands - dt * 0.14)
  let roar = clamped(max(max(d.stands, d.mood * 0.6),
    if v.moon.phase == Play: 0.4 + 0.5 * heat else: 0.0))
  let hush = if isSoon: 0.4 else: 1.0
  loop s, CrowdMurmurLoop, 0, PlayOptions(vol: float32(hush * (1 - 0.4 * roar)))
  loop s, CrowdBuzzLoop, 0, PlayOptions(vol: float32(hush * pow(roar, 1.4) * 1.3))
  if isFinal and not d.isOver and ((isSoon and s.band.scene == Dusk) or
      (v.moon.phase == Play and s.band.scene == Moon)):
    let beat = s.band.nextBeat(8)
    if beat > d.stampAt + 0.4 and beat - s.now < 0.12:
      d.stampAt = beat
      play s, CrowdStamp, PlayOptions(delay: float32(beat - s.now))

func quiet(vol: float64): PlayOptions = PlayOptions(vol: if vol < 0.03: 0'f32 else: float32(vol))

proc keepAir(d: var Director; s: var Sounds; v: Snapshot; night, dt: float64) =
  let goal =
    if v.isAway: 1.0
    elif v.me != Nobody and v.units[v.me].where == Falling: 0.6
    else: 0.0
  d.high += (goal - d.high) * (1 - exp(-dt / 0.6))
  let low = sqrt(max(0.0, 1 - d.high))
  loop s, AirDayLoop, 0, quiet(low * sqrt(clamped(1 - night)))
  loop s, AirNightLoop, 0, quiet(low * sqrt(clamped(night)))
  loop s, AirSkyLoop, 0, quiet(sqrt(clamped(d.high)))

proc setLevels(d: Director; s: var Sounds; v: Snapshot; view: SoundFrame) =
  ## How loud the world is from where the player is.
  let isAway = v.isAway
  let ease = if view.isPaused: 0.1 else: 0.3
  let world =
    if view.isPaused: 0.0
    elif d.isOver: (if s.now > d.heldUntil: 0.4 else: 1.0)
    elif isAway: 0.8
    else: 1.0
  level s.voices, World, world, ease
  level s.voices, Signs, (if isAway and not view.isPaused: 1.0 else: world), ease
  level s.voices, Crowd, (if isAway: 0.7 else: 1.0) * (1 - 0.6 * float64(view.eclipse)) *
    (if view.isPaused: 0.3 else: 1.0)
  s.voices.veil(if d.isHidden: 1.0 else: 0.0)

proc walk(d: var Director; s: var Sounds; v: Snapshot; treads: openArray[Tread]) =
  ## Steps of others are only heard while the player hides.
  for i in 0..<len(treads):
    let tread = treads[i]
    let isMine = v.isMe(tread.unit)
    let isOn = v.units[tread.unit].isStanding and tread.speed >= 1 and not tread.isAirborne and
      (isMine or d.isHidden)
    var foot = -1
    for k in 0..<min(tread.feet, 4):
      if tread.landed[k]: foot = k
    let isInGrass = isOn and grassAt(v.units[tread.unit].p) >= 0
    if tread.feet == 0 and isInGrass: foot = 0
    if isOn and foot >= 0 and
        s.gate("step", (if tread.feet == 0: StepNoFeet else: StepGap), tread.unit) and
        (isMine or s.now - d.otherStepAt >= StepGapOthers):
      if not isMine: d.otherStepAt = s.now
      let p = v.units[tread.unit].p
      play s, (if isInGrass: some(StepGrass) else: stepOf(v.units[tread.unit].hero)),
        at(p, tread.unit, (0.5 + 0.5 * clamped(tread.speed / 5)) *
          (if foot mod 2 == 1: 0.75 else: 1.0) * (if isMine: 1.0 else: 0.8))

proc warn(d: var Director; s: var Sounds; ways: List[6, Way]) =
  ## When `picture/threats` begins to show a way, but not for the moon's: it rolls
  ## loud enough. An aim turns into a shot with another key, hence the gate.
  for i in 0..<ways.len:
    let way = ways.items[i]
    var isKnown = way.wide >= MoonRadius
    for k in 0..<d.warned.len:
      if d.warned.items[k] == way.key: isKnown = true
    if not isKnown and s.gate("threat", WaysFor, ord(way.isWave)):
      if way.isWave: play s, CoreRumble, PlayOptions(ends: max(0.1'f32, way.along))
      else:
        var o = at(way.p)
        o.ends = max(0.1'f32, (1 - way.soon) * WaysFor)
        play s, CoreIncoming, o
  d.warned.len = 0
  for i in 0..<ways.len: add d.warned, ways.items[i].key

proc update*(d: var Director; s: var Sounds; v: Views; view: SoundFrame; treads: openArray[Tread];
    dt: float32) =
  ## Once a frame, also in menus, where `v` isn't looked at. Runs the sounds, too.
  let time = float64(min(0.1'f32, dt))
  case d.screen
  of Title, Select:
    if s.band.scene == Off:
      s.band.go(if d.screen == Select: Scene.Select else: Title)
    let world = if d.screen == Select: 0.16 else: 0.34
    level s.voices, World, world
    level s.voices, Signs, world
    level s.voices, Crowd, 0.35
    veil s.voices, 0
    loop s, CrowdMurmurLoop, 0
  of Loading: discard
  of Play, Verdict, Podium:
    if d.tick > 0:
      s.voices.ears = Ears(x: view.focus.x, z: view.focus.z,
        side: if v.now.team == 1: -1 else: 1,
        wide: max(1'f32, min(3.5'f32, view.height / 29.5)))
      if not view.isPaused:
        if not d.isOver:
          keepThings s, v.now
          keepUnits s, v.now
        keepMoon d, s, v.now
        keepSelf d, s, v.now
        keepAir d, s, v.now, float64(view.night), time
        walk d, s, v.now, treads
        warn d, s, view.ways
      feel d, s, v.now, view, (if view.isPaused: 0.0 else: time)
      setLevels d, s, v.now, view
  greetGuest d, s
  update s
