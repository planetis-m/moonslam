## The strip on top: both bases with their windows, the moon between them, and
## on a stroke below what the moon does next.

import std/math
import kit/types
import ../../game/defs
import ../widgets

type
  Strip* = object
    left: array[2, int32]
    brokeAt: array[2, float32]
    isKnown: bool
    moon: float32             ## where its face is, from -1 to 1
    low*: float32             ## how far down the strip and its line reach

const
  High: float32 = 36
  Middle0: float32 = 25
  Track: float32 = 140        ## from the middle to each end

proc reset*(t: var Strip) = t = Strip()

proc window(c: var Canvas; x, y, r, k: float32; isBroken, isTheirs: bool) =
  ## Ours are discs, theirs diamonds; a broken one is struck out by the pen.
  let color = if isTheirs: Theirs else: Ours
  if not isBroken:
    if isTheirs: c.diamond(vec2(x, y), r * 1.2, color)
    else: c.disc(vec2(x, y), r, color)
  else:
    if isTheirs: c.line(vec2(x - r, y - r), vec2(x + r, y + r), color, 2.4 * k)
    else: c.ring(vec2(x, y), r, 1.8 * k, color.fade(0.55))
    c.line(vec2(x - r, y + r), vec2(x + r, y - r), color, 2.4 * k)

proc windows(t: var Strip; ui: var Ui; s: Scene; team: int; y: float32) =
  let k = ui.k
  let way: float32 = if team == 0: -1 else: 1
  if t.isKnown and s.windows[team] < t.left[team]: t.brokeAt[team] = ui.now
  t.left[team] = s.windows[team]
  for i in 0..<int(CoreWindows):
    let x = ui.canvas.width / 2 + way * (172 + float32(i) * 23) * k
    let isBroken = i >= int(s.windows[team])
    if i == int(s.windows[team]) and not ui.isCalm and t.brokeAt[team] > 0:
      ui.canvas.about(x, y, stamp(ui.now - t.brokeAt[team], 1.25))
    ui.canvas.window(x, y, 8.2 * k, k, isBroken, team == 1)
    plain ui.canvas

type
  Words = object
    text: string
    left: float32             ## below 0 for no number
    color: Color

func words(s: Scene): Words =
  result = Words(left: -1, color: Paper)
  if s.you.hand.len > 0 and s.you.where == Sky:
    result = Words(text: "Pick a card", left: s.you.skyLeft, color: Paper)
  elif s.you.where == Sky and not s.isSpectator:
    result = Words(text: "You land in", left: s.you.skyLeft, color: Paper)
  else:
    case s.ball.phase
    of Up, Drop: result = Words(text: "Moon falls in", left: s.ball.lands, color: Paper)
    of Play:
      if s.ball.isHidden: result.text = "Where is the moon?"
      elif s.ball.goal == NoTeam: result.text = "Moon lies still"
      elif s.ball.goal == s.team:
        result = Words(text: "Hits OUR base in", left: s.ball.hitsIn, color: Theirs)
      else: result = Words(text: "Hits THEIR base in", left: s.ball.hitsIn, color: Ours)
    of Slam, Back: discard

proc draw*(t: var Strip; ui: var Ui; s: Scene) =
  let k = ui.k
  let m = ui.canvas.width / 2
  let y = Middle0 * k
  ui.canvas.stroke(vec2(m - 266 * k, y), vec2(m + 266 * k, y), High * k, Night.fade(InPlay), 11,
    0.9, isDryTwice = true)
  ui.canvas.icon(Core, vec2(m - 246 * k, y), 24 * k, Ours)
  ui.canvas.icon(Core, vec2(m + 246 * k, y), 24 * k, Theirs)
  for team in 0..1: t.windows(ui, s, team, y)
  t.isKnown = true
  ui.canvas.line(vec2(m - Track * k, y), vec2(m + Track * k, y), Paper.fade(0.35), 2 * k)
  ui.canvas.line(vec2(m, y - 5 * k), vec2(m, y + 5 * k), Paper.fade(0.6), 2 * k)
  let isThere = s.ball.phase in {Drop, Play, Slam} and not s.ball.isHidden
  if s.ball.phase == Up: t.moon = 0
  elif isThere:
    if ui.isCalm: t.moon = s.ball.track
    else: t.moon.follow(s.ball.track, 14, ui.dt)
  let x = m + clamp(t.moon, -1, 1) * (Track - 14) * k
  if isThere and s.ball.owner != NoTeam and abs(x - m) > 24 * k:
    let way: float32 = if x > m: 1 else: -1
    ui.canvas.stroke(vec2(m + way * 4 * k, y), vec2(x - way * 8 * k, y), 5 * k,
      s.colorOf(s.ball.owner), 5, 0.6)
  # In the sky it is asleep: half as bright.
  ui.canvas.disc(vec2(x, y), 16.5 * k, Night)
  ui.canvas.face(Grumpy, vec2(x, y), 14 * k, if isThere: Paper else: Shade.fade(0.6), Pen)
  t.low = y + High / 2 * k
  let words = s.words
  if len(words.text) > 0:
    let size = Regular * k
    let long = ui.canvas.wide(words.text, size, Bold)
    let seconds = int(ceil(words.left))
    let more = if words.left >= 0: 9 * k + numberWidth(seconds, 15 * k) else: 0'f32
    let left = m - (long + more) / 2
    let line = y + 33 * k
    ui.canvas.stroke(vec2(left - 12 * k, line), vec2(left + long + more + 12 * k, line), 28 * k,
      Night.fade(InPlay), 31, 0.5)
    ui.canvas.text(words.text, left, line, size, words.color, Left, Bold)
    if words.left >= 0:
      ui.canvas.number(seconds, left + long + 9 * k, line, 15 * k, Paper)
    t.low = line + 14 * k
