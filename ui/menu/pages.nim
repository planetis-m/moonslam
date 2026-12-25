## The pages that lie over a screen: pause, settings, credits. `comic` has one more.

import std/math
import kit/[input, types]
import ../../game/defs
from ../../sound/pieces import Style
import ../widgets
import credits, title

type
  Pages* = object
    scroll, goal: float32
    heardAt: float32          ## when a slider last clicked

const
  Step: float32 = 8.5
  Values: float32 = 46        ## where what is set begins

proc top*(p: var Pages) =
  ## For a page that has just opened.
  p.scroll = 0
  p.goal = 0

proc heading(ui: var Ui; text: string; wide: float32) =
  let u = ui.u
  ui.canvas.wash(wide * u, Night.fade(InMenus), u)
  ui.canvas.text(text, Margin * u, 18 * u, Huge * u, Paper, Left, Heavy)

proc back(ui: var Ui; y: float32) =
  if ui.row(Back, "Back", Margin * ui.u, y, "Esc"):
    ask ui, Close
    play ui, UiBack

proc drawPause*(ui: var Ui) =
  let u = ui.u
  let x = Margin * u
  ui.heading("Paused", 108)
  if ui.mainButton(Resume, "Back to the match", "Esc",
      rect(x - 4 * u, 33 * u, 92 * u, 14.5 * u)):
    ask ui, Close
  if ui.row(How, "How it works", x, 58 * u): open ui, How
  if ui.row(Settings, "Settings", x, 67.5 * u): open ui, Settings
  if ui.row(Leave, "Leave", x, 77 * u): ask ui, Leave

proc label(ui: var Ui; text: string; y: float32) =
  ui.canvas.text(text, Margin * ui.u, y, Normal * ui.u, Shade)

proc keys(ui: var Ui; s: Scene; x: float32) =
  ## What each key does, in a column of its own.
  const Names = ["Walk", "Aim", "Hit", "Shot", "Jump", "Super", "Table", "Cards"]
  let u = ui.u
  for i in 0..<len(Names):
    let y = (34 + float32(i) * Step) * u
    ui.canvas.text(Names[i], x, y, Normal * u, Shade)
    var at = x + 31 * u
    template cap(text: string) =
      at += ui.canvas.key(text, at, y, Small * u, Paper) + 1.4 * u
    case i
    of 0:
      if s.settings.scheme == Mouse: ui.canvas.mouse(at, y, Small * u, Paper, isRight = true)
      else:
        for control in [Control.Up, Control.Left, Control.Down, Control.Right]: cap s.keys[control]
    of 1: cap "Mouse"
    of 2:
      if len(s.keys[Control.Attack]) == 0: ui.canvas.mouse(at, y, Small * u, Paper)
      else: cap s.keys[Control.Attack]
    of 3: cap s.keys[Control.Q]
    of 4: cap s.keys[Control.Space]
    of 5: cap s.keys[Control.R]
    of 6: cap s.keys[Control.Table]
    else:
      for control in Control.Card1..Control.Card3: cap s.keys[control]

func isSame(a, b: Settings): bool =
  a.scheme == b.scheme and a.castOnPress == b.castOnPress and a.volume == b.volume and
    a.music == b.music and a.band == b.band and a.isCalm == b.isCalm and
    a.fineness == b.fineness and a.edgeWarnings == b.edgeWarnings and a.aimLine == b.aimLine

proc drawSettings*(p: var Pages; ui: var Ui; s: Scene) =
  let u = ui.u
  let x = Values * u
  ui.heading("Settings", 222)
  var y = 34 * u
  var next = s.settings
  label ui, "Name", y
  ui.nameField(s.name, x, y, 64 * u)
  y += Step * u
  label ui, "Sounds", y
  next.volume = ui.slider(Volume, next.volume, x, y, 60 * u)
  if next.volume != s.settings.volume and ui.now - p.heardAt > 0.12:
    p.heardAt = ui.now
    play ui, UiClick
  y += Step * u
  label ui, "Music", y
  next.music = ui.slider(Music, next.music, x, y, 60 * u)
  y += Step * u
  label ui, "Band", y
  next.band = Style(ui.choice(Band, ["Brass", "Ska", "Breaks"], ord(next.band), x, y))
  y += Step * u
  label ui, "Picture", y
  next.fineness = Fineness(ui.choice(Wid.Picture, ["Automatic", "Fast", "Good", "Best"],
    ord(next.fineness), x, y))
  y += Step * u
  label ui, "Walk with", y
  next.scheme = Scheme(ui.choice(Wid.Walk, ["Keyboard", "Mouse"], ord(next.scheme), x, y))
  y += Step * u
  template onOff(id: Wid; name, no, yes: string; field: untyped) =
    label ui, name, y
    field = ui.choice(id, [no, yes], (if field: 1 else: 0), x, y) == 1
    y += Step * u
  onOff Cast, "Abilities act", "On release", "On press", next.castOnPress
  onOff Aim, "Aim line", "Off", "On", next.aimLine
  onOff Warnings, "Danger arrows", "Off", "On", next.edgeWarnings
  onOff Calm, "Movement", "Full", "Less", next.isCalm
  if not isSame(next, s.settings):
    add ui.answer.asks, Ask(kind: Change, settings: next)
  ui.keys(s, 136 * u)
  if ui.row(Credits, "Credits", Margin * u, y + 5 * u): open ui, Credits
  back ui, y + 14.5 * u

# Credits

proc table(ui: var Ui; rows: openArray[array[3, string]]; y: float32): float32 =
  let u = ui.u
  result = y
  for i in 0..<len(rows):
    ui.canvas.text(rows[i][0], Margin * u, result + 2.7 * u, Normal * u, Paper, Left, Book)
    ui.canvas.text(rows[i][2], 160 * u, result + 2.7 * u, Normal * u, Shade, Left, Book)
    result += ui.paragraph(rows[i][1], 80 * u, result, Normal * u, 76 * u, Shade)

proc drawCredits*(p: var Pages; ui: var Ui) =
  let u = ui.u
  let x = Margin * u
  let room = 172 * u
  let top = 28 * u
  let high = ui.canvas.height - top - 22 * u
  for i in 0..<ui.input.keys.len:
    let key = ui.input.keys.items[i]
    if key == Key.Down: p.goal += 12 * u
    elif key == Key.Up: p.goal -= 12 * u
  p.goal += ui.input.wheel * 14 * u
  if ui.isCalm: p.scroll = p.goal
  else: p.scroll.follow(p.goal, 18, ui.dt)
  ui.heading("Credits", 206)
  let clip = ui.canvas.clip
  ui.canvas.clip = overlap(clip, rect(0, top, ui.canvas.width, high))
  let start = top + 2 * u - p.scroll
  var y = start
  template title(text: string) =
    ui.canvas.text(text, x, y + 3.4 * u, Large * u, Paper, Left, Bold)
    y += 8 * u
  y += ui.paragraph(Original, x, y, Normal * u, room, Paper) + 5 * u
  title "Music"
  for text in MusicCredits: y += ui.paragraph(text, x, y, Normal * u, room, Paper) + 1.5 * u
  y += 5 * u
  title "Sounds"
  for text in SoundCredits: y += ui.paragraph(text, x, y, Normal * u, room, Paper) + 1.5 * u
  y = ui.table(SoundThanks, y) + 1.5 * u
  y += ui.paragraph(Studios, x, y, Normal * u, room, Shade) + 5 * u
  title "Built with"
  y = ui.table(BuiltWith, y)
  ui.canvas.clip = clip
  p.goal = clamp(p.goal, 0, max(0'f32, y - start + 4 * u - high))
  if y - start > high:
    # How far down one is.
    let share = high / (y - start)
    let bar = rect(196 * u, top + p.scroll / (y - start) * high, 0.9 * u, high * share)
    ui.canvas.fill(bar, Shade.fade(0.6))
  back ui, ui.canvas.height - 11 * u
