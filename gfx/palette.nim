## Colours as they are printed: every colour has a lit tone, a violet
## shade derived from it, and teams have a third, deep tone.

{.feature: "staticContracts".}

import std/[colors, math]
import kit/types

type
  Hsl = object
    h, s, l: float64

  Ink* = object
    ## One colour as the shaders use it.
    light*, shade*, deep*: Color

func parts(c: Color): array[3, float64] =
  result = [float64(r(c)) / 255, float64(g(c)) / 255, float64(b(c)) / 255]

func byteOf(x: float64): uint8 =
  uint8(clamp(int(floor(x * 255 + 0.5)), 0, 255))

func toLinear*(x: float64): float64 =
  ## sRGB to linear light.
  if x < 0.04045: x * 0.0773993808
  else: pow(x * 0.9478672986 + 0.0521327014, 2.4)

func toSrgb*(x: float64): float64 =
  if x < 0.0031308: x * 12.92
  else: 1.055 * pow(x, 0.41666) - 0.055

func toHsl(c: Color): Hsl =
  let p = parts(c)
  let (hi, lo) = (max(p[0], max(p[1], p[2])), min(p[0], min(p[1], p[2])))
  let l = (lo + hi) / 2
  result = Hsl(h: 0, s: 0, l: l)
  if hi != lo:
    let d = hi - lo
    result.s = if l <= 0.5: d / (hi + lo) else: d / (2 - hi - lo)
    if hi == p[0]:
      result.h = (p[1] - p[2]) / d + (if p[1] < p[2]: 6.0 else: 0.0)
    elif hi == p[1]:
      result.h = (p[2] - p[0]) / d + 2
    else:
      result.h = (p[0] - p[1]) / d + 4
    result.h /= 6

func channel(p, q, t: float64): float64 =
  var t = t
  if t < 0: t += 1
  if t > 1: t -= 1
  if t < 1.0 / 6: p + (q - p) * 6 * t
  elif t < 0.5: q
  elif t < 2.0 / 3: p + (q - p) * 6 * (2.0 / 3 - t)
  else: p

func toColor(c: Hsl): Color =
  let l = clamp(c.l, 0.0, 1.0)
  let s = clamp(c.s, 0.0, 1.0)
  if s == 0:
    result = rgb(byteOf(l), byteOf(l), byteOf(l))
  else:
    let p = if l <= 0.5: l * (1 + s) else: l + s - l * s
    let q = 2 * l - p
    result = rgb(byteOf(channel(q, p, c.h + 1.0 / 3)),
      byteOf(channel(q, p, c.h)), byteOf(channel(q, p, c.h - 1.0 / 3)))

func shadeOf*(light: Color): Color =
  ## The tone a colour takes in shade.
  let c = toHsl(light)
  let r = c.h * 360
  var hue, saturation, lightness = 0.0
  if c.s < 0.14: (hue, saturation, lightness) = (262.0, 0.24, 0.62)
  elif r < 18 or r > 325:
    (hue, saturation, lightness) = (332.0, 0.62, 0.52)
  elif r < 62: (hue, saturation, lightness) = (288.0, 0.34, 0.62)
  elif r < 175: (hue, saturation, lightness) = (r + 38, 0.34, 0.48)
  elif r < 255: (hue, saturation, lightness) = (r + 26, 0.46, 0.56)
  else: (hue, saturation, lightness) = (r + 6, 0.5, 0.56)
  if hue >= 360: hue -= 360
  result = toColor(Hsl(h: hue / 360, s: saturation, l: max(0.1, c.l * lightness)))

func darkened(c: Color; by: float64): Color =
  let p = parts(c)
  result = rgb(byteOf(toSrgb(toLinear(p[0]) * by)),
    byteOf(toSrgb(toLinear(p[1]) * by)), byteOf(toSrgb(toLinear(p[2]) * by)))

func inkOf*(light: Color): Ink =
  ## The three tones of a team or effect colour; the two teams' are picked by
  ## hand.
  if light == rgb(0x4F, 0xD8, 0xFF):
    result = Ink(light: light, shade: rgb(0x1F, 0x74, 0xE6),
      deep: rgb(0x0B, 0x2F, 0x86))
  elif light == rgb(0xFF, 0x5A, 0x4E):
    result = Ink(light: light, shade: rgb(0xB0, 0x1E, 0x62),
      deep: rgb(0x5C, 0x0C, 0x3C))
  else:
    let shade = shadeOf(light)
    result = Ink(light: light, shade: shade, deep: darkened(shade, 0.4))

func vec*(c: Color): Vec4 =
  ## The colour as the shaders read it: display values, not linear light.
  result = Vec4(x: float32(r(c)) / 255, y: float32(g(c)) / 255,
    z: float32(b(c)) / 255, w: float32(a(c)) / 255)
