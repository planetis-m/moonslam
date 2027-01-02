## The sound system and the tool that bakes its sounds.
## Recordings are replaced by made-up ones, so only two tests need the game's own files.

import std/[atomics, dirs, files, math, os, paths, strutils, syncio]
import kit/ffi/[al, sdl_core]
import ../checks
import ../../core/chance
import ../../sound/[bank, decks, filters, limiter, mixer, music, names, notes, pieces,
  ramps, reverb, sounds, specs, voices]
import ../../tools/bake/[packs, recipes, render, score]

{.feature: "assumeSync".}

const Art = path"art"

func near(a, b: float64; by = 1e-9): bool = abs(a - b) <= by

proc raisesValue(s: string): bool =
  result = false
  try: discard parseNote(s)
  except ErrorCode as e: result = e == ValueError

proc madeUp(): Packs {.raises.} =
  ## All packs, filled with tones and noise.
  result = openPacks(path("nimcache/no-such-folder"), path("nimcache/no-such-folder"))
  var files: seq[tuple[pack: string, channels: int, file: string]] = @[]
  for f in result.files: add files, f
  check files.len == 33
  for channels in 1..2:
    # Longer than the end of the last clip of any pack.
    let frames = if channels == 1: 580_000 else: 4_620_000
    var random = Chance(seed: uint32(channels))
    var data = newSeq[int16](frames * channels)
    var hum = 0.0
    for i in 0 ..< frames:
      hum = 0.9 * hum + 0.1 * (random.roll64() * 2 - 1)
      for ch in 0 ..< channels: data[i * channels + ch] = int16(hum * 20000)
    let samples = Samples(data: data, channels: channels, origin: 0)
    for f in files:
      if f.channels == channels: result.provide(f.pack, samples)

proc testNotes() {.raises.} =
  check parseNote("A4") == 69
  check parseNote("C5") == 72
  check parseNote("Bb4") == 70
  check parseNote("C#-1") == 1
  check near(parseNote("C5+11"), 72.11)
  check near(parseNote("D5-20"), 73.8)
  check raisesValue("")
  check raisesValue("H4")
  check raisesValue("C")
  check raisesValue("C5+")
  check raisesValue("C5x")
  check chordWall("C") == [72, 76, 79, 84, 88]
  check chordWall("Am") == [69, 72, 76, 81, 84]
  check chordWall("F#") == [70, 73, 78, 82, 85]
  # Every chord of every piece is one.
  for style in Pieces:
    for piece in style:
      var chord = ""
      for c in piece.chords & " ":
        if c == ' ':
          discard chordWall(chord)
          chord = ""
        else: add chord, c

proc testPacks() {.raises.} =
  let p = openPacks(path("nimcache/no-such-folder"), path("nimcache/no-such-folder"))
  let stamps = p.catalog.versions("crowd/stamp")
  check stamps.len == 4
  for i in 0..3: check stamps[i].version == i + 1
  check p.catalog.versions("walls/note")[0].note == "C5+11"
  check p.catalog.versions("walls/none").len == 0

  var bad = 0
  for text in ["{", """{"packs": {"a": {"files": ["x.webm"], "at": {"b": [1, 2, 1, 0]}}}}""",
      """{"packs": {"a": {"files": ["x.webm"], "at": {"b.1": [1, 2]}}}}""",
      """{"packs": {"a": {"files": ["x.webm"], "at": {"b.1": [1, 2, 3, 0]}}}}"""]:
    try: discard parsePacks(text, path("."), path("."))
    except ErrorCode: inc bad
  check bad == 4

  # A marker 1234 frames in, in a stereo file.
  var data = newSeq[int16](2 * 8000)
  for i in 0 ..< 720:
    let t = float64(i) / 48000
    let swell = sin(PI * float64(i) / 720)
    let x = 0.5 * swell * swell *
      sin(2 * PI * (1200 * t + 5600 * t * t * 48000 / 720 / 2))
    data[2 * (1234 + i)] = int16(x * 30000)
  check findMarker(data, 2) == 1234

  # A missing file is silence.
  var missing = openPacks(path("nimcache/no-such-folder"), path("nimcache/no-such-folder"))
  check missing.samples("ui", 1) == nil
  check missing.samples("ui", 1) == nil
  check missing.tune("ska.day1").file == ""
  check missing.warned.len == 2

proc testScores() {.raises.} =
  let p = openPacks(path("nimcache/no-such-folder"), path("nimcache/no-such-folder"))
  for name in low(SoundName)..high(SoundName):
    for take in 0 ..< Specs[name].takes:
      var s = initScore(p.catalog, $name, take, nameSeed($name),
        Specs[name].loop, windup(name))
      s.perform(name)
      check s.missing.len == 0, $name
      check s.spins.len > 0 and s.ends > 0, $name
      if Specs[name].loop > 0:
        # A loop's recordings cover it and its overlap to the end.
        check near(s.ends, Specs[name].loop + LoopOverlap, 0.7), $name

  # A clip recorded at D5 and wanted at D4 plays at half speed.
  var blow = initScore(p.catalog, "moon.blow", 0, 1, 0, 0)
  blow.perform(MoonBlow)
  let recorded = p.catalog.versions("moon/blow")[0].note
  check near(blow.spins[0].step,
    pow(2, (62 - parseNote(recorded)) / 12), 1e-9)

proc testSpin() =
  # Copied straight, backwards, and with a pan.
  let c = Clip(pack: "a", version: 1, start: 10, len: 100, channels: 1, hit: 0,
    note: "")
  var data = newSeq[int16](200)
  for i in 0 ..< 200: data[i] = int16(i * 100)
  let samples = Samples(data: data, channels: 1, origin: 5)
  var kernels = default(Kernels)
  var left = newSeq[float32](50)
  var right = newSeq[float32](50)
  var spin = Spin(clip: c, first: 0, count: 50, origin: 20, step: 1, vol: 1,
    pan: 0, fadeIn: 0, fadeOut: 0, equalPower: false)
  kernels.layDown(spin, samples, 0, 50, left, right)
  check near(float64(left[3]), 3800.0 / 32768, 1e-6)
  check left[3] == right[3]
  spin.step = -1
  spin.pan = 1
  left = newSeq[float32](50)
  right = newSeq[float32](50)
  kernels.layDown(spin, samples, 0, 50, left, right)
  check near(float64(left[3]), 0, 1e-6)
  check near(float64(right[3]), 3200.0 / 32768, 1e-6)
  # Resampling keeps a straight line straight.
  spin.step = 0.75
  spin.pan = 0
  left = newSeq[float32](50)
  right = @[]
  kernels.layDown(spin, samples, 0, 50, left, right)
  check near(float64(left[20]), (3500 + 0.75 * 20 * 100) / 32768, 1e-4)

proc testRender(): Bank {.raises.} =
  ## Two takes of every sound, as the tool bakes them.
  result = newBank()
  var r = newRenderer(madeUp())
  for name in low(SoundName)..high(SoundName):
    let spec = Specs[name]
    for i in 0 ..< min(2, spec.takes):
      let made = r.render(name, i)
      let frames = made.left.len
      let rate = if made.half: 24000.0 else: 48000.0
      let seconds = float64(frames) / rate
      check made.right.len == 0 or made.right.len == frames, $name
      if spec.wide: check made.right.len == frames, $name
      if spec.loop > 0: check near(seconds, spec.loop, 1e-3), $name
      else:
        check seconds <= min(12.0, written(r.packs, name, i).ends + 0.03) + 1e-4, $name
        check seconds > 0.01, $name
      check made.fade.len == int(ceil(seconds * 20)), $name
      check made.gain > 0, $name
      var peak = 0.0
      var finite = true
      for x in made.left:
        if not (abs(x) < 1e6): finite = false
        peak = max(peak, abs(float64(x)))
      check finite, $name
      check peak * made.gain > 1e-4 and peak * made.gain < 1, $name
      var samples = newSeq[int16](frames)
      for k in 0 ..< frames: samples[k] = int16(float64(made.left[k]) / peak * 32767)
      add result, name, Take(first: 0, frames: int32(frames), channels: 1,
        rate: if made.half: 0.5 else: 1, gain: float32(made.gain * peak / 32767),
        fade: 0, fades: 0), samples, made.fade

proc bytesOf(file: Path): seq[uint8] {.raises.} =
  let text = readFile(file)
  result = newSeq[uint8](text.len)
  for i in 0 ..< text.len: result[i] = uint8(text[i])

proc testBank() {.raises.} =
  ## One real stream, written and read back.
  let tune = Art / path"music/music-ska.win.c9438ee3.ogg"
  let data = bytesOf(tune)
  let ogg = stb_vorbis_open_memory(addr data[0], cint(data.len), nil, nil)
  check ogg != nil
  let frames = int(stb_vorbis_stream_length_in_samples(ogg))
  var samples = newSeq[int16](frames * 2)
  check int(stb_vorbis_get_samples_short_interleaved(ogg, 2, addr samples[0],
    cint(samples.len))) == frames
  stb_vorbis_close(ogg)
  var b = newBank()
  add b, Slam, Take(first: 0, frames: 2, channels: 2, rate: 0.5, gain: 0.25, fade: 0,
    fades: 0), samples.toOpenArray(0, 3), [-1.5'f32]
  add b, Slam, Take(first: 0, frames: int32(frames - 2), channels: 2, rate: 1, gain: 1, fade: 0,
    fades: 0), samples.toOpenArray(4, samples.len - 1), [0'f32, -3]
  b.tunes[Style.Ska][Part.Win] = Tune(file: "a tune.ogg", origin: 4711)
  let file = path("nimcache/tsound.pack")
  save b, @[Stream(first: 0, values: samples.len, at: 0, size: data.len, channels: 2)], data, file
  let c = loadBank(file)
  check c.samples == b.samples and c.fades == b.fades and c.takes.len == 2
  check c.count[Slam] == 2 and c.count[SlamGood] == 0
  let t = c.takes[int(c.first[Slam]) + 1]
  check t.first == 4 and t.frames == int32(frames - 2) and t.fade == 1 and t.fades == 2 and
    t.rate == 1
  check c.tunes[Style.Ska][Part.Win].file == "a tune.ogg"
  check c.tunes[Style.Ska][Part.Win].origin == 4711
  # A stream that is too short.
  var refused = false
  save b, @[Stream(first: 0, values: samples.len, at: 0, size: data.len div 2, channels: 2)],
    data, file
  try: discard loadBank(file)
  except ErrorCode as e: refused = e == IOError
  check refused
  # A file of something else.
  let f = open(file, fmWrite)
  write f, "Not a bank, but long enough to hold all seven numbers of its head."
  close f
  refused = false
  try: discard loadBank(file)
  except ErrorCode as e: refused = e == SyntaxError
  check refused
  discard tryRemoveFile(file)

proc testFilters() =
  # A low-pass lets a constant through, a high-pass doesn't.
  var low = newFilter(Lowpass, 500)
  var high = newFilter(Highpass, 500)
  var shelf = newFilter(Lowshelf, 180, gain = -6)
  var a, b, c = 0.0
  for i in 0 ..< 48000:
    a = low.run(0, 1)
    b = high.run(0, 1)
    c = shelf.run(0, 1)
  check near(a, 1, 1e-6)
  check near(b, 0, 1e-6)
  check near(c, pow(10, -6.0 / 20), 1e-6)

proc testRamps() =
  var r = ramp(1)
  var v = default(Signal)
  go r, 3, 1024
  fill r, v
  check v[0] == 1 and near(float64(v[256]), 1.5, 1e-6)
  check near(float64(r.skip), 3) and r.left == 0
  fill r, v
  check v[0] == 3 and v[511] == 3
  go r, 0, 100                   # shorter than a block
  fill r, v
  check near(float64(v[50]), 1.5, 1e-6) and v[100] == 0 and v[511] == 0
  go r, 7, 0
  check r.skip == 7

proc testReverb() =
  # The rooms are at unit energy, and the FFT gives what the sum gives.
  for channel in 0..1:
    let r = impulse(Court, channel)
    check r.len == 26400
    var energy = 0.0
    for x in r: energy += float64(x) * float64(x)
    check near(energy, 1, 1e-5)
  check impulse(Stadium, 0).len == 115200
  let left = impulse(Court, 0)
  let right = impulse(Court, 1)
  var c = newConvolver(Court)
  var input = default(Stereo)
  input[0][7] = 1
  input[1][100] = 0.5
  input[0][500] = -0.25
  let silent = default(Stereo)
  for b in 0..60:
    var got = default(Stereo)
    c.run(if b == 0: input else: silent, b == 0, 1, got)
    for i in 0 ..< BlockLen:
      let t = b * BlockLen + i
      var l = 0.0
      var r = 0.0
      if t >= 7 and t - 7 < left.len: l += float64(left[t - 7])
      if t >= 500 and t - 500 < left.len: l -= 0.25 * float64(left[t - 500])
      if t >= 100 and t - 100 < right.len: r += 0.5 * float64(right[t - 100])
      check near(float64(got[0][i]), l, 1e-5)
      check near(float64(got[1][i]), r, 1e-5)

proc testLimiter() =
  # Quiet sounds only get their 0.6 dB, a moment later; loud ones, also when they
  # come out of nothing, stay below the ceiling.
  var l = newLimiter()
  var before = 0.0
  for b in 0 ..< 200:
    let vol = if b < 100: 0.1 elif b < 150: 4.0 else: 0.1
    var x = default(Stereo)
    for i in 0 ..< BlockLen:
      let t = float64(b * BlockLen + i) / 48000
      x[0][i] = float32(vol * sin(2 * PI * 440 * t))
      x[1][i] = -x[0][i] / 2
    run l, x
    var peak = 0.0
    for i in 0 ..< BlockLen:
      peak = max(peak, abs(float64(x[0][i])))
      check near(float64(x[1][i]), -float64(x[0][i]) / 2, 1e-6)
    check peak <= 0.8901
    if b == 50: check near(peak, 0.107, 1e-3)
    if b == 120: check peak > 0.8
    if b == 151: before = peak
  check before < 0.1           # still down after the loud part
  var late = newLimiter()
  var click = default(Stereo)
  click[0][3] = 0.5
  run late, click
  check near(float64(click[0][323]), 0.535, 1e-6) # 320 samples later

proc testHearing() =
  let ears = Ears(x: 0, z: 0)
  let here = ears.hear((x: 0'f32, z: 0'f32), 36)
  check here.vol == 1 and here.pan == 0 and here.far == 0
  check ears.hear((x: 40'f32, z: 0'f32), 36).vol == 0
  check ears.hear((x: 40'f32, z: 0'f32), 0).vol == 1
  let right = ears.hear((x: 10'f32, z: 0'f32), 36)
  check right.pan > 0 and right.vol < 1 and right.vol > 0
  let turned = Ears(x: 0, z: 0, side: -1)
  check near(turned.hear((x: 10'f32, z: 0'f32), 36).pan, -right.pan)

type Loudest = tuple[left, right: float64]

proc mixOne(v: var Voices): Loudest =
  ## Mixes a block and returns its peaks.
  var o = default(Stereo)
  mixBlock v.mixer, o
  v.now = v.mixer.clock
  result = (left: 0.0, right: 0.0)
  for i in 0 ..< BlockLen:
    check abs(o[0][i]) < 0.9 and abs(o[1][i]) < 0.9
    result.left = max(result.left, abs(float64(o[0][i])))
    result.right = max(result.right, abs(float64(o[1][i])))

proc rest(v: var Voices; blocks: int): Loudest {.discardable.} =
  result = (left: 0.0, right: 0.0)
  for i in 0 ..< blocks:
    update v
    let x = v.mixOne
    result = (left: max(result.left, x.left), right: max(result.right, x.right))

proc testVoices(bank: sink Bank) =
  var v = newVoices(newMixer(bank))
  v.me = 1
  check v.mixOne.left == 0
  # One sound sounds, then ends, for the game as for the mixer.
  let one = v.play(UiLock)
  check one.isSome and v.count == 1 and v.starts(one) == v.starts(one)
  check v.rest(2).left > 0.001
  check v.mixer.sounding == 1
  var blocks = 0
  while v.count > 0 and blocks < 2000:
    rest v, 1
    inc blocks
  rest v, 2
  check v.count == 0 and v.mixer.sounding == 0
  # The same sound at the same time: three at most.
  var heard = 0
  for i in 0 ..< 6:
    if v.play(UiClick).isSome: inc heard
  check heard == 3
  rest v, 400
  # From the right, and at an exact time.
  check v.play(HitLight, PlayOptions(placed: true, spot: (x: 12'f32, z: 0'f32),
    delay: 0.1)).isSome
  check v.rest(8).right < 1e-4
  let side = v.rest(8)
  check side.right > side.left * 1.5
  rest v, 400
  # It ends when it has to.
  let short = v.play(MoonFall, PlayOptions(ends: 0.25))
  check short.isSome
  rest v, 26
  check v.count == 0
  rest v, 400                    # the rooms fall silent
  # Never more than 22 voices, and the important one gets in.
  for name in low(SoundName)..high(SoundName):
    if Specs[name].loop == 0 and Specs[name].prio < 5:
      play v, name
      rest v, 1
      check v.count <= Heard + 5 # those pushed out still fade
  let old = v.play(MeBig)
  check old.isSome
  rest v, 5
  check v.count <= Heard
  hush v, old
  rest v, 1200
  check v.count == 0 and v.starts(old) > 0 and v.mixer.missed == 0
  # Out of reach, and too faint among strangers.
  check not v.play(HitLight, PlayOptions(placed: true, spot: (x: 200'f32, z: 0'f32))).isSome
  check not v.play(StepMoss, PlayOptions(placed: true, spot: (x: 14'f32, z: 0'f32),
    by: 5)).isSome
  # A handle doesn't reach the sound that took the place of its own.
  let first = v.play(UiLock)
  rest v, 1200
  let second = v.play(UiLock)
  check second.index == first.index and second != first
  hush v, first
  rest v, 1
  check v.count == 1
  rest v, 1200
  # A loop goes on for as long as it is asked for.
  var o = PlayOptions(placed: true, spot: (x: 3'f32, z: 0'f32))
  check v.loop(CrabLoop, 7, o)
  for i in 0 ..< 1000:
    check not v.loop(CrabLoop, 7, o)
    rest v, 1
  check v.count == 1
  o.vol = 0.5
  loop v, CrabLoop, 7, o
  check v.rest(1).left > 0
  rest v, 100
  check v.count == 0 and v.mixer.sounding == 0
  # Nothing repeats at once.
  var last = -1
  for i in 0 ..< 40:
    let id = v.play(WallKnock)
    if id.isSome:
      let take = v.takeOf(id)
      check take != last
      last = take
    rest v, 60

proc testBand() {.raises.} =
  # Without a thread that reads, the band still follows the scenes, in silence.
  var s = newSounds(newBank(), Style.Ska)
  var o = default(Stereo)
  want s.band, Title
  check s.band.scene == Title
  for i in 0 ..< 5:
    mixBlock s, o
    update s
  want s.band, Moon
  check s.band.scene == Title       # waits for the bar line
  let before = s.now
  while s.band.scene != Moon and s.now < 10:
    want s.band, Moon
    update s
    mixBlock s, o
  check s.band.scene == Moon and s.now - before <= 2.181819 + 0.1
  # Moon plays Ska's night piece.
  check s.band.nextBeat - s.now <= 2.222222 / 4 + 0.02
  let wall = s.band.chord
  check wall[0] >= 69 and wall[4] > wall[0]

type Tail = object
  ## A deck's output over some time.
  level, treble: float64      ## of the steady part and the high tone in each ring

proc playBand(b: var Band; m: Mixer; seconds: float64): Tail =
  ## Runs the band with the reader played by hand, whose pieces are all alike. The
  ## result is of the last tenth of a second.
  result = Tail(level: 0, treble: 0)
  var o = default(Stereo)
  let blocks = int(seconds * float64(Rate) / float64(BlockLen))
  const Last = 10
  for i in 0 ..< blocks:
    for deck in 0 ..< DeckCount:
      if atomicLoad(m.reader.reels[deck].order) == Broken:
        atomicStore(m.reader.reels[deck].order, Ready)
        atomicStore(m.reader.reels[deck].read, 0)
      let read = atomicLoad(m.reader.reels[deck].read)
      atomicStore(m.reader.reels[deck].written, read + RingLen)
    b.now = m.clock
    update b
    mixBlock m, o
    if i >= blocks - Last:
      var sum, size = 0.0
      for x in o[0]: sum += float64(x)
      sum /= float64(BlockLen)
      for x in o[0]: size += abs(float64(x) - sum)
      result.level += sum / float64(Last)
      result.treble += size / float64(BlockLen * Last)

proc playing(m: Mixer; part: Part): bool =
  ## Whether a deck has taken more than the start of the piece.
  result = false
  for i in 0 ..< DeckCount:
    if m.reader.reels[i].part == part and atomicLoad(m.reader.reels[i].read) > BlockLen:
      result = true

proc openBand(m: Mixer): Band {.raises.} =
  for deck in 0 ..< DeckCount:
    for i in 0 ..< 2 * RingLen:
      # A steady value and a tone of 12 kHz.
      m.reader.reels[deck].ring[i] = if i div 2 mod 4 < 2: 12000'i16 else: 4000
  result = newBand(m, Style.Ska, 1)

proc testNight() {.raises.} =
  ## Day, dusk, moon: the day runs down, the dusk opens up until the moon falls,
  ## and the moon's music grows with the heat.
  var trebles: array[2, float64] = [0, 0]
  for i in 0..1:
    let m = newMixer(newBank())
    var b = m.openBand
    go b, Scene.Day
    let day = b.playBand(m, 3)
    check day.level > 0.01 and day.treble > 0.01
    var deck = 0
    if atomicLoad(m.reader.reels[1].read) > atomicLoad(m.reader.reels[0].read): deck = 1
    # At full speed, then at the end of running down.
    var before = atomicLoad(m.reader.reels[deck].read)
    discard b.playBand(m, 0.2)
    let full = atomicLoad(m.reader.reels[deck].read) - before
    want b, Scene.Dusk
    moonFalls b, 12
    discard b.playBand(m, 0.6)
    check b.scene == Scene.Dusk
    before = atomicLoad(m.reader.reels[deck].read)
    discard b.playBand(m, 0.2)
    let slow = atomicLoad(m.reader.reels[deck].read) - before
    check slow > 0 and float64(slow) < 0.7 * float64(full)
    # The sooner the moon falls, the sooner it is bright.
    let early = b.playBand(m, 1)
    check m.playing(Part.Night) and early.treble < 0.1 * day.treble
    moonFalls b, (if i == 0: 3.0 else: 12.0)
    trebles[i] = b.playBand(m, 2.5).treble
    check trebles[i] > early.treble
  check trebles[0] > 1.5 * trebles[1]

proc testHeat() {.raises.} =
  let m = newMixer(newBank())
  var b = m.openBand
  go b, Scene.Moon
  let cool = b.playBand(m, 3)
  check m.playing(Part.Night) and not m.playing(Part.Final)
  b.heat = 1
  let hot = b.playBand(m, 3)
  check near(hot.level / cool.level, pow(10, 2 / 20), 0.03) # 2 dB
  check hot.treble > 1.5 * hot.level / cool.level * cool.treble
  b.heat = 0
  check near(b.playBand(m, 3).level, cool.level, 0.03 * cool.level)
  # The last window of a core has a piece of its own, at dusk and with the moon.
  for scene in [Scene.Dusk, Scene.Moon]:
    let other = newMixer(newBank())
    var last = other.openBand
    last.final = true
    go last, scene
    discard last.playBand(other, 1)
    check other.playing(Part.Final) and not other.playing(Part.Night)

proc testDecks() =
  # A deck plays what is in its ring from a sample on, and fades it out. The
  # reader is played by hand.
  let m = newMixer(newBank())
  for i in 0 ..< 2 * RingLen: m.reader.reels[1].ring[i] = 16384
  atomicStore(m.reader.reels[1].written, 9000)
  send m, Command(kind: DeckStart, target: 1, at: 700, value: 0.5, pitch: 14.2)
  send m, Command(kind: DeckStop, target: 1, at: 512 * 8, time: 512)
  var o = default(Stereo)
  mixBlock m, o
  check o[0][511] == 0
  mixBlock m, o                  # the limiter gives it 320 samples later
  check o[0][400] == 0 and o[0][188 + 320] != 0
  mixBlock m, o
  mixBlock m, o
  check near(float64(o[0][100]), 0.2675, 0.002) # 0.5 * 0.5 * 1.07
  for i in 4..9: mixBlock m, o
  check o[0][511] == 0
  # Six and a half blocks and the fade.
  check atomicLoad(m.reader.reels[1].read) == 512 * 9 - 700
  check m.starved == 0
  # A ring that runs dry is noticed, unless the piece is over.
  send m, Command(kind: DeckStart, target: 1, at: m.clock, value: 0.5, pitch: 14.2)
  for i in 0 ..< 12: mixBlock m, o
  check m.starved > 0
  let starved = m.starved
  atomicStore(m.reader.reels[1].ended, 1)
  mixBlock m, o
  check m.starved == starved

proc testShipped() {.raises.} =
  ## The game's own files: every sound has its takes and every tune its file.
  let b = loadBank(Art / path"sounds.pack")
  for name in low(SoundName)..high(SoundName):
    check int(b.count[name]) == Specs[name].takes, $name
  for t in b.takes:
    check int(t.first) >= 0 and int(t.first) + int(t.frames * t.channels) <= b.samples.len
  for style in low(Style)..high(Style):
    for part in low(Part)..high(Part):
      check fileExists($(Art / path"music" / path(b.tunes[style][part].file)))
  # A missing file is named.
  var named = false
  try: discard openSounds(path"nimcache/no-such-folder")
  except ErrorCode as e:
    named = e != ResourceExhaustedError and
      ($SDL_GetError()).contains("nimcache/no-such-folder/sounds.pack")
  check named

proc testCard() {.raises.} =
  # The whole thing on the dummy sound card, without files. The heap of SDL's
  # thread isn't set up, so the first allocation there would crash.
  var s = openSounds(newBank(), path("nimcache/no-such-folder"))
  play s, UiClick
  want s.band, Title
  for i in 0 ..< 20:
    update s
    SDL_Delay(16)
  check s.now > 0.1
  s.crowd(Ohh)
  s.signal(1, CrabOurs, 0.7)
  check s.signalEnds > s.now
  check s.gate("a", 1) and not s.gate("a", 1) and s.gate("a", 1, 2) and s.gate("b", 1)
  check near(s.gateOpens("a", 2), s.now + 1, 1e-4)
  holdGate s, "a", s.now
  check s.gate("a", 1)
  check s.rallyPitch() == 1
  check near(s.rallyPitch(), pow(2, 2.0 / 12))
  s.bounce(1, (x: 1'f32, z: 1'f32), 1, gong = false)
  s.bank(3, (x: 1'f32, z: 1'f32), 1, involved = true, near = true)
  s.restart()
  check s.signalEnds == 0 and s.gate("a", 1)
  s.volume(0, 0.5)              # silent, but the clock goes on
  let before = s.now
  SDL_Delay(100)
  update s
  check s.muted and s.now > before
  let load = s.load
  check load.blocks > 20 and load.missed == 0
  s.close()

proc testMixer*() {.raises.} =
  testNotes()
  testPacks()
  testScores()
  testSpin()
  testFilters()
  testRamps()
  testReverb()
  testLimiter()
  testHearing()
  testBank()
  testBand()
  testNight()
  testHeat()
  testDecks()
  testShipped()
  testCard()
  testVoices testRender()
