## Which sounds are heard, how loud and from where: 22 voices, the player's own
## before those of others. Runs on the game's thread and tells the mixer.

import std/math
import ../core/[chance, kinds]
import bank, mixer, names, notes, ramps, specs

export mixer.Bus

const
  Heard* = 22                   ## how many sounds play at once
  Wishes = 128
  Dips = 12
  Mine = 1.26                   # the player's own sounds
  Yours = 0.85                  # aimed at the player
  OthersShare = 0.45            # everyone else's
  FarReach = 1.7                # the player's sounds carry further
  NearReach = 0.8
  Least = -28.0                 # dB: quieter sounds of others are left out
  UnderDin = 16.0               # dB below the din that others may still be
  LeastWorld = -54.0
  SmallGap = 1.0                # seconds between minor sounds of others
  BigGap = 0.5
  Louder = 4.0                  # dB that beat the gap
  OthersGoal = 0.0019952623149688794 # 10 ** -2.7
  AirGoal = -17.0
  Again = 0.7                   # seconds until a loop that found no voice tries again
  Forever = high(int64)

type
  Spot* = tuple[x, z: float32]

  Hearing* = object
    ## What the listener's position does to a sound.
    vol*, pan*, far*: float64

  Ears* = object
    ## The listener: where the camera looks.
    x*, z*: float32
    side*: float32 = 1          ## -1 when the view is turned around
    wide*: float32 = 1          ## 1 to 3.5: how far the camera is out

  PlayOptions* = object
    placed*: bool               ## `spot` is set; else heard at the listener
    spot*: Spot
    by*: int = Nobody           ## the unit that makes the sound
    yours*: bool                ## it is aimed at the player
    front*: bool                ## belongs to the interface
    exact*: bool                ## no random pitch
    vol*: float32 = 1
    pitch*: float32 = 1         ## playback rate
    delay*: float32             ## seconds
    ends*: float32 = float32(Inf) ## seconds from now when it must end
    far*: float32               ## extra distance, 0..1

  VoiceId* = object
    ## A sound that was played; the default one is none.
    index*: int16
    generation*: uint16

  Voice = object
    name: SoundName
    generation: uint16
    bus: Bus
    going, loops: bool          # `going`: told to fade out
    take: int32
    by: int32
    rank, loud: float32         # how much it matters; dB
    starts, until: int64

  Wish = object
    ## A loop that the game wants to go on.
    name: SoundName
    key: int32
    options: PlayOptions
    fresh: bool                 # asked for since the last update
    voice: VoiceId
    vol, pitch: float32         # as the mixer knows them
    spot: Hearing
    tryAt: int64

  Dip = object
    starts, ends: int64
    vol: float32

  BusState = object
    vol, low, back: float64
    dips: array[Dips, Dip]
    count: int

  Recent = object
    at: int64
    count: int

  Thinning = object
    at: int64
    loud: float64

  Voices* = object
    mixer*: Mixer
    ears*: Ears
    me*: int                    ## the player's unit; `Nobody`: a spectator
    now*: int64                 ## the mixer's clock at the start of this frame
    voices: array[Channels, Voice]
    wishes: array[Wishes, Wish]
    wished: int
    buses: array[Bus, BusState]
    recent: array[SoundName, array[2, Recent]] # by others, by the player
    dealt: array[SoundName, uint16] # takes heard since all were, as bits
    last: array[SoundName, int8]
    random: Chance
    din: float64
    seen: int64
    small, big: Thinning
    veiled: float64

func decibels(x: float64): float64 = 20 * log10(x + 1e-5)

func newVoices*(mixer: Mixer): Voices =
  result = Voices(mixer: mixer, me: Nobody, random: Chance(seed: 4711), din: -99,
    small: Thinning(at: -Rate * 9, loud: -99), big: Thinning(at: -Rate * 9, loud: -99))
  const Back: array[Bus, float64] = [0.3, 0.15, 0.12, 0.3, 0.3, 0.3, 0.45]
  for bus in Bus:
    result.buses[bus] = BusState(vol: 1, low: 1, back: Back[bus])
  for i in 0 ..< Channels: result.voices[i].until = -1
  for name in SoundName:
    result.last[name] = -1
    result.recent[name] = [Recent(at: -Rate * 9), Recent(at: -Rate * 9)]

func isSome*(id: VoiceId): bool = id.generation != 0

# Hearing

func panOf(ears: Ears; across: float64): float64 =
  sin(max(-1.0, min(1.0, across / (24 * float64(ears.wide)))) * 1.4) * 0.82

func hear*(ears: Ears; spot: Spot; reach: float64): Hearing =
  ## How a sound at `spot` that carries `reach` far arrives.
  let across = float64((spot.x - ears.x) * ears.side)
  let away = float64(spot.z - ears.z)
  let dist = hypot(across, away) / pow(float64(ears.wide), 0.6)
  if reach == 0:
    result = Hearing(vol: 1, pan: ears.panOf(across) * 0.75, far: 0)
  elif dist >= reach:
    result = Hearing(vol: 0, pan: 0, far: 1)
  else:
    let edge = min(1.0, (reach - dist) / (reach * 0.3))
    let fall = dist / (reach / 2.6)
    result = Hearing(vol: edge * edge * (3 - 2 * edge) / (1 + fall * fall),
      pan: ears.panOf(across), far: min(1.0, dist / 42))

func placeOf(h: Hearing; stereo: bool; extra = 0.0): Place =
  ## The equal-power law of Web Audio's panner, and the shares of the rooms.
  let p = h.pan
  let angle = PI / 2 * (if not stereo: (p + 1) / 2 elif p <= 0: p + 1 else: p)
  let near = float32(cos(angle))
  let far = float32(sin(angle))
  result = Place(ears: [near, far, 0, 0], sends: [1'f32, 0, 0])
  if stereo:
    result.ears = if p <= 0: [1'f32, 0, near, far] else: [near, far, 0, 1]
  if h.far >= 0:
    let away = float32(min(1.0, h.far + extra))
    result.sends = [1 - 0.25'f32 * away, 0.06'f32 * (1 - away), 0.01'f32 + 0.13'f32 * away]

# Buses

func db(v: Voices; bus: Bus): float64 =
  result = decibels(v.buses[bus].vol)
  if bus == Others: result += decibels(v.buses[World].vol)

proc level*(v: var Voices; bus: Bus; vol: float64; ease = 0.3) =
  ## Moves a bus to a volume in about twice `ease` seconds.
  if abs(vol - v.buses[bus].vol) >= 0.012 * vol + 0.001 or
      (vol == 0 and v.buses[bus].vol != 0):
    v.buses[bus].vol = vol
    send v.mixer, Command(kind: Level, target: ord(bus), value: float32(vol),
      time: samples(2 * ease))

func dip*(v: var Voices; bus: Bus; depth, seconds: float64; delay = 0.0) =
  ## Ducks a bus by `depth` (0..1) for some time, from `delay` seconds on.
  let start = v.now + samples(delay)
  var i = v.buses[bus].count
  if i < Dips: inc v.buses[bus].count
  else:
    # Full: the one that ends first makes room.
    i = 0
    for k in 1 ..< Dips:
      if v.buses[bus].dips[k].ends < v.buses[bus].dips[i].ends: i = k
  v.buses[bus].dips[i] = Dip(starts: start - Rate div 50, ends: start + samples(seconds),
    vol: float32(1 - depth))

proc stepDips(v: var Voices; bus: Bus) =
  var least = 1.0
  var i = 0
  while i < v.buses[bus].count:
    let dip = v.buses[bus].dips[i]
    if dip.starts <= v.now: least = min(least, float64(dip.vol))
    if dip.ends > v.now: inc i
    else:
      dec v.buses[bus].count
      v.buses[bus].dips[i] = v.buses[bus].dips[v.buses[bus].count]
  let low = v.buses[bus].low
  if abs(least - low) >= 0.01:
    v.buses[bus].low = least
    send v.mixer, Command(kind: CommandKind.Dip, target: ord(bus), value: float32(least),
      time: samples(2 * (if least < low: 0.015 else: v.buses[bus].back)))

proc volume*(v: Voices; vol: float64) =
  ## The whole game's volume, 0..1.
  send v.mixer, Command(kind: Volume, value: float32(vol), time: Rate div 16)

proc veil*(v: var Voices; amount: float64) =
  ## Muffles crowd, air and music, 0..1.
  if abs(amount - v.veiled) >= 0.02 or
      (amount != v.veiled and (amount <= 0 or amount >= 1)):
    v.veiled = amount
    send v.mixer, Command(kind: Veil, value: float32(amount), time: Rate div 20)

func stranger(v: Voices; by: int; yours: bool): bool =
  v.me != Nobody and by != Nobody and by != v.me and not yours

func busOf(v: Voices; name: SoundName; by: int; yours, front: bool): Bus =
  if front or name in {UiOver..UiLose}: Desk
  elif name in {CrowdMurmurLoop..CrowdSigh}: Crowd
  elif name in {AirDayLoop..AirSkyLoop}: Air
  elif Specs[name].signs: Signs
  elif v.stranger(by, yours) and Specs[name].prio < 4: Others
  else: World

func share*(v: Voices; name: SoundName; by: int; yours = false): float64 =
  ## How much of a sound its maker's side of the fight gives it.
  let mine = by == v.me
  if by == Nobody: 1.0
  elif v.me == Nobody: 0.85
  elif Specs[name].signs: (if mine: 1.1 else: 0.95)
  elif mine: (if Specs[name].level > -12: 1.0 else: Mine)
  elif yours: Yours
  else: OthersShare

# Voices

func holds(v: Voices; id: VoiceId): bool =
  id.generation != 0 and v.voices[id.index].generation == id.generation

func starts*(v: Voices; id: VoiceId): float64 =
  ## When it starts or started, in seconds on the clock; long ago if forgotten.
  if v.holds(id): seconds(v.voices[id.index].starts) else: -1e6

func madeBy*(v: Voices; id: VoiceId): int =
  ## Whose sound it is; `Nobody` if forgotten.
  if v.holds(id): int(v.voices[id.index].by) else: Nobody

func takeOf*(v: Voices; id: VoiceId): int =
  ## Which take of `Bank.takes` it plays; -1 if forgotten.
  if v.holds(id): int(v.voices[id.index].take) else: -1

func still(v: Voices; i: int): float64 =
  ## How loud a voice is right now, in dB.
  if v.voices[i].until < v.now or v.voices[i].going: result = -99
  elif v.voices[i].loops or v.voices[i].starts >= v.now: result = v.voices[i].loud
  else:
    let take = v.mixer.bank.takes[int(v.voices[i].take)]
    let k = int((v.now - v.voices[i].starts) * 20 div Rate)
    result = v.voices[i].loud +
      (if k < int(take.fades): float64(v.mixer.bank.fades[int(take.fade) + k]) else: -60.0)

proc hushAt(v: var Voices; i: int; ease: float64) =
  if v.voices[i].until >= v.now and not v.voices[i].going:
    let time = samples(ease * 2)
    v.voices[i].going = true
    v.voices[i].until = if v.voices[i].starts > v.now: v.now else: v.now + time
    send v.mixer, Command(kind: Fade, target: i, time: time)

proc hush*(v: var Voices; id: VoiceId; ease = 0.05) =
  ## Fades a sound out and frees its voice.
  if v.holds(id): hushAt v, int(id.index), ease

proc findChannel(v: var Voices; rank: float64): int =
  ## A free channel, taken from the least important voice if need be; -1 when
  ## every voice matters more than `rank`.
  result = -1
  var count = 0
  var weakest = -1
  var least = rank
  for i in 0 ..< Channels:
    if v.voices[i].until < v.now:
      if result < 0: result = i
    elif not v.voices[i].going and v.voices[i].bus != Air:
      inc count
      let r = float64(v.voices[i].rank) + v.still(i)
      if r < least:
        least = r
        weakest = i
  if count >= Heard:
    if weakest < 0: result = -1
    elif result >= 0: hushAt v, weakest, 0.02

func floorOf(v: Voices; name: SoundName; by: int; yours: bool): float64 =
  if v.stranger(by, yours) and Specs[name].prio < 4: max(Least, v.din - UnderDin)
  elif by == Nobody: LeastWorld
  else: Least - 4

func room*(v: var Voices; name: SoundName; loud: float64; by: int = Nobody; yours = false;
    delay = 0.0): bool =
  ## Whether a sound of `loud` dB is worth playing. Sounds of others are thinned
  ## out.
  let time = v.now + samples(delay)
  let last = if Specs[name].small: v.small else: v.big
  let gap = samples(if Specs[name].small: SmallGap else: BigGap)
  if loud < v.floorOf(name, by, yours): result = false
  elif not v.stranger(by, yours) or Specs[name].prio > 3: result = true
  elif abs(time - last.at) < gap and loud < last.loud + Louder: result = false
  else:
    if Specs[name].small: v.small = Thinning(at: time, loud: loud)
    else: v.big = Thinning(at: time, loud: loud)
    result = true

func reach(v: Voices; name: SoundName; by: int; yours: bool): float64 =
  Specs[name].reach * (
    if v.me != Nobody and by == v.me: FarReach
    elif Specs[name].small and v.stranger(by, yours): NearReach
    else: 1.0)

func claim(v: var Voices; i: int; name: SoundName; take: int; by: int; bus: Bus;
    rank, loud: float64; starts, until: int64): VoiceId =
  var generation = v.voices[i].generation + 1
  if generation == 0: generation = 1
  v.voices[i] = Voice(name: name, generation: generation, bus: bus,
    loops: until == Forever, take: int32(take), by: int32(by), rank: float32(rank),
    loud: float32(loud), starts: starts, until: until)
  result = VoiceId(index: int16(i), generation: generation)

proc start*(v: var Voices; name: SoundName; take: int; vol: float64; at: int64; h: Hearing;
    o: PlayOptions): VoiceId =
  ## Plays a take without asking whether it should be heard; gives none when no
  ## voice is free.
  let spec = Specs[name]
  let bus = v.busOf(name, o.by, o.yours, o.front)
  let close = o.by == Nobody or o.by == v.me or o.yours
  let rank = float64(spec.prio * 8 + (if close: 6 else: 0))
  let loud = spec.level + decibels(vol)
  let i = v.findChannel(rank + loud)
  result = VoiceId()
  if i >= 0:
    let t = v.mixer.bank.takes[take]
    let drift = if o.exact or spec.tuned: 1.0 else: 1 + (v.random.roll64() - 0.5) * 0.03
    let rate = float64(o.pitch) * drift
    let whole = t.seconds / rate
    var c = Command(kind: Start, target: i, at: at, take: int32(take), bus: bus,
      value: float32(vol * (1 + (v.random.roll64() - 0.5) * 0.2)), pitch: float32(rate),
      place: placeOf(h, t.channels > 1,
        float64(o.far) + max(0.0, min(0.5, (spec.level + 9) / 9))))
    var length = whole
    if o.ends != Inf:
      if whole > float64(o.ends):
        # It must end in time, so its beginning is left out.
        length = float64(o.ends)
        c.pos = (whole - length) * rate * Hz * float64(t.rate)
        c.fadeIn = Rate div 50
      else: c.at += samples(float64(o.ends) - whole)
    if c.fadeIn == 0:
      # The end of a take that nobody would hear is left out.
      var audible = int(t.fades)
      while audible > 1 and
          loud + float64(v.mixer.bank.fades[int(t.fade) + audible - 1]) < -60:
        dec audible
      let enough = float64(audible) / 20 / rate + 0.1
      if enough < length:
        length = enough
        c.fadeOut = Rate div 10
        c.stop = c.at + samples(length)
    send v.mixer, c
    result = v.claim(i, name, take, o.by, bus, rank, loud, c.at, c.at + samples(length))
    # Make room for it.
    let heard = loud + v.db(bus)
    let delay = seconds(c.at - v.now)
    if spec.signs:
      for other in [World, Crowd, Air, Music]:
        dip v, other, spec.sign.depth, min(length, spec.sign.seconds), delay
    elif heard > -12.5 and bus != Desk:
      dip v, Music, min(0.7, (heard + 14.5) * 0.09), min(1.2, length * 0.4), delay
    if spec.way.depth > 0 and close and v.me != Nobody:
      let time = min(length, spec.way.seconds)
      dip v, Others, spec.way.depth, time, delay
      dip v, Music, spec.way.depth * 0.8, time, delay
      dip v, Crowd, spec.way.depth * 0.6, time, delay

func nextTake(v: var Voices; name: SoundName): int =
  ## Deals the takes like cards, so that none repeats at once.
  let count = int(v.mixer.bank.count[name])
  var left = 0
  for i in 0 ..< count:
    if (v.dealt[name] and (1'u16 shl i)) == 0: inc left
  if left == 0:
    v.dealt[name] = 0
    left = count
    if count > 1:
      # Not the one that was just heard.
      v.dealt[name] = 1'u16 shl int(v.last[name])
      dec left
  var pick = min(left - 1, int(v.random.roll64() * float64(left)))
  result = 0
  for i in 0 ..< count:
    if (v.dealt[name] and (1'u16 shl i)) == 0:
      if pick == 0: result = i
      dec pick
  v.dealt[name] = v.dealt[name] or (1'u16 shl result)
  v.last[name] = int8(result)
  result += int(v.mixer.bank.first[name])

proc play*(v: var Voices; name: SoundName; o = PlayOptions()): VoiceId {.discardable.} =
  ## Plays a sound once. Gives none when it isn't heard, for being too quiet or
  ## one of too many.
  let spec = Specs[name]
  let h =
    if o.placed: v.ears.hear(o.spot, v.reach(name, o.by, o.yours))
    elif name in {MeHit..MeDead, MeHide..MeLeave}: Hearing(vol: 1, pan: 0, far: -1)
    else: Hearing(vol: 1, pan: 0, far: 0)
  var vol = float64(o.vol) * h.vol * v.share(name, o.by, o.yours)
  let loud = spec.level + decibels(vol) + v.db(v.busOf(name, o.by, o.yours, o.front))
  result = VoiceId()
  if v.mixer.bank.count[name] > 0 and v.room(name, loud, o.by, o.yours, float64(o.delay)):
    var at = v.now + samples(float64(o.delay))
    let mine = if o.by == v.me: 1 else: 0
    var crowded = false
    if abs(at - v.recent[name][mine].at) < samples(0.07):
      inc v.recent[name][mine].count
      let count = v.recent[name][mine].count
      crowded = count > 3
      if not crowded:
        at = max(at, v.recent[name][mine].at) + samples(0.012 + v.random.roll64() * 0.02)
        vol *= pow(0.62, float64(count - 1))
        v.recent[name][mine].at = at
    else: v.recent[name][mine] = Recent(at: at, count: 1)
    if not crowded: result = v.start(name, v.nextTake(name), vol, at, h, o)

proc cut*(v: var Voices; names: set[SoundName]; ease = 0.08; by: int = Nobody; within = Inf) =
  ## Hushes all sounds of `names`; with `by` only those of one unit, with
  ## `within` those that started less than so many seconds ago.
  for i in 0 ..< Channels:
    if v.voices[i].name in names and (by == Nobody or int(v.voices[i].by) == by) and
        seconds(v.now - v.voices[i].starts) < within:
      hushAt v, i, ease

proc silence*(v: var Voices; ease: float64; spare: set[SoundName] = {}) =
  ## Hushes everything but loops and `spare`.
  for i in 0 ..< Channels:
    if v.voices[i].name notin spare and not v.voices[i].loops: hushAt v, i, ease

# Loops

func loop*(v: var Voices; name: SoundName; key: int; o: PlayOptions): bool {.discardable.} =
  ## Keeps a sound going, one for each `key`. Say so before every `update`; it
  ## fades out when that stops. A `vol` of 0 gives its voice away. True when it is
  ## new.
  var i = 0
  while i < v.wished and (v.wishes[i].name != name or v.wishes[i].key != int32(key)): inc i
  result = i == v.wished
  if result and i < Wishes:
    v.wishes[i] = Wish(name: name, key: int32(key), options: o, fresh: true,
      vol: -1, pitch: -1)
    inc v.wished
  elif not result:
    v.wishes[i].options = o
    v.wishes[i].fresh = true

proc beginLoop(v: var Voices; i: int; vol: float64; h: Hearing) =
  let name = v.wishes[i].name
  let o = v.wishes[i].options
  if v.mixer.bank.count[name] > 0 and v.now >= v.wishes[i].tryAt:
    let take = int(v.mixer.bank.first[name])
    let loud = Specs[name].level + decibels(vol)
    let rank = float64(Specs[name].prio * 8 + (if o.by == Nobody or o.by == v.me: 6 else: 0))
    let bus = v.busOf(name, o.by, o.yours, false)
    let to = v.findChannel(rank + loud)
    if to < 0: v.wishes[i].tryAt = v.now + samples(Again)
    else:
      let t = v.mixer.bank.takes[take]
      send v.mixer, Command(kind: Start, target: to, at: v.now, take: int32(take),
        bus: bus, value: float32(vol), pitch: o.pitch, loops: true, fadeIn: Rate div 10,
        pos: v.random.roll64() * float64(t.frames - 1), place: placeOf(h, t.channels > 1))
      v.wishes[i].voice = v.claim(to, name, take, o.by, bus, rank, loud, v.now, Forever)
      v.wishes[i].vol = float32(vol)
      v.wishes[i].pitch = o.pitch
      v.wishes[i].spot = h

proc stepLoop(v: var Voices; i: int) =
  let name = v.wishes[i].name
  let o = v.wishes[i].options
  var id = v.wishes[i].voice
  if id.isSome and (not v.holds(id) or v.voices[id.index].going):
    # Another sound took its voice.
    id = VoiceId()
    v.wishes[i].voice = id
    v.wishes[i].tryAt = v.now + samples(Again)
  if o.vol != 0 or id.isSome:
    let h =
      if o.placed: v.ears.hear(o.spot, v.reach(name, o.by, o.yours))
      else: Hearing(vol: 1, pan: 0, far: 0)
    let vol = float64(o.vol) * h.vol * v.share(name, o.by, o.yours)
    let loud = Specs[name].level + decibels(vol)
    let least = v.floorOf(name, o.by, o.yours)
    let bus = v.busOf(name, o.by, o.yours, false)
    if loud + v.db(bus) < least - (if id.isSome: 4.0 else: 0.0):
      hush v, id, 0.2
      v.wishes[i].voice = VoiceId()
    elif not id.isSome: beginLoop v, i, vol, h
    else:
      let to = int(id.index)
      v.voices[to].loud = float32(loud)
      if abs(vol - float64(v.wishes[i].vol)) > 0.03 * vol:
        v.wishes[i].vol = float32(vol)
        send v.mixer, Command(kind: Gain, target: to, value: float32(vol),
          time: Rate div 10)
      if abs(o.pitch - v.wishes[i].pitch) > 0.004:
        v.wishes[i].pitch = o.pitch
        send v.mixer, Command(kind: Pitch, target: to, value: o.pitch,
          time: Rate div 10)
      if abs(h.pan - v.wishes[i].spot.pan) > 0.015 or abs(h.far - v.wishes[i].spot.far) > 0.02:
        v.wishes[i].spot = h
        send v.mixer, Command(kind: Move, target: to,
          place: placeOf(h, v.mixer.bank.takes[int(v.voices[to].take)].channels > 1))

# Once per frame

proc update*(v: var Voices) =
  ## Follows the loops and balances the buses.
  var i = 0
  while i < v.wished:
    if v.wishes[i].fresh:
      stepLoop v, i
      v.wishes[i].fresh = false
      inc i
    else:
      hush v, v.wishes[i].voice, 0.12
      dec v.wished
      v.wishes[i] = v.wishes[v.wished]
  var others = 1e-9
  var all = 1e-9
  for i in 0 ..< Channels:
    let bus = v.voices[i].bus
    if v.voices[i].until >= v.now and bus != Air:
      let power = pow(10, v.still(i) / 10)
      all += power * v.buses[bus].vol * v.buses[bus].vol
      if bus == Others: others += power
  v.din = max(10 * log10(all), v.din - 60 * seconds(v.now - v.seen))
  v.seen = v.now
  let crowded = min(1.0, pow(OthersGoal / others, 0.35))
  let othersVol = v.buses[Others].vol
  if abs(crowded - othersVol) > 0.05 or (crowded == 1 and othersVol < 1):
    level v, Others, crowded, if crowded < othersVol: 0.05 else: 0.3
  let calm = max(0.2, min(1.0, (AirGoal - 10 * log10(all)) / 14))
  let airVol = v.buses[Bus.Air].vol
  if abs(calm - airVol) > 0.05:
    level v, Bus.Air, calm, if calm < airVol: 0.12 else: 1.2
  for bus in [World, Others, Crowd, Air, Music]: stepDips v, bus

func count*(v: Voices): int =
  ## How many sounds are playing.
  result = 0
  for i in 0 ..< Channels:
    if v.voices[i].until > v.now: inc result
