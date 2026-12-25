## What a bot does every tick: it turns its feet, moves the cursor, attacks and
## presses the keys that are due.

import std/math
import ../core/[points, pools, ticks]
import ../game/[arena, defs, motion, sight, state]
import bot, foresee, look, team, tools, walk

const
  TurnMost: float32 = 17'f32 / 60 ## a tick
  FightTurns = ticks(1.1)
  TouchMoon: float32 = MoonRadius + 0.6

# What to attack

func hitsOthers(b: Bot; w: World; at: Point; exactly = false): bool =
  ## Whether an attack at `at` could reach an enemy, or `exactly` whether it does.
  let me = b.me
  let p = w.units[me].p
  let far = distance(p, at)
  let dir = direction(p, at, w.units[me].face)
  let melee = w.isMelee(me)
  let half = Heroes[w.heroes[me].kind].attack.half
  result = false
  for i in 0..<b.others.len:
    let q = b.others.items[i].p
    let r = b.others.items[i].r
    let gap = distance(p, q)
    if gap <= w.units[me].stats.range + w.units[me].r + r + 0.3:
      let on = relative(p, dir, q)
      if not exactly:
        result = within(q, at, r + (if melee: 2.7'f32 else: 2.5'f32)) or
          (on.along < far + 2 and abs(on.side) < r + (if melee: 2.1'f32 else: 1'f32))
      elif melee:
        result = abs(turnAngle(q - p, dir)) < half + arcsin(min(1'f32, r / max(gap, 0.01)))
      else: result = on.along > 0 and on.along < far and abs(on.side) < r + 0.6
      if result: return

func edgeOf(b: Bot; w: World; u: UnitId): Point =
  ## The near side of `u`.
  offset(w.units[u].p, direction(w.units[u].p, w.units[b.me].p), w.units[u].r * 0.8)

func leavesAlone*(b: var Bot; w: World; foe: UnitId): bool =
  ## For a second it leaves a strong foe to the player who is fighting it.
  result = false
  if w.units[foe].hp <= w.units[b.me].stats.power * 2.2 and b.mood != Flee:
    var isFought = false
    for i in 0..<b.friends.len:
      let f = b.friends.items[i]
      if w.heroes[f].isHuman and w.wasHurtBy(foe, f, ticks(2.5)) and
          within(w.units[f].p, w.units[foe].p,
            w.units[f].stats.range + w.units[f].r + w.units[foe].r + 1):
        isFought = true
    if not isFought: b.sparedAt = Never
    elif b.sparedAt == Never: b.sparedAt = w.tick
    result = isFought and w.tick - b.sparedAt < ticks(1.1)

type Pick = object
  unit: MaybeUnit
  worth: float32

func consider(b: Bot; w: World; u: UnitId; worth: float32; best: var Pick) =
  let me = b.me
  let team = w.units[me].team
  let score = if u == b.target: worth + 0.35 else: worth
  if score > best.worth and w.canTouch(team, u) and w.canSee(team, u) and
      within(w.units[me].p, w.units[u].p,
        w.units[me].stats.range + w.units[me].r + w.units[u].r) and
      not (b.isAtPeace and u != CrabPlace and b.hitsOthers(w, b.edgeOf(w, u))) and
      w.canHit(me, u):
    best = Pick(unit: u, worth: score)

func pick*(b: var Bot; w: World) =
  ## Chooses what to attack.
  let me = b.me
  let team = w.units[me].team
  let power = w.units[me].stats.power
  let flees = b.mood == Flee
  var best = Pick(unit: Nobody, worth: 0.05)
  if not b.isAtPeace:
    for i in 0..<b.foes.len:
      let foe = b.foes.items[i]
      let isHopeless = flees and w.units[foe].hp > power * 1.6 and Root notin w.units[me].flags
      if not isHopeless and not b.leavesAlone(w, foe):
        var worth = 2.2 + (1 - w.share(foe)) * 2
        if foe == b.foe: worth += 0.6
        if w.units[foe].hp < power * 1.6: worth += 2
        consider b, w, foe, worth, best
  if not flees and not b.isLed:
    if w.units[CrabPlace].alive and w.units[CrabPlace].team != team:
      var worth: float32 = if b.job.kind == TakeCrab: 1.9 else: 0.8
      if w.share(CrabPlace) < 0.12 and
          w.crab.share[team] > w.units[CrabPlace].stats.maxHp * 0.44:
        worth += 3
      consider b, w, CrabPlace, worth, best
    let top = w.props.top
    for i in 0..<top:
      if w.props.place[i] == Used and w.props.items[i].isTarget and w.props.items[i].isSolid:
        consider b, w, FirstProp + i, 0.9, best
  if best.unit != b.target:
    b.target = best.unit
    b.targetAt = w.tick

func isOn(b: Bot; w: World; u: UnitId): bool =
  ## Whether the cursor means `u`.
  let p = w.units[u].p
  result = within(b.cursor, p, w.units[u].r)
  if not result and within(b.cursor, p, w.units[u].r + 1.6):
    result = not (w.units[MoonPlace].alive and
        within(b.cursor, w.units[MoonPlace].p, MoonRadius)) and
      not (u != CrabPlace and w.units[CrabPlace].alive and
        within(b.cursor, w.units[CrabPlace].p, w.units[CrabPlace].r))

# The moon

func tapsMoon(b: Bot; w: World): bool =
  ## Whether to hit the moon with basic attacks.
  let me = b.me
  let p = w.units[me].p
  let ball = w.units[MoonPlace].p
  let reach = w.units[me].stats.range + w.units[me].r
  if not w.isLooseMoon or not (b.isRapt or b.isAlarmed(w)) or b.mood == Flee or
      not within(p, ball, reach + MoonRadius) or w.pushesMoon(me) or
      (b.target != Nobody and b.target < MaxHeroes):
    return false
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    if within(w.units[foe].p, p, reach + w.units[foe].r): return false
  result = (Glove in w.heroes[me].has or direction(p, ball).dot(b.goalFor(w, 6)) > 0.2) and
    (w.isMelee(me) or b.isFree(w, ball))

func pointsAlong(b: Bot; w: World; taps: bool): bool =
  ## Whether the moon glove should point where the moon has to go.
  let me = b.me
  Glove in w.heroes[me].has and w.isLooseMoon and
    (taps or w.tick - b.kickedAt < ticks(0.9) or (w.pushesMoon(me) and
    within(w.units[me].p, w.units[MoonPlace].p, TouchMoon + w.units[me].r)))

# Hands and feet

func turnFeet(b: var Bot) =
  ## `heading` goes after `way`, only so fast. Half a turn goes the way it weaves.
  if b.way == Point() or b.heading == Point(): b.heading = b.way
  else:
    var turn = turnAngle(b.heading, b.way)
    if abs(turn) > Pi - 0.01: turn = Pi * b.weave
    if abs(turn) <= TurnMost: b.heading = b.way
    else: b.heading = normalized(rotated(b.heading, clamp(turn, -TurnMost, TurnMost)))

func moveCursor(b: var Bot; w: World; taps, isShown: bool) =
  let me = b.me
  let p = w.units[me].p
  let ball = w.units[MoonPlace].p
  var to = offset(p, if b.heading != Point(): b.heading else: w.units[me].face, 7)
  if b.pointsAlong(w, taps): to = offset(ball, b.goalFor(w, 6), 3)
  elif taps: to = ball
  elif isShown:
    if b.isAtPeace: to = b.edgeOf(w, asUnit(b.target))
    else: to = offset(w.units[b.target].p, b.miss, 0.5 * w.units[b.target].r)
  elif b.foe != Nobody and within(w.units[b.foe].p, p, 20): to = w.units[b.foe].p
  elif b.job.kind == PlayMoon and Glove in w.heroes[me].has and w.isLooseMoon:
    to = offset(ball, b.goalFor(w, 6), 3)
  b.cursor = lerp(b.cursor, to, 1 - exp(-TickTime * (7 + 9 * b.skill)))

func wantsToHit(b: Bot; w: World; taps, isShown: bool): bool =
  let u = b.target
  if w.tick < b.beatAt: result = false
  elif taps: result = within(b.cursor, w.units[MoonPlace].p, MoonRadius + 1.6)
  elif isShown and w.tick - b.targetAt > 3 and b.isOn(w, asUnit(u)):
    let isExact = within(b.cursor, w.units[u].p, w.units[u].r)
    # In peace it doesn't hit heroes; the crab it will not miss for long.
    result = not b.isAtPeace or not b.hitsOthers(w, b.cursor, isExact) or
      (u == CrabPlace and w.tick >= w.heroes[b.me].readyAt[Slot.Basic] + FightTurns)
  else: result = false

func keepBeat(b: var Bot; w: World) =
  ## Weak bots attack less often than they could.
  let ready = w.heroes[b.me].readyAt[Slot.Basic]
  if ready != b.beatOf:
    b.beatOf = ready
    let late = float32(w.units[b.me].stats.interval) *
      clamp(0.92 - 0.9 * b.skill, 0, 0.75) * 2 * b.roll
    b.beatAt = ready + min(ticks(1), int32(late))

func hopWaves(b: var Bot; w: World; input: var Input) =
  ## SPACE just before a wave that the bot has seen arrives.
  let soon = w.waveIn(b.me)
  if soon < HopEarly:
    for i in 0..<w.waves.top:
      if w.waves.place[i] in {New, Used} and b.me notin w.waves.items[i].hits:
        let k = b.noticeOf(w.waveId(i))
        if k >= 0 and b.notices[k].will and w.tick >= b.notices[k].at and
            soon <= b.notices[k].lead:
          b.notices[k].will = false
          incl input.casts, Space
          return

func pressDue(b: var Bot; w: World; input: var Input) =
  ## The first waiting key, once its time has come.
  if b.presses.len == 0 or w.tick < b.presses.items[0].at: return
  let me = b.me
  let press = b.presses.items[0]
  # The other one takes its place.
  remove b.presses, 0
  if w.heroes[me].again[press.slot].again != Nothing or
      w.tick >= w.heroes[me].readyAt[press.slot]:
    let u = press.follows
    var aim = press.aim
    if u == MoonPlace: aim += w.units[u].p - press.was
    elif u != Nobody and w.onField(u) and w.canSee(w.units[me].team, u):
      aim = offset(aim, w.units[u].p - press.was, 0.8)
    incl input.casts, press.slot
    input.aim = aim
    b.cursor = aim
    if press.slot == Space:
      input.walk = Along
      input.way = direction(w.units[me].p, aim, w.units[me].face)

func useHands*(b: var Bot; w: World; input: var Input) =
  let me = b.me
  b.turnFeet
  if b.heading != Point():
    input.walk = Along
    input.way = b.heading
  let isShown = b.target != Nobody and w.units[b.target].alive and
    w.canSee(w.units[me].team, b.target)
  let taps = b.tapsMoon(w)
  moveCursor b, w, taps, isShown
  input.aim = b.cursor
  keepBeat b, w
  input.attack = b.wantsToHit(w, taps, isShown)
  if w.heroes[me].again[Space].again == Nothing and not w.isStuck(me): hopWaves b, w, input
  pressDue b, w, input
