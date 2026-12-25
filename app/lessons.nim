## Help in a player's first matches: what to do next, and which key to press. It
## only decides; the interface has the words.

import ../core/[points, pools]
import ../game/[defs, motion, state]
import ../picture/effects
import ../match/tutorial
import ../ui/scene

type
  Lessons* = object
    todo*: Todo
    lesson*: Lesson
    learnt*: set[Lesson]      ## not taught again; the profile keeps them
    wish: Todo                ## becomes `todo` once it has lasted
    wishedAt, shownAt, restedAt: float32
    lastAt: array[Lesson, float32]
    uses: array[Lesson, int8]
    didMoon, didCrab: float32 = -9 ## when the player last did what is asked
    landedAt: float32
    blows: int
    blowAt: float32

const
  WishFor: float32 = 0.35
  QuietFor: float32 = 3.5     ## while the player is doing it
  ShowLeast: float32 = 1.6    ## one seen for less may soon come again
  RestFor: float32 = 1.2      ## between two lessons
  AgainAfter: float32 = 12
  Twice: int8 = 2             ## used so often, a key is learnt
  FarFoe: float32 = 16
  UltimateReach: array[HeroKind, float32] = [11, 14, 9, 5, 5.5, 13, 10, 6, 12]

proc did(l: var Lessons; lesson: Lesson; times: int8 = 1) =
  l.uses[lesson] += times
  if l.uses[lesson] >= Twice: incl l.learnt, lesson
  if l.lesson == lesson: l.lesson = Nothing

proc hear*(l: var Lessons; events: List[MaxEvents, Event]; w: World; me: HeroId; now: float32) =
  ## After each tick.
  for i in 0..<events.len:
    let e = events.items[i]
    if e.unit == me:
      case e.kind
      of MoonHit: l.didMoon = now
      of UnitHit:
        if e.other == CrabPlace: l.didCrab = now
      of Attacked:
        if e.other == MoonPlace: l.didMoon = now
        elif e.other == CrabPlace: l.didCrab = now
        l.blows = if now - l.blowAt < 2: l.blows + 1 else: 1
        l.blowAt = now
        if l.blows == 3: did l, Hit, Twice
      of HasCast:
        if e.slot == Q: did l, UseQ
        elif e.slot == R: did l, UseR
        elif Repeated in e.marks:
          if l.lesson == Kick: did l, Kick
          elif l.lesson == JumpOff: did l, JumpOff
        elif w.heroes[me].kind == Halley: did l, JumpOnMoon
        else: did l, UseSpace
      of HeroFalling:
        if w.heroes[me].pickedLand: did l, Land, Twice
        l.landedAt = now
      of CardTaken: did l, TakeCard
      else: discard

# What to do

func todoOf(l: Lessons; w: World; fx: Effects; team: int8; chapter: Chapter): Todo =
  let moon = fx.seen.moon
  let crab = fx.seen.units[CrabPlace]
  result = Nothing
  if chapter in {Waiting, Asleep}: result = WakeMoon
  elif moon.phase == Play:
    if not moon.isFed and not moon.isHidden and not w.halley[fx.seen.me].onMoon:
      if moon.side != team: result = HitMoon
      elif moon.hitsIn >= 3 or l.wish == StopMoon: result = StopMoon
  elif moon.phase == Drop or (moon.phase == Up and moon.warned):
    result = MoonComes
  elif moon.phase == Up and crab.alive:
    if crab.team == NoTeam: result = BeatCrab
    elif crab.team != team: result = WinCrabBack

proc leadOn(l: var Lessons; w: World; fx: Effects; team: int8; chapter: Chapter) =
  let wish = l.todoOf(w, fx, team, chapter)
  if wish != l.wish:
    l.wish = wish
    l.wishedAt = fx.now
  let didAt = if wish in {BeatCrab, WinCrabBack}: l.didCrab else: l.didMoon
  let isDoing = wish notin {StopMoon, MoonComes, WakeMoon} and fx.now - didAt < QuietFor
  l.todo =
    if isDoing: Nothing
    elif wish == StopMoon or fx.now - l.wishedAt >= WishFor: wish
    else: Nothing

# Which key

func foeWithin(fx: Effects; team: int8; p: Point; far: float32): bool =
  result = false
  for u in 0..<MaxHeroes:
    if fx.heroAt(u) and fx.seen.units[u].team != team and within(fx.seen.units[u].p, p, far):
      return true

proc isDue(l: Lessons; w: World; fx: Effects; me: HeroId; lesson: Lesson): bool =
  let hero = fx.seen.units[me]
  let team = hero.team
  let moon = fx.seen.units[MoonPlace]
  let crab = fx.seen.units[CrabPlace]
  let isMoonOpen = fx.seen.moon.phase == Play and not fx.seen.moon.isFed and
    not fx.seen.moon.isHidden
  let moonFar = distance(moon.p, hero.p)
  let isDay = fx.seen.moon.phase == Up and not fx.seen.moon.warned
  let canHitCrab = isDay and crab.alive and crab.team != team
  let reach = max(5.5, w.units[me].stats.range + 2)
  let onMoon = w.halley[me].onMoon
  let onShot = not onMoon and w.heroes[me].again[Slot.Space].again == HalleyJumpOff
  let isStuck = hero.flags * {Stun, Air} != {}
  let isDown = w.heroes[me].where == Ground
  func isReady(w: World; me: HeroId; slot: Slot): bool {.nimcall.} =
    w.heroes[me].readyAt[slot] <= w.tick
  case lesson
  of Nothing: result = false
  of TakeCard: result = w.heroes[me].hand.len > 0
  of Land:
    result = w.heroes[me].where == Sky and not w.heroes[me].pickedLand and
      w.heroes[me].hand.len == 0
  of Kick: result = isDown and onMoon
  of JumpOff: result = isDown and onShot
  else:
    if not isDown or onMoon or onShot or isStuck: result = false
    else:
      case lesson
      of JumpOnMoon:
        result = hero.hero == Halley and isMoonOpen and moonFar < MoonRadius + 6.5 and
          w.isReady(me, Space) and Root notin hero.flags
      of Hit:
        result = (isMoonOpen and moonFar < MoonRadius + reach) or
          fx.foeWithin(team, hero.p, reach) or
          (canHitCrab and within(crab.p, hero.p, reach + 2))
      of Walk:
        result = fx.now - l.landedAt > 3 and w.heroes[me].input.walk == Stand and
          not fx.foeWithin(team, hero.p, reach)
      of UseQ:
        result = Hit in l.learnt and w.isReady(me, Q) and
          (fx.foeWithin(team, hero.p, FarFoe) or
          (canHitCrab and within(crab.p, hero.p, 12)) or
          (isMoonOpen and moonFar < MoonRadius + 8))
      of UseSpace:
        result = Hit in l.learnt and hero.hero != Halley and isDay and w.isReady(me, Space) and
          Root notin hero.flags and fx.foeWithin(team, hero.p, 12)
      of UseR:
        result = Hit in l.learnt and isDay and w.isReady(me, R) and
          fx.foeWithin(team, hero.p, UltimateReach[hero.hero])
      else: result = false

proc teach(l: var Lessons; w: World; fx: Effects; me: HeroId) =
  if w.heroes[me].input.walk != Stand: did l, Walk, Twice
  if l.lesson != Nothing:
    if fx.now - l.shownAt > ShowLeast: l.lastAt[l.lesson] = fx.now
    if not l.isDue(w, fx, me, l.lesson): l.lesson = Nothing
    if l.lesson == Nothing: l.restedAt = fx.now
  elif fx.now - l.restedAt > RestFor:
    for lesson in Lesson:
      if lesson notin l.learnt and
          (l.lastAt[lesson] == 0 or fx.now - l.lastAt[lesson] > AgainAfter) and
          l.isDue(w, fx, me, lesson):
        l.lesson = lesson
        l.shownAt = fx.now
        break

proc update*(l: var Lessons; w: World; fx: Effects; me: HeroId; chapter: Chapter) =
  ## Once a frame, for a player who is new.
  if w.over:
    l.todo = Nothing
    l.lesson = Nothing
  else:
    leadOn l, w, fx, w.units[me].team, chapter
    teach l, w, fx, me
