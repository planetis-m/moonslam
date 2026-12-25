## What the moon feels and looks at, from what happens to it.

import std/math
import ../core/[chance, kinds]
import maths, moon_moods

type
  MoonHero* = object
    id*: int                   ## from 1
    at*: Vec3                  ## the feet
    ground*, sky*: bool

  Plight* = object
    ## What happens to it.
    phase*: MoonPhase
    age*: float32              ## seconds in this phase
    at*: Vec3
    speed*: float32
    wall*, core*: float32 = Unmet  ## seconds until it hits one
    ahead*: Vec3               ## a point on its way
    warned*, air*, fed*, dark*, still*: bool
    hasRider*: bool
    rider*: Vec3               ## the feet
    hasPusher*: bool
    pusher*: int
    hasShow*: bool             ## the game is over and something is to be seen
    show*: Vec3
    you*: Vec3                 ## the camera
    ended*, won*: bool         ## the game is over, and the player's side won

  Glance {.pure.} = enum
    Who, By, You, Left, Right, Ahead, Up, Show

  Feels = tuple[mood: MoonMood, haste: float32, at: Glance]

  MoonMind* = object
    mood*: MoonMood
    haste*: float32
    more*: FaceParts           ## to add to the mood
    look*: Vec3                ## what it looks at
    beat: MoonMood             # what it feels for a while
    beatFor, pace: float32
    rank: int
    who: int                   # whom it looks at; -1 the camera, 0 `spot`
    whoFor: float32
    spot: Vec3
    idle: float32
    t, turnedAt: Seconds
    nth: int
    by: int                    # who roped it last, or 0
    chance: Chance

const
  Unmet*: float32 = 1e9        ## it hits nothing
  LiftAt: float32 = 1.1
  Eyes = Vec3(x: 0, y: 1.5, z: 0)  # above a hero's feet
  # what it does to pass the time: for how long and how fast
  Pastimes = [(Yawn, 1.6'f32, 0.6'f32), (Sigh, 1.4'f32, 0.7'f32), (Hum, 2.8'f32, 0.8'f32),
    (Stuck, 1.2'f32, 0.8'f32), (Hum, 2.2'f32, 0.8'f32), (Polite, 2.5'f32, 0.7'f32)]
  Won = [(Laugh, 3.4'f32), (Bliss, 1.8'f32), (Hum, 2.4'f32), (Laugh, 2.6'f32), (Smug, 1.5'f32)]
  Lost = [(Sigh, 1.8'f32), (Polite, 2.6'f32), (Sigh, 1.5'f32), (Polite, 3'f32), (Hum, 2.2'f32)]

proc initMind*(seed: int): MoonMind =
  result = default(MoonMind)
  result.haste = 1
  result.pace = 1
  result.look = vec3(0, 0, 60)
  result.idle = 4
  result.turnedAt = -99
  result.chance.seed = uint32(seed)

func feel*(m: var MoonMind; mood: MoonMood; time: float32; rank = 1; pace: float32 = 1) =
  ## Feels it for `time` seconds, unless something of a higher rank is on.
  if m.beatFor <= 0 or rank >= m.rank:
    m.beat = mood
    m.beatFor = time
    m.rank = rank
    m.pace = pace

func watch*(m: var MoonMind; hero: int; time: float32) =
  m.who = hero
  m.whoFor = time

func roped*(m: var MoonMind; by: int) =
  ## Somebody has thrown a rope round it.
  m.by = by
  m.turnedAt = m.t
  m.beatFor = 0
  m.idle = 6

func forget*(m: var MoonMind) =
  m.by = 0
  m.turnedAt = -99

func calm*(m: var MoonMind) =
  m.beatFor = 0
  m.who = 0
  m.whoFor = 0

func between(m: var MoonMind; a, b: float32): float32 = mix(a, b, m.chance.roll)

func fidget(m: var MoonMind; bound: bool) =
  let (mood, time, pace) = if bound:
      case m.chance.pick(4)
      of 0: (Sigh, 0.9'f32, 1'f32)
      of 1: (Smug, 1'f32, 1'f32)
      else: (Bound, 2.5'f32, 1'f32)
    else: Pastimes[m.chance.pick(len(Pastimes))]
  feel m, mood, time, 0, pace
  m.idle = time + m.between(3, 7)

func snore(m: var MoonMind) =
  let breath = wave(m.t, 1.9)
  m.more[MouthOpen] = 0.16 * max(0'f32, breath)
  m.more[Puff] = 0.55 * max(0'f32, -breath)
  m.more[Nose] = 0.35 * max(0'f32, breath)

proc choose(m: var MoonMind; e: Plight; heroes: openArray[MoonHero]) =
  ## Finds something else to look at.
  var near: float32 = 289
  var found = 0
  for i in 0..<len(heroes):
    if heroes[i].ground:
      let to = flat(heroes[i].at - e.at)
      let far = dot(to, to) * (if heroes[i].id == m.who: 2.4'f32 else: 1)
      if far < near:
        near = far
        found = heroes[i].id
  let roll = m.chance.roll
  m.who = if found != 0 and roll < 0.62: found elif roll < 0.84: -1 else: 0
  m.whoFor = m.between(0.7, 2.4)
  if m.who == 0:
    let turn = m.chance.roll * Tau
    let high = m.between(0, 14)
    m.spot = mix(flat(e.at) + vec3(cos(turn) * 14, high, sin(turn) * 14), e.you, 0.3)

proc gaze(m: var MoonMind; e: Plight; heroes: openArray[MoonHero]; at: Glance) =
  m.look = e.you
  case at
  of You: discard
  of Who, By:
    if at == Who:
      if m.whoFor <= 0: choose m, e, heroes
      if m.who == 0: m.look = m.spot
    let whom = if at == Who: m.who else: m.by
    for i in 0..<len(heroes):
      if heroes[i].id == whom and not heroes[i].sky: m.look = heroes[i].at + Eyes
  of Show: m.look = e.show
  of Ahead: m.look = e.ahead
  of Up:
    m.look = if e.hasRider: e.rider + vec3(0, 1.4, 0)
      else: mix(e.at + vec3(0, 30, 0), e.you, 0.4)
  of Left, Right:
    # as the camera sees it
    let aside: float32 = if (at == Left) == (e.you.z < e.at.z): 14 else: -14
    m.look = mix(e.at + vec3(aside, 1.5, 0), e.you, 0.25)

func inSky(m: var MoonMind; e: Plight; dt: float32): Feels =
  if e.warned:
    if e.age < 0.6: result = (Startled, 1.4, You)
    elif e.age < 1.15: result = (Sceptic, 1.2, Left)
    elif e.age < 1.7: result = (Sceptic, 1.2, Right)
    elif e.age < 2.1: result = (Polite, 1, Ahead)
    elif e.age < 2.7: result = (Awe, 1, Ahead)
    else:
      m.more[Sweat] = 0.5
      m.more[MouthCrooked] = 0.3 * wave(m.t, 17)
      result = (Oops, 1, if wrap(e.age - 2.7, 2.6) < 1.3: You else: Ahead)
  else:
    if e.ended and m.beatFor <= 0:
      let (mood, time) = if e.won: Won[m.nth] else: Lost[m.nth]
      m.nth = (m.nth + 1) mod len(Won)
      feel m, mood, time, 0, (if e.won: 1'f32 else: 0.6)
    let since = m.t - m.turnedAt
    if since < 0.7: result = (Startled, 1.4, By)
    elif since < 5: result = (Sceptic, 1, By)
    elif m.beatFor > 0:
      result = (m.beat, m.pace, By)
      if m.beat == Hum:
        m.more[Pout] = 0.14 * wave(m.t, 6.3)
        m.more[MouthSide] = 0.1 * wave(m.t, 3.1)
      if m.beat == Laugh: m.more[MouthOpen] = 0.12 * wave(m.t, 17)
    else:
      result = (Polite, 0.7, By)
      m.idle -= dt
      if m.idle < 0: fidget m, false

func inPlay(m: var MoonMind; e: Plight; dt: float32): Feels =
  if m.beatFor > 0: result = (m.beat, m.pace, Who)
  elif e.hasShow: result = (Awe, 1, Show)
  elif e.fed:
    result = (Furious, 1.3, Ahead)
    m.more[Nose] = 0.3 * wave(m.t, 13)
  elif e.air: result = (Scream, 1.3, Ahead)
  elif e.core < 1.5:
    result = (Panic, 1.3, if e.core > 0.7 and wave(m.t, 5) > 0.2: You else: Ahead)
    m.more[MouthCrooked] = 0.3 * wave(m.t, 19)
  elif e.wall < 0.34: result = (Brace, 1.7, Ahead)
  elif e.hasRider:
    result = (Outraged, 1, Up)
    m.more[MouthOpen] = 0.22 * wave(m.t, 9)
  elif e.hasPusher:
    result = (Shoved, 1, Who)
    watch m, e.pusher, 0.5
    m.more[MouthCrooked] = 0.3 * wave(m.t, 7)
  elif e.dark: result = (Spooked, 1, Who)
  elif e.speed > 10.5: result = (Whee, 1.2, Ahead)
  elif e.still:
    result = (Asleep, 0.6, You)
    snore m
  else:
    result = (Bound, 1, if wave(m.t, 0.9) > 0.45: Who else: Ahead)
    if e.speed < 3:
      m.idle -= dt
      if m.idle < 0: fidget m, true

proc step*(m: var MoonMind; e: Plight; heroes: openArray[MoonHero]; dt: float32) =
  m.t += dt
  m.beatFor -= dt
  m.whoFor -= dt
  m.more = default(FaceParts)
  let feels: Feels = case e.phase
    of Up: m.inSky(e, dt)
    of Drop:
      if e.age < 0.42: (Oops, 1.6, You) else: (Scream, 1.4, Ahead)
    of Play: m.inPlay(e, dt)
    of Slam:
      if e.age < 0.42: (Flattened, 1.5, You)
      elif e.age < LiftAt: (Furious, 1.5, You)
      elif e.age < LiftAt + 0.16: (Brace, 1.5, Up)
      else: (Smug, 1.5, Up)
    of Back:
      if e.age < 0.35: (Smug, 1.2, Left)
      elif e.age < 0.9: (Startled, 1.2, Left)
      elif e.age < 1.5: (Startled, 1.2, Right)
      else: (Sigh, 0.8, You)
  if e.phase == Drop and e.age >= 0.42:
    m.more[MouthCrooked] = 0.35 * wave(m.t, 31)
    m.more[MouthOpen] = 0.1 * wave(m.t, 23)
  if e.phase == Slam: m.more[Stars] = -1
  let breath = wave(m.t, 2.1)
  m.more[Puff] += 0.05 * breath
  m.more[Cheeks] += 0.03 * breath
  m.mood = feels.mood
  m.haste = feels.haste
  gaze m, e, heroes, feels.at
