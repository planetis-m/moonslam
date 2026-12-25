## Two decks that play music from files. A thread of their own reads ahead into
## a ring of samples for each; the mixer takes them out. A deck is filled for the
## next piece while the other one plays.

import std/[atomics, paths]
import kit/thread
import kit/ffi/[al, sdl_core]
import bank, pieces, ramps

{.feature: "assumeSync".}

const
  DeckCount* = 2
  RingLen* = 65536              ## frames: 1.4 seconds
  Enough = 12000                # frames that must be there before a piece starts
  Chunk = 4096                  # frames read at a time
  Nap = 8'u32                   # milliseconds

  # What a deck is doing; the game may change it unless it is `Wanted`.
  Empty* = 0
  Wanted* = 1                   ## the reader has to open the piece
  Ready* = 2                    ## can be played, and is kept full
  Broken* = 3                   ## its file can't be read

type
  Reel = object
    ## One deck's file and its ring.
    order*: int                 ## atomic
    style*: Style
    part*: Part
    start*: int64               ## frames from the start of the music
    written*, read*: int64      ## atomic; frames since it was opened
    ended*: int                 ## atomic; 1: nothing comes after `written`
    ring*: seq[int16]           ## stereo
    stream: nil ptr StbVorbis   # from here on only the reader's
    channels: int
    at, loopStart, loopEnd: int64 # frames in the file; `loopEnd` 0: no loop
    chunk: seq[int16]

  Reader* = object
    ## Shared with its thread: must stay where it is until `stop`.
    reels*: array[DeckCount, Reel]
    files: array[Style, array[Part, string]]
    origins: array[Style, array[Part, int32]]
    quit: int                   # atomic
    thread: RawThread
    runs: bool

proc newReader*(): Reader =
  result = Reader()
  for i in 0 ..< DeckCount:
    result.reels[i].ring = newSeq[int16](2 * RingLen)
    result.reels[i].chunk = newSeq[int16](2 * Chunk)

proc prepare*(r: var Reader; b: Bank; folder: Path) =
  ## Says where the files are.
  for style in Style:
    for part in Part:
      let file = b.tunes[style][part].file
      r.files[style][part] = if file == "": "" else: $(folder / path(file))
      r.origins[style][part] = b.tunes[style][part].origin

proc open(r: var Reader; i: int) =
  if r.reels[i].stream != nil:
    stb_vorbis_close(r.reels[i].stream)
    r.reels[i].stream = nil
  let (style, part) = (r.reels[i].style, r.reels[i].part)
  if r.files[style][part] != "":
    r.reels[i].stream = stb_vorbis_open_filename(toCString(r.files[style][part]), nil, nil)
  atomicStore(r.reels[i].written, 0)
  atomicStore(r.reels[i].read, 0)
  atomicStore(r.reels[i].ended, 0)
  if r.reels[i].stream != nil:
    let origin = int64(r.origins[style][part])
    let piece = Pieces[style][part]
    r.reels[i].channels = int(stb_vorbis_get_info(r.reels[i].stream).channels)
    r.reels[i].loopStart = origin + samples(piece.loopStart)
    r.reels[i].loopEnd = if piece.loopEnd > 0: origin + samples(piece.loopEnd) else: 0
    r.reels[i].at = origin + r.reels[i].start
    discard stb_vorbis_seek(r.reels[i].stream, cuint(r.reels[i].at))

proc readSome(r: var Reel) =
  ## Reads a chunk, if there is room for one.
  let written = atomicLoad(r.written)
  let room = RingLen - (written - atomicLoad(r.read))
  if room >= Chunk and atomicLoad(r.ended) == 0:
    if r.loopEnd > 0 and r.at >= r.loopEnd:
      r.at = r.loopStart
      discard stb_vorbis_seek(r.stream, cuint(r.at))
    var count = int64(Chunk)
    if r.loopEnd > 0: count = min(count, r.loopEnd - r.at)
    let got = int64(stb_vorbis_get_samples_short_interleaved(r.stream, cint(r.channels),
      addr r.chunk[0], cint(int(count) * r.channels)))
    for i in 0 ..< int(got):
      let to = 2 * int((written + int64(i)) and (RingLen - 1))
      r.ring[to] = r.chunk[i * r.channels]
      r.ring[to + 1] = r.chunk[i * r.channels + (if r.channels > 1: 1 else: 0)]
    r.at += got
    if got == 0: atomicStore(r.ended, 1)
    atomicStore(r.written, written + got)

proc serve(r: var Reader; i: int) =
  case atomicLoad(r.reels[i].order)
  of Wanted:
    open r, i
    if r.reels[i].stream == nil: atomicStore(r.reels[i].order, Broken)
    else:
      while atomicLoad(r.reels[i].written) < Enough and atomicLoad(r.reels[i].ended) == 0:
        r.reels[i].readSome
      atomicStore(r.reels[i].order, Ready)
  of Ready: r.reels[i].readSome
  else: discard

proc readAhead(arg: pointer) {.nimcall.} =
  let r = cast[ptr Reader](arg)
  while atomicLoad(r.quit) == 0:
    for i in 0 ..< DeckCount: serve r[], i
    SDL_Delay(Nap)
  for i in 0 ..< DeckCount:
    if r.reels[i].stream != nil:
      stb_vorbis_close(r.reels[i].stream)
      r.reels[i].stream = nil

proc start*(r: var Reader) {.raises.} =
  create(r.thread, readAhead, addr r)
  r.runs = true

proc stop*(r: var Reader) =
  if r.runs:
    atomicStore(r.quit, 1)
    join(r.thread)
    r.runs = false

proc want*(r: var Reader; i: int; style: Style; part: Part; start: int64) =
  ## Asks for a piece on a deck, from a frame on. The deck must not be playing or
  ## `Wanted`. Without a thread to read it, it counts as `Broken`.
  r.reels[i].style = style
  r.reels[i].part = part
  r.reels[i].start = start
  atomicStore(r.reels[i].order, if r.runs: Wanted else: Broken)
