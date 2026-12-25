## Whom a bot has an eye on, how the odds are, and whether it fights, plays the
## moon or runs. Fights are short: after a few blows it lets go, and whoever
## keeps after it is led to friends.

import ../core/[points, pools, ticks]
import ../game/[combat, defs, motion, state]
import bot, team

const
  TradeFor: float32 = 2.6     ## seconds
  RestFor: float32 = 12       ## between fights
  FirstRest*: float32 = 8     ## after a landing
  FoesNear: float32 = 26
  FightNear: float32 = 15
  WideFight: float32 = 19
  CauseLeast: float32 = 0.7
  CrabCause: float32 = 0.5
  StrikeMeant = ticks(1.2)    ## a blow this soon after a strike was aimed at one

# The foe

func scoreOf(b: Bot; w: World; foe: UnitId): float32 =
  ## The lowest is the best foe.
  let far = distance(w.units[foe].p, w.units[b.me].p)
  result = far - (1 - w.share(foe)) * 7
  for i in 0..<b.friends.len:
    if w.wasHurtBy(foe, b.friends.items[i], ticks(1.5)):
      result -= 3
      break
  if foe == b.foe: result -= 2.5
  if b.bout.foe == w.heroOf(foe): result -= 4
  if Untouchable in w.units[foe].flags: result += 9
  if far < w.units[b.me].stats.range + 1.5: result -= 3

func chooseFoe(b: var Bot; w: World) =
  var found = Nobody
  var best = Far
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    if within(w.units[foe].p, w.units[b.me].p, FoesNear):
      let score = b.scoreOf(w, foe)
      if score < best:
        best = score
        found = foe
  b.foe = found

# Manners

func makePeace(b: var Bot) =
  b.isAtPeace = true
  if b.mood in {Fight, Chase}: b.mood = if b.target != Nobody: Push else: Walk

func giveUp(b: var Bot; w: World) =
  ## Leaves the place to the foe for a while.
  b.leaves = Spot(at: w.units[b.me].p, until: w.tick + ticks(4 + 3 * b.roll))
  b.planAt = w.tick

func part(b: var Bot; w: World) =
  ## The fight is over.
  let rest = if b.bout.since != Never: RestFor * (0.75 + 0.5 * b.roll) else: 8'f32
  b.calmUntil = w.tick + ticks(rest)
  b.spareUntil = w.tick + ticks(8)
  b.lastFoe = b.bout.foe
  b.bout = Bout()

func hasCause(b: Bot; w: World; foe: UnitId): bool =
  ## Whether a fight with `foe` is worth starting.
  let me = b.me
  let rival = w.heroOf(foe)
  let own = w.share(me)
  if own < 0.4: return false
  var worth = b.bold * 0.5 - 0.6 + (own - w.share(foe)) * 1.4 + (b.odds - 0.5) * 2.6
  if w.tick < w.heroes[rival].readyAt[Space]: worth += 0.55
  if w.tick < w.heroes[rival].readyAt[Q]: worth += 0.2
  if w.tick < w.heroes[me].readyAt[Space]: worth -= 0.45
  if w.tick < w.heroes[me].readyAt[Q]: worth -= 0.3
  if b.job.kind == GuardCrab and w.units[CrabPlace].alive and
      within(w.units[foe].p, w.units[CrabPlace].p, 9):
    let team = w.units[me].team
    if w.units[CrabPlace].team == team: worth += CrabCause * (1 + w.crabLead(team))
    else: worth += CrabCause * 1.5 * w.crabLead(other(team))
  result = worth > CauseLeast

func lastBlow(b: Bot; w: World; foe: UnitId): int32 =
  ## When `foe` last hurt the bot on purpose.
  let rival = w.heroOf(foe)
  result = w.units[b.me].hurtBy[rival]
  if result - b.aimedAtMe[rival] >= StrikeMeant: result = Never

func isCalled(b: Bot; w: World): bool =
  ## Whether manners don't count: the moon, or a friend in need.
  result = b.job.kind in {PlayMoon, JoinFriend, Hunt}
  if not result and b.odds > 0.4:
    for i in 0..<b.friends.len:
      let friend = b.friends.items[i]
      if w.share(friend) < 0.45 and w.tick - w.units[friend].hurtAt < ticks(2) and
          within(w.units[friend].p, w.units[b.me].p, FightNear):
        for k in 0..<b.foes.len:
          if within(w.units[b.foes.items[k]].p, w.units[friend].p, 9): return true

func leavesToAnother(b: Bot; t: var TeamView; w: World): bool =
  ## Of weak bots only one at a time answers a player.
  result = false
  let foe = b.bout.foe
  if b.isWeak and b.bout.step != Lead and w.heroes[foe].isHuman:
    if t.answer.foe == foe and t.answer.by != b.me and w.tick < t.answer.until: result = true
    elif b.bout.step != Done:
      t.answer = Claim(foe: foe, by: b.me, until: w.tick + ticks(2))

func trade(b: var Bot; w: World; isEasy: bool; latest: int32) =
  ## Lets go after a while, or when the foe does.
  if b.bout.since == Never: return
  let age = w.tick - b.bout.since
  var most: int32 = 0
  if isEasy: most = ticks(5)
  else: most = ticks(TradeFor * (0.7 + 0.6 * b.bold) * (if b.isWeak: 0.5'f32 else: 1'f32))
  if age > most or (not isEasy and age > ticks(1.4) and w.tick - latest > ticks(1.2)):
    let theirs: float32 = if b.foe != Nobody: w.share(b.foe) else: 1
    b.bout.step = Done
    b.bout.at = w.tick
    b.bout.isLost = not w.isMoonTime and
      (w.share(b.me) < theirs - 0.05 or b.odds < 0.45 or b.isWeak)
    if b.bout.isLost: giveUp b, w

func answerChaser(b: var Bot; t: var TeamView; w: World) =
  ## They still come after it: turn on them with friends, or lead them there.
  let p = w.units[b.me].p
  t.hounds[b.bout.foe] = w.tick + ticks(60)
  var fit = 0
  var away: float32 = 0
  for i in 0..<b.friends.len:
    let friend = b.friends.items[i]
    if w.share(friend) > 0.45 and within(w.units[friend].p, p, 28):
      inc fit
      if not within(w.units[friend].p, p, FightNear): away += 1
  let turns = not b.isWeak and (b.odds > 0.6 or (fit > 0 and b.odds + away * 0.16 >= 0.5))
  b.bout.step = if turns: Turn else: Lead
  b.bout.at = w.tick
  if not turns: giveUp b, w

func hasHelp(b: Bot; w: World): bool =
  result = false
  for i in 0..<b.friends.len:
    let friend = b.friends.items[i]
    if within(w.units[friend].p, w.units[b.me].p, 5) and w.share(friend) > 0.45: return true

func turnOn(b: var Bot; t: var TeamView; w: World; isEasy: bool) =
  b.isHot = true
  if t.round.until < w.tick or t.round.by == b.me:
    t.round = Claim(foe: b.bout.foe, by: b.me, until: w.tick + ticks(1.2))
  let isGone = b.foe == Nobody or
    not within(w.units[b.foe].p, w.units[b.me].p, w.units[b.me].stats.range + 5)
  if not isEasy and w.tick - b.bout.last > ticks(1.5) and isGone:
    part b, w
    makePeace b
  elif w.tick - b.bout.at > ticks(4) and b.odds < 0.38:
    b.bout.step = Lead
    b.bout.at = w.tick

func stepBout(b: var Bot; t: var TeamView; w: World; isEasy: bool; by: MaybeUnit;
    latest: int32) =
  if b.leavesToAnother(t, w):
    makePeace b
    return
  if b.bout.step == Trade: trade b, w, isEasy, latest
  if b.bout.step == Done:
    if by != b.bout.foe or latest < b.bout.at + ticks(1.8):
      if b.bout.isLost or w.tick - latest > ticks(0.7): makePeace b
      return
    answerChaser b, t, w
  if b.bout.step == Lead:
    if w.tick - latest > ticks(3):
      part b, w
      makePeace b
      return
    if b.hasHelp(w) or w.tick - b.bout.at > ticks(9):
      b.bout.step = Turn
      b.bout.at = w.tick
    else:
      b.isLed = true
      makePeace b
      return
  if b.bout.step == Turn: turnOn b, t, w, isEasy

func followBout(b: var Bot; w: World) =
  ## Notes the last blow of a running fight, and ends one that nobody goes on with.
  let foe = asUnit(b.bout.foe)
  let at = max(b.lastBlow(w, foe), w.units[foe].hurtBy[b.me])
  if at > b.bout.last:
    b.bout.last = at
    if b.bout.since == Never: b.bout.since = w.tick
  let quiet = w.tick - max(b.bout.last, b.bout.at)
  if not w.onField(foe) or quiet > (if b.bout.step == Done: ticks(2.5) else: ticks(4)):
    part b, w

func mindManners(b: var Bot; t: var TeamView; w: World) =
  ## Whether to go on with a fight, start one or keep the peace.
  if b.isCalled(w):
    b.bout = Bout()
    return
  let isEasy = b.foe != Nobody and w.share(b.foe) < 0.36 and b.odds > 0.42 and not b.isWeak
  var by = Nobody
  var hitter = Nobody
  var latest = Never
  for i in 0..<b.foes.len:
    let at = b.lastBlow(w, b.foes.items[i])
    if at > latest:
      latest = at
      hitter = b.foes.items[i]
      by = w.heroOf(hitter)
  if b.bout.foe != Nobody: followBout b, w
  if b.bout.foe == Nobody:
    if latest > b.soreAt:
      let isAgain = by == b.soreBy and latest - b.soreAt < ticks(2)
      b.soreCount = if isAgain: b.soreCount + 1 else: 1
      b.soreBy = by
      b.soreAt = latest
    let isStruck = hitter != Nobody and w.tick - latest < ticks(0.6) and
      (b.soreCount > 1 or
      within(w.units[hitter].p, w.units[b.me].p, w.reachOf(hitter) + 1.5))
    var starts = false
    if not isStruck and b.foe != Nobody and b.mood in {Fight, Chase}:
      if isEasy: starts = w.tick >= b.spareUntil
      else: starts = w.tick >= b.calmUntil and not b.isWeak and b.hasCause(w, b.foe)
    if not isStruck and not starts:
      makePeace b
      return
    b.bout = Bout(foe: (if isStruck: by else: w.heroOf(b.foe)),
      since: (if isStruck: w.tick else: Never), last: latest, at: w.tick)
    if isStruck and ((w.tick < b.spareUntil + ticks(4) and by == b.lastFoe) or
        t.hounds[by] > w.tick):
      b.bout.step = Done
      b.bout.at = w.tick - ticks(1)
  stepBout b, t, w, isEasy, by, latest

# The mood

type Balance = object
  ours, theirs: float32
  closest: float32            ## enemy

func readyKeys(w: World; h: HeroId): float32 =
  result = 0
  for slot in Slot:
    if w.tick >= w.heroes[h].readyAt[slot]: result += 1

func weighUp(b: Bot; t: TeamView; w: World): Balance =
  ## Both sides of a fight here.
  let me = b.me
  let p = w.units[me].p
  result = Balance(ours: w.strength(me, w.units[me].hp + w.shieldOf(me)), closest: Far)
  for i in 0..<b.friends.len:
    let friend = asHero(b.friends.items[i])
    if within(w.units[friend].p, p, FightNear) or
        (b.foe != Nobody and within(w.units[friend].p, w.units[b.foe].p, 12)):
      result.ours += w.strength(friend, w.units[friend].hp + w.shieldOf(friend)) * 0.9
  for h in 0..<MaxHeroes:
    if t.isNear(w, h, p, WideFight, ticks(3)):
      let fame = float32(w.heroes[h].score.kills - w.heroes[h].score.deaths) * 0.06
      result.theirs += w.strength(h, t.seen[h].life) * (1 + clamp(fame, -0.12, 0.3)) *
        (if w.tick - t.seen[h].at > ticks(1): 0.7'f32 else: 1'f32)
      result.closest = min(result.closest, distance(w.guess(t.seen[h]), p))
  if b.foe != Nobody:
    result.ours *= 0.8 + w.readyKeys(me) * 0.1
    result.theirs *= 0.8 + w.readyKeys(w.heroOf(b.foe)) * 0.1

func wantsToRun(b: Bot; w: World; closest: float32): bool =
  let me = b.me
  let flees = b.mood == Flee
  let isNearlyDone = b.foe != Nobody and w.units[b.foe].hp < w.units[me].stats.power * 2.6 and
    within(w.units[b.foe].p, w.units[me].p, w.units[me].stats.range + 2.5)
  if isNearlyDone or closest >= (if flees: 23'f32 else: 17'f32): return false
  var fear: float32 = 0
  if not b.isRapt: fear = b.fear + (if flees: 0.14'f32 else: 0'f32)
  result = w.share(me) < fear
  if not result and not b.isRapt and closest < 14 and b.skill > 0.55 and
      b.odds < (if flees: 0.42'f32 else: 0.31'f32) - b.bold * 0.05:
    result = w.isMoonTime
    for i in 0..<b.foes.len:
      if w.wasHurtBy(me, b.foes.items[i], if flees: ticks(3) else: ticks(1.5)): result = true

func judge*(b: var Bot; t: var TeamView; w: World) =
  ## Picks the foe, weighs both sides and settles the mood.
  let me = b.me
  chooseFoe b, w
  let sides = b.weighUp(t, w)
  b.odds = if sides.theirs > 0: sides.ours / (sides.ours + sides.theirs) else: 1
  var heat = (if b.isHot: 0.42'f32 else: 0.5'f32) - b.bold * 0.08
  if b.foe != Nobody and w.share(b.foe) < 0.4: heat -= 0.1
  b.isHot = b.odds > heat
  b.isLed = false
  b.isAtPeace = false
  if b.wantsToRun(w, sides.closest):
    b.mood = Flee
    return
  let reach = w.units[me].stats.range + (if w.isMelee(me): 8'f32 else: 5'f32)
  let near = max(if b.job.kind in {JoinFriend, Hunt}: 17'f32 else: 12'f32, reach)
  if b.isRapt and w.moon.phase == Play: b.mood = Ball
  elif b.foe != Nobody and distance(w.units[b.foe].p, w.units[me].p) < near:
    let isWinning = w.share(b.foe) < 0.33 and w.share(me) > 0.3 and b.odds > 0.45
    b.mood = if isWinning: Chase else: Fight
  else: b.mood = if b.target != Nobody: Push else: Walk
  mindManners b, t, w
