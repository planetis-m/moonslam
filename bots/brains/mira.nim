## When Mira uses what. Her image throws a shard at the same place, so she looks
## for aims where both hit.

import ../../core/[points, pools, ticks]
import ../../game/[arena, defs, moon, motion, state]
import ../[bot, foresee, team, tools]

const
  ShardRadius: float32 = 0.6
  ShardFar: float32 = 80
  ImageShare: float32 = 1 / 3
  CrackFor = ticks(2.5)       ## of a crack's 4 seconds, for one to be worth aiming at
  CrackApart: float32 = degrees(60)
  TradeNear: float32 = 8
  FlipWarn: float32 = 1.5
  MostWays = 6
  MostAims = MostWays * MostWays + 2
  Shards = Heroes[Mira].abilities[Q]
  Flip = Heroes[Mira].abilities[R]

type
  ShardHit = object
    isHit: bool
    dir: Point                ## the way the shard flies when it hits
    at: float32               ## in how many seconds

  Plan = object
    at: Point
    worth: float32

  Ways = List[MostWays, Point]

# Q

func shardHit(w: World; start, at: Point; foe: UnitId; team: int8): ShardHit =
  ## Whether a shard from `start` toward `at` hits `foe`.
  result = ShardHit()
  let p = w.units[foe].p
  let way = w.bouncePath(start, direction(start, at), ShardFar, BankPad, team, 2)
  var flown: float32 = 0
  for i in 1..<way.len:
    let a = way.items[i - 1]
    let far = distance(a, way.items[i])
    let dir = direction(a, way.items[i])
    let wait = (flown + min(far, distance(a, p))) / BankSpeed
    let seen = relative(a, dir, offset(p, w.units[foe].v, seconds(Shards.windup) + wait))
    if seen.along > 0 and seen.along < far and
        abs(seen.side) < w.units[foe].r + ShardRadius * 0.7:
      return ShardHit(isHit: true, dir: dir, at: wait)
    flown += far

func meeting(a, dirA, b, dirB: Point; at: var Point): bool =
  ## Where two rays cross, if that is at least 1 from both starts.
  let cross = dirA.x * dirB.z - dirA.z * dirB.x
  result = abs(cross) > 0.05
  if result:
    let gap = b - a
    let far = (gap.x * dirB.z - gap.z * dirB.x) / cross
    result = far > 1 and (gap.x * dirA.z - gap.z * dirA.x) / cross > 1
    at = offset(a, dirA, far)

func worthOf(hit: ShardHit; isHeld: bool): float32 =
  if not hit.isHit: result = 0
  elif isHeld: result = 1
  else: result = max(0.15'f32, 1.1 - 0.7 * hit.at)

func shatters(w: World; hit: ShardHit; crack: Crack): bool =
  hit.isHit and w.tick - crack.at < CrackFor and
    abs(turnAngle(hit.dir, crack.dir)) > CrackApart

func aimWorth(b: Bot; w: World; image, foe: UnitId; at: Point; isHeld: bool): float32 =
  ## Both shards, and more when they shatter.
  let me = b.me
  let team = w.units[me].team
  let own = w.shardHit(w.units[me].p, at, foe, team)
  let via = w.shardHit(w.units[image].p, at, foe, team)
  let ownWorth = own.worthOf(isHeld)
  let viaWorth = via.worthOf(isHeld)
  result = ownWorth + viaWorth * ImageShare
  if foe < MaxHeroes:
    if w.shatters(own, w.mira[me].cracks[foe][1]): result += 1.5 * ownWorth
    elif own.isHit and via.isHit and abs(turnAngle(own.dir, via.dir)) > CrackApart:
      result += 1.5 * ownWorth * viaWorth
    elif w.shatters(via, w.mira[me].cracks[foe][0]): result += 1.5 * viaWorth

func addBanks(ways: var Ways; banks: Banks; most: int) =
  for i in 0..<min(most, banks.len): add ways, banks.items[i].dir

func tryAims(b: var Bot; w: World; image, foe: UnitId; plan: var Plan) =
  ## The foe seen from both sides, and where a way of hers crosses one of the
  ## image's.
  let p = w.units[b.me].p
  let q = w.units[image].p
  let isHeld = w.heldFor(foe) > 0
  let first = w.leadShot(p, foe, BankSpeed, Shards.windup)
  let second = w.leadShot(q, foe, BankSpeed, Shards.windup)
  var aims = List[MostAims, Point]()
  add aims, first
  add aims, second
  var ways = Ways()
  var imageWays = Ways()
  add ways, direction(p, first)
  add imageWays, direction(q, second)
  if b.skill > 0.7:
    let most = if b.skill > 1.1: 5 else: 2
    addBanks ways, b.findBanks(w, foe, BankSpeed, Shards.windup), most
    addBanks imageWays, w.bankShots(image, foe, BankSpeed, Shards.windup, most > 2, ShardFar),
      most
  for i in 0..<ways.len:
    for k in 0..<imageWays.len:
      var at = Point()
      if meeting(p, ways.items[i], q, imageWays.items[k], at) and abs(at.x) < 54 and
          abs(at.z) < 30:
        add aims, at
  for i in 0..<aims.len:
    let worth = b.aimWorth(w, image, foe, aims.items[i], isHeld)
    if worth > plan.worth: plan = Plan(at: aims.items[i], worth: worth)

func nearestTo(b: Bot; w: World; p, q: Point; besides: MaybeUnit): MaybeUnit =
  ## To one of the two places.
  result = Nobody
  var best = Far
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    let far = min(distance(w.units[foe].p, p), distance(w.units[foe].p, q))
    if foe != besides and far < best:
      best = far
      result = foe

func throwShards(b: var Bot; w: World; image: UnitId) =
  let p = w.units[b.me].p
  let foe = b.rival
  var plan = Plan()
  if b.skill > 0.5 and not b.isAtPeace:
    let first = b.nearestTo(w, p, w.units[image].p, Nobody)
    if first != Nobody:
      tryAims b, w, image, first, plan
      let second = b.nearestTo(w, p, w.units[image].p, first)
      if second != Nobody: tryAims b, w, image, second, plan
  elif foe != Nobody and b.isFree(w, w.units[foe].p):
    plan = Plan(at: w.units[foe].p, worth: 1)
  if plan.worth >= (if b.rivalFar(w) < 26: 0.7'f32 else: 0.3'f32): press b, w, Q, plan.at

# R

func isDesperate(b: Bot; w: World): bool = b.mood == Flee and w.share(b.me) < 0.3

func covers(p, q: Point; more: float32): bool =
  ## Whether a flip around `p` reaches `q`.
  within(p, q, Flip.radius + more) or within(-p, q, Flip.radius + more)

func eitherSide(p, q: Point): float32 = min(distance(p, q), distance(-p, q))

func canFall(w: World; u: UnitId): bool =
  w.onField(u) and w.units[u].flags * {Air, Under, Untouchable} == {} and
    w.units[u].motion.kind in {MotionKind.Free, Dash, Knock}

func moonWorth(b: Bot; w: World; spot: Point; wait: float32): float32 =
  ## What flipping the moon in `wait` seconds brings: from her own side it
  ## lands on the enemy's.
  let me = b.me
  let team = w.units[me].team
  let ball = w.moonIn(ticks(wait))
  result = 0
  if not w.isLooseMoon: return
  let reaches =
    if b.isDesperate(w): covers(spot, ball, MoonRadius - 1)
    else:
      eitherSide(w.units[me].p, w.units[MoonPlace].p) < 14 and
        eitherSide(w.units[me].p, ball) <
          Flip.radius + MoonRadius + 3 - w.units[MoonPlace].v.length * 0.25
  let left = seconds(w.moon.until - w.tick) - wait
  let isLate = left < 0.25 or (w.comesAt(team) and w.hitsIn < ticks(wait + 0.1))
  if reaches and not isLate:
    let deep = -ball.x * ahead(team)
    let heat = w.moonHeat
    if deep > 1 and left < 1.2: result = 3
    elif deep > 12 - 8 * heat: result = max(deep / 7, heat)
    elif deep < -8: result = -3

func fallWorth(b: Bot; w: World; u: UnitId; spot: Point; wait: float32): float32 =
  ## What it brings to send this enemy across.
  let me = b.me
  let p = w.units[u].p
  let held = seconds(w.heldFor(u))
  let chases = w.units[u].v.dot(direction(p, w.units[me].p)) > 2
  var there = offset(p, w.units[u].v, wait * 0.5)
  if held > 0: there = p
  elif chases: there = p + spot - w.units[me].p
  result = 0
  if covers(spot, there, -1.3) and not within(there, -there, 16) and
      canArrive(-there, w.units[u].team):
    if chases and b.mood == Flee: result = 1.4
    else:
      let isSure = held > 0 and
        covers(spot, there, -max(0'f32, wait - held) * w.units[u].stats.speed)
      var place: float32 = 0.3
      if -there.x * ahead(w.units[me].team) > 8: place = 1.4
      elif b.mood == Ball: place = 0.9
      if b.friends.countWithin(w, -there, 9) > 0: place += 0.7
      result = place * (if isSure: 1'f32 else: 0.4'f32)

func flipWorth(b: Bot; w: World): float32 =
  ## The moon and everybody it would send across.
  let me = b.me
  let p = w.units[me].p
  let goal = Cores[other(w.units[me].team)]
  let wait = seconds(Flip.windup) + 0.1 + FlipWarn
  let spot = offset(p, direction(p, goal),
    min(distance(p, goal), w.units[me].stats.speed * wait * 0.85))
  result = b.moonWorth(w, spot, wait)
  let isForMoon = result > 1
  for i in 0..<b.foes.len:
    if w.canFall(b.foes.items[i]): result += b.fallWorth(w, b.foes.items[i], spot, wait)
  if not isForMoon:
    for i in 0..<b.friends.len:
      let friend = b.friends.items[i]
      let there = offset(w.units[friend].p, w.units[friend].v, wait * 0.5)
      if w.canFall(friend) and covers(spot, there, -1.3) and not within(there, -there, 16) and
          canArrive(-there, w.units[friend].team):
        result -= 0.7

func walkToFlip(b: var Bot; w: World; image: UnitId) =
  ## Where to go for the next flip, or for the one under way.
  let me = b.me
  let p = w.units[me].p
  let q = w.units[image].p
  let ball = w.units[MoonPlace].p
  if b.mood != Flee and w.share(me) > 0.35 and w.moonHeat == 1 and b.isReady(w, R):
    for i in 0..<b.foes.len:
      let foe = b.foes.items[i]
      let at = w.units[foe].p
      if w.canFall(foe) and within(at, p, 18) and
          not within(at, ball, Flip.radius + MoonRadius + 1):
        go b, w, offset(at, direction(at, p), 3)
        break
  if w.mira[me].flipAt > w.tick and not b.isDesperate(w):
    let isForMoon = w.isLooseMoon and min(distance(ball, p), distance(ball, q)) < 22
    var isAny = isForMoon
    var at = offset(ball, w.units[MoonPlace].v, 0.3)
    if not isForMoon:
      var best = Far
      for i in 0..<b.foes.len:
        let foe = b.foes.items[i]
        let far = min(distance(w.units[foe].p, p), distance(w.units[foe].p, q))
        if w.heldFor(foe) > 0 and far < best:
          best = far
          at = w.units[foe].p
          isAny = true
    if isAny:
      if distance(at, p) >= distance(at, q): at = -at
      go b, w, offset(at, direction(at, p), if isForMoon: MoonRadius + 2 else: 4.5'f32)

# SPACE

func crowd[N: static int](w: World; list: List[N, UnitId]; p: Point): float32 =
  result = 0
  for i in 0..<list.len: result += max(0'f32, 1 - distance(w.units[list.items[i]].p, p) / 14)

func threat(b: Bot; w: World; p: Point): float32 =
  w.crowd(b.foes, p) - w.crowd(b.friends, p) * 0.5

func anyWeak(b: Bot; w: World; p: Point; r: float32): bool =
  result = false
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    if w.share(foe) < 0.3 and within(w.units[foe].p, p, r): return true

func isBetterThere(b: Bot; w: World; q: Point; here, there: float32): bool =
  ## Whether the other side offers a better push on the moon or a kill.
  let p = w.units[b.me].p
  let ball = w.units[MoonPlace].p
  let toGoal = direction(ball, Cores[other(w.units[b.me].team)])
  if b.mood == Ball:
    result = w.isLooseMoon and
      (direction(p, ball).dot(toGoal) < 0.1 or not within(p, ball, 18)) and
      direction(q, ball).dot(toGoal) > 0.5 and within(q, ball, 13) and there < here + 0.8
  else: result = there < 1.1 and b.anyWeak(w, q, 8) and not b.anyWeak(w, p, 11)

func trade(b: var Bot; w: World; image: UnitId): bool =
  ## Changes sides, back again, or glides away.
  let me = b.me
  let p = w.units[me].p
  let q = w.units[image].p
  let life = w.share(me)
  let far = b.rivalFar(w)
  let isBack = w.heroes[me].again[Space].again == MiraTradeBack
  let canPress = b.isReady(w, Space)
  let trades = (canPress or isBack) and not within(p, q, TradeNear) and
    canArrive(q, w.units[me].team)
  result = false
  if trades:
    let here = b.threat(w, p)
    let there = b.threat(w, q)
    let isPressed = (b.mood == Flee and far < 9) or (isBack and life < 0.4) or
      (b.skill > 0.9 and life < 0.6 and b.mood in {Fight, Chase} and
      b.isInDanger(w, ticks(0.3)))
    result = (isPressed and there < here - 0.2) or
      (b.skill > 0.6 and not isBack and life > 0.45 and b.mood != Flee and
      b.isBetterThere(w, q, here, there))
    if result: press b, w, Space, q
  elif canPress and b.mood == Flee and far < 7:
    press b, w, Space, b.wayOut(w, 9)
    result = true

func thinkMira*(b: var Bot; w: World) =
  let me = b.me
  if not w.props.has(w.mira[me].image): return
  let image = unitOf(w.mira[me].image)
  if b.isReady(w, R):
    let least = if w.share(me) < 0.45 and b.rivalFar(w) < 8: 1.3'f32 else: 2'f32
    if b.flipWorth(w) >= min(least, 2 - 1.65 * w.moonHeat):
      press b, w, R, w.units[me].p
      return
  walkToFlip b, w, image
  if not b.trade(w, image) and b.isReady(w, Q): throwShards b, w, image
