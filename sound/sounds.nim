## The game's sound: open it once, `play` sounds by name, ask for the loops you
## want and call `update` once per frame.
##
## What is heard is decided here, on the game's thread (`voices`, `music`); the
## mixing runs on SDL's audio thread (`mixer`, `output`), and a third thread reads
## the music (`decks`). The game's side sends the mixer commands and reads its
## clock, nothing else.

import std/[math, os, paths]
import kit/ffi/sdl_core
import ../core/kinds
import bank, decks, mixer, music, names, notes, output, pieces, ramps, voices

export voices.Bus, voices.Ears, voices.PlayOptions,
  voices.Spot, voices.VoiceId, voices.isSome
export music.Scene
export names
export pieces.Style

const
  WallLow = 68
  WallHigh = 95
  WallStep = 3
  WallLevel = -17.0
  RallyGap = 3.5                # seconds
  RallySteps: array[5, float64] = [0.0, 2, 4, 5, 7] # semitones
  Gates = 128

type
  Reaction* {.pure.} = enum
    ## What the crowd can do.
    Roar, Sigh, Cheer, Groan, Ohh, Laugh

  Request* = object
    ## Something the game wanted to be heard, whether or not it was.
    name*: SoundName
    options*: PlayOptions
    loop*: bool

  Gate = object
    key: uint32
    opens: int64

  Sounds* = object
    voices*: Voices
    band*: Band
    noting*: bool               ## for tests: adds to `requests`
    requests*: seq[Request]
    mixer: Mixer
    output: nil Output
    loudness: float64           # the player's volume setting
    gates: array[Gates, Gate]
    justAt: array[SoundName, int64]
    justSpot: array[SoundName, Spot]
    crowdTill, crowdLoud: float64
    signRank: int
    signName: SoundName
    signTill: float64
    rallyAt: float64
    rallyCount: int

const LongAgo = -9 * int64(Rate)

proc unread(file: Path; e: ErrorCode) {.raises, noreturn.} =
  var text = "read " & $file & ": " & $e
  SDL_SetError "%s", toCString(text)
  raise e

proc newSounds*(bank: sink Bank; style = Style.Brass; seed = 1'u32): Sounds {.raises.} =
  ## Sound that nobody plays: `mixBlock` gives it. `seed` varies which day piece
  ## comes first.
  let mixer = newMixer(bank)
  result = Sounds(voices: newVoices(mixer), band: newBand(mixer, style, seed), mixer: mixer,
    loudness: 1, signName: SoundName.Siren, rallyAt: -9)
  for name in SoundName: result.justAt[name] = LongAgo

proc openSounds*(bank: sink Bank; music: Path; style = Style.Brass; seed = 1'u32): Sounds
    {.raises.} =
  ## Plays `bank` and its tunes, which are in the folder `music`. Raises
  ## `ResourceExhaustedError` when there is no sound card.
  result = newSounds(bank, style, seed)
  prepare result.mixer.reader, result.mixer.bank, music
  result.mixer.reader.start
  result.output = openOutput(result.mixer)

proc openSounds*(art: Path; style = Style.Brass; seed = 1'u32): Sounds {.raises.} =
  ## Plays `sounds.pack`, which `tools/bake_sounds.nim` makes, and `music` of the art
  ## folder. Raises `ResourceExhaustedError` when there is no sound card, and another
  ## error, with the file in `SDL_GetError`, when one is missing or can't be read.
  let file = art / path"sounds.pack"
  var bank = newBank()
  try: bank = loadBank(file)
  except ErrorCode as e: unread file, e
  for style in Style:
    for part in Part:
      let tune = art / path"music" / path(bank.tunes[style][part].file)
      if not fileExists($tune): unread tune, NameNotFound
  result = openSounds(bank, art / path"music", style, seed)

proc close*(s: var Sounds) =
  ## Falls silent and ends the threads.
  let output = s.output
  if output != nil: output.close
  s.mixer.reader.stop

proc load*(s: Sounds): tuple[blocks, late, longest, starved, missed: int] =
  ## How the mixing goes: see `output.load`; `starved` counts blocks without
  ## music in time, `missed` commands that were lost.
  result = (blocks: 0, late: 0, longest: 0, starved: s.mixer.starved, missed: s.mixer.missed)
  let output = s.output
  if output != nil:
    let (blocks, late, longest) = output.load
    result.blocks = blocks
    result.late = late
    result.longest = longest

func now*(s: Sounds): float64 = seconds(s.voices.now)
  ## The sound clock at the start of this frame, in seconds.

func muted*(s: Sounds): bool = s.loudness <= 0

# Playing

func findGate(s: Sounds; name: string; number: int): int =
  ## The gate's place, or that of one that is open and may be forgotten.
  let key = nameSeed(name) * 31 + uint32(number)
  result = 0
  var found = false
  for i in 0 ..< Gates:
    if not found:
      found = s.gates[i].key == key
      if found or s.gates[i].opens < s.gates[result].opens: result = i

func gateOpens*(s: Sounds; name: string; number = 0): float64 =
  ## When `gate` is next true, on the sound clock; before `now` if it is.
  let i = s.findGate(name, number)
  result = if s.gates[i].key == nameSeed(name) * 31 + uint32(number): seconds(s.gates[i].opens)
    else: -1.0

func holdGate*(s: var Sounds; name: string; until: float64; number = 0) =
  ## Keeps `gate` false until a time.
  s.gates[s.findGate(name, number)] = Gate(key: nameSeed(name) * 31 + uint32(number),
    opens: samples(until))

func gate*(s: var Sounds; name: string; seconds: float64; number = 0): bool =
  ## True at most once per `seconds` for each name and number.
  result = s.gateOpens(name, number) <= s.now
  if result: holdGate s, name, s.now + seconds, number

proc play*(s: var Sounds; name: SoundName; o = PlayOptions()): VoiceId {.discardable.} =
  ## Plays a sound once. Of two that start together at one spot, only the first
  ## is heard. Gives none when nothing plays.
  result = VoiceId()
  if s.loudness > 0:
    if s.noting: add s.requests, Request(name: name, options: o)
    let now = s.voices.now
    let near = hypot(o.spot.x - s.justSpot[name].x, o.spot.z - s.justSpot[name].z)
    let again = o.placed and o.delay == 0 and now - s.justAt[name] < Rate div 20 and
      near <= 1.2
    if not again:
      if o.placed:
        s.justAt[name] = now
        s.justSpot[name] = o.spot
      result = s.voices.play(name, o)

proc loop*(s: var Sounds; name: SoundName; key = 0; o = PlayOptions()) =
  ## Keeps a sound going, one for each `key`, as long as every frame asks for it.
  if s.voices.loop(name, key, o) and s.noting:
    add s.requests, Request(name: name, options: o, loop: true)

proc crowd*(s: var Sounds; reaction: Reaction; vol = 1.0; delay = 0.0) =
  ## The crowd reacts, unless it is busy with something bigger.
  const Weight: array[Reaction, float64] = [3.0, 3, 2, 1.7, 1.5, 1]
  const Names: array[Reaction, SoundName] = [CrowdRoar, CrowdSigh, CrowdCheer,
    CrowdGroan, CrowdOhh, CrowdLaugh]
  let at = s.now + delay
  let loud = Weight[reaction] * vol
  if at >= s.crowdTill or loud > s.crowdLoud:
    s.crowdTill = at + 1.1
    s.crowdLoud = loud
    s.play(Names[reaction], PlayOptions(vol: float32(vol), delay: float32(delay)))

proc signal*(s: var Sounds; rank: int; name: SoundName; seconds: float64;
    delay = 0.0) =
  ## Announces something. A higher `rank` cuts a lower one short; otherwise it
  ## waits its turn, or is dropped when that takes too long.
  var wait = delay
  let left = s.signTill - s.now - delay
  var heard = true
  if left > 0:
    if rank > s.signRank: s.voices.cut({s.signName})
    elif left > 1.2: heard = false
    else: wait += left
  if heard:
    s.play(name, PlayOptions(delay: float32(wait)))
    s.signRank = rank
    s.signName = name
    s.signTill = s.now + wait + seconds

func signalEnds*(s: Sounds): float64 = s.signTill
  ## When the last announcement ends, on the sound clock.

proc holdSignal*(s: var Sounds; rank: int; name: SoundName; seconds: float64) =
  ## Counts a sound that already plays as an announcement.
  s.signRank = rank
  s.signName = name
  s.signTill = s.now + seconds

proc wallNote(s: var Sounds; note: int; vol, delay: float64; o: PlayOptions;
    reach: float64) =
  ## A tuned knock; `note` is a MIDI number from the band's chord. `reach` 0 plays
  ## it at the listener.
  if note <= WallHigh + 2:
    let step = roundHalfUp(float64(min(note, WallHigh) - WallLow) / float64(WallStep))
    let base = WallLow + step * WallStep
    let name = SoundName(ord(SoundName.Wall68) + step)
    let h =
      if o.placed: s.voices.ears.hear(o.spot, reach)
      else: Hearing(vol: 1, pan: 0, far: 0)
    let loud = vol * h.vol * s.voices.share(name, o.by)
    if loud > 0.03 and s.mixer.bank.count[name] > 0:
      discard s.voices.start(name, int(s.mixer.bank.first[name]), loud,
        s.voices.now + samples(delay), h, PlayOptions(
        pitch: float32(pow(2, float64(note - base) / 12)), exact: true, by: o.by))

proc bounce*(s: var Sounds; count: int; spot: Spot; by: int; gong: bool) =
  ## A shot's `count`-th bounce. `gong` tells whether it struck one of the
  ## arena's gongs.
  let mine = by != Nobody and by == s.voices.me
  let reach = if mine: 60.0 else: 44.0
  let h = s.voices.ears.hear(spot, reach)
  let chord = s.band.chord
  let share = if mine: 1.0 else: 0.65
  if s.gate("bounce", 0.03, count * 2 + ord(mine)):
    let loud = WallLevel + 20 * log10(share * h.vol *
      s.voices.share(Wall71, by) + 1e-5)
    if mine or s.voices.room(Wall71, loud, by):
      s.wallNote(chord[min(5, max(1, count)) - 1],
        (0.75 + 0.1 * float64(min(4, count))) * share, 0,
        PlayOptions(placed: true, spot: spot, by: by), reach)
      if gong and (s.gate("gong", 3) or (mine and s.gate("my gong", 3))):
        s.voices.cut({CoreGong})
        s.play(CoreGong, PlayOptions(placed: true, spot: spot, by: by,
          vol: if mine: 1 else: 0.6))

proc bank*(s: var Sounds; count: int; spot: Spot; by: int;
    involved, near: bool): int {.discardable.} =
  ## A shot hits after `count` bounces. `involved`: the player shot it or was
  ## hit. `near`: within 26 of the camera's focus. Gives the size of the
  ## fanfare, 0 to 3.
  result = 0
  let most = min(3, count)
  if not involved and most == 1:
    discard s.play(Bank1, PlayOptions(placed: true, spot: spot, vol: 0.6, by: by))
  else:
    let first = s.gate("bank", 1.2, most * 2 + ord(involved))
    let level = if first: most else: 1
    result = level
    let vol = (if involved: 1.0 else: 0.88) * (if first: 1.0 else: 0.75)
    let chord = s.band.chord
    var notes: array[7, int] = [chord[0], chord[1], chord[2], chord[3], chord[4],
      chord[2] + 12, chord[3] + 12]
    var count = 7
    if level == 1: count = 3
    elif level == 2:
      count = 4
      for i in 0..3: notes[i] = chord[i + 1]
    let o =
      if involved: PlayOptions()
      else: PlayOptions(placed: true, spot: spot, by: by)
    for i in 0 ..< count:
      s.wallNote(notes[i], vol * (0.78 + 0.05 * float64(i)) *
        (if level == 1: 0.9 else: 1.0),
        0.012 + float64(i) * (if level == 3: 0.052 else: 0.03), o, 80)
    const Names: array[3, SoundName] = [Bank1, Bank2, Bank3]
    var hit = o
    hit.vol = float32(vol)
    s.play(Names[level - 1], hit)
    if level > 1 and (involved or near):
      if level == 3: s.crowd(Cheer, 0.9, 0.15)
      else: s.crowd(Ohh, 0.6, 0.15)

proc rallyPitch*(s: var Sounds): float64 =
  ## The playback rate for the next `MoonBlow`: it climbs with every blow
  ## within a few seconds of the last.
  if s.now - s.rallyAt < RallyGap: inc s.rallyCount
  else: s.rallyCount = 0
  s.rallyAt = s.now
  result = pow(2, RallySteps[min(s.rallyCount, 4)] / 12)

proc restart*(s: var Sounds) =
  ## Forgets the last match: fades out everything but loops and the interface.
  silence s.voices, 0.4, {UiOver..UiLose}
  s.gates = default(array[Gates, Gate])
  for name in SoundName: s.justAt[name] = LongAgo
  s.signRank = 0
  s.signTill = 0
  s.band.heat = 0
  s.band.final = false

# The settings, and once per frame

proc volume*(s: var Sounds; master, music: float64) =
  ## The player's settings, 0..1. A `music` of 0.5 is the level it was mixed for.
  s.loudness = master
  volume s.voices, pow(master, 1.5)
  let vol = pow(music / 0.5, 1.3)
  listen s.band, vol > 0
  level s.voices, Music, vol, 0.05

proc update*(s: var Sounds) =
  ## Call it once per frame, after the frame's sounds.
  s.voices.now = s.mixer.clock
  s.band.now = s.voices.now
  s.voices.update
  s.band.update

proc mixBlock*(s: var Sounds; mix: var Stereo) =
  ## Mixes the next block. Only for sound that nobody plays.
  mixBlock s.mixer, mix
  s.voices.now = s.mixer.clock
  s.band.now = s.voices.now
