## The sound card: SDL asks for samples on a thread of its own and gets them from
## the mixer.

{.feature: "staticContracts".}

import std/atomics
import kit/types
import kit/ffi/[sdl_audio, sdl_core]
import mixer, ramps

{.feature: "assumeSync".}

type
  Pump = object
    ## What the audio thread works with.
    mixer: Mixer
    mix: Stereo
    samples: array[2 * BlockLen, float32]
    blocks: int                 # atomic, as the rest
    late: int
    longest: int

  Output* = ref object
    ## `ref`, as SDL knows its address.
    pump: Pump
    stream: nil ptr SDL_AudioStream

proc feed(userdata: nil pointer; stream: ptr SDL_AudioStream;
    additional, total: cint) {.cdecl.} =
  ## Nothing here may allocate: Nimony's heap isn't set up on this thread.
  let p = cast[ptr Pump](userdata)
  let began = SDL_GetTicksNS()
  var left = int(additional)
  var blocks = 0
  while left > 0:
    mixBlock p.mixer, p.mix
    for i in 0 ..< BlockLen:
      p.samples[2 * i] = p.mix[0][i]
      p.samples[2 * i + 1] = p.mix[1][i]
    discard SDL_PutAudioStreamData(stream, addr p.samples[0], cint(sizeof(p.samples)))
    left -= sizeof(p.samples)
    inc blocks
  if blocks > 0:
    let took = int(SDL_GetTicksNS() - began)
    discard atomicFetchAdd(p.blocks, blocks)
    if took div blocks > atomicLoad(p.longest): atomicStore(p.longest, took div blocks)
    if took > blocks * BlockLen * 1_000_000 div (Rate div 1000):
      discard atomicFetchAdd(p.late, 1)

proc openOutput*(mixer: Mixer): Output {.raises.} =
  ## Starts playing on the default device. Raises `ResourceExhaustedError` when
  ## there is none.
  result = Output(pump: Pump(mixer: mixer))
  if not SDL_InitSubSystem(SDL_INIT_AUDIO): raise ResourceExhaustedError
  var spec = SDL_AudioSpec(format: SDL_AUDIO_F32, channels: 2, freq: cint(Rate))
  let stream = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, addr spec, feed,
    addr result.pump)
  if stream == nil: raise ResourceExhaustedError
  result.stream = stream
  if not SDL_ResumeAudioStreamDevice(stream): raise ResourceExhaustedError

proc close*(o: Output) =
  let stream = o.stream
  if stream != nil:
    SDL_DestroyAudioStream(stream)
    o.stream = nil

proc load*(o: Output): tuple[blocks, late, longest: int] =
  ## Blocks mixed for the card, how often that took longer than they last, and
  ## the longest that one took, in nanoseconds.
  (blocks: atomicLoad(o.pump.blocks), late: atomicLoad(o.pump.late),
    longest: atomicLoad(o.pump.longest))
