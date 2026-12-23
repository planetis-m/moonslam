## Blocks of samples, and values that glide from one level to another.

const
  Rate* = 48000                 ## samples per second of everything heard
  Hz* = 48000.0                 ## the same as a float
  BlockLen* = 512               ## samples mixed at a time: 10.7 ms

type
  Signal* = array[BlockLen, float32]
  Stereo* = array[2, Signal]

  Ramp* = object
    ## A value on its straight way to `goal`.
    value*, goal*: float32
    left*: int32                ## samples until it is there

func samples*(seconds: float64): int64 {.inline.} = int64(seconds * Hz + 0.5)

func seconds*(samples: int64): float64 {.inline.} = float64(samples) / Hz

func ramp*(value: float32): Ramp = Ramp(value: value, goal: value)

func go*(r: var Ramp; goal: float32; samples: int64) =
  ## Sets out for `goal`, from where the value is now.
  r.goal = goal
  r.left = int32(samples)
  if samples <= 0:
    r.left = 0
    r.value = goal

func fill*(r: var Ramp; values: var Signal) =
  ## The next block of values.
  let count = min(int(r.left), BlockLen)
  if count > 0:
    let step = (r.goal - r.value) / float32(r.left)
    let start = r.value
    for i in 0 ..< count: values[i] = start + step * float32(i)
    r.left -= int32(count)
    r.value = if r.left == 0: r.goal else: start + step * float32(count)
  for i in count ..< BlockLen: values[i] = r.goal

func skip*(r: var Ramp): float32 =
  ## The value at the end of the next block, for what changes once a block.
  let count = min(int(r.left), BlockLen)
  if count > 0:
    r.value += (r.goal - r.value) * float32(count) / float32(r.left)
    r.left -= int32(count)
  if r.left == 0: r.value = r.goal
  result = r.value
