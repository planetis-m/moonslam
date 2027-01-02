## The two rooms: made-up impulse responses, and their convolution with the
## mix by partitioned FFT without added delay.

import std/math
import ../core/chance
import notes, ramps

type
  Room* {.pure.} = enum
    Court, Stadium

  RoomShape = object
    seconds, wait: float64
    open: array[2, float64]     # an extra fast decay, and the slow part's share
    taps: seq[array[2, float64]] # time and strength of early echoes
    bright, dark, bass: float64 # Hz: treble at the start and end; low cut

const
  FftLen = 2 * BlockLen
  Bins = BlockLen + 1

func shapeOf(room: Room): RoomShape =
  case room
  of Court:
    RoomShape(seconds: 0.55, wait: 0.004,
      taps: @[[0.007, 0.5], [0.013, 0.42], [0.021, 0.36], [0.033, 0.26],
        [0.048, 0.16]], bright: 7000, dark: 2200, bass: 230)
  of Stadium:
    RoomShape(seconds: 2.4, wait: 0.05, open: [0.22, 0.26],
      taps: @[[0.082, 0.3], [0.127, 0.24], [0.196, 0.2], [0.284, 0.13]],
      bright: 3400, dark: 700, bass: 180)

func impulse*(room: Room; channel: int): seq[float32] =
  ## The room's response in one ear, at unit energy.
  let shape = shapeOf(room)
  let count = roundHalfUp(Hz * shape.seconds)
  var random = Chance(seed: uint32(91 + channel * 17))
  let wait = shape.wait * Hz
  let rise = Hz * 0.02
  result = newSeq[float32](count)
  var first = 0.0
  var second = 0.0
  var low = 0.0
  var open = 0.0
  var loud = 0.0
  for i in 0 ..< count:
    if i mod 64 == 0:
      let r = float64(i) / float64(count)
      open = 1 - exp(-6.283 * shape.bright *
        pow(shape.dark / shape.bright, min(1.0, r * 1.6)) / Hz)
      if float64(i + 64) < wait: loud = 0
      else:
        loud = exp(-6.9 * r)
        if shape.open[0] > 0:
          loud = exp(-6.9 * r / shape.open[0]) + shape.open[1] * loud
        loud *= max(0.0, min(1.0, (float64(i) - wait) / rise))
    first += open * ((random.roll64() * 2 - 1) * loud - first)
    second += open * (first - second)
    low += 6.283 * shape.bass / Hz * (second - low)
    result[i] = float32(second - low)
  for tap in shape.taps:
    let at = roundHalfUp((tap[0] + random.roll64() * 0.006) * Hz)
    let len = roundHalfUp(Hz * 0.004)
    var c = 0.0
    var i = 0
    while i < len * 5 and at + i < count:
      c += 0.35 * ((random.roll64() * 2 - 1) * exp(-float64(i) / float64(len)) - c)
      result[at + i] = float32(float64(result[at + i]) + c * tap[1])
      inc i
  var energy = 0.0
  for x in result: energy += float64(x) * float64(x)
  let scale = 1 / sqrt(energy)
  for x in mitems(result): x = float32(float64(x) * scale)

type
  Spectrum = object
    re, im: array[FftLen, float32]

  Half = object
    ## The spectra of a real stereo block, up to the Nyquist frequency.
    re, im: array[2, array[Bins, float32]]

  Convolver* = object
    parts: seq[Half]            # the impulse response, block by block
    heard: seq[Half]            # the last inputs, a ring
    at: int                     # the newest input
    before: array[2, Signal]    # the block before this one
    quiet: int                  # blocks since the last sound came in
    turnRe, turnIm: array[BlockLen, float32]

func setTurns(c: var Convolver) =
  for i in 0 ..< BlockLen:
    let w = -2 * PI * float64(i) / float64(FftLen)
    c.turnRe[i] = float32(cos(w))
    c.turnIm[i] = float32(sin(w))

func transform(c: Convolver; s: var Spectrum) =
  ## An in-place forward FFT.
  var j = 0
  for i in 1 ..< FftLen:
    var bit = FftLen div 2
    while (j and bit) != 0:
      j = j xor bit
      bit = bit div 2
    j = j or bit
    if i < j:
      let re = s.re[i]
      let im = s.im[i]
      s.re[i] = s.re[j]
      s.im[i] = s.im[j]
      s.re[j] = re
      s.im[j] = im
  var size = 2
  while size <= FftLen:
    let half = size div 2
    let stride = FftLen div size
    var start = 0
    while start < FftLen:
      for k in 0 ..< half:
        let wr = c.turnRe[k * stride]
        let wi = c.turnIm[k * stride]
        let a = start + k
        let b = a + half
        let re = s.re[b] * wr - s.im[b] * wi
        let im = s.re[b] * wi + s.im[b] * wr
        s.re[b] = s.re[a] - re
        s.im[b] = s.im[a] - im
        s.re[a] = s.re[a] + re
        s.im[a] = s.im[a] + im
      start += size
    size *= 2

func split(s: Spectrum; h: var Half) =
  ## Separates the spectra of the real and the imaginary input.
  for k in 0 ..< Bins:
    let m = (FftLen - k) and (FftLen - 1)
    h.re[0][k] = 0.5 * (s.re[k] + s.re[m])
    h.im[0][k] = 0.5 * (s.im[k] - s.im[m])
    h.re[1][k] = 0.5 * (s.im[k] + s.im[m])
    h.im[1][k] = 0.5 * (s.re[m] - s.re[k])

func newConvolver*(room: Room): Convolver =
  let left = impulse(room, 0)
  let right = impulse(room, 1)
  let count = (left.len + BlockLen - 1) div BlockLen
  result = Convolver(parts: newSeqOfCap[Half](count),
    heard: newSeqOfCap[Half](count), quiet: count)
  result.setTurns()
  for p in 0 ..< count:
    var s = default(Spectrum)
    for i in 0 ..< min(BlockLen, left.len - p * BlockLen):
      s.re[i] = left[p * BlockLen + i]
      s.im[i] = right[p * BlockLen + i]
    result.transform(s)
    var h = default(Half)
    split(s, h)
    add result.parts, h
    add result.heard, default(Half)

func gather(sum: var Half; x, h: Half) =
  for ch in 0..1:
    for k in 0 ..< Bins:
      sum.re[ch][k] += x.re[ch][k] * h.re[ch][k] - x.im[ch][k] * h.im[ch][k]
      sum.im[ch][k] += x.re[ch][k] * h.im[ch][k] + x.im[ch][k] * h.re[ch][k]

func run*(c: var Convolver; input: array[2, Signal]; heard: bool; gain: float32;
    output: var array[2, Signal]) =
  ## Adds the room's answer to `output`. `heard` is false when `input` is
  ## silent.
  let count = c.parts.len
  if heard: c.quiet = 0
  else: inc c.quiet
  if c.quiet <= count:
    var s = default(Spectrum)
    for i in 0 ..< BlockLen:
      s.re[i] = c.before[0][i]
      s.im[i] = c.before[1][i]
      s.re[BlockLen + i] = input[0][i]
      s.im[BlockLen + i] = input[1][i]
    c.before = input
    c.transform(s)
    c.at = (c.at + 1) mod count
    split(s, c.heard[c.at])
    var sum = default(Half)
    for p in 0 ..< count:
      gather(sum, c.heard[(c.at - p + count) mod count], c.parts[p])
    # Back in one transform: left + i right, conjugated for the inverse.
    for k in 0 ..< Bins:
      s.re[k] = sum.re[0][k] - sum.im[1][k]
      s.im[k] = -(sum.im[0][k] + sum.re[1][k])
      if k > 0 and k < BlockLen:
        s.re[FftLen - k] = sum.re[0][k] + sum.im[1][k]
        s.im[FftLen - k] = -(sum.re[1][k] - sum.im[0][k])
    c.transform(s)
    let scale = gain / float32(FftLen)
    for i in 0 ..< BlockLen:
      output[0][i] += s.re[BlockLen + i] * scale
      output[1][i] -= s.im[BlockLen + i] * scale
