## Buttons, rows, choices, sliders and the name field, drawn anew each frame. A
## widget is known by its `Wid`; what it remembers sits in arrays.

import std/math
import kit/[input, types]
import ../game/defs
import ../sound/names
import brush, canvas, scene
export scene, canvas, brush, names

type
  Wid* {.pure.} = enum
    Nothing, Play, Again, Resume, Lock, Leave, Quit, Back, Roster, How, Settings, Credits, Table,
    Name, Volume, Music, Band, Picture, Walk, Cast, Warnings, Aim, Calm,
    Tile0, Tile1, Tile2, Tile3, Tile4, Tile5, Tile6, Tile7, Tile8,
    Card0, Card1, Card2

  Place = object
    ## Something the keyboard can stand on.
    id: Wid
    box: Rect

  Wrapped = object
    ## The lines of a paragraph, kept until it changes.
    text: string
    size, room: float32
    weight: Weight
    lines: seq[string]

  Ui* = object
    canvas*: Canvas
    input*: UiInput
    answer*: Answer
    u*, k*: float32           ## units of the menus and of the display in play
    now*, dt*: float32
    isCalm*: bool             ## nothing moves
    hasKeys*: bool            ## arrows and Enter are for the widgets
    onKeys: bool              ## the last thing used was the keyboard
    focus, held, over, editing: Wid
    places, before: List[48, Place]
    lit, press: array[Wid, float32]
    edited: string
    wraps: seq[Wrapped]       ## in the order in which a frame asks for them
    wrap: int

func toUnits*(w, h: float32): float32 =
  ## The menus are laid out for 320 by 180 of these.
  clamp(min(w / 320, h / 180), 3.3, 5.4)

func toZoom*(w, h: float32): float32 =
  ## 1 in a window of 1440 by 860.
  clamp(min(w / 1440, h / 860), 0.84, 1.5)

proc play*(ui: var Ui; sound: SoundName) = add ui.answer.sounds, sound
proc ask*(ui: var Ui; kind: AskKind) = add ui.answer.asks, Ask(kind: kind)
proc open*(ui: var Ui; page: Page) = add ui.answer.asks, Ask(kind: Open, page: page)

func wentDown*(ui: Ui; key: Key): bool =
  result = false
  if key notin ui.input.repeats:
    for i in 0..<ui.input.keys.len:
      if ui.input.keys.items[i] == key: result = true

proc begin*(ui: var Ui; s: Scene; input: UiInput) =
  ui.canvas.begin(s.width, s.height)
  ui.input = input
  ui.answer = Answer()
  ui.u = toUnits(s.width, s.height)
  ui.k = toZoom(s.width, s.height)
  ui.now = s.now
  ui.dt = s.dt
  ui.isCalm = s.settings.isCalm
  ui.before = ui.places
  ui.places.len = 0
  ui.wrap = 0
  if input.moved or input.down: ui.onKeys = false

proc finish*(ui: var Ui) =
  if ui.input.up: ui.held = Nothing
  ui.answer.isTyping = ui.editing != Nothing

# Keyboard

func nearest(ui: Ui; x, y: float32): Wid =
  ## The place next to the focus in a direction. What is off to the side counts
  ## three times.
  result = Nothing
  var from0 = Rect()
  for i in 0..<ui.before.len:
    if ui.before.items[i].id == ui.focus: from0 = ui.before.items[i].box
  if from0.w <= 0:
    if ui.before.len > 0: result = ui.before.items[0].id
  else:
    result = ui.focus
    var best: float32 = 1e9
    for i in 0..<ui.before.len:
      let one = ui.before.items[i]
      if one.id != ui.focus:
        let dx = one.box.x + one.box.w / 2 - from0.x - from0.w / 2
        let dy = one.box.y + one.box.h / 2 - from0.y - from0.h / 2
        # Rows of a menu differ in width, so for up and down their left ends count.
        let aside = if x != 0: dy else: one.box.x - from0.x
        let ahead = dx * x + dy * y
        let far = ahead + abs(aside) * 3
        if ahead > 1 and far < best:
          best = far
          result = one.id

proc moveFocus*(ui: var Ui) =
  ## Call before the widgets.
  if ui.hasKeys and ui.editing == Nothing:
    for i in 0..<ui.input.keys.len:
      let key = ui.input.keys.items[i]
      var x: float32 = 0
      var y: float32 = 0
      case key
      of Key.Up: y = -1
      of Key.Down: y = 1
      of Key.Left: x = -1
      of Key.Right: x = 1
      else: discard
      # Left and right belong to a slider or a choice that has the focus.
      let isOwn = x != 0 and ui.onKeys and ui.focus in {Volume..Calm}
      if (x != 0 or y != 0) and not isOwn:
        let to = ui.nearest(x, y)
        if to != ui.focus: play ui, UiOver
        ui.focus = to
        ui.onKeys = true

func step(ui: Ui; id: Wid): int =
  ## Left or right on the focused slider or choice.
  result = 0
  if ui.hasKeys and ui.onKeys and ui.focus == id:
    for i in 0..<ui.input.keys.len:
      if ui.input.keys.items[i] == Key.Left: dec result
      elif ui.input.keys.items[i] == Key.Right: inc result

# Parts

func hovers*(ui: Ui; box: Rect): bool =
  ui.input.isHere and ui.canvas.placed(box).contains(ui.input.mouse)

func lights*(ui: Ui; id: Wid): float32 = ui.lit[id]
  ## 0 to 1 while it is pointed at or has the focus.

func presses*(ui: Ui; id: Wid): float32 = ui.press[id]
  ## How far it is held down.

proc touch*(ui: var Ui; id: Wid; box: Rect; isEnabled = true; isMain = false): bool =
  ## Whether the button in `box` was pressed; Enter presses the main one while
  ## nothing has the focus. It draws nothing.
  result = false
  let isOver = isEnabled and ui.hovers(box)
  let hasFocus = isEnabled and ui.hasKeys and ui.onKeys and ui.focus == id
  let goal: float32 = if isOver or hasFocus: 1 else: 0
  if ui.isCalm: ui.lit[id] = goal
  else: ui.lit[id].approach(goal, ui.dt / PullTime)
  if isOver:
    ui.answer.hasMouse = true
    if ui.over != id:
      ui.over = id
      play ui, UiOver
    if ui.input.down:
      ui.held = id
      ui.focus = id
  elif ui.over == id: ui.over = Nothing
  if isEnabled:
    add ui.places, Place(id: id, box: ui.canvas.placed(box))
    result = isOver and ui.input.up and ui.held == id
    if ui.hasKeys and ui.editing == Nothing and ui.wentDown(Key.Return):
      if hasFocus: result = true
      elif isMain and not ui.onKeys: result = true
    if result: play ui, UiClick
  ui.press[id].approach(if isOver and ui.held == id and ui.input.isDown: 1'f32 else: 0'f32,
    ui.dt / PressTime)

proc pressDown(ui: var Ui; id: Wid; box: Rect; most: float32) =
  ## Shrinks what is drawn next while it is held down, until `canvas.plain`.
  ui.canvas.about(box.x + box.w / 2, box.y + box.h / 2, 1 - (1 - most) * ui.press[id])

proc mainButton*(ui: var Ui; id: Wid; label, key: string; box: Rect; isEnabled = true;
    share: float32 = 0): bool =
  ## The one thing to press. While it can't be, `share` of its stroke is pulled.
  result = ui.touch(id, box, isEnabled, isMain = true)
  let u = ui.u
  let y = box.y + box.h / 2
  let a = vec2(box.x, y)
  let far = box.w * (1 + 0.04 * ui.lights(id)) - 0.35 * box.h
  ui.pressDown(id, box, 0.97)
  if isEnabled:
    ui.canvas.stroke(a, vec2(box.x + far, y), box.h, Paper, 17, 0.5)
    ui.canvas.text(label, box.x + 7 * u, y, box.h * 0.48, Pen, Left, Heavy)
    if len(key) > 0:
      let left = box.x + box.w * 0.87 - ui.canvas.keyWidth(key, Small * u)
      ui.canvas.key(key, left, y, Small * u, Pen)
  else:
    ui.canvas.stroke(a, vec2(box.x + far, y), box.h, Rest, 17, 0.5)
    if share > 0:
      ui.canvas.stroke(a, vec2(box.x + max(far * share, u), y), box.h, Shade.fade(0.35), 17, 0.5)
    ui.canvas.text(label, box.x + 7 * u, y, box.h * 0.32, Paper, Left, Bold)
  plain ui.canvas

proc row*(ui: var Ui; id: Wid; label: string; x, y: float32; key = ""; size = Large;
    isOn = false): bool =
  ## A line of a menu, `y` in its middle, 9.4 units high.
  let u = ui.u
  let wide = ui.canvas.wide(label, size * u, Medium)
  let box = rect(x - 3 * u, y - 4.7 * u, max(wide + 6 * u, 50 * u), 9.4 * u)
  result = ui.touch(id, box)
  let lit = if isOn: 1'f32 else: ui.lights(id)
  ui.pressDown(id, rect(x, box.y, wide, box.h), 0.97)
  if lit > 0:
    ui.canvas.stroke(vec2(x, y + 3.6 * u), vec2(x + wide * lit, y + 3.6 * u), 1.1 * u, Paper,
      29, 2)
  ui.canvas.text(label, x, y, size * u, Paper, Left, Medium)
  if len(key) > 0: ui.canvas.key(key, x + wide + 5 * u, y, Small * u, Shade)
  plain ui.canvas

proc choice*(ui: var Ui; id: Wid; words: openArray[string]; at: int; x, y: float32): int =
  ## Words in a row, the chosen one underlined; returns the one chosen now.
  let u = ui.u
  result = at
  var right = x
  for i in 0..<len(words): right += ui.canvas.wide(words[i], Normal * u) + 7 * u
  let box = rect(x - 2 * u, y - 4 * u, right - x - 3 * u, 8 * u)
  let wasHeld = ui.input.up and ui.held == id
  discard ui.touch(id, box)
  let hasFocus = ui.onKeys and ui.hasKeys and ui.focus == id
  var left = x
  for i in 0..<len(words):
    let wide = ui.canvas.wide(words[i], Normal * u)
    let here = ui.hovers(rect(left - 3 * u, y - 4 * u, wide + 6 * u, 8 * u))
    if here and wasHeld: result = i
    ui.canvas.text(words[i], left, y, Normal * u,
      if i == at: Paper elif here or hasFocus: Paper.fade(0.8) else: Shade)
    if i == at:
      ui.canvas.stroke(vec2(left, y + 3.2 * u), vec2(left + wide, y + 3.2 * u),
        (if hasFocus: 1.8'f32 else: 1'f32) * u, Paper, 37 + i, 1.6)
    left += wide + 7 * u
  result = clamp(result + ui.step(id), 0, len(words) - 1)

proc slider*(ui: var Ui; id: Wid; at, x, y, wide: float32): float32 =
  ## 0 to 1.
  let u = ui.u
  result = at
  discard ui.touch(id, rect(x - 3 * u, y - 4 * u, wide + 6 * u, 8 * u))
  if ui.held == id and ui.input.isDown: result = unit((ui.input.mouse.x - x) / wide)
  let step = ui.step(id)
  if step != 0: result = unit(floor(at * 10 + 0.5 + float32(step)) / 10)
  let to = x + wide * result
  if result < 1: ui.canvas.line(vec2(to, y), vec2(x + wide, y), Shade.fade(0.45), 0.5 * u)
  if result > 0.02: ui.canvas.stroke(vec2(x, y), vec2(to, y), 1.3 * u, Paper, 47, 0.4)
  ui.canvas.disc(vec2(to, y), (2 + 0.6 * ui.lights(id)) * u, Paper)

func isInside(c: char): bool = (uint8(c) and 0xC0'u8) == 0x80'u8
  ## Bytes 10xxxxxx continue a letter.

func letters(text: string): int =
  result = 0
  for c in text:
    if not c.isInside: inc result

proc nameField*(ui: var Ui; name: string; x, y, wide: float32) =
  ## Asks for the new name once Enter is pressed or something else clicked.
  let u = ui.u
  let box = rect(x - 2 * u, y - 4 * u, wide, 8 * u)
  let isNew = ui.touch(Name, box)
  if ui.editing == Name:
    for c in ui.input.typed:
      if letters(ui.edited) < MaxName or c.isInside: add ui.edited, c
    var isDone = ui.input.down and not ui.hovers(box)
    for i in 0..<ui.input.keys.len:
      let key = ui.input.keys.items[i]
      if key == Key.Backspace:
        var stop = len(ui.edited) - 1
        while stop > 0 and ui.edited[stop].isInside: dec stop
        shrink ui.edited, max(stop, 0)
      elif key == Key.Return: isDone = true
      elif key == Key.Escape:
        ui.edited = name
        isDone = true
    if isDone:
      if ui.edited != name: add ui.answer.asks, Ask(kind: Rename, name: ui.edited)
      ui.editing = Nothing
  elif isNew:
    ui.editing = Name
    ui.edited = name
  let isOpen = ui.editing == Name
  let text = if isOpen: ui.edited else: name
  ui.canvas.text(text, x, y, Normal * u, Paper)
  ui.canvas.line(vec2(x, y + 3.2 * u), vec2(x + wide - 4 * u, y + 3.2 * u),
    if isOpen or ui.lights(Name) > 0.5: Paper else: Shade.fade(0.45), 0.5 * u)
  if isOpen and (ui.isCalm or ui.now - floor(ui.now) < 0.6):
    let long = ui.canvas.wide(text, Normal * u)
    ui.canvas.fill(rect(x + long + 0.6 * u, y - 2.2 * u, 0.5 * u, 4.4 * u), Paper)

proc closeField*(ui: var Ui) =
  ## When the page with it is gone.
  ui.editing = Nothing

func isEditing*(ui: Ui): bool = ui.editing != Nothing

# Paragraphs

proc wrapped(c: Canvas; text: string; size, room: float32; weight: Weight): seq[string] =
  result = @[]
  var first = 0
  var stop = 0                ## of the words that fit
  for i in 0..len(text):
    if i == len(text) or text[i] in {' ', '\n'}:
      if stop > first and c.wide(text.substr(first, i - 1), size, weight) > room:
        add result, text.substr(first, stop - 1)
        first = stop + 1
      stop = i
      if i == len(text) or text[i] == '\n':
        add result, text.substr(first, i - 1)
        first = i + 1

proc paragraph*(ui: var Ui; text: string; x, y, size, room: float32; color: Color;
    align = Align.Left; weight = Book): float32 {.discardable.} =
  ## Text on as many lines as it needs, `y` at its top. Returns its height.
  let i = ui.wrap
  inc ui.wrap
  if i == len(ui.wraps): add ui.wraps, Wrapped(lines: @[])
  if ui.wraps[i].text != text or ui.wraps[i].size != size or ui.wraps[i].room != room or
      ui.wraps[i].weight != weight:
    let lines = ui.canvas.wrapped(text, size, room, weight)
    ui.wraps[i] = Wrapped(text: text, size: size, room: room, weight: weight, lines: lines)
  let high = size * 1.4
  for n in 0..<len(ui.wraps[i].lines):
    ui.canvas.text(ui.wraps[i].lines[n], x, y + (float32(n) + 0.5) * high, size, color, align,
      weight)
  result = float32(len(ui.wraps[i].lines)) * high

func isInside*(s: Scene; m: Mark; room: float32): bool =
  not m.isBehind and m.at.x > room and m.at.y > room and m.at.x < s.width - room and
    m.at.y < s.height - room

func keyOf*(s: Scene; slot: Slot): string =
  case slot
  of Slot.Q: s.keys[Control.Q]
  of Slot.Space: s.keys[Control.Space]
  of Slot.R: s.keys[Control.R]
  of Basic: s.keys[Control.Attack]

func colorOf*(s: Scene; team: int8): Color =
  if team == NoTeam: Paper elif team == s.team: Ours else: Theirs

func nameAt*(s: Scene; seat: int): string =
  ## What the table calls the player in this seat.
  result = ""
  for i in 0..<len(s.rows):
    if int(s.rows[i].seat) == seat: result = s.rows[i].name

proc tip*(ui: var Ui; title, text: string; x, y, k: float32; above = true) =
  ## A painted panel with a few words about what is pointed at.
  let room = 270 * k
  let lines = 2 + int(ui.canvas.wide(text, Regular * k, Book) / room)
  let high = (float32(lines) * Regular * 1.4 + 44) * k
  let left = clamp(x, 12 * k, ui.canvas.width - room - 40 * k)
  let top = if above: y - high else: y
  ui.canvas.panel(rect(left, top, room + 28 * k, high), Night.fade(InMenus), k)
  ui.canvas.text(title, left + 14 * k, top + 24 * k, Loud * k, Paper, Left, Heavy)
  ui.paragraph(text, left + 14 * k, top + 40 * k, Regular * k, room, Paper)
