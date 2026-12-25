## How it works, as a page of a comic: a frame for the day, one for the night,
## one for the morning. `tools/comic` has drawn them from the game itself.

import kit/types
import ../widgets

type
  Caption = object
    lines: array[3, string]   ## the first is what to do
    at: Vec2                  ## of the page, like `Frames`: a corner of the box
    isRight, isLow: bool      ## which corner that is

const
  PageWide: float32 = 2560    ## the page as it was drawn, in pixels
  PageHigh: float32 = 1440
  Frames: array[ComicFrame, Rect] = [Rect(x: -60, y: 80, w: 960, h: 1240),
    Rect(x: 700, y: 0, w: 1860, h: 950), Rect(x: 760, y: 790, w: 1800, h: 650)]
    ## As in `tools/comic.txt`.
  Captions: array[ComicFrame, Caption] = [
    Caption(lines: ["By day, beat the crab.", "It pulls the moon", "toward THEIR base."],
      at: Vec2(x: 26, y: 1338), isLow: true),
    Caption(lines: ["Hit the moon into THEIR base.", "Three slams win.", ""],
      at: Vec2(x: 2536, y: 64), isRight: true),
    Caption(lines: ["Every morning, pick one card.", "It is yours for the whole match.", ""],
      at: Vec2(x: 2536, y: 1424), isRight: true, isLow: true)]
  Edge: float32 = 48          ## where the frames begin
  NextAfter: float32 = 0.14   ## seconds from one frame to the next
  FrameTime: float32 = 0.2

proc caption(ui: var Ui; c: Caption; number: int; at: Vec2) =
  let u = ui.u
  let step = 5.4 * u
  var wide: float32 = 0
  var count = 0
  for i in 0..<len(c.lines):
    if len(c.lines[i]) > 0:
      inc count
      wide = max(wide, if i == 0: ui.canvas.wide(c.lines[i], Large * u, Bold)
        else: ui.canvas.wide(c.lines[i], Normal * u))
  let left = 11.5 * u         # the number's column
  var box = rect(at.x, at.y, left + wide + 3.2 * u, float32(count) * step + 3 * u)
  if c.isRight: box.x -= box.w
  if c.isLow: box.y -= box.h
  let line = 0.7 * u
  ui.canvas.fill(rect(box.x - line, box.y - line, box.w + 2 * line, box.h + 2 * line), Pen)
  ui.canvas.fill(box, Paper)
  ui.canvas.fill(rect(box.x, box.y, 8.6 * u, box.h), Brass)
  ui.canvas.number(number, box.x + 4.3 * u, box.y + box.h / 2, 5.8 * u, Pen, Center)
  for i in 0..<count:
    ui.canvas.text(c.lines[i], box.x + left, box.y + 1.5 * u + (float32(i) + 0.5) * step,
      (if i == 0: Large else: Normal) * u, Pen, Left, if i == 0: Bold else: Medium)

proc drawHow*(ui: var Ui; s: Scene; age: float32) =
  ## The whole page fits into the window, whatever its shape.
  let u = ui.u
  let k = min(s.width / PageWide, s.height / PageHigh)
  let corner = vec2((s.width - PageWide * k) / 2, (s.height - PageHigh * k) / 2)
  ui.canvas.fill(rect(0, 0, s.width, s.height), Night)
  let x = corner.x + Edge * k
  ui.canvas.text("How it works", x, corner.y + 92 * k, min(Huge * u, 52 * k), Paper, Left, Heavy)
  for frame in ComicFrame:
    let shown = if ui.isCalm: 1'f32
      else: easeOut((age - NextAfter * float32(ord(frame))) / FrameTime)
    let box = Frames[frame]
    ui.canvas.opacity = shown
    picture ui.canvas, frame, rect(corner.x + (box.x + 90 * (1 - shown)) * k,
      corner.y + box.y * k, box.w * k, box.h * k)
  # Over all frames, as those reach into each other.
  for frame in ComicFrame:
    let c = Captions[frame]
    if ui.isCalm or age > NextAfter * float32(ord(frame)) + FrameTime:
      caption ui, c, ord(frame) + 1, vec2(corner.x + c.at.x * k, corner.y + c.at.y * k)
  ui.canvas.opacity = 1
  if ui.row(Back, "Back", x, corner.y + 1392 * k, "Esc"):
    ask ui, Close
    play ui, UiBack
