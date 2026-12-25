## What one player may know of the match: `take` copies it after each tick, and
## nothing else in the picture reads `World`. `between` gives it for a moment
## between the last two ticks.
##
## Of an enemy that the player's team hasn't made out there is only a pair of
## `eyes`, in an order that doesn't tell who is who.

import ../core/[points, pools, ticks]
import ../game/[arena, combat, defs, moon, motion, sight, state]
export points, pools, defs

type
  UnitSeen* = object
    ## Who plays which hero is no secret: `kind`, `team` and `hero` are always
    ## there. The rest is empty while `isSeen` is false.
    kind*: UnitKind
    team*: int8 = NoTeam
    hero*: HeroKind
    isSeen*, alive*: bool
    where*: Where
    trip*: float32 = -1       ## 0 to 1 on the way through a tunnel, else -1. Only of the
                              ## player's own hero, and for who watches of all
    isPaper*: bool            ## an enemy's cardboard copy: a hero but for its stiff pose
    prop*: PropKind           ## of a `PropUnit` or a copy, like `handle` and `left`
    owner*: MaybeUnit = Nobody ## of a `PropUnit`
    left*: float32            ## seconds that it still has
    handle*: Handle
    p*, v*, face*: Point
    h*, rise*: float32        ## height, and its change a second
    r*, size*, hp*, maxHp*, shield*: float32
    flags*: set[Flag]
    items*: set[ItemKind]
    worn*: List[ItemSlots, ItemKind] ## the same, as they came
    canJump*: bool            ## its SPACE is ready
    act*: Act
    age*, actFor*: float32    ## seconds into `act`, and how long it lasts;
                              ## of a prop, since it was put there
    actAge*: float32          ## of a prop: seconds into `act`
    look*: array[4, float32]

  EyesSeen* = object
    p*, v*, face*: Point
    h*: float32

  ShotSeen* = object
    handle*: Handle
    kind*: ShotKind
    team*: int8
    by*: MaybeUnit            ## `Nobody` when the player can't tell
    p*, dir*: Point
    h*, r*, speed*, flown*, range*, strength*, grown*: float32
    bounces*, turns*, size*: int32
    homing*: MaybeUnit
    side*: int8
    slot*: Slot
    banks*, under*: bool
    isOwn*, isHomeward*, isSpent*: bool ## as in `Shot`
    isLit*: bool              ## NewtApple: it is about to burst
    fate*: ShotFate           ## how it has ended, once it has

  ZoneSeen* = object
    handle*: Handle
    kind*: ZoneKind
    team*: int8
    by*: MaybeUnit
    shape*: ZoneShape
    affects*: Affects
    p*, dir*: Point
    r*, width*, look*: float32
    delay*, wait*, left*: float32
      ## seconds: from start to strike, until it strikes (then below 0), until it ends

  WaveSeen* = object
    handle*: Handle
    kind*: WaveKind
    team*: int8
    by*: MaybeUnit
    nth*: int8
    canHit*: bool             ## it hasn't met the player yet
    p*, dir*: Point
    front*, half*, reach*, speed*, thick*, strength*: float32
    wait*: float32            ## seconds until it starts, 0 once it runs

  WallSeen* = object
    handle*: Handle
    kind*: WallKind
    team*: int8
    by*: MaybeUnit
    a*, b*: Point
    half*: float32
    age*, wait*, left*: float32
      ## seconds: since it began to grow, below 0 before; until it stands; until it ends

  TrackSeen* = object
    handle*: Handle
    kind*: TrackKind
    team*: int8
    by*: MaybeUnit
    p*, dir*: Point
    tail*, head*, half*, age*, life*: float32
    grows*: bool              ## who leaves it is still on the way

  LightSeen* = object
    ## Light that somebody carries or has left. None of a carrier whom the player
    ## can't tell: it would give the place away.
    p*: Point
    r*: float32
    unit*: MaybeUnit          ## who carries it, or `Nobody`

  MoonSeen* = object
    ## Its place is that of the unit `MoonPlace`.
    phase*: MoonPhase
    age*, left*: float32
    lands*: float32           ## seconds until it lands, while it is up or falls
    side*: int8 = NoTeam      ## whose core it rolls to if nobody touches it
    hitsIn*: float32          ## and when
    way*: List[121, Point]    ## and where: now, then every quarter second
    owner*: int8 = NoTeam
    warned*, isFed*: bool
    isHidden*: bool           ## by an enemy's eclipse
    slams*: int32             ## so far, into both cores

  CrabSeen* = object
    ## The rest is that of the unit `CrabPlace`.
    isAwake*, hauls*: bool    ## it has turned to somebody; it pulls the moon
    room*: float32            ## metres it still pulls it

  Snapshot* = object
    tick*: int32
    me*: MaybeUnit = Nobody      ## and for a spectator, with `NoTeam`
    team*: int8 = NoTeam
    units*: array[MaxUnits, UnitSeen]
    eyes*: List[12, EyesSeen]
    shots*: List[MaxShots, ShotSeen]
    zones*: List[MaxZones, ZoneSeen]
    waves*: List[MaxWaves, WaveSeen]
    walls*: List[MaxWalls, WallSeen]
    tracks*: List[MaxTracks, TrackSeen]
    lights*: List[MaxLights, LightSeen]
    moon*: MoonSeen
    crab*: CrabSeen
    isEclipsed*: bool
    isNoticed*: bool          ## the player hides in grass or unseen, and still a foe sees them
    isHiding*: bool           ## the player hides so, and nothing gives them away
    rests*: array[ItemKind, float32] ## seconds until the player's items work again
    windows*: array[2, int32] ## that each core has left
    isOver*: bool
    winner*: int8 = NoTeam
    knockOuts*: array[MaxHeroes, KnockOut] ## each hero's last one, for `HeroKilled`
    lastSlam*: LastSlam       ## for `CoreSlammed`
    events*: List[MaxEvents, Event] ## of this tick

  Views* = object
    was*, now*: Snapshot

const
  PerSecond: float32 = 60     ## ticks
  FreshProp = LookEvery + 1   ## nobody has looked at one so young
  HealsNear: float32 = 40     ## within which enemies' healing zones show
  JumpFrom: float32 = 2.5     ## who moves farther in a tick has jumped, without speed

# The entry with this handle, or -1.

func find*(list: List[MaxShots, ShotSeen]; wanted: Handle): int =
  result = list.len - 1
  while result >= 0 and list.items[result].handle != wanted: dec result

func find*(list: List[MaxZones, ZoneSeen]; wanted: Handle): int =
  result = list.len - 1
  while result >= 0 and list.items[result].handle != wanted: dec result

func find*(list: List[MaxWaves, WaveSeen]; wanted: Handle): int =
  result = list.len - 1
  while result >= 0 and list.items[result].handle != wanted: dec result

func find*(list: List[MaxTracks, TrackSeen]; wanted: Handle): int =
  result = list.len - 1
  while result >= 0 and list.items[result].handle != wanted: dec result

func find*(list: List[MaxWalls, WallSeen]; wanted: Handle): int =
  result = list.len - 1
  while result >= 0 and list.items[result].handle != wanted: dec result

# Who is a secret

func isUnknown(w: World; team: int8; u: UnitId): bool =
  ## Whether `team` sees only the eyes.
  team != NoTeam and w.sight[team][u] == Eyes and u notin w.known[team] and
    w.tick >= w.units[u].revealUntil

func isSecret(w: World; team: int8; u: MaybeUnit): bool =
  ## Whether `team` can't tell that it is `u`. A thing just put down counts as
  ## its owner.
  if u == Nobody: return false
  var who: UnitId = u
  if u >= FirstProp and w.tick - w.props.items[u - FirstProp].bornAt < FreshProp:
    who = w.props.items[u - FirstProp].owner
  result = w.isHidden(team, who) or w.isUnknown(team, who)

func named(w: World; team: int8; u: MaybeUnit): MaybeUnit =
  if w.isSecret(team, u): Nobody else: u

func isNear(w: World; u: MaybeUnit; p: Point): bool =
  u != Nobody and within(w.units[u].p, p, 3)

func isOurs(w: World; team: int8; u: MaybeUnit): bool = u != Nobody and w.units[u].team == team

func isTold(w: World; team: int8; e: Event): bool =
  ## Whether `team` may hear of the event at all.
  let by = e.unit
  let to = e.other
  if e.team != NoTeam and team != NoTeam and e.team != team: return false
  case e.kind
  of HasCast, Attacked, CastStopped, Teleported, WaveCleared, Hopped, Squeezed:
    result = not w.isSecret(team, by)
  of Healed, HitBlocked, Airborne: result = not w.isSecret(team, to)
  of UnitHit: result = w.isOurs(team, by) or not w.isSecret(team, to)
  of FxShown:
    let hidesBy = w.isSecret(team, by) and w.isNear(by, e.at)
    let hidesTo = w.isSecret(team, to) and w.isNear(to, e.at) and not w.isOurs(team, by)
    result = e.fx == CoreImpact or (not hidesBy and not hidesTo)
  of ShotBanked, ShotBounced, ShotEnded, CastRefused, HeroFalling, HeroKilled, CardTaken,
      RopeTaken, CrabsTurned, MoonSoon, MoonTurned, MoonHit, MoonFlipped, MoonThudded, MoonFedUp,
      GoalSaved, PostRung, CoreSlammed, DawnBroke, MatchOver:
    result = true

proc takeEvents(s: var Snapshot; w: World) =
  for i in 0..<w.events.len:
    var e = w.events.items[i]
    if w.isTold(s.team, e):
      # The news name everybody, and who falls from the sky is in plain view.
      if e.kind notin {HeroKilled, HeroFalling, CoreSlammed, CardTaken}:
        e.unit = w.named(s.team, e.unit)
        e.other = w.named(s.team, e.other)
      add s.events, e
    if e.kind == ShotEnded:
      let shot = s.shots.find(e.shot)
      if shot >= 0: s.shots.items[shot].fate = e.fate

# Units

func isShown(w: World; team: int8; u: UnitId): bool =
  if u in MoonPlace..CrabPlace: result = true # where they are is no secret
  elif u < MaxHeroes and w.heroes[u].where == Sky: result = w.canSee(team, u)
  elif not w.units[u].alive: result = u < FirstProp and w.canSee(team, u)
  else:
    result = not w.isUnknown(team, u) and (not w.isHidden(team, u) or
      (u >= FirstProp and w.props.items[u - FirstProp].isShown))

proc addEyes(s: var Snapshot; eyes: EyesSeen) =
  ## In the order of their places: that of the units would tell who it is.
  add s.eyes, eyes
  var i = s.eyes.len - 1
  while i > 0 and (s.eyes.items[i - 1].p.x > eyes.p.x or
      (s.eyes.items[i - 1].p.x == eyes.p.x and s.eyes.items[i - 1].p.z > eyes.p.z)):
    s.eyes.items[i] = s.eyes.items[i - 1]
    dec i
  if i < s.eyes.len: s.eyes.items[i] = eyes

proc takeCopy(copy: var UnitSeen; w: World; h: HeroId) =
  ## To its foes a cardboard copy of `h` is a hero, which it wears and looks like.
  copy.kind = HeroUnit
  copy.isPaper = true
  copy.hero = w.heroes[h].kind
  copy.items = w.heroes[h].has
  copy.worn = w.heroes[h].items
  copy.canJump = w.heroes[h].readyAt[Space] <= w.tick
  copy.owner = Nobody
  copy.shield = 0
  copy.act = Idle
  copy.look = default(array[4, float32])

proc takeUnit(s: var Snapshot; w: World; u: UnitId) =
  let step = w.units[u].p - w.units[u].prev
  let up = w.units[u].h - w.units[u].prevH
  let digs = w.units[u].motion.kind == Tunnel
  let rise: float32 = if abs(up) < JumpFrom: up * PerSecond else: 0
  let v = if digs or step.length < JumpFrom: step * PerSecond else: Point()
  s.units[u].kind = w.units[u].kind
  if u < FirstProp: s.units[u].team = w.units[u].team
  if u < MaxHeroes: s.units[u].hero = w.heroes[u].kind
  if w.isShown(s.team, u):
    s.units[u] = UnitSeen(kind: w.units[u].kind, team: w.units[u].team,
      hero: s.units[u].hero, isSeen: true, alive: w.units[u].alive, p: w.units[u].p, v: v,
      face: w.units[u].face, h: w.units[u].h, rise: rise,
      r: w.units[u].r, size: w.units[u].stats.size, hp: w.units[u].hp,
      maxHp: w.units[u].stats.maxHp, flags: w.units[u].flags, act: w.units[u].act,
      age: seconds(w.tick - w.units[u].actAt), actFor: seconds(w.units[u].actFor),
      look: w.units[u].look)
    for kind in ShieldKind: s.units[u].shield += w.units[u].shields[kind].amount
    if u < MaxHeroes:
      s.units[u].where = w.heroes[u].where
      s.units[u].items = w.heroes[u].has
      s.units[u].worn = w.heroes[u].items
      s.units[u].canJump = w.heroes[u].readyAt[Space] <= w.tick
      if digs and (u == s.me or s.team == NoTeam):
        let motion = w.units[u].motion
        s.units[u].trip = min(1'f32,
          float32(w.tick - motion.since) / float32(motion.until - motion.since))
    elif u >= FirstProp:
      s.units[u].where = Ground
      s.units[u].prop = w.props.items[u - FirstProp].kind
      s.units[u].owner = w.named(s.team, w.props.items[u - FirstProp].owner)
      s.units[u].handle = w.props.handle(u - FirstProp)
      s.units[u].actAge = s.units[u].age
      s.units[u].age = seconds(w.tick - w.props.items[u - FirstProp].bornAt)
      s.units[u].left = seconds(w.props.items[u - FirstProp].until - w.tick)
      if w.props.items[u - FirstProp].isDecoy and s.team != NoTeam and
          s.team != w.units[u].team:
        takeCopy s.units[u], w, w.props.items[u - FirstProp].owner
  elif w.onField(u) and w.isUnknown(s.team, u):
    addEyes s, EyesSeen(p: w.units[u].p, v: v, face: w.units[u].face, h: w.units[u].h)

# What is on the field

proc takeShots(s: var Snapshot; w: World) =
  for i in 0..<w.shots.top:
    if w.shots.place[i] != Free:
      let shot = w.shots.items[i]
      add s.shots, ShotSeen(handle: w.shots.handle(i), kind: shot.kind, team: shot.team,
        by: w.named(s.team, shot.origin.unit), p: shot.p, dir: shot.dir, h: shot.h, r: shot.r,
        speed: shot.speed, flown: shot.flown, range: shot.range,
        strength: shot.origin.strength, grown: shot.grown, bounces: shot.bounces,
        turns: shot.turns, size: shot.size, homing: w.named(s.team, shot.homing),
        side: shot.side, banks: shot.banks, under: shot.under, slot: shot.origin.slot,
        isOwn: shot.isOwn, isHomeward: shot.isHomeward, isSpent: shot.spent,
        isLit: shot.fuse != Handle())

proc takeZones(s: var Snapshot; w: World) =
  for i in 0..<w.zones.top:
    if w.zones.place[i] != Free:
      let zone = w.zones.items[i]
      # Another team's healing is only shown near the player.
      if zone.affects != Allies or s.team == NoTeam or zone.team == s.team or
          (s.me != Nobody and within(zone.p, w.units[s.me].p, HealsNear)):
        add s.zones, ZoneSeen(handle: w.zones.handle(i), kind: zone.kind, team: zone.team,
          by: w.named(s.team, zone.origin.unit), shape: zone.shape, affects: zone.affects,
          p: zone.p, dir: zone.dir, r: zone.r, width: zone.width, look: zone.look,
          delay: seconds(zone.armAt - zone.bornAt), wait: seconds(zone.armAt - w.tick),
          left: seconds(zone.until - w.tick))

proc takeWaves(s: var Snapshot; w: World) =
  for i in 0..<w.waves.top:
    if w.waves.place[i] != Free:
      let wave = w.waves.items[i]
      let by = w.named(s.team, wave.origin.unit)
      # One that still goes with its hero would tell where a hidden one is.
      if by != Nobody or w.tick >= wave.startAt or wave.kind != ThumpTour:
        add s.waves, WaveSeen(handle: w.waves.handle(i), kind: wave.kind, team: wave.team,
          by: by, nth: int8(wave.nth), canHit: s.me == Nobody or s.me notin wave.hits,
          p: wave.p, dir: wave.dir, front: wave.front, half: wave.half, reach: wave.reach,
          speed: wave.speed, thick: wave.thick, strength: wave.origin.strength,
          wait: seconds(max(0'i32, wave.startAt - w.tick)))

proc takeWalls(s: var Snapshot; w: World) =
  for i in 0..<w.walls.top:
    if w.walls.place[i] != Free:
      let wall = w.walls.items[i]
      add s.walls, WallSeen(handle: w.walls.handle(i), kind: wall.kind, team: wall.team,
        by: w.named(s.team, wall.owner), a: wall.a, b: wall.b, half: wall.half,
        age: seconds(w.tick - wall.bornAt), wait: seconds(wall.solidAt - w.tick),
        left: seconds(wall.until - w.tick))

proc takeTracks(s: var Snapshot; w: World) =
  for i in 0..<w.tracks.top:
    if w.tracks.place[i] != Free:
      let track = w.tracks.items[i]
      add s.tracks, TrackSeen(handle: w.tracks.handle(i), kind: track.kind, team: track.team,
        by: w.named(s.team, track.origin.unit), p: track.p, dir: track.dir, tail: track.tail,
        head: track.head, half: track.half, age: seconds(w.tick - track.bornAt),
        life: seconds(track.life),
        grows: track.shot != Handle() or track.unit != Nobody)

proc takeCrab(s: var Snapshot; w: World) =
  let team = w.units[CrabPlace].team
  s.crab.isAwake = w.units[CrabPlace].alive and w.crab.target != Nobody
  s.crab.hauls = w.isHauling
  if team != NoTeam:
    let way: float32 = if team == 0: 1 else: -1
    let left = (laneProgress(point(HaulReach * way, 0)) - laneProgress(w.units[CrabPlace].p)) * way
    if left > 0: s.crab.room = left

proc takeLights(s: var Snapshot; w: World) =
  for i in 0..<w.lights.len:
    let light = w.lights.items[i]
    if light.unit == Nobody:
      add s.lights, LightSeen(p: light.p, r: light.r, unit: Nobody)
    elif s.units[light.unit].isSeen and w.units[light.unit].alive and
        not w.isSecret(s.team, light.unit):
      add s.lights, LightSeen(p: w.units[light.unit].p, r: light.r, unit: light.unit)

proc takeWay(s: var Snapshot; w: World) =
  if s.moon.phase == Play and s.moon.side != NoTeam and not s.moon.isHidden:
    # On fixed ticks, else the dashes wobble where the way bends.
    add s.moon.way, w.moonIn(0)
    var time = 15 - w.tick mod 15
    var isPast = false
    while s.moon.way.len < len(s.moon.way.items) and not isPast:
      add s.moon.way, w.moonIn(time)
      isPast = time >= w.hitsIn
      time += 15

proc take*(v: var Views; w: World; me: MaybeUnit; team: int8) =
  ## After each tick. `me` is the player's hero, `Nobody` for a spectator, who
  ## has the team `NoTeam` and sees everything.
  v.was = v.now
  v.now = Snapshot(tick: w.tick, me: me, team: team, isEclipsed: w.tick < w.eclipseUntil,
    windows: w.windows, isOver: w.over, winner: w.winner, knockOuts: w.knockOuts,
    lastSlam: w.lastSlam,
    moon: MoonSeen(phase: w.moon.phase, age: seconds(w.tick - w.moon.since),
      left: seconds(w.moon.until - w.tick), owner: w.moon.owner, warned: w.moon.warned,
      isFed: w.moon.isFed, side: w.moon.ahead.side, hitsIn: seconds(w.hitsIn),
      lands: seconds(w.moon.until - w.tick + (if w.moon.phase == Up: MoonDropFor else: 0'i32)),
      isHidden: team != NoTeam and w.tick < w.dimUntil[team],
      slams: w.moon.slams[0] + w.moon.slams[1]))
  if me != Nobody and w.onField(me) and
      (w.units[me].grass >= 0 or Invisible in w.units[me].flags):
    v.now.isNoticed = w.sight[other(team)][me] == Seen
    v.now.isHiding = not v.now.isNoticed and w.tick >= w.units[me].revealUntil and
      w.units[me].flags * {Revealed, InLight} == {}
  if me != Nobody:
    for item in ItemKind:
      v.now.rests[item] = seconds(max(0'i32, w.heroes[me].itemState.readyAt[item] - w.tick))
  takeCrab v.now, w
  for u in 0..<MaxUnits: takeUnit v.now, w, u
  takeShots v.now, w
  takeZones v.now, w
  takeWaves v.now, w
  takeWalls v.now, w
  takeTracks v.now, w
  takeLights v.now, w
  takeWay v.now, w
  takeEvents v.now, w

# Between two ticks

func blend*(a, b, t: float32): float32 = a + (b - a) * t

proc between*(v: Views; t: float32; s: var Snapshot) =
  ## Fills `s` for `t` (0..1) between the last two ticks, without events.
  let back = (1 - t) * TickTime ## how long before the last tick
  s = v.now
  s.events.len = 0
  s.moon.left += back
  s.moon.lands += back
  s.moon.hitsIn += back
  for u in 0..<MaxUnits:
    s.units[u].p = v.now.units[u].p - s.units[u].v * back
    s.units[u].h -= s.units[u].rise * back
    s.units[u].age = max(0'f32, s.units[u].age - back)
    s.units[u].actAge = max(0'f32, s.units[u].actAge - back)
    s.units[u].left += back
    if v.was.units[u].trip >= 0 and s.units[u].trip >= 0:
      s.units[u].trip = blend(v.was.units[u].trip, s.units[u].trip, t)
    if v.was.units[u].isSeen and s.units[u].isSeen:
      let was = heading(v.was.units[u].face)
      s.units[u].face = headingDir(was + angleDelta(was, heading(s.units[u].face)) * t)
      s.units[u].r = blend(v.was.units[u].r, s.units[u].r, t)
      for k in 0..3: s.units[u].look[k] = blend(v.was.units[u].look[k], s.units[u].look[k], t)
  for i in 0..<s.lights.len:
    if s.lights.items[i].unit != Nobody: s.lights.items[i].p = s.units[s.lights.items[i].unit].p
  for i in 0..<s.eyes.len: s.eyes.items[i].p = s.eyes.items[i].p - s.eyes.items[i].v * back
  for i in 0..<s.shots.len:
    let j = find(v.was.shots, s.shots.items[i].handle)
    if j >= 0:
      s.shots.items[i].p = lerp(v.was.shots.items[j].p, s.shots.items[i].p, t)
      s.shots.items[i].h = blend(v.was.shots.items[j].h, s.shots.items[i].h, t)
      s.shots.items[i].flown = blend(v.was.shots.items[j].flown, s.shots.items[i].flown, t)
      if t < 0.5:
        s.shots.items[i].dir = v.was.shots.items[j].dir
        s.shots.items[i].bounces = v.was.shots.items[j].bounces
  for i in 0..<s.zones.len:
    let j = find(v.was.zones, s.zones.items[i].handle)
    if j >= 0: s.zones.items[i].p = lerp(v.was.zones.items[j].p, s.zones.items[i].p, t)
    s.zones.items[i].wait += back
    s.zones.items[i].left += back
  for i in 0..<s.waves.len:
    let j = find(v.was.waves, s.waves.items[i].handle)
    if j >= 0:
      s.waves.items[i].p = lerp(v.was.waves.items[j].p, s.waves.items[i].p, t)
      s.waves.items[i].front = blend(v.was.waves.items[j].front, s.waves.items[i].front, t)
      s.waves.items[i].wait = blend(v.was.waves.items[j].wait, s.waves.items[i].wait, t)
  for i in 0..<s.walls.len:
    s.walls.items[i].age -= back
    s.walls.items[i].wait += back
    s.walls.items[i].left += back
  for i in 0..<s.tracks.len:
    let j = find(v.was.tracks, s.tracks.items[i].handle)
    if j >= 0:
      s.tracks.items[i].tail = blend(v.was.tracks.items[j].tail, s.tracks.items[i].tail, t)
      s.tracks.items[i].head = blend(v.was.tracks.items[j].head, s.tracks.items[i].head, t)
    s.tracks.items[i].age = max(0'f32, s.tracks.items[i].age - back)
