## Second-order filters with the Web Audio formulas.

{.feature: "staticContracts".}

import std/math
import ramps

type
  FilterKind* {.pure.} = enum
    Lowpass, Highpass, Lowshelf, Highshelf

  Filter* = object
    ## Coefficients and the memory of both channels.
    b0, b1, b2, a1, a2: float64
    x1, x2, y1, y2: array[2, float64]

func tune*(f: var Filter; kind: FilterKind; frequency: float64; q = 0.0;
    gain = 0.0) =
  ## `q` (Lowpass, Highpass) and `gain` (shelves) are in decibels. Keeps the
  ## filter's memory, so a filter may be retuned while it runs.
  let w = 2 * PI * min(frequency, Hz / 2) / Hz
  let c = cos(w)
  let s = sin(w)
  var a0 = 1.0
  case kind
  of Lowpass:
    let alpha = s / (2 * pow(10, q / 20))
    f.b0 = (1 - c) / 2
    f.b1 = 1 - c
    f.b2 = f.b0
    a0 = 1 + alpha
    f.a1 = -2 * c
    f.a2 = 1 - alpha
  of Highpass:
    let alpha = s / (2 * pow(10, q / 20))
    f.b0 = (1 + c) / 2
    f.b1 = -(1 + c)
    f.b2 = f.b0
    a0 = 1 + alpha
    f.a1 = -2 * c
    f.a2 = 1 - alpha
  of Lowshelf, Highshelf:
    let a = pow(10, gain / 40)
    let slope = s / 2 * sqrt(2.0) * 2 * sqrt(a)
    # The two shelves mirror each other.
    let m = if kind == Lowshelf: c else: -c
    let turn = if kind == Lowshelf: 1.0 else: -1.0
    f.b0 = a * ((a + 1) - (a - 1) * m + slope)
    f.b1 = turn * 2 * a * ((a - 1) - (a + 1) * m)
    f.b2 = a * ((a + 1) - (a - 1) * m - slope)
    a0 = (a + 1) + (a - 1) * m + slope
    f.a1 = turn * -2 * ((a - 1) + (a + 1) * m)
    f.a2 = (a + 1) + (a - 1) * m - slope
  f.b0 /= a0
  f.b1 /= a0
  f.b2 /= a0
  f.a1 /= a0
  f.a2 /= a0

func newFilter*(kind: FilterKind; frequency: float64; q = 0.0; gain = 0.0): Filter =
  result = default(Filter)
  result.tune(kind, frequency, q, gain)

func run*(f: var Filter; channel: range[0..1]; x: float64): float64 {.inline.} =
  result = f.b0 * x + f.b1 * f.x1[channel] + f.b2 * f.x2[channel] -
    f.a1 * f.y1[channel] - f.a2 * f.y2[channel]
  # Keeps silence from decaying into slow denormal numbers.
  if abs(result) < 1e-20: result = 0
  f.x2[channel] = f.x1[channel]
  f.x1[channel] = x
  f.y2[channel] = f.y1[channel]
  f.y1[channel] = result
