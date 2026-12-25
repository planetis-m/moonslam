## Turns the player's keys and mouse into the `Input` of their hero. A cast that
## was only tapped looks for its target near the cursor; the player can only be
## helped to hit what they see.

import std/math
import kit/types
import ../core/[points, pools, ticks]
import ../game/[defs, motion, state]
import ../gfx/camera
import ../picture/effects
import ../bots/foresee
import ../ui/scene
import controls

type
  Hand* = object
    at*: Point                ## the ground under the cursor
    goal: Point               ## with `Scheme.Mouse`: where the hero walks to
    hasGoal: bool
    land: Point
    picksLand: bool
    helps: Slot               ## a tapped key that is still being helped, or `Basic`
    helpsUntil: int32

const
  HelpFor = ticks(1.2)
  Arrived: float32 = 0.25
  Narrow = degrees(25)        ## a target may be so far beside the aim
  OnTarget: float32 = 0.9     ## the cursor may be so far from it
  Farthest: float32 = 28      ## of targets for what flies on and on
  TooNear: float32 = 0.5
  PastNear: float32 = 3       ## then the cast goes so far on
  AcrossBy: float32 = 5

# Targets of tapped casts

proc isInPicture*(fx: Effects; p: Point; x, y: float32): bool =
  ## Within `x` and `y` of the middle, where 1 is the edge.
  let at = fx.eye.onScreen(at(p))
  result = at.z > 0 and abs(at.x) < x and abs(at.y) < y

func canHit(w: World; fx: Effects; h: MaybeUnit; u: UnitId): bool =
  ## Whether the player sees `u` and would want to hit it.
  let seen = fx.seen.units[u]
  result = seen.isSeen and seen.alive and seen.team != w.units[h].team
  if result:
    case seen.kind
    of HeroUnit: result = fx.heroAt(u) and seen.flags * {Flag.Under, Untouchable} == {}
    of MoonUnit:
      result = w.isLooseMoon and not w.moon.isFed and seen.h < 1 and
        not fx.seen.moon.isHidden
    of CrabUnit: discard
    of PropUnit: result = seen.isPaper
    else: result = false

proc helped(w: World; fx: Effects; h: MaybeUnit; slot: Slot; aim: Point): Point =
  ## Where a tapped cast should go: the best target ahead, led by the time that
  ## it takes to get there; else `aim`.
  let def = Heroes[w.heroes[h].kind].abilities[slot]
  let p = w.units[h].p
  let dir = direction(p, aim, w.units[h].face)
  let isRound = def.aiming == Circle
  let isBank = def.aiming == Line and def.reach == Bank
  let reach = if def.reach != Fixed: Farthest
    elif isRound: def.range + def.radius * 0.6
    else: def.range
  let wait = def.windup + (if isRound: def.later else: 0'i32)
  let speed = if def.aiming != Line: 1e6'f32
    elif def.speed > 0: def.speed
    elif isBank: BankSpeed
    else: 1e6'f32
  var best = Far
  var found = Nobody
  var goal = aim
  if def.aiming != Myself:
    for u in 0..w.lastUnit:
      if w.canHit(fx, h, u) and fx.isInPicture(w.units[u].p, 1, 1):
        let r = w.units[u].r
        let spot = w.leadShot(p, u, speed, wait)
        let far = distance(p, spot)
        let near = distance(p, w.units[u].p)
        var off: float32 = 0
        if distance(p, aim) > 1:
          off = max(0'f32, abs(turnAngle(dir, w.units[u].p - p)) - arcsin(r / max(r, near)))
        var isReached = far - r <= reach and off <= Narrow
        if isReached and isBank and not def.under:
          let hit = w.shotMeets(p, direction(p, spot, dir), max(0.1, far), BankPad, w.units[h].team)
          isReached = hit.d >= far - r - 0.5 or
            distance(offset(p, direction(p, spot, dir), hit.d), w.units[u].p) <= r + 1
        if isReached:
          var score = off * 4 + far * 0.02
          if distance(aim, w.units[u].p) < r + OnTarget: score -= 10
          elif u == MoonPlace: score += 10
          elif u == CrabPlace: score += 20
          if score < best:
            best = score
            found = u
            goal = spot
  result = goal
  if def.aiming == Line and def.across:
    let way = if found == Nobody: dir else: direction(p, goal, dir)
    result = offset(p, perpendicular(way), AcrossBy)
  elif found != Nobody:
    # Who points well enough themselves isn't corrected.
    if isRound and distance(aim, goal) < w.units[found].r * 0.6 and distance(p, aim) <= def.range:
      result = aim
    elif distance(p, goal) <= TooNear: result = offset(p, dir, PastNear)

# Ticks

proc askLanding*(a: var Hand) =
  ## A click on the field from the sky.
  a.land = a.at
  a.picksLand = true

proc inputFor*(a: var Hand; w: World; fx: Effects; h: MaybeUnit; c: Controls; helps: bool): Input =
  ## Of this tick. Without `helps` tapped casts go where the cursor is.
  let isDown = w.heroes[h].where == Ground
  result = Input(aim: a.at, attack: Attack in c.held + c.taps and isDown)
  let stick = c.stick
  if stick.x != 0 or stick.y != 0:
    # "Up" is away from the eye, which looks from the other side for the east.
    let side: float32 = if w.units[h].team == 1: -1 else: 1
    a.hasGoal = false
    result.walk = Along
    result.way = point(stick.x * side, -stick.y * side)
  else:
    if c.walks:
      a.goal = a.at
      a.hasGoal = true
    if a.hasGoal and distance(a.goal, w.units[h].p) < Arrived: a.hasGoal = false
    if a.hasGoal:
      result.walk = To
      result.way = a.goal
  var isPressed = false
  for i in 0..<c.casts.len:
    let asked = c.casts.items[i]
    incl result.casts, asked.slot
    if asked.slot != Space:
      isPressed = true
      a.helps = if asked.wasTapped: asked.slot else: Basic
      a.helpsUntil = w.tick + HelpFor
  if w.tick > a.helpsUntil: a.helps = Basic
  if helps and a.helps != Basic:
    # A press that waits is aimed anew until it acts.
    let waits = w.heroes[h].held.slot == a.helps or w.heroes[h].queued.slot == a.helps
    if (isPressed or waits) and w.heroes[h].again[a.helps].again == Nothing:
      result.aim = w.helped(fx, h, a.helps, a.at)
  if a.picksLand:
    result.picksLand = true
    result.land = a.land
    a.picksLand = false
