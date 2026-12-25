## Effects by themselves, what threatens the player, and the camera.

import std/syncio
import ../[checks, field]
import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, moon, motion, spawn, state, step]
import ../../picture/[draw, effects, follow, seen]
import watch

proc ends(f: Fight; what: string) =
  ## Looks on until nothing is alive any more.
  var frames = 0
  while f.fx.lasting > 0:
    goQuietly f, 1
    inc frames
    check frames < 720, "doesn't end: " & what

proc startQuiet(): Fight =
  ## By day: the moon raises dust.
  result = newFight([Halley, Moss, Mira, Newt])
  result.w.moon = Moon(phase: Up, until: Never)
  result.w.units[MoonPlace].alive = false
  go result, 30
  check result.fx.lasting == 0, "it begins with nothing"
  result.w.events.len = 0

proc testEach() =
  ## Also when nobody knows who did it, to whom, or which way.
  let f = startQuiet()
  for fx in Fx:
    for (by, to) in [(Player, Rival), (Rival, Player), (Nobody, Nobody)]:
      for dir in [point(1, 0), Point()]:
        f.w.events.len = 0
        show f.w, fx, point(-3, 0), by = by, to = to, dir = dir, r = 4, amount = 1
        f.look
        if by == Player and fx != MiraTurn: check f.fx.lasting > 0, "shows nothing: " & $fx
        ends f, $fx

proc testHits() =
  ## A blow, a block, a heal, a fall and dawn each show and end.
  let f = startQuiet()
  for kind in [UnitHit, HitBlocked, Healed, HeroKilled, DawnBroke]:
    f.w.events.len = 0
    tell f.w, Event(kind: kind, unit: Player, other: Rival, at: f.w.units[Rival].p,
      dir: point(1, 0), amount: 200, hurt: Ability)
    f.look
    check f.fx.lasting > 0, "shows nothing: " & $kind
    ends f, $kind

proc shot(p, dir: Point; team: int8): Shot =
  Shot(kind: HalleyComet, origin: Origin(unit: if team == 0: Player + 1 else: Rival,
    slot: Q), team: team, p: p, dir: dir, speed: 26, range: BankRange, banks: true, r: 0.65)

proc warned(first, second: Shot): int =
  ## How many ways are drawn at the most.
  var f = newFight([Halley, Moss, Mira, Newt])
  put f.w, Player, point(-10, 0)
  shoot f.w, first
  shoot f.w, second
  result = 0
  for i in 0..<60:
    go f, 1
    result = max(result, f.fx.threats.ways.len)

proc testThreats() =
  let atMe = shot(point(2, 0), point(-1, 0), 1)
  let past = shot(point(2, 8), point(-1, 0), 1)
  let ours = shot(point(2, 0), point(-1, 0), 0)
  check warned(ours, ours) == 0, "it is a friend's"
  check warned(atMe, ours) == 1, "it hits"
  check warned(atMe, past) <= 2, "the other one hits at most after a bounce"
  var f = newFight([Thump, Moss, Thump, Newt])
  for i in 0..3:
    shoot f.w, shot(point(2 + float32(i) * 0.5, 0), point(-1, 0), 1)
  put f.w, Player, point(-10, 0)
  var most = 0
  for i in 0..<30:
    go f, 1
    most = max(most, f.fx.threats.ways.len)
  check most in 1..3, "of four only the two nearest are loud, a third fades"
  # The ring before a wave that nobody can walk around.
  f = newFight([Thump, Moss, Thump, Newt])
  wave f.w, Wave(kind: ThumpTour, origin: Origin(unit: Rival, slot: R), team: 1,
    p: point(14, 0), speed: 24, reach: 60, damage: 1)
  var hadRing = false
  for i in 0..<120:
    go f, 1
    for j in 0..<f.fx.threats.ways.len:
      if f.fx.threats.ways.items[j].isWave: hadRing = true
  check hadRing, "the ring closes in"
  check f.fx.threats.ways.len == 0, "and goes"

proc testFollow() =
  var f = newFight([Halley, Moss, Mira, Newt])
  go f, 120
  check f.fx.night > 0.95, "it is night while the moon plays"
  check within(f.fx.focus, f.w.units[Player].p, 12), "it follows the player"
  f.w.moon.phase = Slam
  f.w.units[MoonPlace].p = point(40, 0)
  f.w.units[MoonPlace].prev = point(40, 0)
  for i in 0..<80: f.look
  check within(f.fx.focus, Cores[1], 16), "it shows the core that is hit"
  for i in 0..<120: f.look
  check within(f.fx.focus, f.w.units[Player].p, 12), "and comes back"
  f.w.moon.phase = Back
  for i in 0..<300: f.look
  check f.fx.night < 0.05, "day comes back"
  f.w.units[FirstBuilding + BuildingsEach].alive = false
  for i in 0..<120: f.look
  check f.fx.focus == Cores[1], "in the end it shows the core that fell"

proc testTrip(me: MaybeUnit) =
  ## Through a tunnel to the other side: the picture goes along with the player,
  ## or with whom a spectator follows, without a jump, higher on the way.
  var f = newFight([Digby, Moss, Digby, Newt])
  put f.w, Player, point(-32, 6)
  put f.w, Rival, point(-30, 0)
  f.me = me
  f.follow = newFollow(0, 16'f32 / 9, isSpectator = me == Nobody)
  f.follow.watched = Player
  for i in 0..<120:
    f.w.step
    look f, 2
  let low = f.fx.eye.at.y
  tunnel f.w, Player, 60, IntoHole
  tunnel f.w, Rival, 60, IntoHole
  var highest = low
  var farthest: float32 = 0
  var fastest: float32 = 0
  for i in 0..<60:
    f.w.step
    let was = f.fx.focus
    f.look
    if i < 59:
      check f.fx.seen.units[Player].trip >= 0
      check (f.fx.seen.units[Rival].trip >= 0) == (me == Nobody), "an enemy's trip is a secret"
    highest = max(highest, f.fx.eye.at.y)
    farthest = max(farthest, distance(f.fx.focus, f.w.units[Player].p))
    fastest = max(fastest, distance(was, f.fx.focus))
  check f.w.units[Player].p.x > 28, "they come out on the other side"
  check farthest < 14, "the picture stays with them"
  check fastest < 4, "without a jump"
  check highest > low + 8, "from higher up"
  go f, 60
  check f.fx.seen.units[Player].trip < 0
  check abs(f.fx.eye.at.y - low) < 1, "and comes down again"

proc testFinale() =
  ## Rockets and paper for the winner's side only, and they end.
  for team in 0'i8..1'i8:
    let f = newFight([Thump, Thump, Thump, Thump])
    f.w.step
    f.w.moon.phase = Up # which raises no dust
    f.w.over = true
    f.w.winner = team
    f.w.windows[1 - team] = 0
    var most = 0
    for tick in 0..<600:
      goQuietly f, 1
      most = max(most, f.fx.lasting)
    if team == 0: check most > 100, "the winners celebrate"
    else: check most == 0, "the losers don't"
    goQuietly f, 2400
    check f.fx.lasting == 0, "it ends"

proc testDanger() =
  var fx = Effects(listens: true)
  fx.dt = 0.016
  let a = fx.danger(1, 0.5)
  let b = fx.danger(2, 0.4)
  let c = fx.danger(3, 0.9)
  check a == 1 and b == 1 and c == 0, "only the two nearest are loud"
  check fx.danger(4, Far) == 0, "what misses is quiet"

proc testBetween() =
  var w = newFight([Thump, Thump, Thump, Thump]).w
  wave w, Wave(kind: ThumpBass, origin: Origin(unit: Player), p: w.units[Player].p, speed: 18, reach: 16)
  w.step
  var v = Views()
  take v, w, Player, 0
  w.units[Player].prev = point(-4, 0)
  w.step
  w.units[Player].prev = point(-4, 0)
  w.units[Player].p = point(-3, 0)
  take v, w, Player, 0
  var fx = Effects()
  between v, 0.5, fx.seen
  check abs(fx.seen.units[Player].p.x + 3.5) < 0.001, "half the way"
  check abs(fx.seen.waves.items[0].front - 0.15) < 0.001, "the wave too"
  w.units[Player].p = point(9, 0)
  take v, w, Player, 0
  between v, 0.5, fx.seen
  check fx.seen.units[Player].p.x == 9, "a jump isn't drawn between"

proc testLooks*() =
  testBetween()
  testDanger()
  testThreats()
  testHits()
  testEach()
  testFinale()
  testFollow()
  testTrip Player
  testTrip Nobody
