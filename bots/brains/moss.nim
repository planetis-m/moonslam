## When Moss uses what.

import std/math
import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, moon, motion, state]
import ../[bot, foresee, team, tools]

const
  FriendsNear: float32 = 24
  SpinFar: float32 = 9
  HedgeWays = 16
  MostWays = 12

type
  Scene = object
    friends: List[2, UnitId]  ## on the field and near
    gap: float32              ## to the moon
    heat: float32

  Line = object
    ## A hedge that could grow, and on which side of it the enemy's core is.
    p, dir: Point
    side: float32

# Q

func meets(w: World; u: UnitId; start, dir: Point; far, flown: float32): float32 =
  ## How far along this leg of its way a seed meets `u`, or `Far`.
  let time = 0.2 + (flown + min(far, distance(start, w.units[u].p))) / BankSpeed
  let at = relative(start, dir, offset(w.units[u].p, w.units[u].v, time))
  result =
    if at.along > 0 and at.along < far and abs(at.side) < w.units[u].r + 0.5: at.along
    else: Far

func fading(far: float32): float32 = 1 / (1 + 0.8 * far / BankSpeed)

func seedWorth(b: Bot; w: World; s: Scene; dir: Point): float32 =
  ## What a seed thrown along `dir` heals, and hurts at the end.
  let me = b.me
  let power = w.slotDamage(Origin(unit: me, slot: Q))
  let way = w.bouncePath(w.units[me].p, dir, BankRange, BankPad, w.units[me].team,
    int(BankBounces))
  var healed = Bits(0)
  var flown: float32 = 0
  result = 0
  for i in 1..<way.len:
    let start = way.items[i - 1]
    let far = distance(start, way.items[i])
    let leg = direction(start, way.items[i])
    var stop = Far
    for k in 0..<b.foes.len:
      stop = min(stop, w.meets(b.foes.items[k], start, leg, far, flown))
    for k in 0..<s.friends.len:
      let friend = s.friends.items[k]
      let at = w.meets(friend, start, leg, far, flown)
      if friend notin healed and at < stop:
        incl healed, friend
        let heal = power * (1 + min(BankMost, float32(i - 1) * BankPerBounce))
        result += min(heal, w.units[friend].stats.maxHp - w.units[friend].hp) *
          fading(flown + at)
    if stop < Far: return result + power * 1.2 * fading(flown + stop)
    flown += far

func addBanks(ways: var List[MostWays, BankShot]; banks: Banks) =
  for i in 0..<min(3, banks.len): add ways, banks.items[i]

func throwSeed(b: var Bot; w: World; s: Scene) =
  ## Through a hurt friend, or at the foe.
  let me = b.me
  let foe = b.rival
  let windup = Heroes[Moss].abilities[Q].windup
  var ways = List[MostWays, BankShot]()
  if foe != Nobody and b.rivalFar(w) < 36 and b.mood != Walk:
    addBanks ways, b.findBanks(w, foe, BankSpeed, windup)
  for i in 0..<s.friends.len:
    let friend = s.friends.items[i]
    if w.units[friend].stats.maxHp - w.units[friend].hp > 70:
      addBanks ways, b.findBanks(w, friend, BankSpeed, windup)
  var best = w.slotDamage(Origin(unit: me, slot: Q)) * 0.6
  var pick = -1
  for i in 0..<ways.len:
    if b.skill >= 0.7 or ways.items[i].bounces == 0:
      let worth = b.seedWorth(w, s, ways.items[i].dir)
      if worth > best:
        best = worth
        pick = i
  if pick >= 0: press b, w, Q, offset(w.units[me].p, ways.items[pick].dir, 10)

# R

func cutsBehind(b: Bot; w: World; s: Scene): bool =
  ## Whether to shut out the enemies left behind while the moon rolls at their
  ## core.
  let me = b.me
  let p = w.units[me].p
  let team = w.units[me].team
  let ball = w.units[MoonPlace].p
  let goal = Cores[other(team)]
  let ahead = direction(p, goal)
  var behind = 0
  var isChased = false
  for i in 0..<b.foes.len:
    let foe = w.units[b.foes.items[i]].p
    if relative(p, ahead, foe).along < -1:
      inc behind
      if within(foe, ball, 18): isChased = true
  let near = 9 + 12 * s.heat
  let isPushed = within(p, ball, near) or s.friends.countWithin(w, ball, near) > 0
  result = w.isLooseMoon and b.skill > 0.6 and (s.heat == 1 or (behind > 1 and isChased)) and
    within(ball, goal, 30 + 8 * s.heat) and
    relative(p, ahead, ball).along > MoonRadius + 1.5 and isPushed and
    not w.comesAt(team) and
    (w.moon.ahead.side == NoTeam or w.hitsIn > ticks(1.5))

func sideIn(line: Line; w: World; u: UnitId; time: float32): float32 =
  ## How far on the good side it will be.
  relative(line.p, line.dir, offset(w.units[u].p, w.units[u].v, time)).side * line.side

func catches(b: Bot; w: World; s: Scene; line: Line; foe: UnitId): float32 =
  ## What it is worth to have this one alone on our side.
  let life = w.share(foe)
  let side = line.sideIn(w, foe, 0.5)
  var hasHelp = false
  for i in 0..<s.friends.len:
    let friend = s.friends.items[i]
    if w.share(friend) > 0.3 and within(w.units[friend].p, w.units[foe].p, 10): hasHelp = true
  let isSure = life < 0.45 + 0.15 * b.skill + 0.3 * s.heat and hasHelp and side > -9 and
    side - line.sideIn(w, foe, 0) > 1.2
  result = if isSure: 2 - life else: 0'f32

func health(w: World; list: List[3, UnitId]): float32 =
  result = 0
  for i in 0..<list.len: result += w.units[list.items[i]].hp

func cutBetween(b: var Bot; w: World; s: Scene): bool =
  ## Cuts one weak enemy off from the others, or all of them from hurt friends.
  result = false
  let me = b.me
  let p = w.units[me].p
  var near = List[3, UnitId]()
  for i in 0..<b.foes.len:
    if near.len < 3 and within(w.units[b.foes.items[i]].p, p, 18): add near, b.foes.items[i]
  if near.len < 2: return
  var us = List[3, UnitId]()
  add us, me
  for i in 0..<s.friends.len: add us, s.friends.items[i]
  var hurt: float32 = 0
  for i in 0..<us.len:
    let h = us.items[i]
    if w.share(h) < 0.35 + 0.2 * s.heat and near.countWithin(w, w.units[h].p, 12) > 1:
      hurt += 0.7
  let isWeaker = w.health(us) < w.health(near) * (0.8 + 0.4 * s.heat)
  let goal = Cores[other(w.units[me].team)]
  var best: float32 = 0
  var way = Point()
  for i in 0..<HedgeWays:
    let dir = headingDir(float32(i) / float32(HedgeWays) * Pi)
    let line = Line(p: p, dir: dir,
      side: if relative(p, dir, goal).side < 0: -1'f32 else: 1'f32)
    var isOnLine = false
    var inside = 0
    var caught = Nobody
    for k in 0..<near.len:
      let side = line.sideIn(w, near.items[k], 0.5)
      if abs(side) < 1.8: isOnLine = true
      if side < 0:
        if inside == 0: caught = near.items[k]
        inc inside
    var worth: float32 = 0
    if not isOnLine:
      if inside == 1: worth = b.catches(w, s, line, asUnit(caught))
      elif inside == 0 and isWeaker:
        worth = hurt
        for k in 0..<us.len:
          if line.sideIn(w, us.items[k], 0.5) >= 1.5: worth = 0
    if worth > best:
      best = worth
      way = dir
  result = best > 0
  if result: press b, w, R, offset(p, way, 10)

func growHedge(b: var Bot; w: World; s: Scene): bool =
  ## In front of the moon first of all.
  let me = b.me
  let p = w.units[me].p
  let team = w.units[me].team
  let ball = w.units[MoonPlace].p
  let v = w.units[MoonPlace].v
  let speed = v.length
  let home = Cores[team]
  result = false
  if w.isLooseMoon and speed > 3 - s.heat and within(ball, home, 28 + 8 * s.heat):
    let way = normalized(v)
    let ahead = (p - ball).dot(way)
    if way.dot(direction(ball, home)) > 0.9 - 0.3 * s.heat and
        ahead > MoonRadius + 1.2 + speed * 0.5 and
        ahead < distance(ball, home) - CoreRadius - 1:
      press b, w, R, offset(p, perpendicular(way), 10)
      return true
  if b.mood != Walk:
    if b.cutsBehind(w, s):
      press b, w, R, offset(p, perpendicular(direction(p, Cores[other(team)])), 10)
      result = true
    else: result = b.cutBetween(w, s)

# SPACE

func sendShotBack(b: var Bot; w: World): bool =
  ## Spins into a bank shot that is about to hit, or away from it.
  let me = b.me
  let p = w.units[me].p
  result = false
  for i in 0..<w.shots.top:
    if w.shots.place[i] in {New, Used} and w.shots.items[i].team != w.units[me].team and
        w.shots.items[i].banks and not w.shots.items[i].under:
      let dir = w.shots.items[i].dir
      let at = relative(w.shots.items[i].p, dir, p)
      if at.along > 2 and at.along < 9 and
          abs(at.side) < w.shots.items[i].r + w.units[me].r:
        let runs = b.rivalFar(w) < 6 and w.share(me) < 0.5
        press b, w, Space, if runs: b.wayOut(w, SpinFar) else: offset(p, dir, -SpinFar)
        return true

func spin(b: var Bot; w: World; s: Scene): bool =
  let me = b.me
  let p = w.units[me].p
  let ball = w.units[MoonPlace].p
  let goal = Cores[other(w.units[me].team)]
  if b.skill > 0.9 and b.sendShotBack(w): return true
  if b.mood == Flee and b.rivalFar(w) < 6:
    press b, w, Space, b.wayOut(w, SpinFar)
    return true
  if w.moon.phase == Up and not w.moon.warned and b.skill > 0.6 and w.share(me) > 0.35:
    for i in 0..<b.foes.len:
      let foe = w.units[b.foes.items[i]].p
      if within(foe, p, 7.5):
        for k in 0..<s.friends.len:
          let friend = s.friends.items[k]
          if within(w.units[friend].p, foe, 3.5) and w.share(friend) < 0.5:
            press b, w, Space, foe
            return true
  result = b.mood == Ball and w.isLooseMoon and s.gap < 6 and within(ball, goal, 34) and
    direction(p, ball).dot(direction(ball, goal)) > (if b.skill > 0.8: 0.93'f32 else: 0.8'f32)
  if result: pressOnMoon b, w, Space

func thinkMoss*(b: var Bot; w: World) =
  let me = b.me
  let p = w.units[me].p
  let ball = w.units[MoonPlace].p
  var s = Scene(gap: distance(p, ball) - MoonRadius - w.units[me].r, heat: w.moonHeat)
  for i in 0..<b.friends.len:
    if within(w.units[b.friends.items[i]].p, p, FriendsNear): add s.friends, b.friends.items[i]
  # If the moon comes at his core and he can spin into it, he waits for that.
  if w.isLooseMoon and w.comesAt(w.units[me].team) and b.isReady(w, Space) and s.gap < 8 and
      b.isFree(w, ball):
    return
  if b.isReady(w, R) and b.growHedge(w, s): return
  if b.isReady(w, Space) and b.spin(w, s): return
  if b.isReady(w, Q): throwSeed b, w, s
