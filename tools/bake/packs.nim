## The clip packs and music files: which recordings exist, where each lies in
## its file, and the samples of the files read so far.

import std/[compilation, json, math, paths, strutils, syncio, tables]
import kit/ffi/al
import ../../sound/[bank, ramps]

const
  MarkerLen = 720
  MarkerSpan = 3840             # a file's marker starts within these samples
  MusicStart = 3840             # music starts this long after its marker
  Index = staticRead("packs.json")

type
  Clip* = object
    pack*: string
    version*: int
    start*, len*: int           ## in frames, counted from the file's marker
    channels*: int
    hit*: float64               ## seconds from the start to its impact
    note*: string               ## the recorded pitch, or empty

  Samples* = ref object
    ## Decoded audio, channels interleaved.
    data*: seq[int16]
    channels*: int
    origin*: int                ## the frame positions are counted from

  Pack = object
    files: array[2, string]     # mono and stereo recordings; empty: none
    samples: array[2, nil Samples]
    tried: array[2, bool]

  Catalog* = ref object
    ## The recordings that exist, by names such as `"moon/tap"`.
    clips: Table[string, seq[Clip]]

  Packs* = object
    folder, musicFolder: Path
    packs: Table[string, Pack]
    catalog*: Catalog
    music: Table[string, string]
    warned*: seq[string]        ## the files that couldn't be read

func frames*(s: Samples): int {.inline.} = len(s.data) div s.channels

proc warnOnce(p: var Packs; msg: string) =
  if msg notin p.warned:
    add p.warned, msg
    writeLine stderr, msg

proc parsePacks*(text: string; folder, music: Path): Packs {.raises.} =
  ## Reads a pack index. Raises `SyntaxError` when it is malformed.
  result = Packs(folder: folder, musicFolder: music, packs: initTable[string, Pack](),
    catalog: Catalog(clips: initTable[string, seq[Clip]]()), music: initTable[string, string]())
  var tree = parseJson(text)
  if tree.hasError: raise SyntaxError
  for packName, body in pairs(tree{"packs"}):
    var pack = Pack()
    for key, value in pairs(body):
      if key == "files":
        var i = 0
        for file in items(value):
          if i > 1: raise SyntaxError
          let name = file.getStr
          if name != "": pack.files[i] = $changeFileExt(path(name), "wav")
          inc i
      else:
        for clipName, place in pairs(value):
          let dot = clipName.rfind('.')
          if dot < 0: raise SyntaxError
          var clip = Clip(pack: packName, version: parseInt(substr(clipName, dot + 1)))
          var i = 0
          for item in items(place):
            case i
            of 0: clip.start = int(item.getInt)
            of 1: clip.len = int(item.getInt)
            of 2: clip.channels = int(item.getInt)
            of 3: clip.hit = item.getFloat
            of 4: clip.note = item.getStr
            else: raise SyntaxError
            inc i
          if i < 4 or clip.start < 0 or clip.len <= 0 or
              clip.channels notin 1..2:
            raise SyntaxError
          let full = packName & "/" & substr(clipName, 0, dot - 1)
          var versions = result.catalog.clips.getOrDefault(full, @[])
          add versions, clip
          var at = len(versions) - 1
          while at > 0 and versions[at - 1].version > versions[at].version:
            swap(versions[at - 1], versions[at])
            dec at
          result.catalog.clips[full] = versions
    result.packs[packName] = pack
  for name, file in pairs(tree{"music"}):
    result.music[name] = $changeFileExt(path(file.getStr), "ogg")

proc openPacks*(folder, music: Path): Packs {.raises.} =
  ## The game's own index, with its converted files in the two folders.
  parsePacks(Index, folder, music)

func versions*(c: Catalog; clip: string): seq[Clip] =
  ## The recordings of a clip, by version number.
  c.clips.getOrDefault(clip, @[])

iterator files*(p: Packs): tuple[pack: string, channels: int, file: string] =
  for name, pack in pairs(p.packs):
    for i in 0..1:
      if pack.files[i] != "":
        yield (name, i + 1, pack.files[i])

func findMarker*(data: seq[int16]; channels: int): int =
  ## The frame where the rising tone at the start of every file begins. A
  ## codec may shift a file, so all positions are measured from it.
  var tone = newSeq[float64](MarkerLen)
  for i in 0 ..< MarkerLen:
    let t = float64(i) / Hz
    let r = float64(i) / float64(MarkerLen)
    let swell = sin(PI * r)
    tone[i] = 0.5 * swell * swell *
      sin(2 * PI * (1200 * t + 5600 * t * t * Hz / float64(MarkerLen) / 2))
  result = 960
  var best = 0.0
  for start in 0 ..< min(MarkerSpan, len(data) div channels - MarkerLen):
    var match = 0.0
    for i in 0 ..< MarkerLen:
      match += float64(data[(start + i) * channels]) * tone[i]
    if match > best:
      best = match
      result = start

proc readWav(file: Path): nil Samples =
  var name = $file
  var wav {.noinit.}: Drwav
  result = nil
  if drwav_init_file(addr wav, toCString(name), nil) != 0:
    let channels = int(wav.channels)
    let frames = int(wav.totalPCMFrameCount)
    if frames > 0 and channels in 1..2 and int(wav.sampleRate) == Rate:
      var data = newSeq[int16](frames * channels)
      let got = int(drwav_read_pcm_frames_s16(addr wav, uint64(frames),
        addr data[0]))
      data.shrink(got * channels)
      let origin = findMarker(data, channels)
      result = Samples(data: data, channels: channels, origin: origin)
    discard drwav_uninit(addr wav)

proc samples*(p: var Packs; pack: string; channels: int): nil Samples =
  ## The mono or stereo file of a pack, read on first use. `nil` when it
  ## can't be read.
  result = nil
  var entry = p.packs.getOrDefault(pack, Pack(tried: [true, true]))
  let i = channels - 1
  if entry.tried[i]:
    result = entry.samples[i]
  else:
    result = readWav(p.folder / path(entry.files[i]))
    entry.tried[i] = true
    entry.samples[i] = result
    p.packs[pack] = entry
    if result == nil:
      p.warnOnce("moonslam: no recordings of " & pack & ": " &
        entry.files[i])

proc provide*(p: var Packs; pack: string; samples: Samples) =
  ## Uses `samples` instead of the pack's file.
  var entry = p.packs.getOrDefault(pack, Pack())
  entry.tried[samples.channels - 1] = true
  entry.samples[samples.channels - 1] = samples
  p.packs[pack] = entry

# Music

proc tune*(p: var Packs; name: string): Tune =
  ## Where a piece such as `"ska.day1"` is and where in it the music starts. Its
  ## file name is empty when it can't be read.
  result = Tune()
  let file = p.music.getOrDefault(name, "")
  var full = $(p.musicFolder / path(file))
  let stream = stb_vorbis_open_filename(toCString(full), nil, nil)
  if stream == nil: p.warnOnce("no music " & name)
  else:
    let info = stb_vorbis_get_info(stream)
    let channels = int(info.channels)
    if int(info.sample_rate) == Rate and channels in 1..2:
      var data = newSeq[int16]((MarkerSpan + MarkerLen) * channels)
      var got = 0
      var more = true
      while more and got < len(data):
        let frames = int(stb_vorbis_get_samples_short_interleaved(stream, cint(channels),
          addr data[got], cint(len(data) - got)))
        got += frames * channels
        more = frames > 0
      result = Tune(file: file, origin: int32(findMarker(data, channels) + MusicStart))
    else: p.warnOnce("music " & name & " is not 48 kHz")
    stb_vorbis_close(stream)
