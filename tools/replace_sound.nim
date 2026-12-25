## Puts a sound of your own into the game's `sounds.pack`:
##
##   replace_sound PACK NAME FILE.wav ...
##   replace_sound art/sounds.pack slam.good one.wav two.wav
##
## NAME is one of those in `sound/names.nim`. Give one file for each take, as many as
## `sound/specs.nim` says; the game picks one at random. They are WAV files at 48 kHz,
## mono or stereo. The tool brings them to the loudness that is given there, and cuts
## them after 12 seconds. A loop needs 0.35 seconds more than its length. The other
## sounds stay as they are, bit for bit.

import std/[cmdline, dirs, files, paths, syncio]
import kit/ffi/al
import ../sound/[bank, names, ramps, specs]
import bake/[encode, packs, render]

proc readTake(r: Renderer; name: SoundName; file: string): Made =
  var fileName = file
  var wav {.noinit.}: Drwav
  if drwav_init_file(addr wav, toCString(fileName), nil) == 0: quit "can't read " & file
  let channels = int(wav.channels)
  let frames = min(int(wav.totalPCMFrameCount), longest(name))
  if frames == 0 or channels notin 1..2 or int(wav.sampleRate) != Rate:
    quit file & " isn't mono or stereo at 48 kHz"
  if Specs[name].loop > 0 and frames < longest(name):
    quit file & " is too short: this loop needs " & $longest(name) & " frames"
  var data = newSeq[int16](frames * channels)
  if int(drwav_read_pcm_frames_s16(addr wav, uint64(frames), addr data[0])) != frames:
    quit "can't read all of " & file
  discard drwav_uninit(addr wav)
  var left = newSeq[float32](frames)
  var right: seq[float32] = @[]
  if channels == 2 or Specs[name].wide: right = newSeq[float32](frames)
  for i in 0 ..< frames:
    left[i] = float32(data[i * channels]) / 32768
    if len(right) > 0: right[i] = float32(data[i * channels + channels - 1]) / 32768
  result = r.finish(name, ensureMove left, ensureMove right)

proc copy(to: var Pack; source: Pack; name: SoundName) =
  ## All takes of a sound, with the streams they are in.
  let first = int(source.bank.first[name])
  let count = int(source.bank.count[name])
  to.bank.first[name] = int32(len(to.bank.takes))
  to.bank.count[name] = int32(count)
  var isWanted = newSeq[bool](len(source.streams))
  var start = high(int64)
  for i in first ..< first + count:
    for s in 0 ..< len(source.streams):
      let at = source.bank.takes[i].first - source.streams[s].first
      if at >= 0 and at < source.streams[s].values:
        isWanted[s] = true
        start = min(start, source.streams[s].first)
  let shift = to.values - start
  for i in first ..< first + count:
    var take = source.bank.takes[i]
    take.first += shift
    take.fade = int32(len(to.bank.fades))
    for k in 0 ..< take.fades:
      add to.bank.fades, source.bank.fades[int(source.bank.takes[i].fade + k)]
    add to.bank.takes, take
  for s in 0 ..< len(source.streams):
    if isWanted[s]:
      var stream = source.streams[s]
      stream.first += shift
      stream.at = len(to.data)
      for k in 0 ..< stream.size: add to.data, source.data[int(source.streams[s].at + k)]
      add to.streams, stream
      to.values += stream.values

proc main() {.raises.} =
  if paramCount() < 3: quit "replace_sound PACK NAME FILE.wav ..."
  let file = path(paramStr(1))
  var isKnown = false
  var name = low(SoundName)
  for n in SoundName:
    if $n == paramStr(2):
      name = n
      isKnown = true
  if not isKnown: quit "no sound " & paramStr(2) & "; the names are in sound/names.nim"
  let old = readPack(file)
  let r = newRenderer(openPacks(path".", path"."))
  var mine = newBank()
  for i in 3..paramCount(): add mine, name, r.readTake(name, paramStr(i))
  let scratch = path($file & ".ogg")
  let made = mine.pack(scratch)
  discard tryRemoveFile(scratch)
  let new = Pack(bank: made.bank, values: len(made.bank.samples), streams: made.streams,
    data: made.data)
  var whole = Pack(bank: Bank(tunes: old.bank.tunes))
  for n in SoundName: whole.copy(if n == name: new else: old, n)
  longestFirst whole.streams
  # Only its length counts.
  whole.bank.samples = newSeq[int16](int(whole.values))
  let fresh = path($file & ".new")
  save whole.bank, whole.streams, whole.data, fresh
  moveFile fresh, file
  echo $file, ": ", $name, " has ", len(made.bank.takes), " of your takes"

try: main()
except ErrorCode as e: quit("replace_sound: " & $e)
