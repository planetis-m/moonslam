## Turns a sound's recipe into the exact list of recordings to lay down, and
## lays them down: resampled, faded, panned.

import std/math
import ../../core/chance
import ../../sound/[notes, ramps]
import packs

const
  LoopOverlap* = 0.35           ## seconds a loop's end is blended into its start
  PhaseSteps = 1024             # positions between two samples in a kernel
  SampleScale = 1 / 32768       # from a stored 16-bit sample to -1..1

type
  Spin* = object
    ## One stretch of one recording.
    clip*: Clip
    first*: int                 ## frame of the take where it starts
    count*: int                 ## its length in frames of the take
    origin*: float64            ## frame of the recording it starts from
    step*: float64              ## frames of the recording per frame, signed
    vol*, pan*: float64
    fadeIn*, fadeOut*: int      ## in frames
    equalPower*: bool           ## for loops blended with themselves

  Score* = object
    ## The recipe of one take of one sound, being written down.
    catalog: Catalog
    name: string
    wind*: float64              ## the hero's windup before this move, seconds
    take*: int                  ## which version of the sound this is
    span: float64               # length of a loop with its overlap, or 0
    rnd: Chance
    used: seq[tuple[clip: string, count: int]]
    spins*: seq[Spin]
    ends*: float64              ## seconds until the last recording ends
    wide*: bool                 ## a stereo recording is used
    missing*: seq[string]       ## recordings the packs don't hold

func initScore*(catalog: Catalog; name: string; take: int; seed: uint32;
    loop, wind: float64): Score =
  Score(catalog: catalog, name: name, wind: wind, take: take,
    span: (if loop > 0: loop + LoopOverlap else: 0.0), rnd: Chance(seed: seed))

func random*(s: var Score; low, high: float64): float64 = s.rnd.between(low, high)

func countUse(s: var Score; clip: string): int =
  ## How often the recipe used this clip before.
  result = 0
  var found = false
  for u in mitems(s.used):
    if u.clip == clip:
      result = u.count
      inc u.count
      found = true
  if not found: add s.used, (clip, 1)

func spin(s: var Score; clip: Clip; start, origin, len, rate,
    vol, pan, soft, fade: float64; back, equalPower: bool) =
  let count = int(floor(len / rate * Hz))
  if count >= 2:
    let fadeOut = min(count, roundHalfUp(fade * Hz))
    let fadeIn = min(count - fadeOut, roundHalfUp(soft * Hz))
    add s.spins, Spin(clip: clip, first: roundHalfUp(start * Hz),
      count: count,
      origin: (if back: (origin + len) * Hz - 1 else: origin * Hz),
      step: (if back: -rate else: rate), vol: vol, pan: pan, fadeIn: fadeIn,
      fadeOut: fadeOut, equalPower: equalPower)

func semitones(played, recorded: string): float64 =
  ## 0 when either note is unknown.
  result = 0
  if played != "" and recorded != "":
    try:
      result = parseNote(played) - parseNote(recorded)
    except ErrorCode:
      result = 0

func clip*(s: var Score; name: string; v = 0; vol = 1.0; pitch = 0.0;
    note = ""; at = 0.0; pan = 0.0; start = 0.0; dur = Inf; soft = -1.0;
    fade = -1.0; loop = false; hit = false; back = false) =
  ## Adds a recording. `v` picks a version; 0 takes them in turn. `at` is when
  ## it starts, or with `hit` when its impact falls. `note` tunes it, `pitch`
  ## shifts it by semitones, `start` and `dur` cut it, `soft` and `fade` are
  ## fade times. Negative times mean the usual ones.
  let versions = s.catalog.versions(name)
  let free = note == "" and v == 0
  let drift = s.random(-0.33, 0.33)
  let swell = s.random(-0.1, 0.1)
  let phase = s.random(0, 1)
  let uses = s.countUse(name)
  var found = -1
  if versions.len > 0 and v == 0:
    found = shuffled(versions.len, s.name & name)[(s.take + uses) mod versions.len]
  else:
    for i in 0 ..< versions.len:
      if versions[i].version == v: found = i
  if found < 0:
    add s.missing, name
  else:
    let c = versions[found]
    if c.channels > 1: s.wide = true
    let length = float64(c.len) / Hz
    let level = vol * (if free: 1 + swell else: 1.0)
    let rate = pow(2, (pitch + (if free: drift else: 0.0) +
      semitones(note, c.note)) / 12)
    var origin = min(start, length)
    var left = min(dur, length - origin)
    var softness = if soft >= 0: soft elif origin != 0: 0.002 else: 0.0

    template advance(seconds: float64) =
      let used = seconds * rate
      left -= used
      if not back: origin += used

    if loop and s.span > 0:
      let whole = s.span - at
      let once = left / rate
      let blend = min(0.3, once * 0.4)
      let every = once - blend
      let from0 = origin
      s.ends = max(s.ends, at + whole)
      if once >= whole:
        advance(phase * (once - whole))
        s.spin(c, at, origin, whole * rate, rate, level, pan, 0.01, 0.01,
          back, false)
      else:
        var t = -phase * every
        while t < whole - 0.02:
          origin = from0
          left = once * rate
          if t < 0: advance(-t)
          s.spin(c, at + max(0.0, t), origin, left, rate, level, pan,
            blend, blend, back, true)
          t += every
    else:
      var begin = at
      if hit:
        let lead = if back: origin + left - c.hit else: c.hit - origin
        begin -= max(0.0, lead) / rate
      let early = -begin
      if early > 0.015:
        advance(early - 0.001)
        softness = max(softness, min(0.008, at + 0.001))
      begin = max(begin, 0.0)
      if left > 0:
        let once = left / rate
        s.ends = max(s.ends, begin + once)
        let ending =
          if fade >= 0: fade
          elif dur == Inf: 0.004
          else: 0.015
        s.spin(c, begin, origin, left, rate, level, pan, softness,
          min(ending, once * 0.9), back, false)

# Laying down

type
  Kernel = object
    ## Low-pass filters for one playback rate, one per position between
    ## two samples.
    rate: float64
    width: int
    weights: seq[float32]

  Kernels* = object
    made: seq[Kernel]

func bessel(x: float64): float64 =
  result = 1
  var term = 1.0
  for r in 1 ..< 16:
    let q = x / 2 / float64(r)
    term *= q * q
    result += term

func find(k: var Kernels; rate: float64): int =
  let cut = if rate < 1.06: 1.0 else: ceil(rate * 20) / 20
  result = -1
  for i in 0 ..< k.made.len:
    if k.made[i].rate == cut: result = i
  if result < 0:
    let half = int(ceil(8 * cut))
    let width = half * 2
    var weights = newSeq[float32]((PhaseSteps + 1) * width)
    for n in 0..PhaseSteps:
      var sum = 0.0
      for i in 0 ..< width:
        let c = float64(i - half + 1) - float64(n) / float64(PhaseSteps)
        let l = c / float64(half)
        let u = PI * c / cut
        let w =
          if abs(l) >= 1: 0.0
          else:
            (if abs(u) < 1e-6: 1.0 else: sin(u) / u) *
              bessel(5 * sqrt(1 - l * l))
        weights[n * width + i] = float32(w)
        sum += w
      for i in 0 ..< width:
        weights[n * width + i] = float32(float64(weights[n * width + i]) / sum)
    result = k.made.len
    add k.made, Kernel(rate: cut, width: width, weights: weights)

func shape(s: Spin; i: int): float64 =
  ## The fade at frame `i`.
  result = 1
  if i < s.fadeIn:
    let w = sin(PI / 2 * (float64(i) / float64(s.fadeIn)))
    result = if s.equalPower: w else: w * w
  if s.count - 1 - i < s.fadeOut:
    let w = sin(PI / 2 * (float64(s.count - 1 - i) / float64(s.fadeOut)))
    result *= (if s.equalPower: w else: w * w)

func layDown*(kernels: var Kernels; s: Spin; recording: Samples;
    first, last: int; left, right: var seq[float32]) =
  ## Adds the frames `first ..< last` of a stretch to a take. `right` is empty
  ## for a mono take.
  let c = s.clip
  let channels = recording.channels
  let base = recording.origin + c.start
  # Past the end of the file there is silence.
  let len = min(c.len, recording.frames - base)
  let stereoOut = right.len > 0
  let plain = abs(s.step) == 1
  let k = if plain: -1 else: kernels.find(abs(s.step))
  let whole0 = roundHalfUp(s.origin)
  let dir = if s.step < 0: -1 else: 1
  # StereoPannerNode's equal-power law.
  let angle = PI / 2 * (if channels == 1: (s.pan + 1) / 2
    elif s.pan <= 0: s.pan + 1 else: s.pan)
  let near = cos(angle)
  let far = sin(angle)
  for i in first ..< min(last, left.len - s.first):
    var value: array[2, float64] = [0.0, 0.0]
    if plain:
      let at = whole0 + i * dir
      if at >= 0 and at < len:
        for ch in 0 ..< channels:
          value[ch] = float64(recording.data[(base + at) * channels + ch])
    else:
      let width = kernels.made[k].width
      let at = s.origin + float64(i) * s.step
      let whole = int(floor(at))
      let row = roundHalfUp((at - float64(whole)) * float64(PhaseSteps)) * width
      let low = whole - width div 2 + 1
      for t in max(0, -low) ..< min(width, len - low):
        let w = float64(kernels.made[k].weights[row + t])
        for ch in 0 ..< channels:
          value[ch] += w *
            float64(recording.data[(base + low + t) * channels + ch])
    let gain = s.vol * SampleScale * shape(s, i)
    var l = value[0] * gain
    var r = if channels == 2: value[1] * gain else: l
    if s.pan != 0:
      if channels == 1:
        r = l * far
        l = l * near
      elif s.pan <= 0:
        l += r * near
        r = r * far
      else:
        r += l * far
        l = l * near
    let to = s.first + i
    left[to] += float32(l)
    if stereoOut: right[to] += float32(r)
