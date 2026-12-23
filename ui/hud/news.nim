## One line at a time under the strip: who slammed the moon, who was knocked
## out, shots off the walls, and what a new player should do next. Also the
## moon's own remarks, and the key to press beside the player's hero.

import std/math
import kit/types
import ../../game/[defs, state, texts]
import ../../sound/names
import ../widgets

type
  Line = object
    text: string
    hero: HeroKind
    hasHero: bool
    bounces: int32            ## a shot's; its way is drawn instead of a face
    color: Color
    long: float32

  Why {.pure.} = enum
    ## What the moon has to say something about.
    Siren, Hits, Ignored, Post, Slammed, Dawn, Rope, Own

  News* = object
    now, next: Line
    age: float32
    hasNow, hasNext: bool
    # What to do
    todo: Todo
    todoAge: float32
    # The moon
    says: string
    saysAge, saysLong, quiet: float32
    later: Why
    laterIn: float32
    used: array[Why, int]
    kicks, turns, slams: int
    kickedAt, touchedAt: float32
    # The key
    lesson: Lesson
    lessonAge: float32
    at: Vec2

const
  Stays: float32 = 2.5
  Told: array[Todo, string] = ["", "Hit the moon to wake it.", "Hit it into THEIR base.",
    "It rolls at OUR base. Stop it.", "Beat the crab.", "They have the crab. Beat it back.",
    "The moon falls here. Be ready."]
  Things: array[Cause, string] = ["", "", "a hot trail", "a piano", "an eviction notice",
    "a cactus vest", "rocket skates", "a hard landing"]
  Banks = ["Double bank", "Triple bank", "Quadruple bank"]
  Remarks: array[Why, array[3, string]] = [
    ["Oh no. Not again.", "I was asleep.", "Is it that time already?"],
    ["I’m a moon, not a ball.", "I have a bad back, you know.", ""],
    ["Nobody? Fine.", "", ""],
    ["My nose.", "", ""],
    ["I’m not paying for that.", "That was my good side.", ""],
    ["Up again. Wonderful.", "Not the rope again.", ""],
    ["Left. Now right. Make up your minds.", "I can hear the rope, you know.", ""],
    ["Sorry. That was me.", "", ""]]

proc reset*(n: var News) = n = News(quiet: 9)

proc tell(n: var News; line: sink Line) =
  n.now = line
  n.hasNow = true
  n.hasNext = false
  n.age = 0

func who(s: Scene; seat: int): string =
  if seat == int(s.me): "You" else: s.nameAt(seat)

func lineOf(s: Scene; seat: int; text: string): Line =
  let b = s.bodies[seat]
  result = Line(text: text, hero: b.hero, hasHero: true, long: Stays,
    color: if b.team == s.team: Ours else: Theirs)

func meansOf(s: Scene; blow: KnockOut): string =
  ## What it was done with: an item or an ability. A plain hit has no name, nor
  ## has it when somebody else struck last than who gets it.
  if blow.origin.unit != blow.killer: ""
  elif Things[blow.cause].len > 0: Things[blow.cause]
  elif blow.hurt == Ability:
    HeroTexts[s.bodies[int(blow.killer)].hero].abilities[blow.origin.slot].name
  else: ""

func missing(ours, theirs: int32; isOurs: bool): string =
  ## After a slam: how many more it takes. `isOurs` if our core was hit.
  let left = if isOurs: ours else: theirs
  if left < 1: result = ""
  elif ours == 1 and theirs == 1: result = "The next slam wins."
  else:
    result = (if left == 1: "One" else: "Two") & " more and " &
      (if isOurs: "they" else: "you") & " win."

proc later(n: var News; why: Why; seconds: float32) =
  n.later = why
  n.laterIn = seconds

proc say(n: var News; ui: var Ui; s: Scene; why: Why) =
  # Not in the guided match, and not until the game has had a slam.
  if not s.isGuided and n.slams > 0 and n.quiet > 7:
    var count = 0
    for line in Remarks[why]:
      if line.len > 0: inc count
    let text = Remarks[why][n.used[why] mod count]
    inc n.used[why]
    n.says = text
    n.saysAge = 0
    n.saysLong = 1.6 + float32(text.len) * 0.05
    ui.play(if text.len > 16: MoonTalkLong else: MoonTalk)

proc tellSlam(n: var News; s: Scene) =
  let slam = s.lastSlam
  let isOurs = slam.team == s.team
  var line = Line(text: "It rolled in.", long: Stays, color: s.colorOf(NoTeam))
  if slam.by != Nobody:
    let mine = s.me != Nobody and int(s.me) in slam.helpers
    if slam.isOwn: line = s.lineOf(int(slam.by), "Own goal.")
    elif mine and slam.by != s.me:
      line = s.lineOf(int(s.me), "You and " & s.nameAt(int(slam.by)) & " slammed it in.")
    else: line = s.lineOf(int(slam.by), s.who(int(slam.by)) & " slammed it in.")
  n.tell line
  let more = missing(s.windows[0], s.windows[1], isOurs)
  if more.len > 0:
    n.next = Line(text: more, long: Stays, color: if isOurs: Theirs else: Ours)
    n.hasNext = true

proc hear*(n: var News; ui: var Ui; s: Scene; e: Event) =
  let me = int8(s.me)
  case e.kind
  of CoreSlammed:
    n.tellSlam s
    if s.lastSlam.isOwn: n.later(Own, 4)
    elif n.slams mod 2 == 1: n.later(Dawn, 5)
    else: n.later(Slammed, 4)
    inc n.slams
  of HeroKilled:
    if me >= 0 and e.other == me:
      let blow = s.knockOuts[int(e.other)]
      if blow.cause == ByMoon or e.unit < 0 or e.unit == me:
        n.tell s.lineOf(int(me), if blow.cause == ByMoon: "The moon knocked you out."
          else: "You are knocked out.")
      else:
        let means = s.meansOf(blow)
        n.tell s.lineOf(int(e.unit), s.nameAt(int(e.unit)) & " knocked you out" &
          (if means.len > 0: " with " & means else: "") & ".")
    elif me >= 0 and e.unit == me:
      n.tell s.lineOf(int(e.other), "You knocked out " & s.nameAt(int(e.other)) & ".")
  of ShotBanked:
    if me >= 0 and (e.unit == me or e.other == me) and (e.count >= 2 or OffMoon in e.marks):
      let team = if e.unit >= 0: s.bodies[int(e.unit)].team else: NoTeam
      n.tell Line(text: if OffMoon in e.marks: "Off the moon" else:
        Banks[clamp(int(e.count) - 2, 0, 2)], bounces: clamp(int32(e.count), 1, 4),
        color: s.colorOf(team), long: 1.6)
  of MoonSoon: n.later(Siren, 1.2)
  of CrabsTurned: n.turns = 0
  of RopeTaken:
    inc n.turns
    if n.turns == 2: n.later(Rope, 1)
  of PostRung: n.say(ui, s, Post)
  of MoonHit:
    n.touchedAt = ui.now
    if ui.now - n.kickedAt > 5: n.kicks = 0
    if n.kicks == 0: n.kickedAt = ui.now
    inc n.kicks
    if n.kicks == 5: n.say(ui, s, Hits)
  else: discard

proc bank(c: var Canvas; x, y, k: float32; bounces: int32; share: float32) =
  ## The way of the shot from wall to wall, drawn as it went.
  let far = unit(share) * float32(bounces + 1)
  for i in 0..int(bounces):
    let part = unit(far - float32(i))
    if part > 0:
      let a = vec2(x + float32(i) * 11 * k, y + (if i mod 2 == 0: 8 * k else: -8 * k))
      let b = vec2(x + float32(i + 1) * 11 * k, y + (if i mod 2 == 0: -8 * k else: 8 * k))
      c.line(a, a + (b - a) * part, Paper, 3 * k)

proc drawLine(ui: var Ui; line: Line; age, left, top: float32) =
  let k = ui.k
  let size = Loud * k
  let long = ui.canvas.wide(line.text, size, Bold)
  let before = if line.hasHero: 44 * k elif line.bounces > 0: (float32(line.bounces) * 11 + 27) * k
    else: 0'f32
  let come = if ui.isCalm: 1'f32 else: easeOut(age / NewsIn)
  let x = ui.canvas.width / 2 - (long + before) / 2
  let y = top + 26 * k
  let a = vec2(x - 16 * k, y)
  ui.canvas.opacity = unit(left / NewsOut)
  ui.canvas.stroke(a, vec2(a.x + (long + before + 34 * k) * max(come, 0.1), y), 42 * k,
    Night.fade(0.92), 61, 0.7)
  if come > 0.9:
    let under = y + 15 * k
    ui.canvas.stroke(vec2(x + before, under), vec2(x + before + long * unit(age / 0.25), under),
      4 * k, line.color, 67, 0.9)
    if line.hasHero: ui.canvas.faceDisc(line.hero, vec2(x + 16 * k, y), 16 * k, line.color, 2.4 * k)
    elif line.bounces > 0: ui.canvas.bank(x, y, k, line.bounces, age / 0.3)
    ui.canvas.text(line.text, x + before, y - 2 * k, size, Paper, Left, Bold)
  ui.canvas.opacity = 1

proc drawRemark(n: var News; ui: var Ui; s: Scene; top: float32) =
  ## Under the moon's face on the strip.
  let k = ui.k
  if n.saysAge < n.saysLong and n.says.len > 0:
    let size = Regular * k
    let long = ui.canvas.wide(n.says, size, Bold)
    let x = ui.canvas.width / 2 + clamp(s.ball.track, -1, 1) * 126 * k
    let y = top + 24 * k
    let box = rect(x - long / 2 - 12 * k, y - 15 * k, long + 24 * k, 30 * k)
    ui.canvas.opacity = min(unit(n.saysAge / 0.08), unit((n.saysLong - n.saysAge) / NewsOut))
    ui.canvas.polygon([vec2(x - 9 * k, box.y + k), vec2(x, box.y - 13 * k),
      vec2(x + 9 * k, box.y + k)], Pen)
    ui.canvas.fill(rect(box.x - 2 * k, box.y - 2 * k, box.w + 4 * k, box.h + 4 * k), Pen)
    ui.canvas.fill(box, Paper)
    ui.canvas.polygon([vec2(x - 6 * k, box.y + k), vec2(x, box.y - 8.5 * k),
      vec2(x + 6 * k, box.y + k)], Paper)
    ui.canvas.text(n.says, x, y, size, Pen, Center, Bold)
    ui.canvas.opacity = 1

func lessonKey(s: Scene; lesson: Lesson): string =
  case lesson
  of Nothing, Walk, Land, TakeCard: ""
  of Hit: s.keys[Control.Attack]
  of UseQ: s.keys[Control.Q]
  of UseR: s.keys[Control.R]
  of Kick, JumpOff, JumpOnMoon, UseSpace: s.keys[Control.Space]

const
  Shorts: array[HeroKind, array[Slot, string]] = [
    ["", "bouncing shot", "ride your shot", "fast shots"],
    ["", "send a shockwave", "jump on them", "send them flying"],
    ["", "heal or trap", "slide and shove", "grow a wall"],
    ["", "drill under them", "go underground", "drag one across"],
    ["", "kick your ball", "ride your ball", "set it on fire"],
    ["", "send a satellite", "jump over walls", "drop satellites"],
    ["", "throw a blade", "leap on them", "make it dark"],
    ["", "throw a shard", "swap places", "flip the floor"],
    ["", "roll an apple", "float over all", "lift them up"]]

func lessonText(s: Scene; lesson: Lesson): string =
  let hero = s.bodies[int(s.me)].hero
  case lesson
  of Nothing: ""
  of Kick: "kick it"
  of JumpOff: "jump off"
  of JumpOnMoon: "jump on the moon"
  of Hit: "hold to hit"
  of Walk: "walk"
  of UseQ: Shorts[hero][Slot.Q]
  of UseSpace: Shorts[hero][Slot.Space]
  of UseR: Shorts[hero][Slot.R]
  of Land: "Click where to land"
  of TakeCard: "Take one"

proc drawLesson(n: var News; ui: var Ui; s: Scene) =
  let k = ui.k
  if s.lesson != n.lesson:
    n.lesson = s.lesson
    n.lessonAge = 0
    n.at = vec2(-1, 0)
  else: n.lessonAge += ui.dt
  if n.lesson != Nothing and s.me != Nobody:
    let text = s.lessonText(n.lesson)
    let isWalk = n.lesson == Walk and s.settings.scheme == Keyboard
    let key = s.lessonKey(n.lesson)
    # What has no key is done with the mouse.
    let isMouse = key.len == 0 and (n.lesson == Hit or (n.lesson == Walk and not isWalk))
    let size = Regular * k
    let cap = if key.len > 0: max(26 * k, ui.canvas.wide(key, size, Bold) + 15 * k) + 9 * k
      elif isMouse: 18 * size / Tiny + 9 * k elif isWalk: 119 * k else: 0'f32
    let long = cap + ui.canvas.wide(text, size, Bold)
    var to = vec2(ui.canvas.width / 2 - long / 2, ui.canvas.height * 0.62)
    if n.lesson == TakeCard: to.y = ui.canvas.height - 400 * k
    elif n.lesson == Land:
      if s.you.hasLand and s.isInside(s.you.land, 90 * k):
        # Below the mark, which has its own words above it.
        to = vec2(s.you.land.at.x - long / 2, s.you.land.at.y + 52 * k)
    elif not s.bodies[int(s.me)].foot.isBehind:
      let foot = s.bodies[int(s.me)].foot.at
      let head = s.bodies[int(s.me)].top.at
      to = vec2(foot.x + 58 * k, (foot.y + head.y) / 2)
      if to.x + long > ui.canvas.width - 20 * k: to.x = foot.x - 58 * k - long
    if n.at.x < 0 or ui.isCalm or n.lesson == Land: n.at = to
    else:
      n.at.x.follow(to.x, 18, ui.dt)
      n.at.y.follow(to.y, 18, ui.dt)
    let come = if ui.isCalm: 1'f32 else: easeOut(n.lessonAge / NewsIn)
    var x = n.at.x
    let y = n.at.y
    ui.canvas.stroke(vec2(x - 12 * k, y), vec2(x - 12 * k + (long + 26 * k) * max(come, 0.1), y),
      34 * k, Night.fade(InPlay), 71, 0.5)
    if come > 0.9:
      if isWalk:
        for control in [Control.Up, Control.Left, Control.Down, Control.Right]:
          ui.canvas.key(s.keys[control], x, y, size, Paper)
          x += 28 * k
        x += 7 * k
      elif isMouse:
        ui.canvas.mouse(x, y, size, Paper, isRight = n.lesson == Walk)
        x += cap
      elif key.len > 0:
        ui.canvas.key(key, x, y, size, Paper)
        x += cap
      ui.canvas.text(text, x, y, size, Paper, Left, Bold)

proc stepTodo(n: var News; s: Scene; dt: float32) =
  ## The old one goes at once: it isn't true any more.
  if n.todo != s.todo:
    n.todo = s.todo
    n.todoAge = 0
  n.todoAge += dt

proc draw*(n: var News; ui: var Ui; s: Scene; top: float32) =
  let dt = ui.dt
  n.stepTodo(s, dt)
  if n.hasNow:
    n.age += dt
    if n.age > n.now.long:
      n.hasNow = n.hasNext
      if n.hasNext: n.now = n.next
      n.hasNext = false
      n.age = 0
  n.saysAge += dt
  if n.saysAge > n.saysLong: n.quiet += dt
  else: n.quiet = 0
  if n.laterIn > 0:
    n.laterIn -= dt
    if n.laterIn <= 0: n.say(ui, s, n.later)
  if s.ball.phase != Play or s.ball.isFed: n.touchedAt = ui.now
  elif ui.now - n.touchedAt > 11 and s.ball.left > 12:
    n.touchedAt = ui.now + 14
    n.say(ui, s, Ignored)
  let isBusy = s.you.where == Sky and s.you.hand.len > 0
  if n.hasNow: ui.drawLine(n.now, n.age, n.now.long - n.age, top)
  elif n.todo != Nothing and n.todoAge > 0.4 and not isBusy:
    ui.drawLine(Line(text: Told[n.todo], color: Paper), n.todoAge - 0.4, 1, top)
  else: n.drawRemark(ui, s, top)
  n.drawLesson(ui, s)

proc drawInset*(ui: var Ui; s: Scene) =
  ## The frame around the small picture of a core, which the renderer draws.
  if s.corner.w > 0:
    let k = ui.k
    let c = s.corner
    let isOurs = s.ball.goal == s.team or (s.ball.goal == NoTeam and s.ball.track < 0)
    ui.canvas.frame(rect(c.x - 3 * k, c.y - 3 * k, c.w + 6 * k, c.h + 6 * k), Night, 3 * k)
    let y = min(c.y + c.h + 5 * k, ui.canvas.height - 15 * k)
    ui.canvas.stroke(vec2(c.x + 2 * k, y), vec2(c.x + c.w * 0.62, y), 26 * k, Night, 73, 0.5)
    ui.canvas.text(if isOurs: "OUR base" else: "THEIR base", c.x + 12 * k, y, Tiny * k,
      if isOurs: Ours else: Theirs, Left, Bold)
