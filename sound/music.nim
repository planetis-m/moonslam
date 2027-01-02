## The band: one piece for each scene, changed on the beat, opened and heated up
## with the match. Decides on the game's thread what the two decks play; the next
## piece is always waiting on the free one.

import std/[atomics, math]
import ../core/chance
import decks, mixer, notes, pieces, ramps

{.feature: "assumeSync".}

type
  Scene* {.pure.} = enum
    Off, Title, Select, Sky, Day, Dusk, Moon, Win, Lose

  Lead = object
    ## The piece of the present scene, perhaps not heard yet.
    part: Part
    style: Style
    at: int64                   # when its first bar begins
    vol, tone: float32          # `tone` in octaves above 1 Hz
    deck: int                   # -1: waits for one
    entry: int64                # when it comes in, if it waits
    isMute: bool                # its file can't be read

  Chords = object
    ## A piece's chords as five notes each, spread evenly over its bars.
    walls: array[32, array[5, int]]
    count: int

  Band* = object
    mixer: Mixer
    now*: int64                 ## the mixer's clock at the start of this frame
    scene*: Scene               ## what is on now
    heat*: float64              ## 0..1: how close the moon is to a core
    final*: bool                ## the last window of a core is left
    style*: Style
    heard: bool
    lead: Lead
    playing: bool               # there is a lead
    busy: array[DeckCount, int64] # until when a deck plays
    hot: float64
    wish: Scene                 # Off: none
    last: Scene
    dusk: int64                 # when the moon falls
    morning: int
    used: bool
    wall: array[5, int]
    chords: array[Style, array[Part, Chords]]

const
  Levels: array[Scene, float64] = # in LUFS
    [-90.0, -16, -17, -26, -24, -24, -22.5, -15, -16]
  HeatBoost = 2.0               # dB
  Trim = 0.5                    # dB
  Soonest = 0.35                # seconds before a beat that a change is set
  OpenTone = 20000.0            # Hz
  FarTone = 520.0
  DuskFrom = 140.0
  DuskTo = 3200.0
  CoolTone = 6500.0
  RunDown = 0.9                 # seconds a piece takes to slow to a halt
  Margin = 0.02                 # seconds a start must be ahead
  Opening = 0.35                # seconds given to a deck to open a piece
  Forever = high(int64)

func octaves(hertz: float64): float32 = float32(log2(hertz))

func chordsOf(text: string): Chords {.raises.} =
  result = default(Chords)
  var chord = ""
  for i in 0..len(text):
    if i == text.len or text[i] == ' ':
      result.walls[result.count] = chordWall(chord)
      inc result.count
      chord = ""
    else: add chord, text[i]

proc newBand*(mixer: Mixer; style: Style; seed: uint32): Band {.raises.} =
  ## `seed` picks the day pieces' turn.
  var random = Chance(seed: seed)
  result = Band(mixer: mixer, style: style, heard: true, lead: Lead(style: style, deck: -1),
    busy: [-1'i64, -1], hot: -1, morning: int(random.roll64() * 12),
    wall: [72, 76, 79, 84, 88]) # the C major chord
  for s in Style:
    for p in Part: result.chords[s][p] = chordsOf(Pieces[s][p].chords)

# Time within a piece

func place(lead: Lead; time: int64): float64 =
  ## Where a piece is at a time, in seconds from its start.
  let piece = Pieces[lead.style][lead.part]
  result = FirstBeat + seconds(time - lead.at)
  if piece.loopEnd > 0 and result >= piece.loopEnd:
    result = piece.loopStart +
      (result - piece.loopStart) mod (piece.loopEnd - piece.loopStart)

func line(b: Band; time: int64; sixteenths = 16.0): int64 =
  ## The next line of a grid of notes of that length.
  result = time
  if b.playing:
    let step = Pieces[b.lead.style][b.lead.part].bar * (sixteenths / 16) * Hz
    result = b.lead.at + int64(ceil(float64(time - b.lead.at) / step - 1e-6) * step)

func nextBeat*(b: Band; sixteenths = 4.0): float64 =
  ## When the next note of that length begins, in seconds on the clock.
  seconds(b.line(b.now + Rate div 100, sixteenths))

func chord*(b: var Band): array[5, int] =
  ## Five notes of the chord that is playing, for the banks of a shot.
  if b.playing:
    let (style, part) = (b.lead.style, b.lead.part)
    let piece = Pieces[style][part]
    let r = (b.lead.place(b.now + samples(0.03)) - FirstBeat) / (piece.bar * float64(piece.bars))
    let count = b.chords[style][part].count
    b.wall = b.chords[style][part].walls[
      max(0, min(count - 1, int(floor(r * float64(count)))))]
  result = b.wall

# The lead and its deck

func levelOf(style: Style; part: Part; level: float64): float32 =
  if level < -60: 0'f32
  else: float32(pow(10, (level - Trim - Pieces[style][part].loud) / 20))

proc glide(b: var Band; vol: float32; ease: float64; at: int64) =
  b.lead.vol = vol
  if b.lead.deck >= 0:
    send b.mixer, Command(kind: DeckGain, target: b.lead.deck, value: vol, at: at,
      time: samples(ease * 3))

proc open(b: var Band; hertz, ease: float64; at: int64) =
  b.lead.tone = octaves(hertz)
  if b.lead.deck >= 0:
    send b.mixer, Command(kind: DeckTone, target: b.lead.deck, value: b.lead.tone,
      at: at, time: samples(ease * 3))

proc leave(b: var Band; at: int64; seconds: float64) =
  ## Fades the lead out; its deck is free afterwards.
  if b.lead.deck >= 0:
    let time = samples(seconds)
    send b.mixer, Command(kind: DeckStop, target: b.lead.deck, at: at,
      time: time)
    # Two blocks more, as the mixer works in blocks.
    b.busy[b.lead.deck] = max(at, b.now) + time + 2 * BlockLen
    b.lead.deck = -1
  b.playing = false

proc runDown(b: var Band) =
  ## Slows the lead to a halt, like a record.
  if b.lead.deck >= 0:
    send b.mixer, Command(kind: DeckRate, target: b.lead.deck, value: 0.25,
      at: b.now, time: samples(RunDown))
  leave b, b.now, RunDown

proc rise(b: var Band; at: int64) =
  ## Opens the tone up to the moment the moon falls.
  let until = max(at + Rate, if b.dusk > at: b.dusk else: at + 12 * Rate)
  let r = max(0.0, min(1.0, float64(at - b.lead.at) / float64(max(Rate, until - b.lead.at))))
  open b, DuskFrom * pow(DuskTo / DuskFrom, r), 0, at
  if b.lead.deck >= 0:
    send b.mixer, Command(kind: DeckTone, target: b.lead.deck,
      value: octaves(DuskTo), at: at, time: until - at)

proc order(b: Band; deck: int): int = atomicLoad(b.mixer.reader.reels[deck].order)

proc holds(b: Band; deck: int; style: Style; part: Part; start: int64): bool =
  b.order(deck) != Empty and b.mixer.reader.reels[deck].style == style and
    b.mixer.reader.reels[deck].part == part and b.mixer.reader.reels[deck].start == start

proc deckWith(b: Band; style: Style; part: Part; start: int64): int =
  ## The free deck that holds or gets a piece; -1: none.
  result = -1
  for i in 0 ..< DeckCount:
    if b.busy[i] < b.now and b.holds(i, style, part, start): result = i

proc wantOnDeck(b: var Band; style: Style; part: Part; start: int64) =
  ## Has a piece read, unless a deck already does or none is free.
  if b.deckWith(style, part, start) < 0:
    var free = -1
    for i in 0 ..< DeckCount:
      if b.busy[i] < b.now and b.order(i) != Wanted: free = i
    if free >= 0: want b.mixer.reader, free, style, part, start

proc enter(b: var Band) =
  ## Starts the lead on a deck as soon as one is ready, in time with the clock.
  var start = 0'i64
  let first = b.lead.at - samples(FirstBeat)
  if first >= b.now + samples(Margin): b.lead.entry = first
  else:
    # Too late for its beginning: from a beat further on.
    if b.lead.entry < b.now + samples(Margin):
      b.lead.entry = b.line(b.now + samples(Opening), 4)
    start = samples(b.lead.place(b.lead.entry))
  let deck = b.deckWith(b.lead.style, b.lead.part, start)
  if deck < 0: wantOnDeck b, b.lead.style, b.lead.part, start
  elif b.order(deck) == Broken: b.lead.isMute = true
  elif b.order(deck) == Ready:
    b.lead.deck = deck
    b.busy[deck] = Forever
    send b.mixer, Command(kind: DeckStart, target: deck, at: b.lead.entry,
      value: b.lead.vol, pitch: b.lead.tone, fadeIn: if start > 0: Rate div 100 else: 0)
    if b.scene == Dusk: rise b, b.lead.entry

proc put(b: var Band; style: Style; part: Part; at: int64; level, hertz: float64) =
  ## Makes a piece the lead.
  b.lead = Lead(part: part, style: style, at: at, vol: levelOf(style, part, level),
    tone: octaves(hertz), deck: -1, entry: 0)
  b.playing = true
  if b.heard: enter b

# Scenes

func partOf(b: Band; scene: Scene): Part =
  case scene
  of Sky, Day: (if b.morning mod 2 == 0: Part.Day1 else: Part.Day2)
  of Dusk, Moon: (if b.final: Part.Final else: Part.Night)
  of Win: Part.Win
  of Lose: Part.Lose
  of Off, Title, Select: Part.Title

func goesOn(b: Band; scene: Scene): bool =
  ## Whether the lead stays on when that scene comes, nearer or further away.
  b.playing and b.lead.style == b.style and b.lead.part == b.partOf(scene) and
    scene notin {Dusk, Moon}

proc start(b: var Band; scene: Scene; at: int64) =
  let part = b.partOf(scene)
  b.wish = Off
  b.scene = scene
  b.last = scene
  if b.goesOn(scene):
    let day = scene == Day
    let ease = if day: 0.03 else: 0.5
    let since = if day: at else: b.now
    glide b, levelOf(b.style, part, Levels[scene]), ease, since
    open b, (if scene == Sky: FarTone else: OpenTone), ease, since
    if day: b.used = true
  else:
    if scene == Dusk: runDown b
    else: leave b, at, 0.15
    # `part` was chosen before the turn moves on.
    if scene == Day: b.used = true
    elif scene != Sky and b.used:
      b.used = false
      inc b.morning
    b.hot = -1
    put b, b.style, part, at, Levels[scene],
      (case scene
      of Sky: FarTone
      of Dusk: DuskFrom
      else: OpenTone)

proc go*(b: var Band; scene: Scene; delay = 0.06) =
  ## Changes the scene after exactly `delay` seconds.
  start b, scene, b.now + samples(delay)

proc want*(b: var Band; scene: Scene) =
  ## Changes the scene on the next bar line, once its piece can start. Call it as
  ## often as you like.
  b.wish = if scene == b.scene: Off else: scene
  if b.wish != Off and b.scene == Off: go b, scene

proc hush*(b: var Band; ease = 0.02) =
  ## Fades everything out.
  leave b, b.now, ease * 3
  b.wish = Off
  b.scene = Off

proc moonFalls*(b: var Band; delay: float64) =
  ## Tells the dusk music in how many seconds the moon falls.
  b.dusk = b.now + samples(delay)
  if b.scene == Dusk and b.playing: rise b, b.now

proc pick*(b: var Band; style: Style) =
  ## Changes the band.
  if style != b.style:
    b.style = style
    if b.scene != Off: go b, b.scene

proc listen*(b: var Band; heard: bool) =
  ## With false, stops playing and reading until the music is wanted again.
  if b.heard and not heard and b.playing:
    let lead = b.lead
    leave b, b.now, 0.1
    b.playing = true            # goes on in silence
    b.lead = lead
    b.lead.deck = -1
    b.lead.entry = 0
  b.heard = heard

# Once per frame

proc canStart(b: Band; part: Part): bool =
  ## Whether a piece is ready, or never will be.
  let deck = b.deckWith(b.style, part, 0)
  deck >= 0 and (b.order(deck) == Ready or b.order(deck) == Broken)

proc turn(b: var Band) =
  ## Makes the wished change once its piece is ready and a bar line is near.
  if not b.heard or b.goesOn(b.wish) or b.canStart(b.partOf(b.wish)):
    if b.wish == Dusk: start b, b.wish, b.now + samples(RunDown + 0.2)
    else:
      let at = b.line(b.now + samples(FirstBeat + 0.05))
      if at < b.now + samples(FirstBeat + Soonest): start b, b.wish, at

proc burn(b: var Band) =
  ## Louder and brighter the closer the moon is to a core.
  let heat = float64(roundHalfUp(10 * max(0.0, min(1.0, b.heat)))) / 10
  if heat != b.hot and b.playing:
    b.hot = heat
    glide b, levelOf(b.lead.style, b.lead.part, Levels[Moon] + HeatBoost * heat), 0.25,
      b.now
    open b, CoolTone * pow(OpenTone / CoolTone, heat), 0.25, b.now

proc prime(b: var Band) =
  ## Puts the piece that comes next on the free deck.
  const Next: array[Scene, Scene] = [Title, Title, Sky, Day,
    Moon, Moon, Sky, Title, Title]
  let next = if b.wish != Off: b.wish else: Next[b.last]
  if not b.goesOn(next): wantOnDeck b, b.style, b.partOf(next), 0

proc update*(b: var Band) =
  ## Enters, changes and prepares pieces.
  if b.heard:
    if b.playing and b.lead.deck < 0 and not b.lead.isMute: enter b
    else: prime b
  if b.wish != Off: turn b
  elif b.playing and b.scene in {Win, Lose} and
      b.lead.part == b.partOf(b.scene):
    let piece = Pieces[b.lead.style][b.lead.part]
    if b.now > b.lead.at + samples(float64(piece.bars) * piece.bar + 0.6):
      leave b, b.now, 0.3
      put b, b.style, Part.Title, b.now + samples(0.1), Levels[Select], OpenTone
  if b.scene == Moon: burn b
