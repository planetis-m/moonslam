## When Khep uses what. Each part is true when it has pressed a key.

import ../../core/[points, pools, ticks]
import ../../game/[arena, defs, motion, state]
import ../[bot, foresee, tools]

const
  Largest: int32 = 3
  KickFar: float32 = 34

func inFront(p, dir: Point; most, wide: float32; q: Point): bool =
  let at = relative(p, dir, q)
  result = at.along > 2.5 and at.along < most and abs(at.side) < wide

func kickedBall(w: World; h: HeroId): int =
  ## His own ball among the shots, or -1.
  result = -1
  for i in 0..<w.shots.top:
    if w.shots.place[i] in {New, Used} and w.shots.items[i].kind == KhepBall and
        w.shots.items[i].origin.unit == h and w.shots.items[i].isOwn:
      result = i

func callBack(b: var Bot; w: World; i: int; toCore: Point): bool =
  ## Q again, when somebody stands between the ball and him.
  let me = b.me
  result = false
  if i < 0 or w.heroes[me].again[Q].again != KhepCallBack: return
  let p = w.shots.items[i].p
  let dir = w.shots.items[i].dir
  let r = w.shots.items[i].r
  let home = direction(p, w.units[me].p)
  let far = distance(p, w.units[me].p)
  var hits = false            # it still rolls toward somebody
  var isBehind = false
  for k in 0..<b.foes.len:
    let foe = b.foes.items[k]
    let at = relative(p, dir, w.units[foe].p)
    if at.along > -1 and at.along < 12 and abs(at.side) < 3: hits = true
    if inFront(p, home, far, r + w.units[foe].r, w.units[foe].p): isBehind = true
  if not hits:
    result = isBehind or (w.shots.items[i].size == Largest and b.rivalFar(w) < 6)
  if not result:
    result = b.skill > 0.9 and w.isLooseMoon and not w.shots.items[i].spent and
      inFront(p, home, far, r + MoonRadius, w.units[MoonPlace].p) and home.dot(toCore) > 0.4
  if result: press b, w, Q, w.units[me].p

func ride(b: var Bot; w: World; fights: bool): bool =
  let me = b.me
  let goal = Cores[other(w.units[me].team)]
  result = true
  if b.isReady(w, Space):
    let far = b.rivalFar(w)
    let burns = w.zones.has(w.khep[me].sun)
    if b.mood == Flee and far < 10: press b, w, Space, b.wayOut(w, 9)
    elif w.share(me) > 0.35 and far > 4 and far < 13 and
        (b.mood == Chase or (burns and fights)):
      press b, w, Space, w.units[b.rival].p
    elif b.mood == Ball and w.isLooseMoon and not within(w.units[me].p, goal, 14):
      press b, w, Space, goal
    else: result = false
  elif w.heroes[me].again[Space].again == KhepHopOff and b.isInDanger(w, ticks(0.3)):
    press b, w, Space, if b.mood == Flee: b.wayOut(w, 6) else: goal
  else: result = false

func burn(b: var Bot; w: World; isAway, fights: bool): bool =
  let me = b.me
  let p = w.units[me].p
  let heat = w.moonHeat
  let least: int32 = if b.skill > 1 and heat < 1: 2 else: 1
  result = false
  if fights and not isAway and w.khep[me].size >= least and w.share(me) > 0.3 and
      b.isReady(w, R):
    let close = b.foes.countWithin(w, p, Heroes[Khep].abilities[R].radius - 0.5)
    result = close > 1 or (close > 0 and heat == 1)
    let foe = b.rival
    if not result and close > 0 and foe != Nobody:
      let life = w.share(foe)
      result = life > 0.25 and (life < 0.7 or b.friends.countWithin(w, p, 16) > 0)
    if result: press b, w, R, p

func kick(b: var Bot; w: World; toCore: Point) =
  let me = b.me
  let p = w.units[me].p
  let team = w.units[me].team
  let ball = w.units[MoonPlace].p
  let size = w.khep[me].size
  let saves = within(ball, Cores[team], 34) and w.units[MoonPlace].v.dot(toCore) < -2
  if w.isLooseMoon and within(p, ball, 15) and b.isFree(w, ball) and
      direction(p, ball).dot(toCore) > (if saves: 0.2'f32 else: 0.75'f32) and
      (saves or b.skill < 0.8 or size > 1):
    pressOnMoon b, w, Q
    return
  let foe = b.rival
  let far = b.rivalFar(w)
  if foe != Nobody and b.mood != Walk and far < (if b.mood == Ball: 9'f32 else: KickFar):
    let banks = b.findBanks(w, foe, BankSpeed, Heroes[Khep].abilities[Q].windup)
    let grows = b.skill > 1.1 and far > 8 and size < 2 # each bounce makes it bigger
    var pick = -1
    for i in countdown(banks.len - 1, 0):
      if b.skill > 0.7 or banks.items[i].bounces == 0: pick = i
    if grows:
      for i in countdown(banks.len - 1, 0):
        if banks.items[i].bounces > 0: pick = i
    if pick >= 0:
      press b, w, Q, offset(p, banks.items[pick].dir, 12)
      return
  if foe == Nobody and b.skill > 0.9 and size == 0 and b.mood != Ball:
    press b, w, Q, Cores[other(team)]

func thinkKhep*(b: var Bot; w: World) =
  let me = b.me
  let i = w.kickedBall(me)
  let fights = b.mood in {Fight, Chase}
  let toCore = direction(w.units[MoonPlace].p, Cores[other(w.units[me].team)])
  if b.callBack(w, i, toCore) or b.ride(w, fights) or b.burn(w, i >= 0, fights): return
  if i < 0 and b.mood != Flee and b.isReady(w, Q): kick b, w, toCore
