## The heroes' portraits in plain frames, each laid down a little askew,
## with the head over the top edge.

import std/math
import kit/types
import ../core/points
import ../game/defs
import canvas

type
  Frame = object
    tilt: float32             ## in degrees, clockwise
    w: float32                ## of the place's width
    over: float32             ## of the place's height: how far heads stand out

const
  Frames: array[HeroKind, Frame] = [
    Halley: Frame(tilt: -5, w: 0.94, over: 0.17),
    Thump: Frame(tilt: 3, w: 0.96, over: 0.15),
    Moss: Frame(tilt: 6, w: 0.96, over: 0.1),
    Digby: Frame(tilt: -3, w: 0.92, over: 0.14),
    Khep: Frame(tilt: -6.5, w: 0.9, over: 0.2),
    Laika: Frame(tilt: 4.5, w: 0.94, over: 0.13),
    Nox: Frame(tilt: -2.5, w: 0.9, over: 0.19),
    Mira: Frame(tilt: 6.5, w: 0.94, over: 0.16),
    Newt: Frame(tilt: 2.5, w: 0.94, over: 0.1)]
  Dark = Color(0x5B4E78FF'u32) ## over a face that can't be chosen

proc plate(c: var Canvas; box: Rect; more: float32; color: Color) =
  ## A box that turns with the canvas, `more` larger on all sides.
  let right = box.x + box.w + more
  let low = box.y + box.h + more
  c.polygon([vec2(box.x - more, box.y - more), vec2(right, box.y - more), vec2(right, low),
    vec2(box.x - more, low)], color)

proc framed*(c: var Canvas; hero: HeroKind; place: Rect; edge: float32; color = Paper;
    isFree = true; askew: float32 = 1) =
  ## A portrait with a line `edge` wide around it; upright if `askew` is 0.
  let frame = Frames[hero]
  let w = place.w * frame.w
  let h = place.h * (1 - frame.over)
  let box = rect(place.x + (place.w - w) / 2, place.y + place.h - h, w, h)
  c.axis = vec2(c.x + (box.x + w / 2) * c.zoom, c.y + (box.y + h / 2) * c.zoom)
  c.lean = frame.tilt * askew * Pi / 180
  if edge > 0:
    plate c, box, edge + place.w / 60, Night
    plate c, box, edge, color
  plate c, box, 0, half(Heroes[hero].color)
  if not isFree: plate c, box, 0, Night.fade(0.6)
  portrait c, hero, rect(box.x, place.y, w, place.h), tint = if isFree: Paper else: Dark
  if not isFree:
    # Pen lines falling to the right, from edge to edge.
    let wide = place.w / 26
    var x = wide * 2.5'f32 - h
    while x < w - wide:
      let top = max(0'f32, -x)
      let low = min(h, w - wide - x)
      c.polygon([vec2(box.x + x + top, box.y + top), vec2(box.x + x + top + wide, box.y + top),
        vec2(box.x + x + low + wide, box.y + low), vec2(box.x + x + low, box.y + low)], Night)
      x += wide * 3
  c.lean = 0
