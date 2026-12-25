## The baked sounds: every take of every sound in one array of samples, made by
## `tools/bake_sounds.nim`. In the file they are Ogg Vorbis, one stream for each
## sound, which `loadBank` decodes on several threads. The music stays in files of
## its own; the bank knows their names.

import std/[atomics, files, paths, strutils, syncio]
import kit/thread
import kit/ffi/al
import names, notes, pieces

{.feature: "assumeSync".}

type
  Take* = object
    ## One version of a sound. Two channels are interleaved.
    first*: int64               ## its first value in `Bank.samples`
    frames*: int32
    channels*: int32
    rate*: float32              ## frames per sample of the mix: 1 or 0.5
    gain*: float32              ## from stored values to the sound's level
    fade*, fades*: int32        ## its loudness, in `Bank.fades`

  Tune* = object
    ## A music file.
    file*: string
    origin*: int32              ## the frame where the music starts

  Stream* = object
    ## A part of `Bank.samples` as it is in the file.
    first*, values*: int64
    at*, size*: int64           ## its bytes, counted from the first stream's
    channels*: int64

  Bank* = object
    samples*: seq[int16]
    fades*: seq[float32]        ## every 50 ms, in dB below a take's loudest
    takes*: seq[Take]
    first*, count*: array[SoundName, int32] ## a sound's takes
    tunes*: array[Style, array[Part, Tune]]

const
  Magic = 0x32534D42'u32        # "BMS2"
  Decoders = 8                  ## threads

func newBank*(): Bank = Bank()
  ## Holds nothing: every sound is silent.

func seconds*(t: Take): float64 = float64(t.frames) / (48000 * float64(t.rate))

func add*(b: var Bank; name: SoundName; take: Take; samples: openArray[int16];
    fades: openArray[float32]) =
  ## Adds a take. All takes of a sound must come one after the other.
  var t = take
  t.first = len(b.samples)
  t.fade = int32(len(b.fades))
  t.fades = int32(len(fades))
  if b.count[name] == 0: b.first[name] = int32(len(b.takes))
  inc b.count[name]
  for x in samples: add b.samples, x
  for x in fades: add b.fades, x
  add b.takes, t

func checkOfNames(): uint32 =
  ## Changes with the list of sounds, so that an old file is noticed.
  result = 0
  for name in SoundName:
    result = result * 31 + nameSeed($name)

proc put[T](f: File; values: ptr T; count: int): bool =
  let size = count * sizeof(T)
  result = f.writeBuffer(cast[pointer](values), size) == size

proc get[T](f: File; values: ptr T; count: int): bool =
  let size = count * sizeof(T)
  result = f.readBuffer(cast[pointer](values), size) == size

proc save*(b: Bank; streams: seq[Stream]; data: seq[uint8]; file: Path) {.raises.} =
  ## `data` holds the encoded `streams`. Numbers are stored as this computer keeps
  ## them. Raises `IOError`.
  var head: array[7, int64] = [int64(Magic), int64(checkOfNames()), int64(len(b.samples)),
    int64(len(b.fades)), int64(len(b.takes)), int64(len(streams)), int64(len(data))]
  var f = default(File)
  if not f.open(file, fmWrite): raise IOError
  let ok = f.put(addr head[0], len(head)) and
    f.put(addr b.fades[0], len(b.fades)) and f.put(addr b.takes[0], len(b.takes)) and
    f.put(addr b.first[low(SoundName)], len(b.first)) and
    f.put(addr b.count[low(SoundName)], len(b.count)) and
    f.put(addr streams[0], len(streams)) and f.put(addr data[0], len(data))
  for style in Style:
    for part in Part:
      write f, b.tunes[style][part].file & "\n" & $b.tunes[style][part].origin & "\n"
  close f
  if not ok: raise IOError

type
  Decoding = object
    ## What the threads share.
    streams: ptr UncheckedArray[Stream]
    data: ptr UncheckedArray[uint8]
    samples: ptr UncheckedArray[int16]
    count: int
    next, failed: int           # atomic

proc decodeSome(arg: pointer) {.nimcall.} =
  let d = cast[ptr Decoding](arg)
  var i = atomicFetchAdd(d.next, 1)
  while i < d.count:
    let s = d.streams[i]
    let ogg = stb_vorbis_open_memory(addr d.data[int(s.at)], cint(s.size), nil, nil)
    var got = 0'i64
    if ogg != nil:
      got = s.channels * int64(stb_vorbis_get_samples_short_interleaved(ogg, cint(s.channels),
        addr d.samples[int(s.first)], cint(s.values)))
      stb_vorbis_close(ogg)
    if got != s.values: discard atomicFetchAdd(d.failed, 1)
    i = atomicFetchAdd(d.next, 1)

proc decode(samples: var seq[int16]; streams: seq[Stream]; data: seq[uint8]): bool =
  ## The longest streams come first in the file, so the threads end together.
  var d = Decoding(streams: cast[ptr UncheckedArray[Stream]](addr streams[0]),
    data: cast[ptr UncheckedArray[uint8]](addr data[0]),
    samples: cast[ptr UncheckedArray[int16]](addr samples[0]), count: len(streams))
  var threads = default(array[Decoders, RawThread])
  var started = 0
  try:
    for i in 0 ..< Decoders:
      create(threads[i], decodeSome, addr d)
      inc started
  except:
    if started == 0: decodeSome addr d   # then without them
  for i in 0 ..< started: join(threads[i])
  result = d.failed == 0

type
  Pack* = object
    ## A file as it is: `bank` has everything but its samples, whose number is
    ## `values`.
    bank*: Bank
    values*: int64
    streams*: seq[Stream]
    data*: seq[uint8]

proc readPack*(file: Path): Pack {.raises.} =
  ## Raises `IOError` when the file can't be read, and `SyntaxError` when it was made
  ## for another list of sounds.
  result = Pack(bank: newBank())
  var f = default(File)
  if not f.open(file, fmRead): raise IOError
  var head = default(array[7, int64])
  var ok = f.get(addr head[0], len(head))
  if not ok or head[0] != int64(Magic) or head[1] != int64(checkOfNames()):
    close f
    raise SyntaxError
  result.values = head[2]
  result.bank.fades = newSeqUninit[float32](int(head[3]))
  result.bank.takes = newSeqUninit[Take](int(head[4]))
  result.streams = newSeqUninit[Stream](int(head[5]))
  result.data = newSeqUninit[uint8](int(head[6]))
  ok = f.get(addr result.bank.fades[0], len(result.bank.fades)) and
    f.get(addr result.bank.takes[0], len(result.bank.takes)) and
    f.get(addr result.bank.first[low(SoundName)], len(result.bank.first)) and
    f.get(addr result.bank.count[low(SoundName)], len(result.bank.count)) and
    f.get(addr result.streams[0], len(result.streams)) and
    f.get(addr result.data[0], len(result.data))
  for style in Style:
    for part in Part:
      var line = ""
      ok = f.readLine(line) and ok
      result.bank.tunes[style][part].file = line
      ok = f.readLine(line) and ok
      result.bank.tunes[style][part].origin = int32(parseInt(line))
  close f
  if not ok: raise IOError

proc loadBank*(file: Path): Bank {.raises.} =
  ## With the samples. Raises as `readPack` does.
  let pack = readPack(file)
  result = pack.bank
  result.samples = newSeqUninit[int16](int(pack.values))
  if not result.samples.decode(pack.streams, pack.data): raise IOError
