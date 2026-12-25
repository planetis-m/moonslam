## The half of the sound that runs on SDL's audio thread. It plays what it is
## told and decides nothing: `voices` and `music` send it commands through a
## queue. `mixBlock` allocates nothing and never waits.

import std/[atomics, math]
import bank, decks, filters, limiter, ramps, reverb

{.feature: "assumeSync".}

const
  Channels* = 48                ## sounds at once, with those fading out
  Queue = 1024                  # a power of two
  Waiting = 16                  # commands for the decks that aren't due
  Settle = 0.19'f32             # how far a voice moves to its new place in a block
  RoomGain = 0.9'f32
  VeilOpen = 14.29'f32          # octaves above 1 Hz: 20 kHz
  VeilShut = 10.34'f32          # 1.3 kHz
  Smooth = 64                   # samples between two settings of a moving filter

type
  Bus* {.pure.} = enum
    Signs, World, Others, Desk, Crowd, Air, Music

  Send* {.pure.} = enum
    ## Where a voice goes: straight out, and into the two rooms.
    Dry, Court, Stadium

  Place* = object
    ## Where a voice is heard.
    ears*: array[4, float32]    ## left to left, left to right, right to left, ...
    sends*: array[Send, float32]

  CommandKind* {.pure.} = enum
    Start, Gain, Pitch, Move, Fade,
    Level, Dip, Veil, Volume,
    DeckStart, DeckGain, DeckTone, DeckRate, DeckStop

  Command* = object
    ## Only the fields that a kind needs are set.
    kind*: CommandKind
    target*: int                ## a channel, a bus or a deck
    value*: float32
    time*: int64                ## samples that the change takes
    at*: int64                  ## when: `Start`, and all for the decks
    stop*: int64 = high(int64)
    fadeIn*, fadeOut*: int64    ## samples; `fadeOut` ends at `stop`
    take*: int32                ## `Start`, up to the end
    pos*: float64               ## the frame it starts from
    pitch*: float32
    loops*: bool
    bus*: Bus
    place*: Place

  Channel = object
    take: int32                 # -1: silent
    bus: Bus
    loops: bool
    pos: float64                # frames in the take
    start, stop: int64
    fadeOut: int64
    gain, pitch: Ramp
    place, goal: Place

  Deck = object
    on: bool
    start, stop: int64
    part: float64               # how far between two frames
    gain, tone, rate: Ramp      # the tone in octaves above 1 Hz
    filter: Filter

  BusStrip = object
    sends: array[Send, Stereo]
    heard: array[Send, bool]
    level, dip: Ramp

  Mixer* = ref object
    ## Lives in one place, as two other threads know its address.
    bank*: Bank                 ## read only
    reader*: Reader
    queue: seq[Command]         # `Queue` of them
    head, tail: int             # atomic; taken and sent so far
    mixed: int64                # atomic; the clock for the game
    time: int64                 # samples mixed
    missed*: int                ## commands that found the queue full
    starved*: int               ## atomic; blocks in which a deck had run dry
    channels: array[Channels, Channel]
    decks: array[DeckCount, Deck]
    waiting: array[Waiting, Command]
    waits: int
    buses: array[Bus, BusStrip]
    main, cloth: array[Send, Stereo]
    mainHeard, clothHeard: array[Send, bool]
    thin, veil: array[Send, Filter] # less bass for others; the veil
    veilTone, volume: Ramp
    court, stadium: Convolver
    limiter: Limiter

func hertz(octaves: float32): float64 = pow(2, float64(octaves))

proc newMixer*(bank: sink Bank): Mixer =
  let still = Deck(tone: ramp(VeilOpen), rate: ramp(1), filter: newFilter(Lowpass, 20000))
  let thin = newFilter(Lowshelf, 180, gain = -6)
  let open = newFilter(Lowpass, 20000, q = 0.5)
  result = Mixer(bank: bank, reader: newReader(), queue: newSeq[Command](Queue),
    decks: [still, still], thin: [thin, thin, thin], veil: [open, open, open],
    veilTone: ramp(VeilOpen), volume: ramp(1),
    court: newConvolver(Court), stadium: newConvolver(Stadium), limiter: newLimiter())
  for i in 0 ..< Channels: result.channels[i].take = -1
  for bus in Bus:
    result.buses[bus].level = ramp(1)
    result.buses[bus].dip = ramp(1)

# For the game's thread

proc clock*(m: Mixer): int64 = atomicLoad(m.mixed)
  ## Samples mixed so far. It never stops while the sound card runs.

proc send*(m: Mixer; c: Command) =
  let tail = m.tail
  if tail - atomicLoad(m.head) < Queue:
    m.queue[tail and (Queue - 1)] = c
    atomicStore(m.tail, tail + 1)
  else: inc m.missed

# Commands

proc obeyVoice(m: Mixer; c: Command) =
  let i = c.target
  case c.kind
  of Start:
    m.channels[i] = Channel(take: c.take, bus: c.bus, loops: c.loops, pos: c.pos,
      start: max(c.at, m.time), stop: c.stop, fadeOut: c.fadeOut,
      gain: ramp(if c.fadeIn > 0: 0'f32 else: c.value), pitch: ramp(c.pitch),
      place: c.place, goal: c.place)
    if c.fadeIn > 0: go m.channels[i].gain, c.value, c.fadeIn
  of Gain: go m.channels[i].gain, c.value, c.time
  of Pitch: go m.channels[i].pitch, c.value, c.time
  of Move: m.channels[i].goal = c.place
  else:                         # Fade
    if m.channels[i].start > m.time: m.channels[i].take = -1
    else:
      go m.channels[i].gain, 0, c.time
      m.channels[i].fadeOut = 0
      m.channels[i].stop = m.time + c.time

proc obeyDeck(m: Mixer; c: Command) =
  let i = c.target
  case c.kind
  of DeckStart:
    m.decks[i].on = true
    m.decks[i].start = max(c.at, m.time)
    m.decks[i].stop = high(int64)
    m.decks[i].part = 0
    m.decks[i].gain = ramp(if c.fadeIn > 0: 0'f32 else: c.value)
    if c.fadeIn > 0: go m.decks[i].gain, c.value, c.fadeIn
    m.decks[i].rate = ramp(1)
    m.decks[i].tone = ramp(c.pitch)
    m.decks[i].filter = newFilter(Lowpass, hertz(c.pitch))
  of DeckGain: go m.decks[i].gain, c.value, c.time
  of DeckTone: go m.decks[i].tone, c.value, c.time
  of DeckRate: go m.decks[i].rate, c.value, c.time
  else:                         # DeckStop
    go m.decks[i].gain, 0, c.time
    m.decks[i].stop = m.time + c.time

proc obey(m: Mixer) =
  ## Does what was sent; what the decks are to do later waits.
  let ends = m.time + BlockLen
  let count = m.waits
  m.waits = 0
  for i in 0 ..< count:
    let c = m.waiting[i]
    if c.at < ends: obeyDeck m, c
    else:
      m.waiting[m.waits] = c
      inc m.waits
  let tail = atomicLoad(m.tail)
  var head = m.head
  while head < tail:
    let c = m.queue[head and (Queue - 1)]
    case c.kind
    of Start..CommandKind.Fade: obeyVoice m, c
    of Level: go m.buses[Bus(c.target)].level, c.value, c.time
    of Dip: go m.buses[Bus(c.target)].dip, c.value, c.time
    of Veil:
      go m.veilTone, VeilOpen + (VeilShut - VeilOpen) * c.value, c.time
    of Volume: go m.volume, c.value, c.time
    else:
      if c.kind == DeckStart or c.at < ends or m.waits == Waiting: obeyDeck m, c
      else:
        m.waiting[m.waits] = c
        inc m.waits
    inc head
  atomicStore(m.head, head)

# Voices

proc read(m: Mixer; i: int; left, right: var Signal): bool =
  ## A voice's next block with its gain. False when it is silent.
  let take = m.bank.takes[int(m.channels[i].take)]
  let first = int(max(0, min(BlockLen, m.channels[i].start - m.time)))
  let last = int(max(0, min(BlockLen, m.channels[i].stop - m.time)))
  let fades = m.channels[i].stop - m.channels[i].fadeOut
  if m.channels[i].fadeOut > 0 and fades < m.time + BlockLen:
    m.channels[i].fadeOut = 0
    go m.channels[i].gain, 0, max(1, m.channels[i].stop - m.time)
  result = first < last
  if result:
    var gain {.noinit.}: Signal
    var pitch {.noinit.}: Signal
    fill m.channels[i].gain, gain
    fill m.channels[i].pitch, pitch
    let frames = int(take.frames)
    let step = int(take.channels)
    let base = int(take.first)
    var pos = m.channels[i].pos
    var k = first
    while k < last:
      var at = int(pos)
      if at >= frames and m.channels[i].loops:
        pos -= float64(frames)
        at = int(pos)
      if at >= frames:
        m.channels[i].take = -1
        k = last
      else:
        var next = at + 1
        if next == frames: next = if m.channels[i].loops: 0 else: at
        let part = float32(pos - float64(at))
        let vol = gain[k] * take.gain
        let a = float32(m.bank.samples[base + at * step])
        let b = float32(m.bank.samples[base + next * step])
        left[k] = (a + (b - a) * part) * vol
        if step > 1:
          let c = float32(m.bank.samples[base + at * step + 1])
          let d = float32(m.bank.samples[base + next * step + 1])
          right[k] = (c + (d - c) * part) * vol
        pos += float64(take.rate * pitch[k])
        inc k
    m.channels[i].pos = pos
  if last < BlockLen: m.channels[i].take = -1

func nearer(a, b: float32): float32 =
  if abs(b - a) < 0.0005: b else: a + (b - a) * Settle

proc mixVoice(m: Mixer; i: int) =
  var left = default(Signal)
  var right = default(Signal)
  if m.read(i, left, right):
    let bus = m.channels[i].bus
    let was = m.channels[i].place
    var now = was
    for k in 0..3: now.ears[k] = nearer(was.ears[k], m.channels[i].goal.ears[k])
    for send in Send:
      now.sends[send] = nearer(was.sends[send], m.channels[i].goal.sends[send])
    m.channels[i].place = now
    const Part = 1 / float32(BlockLen)
    for k in 0 ..< BlockLen:
      let r = float32(k) * Part
      let x = left[k]
      let y = right[k]
      left[k] = x * (was.ears[0] + (now.ears[0] - was.ears[0]) * r) +
        y * (was.ears[2] + (now.ears[2] - was.ears[2]) * r)
      right[k] = x * (was.ears[1] + (now.ears[1] - was.ears[1]) * r) +
        y * (was.ears[3] + (now.ears[3] - was.ears[3]) * r)
    for send in Send:
      let share = was.sends[send]
      let more = now.sends[send] - share
      if share != 0 or more != 0:
        m.buses[bus].heard[send] = true
        for k in 0 ..< BlockLen:
          let vol = share + more * (float32(k) * Part)
          m.buses[bus].sends[send][0][k] += left[k] * vol
          m.buses[bus].sends[send][1][k] += right[k] * vol

# Decks

proc mixDeck(m: Mixer; i: int) =
  let first = int(max(0, min(BlockLen, m.decks[i].start - m.time)))
  let last = int(max(0, min(BlockLen, m.decks[i].stop - m.time)))
  if first < last:
    m.buses[Music].heard[Dry] = true
    var gain {.noinit.}: Signal
    var rate {.noinit.}: Signal
    fill m.decks[i].gain, gain
    fill m.decks[i].rate, rate
    let tone = float64(m.decks[i].tone.value)
    let toTone = float64(m.decks[i].tone.skip)
    let written = atomicLoad(m.reader.reels[i].written)
    var at = atomicLoad(m.reader.reels[i].read)
    var part = m.decks[i].part
    var k = first
    while k < last:
      if tone != toTone and k mod Smooth == 0:
        tune m.decks[i].filter, Lowpass,
          pow(2, tone + (toTone - tone) * float64(k) / float64(BlockLen))
      if at + 1 >= written:
        if atomicLoad(m.reader.reels[i].ended) == 0: discard atomicFetchAdd(m.starved, 1)
        k = last
      else:
        let a = 2 * int(at and (RingLen - 1))
        let b = 2 * int((at + 1) and (RingLen - 1))
        for ch in 0..1:
          let x = float64(m.reader.reels[i].ring[a + ch])
          let y = float64(m.reader.reels[i].ring[b + ch])
          m.buses[Music].sends[Dry][ch][k] += float32(
            m.decks[i].filter.run(ch, (x + (y - x) * part) / 32768) * float64(gain[k]))
        part += float64(rate[k])
        if part >= 1:
          part -= 1
          inc at
        inc k
    if tone != toTone: tune m.decks[i].filter, Lowpass, pow(2, toTone)
    m.decks[i].part = part
    atomicStore(m.reader.reels[i].read, at)
  if last < BlockLen: m.decks[i].on = false

# Buses

proc clear(m: Mixer) =
  for bus in Bus:
    for send in Send:
      if m.buses[bus].heard[send]:
        m.buses[bus].heard[send] = false
        m.buses[bus].sends[send] = default(Stereo)
  for send in Send:
    m.main[send] = default(Stereo)
    m.cloth[send] = default(Stereo)
    m.mainHeard[send] = false
    m.clothHeard[send] = false

proc leave(m: Mixer; bus: Bus) =
  ## Applies a bus's own volume and passes it on.
  var level {.noinit.}: Signal
  var dip {.noinit.}: Signal
  fill m.buses[bus].level, level
  fill m.buses[bus].dip, dip
  for i in 0 ..< BlockLen: level[i] *= dip[i]
  for send in Send:
    if m.buses[bus].heard[send]:
      case bus
      of Others:
        m.buses[World].heard[send] = true
        for ch in 0..1:
          for i in 0 ..< BlockLen:
            m.buses[World].sends[send][ch][i] += float32(m.thin[send].run(ch,
              float64(m.buses[bus].sends[send][ch][i] * level[i])))
      of Signs, World, Desk:
        m.mainHeard[send] = true
        for ch in 0..1:
          for i in 0 ..< BlockLen:
            m.main[send][ch][i] += m.buses[bus].sends[send][ch][i] * level[i]
      of Crowd, Air, Music:
        m.clothHeard[send] = true
        for ch in 0..1:
          for i in 0 ..< BlockLen:
            m.cloth[send][ch][i] += m.buses[bus].sends[send][ch][i] * level[i]

proc liftVeil(m: Mixer) =
  ## Crowd, air and music join the rest, muffled while the player hides.
  let tone = m.veilTone.value
  if m.veilTone.skip != tone:
    for send in Send:
      tune m.veil[send], Lowpass, hertz(m.veilTone.value), q = 0.5
  for send in Send:
    if m.clothHeard[send]:
      m.mainHeard[send] = true
      for ch in 0..1:
        for i in 0 ..< BlockLen:
          m.main[send][ch][i] += float32(m.veil[send].run(ch, float64(m.cloth[send][ch][i])))

proc mixBlock*(m: Mixer; mix: var Stereo) =
  ## The next `BlockLen` samples. Only for the audio thread, or without one.
  m.obey
  m.clear
  for i in 0 ..< Channels:
    if m.channels[i].take >= 0 and m.channels[i].start < m.time + BlockLen: mixVoice m, i
  for i in 0 ..< DeckCount:
    if m.decks[i].on: mixDeck m, i
  leave m, Others                # it goes through the world's
  for bus in Bus:
    if bus != Others: leave m, bus
  m.liftVeil
  mix = m.main[Dry]
  let court = m.main[Send.Court]
  run m.court, court, m.mainHeard[Send.Court], RoomGain, mix
  let stadium = m.main[Send.Stadium]
  run m.stadium, stadium, m.mainHeard[Send.Stadium], RoomGain, mix
  run m.limiter, mix
  var volume {.noinit.}: Signal
  fill m.volume, volume
  for ch in 0..1:
    for i in 0 ..< BlockLen: mix[ch][i] *= volume[i]
  m.time += BlockLen
  atomicStore(m.mixed, m.time)

proc sounding*(m: Mixer): int =
  ## Channels in use, for tests.
  result = 0
  for i in 0 ..< Channels:
    if m.channels[i].take >= 0: inc result
