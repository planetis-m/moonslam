## When Laika uses what.

import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, moon, motion, state]
import ../[bot, tools]

const
  Speed: float32 = 20         ## of a satellite
  Half: float32 = 2.2         ## of the strip it hits
  LineEnd: float32 = 0.6
  LeavesFor = ticks(0.7)
  JetFor: float32 = 0.42
  CrashOthers: float32 = 0.6
  BehindMoon: float32 = 3.4
  Launch = Heroes[Laika].abilities[Q]
  Jet = Heroes[Laika].abilities[Space]
  Home = Heroes[Laika].abilities[R]
  HomeWait = Home.windup + ticks(0.05)
  MostTargets = MostFoes + 3
  MostWays = MostFoes + 2

type Targets = object
  ## Whom R might hit, and where they will be by then.
  foes: List[MostTargets, UnitId]
  spots: List[MostTargets, Point]

# Her satellites

func isMine(w: World; i: PropId; h: HeroId): bool =
  w.props.place[i] in {New, Used} and w.props.items[i].kind == LaikaSputnik and
    w.props.items[i].owner == h and not w.props.items[i].satellite.dives and
    w.props.items[i].until - w.tick > LeavesFor

func satellites(w: World; h: HeroId): int =
  result = 0
  for i in 0..<w.props.top:
    if w.isMine(i, h): inc result

func spotIn(s: Satellite; place, time: float32): Point =
  ## Where one that is at `place` of its line will be; it turns at the ends.
  let isBack = int32(s.clock / s.pass) mod 2 == 1
  var at = place + (if isBack: -time * s.speed else: time * s.speed)
  if at < 0: at = -at
  elif at > s.length: at = 2 * s.length - at
  result = offset(s.start, s.dir, at)

# Where others can be

func walkIn(w: World; u: UnitId; start, finish: float32): float32 =
  ## How far it can walk from `start` to `finish` seconds from now.
  var share: float32 = 0
  var until: float32 = 0
  for i in 0..<w.units[u].buffs.len:
    let slow = -w.units[u].buffs.items[i].speed
    if slow > 0:
      share = max(share, slow)
      until = max(until, seconds(w.units[u].buffs.items[i].until - w.tick))
  let free = max(start, seconds(w.heldFor(u)))
  let slowed = w.units[u].stats.speed
  let speed = slowed / (1 - min(0.95'f32, share))
  result = max(0'f32, finish - free) * speed -
    max(0'f32, min(finish, until) - free) * (speed - slowed)

func reaction(w: World; u: UnitId): float32 =
  let h = heroOf(w, u)
  let isBusy = w.heroes[h].casting.slot != Basic or w.heroes[h].strike.until > 0
  result = if isBusy: 0.45 else: 0.3

func ahead(w: World; u: UnitId; time: float32): Point =
  offset(w.units[u].p, w.units[u].v, max(0'f32, min(time, 0.6) - seconds(w.heldFor(u))))

# SPACE

func fly(b: var Bot; w: World): bool =
  ## Away, after somebody, or to where a satellite comes by and is charged.
  let me = b.me
  let foe = b.rival
  let far = b.rivalFar(w)
  result = false
  if (b.mood == Flee and far < 9) or
      (b.skill > 0.7 and b.mood != Walk and b.isInDanger(w, ticks(0.4))):
    press b, w, Space, b.wayOut(w, Jet.range)
    result = true
  elif foe != Nobody:
    let to = w.units[foe].p
    if b.mood == Chase and far > 7 and far < 13:
      press b, w, Space, to
      result = true
    elif b.skill > 1 and b.mood == Fight and far > 6 and w.share(me) > 0.6:
      for i in 0..<w.props.top:
        let u = FirstProp + i
        if w.isMine(i, me) and not w.hasBuff(u, LaikaCharge):
          let at = spotIn(w.props.items[i].satellite, w.units[u].look[1], JetFor)
          let jump = distance(at, w.units[me].p)
          let gap = distance(at, to)
          if jump > 5 and jump < 9.5 and gap > 4 and gap < 13:
            press b, w, Space, at
            return true

# R

func isFalling(w: World; u: UnitId): bool = u < MaxHeroes and w.heroes[u].where == Falling

func findTargets(b: Bot; w: World): Targets =
  ## Good bots also count those who are about to land: their marks show.
  result = Targets()
  let wait = seconds(HomeWait)
  for i in 0..<b.foes.len: add result.foes, b.foes.items[i]
  if b.skill > 0.6:
    for h in 0..<MaxHeroes:
      if w.units[h].team == other(w.units[b.me].team) and w.isFalling(h): add result.foes, h
  for i in 0..<result.foes.len:
    let u = result.foes.items[i]
    if w.isFalling(u): add result.spots, w.units[u].motion.goal
    else: add result.spots, w.ahead(u, wait + w.reaction(u))

func bombMoon(b: var Bot; w: World): bool =
  ## Behind it, if that sends it into the core.
  let me = b.me
  let goal = Cores[other(w.units[me].team)]
  let ball = w.moonIn(HomeWait + Home.later)
  let way = direction(ball, goal)
  let behind = offset(ball, way, -BehindMoon)
  let gap = distance(ball, goal) - CoreRadius - MoonRadius
  result = b.skill > 0.7 and w.isLooseMoon and gap < 0.8 * KickUltimate and
    within(w.units[me].p, behind, Home.range) and
    w.units[MoonPlace].v.dot(direction(w.units[MoonPlace].p, goal)) < 3 and
    not firstHit(ball, way, max(0'f32, gap), MoonRadius * 0.9).hit
  if result: press b, w, R, behind

func bringHome(b: var Bot; w: World; count: int): bool =
  let me = b.me
  let wait = seconds(HomeWait)
  let falls = wait + seconds(Home.later)
  let damage = w.slotDamage(Origin(unit: me, slot: R)) *
    (1 + CrashOthers * float32(max(1, count) - 1))
  let rested = seconds(w.tick - w.heroes[me].readyAt[R])
  let least =
    if b.skill > 0.6: 0.8'f32 - 0.2'f32 * smooth((rested - 20) / 30) else: 0.4'f32
  let all = b.findTargets(w)
  var best: float32 = 0.15
  var pick = -1
  for k in 0..<all.spots.len:
    if within(w.units[me].p, all.spots.items[k], Home.range):
      var sum: float32 = 0
      var surest: float32 = 0
      for i in 0..<all.foes.len:
        let foe = all.foes.items[i]
        var start = wait + w.reaction(foe)
        if w.isFalling(foe): start = max(start, seconds(w.units[foe].motion.until - w.tick))
        let slack = Home.radius - distance(all.spots.items[i], all.spots.items[k]) -
          w.walkIn(foe, start, falls)
        let chance = clamp(0.5 + slack / 3, 0, 1)
        surest = max(surest, chance)
        sum += chance * min(1'f32, damage / max(1'f32, w.toughness(foe)))
      if surest >= least and sum > best:
        best = sum
        pick = k
  result = pick >= 0
  if result: press b, w, R, all.spots.items[pick]
  else: result = b.bombMoon(w)

# Q

func lineWorth(b: Bot; w: World; dir: Point): float32 =
  ## What a satellite along `dir` flies over, on its way out and back.
  let p = w.units[b.me].p
  let turn = 2 * edgeDistance(p, dir, LineEnd)
  result = 0
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    let isAhead = relative(p, dir, w.units[foe].p).along > 0
    let far = distance(p, w.units[foe].p) + (if isAhead: 0'f32 else: turn)
    let wait = seconds(Launch.windup) + far / Speed
    if abs(relative(p, dir, w.ahead(foe, wait)).side) < Half:
      if isAhead: result += 1
      elif turn > 7 and wait < 1.2 and b.skill > 0.9: result += 1.4
      else: result += 0.3
  let ball = w.units[MoonPlace].p
  if w.isLooseMoon and abs(relative(p, dir, ball).side) < 3:
    let wanted = direction(ball, Cores[other(w.units[b.me].team)])
    result += abs(dir.dot(wanted)) * (if b.mood == Ball: 1.2'f32 else: 0.4'f32)

func launch(b: var Bot; w: World; count: int) =
  let me = b.me
  let p = w.units[me].p
  let face = w.units[me].face
  let goal = Cores[other(w.units[me].team)]
  var ways = List[MostWays, Point]()
  let foe = b.rival
  if foe != Nobody: add ways, direction(p, b.lead(w, foe, Speed, Launch.windup), face)
  for i in 0..<b.foes.len: add ways, direction(p, w.units[b.foes.items[i]].p, face)
  if w.isLooseMoon: add ways, direction(p, w.units[MoonPlace].p, face)
  var best: float32 = 0.8
  var way = Point()
  for i in 0..<ways.len:
    for dir in [ways.items[i], -ways.items[i]]:
      let worth = b.lineWorth(w, dir)
      if worth > best:
        best = worth
        way = dir
  if way == Point() and b.skill > 0.6 and b.mood in {Mood.Walk, Ball} and count < 2 and
      not within(p, goal, 10):
    way = direction(p, goal, face)
  if way != Point(): press b, w, Q, offset(p, way, 10)

func thinkLaika*(b: var Bot; w: World) =
  let count = w.satellites(b.me)
  if b.isReady(w, Space) and b.fly(w): return
  if b.isReady(w, R) and b.bringHome(w, count): return
  if b.isReady(w, Q): launch b, w, count
