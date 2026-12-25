## When Thump uses what.

import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, moon, motion, state]
import ../[bot, foresee, team, tools]

const
  BassFar: float32 = 16
  BassHalf: float32 = degrees(30)
  FlopFor = ticks(0.8)
  TourLeast: float32 = 3.5    ## what a tour must be worth
  Flop = Heroes[Thump].abilities[Space]
  Bass = Heroes[Thump].abilities[Q]
  Tour = Heroes[Thump].abilities[R]

func throwMoon(b: var Bot; w: World): bool =
  ## Uses an ability on the moon if that helps.
  let me = b.me
  let p = w.units[me].p
  let ball = w.units[MoonPlace].p
  result = false
  if w.isLooseMoon and within(p, ball, 18):
    let v = w.units[MoonPlace].v
    let team = w.units[me].team
    let foes = Cores[other(team)]
    let own = Cores[team]
    let soon = offset(ball, v, 0.6)
    let isComing = v.length > 3 and normalized(v).dot(direction(ball, own)) > 0.8
    let behind = direction(p, ball).dot(direction(ball, foes))
    let plays = b.mood == Ball
    if (isComing or plays) and b.isReady(w, Space) and
        within(p, soon, Flop.range * w.units[me].stats.space + 2):
      press b, w, Space, soon
      result = true
    elif plays and behind > 0.8 and
        (if isComing: within(ball, own, 24) else: within(ball, foes, 24) and v.length < 6) and
        b.isReady(w, R):
      pressOnMoon b, w, R
      result = true
    elif (isComing or plays) and behind > 0.7 and within(p, soon, BassFar - 2) and
        b.isReady(w, Q):
      press b, w, Q, soon
      result = true

func tourWorth(b: Bot; w: World): float32 =
  ## Counts whom it would hit, more those it fells or a friend can follow up on.
  let me = b.me
  let damage = w.slotDamage(Origin(unit: me, slot: R))
  result = 0
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    var worth: float32 = 1
    if w.units[foe].hp + w.shieldOf(foe) < damage * 1.3: worth += 2
    if w.isStuck(foe): worth += 0.5
    var isClose = within(w.units[me].p, w.units[foe].p, 9)
    for k in 0..<b.friends.len:
      if within(w.units[b.friends.items[k]].p, w.units[foe].p, 9): isClose = true
    if isClose: worth += 1
    result += worth

func jumpAt(b: var Bot; w: World; foe: UnitId; isHealthy: bool): bool =
  ## SPACE away from a chaser or onto a foe.
  let me = b.me
  let reach = Flop.range * w.units[me].stats.space
  let to = offset(w.units[foe].p, w.units[foe].v, seconds(FlopFor) * 0.9)
  result = false
  if b.mood == Flee:
    if b.rivalFar(w) < 7:
      press b, w, Space, b.wayOut(w, reach)
      result = true
  elif b.mood in {Fight, Chase} and isHealthy and not w.isStuck(foe) and
      within(w.units[me].p, to, reach + 2) and canArrive(to, w.units[me].team):
    press b, w, Space, to
    result = true

func sendBass(b: var Bot; w: World; foe: UnitId) =
  ## Straight at them, or off a wall to where a second hit comes from.
  let p = w.units[b.me].p
  let to = b.lead(w, foe, Bass.speed, Bass.windup)
  let isNear = within(p, to, BassFar - 1)
  if not isNear or b.skill >= 0.8:
    let banks = b.findBanks(w, foe, (Bass.speed + BankSpeed) / 2, Bass.windup)
    for i in 0..<banks.len:
      let way = banks.items[i]
      let fits =
        if isNear:
          way.bounces > 0 and abs(turnAngle(way.dir, to - p)) < BassHalf * 0.8
        else: float32(way.bounces) < 1 + b.skill
      if fits:
        press b, w, Q, offset(p, way.dir, 10)
        return
  if isNear: press b, w, Q, to

func thinkThump*(b: var Bot; w: World) =
  let isHealthy = w.share(b.me) > 0.4
  let foe = b.rival
  let far = b.rivalFar(w)
  if b.throwMoon(w): return
  if isHealthy and far > 3 and b.isReady(w, R) and not b.isInDanger(w, Tour.windup) and
      b.tourWorth(w) >= TourLeast + min(1'f32, b.skill) * 0.5:
    press b, w, R, w.units[b.me].p
  elif foe != Nobody:
    if b.isReady(w, Space) and b.jumpAt(w, foe, isHealthy): return
    if far < 34 and b.mood != Walk and not (b.skill > 1 and far < 9 and w.hopsOver(foe)) and
        b.isReady(w, Q):
      sendBass b, w, foe
