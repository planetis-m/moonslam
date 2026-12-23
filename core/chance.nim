## The one random generator (mulberry32). Whoever needs chance keeps its own
## seed, so that the same seed gives the same match.

type
  Chance* = object
    seed*: uint32

func roll*(c: var Chance): float32 =
  ## The next number in 0..<1.
  c.seed += 0x6d2b79f5'u32
  var x = c.seed
  x = (x xor (x shr 15)) * (x or 1'u32)
  x = x xor (x + (x xor (x shr 7)) * (x or 61'u32))
  # A float32 holds 24 bits; more could round up to 1.
  result = float32((x xor (x shr 14)) shr 8) * (1'f32 / 16777216)

func pick*(c: var Chance; n: int): int =
  ## One of 0..<n.
  int(c.roll * float32(n))
