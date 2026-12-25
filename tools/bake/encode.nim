## Encodes sounds as Ogg Vorbis with libsndfile, which only the bake needs.

import std/[paths, syncio]
import ../../sound/[bank, names, specs]
import render

{.passL: "-l:libsndfile.so.1".}

const
  Gap* = 1024                   ## frames around a take, so that none is heard in the next
  Quality = 0.6                 ## about 190 kbit/s for music in stereo
  Headroom = 0.9'f32            ## Vorbis may overshoot
  WriteMode = 0x20
  OggVorbis = 0x200060
  SetQuality = 0x1300
  Chunk = 4096                  # libsndfile's Vorbis can't take much at once

type
  SndInfo = object
    frames: int64
    samplerate, channels, format, sections, seekable: cint

proc sf_open(path: cstring; mode: cint; info: ptr SndInfo): nil pointer {.importc, cdecl.}
proc sf_command(file: nil pointer; command: cint; data: pointer; size: cint): cint
  {.importc, cdecl.}
proc sf_writef_short(file: nil pointer; values: ptr int16; frames: int64): int64
  {.importc, cdecl.}
proc sf_close(file: nil pointer): cint {.importc, cdecl, discardable.}

proc encoded(samples: openArray[int16]; channels, rate: int; scratch: Path): seq[uint8]
    {.raises.} =
  ## Goes through the file `scratch`. Raises `IOError`.
  var info = SndInfo(samplerate: cint(rate), channels: cint(channels), format: cint(OggVorbis))
  var name = $scratch
  let file = sf_open(toCString(name), cint(WriteMode), addr info)
  if file == nil: raise IOError
  var quality = Quality
  discard sf_command(file, cint(SetQuality), addr quality, cint(sizeof(quality)))
  var at = 0
  while at < len(samples):
    let count = min(Chunk, (len(samples) - at) div channels)
    if sf_writef_short(file, addr samples[at], int64(count)) != int64(count): raise IOError
    at += count * channels
  sf_close(file)
  let text = readFile(name)
  result = newSeq[uint8](len(text))
  for i in 0 ..< len(text): result[i] = uint8(text[i])

func add*(b: var Bank; name: SoundName; made: Made) =
  ## As 16-bit numbers that use their whole range.
  var peak = 1e-9'f32
  for x in made.left: peak = max(peak, abs(x))
  for x in made.right: peak = max(peak, abs(x))
  let stereo = len(made.right) > 0
  let scale = 32767 / peak
  var samples: seq[int16] = @[]
  for i in 0 ..< len(made.left):
    add samples, int16(made.left[i] * scale)
    if stereo: add samples, int16(made.right[i] * scale)
  add b, name, Take(frames: int32(len(made.left)), channels: if stereo: 2 else: 1,
    rate: if made.half: 0.5 else: 1, gain: float32(made.gain) / scale), samples, made.fade

func addPadded(b: var Bank; plain: Bank; take: Take; loops: bool) =
  ## Copies a take with something around it: more of the loop, or silence.
  let frames = int(take.frames)
  let channels = int(take.channels)
  var t = take
  t.first = len(b.samples) + Gap * channels
  t.gain = take.gain / Headroom
  for i in -Gap ..< frames + Gap:
    for ch in 0 ..< channels:
      let isIn = i >= 0 and i < frames
      let x =
        if isIn or loops: plain.samples[int(take.first) + (i + frames) mod frames * channels + ch]
        else: 0'i16
      add b.samples, int16(float32(x) * Headroom)
  add b.takes, t

func longestFirst*(streams: var seq[Stream]) =
  for i in 1 ..< len(streams):
    var k = i
    while k > 0 and streams[k - 1].size < streams[k].size:
      swap(streams[k - 1], streams[k])
      dec k

proc pack*(plain: Bank; scratch: Path): tuple[bank: Bank, streams: seq[Stream],
    data: seq[uint8]] {.raises.} =
  ## The bank as it will be after loading, but for what Vorbis changes, and what
  ## `save` needs besides. Raises `IOError`.
  result = (bank: Bank(fades: plain.fades, tunes: plain.tunes, first: plain.first,
    count: plain.count), streams: @[], data: @[])
  var all: seq[seq[uint8]] = @[]
  for name in SoundName:
    let last = int(plain.first[name]) + int(plain.count[name]) - 1
    var first = len(result.bank.samples)
    for i in int(plain.first[name])..last:
      let take = plain.takes[i]
      addPadded result.bank, plain, take, Specs[name].loop > 0
      # Takes of a sound share a stream, if they are of one kind.
      if i == last or plain.takes[i + 1].channels != take.channels or
          plain.takes[i + 1].rate != take.rate:
        let values = len(result.bank.samples) - first
        add all, encoded(result.bank.samples.toOpenArray(first, first + values - 1),
          int(take.channels), int(48000 * take.rate), scratch)
        add result.streams, Stream(first: first, values: values, at: len(all) - 1,
          size: len(all[len(all) - 1]), channels: take.channels)
        first += values
  longestFirst result.streams
  for s in mitems(result.streams):
    let one = int(s.at)
    s.at = len(result.data)
    for x in all[one]: add result.data, x
