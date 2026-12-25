## When Halley uses what.

{.feature: "staticContracts".}

import ../../core/[points, pools]
import ../../game/[defs, motion, state]
import ../[bot, foresee, look, tools]

const
  ThrowFar: float32 = 34
  MoonNear: float32 = MoonRadius + 7 ## she can get on
  CometNear: float32 = 14

func isComet(w: World; i: ShotId; h: HeroId): bool =
  w.shots.place[i] in {New, Used} and w.shots.items[i].kind == HalleyComet and
    w.shots.items[i].origin.unit == h

func isOffCourse(b: Bot; w: World; foe: UnitId): bool =
  ## Whether a comet flies past the foe and could be turned to hit.
  result = false
  let to = w.units[foe].p
  for i in 0..<w.shots.top:
    if w.isComet(i, b.me) and w.shots.items[i].origin.slot == Q and not w.shots.items[i].spent:
      let p = w.shots.items[i].p
      let far = distance(p, to)
      if far > 5 and far < 40 and w.shots.items[i].dir.dot(direction(p, to)) < 0.9 and
          w.isClear(p, to, w.units[b.me].team):
        return true

func canMount(w: World; h: HeroId): bool =
  ## Whether SPACE would be a ride instead of a dash.
  let p = w.units[h].p
  result = w.isLooseMoon and within(p, w.units[MoonPlace].p, MoonNear)
  for i in 0..<w.shots.top:
    if w.isComet(i, h) and within(w.shots.items[i].p, p, CometNear): result = true

func saveCore(b: var Bot; w: World): bool =
  ## Onto the moon that rolls at her core, and off at once: that sends it back.
  let me = b.me
  result = false
  if b.isAlarmed(w):
    if w.halley[me].onMoon: result = w.heroes[me].again[Space].again == HalleyJumpOff
    else:
      result = w.isLooseMoon and b.isReady(w, Space) and
        within(w.units[me].p, w.units[MoonPlace].p, MoonNear - 0.5)
    if result: pressOnMoon b, w, Space

func thinkHalley*(b: var Bot; w: World) =
  let me = b.me
  if b.saveCore(w): return
  let foe = b.rival
  if foe == Nobody: return
  let far = b.rivalFar(w)
  if b.isReady(w, Q) and far < ThrowFar and b.mood != Walk:
    let banks = b.findBanks(w, foe, BankSpeed, Heroes[Halley].abilities[Q].windup)
    if banks.len > 0: press b, w, Q, offset(w.units[me].p, banks.items[0].dir, 10)
  if w.heroes[me].again[Q].again == HalleyBend and b.isOffCourse(w, foe):
    press b, w, Q, b.lead(w, foe, 50, 0)
  if b.isReady(w, R) and far < 13 and b.mood in {Fight, Ball, Chase}:
    press b, w, R, w.units[foe].p
  if b.isReady(w, Space):
    if b.mood == Ball and w.units[MoonPlace].alive and
        within(w.units[me].p, w.units[MoonPlace].p, MoonRadius + 3) and far < 12:
      pressOnMoon b, w, Space
    let scared: float32 = if b.mood == Flee: 8 elif b.mood == Fight: 3.5 else: 0
    if far < scared and not w.canMount(me): press b, w, Space, b.wayOut(w, 9)
