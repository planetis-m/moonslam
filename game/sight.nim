## Who sees and knows whom. `look` works it out every few ticks; the rest reads
## its result.

import ../core/[points, pools]
import arena, defs, motion, passives, state

func isDark*(w: World; p: Point): bool =
  ## Whether no light reaches `p`.
  if not w.isNight: return false
  for i in 0..<w.lights.len:
    let carrier = w.lights.items[i].unit
    var at = w.lights.items[i].p
    var isLit = true
    if carrier != Nobody:
      at = w.units[carrier].p
      isLit = w.units[carrier].alive
    if isLit and within(at, p, w.lights.items[i].r): return false
  if w.tick >= w.eclipseUntil and w.moon.phase in {Play, Slam} and
      within(w.units[MoonPlace].p, p, MoonLight):
    return false
  for u in FirstBuilding..<CrabPlace:
    let r = if w.units[u].kind == CoreUnit: CoreLight else: LighthouseLight
    if w.units[u].alive and within(w.units[u].p, p, r): return false
  result = true

proc shade*(w: var World) =
  ## Notes who stands in the dark, and in which grass.
  for u in 0..w.lastUnit:
    if w.units[u].alive and w.units[u].kind in {HeroUnit, PropUnit}:
      let p = w.units[u].p
      let dark = w.isDark(p)
      w.units[u].isDark = dark
      w.units[u].grass = grassAt(p)

func canSee*(w: World; team: int8; u: UnitId): bool =
  team == NoTeam or w.units[u].team == team or u == CrabPlace or w.sight[team][u] == Seen

func sightOf(w: World; u: UnitId; inDark: bool): float32 =
  ## How far a unit sees.
  if u >= FirstProp: w.props.items[u - FirstProp].sight
  elif inDark: SightDark
  else: SightLit

func isHidden*(w: World; team: int8; u: UnitId): bool =
  ## Whether `team` must not learn where `u` is. Between two looks an attack
  ## already shows its attacker.
  if w.canSee(team, u) or w.sight[team][u] == Eyes or not w.onField(u): return false
  if w.tick < w.units[u].revealUntil:
    for v in 0..w.lastUnit:
      if w.units[v].team == team and w.onField(v) and
          within(w.units[v].p, w.units[u].p, w.sightOf(v, false)):
        return false
  result = true

func sightFor(w: World; team: int8; u: UnitId; watchers: Bits): Sight =
  if w.units[u].kind in {MoonUnit, LighthouseUnit, CoreUnit}: return Seen
  if u < MaxHeroes and w.heroes[u].where == Falling: return Seen
  if not w.onField(u): return Unseen
  if Revealed in w.units[u].flags: return Seen
  let p = w.units[u].p
  let isShown = w.tick < w.units[u].revealUntil
  let isLit = InLight in w.units[u].flags
  let isPlain = not w.units[u].isDark or isLit or isShown
  let hides = Invisible in w.units[u].flags and not isShown and not isLit
  let isCovered = w.units[u].grass >= 0 and not isShown and not isLit
  if not hides:
    for i in 0..<w.shots.top:
      if w.shots.place[i] == Used and w.shots.items[i].banks and
          w.shots.items[i].team == team and within(w.shots.items[i].p, p, SightShot):
        return Seen
  let isHero = u < MaxHeroes or w.props.items[u - FirstProp].isDecoy
  result = Unseen
  for v in 0..w.lastUnit:
    if v in watchers:
      let far = distance(w.units[v].p, p)
      if v < MaxHeroes and not hides and w.lampShows(v, u): return Seen
      var reach = w.sightOf(v, not isPlain)
      if not isPlain and w.tick < w.dimUntil[team]: reach = min(reach, SightEclipse)
      let isClose = hides or (isCovered and w.units[v].grass != w.units[u].grass)
      if far <= (if isClose: min(reach, SightClose) else: reach): return Seen
      if isHero and v < MaxHeroes and not isClose and not isPlain and far <= SightEyes:
        result = Eyes

proc look*(w: var World) =
  ## Whom a team has made out it knows as long as it sees at least their eyes.
  for side in 0..1:
    let team = int8(side)
    var watchers = Bits(0)
    for u in 0..w.lastUnit:
      if w.units[u].team == team and w.onField(u): watchers.incl u
    for u in 0..<MaxUnits:
      var seen = Unseen
      if u <= w.lastUnit and w.units[u].alive or
          u < MaxHeroes and w.heroes[u].where == Falling:
        if w.units[u].team == team or u == CrabPlace: seen = Seen
        elif w.units[u].team != NoTeam or u >= MaxHeroes: seen = w.sightFor(team, u, watchers)
      w.sight[side][u] = seen
      if seen == Seen: w.known[side].incl u
      elif seen == Unseen: w.known[side].excl u
