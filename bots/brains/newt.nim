## When Newt uses what. Each part is true when it has pressed a key.

import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, moon, motion, state]
import ../[bot, foresee, tools]

const
  AppleReach: float32 = 5
  AppleFuse: float32 = 0.5
  Apple = Heroes[Newt].abilities[Q]
  LetGo = Heroes[Newt].abilities[R]
  LiftWait: float32 = seconds(LetGo.windup + LetGo.later)
  MostSpots = MostFoes * (MostFoes + 1) div 2 + 1

type Scene = object
  targets: List[MostFoes, UnitId] ## foes on the ground
  toCore: Point               ## the way the moon should go

# Q

func appleSpot(w: World; i: ShotId; time: float32): Point =
  ## Where the apple will be.
  let way = w.bouncePath(w.shots.items[i].p, w.shots.items[i].dir,
    w.shots.items[i].speed * time, BankPad, w.shots.items[i].team, 3)
  result = way.items[way.len - 1]

func light(b: var Bot; w: World; s: Scene): bool =
  ## Q again, when the apple will burst near somebody and won't get nearer.
  let me = b.me
  result = false
  if w.heroes[me].again[Q].again != NewtLight: return
  for i in 0..<w.shots.top:
    if w.shots.place[i] in {New, Used} and w.shots.items[i].kind == NewtApple and
        w.shots.items[i].origin.unit == me and w.shots.items[i].fuse == Handle():
      let at = w.appleSpot(i, AppleFuse)
      let later = w.appleSpot(i, AppleFuse + 0.15)
      for k in 0..<s.targets.len:
        let foe = s.targets.items[k]
        let far = distance(at, w.placeSoon(foe, AppleFuse))
        if far < 4.8 - b.skill * 0.6 and
            (far < 2 or distance(later, w.placeSoon(foe, AppleFuse + 0.15)) > far):
          result = true
      let ball = w.units[MoonPlace].p
      if w.isLooseMoon and within(at, ball, AppleReach + 1) and
          direction(at, ball).dot(s.toCore) > 0.6:
        result = true
      if result:
        press b, w, Q, if b.rival != Nobody: w.units[b.rival].p else: at
        return

func roll(b: var Bot; w: World; s: Scene) =
  let p = w.units[b.me].p
  let ball = w.units[MoonPlace].p
  let foe = b.rival
  if b.mood == Ball and w.isLooseMoon and within(p, ball, 18) and
      direction(p, ball).dot(s.toCore) > 0.5:
    press b, w, Q, ball
  elif foe != Nobody and w.isLow(foe) and b.rivalFar(w) < 26:
    let banks = b.findBanks(w, foe, Apple.speed, Apple.windup)
    if banks.len > 0: press b, w, Q, offset(p, banks.items[0].dir, 10)
  elif b.skill > 1 and not b.isAtPeace:
    for i in 0..<s.targets.len:
      let banks = b.findBanks(w, s.targets.items[i], Apple.speed, Apple.windup)
      if banks.len > 0:
        press b, w, Q, offset(p, banks.items[0].dir, 10)
        return

# R

func liftWorth(b: Bot; w: World; foe: UnitId; deep: float32; kills: var bool): float32 =
  ## What it does to somebody that `deep` inside the circle.
  let life = w.share(foe)
  let isHelpless = w.heldFor(foe) > ticks(0.5)
  let isStuck = w.heroes[heroOf(w, foe)].readyAt[Space] > w.tick + ticks(1)
  result = 0
  if deep >= 0.5 and w.tick >= w.units[foe].guardUntil:
    result = 0.25 + 0.3 * min(1'f32, deep / 4)
    if isStuck: result += 0.15
    if isHelpless: result += 0.2
    if life <= 0.3: result *= 0.5
    if isHelpless and isStuck and life > 0.12 and
        w.toughness(foe) < w.slotDamage(Origin(unit: b.me, slot: R)) * 1.1 and
        b.friends.countWithin(w, w.units[foe].p, 10) == 0:
      kills = true

func liftMoonWorth(b: Bot; w: World): float32 =
  ## It flies toward the enemy's core, unless it is about to hit one by itself.
  let team = w.units[b.me].team
  result = 0
  if w.isLooseMoon and b.mood == Ball and not w.comesAt(other(team)) and
      (w.moon.ahead.side == NoTeam or w.hitsIn > ticks(LiftWait)):
    result = if w.comesAt(team): 1.6'f32 else: 0.95'f32

func lift(b: var Bot; w: World; s: Scene): bool =
  let p = w.units[b.me].p
  let ball = w.moonIn(ticks(LiftWait))
  let forMoon = b.liftMoonWorth(w)
  var spots = List[MostFoes, Point]()
  for i in 0..<s.targets.len: add spots, w.placeSoon(s.targets.items[i], LiftWait)
  var places = List[MostSpots, Point]()
  for i in 0..<spots.len:
    add places, spots.items[i]
    if b.skill > 0.6:
      for k in i + 1..<spots.len: add places, lerp(spots.items[i], spots.items[k], 0.5)
  if forMoon > 0: add places, ball
  var best = 1.15 + b.skill * 0.2
  var pick = Point()
  result = false
  for i in 0..<places.len:
    var at = places.items[i]
    if not within(p, at, LetGo.range): at = offset(p, direction(p, at), LetGo.range)
    var worth = if within(ball, at, LetGo.radius - 0.5): forMoon else: 0'f32
    var kills = false
    for k in 0..<spots.len:
      worth += b.liftWorth(w, s.targets.items[k],
        LetGo.radius - distance(spots.items[k], at), kills)
    if worth > best or (kills and not result):
      best = max(best, worth)
      pick = at
      result = true
  if result: press b, w, R, pick

func thinkNewt*(b: var Bot; w: World) =
  let ball = w.units[MoonPlace].p
  let team = w.units[b.me].team
  var s = Scene(toCore: if b.skill > 0.7: goalDir(team, ball, w.units[MoonPlace].v)
    else: direction(ball, Cores[other(team)]))
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    if w.isLow(foe) and Untouchable notin w.units[foe].flags: add s.targets, foe
  if b.isReady(w, Space) and ((b.skill > 0.6 and b.isInDanger(w, ticks(0.3))) or
      (b.mood == Flee and b.rivalFar(w) < 9)):
    press b, w, Space, b.wayOut(w, 9)
  elif not b.light(w, s) and not (b.isReady(w, R) and b.lift(w, s)) and b.isReady(w, Q):
    roll b, w, s
