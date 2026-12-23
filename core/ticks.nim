## Time in the game is counted in ticks.

const
  TickRate* = 60              ## ticks a second
  TickTime*: float32 = 1'f32 / 60 ## seconds a tick takes

template ticks*(seconds: float32): int32 =
  ## A template, because Nimony builds and runs a program for each `const` that
  ## calls a proc.
  int32(seconds * 60 + 0.5)

template seconds*(ticks: int32): float32 = float32(ticks) * (1'f32 / 60)
