## When Digby uses what.

import ../../core/[points, pools, ticks]
import ../../game/[arena, combat, defs, moon, motion, passives, state]
import ../[bot, foresee, tools]

const
  Rays = 144                  ## ways to drill that he tries
  PopFar: float32 = 6.5
  PopLeast: float32 = 0.3
  DigFast: float32 = 0.35
  DigStop: float32 = 0.3      ## seconds he glides on below
  BulgeFor: float32 = 0.7     ## seconds until he comes out
  DigFar: float32 = 9
  Drill = Heroes[Digby].abilities[Q]
  Dive = Heroes[Digby].abilities[Space]
  Grab = Heroes[Digby].abilities[R]

type
  Leg = object
    ## One straight part of a drill's way.
    a, way: Point
    far, flown: float32

  Pop = object
    at: Point                 ## where to drill
    gain: float32             ## how much nearer the moon gets to the core

# Drills know no walls but the stadium's edge.

func firstLeg(p, dir: Point): Leg =
  Leg(a: p, way: dir, far: edgeDistance(p, dir, BankPad))

func nextLeg(leg: Leg): Leg =
  let a = offset(leg.a, leg.way, leg.far)
  let way = reflected(leg.way, edgeNormal(a))
  result = Leg(a: a, way: way, far: edgeDistance(offset(a, way, 0.05), way, BankPad),
    flown: leg.flown + leg.far)

func missBy(leg: Leg; p: Point): float32 =
  let at = relative(leg.a, leg.way, p)
  result = if at.along > 0 and at.along < leg.far: abs(at.side) else: Far

func rayDir(i: int): Point = headingDir(float32(i) * Pi / float32(Rays div 2))

func drillAim(b: Bot; w: World; foe: UnitId): Point =
  ## At a foe who is held, off as many walls as time allows.
  let p = w.units[b.me].p
  let left = seconds(w.heldFor(foe) - Drill.windup) - 0.05
  result = b.lead(w, foe, BankSpeed, Drill.windup)
  if b.skill > 0.9 and left > 0.3:
    var most = 0
    for i in 0..<Rays:
      var leg = firstLeg(p, rayDir(i))
      for bounces in 1..2:
        leg = leg.nextLeg
        if bounces > most and leg.missBy(w.units[foe].p) < 0.8 and
            leg.flown + distance(leg.a, w.units[foe].p) < left * BankSpeed:
          most = bounces
          result = offset(p, rayDir(i), 10)

func planPop(b: Bot; w: World): Pop =
  ## The drill that brings the moon furthest; without one the gain is 0.
  let me = b.me
  let p = w.units[me].p
  let team = w.units[me].team
  let goal = Cores[other(team)]
  let bounces = if b.skill > 0.7: 2 else: 0
  result = Pop()
  for i in 0..<Rays:
    var leg = firstLeg(p, rayDir(i))
    for k in 0..bounces:
      if k > 0: leg = leg.nextLeg
      if leg.flown > 75: break
      let far = leg.flown + distance(leg.a, w.units[MoonPlace].p)
      let wait = seconds(Drill.windup) + far / BankSpeed
      let ball = w.moonIn(ticks(wait))
      if leg.missBy(ball) <= MoonRadius * 0.6:
        let home = direction(ball, Cores[team], leg.way)
        let way = leg.way - home * max(0'f32, leg.way.dot(home))
        let share = way.length
        if share >= PopLeast:
          let to = offset(ball, way, PopFar)
          var gain = distance(ball, goal) - distance(to, goal) - wait * 1.5
          if b.foes.countWithin(w, to, 4) > 0: gain += 2
          if wait < 0.8 and (within(p, to, 5) or b.friends.countWithin(w, to, 5) > 0): gain -= 3
          if gain > result.gain: result = Pop(at: offset(p, rayDir(i), 10), gain: gain)

# R

func isGrabbable(w: World; u: UnitId): bool =
  w.units[u].flags * {UmbrellaUp, Untouchable} == {} and w.tick >= w.units[u].guardUntil and
    (u >= MaxHeroes or LeadBoots notin w.heroes[u].has)

func tripWorth(b: Bot; w: World; foe: UnitId): float32 =
  ## What a trip with `foe` brings: a kill, friends waiting, foes left behind.
  let me = b.me
  let team = w.units[me].team
  let p = w.units[me].p
  let there = -p
  let ball = w.units[MoonPlace].p
  let hits = w.toughness(foe) / w.slotDamage(Origin(unit: me, slot: R))
  result = if hits < 1: 3 elif hits < 1.7: 1.5 else: 0
  if canArrive(there, team):
    # Without `foe`, who comes along.
    var here: float32 = 0
    var beyond: float32 = 0
    for i in 0..<b.foes.len:
      let u = b.foes.items[i]
      if u != foe:
        if within(w.units[u].p, p, 13): here += 1
        if within(w.units[u].p, there, 13): beyond += 1
    let clears = w.isLooseMoon and within(ball, Cores[other(team)], 24) and
      b.friends.countWithin(w, ball, 13) > 0
    result += float32(b.friends.countWithin(w, there, 13)) + here * 0.7 - beyond
    if clears: result += 2
    else: result -= float32(b.friends.countWithin(w, p, 13)) * 0.5

# Below

func thinkBelow(b: var Bot; w: World; foe: MaybeUnit; saves: bool) =
  ## Comes up under somebody, or under the moon.
  let me = b.me
  if w.digby[me].dig == Down:
    let own = Cores[w.units[me].team]
    let soon = offset(w.units[me].p, w.units[me].v, DigStop / 3)
    if foe != Nobody and b.mood != Flee and
        within(soon, b.lead(w, foe, 999, ticks(BulgeFor * min(1'f32, b.skill))),
          Dive.radius - 0.4):
      press b, w, Space, w.units[foe].p
    elif saves and within(soon, w.moonIn(ticks(BulgeFor + 0.1)), Dive.radius + 1) and
        distance(soon, own) < distance(w.units[MoonPlace].p, own):
      pressOnMoon b, w, Space

# Above

func wantsDrill(b: Bot; w: World; foe: UnitId; held: float32): bool =
  ## Whether a drill at `foe` will hit: held, close, slow or behind a wall.
  let p = w.units[b.me].p
  let far = b.rivalFar(w)
  let wait = seconds(Drill.windup) + far / BankSpeed
  let dir = direction(p, w.units[foe].p, w.units[b.me].face)
  let aside = abs(relative(p, dir, p + w.units[foe].v).side) * wait
  result = held > wait - 0.1 or far < 8 or aside < 1.4 or
    (b.skill > 0.6 and far < 20 and not b.isFree(w, w.units[foe].p))

func dive(b: var Bot; w: World; foe: MaybeUnit; grabs: bool) =
  let me = b.me
  let far = b.rivalFar(w)
  let life = w.share(me)
  if (b.mood == Flee and far < 9) or (b.skill > 0.8 and life < 0.6 and
      b.isInDanger(w, ticks(0.35))):
    press b, w, Space, b.wayOut(w, DigFar)
  elif foe != Nobody and life > 0.35 and
      (grabs or b.mood == Chase or (b.mood == Fight and b.skill > 0.7)):
    let dir = direction(w.units[me].p, w.units[foe].p, w.units[me].face)
    let gains = w.units[me].stats.speed * (1 + DigFast) - max(0'f32, w.units[foe].v.dot(dir))
    if far > 3.5 and far - 1.5 < gains * 1.5: press b, w, Space, w.units[foe].p

func thinkDigby*(b: var Bot; w: World) =
  let me = b.me
  let p = w.units[me].p
  let foe = b.rival
  let far = b.rivalFar(w)
  let ball = w.units[MoonPlace].p
  let own = Cores[w.units[me].team]
  let isLoose = w.isLooseMoon
  let saves = isLoose and within(ball, own, 34) and
    w.units[MoonPlace].v.dot(direction(ball, own)) > 3
  if w.digby[me].dig != No:
    thinkBelow b, w, foe, saves
    return
  let held = if foe != Nobody: seconds(w.heldFor(foe)) else: 0'f32
  var grabs = false
  if foe != Nobody and b.isReady(w, R) and w.isGrabbable(foe) and
      (w.share(me) > 0.3 or b.foes.len < 2):
    let heat = w.moonHeat
    let windup = seconds(Grab.windup)
    grabs = b.tripWorth(w, foe) >= -3 * heat
    if grabs and (held > windup + 0.1 or far < 2 + 1.2 * heat):
      let to = b.lead(w, foe, 999, Grab.windup)
      if within(offset(p, w.units[me].v, windup / 2), to, Grab.range - 0.4):
        press b, w, R, to
        return
  if isLoose and b.isReady(w, Q) and (saves or b.mood == Ball):
    let pop = b.planPop(w)
    if pop.gain > (if saves: 2'f32 else: PopFar / 2):
      press b, w, Q, pop.at
      return
  if foe != Nobody and b.isReady(w, Q) and far < 26 and
      (b.mood != Ball or held > 0.3 or far < 5) and b.wantsDrill(w, foe, held):
    press b, w, Q, b.drillAim(w, foe)
  elif b.isReady(w, Space): dive b, w, foe, grabs
