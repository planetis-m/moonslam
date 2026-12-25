## A field to try heroes on, and what the tests of the rules ask of it.

import ../core/[points, pools]
import ../game/[combat, defs, moon, motion, rules, spawn, state, step, turn]

const
  Taken*: float32 = 100'f32 / 127.4 ## what a Halley's armor lets through
  Start* = Point(x: -20, z: 5)
  Away* = Point(x: 30, z: -8)
  FromFoe* = Origin(unit: 3, slot: Q, press: 99)

func near*(a, b: float32; slack: float32 = 0.01): bool = abs(a - b) <= slack

func near*(a, b: Point; slack: float32 = 0.01): bool =
  near(a.x, b.x, slack) and near(a.z, b.z, slack)

proc put*(w: var World; h: UnitId; p: Point) =
  ## On the ground, healthy, with nothing on them.
  w.units[h].alive = true
  w.units[h].p = p
  w.units[h].prev = p
  w.units[h].h = 0
  w.units[h].hp = w.units[h].stats.maxHp
  w.units[h].motion = Motion()
  w.heroes[h].where = Ground
  w.heroes[h].hasLand = false
  w.heroes[h].isOpening = false
  w.heroes[h].isDawn = false

proc enter*(w: var World; h: HeroId; kind: HeroKind; p: Point) =
  ## Looking east.
  addHero w, h, kind, (if h < 3: 0'i8 else: 1'i8)
  put w, h, p
  w.heroes[h].input.aim = p + point(1, 0)

proc newDuel*(kind: HeroKind; foe: Point; p = Start): World =
  ## `kind` as 0 and a Halley as 3, without day, moon and crab.
  result = newWorld(1)
  result.isSandbox = true
  enter result, 0, kind, p
  enter result, 3, Halley, foe

proc rollIn*(w: var World; p: Point; v = Point(); naps = true) =
  ## A moon at play. While it naps, only kicks move it.
  w.moon = Moon(phase: Play, since: w.tick, until: w.tick + MoonPatience, warned: true,
    napUntil: if naps: w.tick + MoonPatience else: 0, rollsTo: p.x)
  w.units[MoonPlace].alive = true
  w.units[MoonPlace].p = p
  w.units[MoonPlace].prev = p
  w.units[MoonPlace].v = v
  w.units[MoonPlace].h = 0
  w.units[MoonPlace].motion = Motion()

proc run*(w: var World; count: int32) =
  for i in 0..<count: step w

proc press*(w: var World; slot: Slot; aim: Point) =
  ## Hero 0 does.
  w.heroes[0].input.aim = aim
  w.heroes[0].input.casts = {slot}
  step w

proc knockOut*(w: var World) =
  ## The foe does it to hero 0.
  hurt w, Hit(origin: FromFoe, target: 0, damage: 99999)
  settle w

proc breakDawn*(w: var World) =
  ## The moon slammed so long ago that dawn breaks with this tick.
  w.moon = Moon(phase: Slam, since: w.tick + 1 - DawnAfter, until: w.tick + 100)
  w.dawnAt = Never
  step w

func lost*(w: World; u: UnitId): float32 = w.units[u].stats.maxHp - w.units[u].hp

func count*(w: World; kind: EventKind): int =
  ## How often in this tick.
  result = 0
  for i in 0..<w.events.len:
    if w.events.items[i].kind == kind: inc result

func shown*(w: World; fx: Fx): int =
  ## How often in this tick.
  result = 0
  for i in 0..<w.events.len:
    if w.events.items[i].kind == FxShown and w.events.items[i].fx == fx: inc result

func firstShot*(w: World): int =
  ## Or -1.
  result = -1
  for i in countdown(w.shots.top - 1, 0):
    if w.shots.place[i] in {New, Used}: result = i

func alive*[N: static int; T](pool: Pool[N, T]): int =
  result = 0
  for i in 0..<pool.top:
    if pool.place[i] in {New, Used}: inc result

func count*(w: World; kind: ZoneKind): int =
  result = 0
  for i in 0..<w.zones.top:
    if w.zones.place[i] in {New, Used} and w.zones.items[i].kind == kind: inc result

func count*(w: World; kind: PropKind): int =
  result = 0
  for i in 0..<w.props.top:
    if w.props.place[i] in {New, Used} and w.props.items[i].kind == kind: inc result

func missed*(w: World): int =
  ## What found no room.
  w.shots.missed + w.zones.missed + w.waves.missed + w.walls.missed + w.tracks.missed +
    w.props.missed + w.lights.missed + w.hits.missed + w.events.missed
