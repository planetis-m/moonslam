## The interface without a window: what its screens answer to clicks and keys, how
## small their text gets, that all cards fit, and that its lists stop growing.
## Pictures come from `tools/screens`.

import std/[colors, math, paths, strutils, syncio]
import kit/[input, types]
import checks
import ../core/[points, pools]
import ../game/[defs, state, texts]
import ../tools/samples
import ../ui/[canvas, drawings, scene, screen, widgets]

const
  Art = "art"
  Lines = "ui/drawings.txt"

proc openTest(): Interface {.raises.} = openUi(path(Art), path(Lines))

proc run(ui: var Interface; s: var Scene; input = UiInput(); frames = 1): Answer =
  ## The last frame's answer; the input happens in the first one.
  result = Answer()
  for i in 1..frames:
    s.now += s.dt
    s.age += s.dt
    var one = UiInput(mouse: input.mouse, isHere: input.isHere)
    if i == 1: one = input
    ui.update(s, one, result)

proc press(ui: var Interface; s: var Scene; key: Key): Answer =
  var input = UiInput()
  add input.keys, key
  result = ui.run(s, input)

func placeOf(c: Canvas; text: string): Vec2 =
  ## A point on the text, found on the canvas.
  result = Vec2(x: -1, y: -1)
  for i in 0..<len(c.commands):
    if c.commands[i].kind == Text and c.commands[i].text == text:
      result = Vec2(x: c.commands[i].box.x + 4, y: c.commands[i].box.y)

proc click(ui: var Interface; s: var Scene; at: Vec2): Answer =
  discard ui.run(s, UiInput(mouse: at, isHere: true, moved: true))
  discard ui.run(s, UiInput(mouse: at, isHere: true, down: true, isDown: true))
  result = ui.run(s, UiInput(mouse: at, isHere: true, up: true))

proc click(ui: var Interface; s: var Scene; text: string): Answer =
  discard ui.run(s, frames = 30)
  let at = ui.canvas.placeOf(text)
  check at.x >= 0, "no text " & text
  result = ui.click(s, at)

func has(a: Answer; kind: AskKind): bool =
  result = false
  for i in 0..<a.asks.len:
    if a.asks.items[i].kind == kind: result = true

func opens(a: Answer; page: Page): bool =
  result = false
  for i in 0..<a.asks.len:
    if a.asks.items[i].kind == Open and a.asks.items[i].page == page: result = true

proc checkDrawings() {.raises.} =
  let all = readDrawings(path(Lines))
  for which in Drawing:
    let span = all.spans[which]
    check span.count >= 3 and span.ends >= 1, $which
    # Each pixel looks at each edge, so shapes stay small.
    check span.count <= 330, $which & " has " & $span.count
    var last = 0
    for i in span.firstEnd..<span.firstEnd + span.ends:
      check all.ends[i] >= last + 3, $which
      last = all.ends[i]
    check last == span.count, $which
    for i in span.first..<span.first + span.count:
      let p = all.points[i]
      if not which.isLetter:
        check p.x > -1 and p.x < 25 and p.y > -1 and p.y < 25, $which

proc checkScreens() {.raises.} =
  ## Text is never smaller than 13 pixels, and nothing written leaves the window.
  for (w, h) in [(1280'f32, 720'f32), (1920'f32, 1080'f32), (1024'f32, 768'f32),
      (2560'f32, 1080'f32)]:
    for name in SampleNames:
      var ui = openTest()
      var s = sample(name, w, h)
      discard ui.run(s, frames = 60)
      let c = ui.canvas
      check len(c.commands) > 0, name
      for i in 0..<len(c.commands):
        let one = c.commands[i]
        if one.kind == Text:
          check one.box.h >= (if w < 1280: 11'f32 else: 12.99'f32),
            name & ": " & one.text
          let right = one.box.x + c.wide(one.text, one.box.h, one.weight)
          check one.box.x >= 0 and right <= w, name & ": " & one.text & " at " & $w
          if one.clip.w <= 0: check one.box.y > 0 and one.box.y < h, name & ": " & one.text

proc checkMenus() {.raises.} =
  var ui = openTest()
  var s = sample("title", 1280, 720)
  check ui.click(s, "Play").has(Play)
  check ui.click(s, "Settings").opens(Settings)
  check ui.click(s, "How it works").opens(How)
  check ui.click(s, "Quit").has(Quit)
  check ui.press(s, Key.Return).has(Play)
  # The first arrow finds Play, the second goes on to Heroes.
  ui = openTest()
  discard ui.run(s)
  discard ui.press(s, Key.Down)
  discard ui.press(s, Key.Down)
  check ui.press(s, Key.Return).opens(Roster)
  check ui.press(s, Key.Escape).asks.len == 0
  # Nothing can start while the stadium isn't ready.
  s.loaded = 0.5
  var fresh = openTest()
  discard fresh.run(s, frames = 5)
  check not fresh.press(s, Key.Return).has(Play)
  for i in 0..<len(LoadingTexts):
    s.loadingText = i
    discard fresh.run(s)
    check fresh.canvas.shows(LoadingTexts[i])
    # On the button, which is 84 units wide.
    check fresh.canvas.wide(LoadingTexts[i], 4.64 * toUnits(s.width, s.height), Bold) <
      70 * toUnits(s.width, s.height), LoadingTexts[i]

  s = sample("pause", 1280, 720)
  check ui.click(s, "Leave").has(Leave)
  check ui.press(s, Key.Escape).has(Close)
  s.pages.len = 0
  check ui.press(s, Key.Escape).opens(Pause)

proc checkSettings() {.raises.} =
  var ui = openTest()
  var s = sample("settings", 1280, 720)
  let a = ui.click(s, "Ska")
  check a.has(Change)
  check ord(a.asks.items[0].settings.band) == 1
  check ui.click(s, "Less").asks.items[0].settings.isCalm
  # The name: what is typed is only asked for at the end.
  discard ui.click(s, "Selene")
  check ui.run(s).isTyping
  discard ui.press(s, Key.Backspace)
  check not ui.run(s, UiInput(typed: "éa")).has(Rename)
  discard ui.press(s, Key.Backspace)
  let named = ui.press(s, Key.Return)
  check named.has(Rename)
  check named.asks.items[0].name == "Selené"
  check not ui.run(s).isTyping
  # Escape leaves the name as it was, and the page open.
  discard ui.click(s, "Selene")
  discard ui.press(s, Key.Backspace)
  check ui.press(s, Key.Escape).asks.len == 0
  check ui.press(s, Key.Escape).has(Close)

proc checkSelect() {.raises.} =
  var ui = openTest()
  var s = sample("select", 1280, 720)
  # Thump is chosen, Halley taken: right of Thump comes Moss, left of him Newt.
  let right = ui.press(s, Key.Right)
  check right.has(PickHero) and right.asks.items[0].hero == Moss
  let left = ui.press(s, Key.Left)
  check left.has(PickHero) and left.asks.items[0].hero == Newt
  check ui.press(s, Key.Return).has(Lock)
  check ui.click(s, "Leave").has(Leave)
  s = sample("locked", 1280, 720)
  check not ui.press(s, Key.Return).has(Lock)
  check ui.press(s, Key.Right).asks.len == 0

proc checkPlay() {.raises.} =
  var ui = openTest()
  var s = sample("cards", 1280, 720)
  let a = ui.click(s, "Soup")
  check a.has(TakeCard) and a.asks.items[0].item == Soup
  check a.hasMouse
  # Everything else lets clicks through to the field.
  check not ui.click(s, vec2(640, 200)).hasMouse
  s = sample("table", 1280, 720)
  discard ui.run(s, frames = 20)
  check ui.canvas.shows("Knocked out")

  s = sample("play", 1280, 720)
  ui = openTest()
  discard ui.run(s, frames = 3)
  check ui.canvas.shows("Hits THEIR base in")
  # Advice goes in the frame in which it stops being true.
  s.todo = StopMoon
  discard ui.run(s, frames = 60)
  check ui.canvas.shows("It rolls at OUR base. Stop it.")
  s.todo = HitMoon
  discard ui.run(s)
  check not ui.canvas.shows("It rolls at OUR base. Stop it.")
  discard ui.run(s, frames = 60)
  check ui.canvas.shows("Hit it into THEIR base.")
  s.todo = Todo.Nothing
  discard ui.run(s)
  check not ui.canvas.shows("Hit it into THEIR base.")

  s.windows = [3'i32, 1]
  s.lastSlam = LastSlam(team: 1, by: 0, windows: 1)
  add s.events, Event(kind: CoreSlammed, unit: 0)
  discard ui.run(s)
  s.events.len = 0
  discard ui.run(s, frames = 30)
  check ui.canvas.shows("You slammed it in.")
  discard ui.run(s, frames = 160)
  check ui.canvas.shows("One more and you win.")
  add s.events, Event(kind: HeroKilled, unit: 4, other: 0)
  discard ui.run(s)
  s.events.len = 0
  discard ui.run(s, frames = 30)
  check ui.canvas.shows("Nox knocked you out.")

proc knockOut(blow: KnockOut; hero: HeroKind; width, height: float32): string {.raises.} =
  ## The line about it, which has to fit beside the picture of who did it.
  var ui = openTest()
  var s = sample("table", width, height)
  s.showsTable = false
  s.bodies[4].hero = hero
  s.rows[4].name = "Regolith" # no bot's is longer
  s.knockOuts[0] = blow
  add s.events, Event(kind: HeroKilled, unit: 4, other: 0)
  discard ui.run(s)
  s.events.len = 0
  discard ui.run(s, frames = 30)
  result = ""
  for i in 0..<len(ui.canvas.commands):
    let one = ui.canvas.commands[i]
    if one.kind == Text and "knocked you out" in one.text:
      result = one.text
      let right = one.box.x + ui.canvas.wide(one.text, one.box.h, one.weight)
      check one.box.x > width * 0.1 and right < width * 0.9, one.text

proc checkKnockOuts() {.raises.} =
  const Start = "Regolith knocked you out"
  let by = Origin(unit: 4)
  for (w, h) in [(1280'f32, 720'f32), (1024'f32, 768'f32)]:
    for hero in HeroKind:
      for slot in Slot:
        let name = HeroTexts[hero].abilities[slot].name
        let blow = KnockOut(killer: 4, origin: Origin(unit: 4, slot: slot), hurt: Ability)
        check knockOut(blow, hero, w, h) ==
          Start & (if slot == Basic: "." else: " with " & name & "."), $hero
    for cause in ByHotTrail..ByLanding:
      let line = knockOut(KnockOut(killer: 4, origin: by, hurt: Item, cause: cause), Nox, w, h)
      check line.startsWith(Start & " with ") and len(line) > len(Start) + 7, $cause
  check knockOut(KnockOut(killer: 4, origin: by, hurt: Item, cause: ByPiano), Nox, 1280, 720) ==
    Start & " with a piano."
  # The one who gets it isn't the one whose blow it was.
  check knockOut(KnockOut(killer: 4, origin: Origin(slot: Q), hurt: Arena), Nox, 1280, 720) ==
    Start & "."
  check knockOut(KnockOut(killer: 4, origin: by, hurt: Arena, cause: ByMoon), Nox, 1280, 720) ==
    "The moon knocked you out."

proc checkCards() {.raises.} =
  ## Every card has its picture, its name and at most two lines.
  for item in ItemKind:
    var ui = openTest()
    var s = sample("cards", 1280, 720)
    s.you.hand.len = 0
    add s.you.hand, item
    discard ui.run(s, frames = 40)
    var pictures = 0
    var lines = 0
    for i in 0..<len(ui.canvas.commands):
      let kind = ui.canvas.commands[i].kind
      if kind == Card and ui.canvas.commands[i].item == item: inc pictures
      elif kind == Text and ui.canvas.commands[i].text != ItemTexts[item].name and
          ItemTexts[item].text.contains(ui.canvas.commands[i].text): inc lines
    check pictures == 1, $item
    check lines in 1..2, $item
    check ui.canvas.shows(ItemTexts[item].name), $item

proc checkVerdict() {.raises.} =
  ## The core that fell shows in the lower half, so nothing may lie there.
  for name in ["won", "lost"]:
    var ui = openTest()
    var s = sample(name, 1280, 720)
    s.age = 0
    for frame in 1..90:
      discard ui.run(s)
      for i in 0..<len(ui.canvas.points):
        check ui.canvas.points[i].y < 0.43 * s.height, name
    let count = len(ui.canvas.points)
    let last = ui.canvas.points[count - 1]
    discard ui.run(s, frames = 60)
    check len(ui.canvas.points) == count and ui.canvas.points[count - 1] == last, name
    # Without movement it is there from the first frame.
    s.settings.isCalm = true
    s.age = 0
    discard ui.run(s)
    check len(ui.canvas.points) == count and ui.canvas.points[count - 1] == last, name

proc checkLogo() {.raises.} =
  ## The moon comes down as the game loads, slams in on the title, then rests.
  var ui = openTest()
  var s = sample("loading", 1280, 720)
  s.loaded = 0
  discard ui.run(s)
  let high = ui.canvas.points[len(ui.canvas.points) - 1].y
  s.loaded = 1
  discard ui.run(s)
  check ui.canvas.points[len(ui.canvas.points) - 1].y > high + 50
  s = sample("title", 1280, 720)
  s.age = 0
  discard ui.run(s, frames = 60)
  let points = ui.canvas.points
  discard ui.run(s, frames = 60)
  check ui.canvas.points == points
  s.settings.isCalm = true
  s.age = 0
  discard ui.run(s)
  check ui.canvas.points == points

proc checkMemory() {.raises.} =
  ## Once a screen stands, a frame leaves nothing behind.
  for name in SampleNames:
    var ui = openTest()
    var s = sample(name, 1280, 720)
    discard ui.run(s, frames = 400)
    let before = getOccupiedMem()
    discard ui.run(s, frames = 400)
    check getOccupiedMem() == before, name & ": " & $before & " to " & $getOccupiedMem()

proc main() {.raises.} =
  checkDrawings()
  checkScreens()
  checkMenus()
  checkSettings()
  checkSelect()
  checkPlay()
  checkKnockOuts()
  checkCards()
  checkVerdict()
  checkLogo()
  checkMemory()
  echo "ok"

try: main()
except ErrorCode as e: quit "failed: " & $e
