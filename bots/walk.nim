## Where a bot wants to stand, and which way it walks there: twenty directions
## are compared by where they lead, what they keep away from and what hurts.

import std/math
import ../core/[points, pools, ticks]
import ../game/[arena, defs, moon, motion, state]
import bot, foresee, jobs, look, nav, team

const
  WayCount = 20
  # How far to turn around the moon so that friends have room behind it
  RoundTurn: float32 = 0.6
  BesidePlayer: float32 = 0.75 ## in melee
  BesideFar: float32 = 0.6

  StepSeconds: float32 = 0.3  ## how far ahead a direction is judged
  FriendNear: float32 = 4.8
  MostDanger: float32 = 2
  VentSaves: float32 = 0.8
  StuckAfter = ticks(0.7)
  UnstickFor = ticks(0.5)
  StoodFor = ticks(0.32)      ## before it walks again for a small reason
  TurnedFor: float32 = 0.7    ## seconds in which it doesn't like to turn again
  HiddenAfter = ticks(0.5)    ## a foe behind a wall is walked at

type
  Stand = object
    ## Where to walk and what to mind on the way.
    at: Point
    r: float32                ## near enough
    isHere: bool              ## it stands well already
    pull: float32             ## how much `at` counts
    off: MaybeUnit               ## keep `gap` from it, as firmly as `hold`
    gap, hold: float32
    weave: float32            ## how much to walk around it
    rolls: bool               ## straight on, into the moon

proc makeWays(): array[WayCount, Point] =
  result = default(array[WayCount, Point])
  for i in 0..<WayCount: result[i] = headingDir(float32(i) * Pi * 2 / float32(WayCount))

let Ways*: array[WayCount, Point] = makeWays()

# Beside others

func apart(b: Bot; w: World; p, dir: Point; r: float32): Point =
  ## Turns `dir`, the side of `p` to stand on, away from friends there.
  result = dir
  for i in 0..<b.friends.len:
    let friend = b.friends.items[i]
    if within(w.units[friend].p, p, r + 2):
      let turn = turnAngle(result, direction(p, w.units[friend].p))
      let over = w.gapTo(friend) / r - abs(turn)
      if over > 0:
        let isLeft = turn > 0 or (turn == 0 and b.me > friend)
        let much: float32 = if w.heroes[friend].isHuman: 1 else: 0.6
        result = rotated(result, (if isLeft: -over else: over) * much)

func aside(b: Bot; p, dir: Point; r, gap: float32): Point =
  ## The same, away from enemies.
  result = dir
  for i in 0..<b.others.len:
    let turn = turnAngle(result, direction(p, b.others.items[i].p))
    let over = gap / r - abs(turn)
    if over > 0 and within(b.others.items[i].p, p, r + 2):
      result = rotated(result, if turn > 0: -over else: over)

func wing(b: Bot; w: World; ball, dir: Point): float32 =
  ## How far to turn around the moon so that friends have room behind it.
  let melee = w.isMelee(b.me)
  let own = turnAngle(dir, direction(w.units[b.me].p, ball, dir))
  var players = 0
  var bots = 0
  var before = 0
  var playersTurn: float32 = 0
  var botTurn: float32 = 0
  for i in 0..<b.friends.len:
    let friend = b.friends.items[i]
    if within(w.units[friend].p, ball, 17):
      let turn = turnAngle(dir, direction(w.units[friend].p, ball, dir))
      if w.heroes[friend].isHuman:
        playersTurn += turn
        inc players
      else:
        if bots == 0: botTurn = turn
        if turn < own: inc before
        inc bots
  if players > 0:
    var isLeft = false
    if bots > 0: isLeft = own < botTurn
    elif players > 1: isLeft = playersTurn > 0
    else: isLeft = own < playersTurn
    result = (if melee: BesidePlayer else: BesideFar) * (if isLeft: -1'f32 else: 1'f32)
  else:
    result = (float32(before) - float32(bots) / 2) * RoundTurn *
      (if melee: 1'f32 else: 0.7'f32)

# In a fight and at the crab

func canHit*(w: World; me: HeroId; u: UnitId): bool =
  ## Whether nothing stands between a hero and what it attacks.
  w.isClear(w.units[me].p, w.units[u].p, if w.isMelee(me): NoTeam else: w.units[me].team)

func reachFor(w: World; me: HeroId): float32 = w.units[me].stats.range + w.units[me].r

func besiege(b: Bot; w: World; s: var Stand) =
  ## Stand where the crab can be hit.
  let me = b.me
  let p = w.units[me].p
  let crab = w.units[CrabPlace].p
  let r = w.units[CrabPlace].r
  let far = if w.canHit(me, CrabPlace): r + w.reachFor(me) - 0.7 else: r + w.units[me].r + 0.6
  let side = direction(crab, p)
  let free = b.aside(crab, b.apart(w, crab, side, far), far, 4.4)
  s.at = offset(crab, free, far)
  s.r = 0.2
  s.isHere = within(p, crab, far + 0.5) and side.dot(free) > 0.97

func guard(b: Bot; t: TeamView; w: World; s: var Stand) =
  ## On the enemy's side of the crab.
  let crab = w.units[CrabPlace].p
  let far = w.units[CrabPlace].r + 2.4
  let foe = t.closestTo(w, crab, 18, ticks(3))
  let threat = if foe != Nobody: w.guess(t.seen[foe]) else: Cores[other(t.team)]
  var side = b.apart(w, crab, direction(crab, threat), far)
  if b.isAtPeace: side = b.aside(crab, side, far, 6)
  s.at = offset(crab, side, far)
  s.r = if b.isAtPeace: 0.6 else: 1.4

func takeStance(b: Bot; w: World; s: var Stand) =
  ## The distance to keep in a fight.
  let me = b.me
  let foe = asUnit(b.foe)
  let reach = w.reachFor(me) + w.units[foe].r
  let theirs = w.reachOf(foe)
  s.off = foe
  s.at = w.units[foe].p
  s.isHere = true
  s.weave = 0.25 + 0.2 * min(1.5'f32, b.skill)
  s.hold = 0.26
  if w.isMelee(me):
    if b.isHot:
      s.gap = max(w.units[me].r + w.units[foe].r + 0.2, reach - 0.8)
      s.hold = 0.34
      s.weave *= 0.6
    else: s.gap = theirs + (if w.isMelee(foe): 2.4'f32 else: 1'f32)
  else:
    s.gap = min(reach - 0.5, max(reach * (0.6 + 0.2 * min(1.3'f32, b.skill)), theirs + 0.8))
    if w.heroes[me].readyAt[Slot.Basic] - w.tick > ticks(0.2) and w.isMelee(foe) and b.skill > 0.6:
      s.gap += 1.6
  if b.mood == Chase:
    s.gap = min(s.gap, reach * 0.7)
    s.weave *= 0.4

# At the moon

func rollIt(b: Bot; w: World; ball, goal: Point; s: var Stand) =
  ## Khep walks into it.
  let me = b.me
  let p = w.units[me].p
  let way = direction(p, ball, goal)
  let gap = MoonRadius + w.units[me].r
  s.pull = if w.share(me) > 0.5: 2.2 else: 1.3
  s.rolls = within(p, ball, gap + 0.6) and way.dot(goal) > 0.3
  if s.rolls: s.at = offset(p, way + goal, 2)
  else:
    var isWithPlayer = false
    for i in 0..<b.friends.len:
      if w.heroes[b.friends.items[i]].isHuman and
          within(w.units[b.friends.items[i]].p, ball, 17):
        isWithPlayer = true
    let back = if isWithPlayer: rotated(goal, b.wing(w, ball, goal)) else: goal
    s.at = offset(w.moonIn(ticks(0.3)), back, -(gap + 0.2))
    s.r = 0.3

func isCrowded(b: Bot; w: World): bool =
  result = b.way != Point()
  for i in 0..<b.friends.len:
    let friend = b.friends.items[i]
    if within(w.units[friend].p, w.units[b.me].p, w.gapTo(friend)): return true

func standAtMoon(b: Bot; w: World; s: var Stand) =
  ## Behind the moon, seen from where it should go.
  if not w.units[MoonPlace].alive:
    s.at = b.job.at
    return
  let me = b.me
  let p = w.units[me].p
  let team = w.units[me].team
  let ball = w.units[MoonPlace].p
  let v = w.units[MoonPlace].v
  let goal = pushDir(v, goalDir(team, ball, v, if b.taste < 0.5: 1'f32 else: -1'f32), 0)
  if w.pushesMoon(me):
    rollIt b, w, ball, goal, s
    return
  let melee = w.isMelee(me)
  let turn = b.wing(w, ball, goal)
  var far = MoonRadius + w.units[me].r
  if not melee: far += 4.5
  elif turn != 0: far += 1.5
  else: far += 0.8
  let push = -b.apart(w, ball, rotated(-goal, turn + b.sense), far)
  s.at = offset(w.moonIn(ticks(0.25)), push, -far)
  s.r = if melee: 0.5 else: 0.9
  s.isHere = false
  if (p.x - ball.x) * ahead(team) > 0.5:
    # On the wrong side of it.
    s.r = 0.8
    s.pull = 1.35
    s.off = Nobody
  elif within(p, ball, far + (if melee: 0.6'f32 else: 1'f32)) and
      direction(p, ball, w.units[me].face).dot(push) >
        (if b.isCrowded(w): 0.98'f32 else: 0.94'f32):
    s.isHere = true
    s.off = Nobody

# Where to be

func stroll(b: Bot; at: Point; s: var Stand) =
  s.at = at + b.stroll
  s.r = 0.4
  s.isHere = false

func standForJob(b: Bot; t: TeamView; w: World; fights: bool; s: var Stand) =
  let me = b.me
  let p = w.units[me].p
  let crab = w.units[CrabPlace].p
  let isCrabHere = w.units[CrabPlace].alive
  case b.job.kind
  of PlayMoon: standAtMoon b, w, s
  of TakeCrab:
    if isCrabHere and within(b.job.at, crab, 4):
      s.isHere = false
      besiege b, w, s
    else: stroll b, b.job.at, s
  of GuardCrab:
    if isCrabHere:
      if fights:
        if not within(p, crab, 11):
          s.at = crab
          s.r = 8
          s.pull = 1
          s.isHere = false
      elif w.units[CrabPlace].team == t.team: guard b, t, w, s
      else: besiege b, w, s
  of JoinFriend:
    if w.onField(asUnit(b.job.unit)):
      let friend = w.units[b.job.unit].p
      let foe = t.closestTo(w, friend, 14, ticks(2))
      s.at = friend
      s.r = 3
      s.isHere = false
      if foe != Nobody:
        let at = w.guess(t.seen[foe])
        if b.isHot:
          s.at = at
          s.r = w.reachFor(me) - 1
        elif not w.isMelee(me): s.at = offset(friend, direction(at, friend), 2)
    if fights: s.pull = 0.25
  of Hunt:
    if t.seen[b.job.unit].isKnown:
      s.at = w.guess(t.seen[b.job.unit])
      s.r = max(1.2'f32, w.reachFor(me) - 1)
      s.isHere = false
  of AwaitMoon, Rest: stroll b, b.job.at, s
  of NoJob: discard

func standSomewhere(b: var Bot; t: TeamView; w: World): Stand =
  let me = b.me
  let p = w.units[me].p
  let foe = b.foe
  result = Stand(at: p, r: 0.6, pull: 1, off: Nobody)
  if b.mood == Flee:
    let to = b.refuge(t, w)
    result.at = if within(p, to, 2.5): to + b.stroll else: to
    result.pull = 1.1
    result.off = foe
    result.gap = 16
    result.hold = 0.05
    return
  if b.isLed or w.tick < b.errand.until:
    result.at = if b.isLed: b.ledTo else: b.errand.at
    result.r = if b.isLed: 1.2 else: 1
    result.pull = 1.3
    return
  let fights = foe != Nobody and b.mood in {Fight, Chase}
  if fights: takeStance b, w, result
  if b.job.kind == NoJob: return
  if b.isAtPeace and foe != Nobody and w.isMelee(foe) and b.bout.foe != Nobody:
    result.off = foe
    result.gap = w.reachOf(foe) + 0.8
    result.hold = 0.2
  if fights:
    result.pull = 0.3
    if b.mood == Chase:
      result.r = max(1'f32, w.reachFor(me) - 1)
      result.isHere = false
      result.pull = 0.8
  standForJob b, t, w, fights, result
  if not fights or b.job.kind == PlayMoon or not b.isHot or w.canHit(me, asUnit(foe)):
    b.clearAt = w.tick
  elif w.tick - b.clearAt > HiddenAfter:
    result.at = w.units[foe].p
    result.r = 1
    result.isHere = false
    result.pull = 1
    result.hold *= 0.3
    result.weave = 0

# Walking

func wander(b: var Bot; w: World) =
  ## The small changes of mind that keep a bot from standing stiffly.
  if w.tick > b.weaveUntil:
    if b.roll >= 0.5: b.weave = -b.weave
    b.weaveUntil = w.tick + ticks(0.55 + b.roll * 0.9)
  if b.roll < 0.06:
    let x = b.gauss
    b.miss = point(x, b.gauss)
    b.sense = b.gauss * clamp(0.42 - 0.26 * b.skill, 0.02, 0.35)
  if w.tick > b.strollUntil:
    b.strollUntil = w.tick + ticks(0.9 + b.roll * 0.9)
    let side: float32 = if b.stroll.z > 0 or (b.stroll.z == 0 and b.taste > 0.5): -1 else: 1
    let x = (b.roll - 0.5) * 1.4
    b.stroll = point(x, side * (0.8 + b.roll * 0.8))

func cost(d: Danger; w: World; p, dir: Point; speed: float32): float32 =
  ## How much a danger speaks against walking along `dir`.
  let soon = seconds(d.at - w.tick)
  let t = clamp(soon, 0.1, 1)
  var q = offset(p, dir, speed * t)
  var deep = d.depth(q)
  if seconds(d.until - w.tick) > t + 0.2:
    q = offset(q, dir, speed * StepSeconds)
    deep = max(deep, d.depth(q))
  result =
    if deep > -0.35: d.hurts * min(MostDanger, deep + 0.7) * (if soon < 0.9: 2.4'f32 else: 1.2'f32)
    else: 0

type
  Choice = object
    ## What all directions are judged by.
    s: Stand
    ahead: Point              ## zero when it needn't go anywhere
    offAt: Point              ## where `s.off` will be
    pace: float32             ## how much it likes to go on as before
    dangers: Dangers          ## those it is aware of

func rate(b: Bot; w: World; c: Choice; dir: Point): float32 =
  ## How good it is to walk along `dir`, or for zero to stand still.
  let me = b.me
  let p = w.units[me].p
  let speed = w.units[me].stats.speed
  let stands = dir == Point()
  let isGoing = c.ahead != Point()
  if stands: result = if isGoing: -0.35 else: 0.12
  else:
    result = if isGoing: c.s.pull * dir.dot(c.ahead) else: -0.12
    let free = openAhead(p, dir, 2.2, w.units[me].r * 0.9)
    if free < 2.1: result -= (2.2 - free) * 0.6
    result += (if isGoing: c.pace else: 0.1'f32) * dir.dot(b.way)
    if c.s.weave != 0 and c.s.off != Nobody:
      let around = perpendicular(c.offAt - p)
      result -= c.s.weave * b.weave * dir.dot(around) / max(1'f32, around.length)
    if w.units[CrabPlace].alive and within(w.units[CrabPlace].p, p, 5):
      let over = w.units[CrabPlace].r + w.units[me].r + 0.3 -
        distance(w.units[CrabPlace].p, offset(p, dir, 1.2))
      if over > 0: result -= over * 1.1
  if c.s.off != Nobody:
    let over = distance(offset(p, dir, speed * StepSeconds), c.offAt) - c.s.gap
    let isFine = abs(over) < 0.4 or (over > 0 and (b.mood == Flee or b.isAtPeace))
    if not isFine: result -= min(6'f32, abs(over)) * c.s.hold
  for i in 0..<c.dangers.len: result -= c.dangers.items[i].cost(w, p, dir, speed)
  for i in 0..<b.friends.len:
    let friend = b.friends.items[i]
    if within(w.units[friend].p, p, FriendNear):
      let over = w.gapTo(friend) - distance(w.units[friend].p, offset(p, dir, 1.4))
      if over > 0: result -= over * (if w.heroes[friend].isHuman: 0.42'f32 else: 0.24'f32)

func viaVent(p, goal: Point): Point =
  ## A vent on the way, if it saves enough.
  result = goal
  let far = distance(p, goal)
  if far > 24:
    for i in 0..<len(TheArena.vents):
      let vent = TheArena.vents[i]
      if distance(p, vent.p) + 6 + distance(offset(vent.p, vent.dir, vent.dist), goal) <
          far * VentSaves:
        return vent.p

func watchFeet(b: var Bot; w: World) =
  ## Notices that it walks and gets nowhere.
  let me = b.me
  let p = w.units[me].p
  let walks = b.heading != Point() and w.units[me].motion.kind == Free and
    w.heroes[me].casting.slot == Basic and w.units[me].flags * {Stun, Root, Air} == {}
  if not walks or not within(p, b.spot, 0.6):
    b.spot = p
    b.spotAt = w.tick
  elif w.tick - b.spotAt > StuckAfter:
    b.unstickUntil = w.tick + UnstickFor
    b.spotAt = w.tick
    b.weave = -b.weave
    forget b.feet

func step*(b: var Bot; t: TeamView; w: World) =
  ## Chooses which way to walk.
  let me = b.me
  let p = w.units[me].p
  wander b, w
  var c = Choice(s: b.standSomewhere(t, w))
  let goal = if c.s.pull >= 1: viaVent(p, c.s.at) else: c.s.at
  let was = b.way
  if c.s.rolls: c.ahead = direction(p, goal)
  elif not c.s.isHere:
    c.ahead = b.feet.toward(w, p, goal, t.team,
      if was != Point(): c.s.r else: c.s.r * 1.5 + 0.3)
  watchFeet b, w
  let isStuck = w.tick < b.unstickUntil
  if isStuck:
    c.ahead = rotated(if was != Point(): was else: w.units[me].face, b.weave * 1.9)
  if c.s.off != Nobody: c.offAt = w.leadShot(p, c.s.off, BankSpeed)
  var isSafe = true
  for i in 0..<b.dangers.len:
    if b.dangers.items[i].at - w.tick < ticks(1.4) and b.isAware(w, b.dangers.items[i].id):
      add c.dangers, b.dangers.items[i]
      if b.dangers.items[i].depth(p) > -0.6: isSafe = false
  let isClose = c.ahead == Point() or within(p, goal, c.s.r * 2 + 1.5)
  if was == Point() and w.tick - b.stoodAt < StoodFor and not isStuck and b.mood != Flee and
      isClose and isSafe:
    return
  c.pace = 0.26 + max(0'f32, 1 - seconds(w.tick - b.turnedAt) / TurnedFor) * 1.1
  var best = b.rate(w, c, Point())
  b.way = Point()
  for i in 0..<WayCount:
    let score = b.rate(w, c, Ways[i])
    if score > best:
      best = score
      b.way = Ways[i]
  if b.way != Point() and c.ahead != Point() and
      w.meetsWall(p, offset(p, b.way, 1.6), t.team, w.units[me].r):
    b.way = c.ahead
  if was != Point():
    if b.way == Point(): b.stoodAt = w.tick
    elif was.dot(b.way) < -0.15: b.turnedAt = w.tick
