## Everything that moves by itself in a match: the heroes with all they wear
## and carry, Mira's image, copies of cardboard, Khep's ball, Laika's
## satellites, the crab and the moon.
##
## ```nim
## var bodies = openBodies(figures)      # for each match, once all is open
## # after each tick, before the effects hear of it:
## bodies.hear fx, views
## # once a frame, after `fx.begin` and before `fx.draw`:
## bodies.update fx
## figures.draw r, bodies.posed          # between the renderer's `begin` and `finish`
## ```
##
## `update` also tells the effects where hands and balls are, and leaves in
## `treads` how everybody walks, for the sound of their steps.

import std/[colors, math]
import kit/geometry
import ../core/ticks
import ../game/[arena, state]
import ../rig/[bones, character, clothes, face, maths, model, rigging]
import brushes, director, figures, haul, moonbody, props

export figures, Tread

type
  PlayerState = object
    ## A hero, or what is drawn like one: a copy of cardboard that its foes
    ## see, or Mira's image.
    unit: UnitSeen            ## as last seen
    c: Character
    wears: WornSet
    target: MaybeUnit = Nobody   ## whom it last attacked
    chute: float32 = 1.5      ## how long its parachute last carried it
    aimedAt: MaybeUnit = Nobody  ## whom the double tap hits,
    hasAim, hasThorns: bool
    aim, thorns: Vec3         ## or where; and the way of the thorns
    fade, sketch: float32
    isShown: bool             ## it was drawn in the last frame
    isGone, rises: bool       ## out of sight, but not at once
    age: float32              ## since then, or since it was knocked off the map
    push: Point               ## which way it goes on meanwhile
    sweptAt: Seconds = LongAgo      ## when its last known way through the moon began

  Player = ref PlayerState

  Drilled = object
    ## Where Digby last drilled a hole.
    p: Point
    at: float32 = LongAgo

  Bodies* = object
    posed*: Posed             ## what to draw; see `figures`
    treads*: List[MaxUnits, Tread]
    gazer*: MaybeUnit = Nobody   ## who looks at `gaze`, whatever else there is
    gaze*: Vec3
    isPosing*: bool           ## the heroes show themselves in a menu or on the podium
    joints: ItemParts
    models, stiff: HeroModels
    players: array[MaxUnits, nil Player]
    flying: array[MaxHeroes, nil Player] ## knocked off the map
    spare: seq[Player]        ## for who appears next: nobody is made in play
    usedAt: array[MaxHeroes, array[ItemKind, float32]] ## when an item last worked
    tappedAt: array[MaxHeroes, float32] ## when the double tap was got ready
    drilled: array[MaxHeroes, Drilled]
    cover: float32            ## 0 to 1: the player hides
    moon: MoonBody
    haul: Haul
    props: Props
    bones: seq[Mat4]          ## room for one figure's

const
  LongAgo: float32 = -1e9
  FoeNear: float32 = 13
  BallNear: float32 = 2.2
  LingerFor: float32 = 0.16   ## that somebody who goes out of sight is still drawn
  FlyFor: float32 = 1.5
  MostFigures = 160           ## with items; more only take longer once
  MostPlayers = 4 * MaxHeroes ## each with an image, a copy and one that flies off
  Acts: array[Act, Move] = [Move.None, Move.Attack, Move.Q, Move.Space, Move.R, Move.Q2,
    Move.Space2, Move.R2, Move.Land, Move.Win, Move.Lose]
  Casts: array[Slot, Move] = [Move.Attack, Move.Q, Move.Space, Move.R]
  Again: array[Slot, Move] = [Move.Attack, Move.Q2, Move.Space2, Move.R2]

proc newPlayer(models: HeroModels): Player =
  ## Anybody; `begin` says who.
  Player(c: initCharacter(Thump, models[HeroKind.Thump], 1), wears: initWornSet(Thump))

proc openBodies*(figures: Figures): Bodies =
  result = Bodies(joints: figures.joints, models: figures.models, stiff: figures.models,
    moon: initMoonBody(), spare: newSeqOfCap[Player](MostPlayers),
    bones: newSeq[Mat4](MostBones))
  for hero in HeroKind: result.stiff[hero] = figures.models[hero].stiffened
  result.posed = Posed(figures: newSeqOfCap[Drawn](MostFigures),
    bones: newSeqOfCap[Mat4](MostFigures * 16), numbers: newSeqOfCap[Vec4](MostFigures * 16))
  for i in 0..<MostPlayers: add result.spare, newPlayer(result.models)
  for u in 0..<MaxHeroes:
    result.tappedAt[u] = LongAgo
    for item in ItemKind: result.usedAt[u][item] = LongAgo

func isLikeHero(unit: UnitSeen): bool =
  unit.kind == HeroUnit or (unit.kind == PropUnit and unit.prop == MiraSelf)

func isImage(unit: UnitSeen): bool = unit.kind == PropUnit

func stands(unit: UnitSeen): bool =
  unit.isSeen and unit.alive and unit.kind == HeroUnit and unit.where == Ground

# What the rig is told

proc looksAround(e: var Actor; fx: Effects; unit: UnitSeen; u, target: MaybeUnit) =
  ## What there is to look at.
  if target != Nobody and fx.seen.units[target].isSeen:
    e.hasTarget = true
    e.target = fx.seen.units[target].p.at(fx.seen.units[target].h)
  var most = FoeNear
  var close: float32 = 15
  for i in 0..<MaxUnits:
    let other = fx.seen.units[i]
    if i != u and other.stands:
      let far = distance(other.p, unit.p)
      if other.team != unit.team and far < most:
        most = far
        e.hasFoe = true
        e.foe = other.p.at(other.h + 1.6 * other.size)
      if unit.hero == Nox and far < close:
        close = far
        e.hasNear = true
        e.near = other.p.at(other.h)
  e.hasMoon = true
  e.moonDown = fx.seen.moon.phase != Up
  e.moon = fx.seen.units[MoonPlace].p.at(fx.seen.units[MoonPlace].h)

proc partner(prop: UnitSeen; u: UnitId; isOwn: bool): Partner =
  Partner(there: true, id: int(u), at: prop.p.at(prop.h), face: prop.face.at, r: prop.r,
    values: prop.look, own: isOwn)

proc findsOwn(e: var Actor; fx: Effects; unit: UnitSeen; u: UnitId) =
  ## The hero's own things out on the pitch.
  var most: float32 = 26
  for i in FirstProp..MaxUnits - 1:
    let prop = fx.seen.units[i]
    if prop.isSeen and prop.kind == PropUnit:
      let isOwn = u < MaxHeroes and prop.owner == u
      let far = distance(prop.p, unit.p)
      case prop.prop
      of DigbyBeam:
        if unit.hero == Digby and isOwn: e.partner = partner(prop, i, true)
      of KhepBall:
        if unit.hero == Khep and isOwn: e.partner = partner(prop, i, true)
      of KhepStar:
        # a copy of him stands by a copy of his ball
        if unit.hero == Khep and unit.isPaper and not e.partner.there and
            far < prop.r + BallNear:
          e.partner = partner(prop, i, false)
      of LaikaSputnik, LaikaEcho:
        if unit.hero == Laika and isOwn:
          if far < most:
            most = far
            e.partner = partner(prop, i, true)
          if Hero1 in prop.flags and far < 5: e.fetches = true
      of MiraSelf, ItemCardboard: discard
  if unit.hero == Khep:
    for i in 0..<fx.seen.shots.len:
      let shot = fx.seen.shots.items[i]
      if shot.kind == KhepBall and shot.by == u and shot.isHomeward and
          not e.returning.there:
        e.returning = Partner(there: true, id: i, at: shot.p.at(shot.h), face: shot.dir.at,
          r: shot.r, values: [shot.speed, 0'f32, 0'f32, 0'f32], own: true)
  elif unit.hero == Thump:
    var n = 0
    for i in 0..<fx.seen.waves.len:
      let wave = fx.seen.waves.items[i]
      if wave.kind == ThumpTour and wave.nth > 0 and wave.by == u and n < len(e.waves):
        e.waves[n] = TourWave(n: int(wave.nth), speed: wave.speed,
          radius: if wave.wait > 0: -wave.wait * wave.speed else: wave.front)
        inc n

proc actorOf(fx: Effects; unit: UnitSeen; u: UnitId; target: MaybeUnit): Actor =
  result = Actor(dt: fx.dt, at: unit.p.at(unit.h), v: unit.v.at(unit.rise), face: unit.face.at,
    size: unit.size, act: Acts[unit.act], actT: if unit.isImage: unit.actAge else: unit.age,
    actDur: unit.actFor, where: unit.where, flags: unit.flags,
    values: unit.look, hp: unit.hp, maxHp: unit.maxHp, seat: if u < MaxHeroes: int(u) else: -1,
    camera: fx.eye.at, mine: fx.isMine(u), interval: seconds(Heroes[unit.hero].interval),
    windup: seconds(Heroes[unit.hero].attack.windup))
  for slot in Slot.Q..Slot.R:
    result.windups[ord(slot) - 1] = seconds(Heroes[unit.hero].abilities[slot].windup)
  looksAround result, fx, unit, u, target
  findsOwn result, fx, unit, u
  if unit.hero == Digby and unit.team != NoTeam:
    result.wayShut = within(-unit.p, Cores[1 - unit.team], 14)

# How it is drawn

proc begin(b: Bodies; p: Player; unit: UnitSeen; u: MaybeUnit) =
  ## Makes `p` this unit, as it appears.
  let hero = unit.hero
  let model = if unit.isPaper: b.stiff[hero] else: b.models[hero]
  p[] = PlayerState(unit: unit, c: initCharacter(hero, model, int(u) + 1),
    wears: initWornSet(hero))
  p.c.performer.stiff = unit.isPaper

proc take(b: var Bodies): Player =
  if len(b.spare) > 0: b.spare.pop else: newPlayer(b.models)

proc paint(p: Player; fx: Effects; isGone, isMine: bool) =
  ## How far it fades.
  let dt = min(0.1'f32, fx.dt)
  let away: float32 = if isGone: 1 else: 0
  let sketched: float32 = if not isMine and Invisible in p.unit.flags: 1 else: 0
  p.fade = toward(p.fade, away, 24, dt)
  p.sketch = toward(p.sketch, sketched, 12, dt)
  if abs(p.fade - away) < 0.01: p.fade = away
  if abs(p.sketch - sketched) < 0.01: p.sketch = sketched

proc trail(fx: var Effects; p: Player) =
  ## What flies off the things: the skates' flames and sparks, the umbrella's
  ## gleam.
  let voice = fx.plainVoice(p.unit.p)
  for i in 0..<p.wears.flames.len:
    let flame = p.wears.flames.items[i]
    let back = unit(flat(flame.way)) * -1
    var place = Place(axes: Axes(x: vec3(back.z, 0, -back.x), y: vec3(0, 1, 0), z: back),
      at: flame.at) * turnAbout(vec3(1, 0, 0), arcsin(clamp(flame.way.y, -1, 1)))
    place.axes = place.axes.scaled(vec3(flame.wide, flame.wide, flame.long))
    show fx, Thing(model: SkatesFlame, place: place.matrix, team: fx.teamColor(p.unit.team),
      shadow: false)
  for i in 0..<p.wears.sparks.len:
    spray fx, voice, Spray(kind: Spark, at: p.wears.sparks.items[i], count: 2,
      color: Color(0xffe08aFF'u32), second: Color(0xff9d2eFF'u32), size: 0.12,
      speed: 4, spread: 0.6, life: 0.25, dir: (-p.unit.face).at(0.5))
  for i in 0..<p.wears.gleams.len:
    burst fx, voice, Burst(kind: Glint, at: p.wears.gleams.items[i], r: 0.55, color: Cream,
      second: Color(0xf2b838FF'u32), pull: 1)

proc toldOf(b: Bodies; fx: Effects; p: Player; item: ItemKind; u: UnitId): WornTold =
  ## What an item knows of its hero.
  result = WornTold(every: seconds(Items[item].rest), itself: not p.unit.isPaper,
    rocket: Rocket in p.unit.flags, chute: p.chute, pace: Heroes[p.unit.hero].speed,
    onGround: p.unit.where == Ground, umbrella: UmbrellaUp in p.unit.flags,
    canJump: p.unit.canJump, cameraUp: fx.eye.up, cameraBack: fx.eye.back, hasAim: p.hasAim,
    aim: p.aim)
  if u < MaxHeroes:
    result.used = fx.now - b.usedAt[u][item]
    result.tapped = fx.now - b.tappedAt[u]
  if fx.isMine(u): result.left = fx.seen.rests[item]
  if item == Cactus:
    result.hasAim = p.hasThorns
    result.aim = p.thorns

proc dress(b: var Bodies; fx: var Effects; p: Player; u: UnitId; figure: Figure) =
  ## Poses and lists what it wears: of five things the last four.
  var clothes = default(array[ItemSlots, ItemKind])
  var count = 0
  for i in max(0, p.unit.worn.len - 4)..<p.unit.worn.len:
    clothes[count] = p.unit.worn.items[i]
    inc count
  dress p.wears, p.c.performer, clothes.toOpenArray(0, count - 1), b.joints
  if p.aimedAt != Nobody and fx.seen.units[p.aimedAt].isSeen:
    p.aim = fx.seen.units[p.aimedAt].p.at(fx.seen.units[p.aimedAt].h + 1)
  p.wears.flames.len = 0
  p.wears.sparks.len = 0
  p.wears.gleams.len = 0
  for i in 0..<p.wears.things.len:
    let item = ItemKind(ord(p.wears.things.items[i].kind))
    live p.wears, i, p.c.performer, int(u) + 1, b.toldOf(fx, p, item, u)
    if p.isShown:
      for seat in 0..<p.wears.things.items[i].seats.len:
        let count = p.wears.hang(i, seat, p.c.performer, b.bones)
        var d = Drawn(body: Item, item: item,
          mirrored: p.wears.things.items[i].seats.items[seat].mirrored, figure: figure)
        d.figure.shadow = false
        d.figure.flash = 0
        add b.posed, d, b.bones, count, p.wears.numbersOf(i, seat, p.c.performer)
  if p.isShown: trail fx, p

proc show(b: var Bodies; fx: var Effects; p: Player; u: UnitId) =
  ## Lists it, its bones being in `bones`.
  let isMine = fx.isMine(u)
  var figure = Figure(group: int(u) + 1, team: fx.teamColor(p.unit.team), outline: true,
    yours: isMine or (p.unit.isImage and p.unit.owner >= 0 and fx.isMine(p.unit.owner)),
    flash: p.c.performer.flashes)
  if p.fade > 0: figure.faded = p.fade
  elif p.sketch > 0:
    figure.fade = Sketch
    figure.faded = p.sketch
  elif isMine and b.cover > 0:
    figure.fade = Glass
    figure.faded = b.cover
  p.isShown = p.fade < 1
  if p.isShown: add b.posed, p.c, b.bones, figure
  dress b, fx, p, u, figure

proc treadOf(p: Player; u: UnitId): Tread =
  template body: untyped = p.c.performer
  result = Tread(unit: u, speed: length(body.now.v) * body.big, feet: body.puppet.feet.n,
    isAirborne: body.puppet.airborne)
  for i in 0..<min(4, result.feet): result.landed[i] = body.puppet.feet.each[i].landed

proc noteHand(fx: var Effects; p: Player; u: UnitId) =
  ## Where it holds what it casts.
  let model = p.c.performer.puppet.model
  let turns = p.c.performer.now.n mod 2 == 1 and model.moves[p.c.performer.doing].turns
  let bone = if p.c.hero == Moss: Acorn
    elif len(model.body.arms) == 0: Head
    elif turns: MittL else: MittR
  incl fx.hasHand, int(u)
  fx.hands[u] = p.c.performer.rig.at(bone)

# Who is in sight

proc pose(b: var Bodies; fx: Effects; p: Player; u: UnitId): bool =
  var actor = actorOf(fx, p.unit, u, p.target)
  if u == b.gazer:
    actor.gazes = true
    actor.gaze = b.gaze
  if b.isPosing:
    actor.posing = Front
    if actor.act in {Move.Win, Move.Lose}:
      actor.rests = actor.act
      actor.act = Move.None
  if p.unit.isImage and p.unit.owner >= 0:
    let owner = b.players[p.unit.owner]
    if owner != nil:
      return updateReflection(p.c, owner.c, actor, fx.heroAt(p.unit.owner), b.bones)
  result = p.c.update(actor, b.bones)

proc enters(b: var Bodies; unit: UnitSeen; u: UnitId): Player =
  let known = b.players[u]
  result = if known != nil: known else: b.take
  begin b, result, unit, u
  if unit.isImage and unit.owner >= 0:
    let owner = b.players[unit.owner]
    if owner != nil: result.c = initReflection(owner.c)
  b.players[u] = result

proc track(b: var Bodies; fx: var Effects; unit: UnitSeen; u: UnitId) =
  let known = b.players[u]
  let p = if known == nil: b.enters(unit, u)
    elif known.isGone or known.unit.handle != unit.handle or known.unit.hero != unit.hero:
      b.enters(unit, u)
    else: known
  if unit.isImage and Hop in unit.flags and Hop notin p.unit.flags: onHop p.c.performer
  p.unit = unit
  let wasBorn = p.c.performer.born
  p.isShown = false
  if b.pose(fx, p, u):
    paint p, fx, false, fx.isMine(u)
    if unit.isImage: p.c.performer.numbers[2] = vec(1, 0, 0, 0)
    show b, fx, p, u
    if not unit.isImage and not p.c.performer.isFlung: add b.treads, p.treadOf(u)
    if u < MaxHeroes and p.isShown: noteHand fx, p, u
  elif wasBorn: p.fade = 1

proc goes(fx: Effects; p: Player): bool =
  ## Somebody has just gone out of sight. Says whether they are drawn on for a
  ## moment: at dawn all rise into the sky.
  p.isGone = true
  p.age = 0
  result = p.c.performer.born and p.unit.where == Ground and not fx.seen.isOver
  if result:
    p.rises = fx.seen.moon.phase == Slam and fx.seen.moon.age > seconds(DawnAfter) - 0.1
    if p.rises:
      p.unit.where = Sky
      p.unit.p = point(p.unit.p.x * 0.88, p.unit.p.z * 0.5)
    else:
      p.push = ground(p.c.performer.v)
      p.unit.act = Idle
      result = p.isShown and p.fade < 0.9

proc leave(b: var Bodies; fx: var Effects; u: UnitId) =
  let p = b.players[u]
  if p != nil:
    var stays = p.isGone or fx.goes(p)
    if stays:
      p.age += fx.dt
      p.unit.p += p.push * fx.dt
      stays = (p.rises or p.age <= LingerFor) and b.pose(fx, p, u)
      if stays:
        paint p, fx, not p.rises, fx.isMine(u)
        show b, fx, p, u
    if not stays:
      add b.spare, p
      b.players[u] = nil

proc trade(b: var Bodies; fx: Effects) =
  ## Mira may have changed places with her image.
  for u in FirstProp..MaxUnits - 1:
    let image = b.players[u]
    if image != nil and fx.seen.units[u].isSeen and image.unit.isImage and image.unit.owner >= 0:
      let owner = b.players[image.unit.owner]
      if owner != nil and fx.heroAt(image.unit.owner):
        jump owner.c, image.c, fx.seen.units[image.unit.owner].p.at

proc sweep(b: var Bodies) =
  ## Whom Digby takes along through the moon.
  for u in 0..<MaxHeroes:
    let p = b.players[u]
    if p != nil and p.unit.hero == Digby and not p.isGone and
        p.c.performer.tunnel.busy(p.c.performer.t):
      let t = p.c.performer.t
      let way = p.c.performer.tunnel.way
      if way.at != p.sweptAt:
        p.sweptAt = way.at
        if length(flat(way.to - way.from1)) >= 6 and t - way.at <= 1.02:
          for i in 0..<MaxHeroes:
            let other = b.players[i]
            if i != u and other != nil and not other.isGone and
                within(other.unit.p, p.unit.p, 4.5):
              onSwept other.c.performer, way.from1

proc fly(b: var Bodies; fx: var Effects; u: UnitId) =
  ## Somebody who was knocked off the map.
  let p = b.flying[u]
  if p != nil:
    p.age += fx.dt
    p.unit.p += p.push * (13 * fx.dt)
    p.unit.h += fx.dt * (14 + p.age * 42)
    p.unit.age += fx.dt
    if p.age > FlyFor:
      add b.spare, p
      b.flying[u] = nil
    elif p.c.update(actorOf(fx, p.unit, u, Nobody), b.bones):
      paint p, fx, false, fx.isMine(u)
      show b, fx, p, u

proc noteTrails(b: var Bodies; fx: Effects) =
  ## A hot trail is no event: its beginning tells of it.
  for i in 0..<fx.seen.tracks.len:
    let track = fx.seen.tracks.items[i]
    if track.kind == ItemHotTrail and track.by >= 0 and track.tail == 0 and
        track.head < 4:
      b.usedAt[track.by][HotTrail] = fx.now

proc update*(b: var Bodies; fx: var Effects) =
  ## Goes on by `fx.dt` and lists what to draw.
  clear b.posed
  b.treads.len = 0
  fx.hasHand = Bits(0)
  fx.hasBall = Bits(0)
  let covered: float32 = if fx.seen.isHiding: 1 else: 0
  b.cover = toward(b.cover, covered, (if covered == 1: 9'f32 else: 16), fx.dt)
  if abs(b.cover - covered) < 0.01: b.cover = covered
  noteTrails b, fx
  trade b, fx
  for u in 0..<MaxHeroes: fly b, fx, u
  for u in 0..<MaxUnits:
    let unit = fx.seen.units[u]
    if unit.isSeen and unit.isLikeHero: track b, fx, unit, u
    else: leave b, fx, u
  sweep b
  if fx.seen.units[MoonPlace].isSeen: update b.moon, b.posed, fx, b.bones
  update b.haul, b.posed, fx, b.moon, b.bones
  var stars = default(array[MaxHeroes, HeldBall])
  for u in 0..<MaxHeroes:
    let p = b.players[u]
    if p != nil and p.c.hero == Khep and p.c.performer.born and not p.isGone:
      let star = p.c.khep.star.star
      if star.there:
        stars[u] = HeldBall(isOn: true, at: star.at, r: star.r, up: star.up)
        fx.balls[u] = star.at
        incl fx.hasBall, u
  update b.props, b.posed, fx, stars, b.bones

# News

proc drill(b: var Bodies; fx: Effects; v: Snapshot; e: Event) =
  let by = e.unit
  let to = e.other
  let p = if to != Nobody: b.players[to] else: nil
  if p != nil:
    var digger = e.at
    if by != Nobody:
      if fx.now - b.drilled[by].at < 0.2: digger = b.drilled[by].p
      elif v.units[by].isSeen: digger = v.units[by].p
    onDrill p.c.performer, by == to, e.amount != 0, e.at.at, (-e.at).at, digger.at
  if by != Nobody and by == to: b.drilled[by] = Drilled(p: e.at, at: fx.now)

proc tapped(p: Player; v: Snapshot; e: Event) =
  ## Whom the glove on the spring hits.
  p.hasAim = true
  p.aimedAt = Nobody
  p.aim = offset(e.at, e.dir, 2.6).at(1)
  var near: float32 = 4.5
  for u in 0..<MaxHeroes:
    if v.units[u].stands and v.units[u].team != p.unit.team:
      let way = v.units[u].p - e.at
      let far = way.length
      if far < near and way.dot(e.dir) > 0.6 * far:
        near = far
        p.aimedAt = u

proc unmask(b: var Bodies; fx: var Effects; e: Event) =
  ## A copy of cardboard is one, and falls.
  var i = b.props.boardAt(e.at)
  if i < 0:
    for u in FirstProp..MaxUnits - 1:
      let p = b.players[u]
      if i < 0 and p != nil and p.unit.isPaper and not p.isGone and
          within(p.unit.p, e.at, 3):
        unmask b.props, fx, p.unit, p.c.hero
        add b.spare, p
        b.players[u] = nil
        i = b.props.boardAt(e.at)
  if i >= 0: tip b.props, fx, i, e.amount > 0

func usedOf(fx: Fx): (bool, ItemKind) =
  ## The item that an effect shows at work.
  case fx
  of ItemBackfire: (true, Backfire)
  of ItemSuperball: (true, Superball)
  of ItemPianoCrash: (true, Piano)
  of ItemDoubleTapHit: (true, DoubleTap)
  of ItemEviction: (true, Eviction)
  of ItemStraw: (true, Straw)
  of ItemSender: (true, Sender)
  of ItemUmbrella: (true, Umbrella)
  of ItemCactus: (true, Cactus)
  of ItemParachute: (true, Parachute)
  of ItemLeadBoots: (true, LeadBoots)
  of ItemMoonboots: (true, Moonboots)
  of ItemSkatesBump: (true, Skates)
  of ItemCardboard: (true, Cardboard)
  of ItemSoup: (true, Soup)
  else: (false, BigLunch)

proc shown(b: var Bodies; fx: var Effects; v: Snapshot; e: Event) =
  let by = e.unit
  let p = if by != Nobody: b.players[by] else: nil
  if by != Nobody and by < MaxHeroes:
    let (isUse, item) = usedOf(e.fx)
    if isUse: b.usedAt[by][item] = fx.now
    if e.fx == ItemDoubleTap: b.tappedAt[by] = fx.now
  case e.fx
  of DigbyDrill: drill b, fx, v, e
  of KhepBurst: bursts b.props, fx, e
  of ItemCardboardGone: unmask b, fx, e
  of ItemPianoCrash:
    if e.other >= 0:
      let under = b.players[e.other]
      if under != nil: onFlattened under.c.performer, 0.66
  of KhepMerge:
    if p != nil and p.c.hero == Khep:
      comesHome p.c.khep.star, e.amount, p.c.performer.t
      feels p.c.performer, Happy, 1, 1.2
  of KhepGrow:
    if p != nil: feels p.c.performer, Happy, 0.8, 1
  of ItemLeadBoots:
    if p != nil: onClonk p.c.performer, e.dir.at
  of ItemParachute:
    if p != nil:
      p.chute = if e.amount != 0: e.amount else: 1.5
      onParachute p.c.performer, p.chute
  of ItemDoubleTapHit:
    if p != nil: tapped p, v, e
  of ItemCactus:
    if p != nil:
      p.hasThorns = true
      p.thorns = e.dir.at
  else: discard

proc flies(b: var Bodies; v: Snapshot; killer, fallen: MaybeUnit) =
  ## A copy of who is knocked out goes on with the body and flies off.
  let p = b.players[fallen]
  if p != nil and p.unit.where != Sky:
    var unit = p.unit
    unit.flags = {Air}
    unit.act = Idle
    unit.look = default(array[4, float32])
    let last = b.flying[fallen]
    let copy: Player = if last != nil: last else: b.take
    begin b, copy, unit, fallen
    swap copy.wears, p.wears
    takeOver copy.c.performer, p.c.performer
    copy.push = unit.face
    if killer != Nobody and v.units[killer].isSeen and
        not within(v.units[killer].p, unit.p, 0.5):
      copy.push = direction(v.units[killer].p, unit.p)
    p.fade = 1
    b.flying[fallen] = copy

proc hear*(b: var Bodies; fx: var Effects; v: Views) =
  ## After each tick.
  for i in 0..<v.now.events.len:
    let e = v.now.events.items[i]
    hear b.moon, v.now, e
    let by = e.unit
    let p = if by != Nobody: b.players[by] else: nil
    case e.kind
    of FxShown: shown b, fx, v.now, e
    of HasCast:
      if p != nil: p.c.performer.onCast(if Repeated in e.marks: Again[e.slot] else: Casts[e.slot])
    of Attacked:
      if p != nil:
        p.target = e.other
        onAttack p.c.performer
    of Hopped:
      if p != nil: onHop p.c.performer
    of UnitHit:
      if e.other == CrabPlace: struck b.haul, fx, e
      elif e.other >= 0:
        let struck = b.players[e.other]
        if struck != nil:
          onHit struck.c.performer, e.amount, e.dir.at, Dot in e.marks,
            Shielded in e.marks
    of RopeTaken: wonBy b.haul, int(by)
    of HeroKilled:
      flies b, v.now, by, e.other
      if p != nil: onKill p.c.performer
      for helper in v.now.knockOuts[e.other].helpers:
        let friend = b.players[helper]
        if friend != nil: onKill friend.c.performer
    of MatchOver:
      for u in 0..<MaxUnits:
        let player = b.players[u]
        if player != nil: onOver player.c.performer, player.unit.team == v.now.winner
    of DawnBroke:
      for u in 0..<MaxHeroes:
        b.tappedAt[u] = LongAgo
        for item in ItemKind: b.usedAt[u][item] = LongAgo
    else: discard

proc call*(b: Bodies; u: UnitId) =
  ## Somebody points at the hero `u` in the menu.
  let p = b.players[u]
  if p != nil: onCalled p.c.performer

func kept*(b: Bodies): int =
  ## How much is remembered, for tests.
  result = b.props.kept
  for u in 0..<MaxUnits:
    if b.players[u] != nil: inc result
  for u in 0..<MaxHeroes:
    if b.flying[u] != nil: inc result
