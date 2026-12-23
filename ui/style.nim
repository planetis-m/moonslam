## The interface's colours, sizes and times: `STYLE.md` as numbers.

import std/[colors, math]
import kit/types
import ../core/points
import ../game/defs

const
  # Colours
  Night* = Color(0x1E1035FF'u32)   ## strokes and panels behind words
  Pen* = Color(0x2A0F3BFF'u32)    ## the art's pen: words and icons on `Paper`
  Paper* = Color(0xFFFBF0FF'u32)   ## main text, and what can be pressed
  Shade* = Color(0xB8AEDCFF'u32)   ## second text, zeros, who is out
  Ours* = Color(0x4FD8FFFF'u32)
  Theirs* = Color(0xFF6A5CFF'u32)
  Brass* = Color(0xF6BD2EFF'u32)   ## the prize
  HealGreen* = Color(0x8FE39BFF'u32)
  Rest* = Color(0x4B3B6EFF'u32)    ## under an ability that isn't ready
  NoColor* = Color(0'u32)
  CardColors*: array[CardKind, Color] = [Color(0xA8325EFF'u32), Color(0x2F7F78FF'u32),
    Color(0x7A55B8FF'u32)]         ## of Attack, Guard and Trick

  # How dark `Night` lies on the picture
  InPlay*: float32 = 0.88
  OnTable*: float32 = 0.94
  InMenus*: float32 = 0.95

  # Text in play, in units of `k`
  Tiny*: float32 = 15.5
  Regular*: float32 = 17
  Named*: float32 = 18
  Loud*: float32 = 20

  # Text in menus, in units of `u`
  Small*: float32 = 3.4
  Normal*: float32 = 3.9
  Large*: float32 = 4.8
  Huge*: float32 = 7

  # Seconds
  PullTime*: float32 = 0.08        ## a stroke under what is pointed at
  PressTime*: float32 = 0.06
  NewsIn*: float32 = 0.12
  NewsOut*: float32 = 0.15
  PageTime*: float32 = 0.16
  StampTime: float32 = 0.09

func fade*(c: Color; k: float32): Color =
  ## `c` with its opacity scaled.
  let a = uint32(clamp(float32(uint32(c) and 0xFF) * k + 0.5, 0, 255))
  result = Color((uint32(c) and 0xFFFFFF00'u32) or a)

func half*(rgb: uint32): Color =
  ## A hero's 0xRRGGBB colour, darker, to stand behind the face.
  Color(((rgb shr 1) and 0x7F7F7F'u32) shl 8 or 0xFF'u32)

# Movement

func easeOut*(t: float32): float32 =
  let left = 1 - unit(t)
  result = 1 - left * left * left

func stamp*(age, most: float32; time = StampTime): float32 =
  ## The size of something stamped `age` seconds ago: from `most` to 1.
  mix(most, 1, easeOut(age / time))

proc approach*(x: var float32; goal, step: float32) =
  ## At most `step` nearer to `goal`.
  if x < goal: x = min(goal, x + step)
  else: x = max(goal, x - step)

proc follow*(x: var float32; goal, speed, dt: float32) =
  ## Nearer to `goal`, slower and slower.
  x = goal + (x - goal) * exp(-speed * dt)
