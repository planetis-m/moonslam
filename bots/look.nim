## What a bot sees around it, and when it takes notice.

import ../core/[points, pools, ticks]
import ../game/[defs, motion, sight, state]
import bot, foresee, team

const WavesNear: float32 = 40

# Noticing

func noticeOf*(b: Bot; id: DangerId): int =
  ## Its place in `notices`, or -1.
  result = -1
  for i in 0..<min(b.noticed, len(b.notices)):
    if b.notices[i].id == id: return i

func isAware*(b: Bot; w: World; id: DangerId): bool =
  ## Whether the bot has seen it and reacts by now.
  let i = b.noticeOf(id)
  result = i >= 0 and b.notices[i].will and w.tick >= b.notices[i].at

func isAlarmed*(b: Bot; w: World): bool = b.alarmAt != Never and w.tick >= b.alarmAt

func waveId*(w: World; i: WaveId): DangerId = DangerId(kind: FromWave, handle: w.waves.handle(i))

func notice(b: var Bot; w: World; id: DangerId; odds: float32) =
  if b.noticeOf(id) < 0:
    let at = w.tick + b.reaction
    let will = b.roll < odds
    let lead = clamp(0.2 + b.gauss * (0.17 - 0.07 * b.skill), 0.03, 0.42)
    b.notices[b.noticed mod len(b.notices)] = Notice(id: id, at: at, will: will,
      lead: ticks(lead))
    inc b.noticed

func oddsToSee(b: Bot; kind: DangerKind): float32 =
  ## Whoever is after the moon sees less of the rest.
  let watches: float32 = if b.isRapt: 0.28 else: 1
  case kind
  of MoonFalls: 0.5 + 0.4 * b.skill
  of MoonRolls: (0.5 + 0.2 * b.skill) * (if b.isRapt: 0.4'f32 else: 1'f32)
  of FromShot: (0.18 + 0.42 * b.skill) * watches
  of InZone, OnTrack, FromProp: (0.3 + 0.42 * b.skill) * watches
  of FromWave: 0.2 + 0.47 * b.skill

# Who is there

func insert[N: static int](list: var List[N, UnitId]; w: World; u: UnitId; p: Point) =
  ## By distance from `p`.
  if list.len < N:
    let far = distance(w.units[u].p, p)
    var i = list.len
    inc list.len
    while i > 0 and distance(w.units[list.items[i - 1]].p, p) > far:
      list.items[i] = list.items[i - 1]
      dec i
    list.items[i] = u

func isFooled(b: var Bot; w: World; prop: Handle): bool =
  ## Whether the bot takes this decoy for a hero. Later it knows better.
  for i in countdown(b.beliefs.len - 1, 0):
    if not w.props.has(b.beliefs.items[i].prop): remove b.beliefs, i
  for i in 0..<b.beliefs.len:
    if b.beliefs.items[i].prop == prop: return w.tick < b.beliefs.items[i].until
  var until = w.tick
  if b.roll < 1 - 0.3 * b.skill: until += ticks(2 + b.roll * (5 - 2 * b.skill))
  add b.beliefs, Belief(prop: prop, until: until)
  result = w.tick < until

func findFoes(b: var Bot; t: TeamView; w: World) =
  let p = w.units[b.me].p
  let wait = ticks(clamp(0.4 - 0.17 * b.skill, 0.12, 0.4))
  b.foes.len = 0
  for h in 0..<MaxHeroes:
    if t.seen[h].isKnown and t.seen[h].at == w.tick and w.tick - t.seen[h].since > wait and
        w.onField(h):
      insert b.foes, w, h, p
  for i in 0..<w.props.top:
    let u = FirstProp + i
    if w.props.place[i] == Used and w.props.items[i].isDecoy and w.units[u].alive and
        w.units[u].team != t.team and w.canSee(t.team, u) and b.isFooled(w, w.props.handle(i)):
      insert b.foes, w, u, p

func look*(b: var Bot; t: TeamView; w: World) =
  let me = b.me
  let team = t.team
  let p = w.units[me].p
  b.friends.len = 0
  for h in 0..<MaxHeroes:
    if h != me and w.units[h].team == team and w.onField(h): insert b.friends, w, h, p
  findFoes b, t, w
  b.others.len = 0
  for h in 0..<MaxHeroes:
    if t.seen[h].isKnown and w.tick - t.seen[h].at < ticks(2.5):
      add b.others, Body(p: w.guess(t.seen[h]), r: w.units[h].r)
  for i in 0..<b.foes.len:
    let foe = b.foes.items[i]
    if foe < MaxHeroes and w.heroes[foe].strike.until > 0 and
        w.heroes[foe].strike.target == me:
      b.aimedAtMe[foe] = w.tick
  b.isRapt = b.job.kind == PlayMoon and w.units[MoonPlace].alive
  if not w.isAlarming(team): b.alarmAt = Never
  elif b.alarmAt == Never: b.alarmAt = w.tick + b.reaction * 3 div 2
  b.dangers = w.dangers(me)
  for i in 0..<b.dangers.len:
    notice b, w, b.dangers.items[i].id, b.oddsToSee(b.dangers.items[i].id.kind)
  for i in 0..<w.waves.top:
    if w.waves.place[i] in {New, Used} and w.waves.items[i].team != team and
        within(w.waves.items[i].p, p, max(WavesNear, w.waves.items[i].reach)):
      notice b, w, w.waveId(i), b.oddsToSee(FromWave)
