## Makes one take of a sound: lays its recordings down, brings them to the
## sound's level, and rounds off what is too loud.

import std/math
import ../../sound/[filters, names, notes, ramps, specs]
import packs, recipes, score

const
  Block = 480                   # loudness is measured in 10 ms blocks
  Knee = 0.62                   # peaks above this are rounded off
  Headroom = 0.33
  QuietTreble = -58.0           # below this, half the sample rate is enough
  Longest = 12.0                # seconds; longer sounds are cut
  WallNoteLevel = -17.0
  HalfTaps = 12

type
  Made* = object
    ## A finished take.
    left*, right*: seq[float32] ## `right` is empty when mono
    half*: bool                 ## at half the sample rate
    gain*: float64              ## brings it to the sound's level
    fade*: seq[float32]         ## loudness every 50 ms, in dB below the peak

  Meter = object
    ## What a take sounds like.
    shelfBoost, lowCut: Filter  # the ear's response, as in BS.1770
    blocks: seq[float64]        # weighted energy per 10 ms
    peak, energy, treble: float64

  Renderer* = object
    packs*: Packs
    kernels: Kernels
    half: array[HalfTaps, float64]
    halfGain: float64

func decibels(ratio: float64): float64 = pow(10, ratio / 20)

proc newRenderer*(packs: sink Packs): Renderer =
  result = Renderer(packs: packs)
  var sum = 0.0
  for i in 0 ..< HalfTaps:
    let n = float64(2 * i + 1)
    result.half[i] = sin(PI * n / 2) / (PI * n) * (0.54 + 0.46 * cos(PI * n / 24))
    sum += result.half[i]
  result.halfGain = 1 / (1 + 4 * sum)

func measure(m: var Meter; channel: range[0..1]; data: seq[float32]) =
  for i in 0 ..< len(data):
    let x = float64(data[i])
    let y = m.lowCut.run(channel, m.shelfBoost.run(channel, x))
    m.blocks[i div Block] += y * y
    if i >= 4:
      # A fourth difference: grows with the treble.
      let d = x + float64(data[i - 4]) -
        4 * (float64(data[i - 1]) + float64(data[i - 3])) + 6 * float64(data[i - 2])
      m.peak = max(m.peak, abs(x))
      m.energy += x * x
      m.treble += d * d

func loudness(blocks: seq[float64]; window: float64): float64 =
  ## The loudest stretch of `window` seconds, in LUFS.
  let count = max(1, roundHalfUp(window / 0.01))
  var sum = 0.0
  var most = 0.0
  for i in 0 ..< len(blocks):
    sum += blocks[i]
    if i >= count: sum -= blocks[i - count]
    most = max(most, sum)
  result = 10 * log10(most / float64(count * Block) + 1e-12) - 0.69

func blendLoop(data: var seq[float32]; len: int) =
  let overlap = len(data) - len
  for i in 0 ..< overlap:
    let r = float64(i) / float64(overlap)
    data[i] = float32(float64(data[i]) * sin(r * PI / 2) +
      float64(data[len + i]) * cos(r * PI / 2))

func fadeEnd(data: var seq[float32]; len: int) =
  for i in 0 ..< min(960, len):
    data[len - 1 - i] = float32(float64(data[len - 1 - i]) * (float64(i) / 960))

func limit(data: var seq[float32]; gain: float64) =
  for x in mitems(data):
    let y = float64(x) * gain
    let size = abs(y)
    x = float32(
      if size < Knee: y
      else: (if y < 0: -1.0 else: 1.0) *
        (Knee + Headroom * tanh((size - Knee) / Headroom)))

func halved(r: Renderer; data: seq[float32]; wraps: bool): seq[float32] =
  ## Half the sample rate.
  let len = len(data)
  result = newSeq[float32](len div 2)
  for i in 0 ..< len(result):
    let at = i * 2
    var sum = float64(data[at])
    for t in 0 ..< HalfTaps:
      let reach = 2 * t + 1
      var pair = 0.0
      if at - reach >= 0: pair += float64(data[at - reach])
      elif wraps: pair += float64(data[(at - reach + len) mod len])
      if at + reach < len: pair += float64(data[at + reach])
      elif wraps: pair += float64(data[(at + reach) mod len])
      sum += 2 * r.half[t] * pair
    result[i] = float32(sum * r.halfGain)

func written*(packs: Packs; name: SoundName; take: int): Score =
  ## The recordings that make up a take.
  result = initScore(packs.catalog, $name, take,
    nameSeed($name) + uint32(take) * 7919'u32, Specs[name].loop, windup(name))
  result.perform(name)

func longest*(name: SoundName): int =
  ## The most frames that a take can use: a loop's end is blended into its start.
  int(ceil((if Specs[name].loop > 0: Specs[name].loop + LoopOverlap else: Longest) * Hz))

proc finish*(r: Renderer; name: SoundName; left, right: sink seq[float32]): Made =
  ## Brings what was recorded for `name` to its level; `right` is empty when mono. A
  ## loop has to be as long as `longest` says.
  let spec = Specs[name]
  let loops = spec.loop > 0
  let count = len(left)
  let stereo = len(right) > 0
  result = Made(left: left, right: right)
  var m = Meter(shelfBoost: newFilter(Highshelf, 1682, gain = 4),
    lowCut: newFilter(Highpass, 38, q = -6),
    blocks: newSeq[float64]((count + Block - 1) div Block))
  m.measure(0, result.left)
  if stereo: m.measure(1, result.right)
  let level = if name in {Wall68..Wall95}: WallNoteLevel else: spec.level
  let loudest = loudness(m.blocks, if loops: 0.4 else: 0.15)
  result.gain = if m.peak > 1e-5: decibels(level - loudest) else: 0.0

  var len = count
  if loops:
    len = roundHalfUp(spec.loop * Hz)
    blendLoop(result.left, len)
    if stereo: blendLoop(result.right, len)
  else:
    # Silence at the end is cut off.
    let floor = max(m.peak * 0.0015, 9e-4 / (if result.gain != 0: result.gain else: 1.0))
    while len > 960 and abs(float64(result.left[len - 1])) < floor and
        (not stereo or abs(float64(result.right[len - 1])) < floor):
      dec len
    len = min(count, len + 240)
    fadeEnd(result.left, len)
    if stereo: fadeEnd(result.right, len)
  shrink result.left, len
  if stereo: shrink result.right, len
  if result.gain * m.peak > Knee:
    limit(result.left, result.gain)
    limit(result.right, result.gain)
    result.gain = 1
  result.half = level +
    10 * log10(m.treble / (20 * m.energy + 1e-9) + 1e-9) < QuietTreble
  if result.half:
    result.left = r.halved(result.left, loops)
    if stereo: result.right = r.halved(result.right, loops)
  for i in 0 ..< int(ceil(float64(len) / Hz * 20)):
    var most = 1e-12
    for b in i * 5 ..< min(len(m.blocks), i * 5 + 5): most = max(most, m.blocks[b])
    add result.fade, float32(min(0.0, 10 * log10(most / float64(Block)) - 0.69 - loudest))

proc render*(r: var Renderer; name: SoundName; take: int): Made =
  let score = written(r.packs, name, take)
  let count =
    if Specs[name].loop > 0: longest(name)
    else: min(longest(name), int(ceil((score.ends + 0.03) * Hz)))
  var left = newSeq[float32](count)
  var right: seq[float32] = @[]
  if Specs[name].wide or score.wide: right = newSeq[float32](count)
  for spin in score.spins:
    let recording = r.packs.samples(spin.clip.pack, spin.clip.channels)
    if recording != nil:
      r.kernels.layDown(spin, recording, 0, spin.count, left, right)
  result = r.finish(name, ensureMove left, ensureMove right)
