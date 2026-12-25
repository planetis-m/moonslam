## What a hero's brain asks of its bot, and what it can tell it to do. A brain is
## `proc thinkThump*(b: var Bot; w: World)` in `brains/`: it reads the bot and the
## world, and calls `press`. `rival` is whom it may fight now, or `Nobody`.

import ../core/[points, pools, ticks]
import ../game/[arena, combat, defs, moon, motion, passives, state]
import bot, foresee, look, nav, team, walk

const
  BanksFor = ticks(0.2)
  RestsOver = ticks(0.25)     ## a cast that is nearly over doesn't count
  MoonFar = ticks(28)         ## by day R is back before the moon comes

func rival*(b: Bot): MaybeUnit = (if b.isAtPeace: Nobody else: b.foe)
  ## May be a decoy, so ask `heroOf` for what only heroes have.

func rivalFar*(b: Bot; w: World): float32 =
  if b.rival == Nobody: 99'f32 else: distance(w.units[b.rival].p, w.units[b.me].p)

# Keys

func hasPress(b: Bot; slot: Slot): bool =
  result = false
  for i in 0..<b.presses.len:
    if b.presses.items[i].slot == slot: result = true

func isWorthR(b: Bot; w: World): bool =
  ## Whether this is a fight to spend R on by day.
  let own = w.share(b.me)
  if b.foe == Nobody: result = false
  elif w.untilMoon > MoonFar: result = true
  elif b.skill > 0.7 and (w.windows[0] == 1 or w.windows[1] == 1): result = false
  elif b.odds > 0.34:
    let isTurned = b.bout.foe != Nobody and b.bout.step == Turn
    result = own < 0.34 or w.share(b.foe) < (if isTurned: 0.6'f32 else: 0.42'f32)
  else: result = b.mood == Flee and own < 0.3

func isReady*(b: Bot; w: World; slot: Slot): bool =
  ## Whether the bot can press this key now, and wants to if it is R.
  let me = b.me
  w.tick >= w.heroes[me].readyAt[slot] and w.heroes[me].again[slot].again == Nothing and
    w.units[me].flags * {Stun, Air} == {} and not b.hasPress(slot) and
    not (slot == Space and Root in w.units[me].flags) and
    (w.heroes[me].casting.slot == Basic or
    w.heroes[me].casting.until - w.tick <= RestsOver) and
    (slot != R or w.isNight or b.isWorthR(w))

func wouldHit(b: Bot; w: World; slot: Slot; aim: Point): bool =
  ## Whether the ability would hit an enemy that one is at peace with.
  let me = b.me
  let kind = w.heroes[me].kind
  let p = w.units[me].p
  let radius = Heroes[kind].abilities[slot].radius
  let range = Heroes[kind].abilities[slot].range
  result = false
  case Heroes[kind].abilities[slot].aiming
  of Circle:
    for i in 0..<b.others.len:
      if within(b.others.items[i].p, aim, radius + b.others.items[i].r + 0.6): return true
  of Myself, Cone:
    let reach = if Heroes[kind].abilities[slot].aiming == Cone: range else: radius
    for i in 0..<b.others.len:
      if within(b.others.items[i].p, p, reach + b.others.items[i].r + 0.6): return true
  of Line:
    let dir = direction(p, aim, w.units[me].face)
    var way = Corners()
    case Heroes[kind].abilities[slot].reach
    of Bank: way = w.bouncePath(p, dir, 50, BankPad, w.units[me].team, int(BankBounces))
    of Fixed, Edge:
      add way, p
      add way, offset(p, dir, if Heroes[kind].abilities[slot].reach == Fixed: range else: 45)
    for i in 0..<b.others.len:
      for k in 1..<way.len:
        if segmentDistance(b.others.items[i].p, way.items[k - 1], way.items[k]) <
            b.others.items[i].r + 1.2:
          return true

func missed(b: var Bot; w: World; slot: Slot; aim: Point): Point =
  ## The aim as well as the bot can.
  let p = w.units[b.me].p
  let far = distance(p, aim)
  result = aim
  if slot != Space:
    case Heroes[w.heroes[b.me].kind].abilities[slot].aiming
    of Line, Cone:
      let turn = b.gauss * clamp(0.165 - 0.09 * b.skill, 0.018, 0.14)
      let dir = direction(p, aim, w.units[b.me].face)
      result = offset(p, rotated(dir, turn), max(1'f32, far))
    of Circle:
      let miss = clamp(2 - 1.05 * b.skill, 0.25, 1.8) * min(1'f32, 0.4 + far / 14)
      let x = b.gauss * miss
      result = aim + point(x, b.gauss * miss)
    of Myself: discard

func pressAt(b: var Bot; w: World; slot: Slot; aim: Point; follows: MaybeUnit) =
  if b.presses.len == MostPresses or b.hasPress(slot) or
      (b.isAtPeace and slot != Space and b.wouldHit(w, slot, aim)):
    return
  let at = b.missed(w, slot, aim)
  var wait = 0.02 + b.roll * clamp(0.2 - 0.09 * b.skill, 0.03, 0.17)
  if slot == Space: wait *= 0.5
  if b.presses.len > 0: wait += 0.08
  add b.presses, Press(slot: slot, aim: at, at: w.tick + ticks(wait), follows: follows,
    was: if follows != Nobody: w.units[follows].p else: aim)

func press*(b: var Bot; w: World; slot: Slot; aim: Point) =
  ## Presses a key in a moment. If the foe is near `aim`, that goes along with
  ## them until then.
  let isAtFoe = b.foe != Nobody and within(w.units[b.foe].p, aim, 7)
  pressAt b, w, slot, aim, if isAtFoe: b.foe else: Nobody

func pressOnMoon*(b: var Bot; w: World; slot: Slot) =
  ## The aim rolls along with the moon.
  pressAt b, w, slot, w.units[MoonPlace].p, MoonPlace

func go*(b: var Bot; w: World; to: Point) = b.errand = Spot(at: to, until: w.tick + ticks(0.35))
  ## Walk there next, whatever else there is to do.

# Aiming

func lead*(b: Bot; w: World; foe: UnitId; speed: float32; wait: int32): Point =
  ## Where to aim a shot at `foe`; weak bots lead too little.
  lerp(w.units[foe].p, w.leadShot(w.units[b.me].p, foe, speed, wait),
    clamp(0.35 + b.skill * 0.6, 0, 1))

func isFree*(b: Bot; w: World; p: Point): bool =
  ## Whether the bot can shoot at `p`.
  w.isClear(w.units[b.me].p, p, w.units[b.me].team)

func liking(bank: BankShot; speed: float32; shows: bool): float32 =
  if shows: float32(bank.bounces) * 0.6 - bank.far / speed * 0.25
  else: float32(bank.bounces) * 0.2 - bank.far / speed * 0.55

func findBanks*(b: var Bot; w: World; foe: UnitId; speed: float32; wait: int32): Banks =
  ## The bank shots at `foe`, kept for a moment. Good bots like to show one off
  ## now and then; the first is then the one they like best.
  var at = 0
  for i in 0..<len(b.banks):
    if b.banks[i].foe == foe:
      if w.tick - b.banks[i].at < BanksFor: return b.banks[i].list
      at = i
      break
    if b.banks[i].at < b.banks[at].at: at = i
  let isGood = b.skill > 0.75
  let isNear = within(w.units[foe].p, w.units[b.me].p, 32)
  result = w.bankShots(b.me, foe, speed, wait, isGood and isNear, if isGood: 80'f32 else: 50'f32)
  let shows = b.roll < 0.14 + 0.1 * b.skill
  if b.skill > 0.7:
    for i in 1..<result.len:
      let bank = result.items[i]
      var k = i
      while k > 0 and liking(result.items[k - 1], speed, shows) < liking(bank, speed, shows):
        result.items[k] = result.items[k - 1]
        dec k
      result.items[k] = bank
  b.banks[at] = BanksAt(foe: foe, at: w.tick, list: result)

# Getting away

func isInDanger*(b: Bot; w: World; time: int32): bool =
  ## Whether something the bot has noticed hits it within `time`.
  let p = w.units[b.me].p
  result = false
  for i in 0..<b.dangers.len:
    if b.dangers.items[i].at - w.tick <= time and b.dangers.items[i].depth(p) > 0 and
        b.isAware(w, b.dangers.items[i].id):
      return true
  if w.waveIn(b.me) <= time:
    for i in 0..<w.waves.top:
      if w.waves.place[i] in {New, Used} and b.isAware(w, w.waveId(i)): return true

func wayOut*(b: Bot; w: World; far: float32): Point =
  ## The safest place within `far` in a straight line.
  let me = b.me
  let p = w.units[me].p
  let home = direction(p, Cores[w.units[me].team], w.units[me].face)
  result = p
  var best = -Far
  for i in countup(0, len(Ways) - 1, 2):
    let free = openAhead(p, Ways[i], far, w.units[me].r)
    let q = offset(p, Ways[i], free)
    var score = free * 0.5 + Ways[i].dot(home) * far * 0.25
    for k in 0..<b.others.len:
      score += min(16'f32, distance(q, b.others.items[k].p)) * 0.9 / float32(b.others.len)
    for k in 0..<b.dangers.len:
      if b.dangers.items[k].depth(q) > 0 and b.isAware(w, b.dangers.items[k].id): score -= 6
    if score > best:
      best = score
      result = q

# Everybody around

func countWithin*[N: static int](list: List[N, UnitId]; w: World; p: Point; r: float32): int =
  result = 0
  for i in 0..<list.len:
    if within(w.units[list.items[i]].p, p, r): inc result

func toughness*(w: World; u: UnitId): float32 =
  ## The damage that fells it.
  (w.units[u].hp + w.shieldOf(u)) * (100 + w.units[u].stats.armor) / 100

func heldFor*(w: World; u: UnitId): int32 =
  ## Ticks until it can walk again.
  result = 0
  if Air in w.units[u].flags: result = max(0, w.units[u].airUntil - w.tick)
  for i in 0..<w.units[u].buffs.len:
    if w.units[u].buffs.items[i].flags * {Stun, Root} != {}:
      result = max(result, w.units[u].buffs.items[i].until - w.tick)

# The moon

func moonHeat*(w: World): float32 =
  ## 0 for the first 3 seconds of a moon, growing to 1 over the next 7.
  if w.moon.phase == Play: clamp((seconds(w.tick - w.moon.since) - 3) / 7, 0, 1) else: 0'f32

func behindMoon*(w: World; push: Point; far: float32): Point =
  ## Where to stand to send it along `push`.
  offset(w.moonIn(ticks(0.25)), push, -far)

func comesAt*(w: World; team: int8): bool = w.moon.phase == Play and w.moon.ahead.side == team
  ## Whether the moon is on its way to this team's core.

func goalFor*(b: Bot; w: World; power: float32): Point =
  ## Which way to push the moon now.
  let v = w.units[MoonPlace].v
  pushDir(v, goalDir(w.units[b.me].team, w.units[MoonPlace].p, v), power)
