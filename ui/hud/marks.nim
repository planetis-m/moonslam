## What lies over the field: bars above heads, rising numbers, arrows at the
## window's edge, and the place to land on.

import std/math
import kit/types
import ../../game/[defs, state]
import ../widgets

type
  Number = object
    ## Damage or healing, rising from where it was done.
    at: Point
    h, age, side: float32
    amount: float32
    other: MaybeUnit
    color: Color

  Marks* = object
    numbers: array[24, Number] ## those with `amount` 0 are free
    next: int
    late: array[MaxHeroes, float32] ## health shares that trail behind the real ones
    lift: array[MaxHeroes, float32] ## how far bars have moved up to make room
    crabLate: float32

const
  Life: float32 = 0.95
  Joined: float32 = 0.22      ## seconds in which hits on one target add up
  BarWide: float32 = 84
  BarHigh: float32 = 11
  Edge: float32 = 42          ## of the arrows' middles from the window's edge
  Soon: float32 = 1.6         ## when a danger outside the window is shown

proc reset*(m: var Marks) = m = Marks()

# Rising numbers

proc rise(m: var Marks; e: Event; color: Color) =
  var i = -1
  for n in 0..<len(m.numbers):
    if m.numbers[n].amount > 0 and m.numbers[n].other == e.other and m.numbers[n].age < Joined and
        uint32(m.numbers[n].color) == uint32(color): i = n
  if i >= 0:
    m.numbers[i].amount += e.amount
  else:
    m.numbers[m.next] = Number(at: e.at, h: 3.4, amount: e.amount, other: e.other, color: color,
      side: float32(m.next mod 3 - 1))
    m.next = (m.next + 1) mod len(m.numbers)

proc hear*(m: var Marks; s: Scene; e: Event) =
  if s.me != Nobody and e.amount >= 1:
    if e.kind == UnitHit:
      if e.other == int8(s.me): m.rise(e, Theirs)
      elif e.unit == int8(s.me): m.rise(e, Paper)
    elif e.kind == Healed:
      if e.other == int8(s.me) or e.unit == int8(s.me): m.rise(e, HealGreen)

proc drawNumbers(m: var Marks; ui: var Ui; s: Scene) =
  let k = ui.k
  for i in 0..<len(m.numbers):
    if m.numbers[i].amount > 0:
      m.numbers[i].age += ui.dt
      let n = m.numbers[i]
      let mark = s.lens.through(n.at, n.h)
      if n.age > Life: m.numbers[i].amount = 0
      elif not mark.isBehind:
        let up = (if ui.isCalm: 10'f32 else: 46 * easeOut(n.age / Life)) * k
        let size = (if n.amount >= 120: 24'f32 elif n.amount >= 50: 20'f32 else: 16'f32) * k *
          (if ui.isCalm: 1'f32 else: stamp(n.age, 1.3))
        let x = mark.at.x + n.side * 16 * k
        let y = mark.at.y - up
        let whole = int(n.amount + 0.5)
        ui.canvas.opacity = unit((Life - n.age) / 0.25)
        let far = 2.1 * k
        for way in 0..3:
          let dx = if way < 2: far else: -far
          let dy = if way mod 2 == 0: far else: -far
          ui.canvas.number(whole, x + dx, y + dy, size, Night, Center)
        ui.canvas.number(whole, x, y, size, n.color, Center)
  ui.canvas.opacity = 1

# Bars

func shareOf(hp, most: float32): float32 = (if most > 0: unit(hp / most) else: 0)

proc drawBodies(m: var Marks; ui: var Ui; s: Scene) =
  let k = ui.k
  var taken = List[MaxHeroes, Rect]()
  for turn in 0..MaxHeroes:
    # The player's own bar comes first and stays where it is.
    let seat = if turn == 0: int(s.me) else: turn - 1
    let isMine = turn == 0
    if seat >= 0 and seat < MaxHeroes and (isMine or seat != int(s.me)):
      let b = s.bodies[seat]
      let share = shareOf(b.hp, b.maxHp)
      if b.isSeen and b.outFor <= 0 and b.where != Sky and not b.top.isBehind:
        if m.late[seat] < share or ui.isCalm: m.late[seat] = share
        else: m.late[seat].follow(share, 5, ui.dt)
        let high = (if isMine: 13'f32 else: BarHigh) * k
        let wide = BarWide * k
        let x = b.top.at.x - wide / 2
        let low = b.top.at.y - 12 * k - high
        var y = low
        for i in 0..<taken.len:
          let other = taken.items[i]
          if abs(other.x - x) < wide + 10 * k and abs(other.y - y) < high + 7 * k:
            y = other.y - high - 7 * k
        if ui.isCalm: m.lift[seat] = low - y
        else: m.lift[seat].follow(low - y, 16, ui.dt)
        y = low - m.lift[seat]
        add taken, rect(x, y, wide, high)
        let isTheirs = b.team != s.team
        ui.canvas.bar(x, y, wide, high, share, m.late[seat], shareOf(b.shield, b.maxHp),
          if isMine: Paper elif isTheirs: Theirs else: Ours, k, isTheirs)
        if b.isPointed and not isMine:
          let name = s.nameAt(seat)
          let long = ui.canvas.wide(name, Regular * k, Bold)
          ui.canvas.stroke(vec2(x + wide / 2 - long / 2 - 8 * k, y - 18 * k),
            vec2(x + wide / 2 + long / 2 + 8 * k, y - 18 * k), 25 * k, Night.fade(InPlay), 23)
          ui.canvas.text(name, x + wide / 2, y - 18 * k, Regular * k, Paper, Center, Bold)
      else: m.late[seat] = share

proc drawThings(m: var Marks; ui: var Ui; s: Scene) =
  let k = ui.k
  for i in 0..<s.things.len:
    let one = s.things.items[i]
    if not one.top.isBehind and (one.isCopy or one.hp < one.maxHp):
      let wide = (if one.isCopy: BarWide else: 54'f32) * k
      let share = shareOf(one.hp, one.maxHp)
      ui.canvas.bar(one.top.at.x - wide / 2, one.top.at.y - 22 * k, wide,
        (if one.isCopy: BarHigh else: 8'f32) * k, share, share, 0,
        s.colorOf(one.team), k, one.team != s.team)
  if s.crab.isUp and s.crab.isAwake and not s.crab.top.isBehind:
    # Its health, with a tug of war below: what each team has done to it.
    let share = shareOf(s.crab.hp, s.crab.maxHp)
    if m.crabLate < share: m.crabLate = share
    else: m.crabLate.follow(share, 5, ui.dt)
    let wide = 128 * k
    let x = s.crab.top.at.x - wide / 2
    let y = s.crab.top.at.y - 26 * k
    let color = s.colorOf(s.crab.team)
    ui.canvas.bar(x, y, wide, 13 * k, share, m.crabLate, 0, color, k, color == Theirs)
    if s.crab.share[0] + s.crab.share[1] > 0:
      ui.canvas.fill(rect(x - 2 * k, y + 15 * k, wide + 4 * k, 7 * k), Night)
      ui.canvas.fill(rect(x, y + 16 * k, wide * unit(s.crab.share[0]), 4 * k), Ours)
      let theirs = wide * unit(s.crab.share[1])
      ui.canvas.fill(rect(x + wide - theirs, y + 16 * k, theirs, 4 * k), Theirs)

# Arrows

type
  Sign {.pure.} = enum
    Hero, Moon, Crab, Danger

proc arrow(ui: var Ui; s: Scene; m: Mark; sign: Sign; hero: HeroKind; color: Color;
    isTheirs: bool; taken: var List[16, Vec2]) =
  let k = ui.k
  let middle = vec2(s.width / 2, s.height / 2)
  let way = m.at - middle
  let long = max(1'f32, sqrt(way.x * way.x + way.y * way.y))
  let dir = way / long
  # The corner's keys and the strip stay free.
  let wide = middle.x - Edge * k
  let high = middle.y - Edge * k
  let far = min(wide / max(abs(dir.x), 1e-3'f32), high / max(abs(dir.y), 1e-3'f32))
  var at = middle + dir * far
  if at.y < 100 * k and abs(at.x - middle.x) < 290 * k: at.y = 100 * k
  if at.x < 320 * k and at.y > s.height - 215 * k:
    if at.x < Edge * k + 1: at.y = s.height - 215 * k
    else: at.x = 320 * k
  for tries in 0..5:
    for i in 0..<taken.len:
      let off = at - taken.items[i]
      if abs(off.x) < 46 * k and abs(off.y) < 46 * k:
        if at.x < Edge * k + 1 or at.x > s.width - Edge * k - 1:
          at.y = taken.items[i].y + (if off.y < 0: -46 * k else: 46 * k)
        else: at.x = taken.items[i].x + (if off.x < 0: -46 * k else: 46 * k)
  add taken, at
  let r = 16 * k
  let side = vec2(-dir.y, dir.x)
  let tip = at + dir * (r + 15 * k)
  let root = at + dir * (r - 1 * k)
  ui.canvas.polygon([tip + dir * (4 * k), root + side * (11 * k), root - side * (11 * k)], Night)
  ui.canvas.polygon([tip, root + side * (7 * k), root - side * (7 * k)], color)
  case sign
  of Hero:
    if isTheirs:
      ui.canvas.diamond(at, r * 1.62, Night)
      ui.canvas.diamond(at, r * 1.45, color)
    ui.canvas.faceDisc(hero, at, r, color, 2.4 * k)
  of Moon:
    ui.canvas.disc(at, r + 3 * k, Night)
    ui.canvas.face(Grumpy, at, r, Paper, Pen)
  of Crab:
    ui.canvas.disc(at, r + 3 * k, Night)
    ui.canvas.disc(at, r, color)
    ui.canvas.icon(Crab, at, r * 1.4, Pen)
  of Danger:
    ui.canvas.diamond(at, r * 1.4, Night)
    ui.canvas.diamond(at, r * 1.15, color)
    ui.canvas.fill(rect(at.x - 1.6 * k, at.y - 8 * k, 3.2 * k, 9.5 * k), Night)
    ui.canvas.fill(rect(at.x - 1.6 * k, at.y + 4 * k, 3.2 * k, 3.4 * k), Night)

proc drawArrows(ui: var Ui; s: Scene) =
  let room = 6 * ui.k
  var taken = List[16, Vec2]()
  if s.settings.edgeWarnings:
    for i in 0..<s.threats.len:
      let one = s.threats.items[i]
      if one.left < Soon and not s.isInside(one.at, room):
        ui.arrow(s, one.at, if one.kind == Moon: Moon else: Danger, Halley, Theirs,
          true, taken)
  if s.ball.phase == Play and not s.ball.isHidden and not s.isInside(s.ball.at, room):
    ui.arrow(s, s.ball.at, Moon, Halley, s.colorOf(s.ball.owner), false, taken)
  if s.crab.isUp and s.crab.isAwake and not s.isInside(s.crab.top, room):
    ui.arrow(s, s.crab.top, Crab, Halley, Paper, false, taken)
  for seat in 0..<MaxHeroes:
    let b = s.bodies[seat]
    if seat != int(s.me) and b.isSeen and b.where == Ground and b.outFor <= 0 and
        not s.isInside(b.top, room) and not s.isInside(b.foot, room):
      let isTheirs = b.team != s.team
      ui.arrow(s, b.foot, Hero, b.hero, s.colorOf(b.team), isTheirs, taken)

# From the sky

proc landing(ui: var Ui; at: Vec2; color: Color; width: float32) =
  ## Four pen strokes around the place, as seen on the floor.
  let k = ui.k
  for i in 0..3:
    let x: float32 = if i < 2: 1 else: -1
    let y: float32 = if i mod 2 == 0: 1 else: -1
    let a = vec2(at.x + x * 34 * k, at.y + y * 6 * k)
    let b = vec2(at.x + x * 12 * k, at.y + y * 19 * k)
    ui.canvas.line(a, b, Night, (width + 3) * k)
    ui.canvas.line(a, b, color, width * k)

proc drawLanding(ui: var Ui; s: Scene) =
  let k = ui.k
  if s.you.where == Sky and s.you.hand.len == 0:
    if not s.you.free.isBehind and not ui.answer.hasMouse: ui.landing(s.you.free.at, Paper, 2)
    if s.you.hasLand and not s.you.land.isBehind:
      let at = s.you.land.at
      ui.landing(at, Ours, 4)
      const Text = "You land here"
      let long = ui.canvas.wide(Text, Regular * k, Bold)
      let y = at.y - 42 * k
      ui.canvas.stroke(vec2(at.x - long / 2 - 10 * k, y), vec2(at.x + long / 2 + 10 * k, y),
        27 * k, Night.fade(InPlay), 25)
      ui.canvas.text(Text, at.x, y, Regular * k, Paper, Center, Bold)

proc draw*(m: var Marks; ui: var Ui; s: Scene) =
  m.drawThings(ui, s)
  m.drawBodies(ui, s)
  m.drawNumbers(ui, s)
  if s.you.where != Sky or s.isSpectator: drawArrows ui, s
  drawLanding ui, s
