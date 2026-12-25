## The bots of a match. Each looks, picks a job, walks, aims and presses keys,
## each of these at its own rate, and writes one `Input`.
##
## They know only what their team knows, and change nothing but `Bots` and their
## inputs. The same world and the same `Bots` always give the same inputs.

import ../core/[points, pools, ticks]
import ../game/[defs, moon, motion, state]
import brains/[digby, halley, khep, laika, mira, moss, newt, nox, thump]
import bot, foresee, hands, jobs, look, mood, team, tools, walk

type
  Bots* = object
    ## One for each seat; those of players do nothing.
    bots*: array[MaxHeroes, Bot]
    teams*: array[2, TeamView]

const
  PickEvery: int32 = 5        ## ticks
  Tries: array[2, Slot] = [Space, R]

func newBots*(seed: uint32; skills: array[MaxHeroes, float32]): Bots =
  result = Bots(teams: [TeamView(team: 0), TeamView(team: 1)])
  for h in 0..<MaxHeroes:
    result.bots[h] = newBot(h, skills[h], (seed + uint32(h) + 1) * 2654435761'u32)

# Keys

func useBrain(b: var Bot; w: World) =
  case w.heroes[b.me].kind
  of Halley: thinkHalley b, w
  of Thump: thinkThump b, w
  of Moss: thinkMoss b, w
  of Digby: thinkDigby b, w
  of Khep: thinkKhep b, w
  of Laika: thinkLaika b, w
  of Nox: thinkNox b, w
  of Mira: thinkMira b, w
  of Newt: thinkNewt b, w

func letsPlayerScore(b: Bot; w: World): bool =
  ## Every other second near the enemy's core.
  let way = ahead(w.units[b.me].team)
  let ball = w.units[MoonPlace].p
  result = false
  if ball.x * way >= 28 and (w.tick div TickRate) mod 2 == 0:
    for i in 0..<b.friends.len:
      let f = b.friends.items[i]
      if w.heroes[f].isHuman and (ball.x - w.units[f].p.x) * way > 0 and
          within(w.units[f].p, ball, w.units[f].stats.range + w.units[f].r + MoonRadius):
        return true

func planWith(b: Bot; w: World; slot: Slot; goal: Point): Kick =
  if b.isReady(w, slot): w.planKick(b.me, slot, goal, b.skill) else: Kick()

func kick(b: var Bot; w: World; slot: Slot; aim: Point) =
  b.kickedAt = w.tick
  press b, w, slot, aim

func playMoon(b: var Bot; w: World; goal: Point; isAlarm: bool): bool =
  ## Kicks the moon with whatever sends it well.
  let kick = b.planWith(w, Q, goal)
  let least: float32 = if isAlarm: 0.35 elif b.skill > 0.7: 0.62 else: 0.2
  result = kick.isPossible and kick.gain > least
  if result: kick b, w, Q, kick.at
  elif not isAlarm:
    for slot in Tries:
      let kick = b.planWith(w, slot, goal)
      if kick.isPossible and kick.gain > 0.7:
        var isWorthIt = kick.scores
        if not isWorthIt:
          isWorthIt = if slot == R: abs(w.units[MoonPlace].p.x) > 6 else: b.roll < 0.25
        if isWorthIt:
          kick b, w, slot, kick.at
          return true

func saveCore(b: var Bot; w: World; goal: Point) =
  ## With all that is left.
  for slot in Tries:
    let kick = b.planWith(w, slot, goal)
    if kick.isPossible and kick.gain > 0.5:
      kick b, w, slot, kick.at
      return

func hitCrab(b: var Bot; w: World): bool =
  let kind = w.heroes[b.me].kind
  let crab = w.units[CrabPlace].p
  result = b.job.kind == TakeCrab and w.units[CrabPlace].alive and
    within(crab, w.units[b.me].p, w.units[b.me].stats.range + 4) and b.roll < 0.35 and
    b.isReady(w, Q) and Heroes[kind].abilities[Q].damage.base > 0 and
    Heroes[kind].abilities[Q].aiming != Myself
  if result: press b, w, Q, crab

func dozes(b: Bot; w: World; least, more: float32): bool =
  ## A weak bot does nothing for a while after landing and when the moon falls,
  ## unless it is hurt.
  let began = if w.moon.phase == Play: max(b.landedAt, w.moon.since) else: b.landedAt
  b.isWeak and w.tick - w.units[b.me].hurtAt > ticks(1) and
    w.tick - began < ticks((0.5 - b.skill) * (least + more * b.taste))

func useKeys(b: var Bot; w: World) =
  ## For the moon first, then the hero's brain decides.
  let me = b.me
  if w.isStuck(me) or b.dozes(w, 4, 6): return
  let before = b.presses.len
  let isNear = w.isLooseMoon and within(w.units[MoonPlace].p, w.units[me].p, 26)
  let isAlarm = isNear and b.isAlarmed(w)
  let plays = isAlarm or (isNear and b.job.kind == PlayMoon)
  var goal = Point()
  if plays:
    goal = b.goalFor(w, 9)
    if b.skill < 0.7: goal = rotated(goal, b.sense * 1.4)
    if (isAlarm or not b.letsPlayerScore(w)) and b.roll < 0.1 + b.skill * 1.2 and
        b.playMoon(w, goal, isAlarm):
      return
  if not isAlarm and b.foes.len == 1 and b.leavesAlone(w, b.foes.items[0]): return
  let eager = (if isAlarm: 1.2'f32 else: 0.6'f32) * b.skill
  if b.roll < clamp(eager, if b.isWeak: 0.1'f32 else: 0.2'f32, 1): useBrain b, w
  if b.presses.len == before and not b.hitCrab(w) and isAlarm: saveCore b, w, goal

# Every tick

func restAbove(b: var Bot; t: var TeamView; w: World; input: var Input) =
  ## Forgets the fight while the hero is in the sky or falling.
  let me = b.me
  b.way = Point()
  b.heading = Point()
  forget b.feet
  b.presses.len = 0
  b.dangers.len = 0
  b.target = Nobody
  b.foe = Nobody
  b.bout = Bout()
  b.mood = Walk
  b.isLed = false
  b.isAtPeace = false
  b.leaves = Spot()
  b.errand = Spot()
  b.unstickUntil = 0
  b.planAt = 0
  b.stepAt = 0
  b.thinkAt = 0
  b.landedAt = w.tick
  b.calmUntil = w.tick + ticks(FirstRest * (0.5 + b.taste))
  b.job.since = w.tick
  if w.heroes[me].where == Sky: waitAbove b, t, w, input
  else: b.cursor = offset(w.units[me].p, w.units[me].face, 6)
  input.aim = b.cursor

func think*(b: var Bot; t: var TeamView; w: World): Input =
  ## What the bot does this tick.
  result = Input(aim: b.cursor)
  if w.over: return
  if w.heroes[b.me].where != Ground: restAbove b, t, w, result
  elif not b.dozes(w, 1.2, 2.2):
    # The seats take turns, so that no tick has all the work.
    let turn = w.tick + int32(b.me)
    if turn mod LookEvery == 0:
      look b, t, w
      judge b, t, w
    if w.tick >= b.planAt:
      b.planAt = w.tick + ticks(0.3 + b.roll * 0.25)
      plan b, t, w
    if w.tick >= b.stepAt:
      b.stepAt = w.tick + ticks(0.1 + b.roll * 0.03)
      step b, t, w
    if turn mod PickEvery == 0: pick b, w
    if w.tick >= b.thinkAt:
      b.thinkAt = w.tick + ticks((if b.skill > 0.7: 0.1'f32 else: 0.22'f32) + b.roll * 0.06)
      useKeys b, w
    useHands b, w, result

func decide*(bots: var Bots; w: World; inputs: var array[MaxHeroes, Input]) =
  ## Writes the inputs of all bots. Call it before each tick.
  for team in 0..1: look bots.teams[team], w
  for h in 0..<MaxHeroes:
    if w.units[h].team != NoTeam and not w.heroes[h].isHuman:
      inputs[h] = bots.bots[h].think(bots.teams[w.units[h].team], w)
