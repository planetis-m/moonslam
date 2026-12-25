## Puts things into the world. Callers fill in what is special; the procs add
## what follows from it: the team, `bornAt`, a unit direction, the first corner.
## What is spawned acts from the next tick on. `keep` is for who will ask for it
## again, `add` for all others.

import std/math
import ../core/[chance, points, pools, ticks]
import arena, combat, defs, motion, state

const
  HoleEvery: int32 = 1
  HoleShutFor = ticks(0.2)    ## whoever stands on a hole after a trip must step off
  ReturnRange: float32 = 20
  Muzzle: float32 = 0.9
  HopNear: float32 = 1.2      ## how close a shot may come to someone who hops

proc newWorld*(seed: uint32): World =
  ## A match at its first tick, without heroes.
  result = World(chance: Chance(seed: seed))
  result.downAt = FirstSkyFor
  result.moon.until = FirstSkyFor + DayFor
  result.units[MoonPlace] = Unit(kind: MoonUnit, h: MoonHeight, prevH: MoonHeight,
    r: MoonRadius)
  result.units[CrabPlace] = Unit(kind: CrabUnit, r: CrabRadius)
  for team in 0..1:
    let core = coreOf(int8(team))
    let face = point(if team == 0: 1'f32 else: -1'f32, 0)
    result.units[core] = Unit(kind: CoreUnit, alive: true, team: int8(team), p: Cores[team],
      prev: Cores[team], face: face, r: CoreRadius, hp: float32(CoreWindows),
      stats: Stats(maxHp: float32(CoreWindows)))
    for i in 0..1:
      result.units[core + 1 + i] = Unit(kind: LighthouseUnit, alive: true, team: int8(team),
        p: Lighthouses[team][i], prev: Lighthouses[team][i], face: face, r: LighthouseRadius,
        hp: 1)
  for i in 0..<MaxProps: result.units[FirstProp + i].kind = PropUnit

proc tell*(w: var World; event: Event) = add w.events, event
  ## `unit` did it to `other`, at `at`. Besides that:
  ## - `HasCast`, `Attacked`: `at` is the aim, `amount` the windup in seconds.
  ## - `HeroKilled`, `CoreSlammed`: more in `knockOuts` and `lastSlam`.
  ## - `RopeTaken`: `count` is the crab's new team, `amount` the old one.
  ## - `NoxClaw`: `count` is 1 for a blow out of the shade.
  ## - `MoonTurned`: `count` is the phase. `MoonFedUp`, `MatchOver`: the team.

proc show*(w: var World; fx: Fx; at: Point; by = Nobody; to = Nobody; dir = Point();
    r: float32 = 1; h: float32 = 0; amount: float32 = 0; team = NoTeam) =
  ## An effect. With a `team`, only that team may see it.
  add w.events, Event(kind: FxShown, fx: fx, at: at, unit: by, other: to, dir: dir,
    r: r, h: h, amount: amount, team: team)

func teamOf(w: World; origin: Origin): int8 =
  if origin.unit != Nobody: w.units[origin.unit].team else: NoTeam

func aheadOf(w: World; dir: Point; unit: MaybeUnit): Point =
  if unit != Nobody: normalized(dir, w.units[unit].face) else: normalized(dir)

# Shots

proc keep*(w: var World; shot: Shot): Handle =
  ## `origin.unit` shoots from `p` along `dir`. With `banks` it flies
  ## `BankRange`.
  var one = shot
  one.team = w.teamOf(shot.origin)
  one.dir = w.aheadOf(shot.dir, shot.origin.unit)
  one.bornAt = w.tick
  one.stops = not shot.under
  if one.banks: one.range = BankRange
  add one.corners, shot.p
  result = w.shots.keep(one)

proc add*(w: var World; shot: Shot) = discard w.keep(shot)

func swingFx(kind: HeroKind): Fx =
  case kind
  of Digby: DigbyJab
  of Khep: KhepShove
  of Nox: NoxClaw
  of Halley, Thump, Moss, Laika, Mira, Newt: ThumpFist

proc swingArc(w: var World; h: HeroId; target: MaybeUnit; at: Point; hit: Hit) =
  let kind = w.heroes[h].kind
  let p = w.units[h].p
  let dir = direction(p, at, w.units[h].face)
  let reach = w.units[h].stats.range + 0.5
  let isAmbush = kind == Nox and w.tick < w.nox[h].ambushUntil
  tell w, Event(kind: FxShown, fx: swingFx(kind), unit: h, at: p, dir: dir, r: reach,
    amount: float32(w.heroes[h].strikes), count: if isAmbush: 1 else: 0)
  for u in w.reached(p, reach, w.units[h].team):
    var isHit = u == target
    if not isHit and (u < FirstProp or w.props.items[u - FirstProp].isTarget):
      let far = distance(p, w.units[u].p)
      isHit = w.isClear(p, w.units[u].p)
      if far > 0.8:
        let half = Heroes[kind].attack.half + arcsin(min(1'f32, w.units[u].r / far))
        if abs(turnAngle(dir, w.units[u].p - p)) > half: isHit = false
    if isHit:
      var one = hit
      one.target = u
      hurt w, one

proc swing*(w: var World; h: HeroId; target: MaybeUnit; at: Point; origin: Origin) =
  ## The plain basic attack: a melee arc or a shot, `origin.strength` of it.
  let attack = Heroes[w.heroes[h].kind].attack
  let damage = w.units[h].stats.power * origin.strength
  let p = w.units[h].p
  if attack.isMelee:
    swingArc w, h, target, at, Hit(origin: origin, kind: Basic, damage: damage,
      comesFrom: p, isMelee: true)
  else:
    let face = w.units[h].face
    let muzzle = offset(p, direction(p, at, face), Muzzle)
    add w, Shot(kind: attack.shot, hurt: Basic, origin: origin, p: muzzle,
      dir: direction(muzzle, at, face), speed: attack.speed, r: attack.width, damage: damage,
      range: w.units[h].stats.range + 1.5, homing: target)

proc bend*(w: var World; i: ShotId; dir: Point) =
  ## Turns a shot; its way so far keeps the corner.
  let count = w.shots.items[i].corners.len
  if not within(w.shots.items[i].corners.items[count - 1], w.shots.items[i].p, 1):
    add w.shots.items[i].corners, w.shots.items[i].p
  w.shots.items[i].dir = normalized(dir, w.shots.items[i].dir)

proc sendBack*(w: var World; i: ShotId; by: UnitId) =
  ## The shot turns around and now belongs to `by`.
  inc w.shots.items[i].turns
  bend w, i, -w.shots.items[i].dir
  var owner: MaybeUnit = by
  if by >= FirstProp: owner = w.props.items[by - FirstProp].owner
  w.shots.items[i].team = w.units[by].team
  w.shots.items[i].origin.unit = owner
  w.shots.items[i].origin.isCopy = true
  w.shots.items[i].hits = Bits(0)
  incl w.shots.items[i].hits, by
  let flown = w.shots.items[i].flown
  if w.shots.items[i].banks:
    w.shots.items[i].range = flown + BankRange
    w.shots.items[i].mostBounces = w.shots.items[i].bounces + BankBounces
  else:
    w.shots.items[i].homing = Nobody
    w.shots.items[i].range = flown + ReturnRange
  show w, CoreReturn, w.shots.items[i].p, by = by, dir = w.shots.items[i].dir

proc stopShot*(w: var World; i: int; fate: ShotFate) =
  ## Ends a shot without `rules.shotEnds`: for a hero whose own rule ends it.
  if w.shots.place[i] in {New, Used}:
    w.shots.place[i] = Done
    tell w, Event(kind: ShotEnded, unit: w.shots.items[i].origin.unit, fate: fate,
      shot: w.shots.handle(i), at: w.shots.items[i].p, dir: w.shots.items[i].dir,
      count: int16(w.shots.items[i].bounces))

proc letHop*(w: var World; i: int) =
  ## Heroes can hop over a shot that runs in the floor, as over a wave.
  for u in 0..<MaxHeroes:
    let isClose = within(w.units[u].p, w.shots.items[i].p,
      w.shots.items[i].r + w.units[u].r + HopNear)
    if u in w.shots.items[i].hopping:
      if not isClose:
        excl w.shots.items[i].hopping, u
        excl w.shots.items[i].hits, u
    elif isClose and u notin w.shots.items[i].hits and w.hopsOver(u) and
        w.canTouch(w.shots.items[i].team, u):
      incl w.shots.items[i].hopping, u
      incl w.shots.items[i].hits, u
      tell w, Event(kind: WaveCleared, unit: u, at: w.units[u].p,
        other: w.shots.items[i].origin.unit)

# Areas

proc keep*(w: var World; zone: Zone): Handle =
  ## Acts at `armAt`, and until `until`.
  var one = zone
  one.team = w.teamOf(zone.origin)
  one.dir = w.aheadOf(zone.dir, zone.origin.unit)
  one.bornAt = w.tick
  if one.armAt < w.tick: one.armAt = w.tick
  if one.until < one.armAt: one.until = one.armAt
  result = w.zones.keep(one)

proc add*(w: var World; zone: Zone) = discard w.keep(zone)

proc keep*(w: var World; wave: Wave): Handle =
  ## Runs from `startAt` on, or at once.
  var one = wave
  one.team = w.teamOf(wave.origin)
  one.dir = w.aheadOf(wave.dir, wave.origin.unit)
  if one.startAt < w.tick: one.startAt = w.tick
  result = w.waves.keep(one)

proc add*(w: var World; wave: Wave) = discard w.keep(wave)

proc keep*(w: var World; wall: Wall): Handle =
  ## From `a` to `b`, until `until`. With an owner it lets their team through.
  var one = wall
  one.team = if wall.owner != Nobody: w.units[wall.owner].team else: NoTeam
  one.normal = normalized(perpendicular(wall.b - wall.a))
  one.bornAt = w.tick
  result = w.walls.keep(one)

proc add*(w: var World; wall: Wall) = discard w.keep(wall)

proc keep*(w: var World; track: Track): Handle =
  ## Behind `track.shot` or `track.unit`.
  var one = track
  one.team = w.teamOf(track.origin)
  one.bornAt = w.tick
  one.nextAt = w.tick + track.every
  if w.shots.has(track.shot):
    let i = track.shot.index
    one.p = w.shots.items[i].p
    one.dir = w.shots.items[i].dir
    one.speed = w.shots.items[i].speed
    one.corner = int32(w.shots.items[i].corners.len - 1)
  elif track.unit != Nobody:
    one.p = w.units[track.unit].p
    one.dir = w.units[track.unit].face
    if w.units[track.unit].motion.kind != Free:
      one.dir = direction(w.units[track.unit].motion.start, w.units[track.unit].motion.goal,
        one.dir)
  result = w.tracks.keep(one)

proc add*(w: var World; track: Track) = discard w.keep(track)

proc keep*(w: var World; prop: Prop; unit: Unit): Handle =
  ## `unit` is `World.units[unitOf(handle)]` from now on. Without `until` it
  ## stays until it is removed, dawn included.
  var one = prop
  one.bornAt = w.tick
  if one.until == 0: one.until = high(int32)
  result = w.props.keep(one)
  if w.props.has(result):
    let u = unitOf(result)
    w.units[u] = unit
    w.units[u].kind = PropUnit
    w.units[u].alive = true
    w.units[u].team = w.units[prop.owner].team
    w.units[u].face = w.aheadOf(unit.face, prop.owner)
    w.units[u].prev = unit.p
    w.units[u].prevH = unit.h
    if unit.hp == 0: w.units[u].hp = 1
    if unit.stats.maxHp < w.units[u].hp: w.units[u].stats.maxHp = w.units[u].hp
    w.units[u].flags = prop.flags

proc add*(w: var World; prop: Prop; unit: Unit) = discard w.keep(prop, unit)

proc light*(w: var World; light: Light) =
  ## In place of the owner's of that kind.
  if light.kind != Loose:
    for i in countdown(w.lights.len - 1, 0):
      if w.lights.items[i].kind == light.kind and w.lights.items[i].owner == light.owner:
        remove w.lights, i
  add w.lights, light

proc darken*(w: var World; team: int8; time: int32) =
  ## Night for everybody; the other team also sees less.
  let until = w.tick + time
  let foes = other(team)
  w.dimUntil[foes] = max(w.dimUntil[foes], until)
  w.eclipseUntil = max(w.eclipseUntil, until)

# Holes

proc hole*(w: var World; p: Point; opensFor, time: int32; origin: Origin) =
  ## At `p` and at the mirrored spot, but not too near a core.
  if canArrive(p, 0) and canArrive(p, 1):
    for q in [p, -p]:
      add w, Zone(kind: CoreHole, affects: Everyone, origin: origin, p: q, r: HoleRadius,
        armAt: w.tick + opensFor, until: w.tick + opensFor + time, every: HoleEvery)

proc holeTicks*(w: var World; i: ZoneId; inside: Bits) =
  ## Heroes who have just stepped on it fall through the floor.
  for h in 0..<MaxHeroes:
    if h in inside and within(w.units[h].p, w.zones.items[i].p, HoleRadius):
      let isNew = w.tick - w.heroes[h].holeAt > HoleShutFor
      w.heroes[h].holeAt = w.tick
      if isNew and w.units[h].motion.kind == Free and w.units[h].h <= 0.3 and
          w.units[h].flags * {Root, Under, Air} == {} and
          canArrive(-w.units[h].p, w.units[h].team):
        show w, CoreFallIn, w.units[h].p, by = h, dir = w.units[h].face
        interrupt w, h
        tunnel w, h, HoleFor, IntoHole

proc popOut*(w: var World; u: UnitId) =
  w.heroes[u].holeAt = w.tick
  show w, CorePopOut, w.units[u].p, by = u, dir = w.units[u].face
