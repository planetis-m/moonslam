## When Nox uses what, and where she waits for her moment.

import std/math
import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, moon, motion, sight, state]
import ../[bot, foresee, tools]

const
  LeapFor: float32 = 0.6
  Fresh = ticks(1.6)          ## after a landing she stays with whom she is near
  Hides = 16                  ## directions
  HidesFar: array[2, float32] = [4, 9]
  Leap = Heroes[Nox].abilities[Space]
  Blade = Heroes[Nox].abilities[Q]

type Scene = object
  isFree, isUnseen: bool      ## the moon can be hit and is seen; she is unseen
  isClosing: bool             ## her team's moon nears the enemy's core
  home, goal: Point
  life, reach: float32

func landingOn(w: World; u: UnitId): Point = w.placeSoon(u, LeapFor)

# Waiting

func bestPrey(b: Bot; w: World; strike: float32; isSharp: bool): MaybeUnit =
  ## Who is worth a leap from the shade, by distance, health and company.
  let me = b.me
  let pounce = w.slotDamage(Origin(unit: me, slot: Space))
  var burst = pounce + strike * 3
  if isSharp: burst += pounce + w.slotDamage(Origin(unit: me, slot: Q)) * 1.4
  result = Nobody
  var best = Far
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    let p = w.units[foe].p
    let tough = w.toughness(foe)
    let guards = b.foes.countWithin(w, p, 10)
    let spare = if tough < burst * 0.8: 2 else: 1
    if within(p, w.units[me].p, 30) and guards <= b.friends.countWithin(w, p, 13) + spare:
      let cost = distance(p, w.units[me].p) * 14 + tough * 0.5 + float32(guards) * 120
      if cost < best:
        best = cost
        result = foe

func hide(b: var Bot; w: World) =
  ## To the best dark place around.
  let me = b.me
  let p = w.units[me].p
  let team = w.units[me].team
  var best = -Far
  var to = p
  for i in 0..<Hides:
    let dir = rotated(w.units[me].face, float32(i) * 2 * Pi / float32(Hides))
    for far in HidesFar:
      let q = offset(p, dir, far)
      if w.hasRoom(q, w.units[me].r, team) and b.isFree(w, q):
        var score = -distance(q, Cores[team]) * 0.05
        if w.isDark(q) or grassAt(q) >= 0: score += 8
        for k in 0..<b.foes.len:
          score -= max(0'f32, 13 - distance(w.units[b.foes.items[k]].p, q)) * 1.2
        if w.moon.phase == Play:
          score -= max(0'f32, distance(q, w.units[MoonPlace].p) - 16) * 0.3
        if score > best:
          best = score
          to = q
  if best > -Far: go b, w, to

func lurks(b: var Bot; w: World; s: Scene): bool =
  ## Waits near her prey or in the dark; false when it is time to act.
  let me = b.me
  let p = w.units[me].p
  let strike = w.units[me].stats.power
  let isAlone = b.friends.countWithin(w, p, 18) == 0
  let isSharp = w.heroes[me].readyAt[Q] - w.tick < ticks(0.5)
  let isFresh = w.tick - w.nox[me].landedAt < Fresh
  let acts = if b.mood == Ball: s.life > 0.35 else: not isAlone and s.life > 0.55
  result = false
  if b.skill < 0.6 or b.mood == Flee or acts: return
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    if (isFresh and within(w.units[foe].p, p, 4.8)) or
        (w.toughness(foe) < strike * 3.2 and within(w.units[foe].p, p, 6)):
      return
  if isAlone and s.life > 0.4 and w.heroes[me].readyAt[Space] - w.tick < ticks(0.7):
    let prey = b.bestPrey(w, strike, isSharp)
    if prey != Nobody:
      let at = w.units[prey].p
      go b, w, offset(at, direction(at, p), if isSharp: 7.5'f32 else: 5'f32)
      result = true
  elif b.foes.countWithin(w, p, 16) > 0:
    hide b, w
    result = true

# SPACE

func finds(b: Bot; w: World; reach, damage: float32; onlyMarked: bool): MaybeUnit =
  ## The nearest in reach that the leap fells, or whose mark gives it back.
  result = Nobody
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    if within(w.landingOn(foe), w.units[b.me].p, reach) and
        (if onlyMarked: w.hasBuff(foe, NoxMark, b.me)
        else: w.toughness(foe) < damage):
      return foe

func mustRun(b: Bot; w: World; s: Scene; damage: float32): bool =
  let me = b.me
  let foe = b.rival
  result = false
  if foe != Nobody and not s.isUnseen:
    let p = w.units[me].p
    let far = b.rivalFar(w)
    let wasHurt = w.tick - w.units[me].hurtAt < ticks(0.7)
    if b.mood == Flee: result = far < (if wasHurt: 16'f32 else: 9'f32)
    if not result:
      result = b.skill > 0.7 and w.tick - w.nox[me].landedAt < ticks(3) and far < 5 and
        w.toughness(foe) > damage * 1.6 and
        (s.life < 0.4 or b.foes.countWithin(w, p, 9) > 1 + b.friends.countWithin(w, p, 11))

func pounce(b: var Bot; w: World; s: Scene): bool =
  ## The moon flies on along her leap.
  let me = b.me
  let p = w.units[me].p
  let far = b.rivalFar(w)
  let damage = w.slotDamage(Origin(unit: me, slot: Space))
  let ball = w.moonIn(ticks(LeapFor))
  let hadMoon = w.nox[me].hitMoon
  let isMoonNear = within(w.units[MoonPlace].p, s.home, 32)
  result = true
  let weak = b.finds(w, s.reach + 1.5, damage, false)
  if weak != Nobody:
    press b, w, Space, w.landingOn(weak)
    return
  let hitsMoon = s.isFree and b.skill > 0.5 and within(p, ball, s.reach + 1.5) and
    direction(p, ball, w.units[me].face).dot(direction(ball, s.goal)) >
      (if hadMoon: 0.1'f32 else: 0.4'f32) and
    (hadMoon or b.mood == Ball or isMoonNear or (s.isClosing and far >= 8))
  if hitsMoon and b.mood == Ball:
    press b, w, Space, ball
    return
  if b.mustRun(w, s, damage):
    press b, w, Space, b.wayOut(w, s.reach)
    return
  if b.mood != Flee:
    var prey = b.finds(w, s.reach + 1.5, damage, true)
    let foe = b.rival
    if prey == Nobody and foe != Nobody and within(w.landingOn(foe), p, s.reach + 1.5) and
        (b.mood == Chase or (b.mood == Fight and w.share(foe) < 0.55)) and
        (b.skill < 0.8 or not b.isReady(w, Q)):
      prey = foe
    if prey != Nobody:
      press b, w, Space, w.landingOn(prey)
      return
  let behind = offset(ball, direction(s.goal, ball), MoonRadius + 1.3)
  if hitsMoon: press b, w, Space, ball
  elif s.isFree and b.skill > 0.7 and (b.mood == Ball or isMoonNear) and
      within(p, behind, s.reach) and
      far > (if b.friends.countWithin(w, p, 18) > 0: 6'f32 else: 12'f32):
    press b, w, Space, behind
  else: result = false

# R and Q

func eclipse(b: var Bot; w: World; s: Scene): bool =
  let me = b.me
  let foe = b.rival
  let heat = w.moonHeat
  result = false
  if foe != Nobody and b.mood != Flee and s.life > 0.5 - 0.2 * heat and b.isReady(w, R) and
      (heat == 1 or b.isReady(w, Space)):
    let count = b.foes.countWithin(w, w.units[me].p, 15)
    if count > 1:
      result = heat == 1 or s.isClosing or b.friends.countWithin(w, w.units[me].p, 20) > 0
    elif count == 1:
      result = heat == 1 or (b.rivalFar(w) < 9 and w.share(foe) < 0.7 and
        w.toughness(foe) > w.slotDamage(Origin(unit: me, slot: Space)))
    if result: press b, w, R, w.units[foe].p

func throwBlade(b: var Bot; w: World; s: Scene) =
  let p = w.units[b.me].p
  let ball = w.units[MoonPlace].p
  let foe = b.rival
  let far = b.rivalFar(w)
  let hitsMoon = b.mood == Ball and s.isFree and within(p, ball, 16) and
    direction(p, ball).dot(direction(ball, s.goal)) > 0.5 and b.isFree(w, ball)
  if hitsMoon and far > s.reach + 1.5: pressOnMoon b, w, Q
  else:
    if foe != Nobody and b.mood != Walk and far < 34 and
        not (b.skill > 1 and s.isUnseen and far > 13):
      let banks = b.findBanks(w, foe, BankSpeed, Blade.windup)
      for i in 0..<banks.len:
        if b.skill > 0.7 or banks.items[i].bounces == 0:
          press b, w, Q, offset(p, banks.items[i].dir, 10)
          return
    if hitsMoon: pressOnMoon b, w, Q

func thinkNox*(b: var Bot; w: World) =
  let me = b.me
  let p = w.units[me].p
  let team = w.units[me].team
  let ball = w.units[MoonPlace].p
  let v = w.units[MoonPlace].v
  let foe = b.rival
  var s = Scene(isFree: w.isLooseMoon and w.canSee(team, MoonPlace),
    isUnseen: Invisible in w.units[me].flags, home: Cores[team], goal: Cores[other(team)],
    life: w.share(me), reach: Leap.range * w.units[me].stats.space)
  s.isClosing = s.isFree and w.moon.owner == team and
    (within(ball, s.goal, 34) or v.dot(direction(ball, s.goal)) > 6)
  if not b.lurks(w, s) and s.life > 0.5 and b.mood != Flee:
    if s.isFree and b.mood != Ball and within(p, ball, 16):
      go b, w, w.behindMoon(b.goalFor(w, 6), MoonRadius + w.units[me].r + 0.7)
    elif foe != Nobody and b.rivalFar(w) < 6:
      go b, w, offset(w.units[foe].p, w.units[foe].v, 0.15)
  if b.isReady(w, Space) and b.pounce(w, s): return
  if b.eclipse(w, s): return
  if b.isReady(w, Q): throwBlade b, w, s
