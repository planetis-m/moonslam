## The one random generator (mulberry32). Whoever needs chance keeps its own
## seed, so that the same seed gives the same match.

type
  Chance* = object
    seed*: uint32

func next(c: var Chance): uint32 =
  c.seed += 0x6d2b79f5'u32
  var x = c.seed
  x = (x xor (x shr 15)) * (x or 1'u32)
  x = x xor (x + (x xor (x shr 7)) * (x or 61'u32))
  result = x xor (x shr 14)

func roll*(c: var Chance): float32 =
  ## The next number in 0..<1.
  # A float32 holds 24 bits; more could round up to 1.
  float32(c.next shr 8) * (1'f32 / 16777216)

func roll64*(c: var Chance): float64 = float64(c.next) / 4294967296.0
  ## The same for what counts in `float64`: the models, the floor and the sound.

func pick*(c: var Chance; n: int): int =
  ## One of 0..<n.
  int(c.roll * float32(n))
