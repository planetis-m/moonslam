## Thump, the walking drum: shockwaves that come twice.

import ../../core/[points, pools, ticks]
import ../[arena, combat, defs, moon, motion, spawn, state]

const
  EncoreAfter = ticks(1.2)
  EncorePart: float32 = 0.4   ## strength of the encore
  RingEvery: int32 = 3        ## attacks
  RingFar: float32 = 4.5
  RingSpeed: float32 = 14
  RingPart: float32 = 0.4     ## of his power
  BassHalf: float32 = degrees(30)
  BassFar: float32 = 16
  BassSpeed: float32 = 19
  BassSlow: float32 = 0.35
  BassSlowFor = ticks(1.5)
  EncoreSlowFor = ticks(0.6)
  RipplePart: float32 = 0.5   ## of the bass's damage
  RippleRadius: float32 = 1.5
  FlopFor = ticks(0.8)
  FlopPeak: float32 = 3.4
  FlopRadius: float32 = 4
  FlopSpeed: float32 = 13
  FlopAirFor = ticks(0.6)
  TourGap = ticks(1.6)
  TourSpeed: float32 = 24
  TourThick: float32 = 1.6
  TourOver: float32 = 3       ## how far it runs past the stadium's edge
  TourAirFor = ticks(0.5)
  TourThird: float32 = 0.5    ## bonus of the third wave on whom all three hit
  DunkFar: float32 = 6
  DunkFor = ticks(0.85)
  DunkPeak: float32 = 5.5

proc stopTour(w: var World; h: HeroId) =
  ## Only before it has started: `rolling` is empty from then on.
  for i in 0..<w.thump[h].rolling.len: finish w.waves, w.thump[h].rolling.items[i]
  w.thump[h].rolling.len = 0

proc tickThump*(w: var World; h: HeroId) =
  ## The waves of a tour roll with him until it starts.
  for i in 0..<w.thump[h].rolling.len:
    let wave = w.thump[h].rolling.items[i]
    if w.waves.has(wave): w.waves.items[wave.index].p = w.units[h].p

proc cancelThump*(w: var World; h: HeroId; cut: Cut) =
  stopTour w, h
  # A stun in the air doesn't end a leap, a throw does.
  if cut != Held or w.units[h].motion.landing != ThumpFlop: finish w.zones, w.thump[h].flop

# Shockwaves

proc encore(w: var World; wave: Wave) =
  ## The same again, later and softer.
  var soft = wave
  soft.nth = 1
  soft.startAt = w.tick + EncoreAfter
  soft.damage *= EncorePart
  soft.origin.strength *= EncorePart
  add w, soft

func blowOf(wave: Wave; u: UnitId): Hit =
  Hit(origin: wave.origin, target: u, damage: wave.damage, comesFrom: wave.p,
    secondary: wave.nth > 0)

# Attack

proc strikeThump*(w: var World; h: HeroId; target: MaybeUnit; at: Point; origin: Origin) =
  ## Every third one also sends a ring.
  swing w, h, target, at, origin
  w.thump[h].beat = (w.thump[h].beat + 1) mod RingEvery
  w.units[h].look[0] = float32(w.thump[h].beat)
  if w.thump[h].beat == 0:
    let ring = Wave(kind: ThumpRing, origin: origin, p: w.units[h].p, speed: RingSpeed,
      reach: RingFar, damage: w.units[h].stats.power * RingPart * origin.strength)
    add w, ring
    encore w, ring

proc ringHits*(w: var World; i: WaveId; u: UnitId) =
  var hit = blowOf(w.waves.items[i], u)
  hit.kind = Basic
  hit.secondary = true
  hurt w, hit

# Q

proc castBass*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  let p = w.units[h].p
  let bass = Wave(kind: ThumpBass, origin: origin, p: p,
    dir: direction(p, aim, w.units[h].face), half: BassHalf, speed: BassSpeed, reach: BassFar,
    damage: w.slotDamage(origin))
  add w, bass
  encore w, bass

proc bassRuns*(w: var World; i: WaveId) =
  ## At a wall, or at its end, the wave's middle turns into a bouncing ripple.
  let wave = w.waves.items[i]
  if wave.nth == 0 and wave.checked < wave.reach:
    let wall = w.shotMeets(offset(wave.p, wave.dir, wave.checked), wave.dir,
      wave.front - wave.checked, BankPad, wave.team)
    w.waves.items[i].checked = wave.front
    if wall.hit or wave.front >= wave.reach:
      w.waves.items[i].checked = wave.reach
      add w, Shot(kind: ThumpRipple, origin: wave.origin,
        p: offset(wave.p, wave.dir, wave.checked + wall.d), dir: wave.dir, h: 0.3,
        r: RippleRadius, speed: BankSpeed, damage: wave.damage * RipplePart, slow: BassSlow,
        slowFor: BassSlowFor, banks: true)

proc bassHits*(w: var World; i: WaveId; u: UnitId) =
  let wave = w.waves.items[i]
  var hit = blowOf(wave, u)
  hit.slow = BassSlow
  hit.slowFor = BassSlowFor
  if wave.nth > 0:
    hit.slowFor = EncoreSlowFor
    hit.slowAs = Echoed
  hurt w, hit

# SPACE

proc castFlop*(w: var World; h: HeroId; aim: Point; origin: Origin) =
  leap w, h, aim, FlopFor, FlopPeak, ThumpFlop, origin
  let landing = w.units[h].motion.until
  w.thump[h].flop = w.keep(Zone(kind: ThumpFlop, origin: origin, p: w.units[h].motion.goal,
    r: FlopRadius, armAt: landing, until: landing))

proc dunk(w: var World; h: HeroId) =
  let p = w.units[MoonPlace].p
  let dir = w.gloveDir(h, direction(p, Cores[other(w.units[h].team)]))
  if w.throwMoon(h, dir, DunkFar, DunkFor, DunkPeak, 0):
    show w, ThumpDunk, p, by = h, dir = dir, r = DunkFar, amount = seconds(DunkFor)

proc flopLands*(w: var World; h: HeroId; origin: Origin) =
  ## Onto people, or a dunk of the moon.
  let p = w.units[h].p
  let damage = w.slotDamage(origin)
  finish w.zones, w.thump[h].flop
  show w, ThumpLand, p, by = h, dir = w.units[h].face, r = FlopRadius
  if not origin.isCopy and within(w.units[MoonPlace].p, p, FlopRadius + MoonRadius): dunk w, h
  var under = w.inside(Zone(team: w.units[h].team, p: p, r: FlopRadius))
  excl under, MoonPlace
  hurtAll w, under, Hit(origin: origin, damage: damage, comesFrom: p, airFor: FlopAirFor)
  encore w, Wave(kind: ThumpFlop, origin: origin, p: p, speed: FlopSpeed, reach: FlopRadius,
    damage: damage)

proc flopHits*(w: var World; i: WaveId; u: UnitId) =
  let hit = blowOf(w.waves.items[i], u)
  hurt w, hit

# R

proc startTour*(w: var World; h: HeroId; origin: Origin) =
  ## The waves exist from the windup on and roll with him.
  let p = w.units[h].p
  var far: float32 = 0
  for i in 0..<8: far = max(far, distance(TheArena.edges[i].a, p))
  for u in 0..<MaxUnits: w.thump[h].tolls[u] = 0
  for nth in 0'i32..2'i32:
    let wave = w.keep(Wave(kind: ThumpTour, origin: origin, p: p, speed: TourSpeed,
      reach: far + TourOver, thick: TourThick, nth: nth,
      startAt: w.heroes[h].casting.fireAt + nth * TourGap, damage: w.slotDamage(origin)))
    add w.thump[h].rolling, wave

proc castTour*(w: var World; h: HeroId) =
  ## From here on they run by themselves.
  w.thump[h].rolling.len = 0

proc tourHits*(w: var World; i: WaveId; u: UnitId) =
  ## Not things, only heroes and what looks like one. The first wave alone kicks
  ## the moon.
  if u >= FirstProp and not w.props.items[u - FirstProp].isDecoy: return
  let wave = w.waves.items[i]
  let h = wave.origin.unit
  var hit = blowOf(wave, u)
  hit.secondary = false
  hit.push = if wave.nth == 0: KickAbility else: 0
  hit.airFor = TourAirFor
  if wave.nth == 2 and w.thump[h].tolls[u] == 2: hit.bonus = TourThird
  if w.hurt(hit): inc w.thump[h].tolls[u]
