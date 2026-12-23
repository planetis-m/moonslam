## The last step of the mix: keeps loud moments below full scale. It hears the
## sound a few milliseconds early, so it is already down when a peak arrives.

import std/math
import ramps

const
  Before = 1.07'f32             # 0.6 dB
  Threshold = 0.63'f32          # -4 dB: quieter peaks stay as they are
  Ceiling = 0.89'f32            # no peak comes out louder
  Step = 32                     # samples between two gains
  Steps = 10                    # looked ahead: 6.7 ms
  Delay = Step * Steps
  Release = 0.0033'f32          # how much of the way back up in a step

type
  Limiter* = object
    late: array[2, array[Delay, float32]]
    needs: array[Steps, float32] # the gain that each coming step can bear
    at: int                     # the step that comes out next
    gain: float32

func newLimiter*(): Limiter =
  Limiter(needs: [1, 1, 1, 1, 1, 1, 1, 1, 1, 1], gain: 1)

func bearable(peak: float32): float32 =
  ## The gain that rounds a peak off towards the ceiling.
  if peak <= Threshold: 1'f32
  else:
    let room = Ceiling - Threshold
    (Threshold + room * (1 - exp(-(peak - Threshold) / room))) / peak

func run*(l: var Limiter; mix: var Stereo) =
  var first = 0
  while first < BlockLen:
    var peak = 0'f32
    for ch in 0..1:
      for i in first ..< first + Step:
        mix[ch][i] *= Before
        peak = max(peak, abs(mix[ch][i]))
    # In time for every coming step; the one that comes out now is the first.
    var goal = l.gain + (1 - l.gain) * Release
    for k in 1 ..< Steps:
      let need = l.needs[(l.at + k) mod Steps]
      if need < l.gain: goal = min(goal, l.gain + (need - l.gain) / float32(k))
      else: goal = min(goal, need)
    let need = bearable(peak)
    if need < l.gain: goal = min(goal, l.gain + (need - l.gain) / float32(Steps))
    goal = min(goal, l.needs[l.at])
    let slope = (goal - l.gain) / float32(Step)
    let base = l.at * Step
    for ch in 0..1:
      for i in 0 ..< Step:
        let x = l.late[ch][base + i]
        l.late[ch][base + i] = mix[ch][first + i]
        mix[ch][first + i] = x * (l.gain + slope * float32(i))
    l.needs[l.at] = need
    l.at = (l.at + 1) mod Steps
    l.gain = goal
    first += Step
