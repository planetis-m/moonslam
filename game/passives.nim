## What heroes and items change about a hit or a number. Everything here only
## reads, but for Mira's tabs; what they cause stands in `items` and the heroes.

import ../core/[points, pools, ticks]
import arena, defs, motion, state

const
  JabMore: float32 = 0.08    ## Digby, for each attack in a row on one hero
  JabMost*: float32 = 0.4
  JabKeepFor = ticks(2)
  AmbushMore: float32 = 0.4  ## Nox, out of the shade
  ShadeSpeed: float32 = 0.12
  LampFar*: float32 = 20      ## Digby
  LampHalf*: float32 = degrees(45)
  SuperballMore*: float32 = 0.2 ## a bounce
  SuperballBounces*: int32 = 3 ## that count
  StrawDay*: float32 = 0.15
  StrawNight*: float32 = 0.25
  SkatesMore*: float32 = 0.08 ## a second
  SkatesMost*: float32 = 0.4

# Numbers

func isNight*(w: World): bool =
  if w.tick < w.eclipseUntil: result = true
  elif w.moon.phase == Up: result = w.moon.warned
  else: result = w.moon.phase != Back

func add(sum: var Mods; mods: Mods) =
  sum.power += mods.power
  sum.maxHp += mods.maxHp
  sum.armor += mods.armor
  sum.haste += mods.haste
  sum.speed += mods.speed
  sum.lifesteal += mods.lifesteal
  sum.range += mods.range
  sum.size += mods.size
  sum.space += mods.space

func itemMods(w: World; h: UnitId): Mods =
  ## From `Items`, and what the straw and the skates add now.
  result = Mods()
  for i in 0..<w.heroes[h].items.len: result.add Items[w.heroes[h].items.items[i]].mods
  if Straw in w.heroes[h].has:
    result.lifesteal += (if w.isNight: StrawNight else: StrawDay)
  if Skates in w.heroes[h].has:
    let run = seconds(w.heroes[h].itemState.skatesFor)
    result.speed += min(SkatesMost, run * SkatesMore)

func isShaded*(w: World; u: UnitId): bool =
  ## Where Nox and a cardboard Nox hide.
  InLight notin w.units[u].flags and (w.units[u].isDark or w.units[u].grass >= 0)

func khepMods(w: World; h: UnitId): Mods =
  let size = float32(w.khep[h].size)
  result = Mods(range: 0.3 * size, armor: 7 * size)

func noxMods(w: World; h: UnitId): Mods =
  if w.isShaded(h): Mods(speed: ShadeSpeed) else: Mods()

func heroMods(w: World; h: UnitId): Mods =
  case w.heroes[h].kind
  of Khep: w.khepMods h
  of Nox: w.noxMods h
  of Halley, Thump, Moss, Digby, Laika, Mira, Newt: Mods()

proc restat*(w: var World; h: UnitId) =
  ## Works out `stats` from the hero, items, buffs and the above. Of several
  ## slows only the strongest counts. More health comes filled.
  let kind = w.heroes[h].kind
  var sum = w.itemMods(h)
  sum.add w.heroMods(h)
  var slow: float32 = 0
  for i in 0..<w.units[h].buffs.len:
    let speed = w.units[h].buffs.items[i].speed
    if speed < 0: slow = max(slow, -speed)
    else: sum.speed += speed
    sum.haste += w.units[h].buffs.items[i].haste
  let before = w.units[h].stats.maxHp
  let maxHp = Heroes[kind].hp + sum.maxHp
  let interval = float32(Heroes[kind].interval) * 100 / (100 + max(-50'f32, sum.haste))
  w.units[h].stats = Stats(power: Heroes[kind].power + sum.power,
    armor: Heroes[kind].armor + sum.armor, haste: sum.haste,
    speed: Heroes[kind].speed * (1 + min(0.9'f32, sum.speed)) * (1 - min(0.95'f32, slow)),
    lifesteal: sum.lifesteal, range: Heroes[kind].range + sum.range, maxHp: maxHp,
    size: 1 + sum.size, space: 1 + sum.space, interval: int32(interval + 0.5))
  w.units[h].r = Heroes[kind].radius * (1 + min(0.5'f32, sum.size) / 3)
  if w.units[h].alive and maxHp > before: w.units[h].hp += maxHp - before
  if w.units[h].hp > maxHp: w.units[h].hp = maxHp

# Hits. `combat.hurt` asks before a hit counts.

func isReady*(w: World; h: UnitId; item: ItemKind): bool =
  ## Whether the hero has it, and it has rested.
  item in w.heroes[h].has and w.tick >= w.heroes[h].itemState.readyAt[item]

func itemsBeforeHit*(w: World; hit: var Hit) =
  ## Not for `secondary` ones.
  if Superball in w.heroes[hit.origin.unit].has and w.shots.has(hit.shot):
    let i = hit.shot.index
    if w.shots.items[i].banks:
      hit.bonus += SuperballMore * float32(min(SuperballBounces, w.shots.items[i].bounces))

func jabBonus*(w: World; h, u: UnitId): float32 =
  ## For Digby's attacks in a row on the hero `u`.
  if u < MaxHeroes and w.tick - w.digby[h].jabbedAt[u] <= JabKeepFor:
    min(JabMost, float32(w.digby[h].jabs[u]) * JabMore)
  else: 0

func digbyBeforeHit(w: World; hit: var Hit) =
  if hit.kind == Basic: hit.bonus += w.jabBonus(hit.origin.unit, hit.target)

func khepBeforeHit(w: World; hit: var Hit) =
  if hit.kind == Basic: hit.bonus += 0.12 * float32(w.khep[hit.origin.unit].size)

func noxBeforeHit(w: World; hit: var Hit) =
  ## All her hits of the tick in which the first comes out of the shade.
  let h = hit.origin.unit
  if hit.target < MaxHeroes and not hit.isDot and
      (w.tick < w.nox[h].ambushUntil or w.tick == w.nox[h].struckAt):
    hit.bonus += AmbushMore

func heroBeforeHit*(w: World; hit: var Hit) =
  ## The dealer's own bonus. Not for `secondary` ones.
  case w.heroes[hit.origin.unit].kind
  of Digby: w.digbyBeforeHit hit
  of Khep: w.khepBeforeHit hit
  of Nox: w.noxBeforeHit hit
  of Halley, Thump, Moss, Laika, Mira, Newt: discard

proc miraTakes*(m: var MiraState; hit: var Hit; tick: int32) =
  ## Of a press that hits both her and her image only the greater damage counts.
  ## `m.passing` says that this hit comes from the image. What is left is new.
  if hit.origin.unit == Nobody: return
  var at = -1
  for i in countdown(m.tabs.len - 1, 0):
    if m.tabs.items[i].until < tick: m.tabs.remove i
  for i in 0..<m.tabs.len:
    if m.tabs.items[i].press == hit.origin.press and m.tabs.items[i].cause == hit.cause: at = i
  if at < 0:
    at = m.tabs.len
    m.tabs.add Tab(press: hit.origin.press, cause: hit.cause)
    if at == m.tabs.len: return
  let before = max(m.tabs.items[at].own, m.tabs.items[at].passed)
  if m.passing: m.tabs.items[at].passed += hit.damage
  else: m.tabs.items[at].own += hit.damage
  m.tabs.items[at].until = tick + (if hit.origin.slot == Basic: ticks(0.3) else: ticks(6))
  hit.damage = max(m.tabs.items[at].own, m.tabs.items[at].passed) - before

func isShutOut*(w: World; h: UnitId; origin: Origin): bool =
  ## Whether the umbrella blocks this press, or has already.
  let blocked = w.heroes[h].itemState.blockedPress
  result = (blocked != 0 and blocked == origin.press) or w.isReady(h, Umbrella)

func sendsBack*(w: World; u: UnitId): bool =
  ## Whether a shot that meets `u` flies back.
  Reflect in w.units[u].flags or (u < MaxHeroes and w.isReady(u, Sender))

func opensParachute*(w: World; h: UnitId): bool = w.isReady(h, Parachute)

# Sight

func lampShows*(w: World; h, u: UnitId): bool =
  ## Whether `h` is a Digby whose lamp shines on `u`.
  result = w.heroes[h].kind == Digby and w.onField(h) and w.units[h].h > -0.3 and
    w.units[h].flags * {Under, Invisible} == {} and
    within(w.units[h].p, w.units[u].p, LampFar)
  if result:
    let lamp = headingDir(w.digby[h].lampYaw)
    result = abs(turnAngle(lamp, w.units[u].p - w.units[h].p)) <= LampHalf and
      w.isClear(w.units[h].p, w.units[u].p)
