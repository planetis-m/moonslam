## Made-up scenes for looking at the interface and testing it: `tools/screens`,
## `tests/tui`.

import kit/types
import ../core/[points, pools, screens]
import ../game/[defs, state, texts]
import ../ui/scene

const
  SampleNames* = ["loading", "title", "pause", "settings", "how", "credits", "heroes",
    "select", "locked", "play", "crab", "sky", "cards", "table", "won", "lost", "podium", "results"]

func at(s: Scene; x, y: float32): Mark =
  ## Places in the stage pictures, which are 1920 by 1080.
  Mark(at: Vec2(x: x * s.width / 1920, y: y * s.height / 1080))

func setKeys(s: var Scene) =
  s.keys = ["W", "S", "A", "D", "", "Q", "Space", "E", "1", "2", "3",
    "Enter", "Tab"]

proc setMatch(s: var Scene) =
  const
    Kinds = [Thump, Digby, Laika, Khep, Nox, Newt]
    Names = ["Selene", "Digby", "Laika", "Khep", "Nox", "Newt"]
    Heads = [(862'f32, 366'f32), (728'f32, 398'f32), (986'f32, 406'f32), (1108'f32, 374'f32),
      (1246'f32, 376'f32), (1372'f32, 400'f32)]
    Health = [0.62'f32, 0.7, 1, 0.45, 1, 0.8]
    Scores = [[0'i32, 2, 7, 0], [2'i32, 0, 5, 2], [1'i32, 0, 3, 4], [1'i32, 1, 6, 1],
      [0'i32, 0, 4, 3], [2'i32, 0, 12, 5]]
  s.me = 0
  s.team = 0
  s.windows = [3'i32, 2]
  s.lens = Lens(x: Vec4(x: 1), y: Vec4(y: -14, z: 1), w: Vec4(w: 1),
    middle: Vec2(x: s.width / 2, y: s.height / 2))
  for i in 0..<MaxHeroes:
    let team = int8(i div 3)
    let (x, y) = Heads[i]
    s.bodies[i] = Body(hero: Kinds[i], team: team, where: Ground, isSeen: true, top: s.at(x, y),
      foot: s.at(x, y + 150), hp: 940 * Health[i], maxHp: 940)
    s.rows[i] = Row(seat: int8(i), name: Names[i], hero: Kinds[i], team: team, isHuman: i == 0,
      isBest: i mod 3 == 0, score: Score(crabs: Scores[i][0], slams: Scores[i][1],
      kills: Scores[i][2], deaths: Scores[i][3]))
    add s.rows[i].items, Glove
    add s.rows[i].items, Soup
    add s.rows[i].items, Piano
  s.rows[4].outFor = 4.2
  s.you.where = Ground
  s.you.cooldown = [0'f32, 8, 12, 60]
  s.you.left = [0'f32, 0, 6.4, 0]
  add s.you.items, Soup
  add s.you.items, Piano
  s.you.itemLeft[1] = 2.5
  s.ball = Ball(phase: Play, at: s.at(1000, 560), top: s.at(1000, 480),
    track: 0.55, left: 27, goal: 1, hitsIn: 5.4, owner: 0)

proc sample*(name: string; width, height: float32): Scene =
  ## The scene as it is after a few seconds.
  result = Scene(width: width, height: height, now: 30.2, dt: 1'f32 / 60, age: 5, loaded: 1,
    name: "Selene", hero: Halley, golden: {Halley, Moss}, screen: Play)
  setKeys result
  for seat in 0..<MaxHeroes: result.rows[seat].seat = -1
  case name
  of "loading":
    result.screen = Loading
    result.loaded = 0.6
  of "title": result.screen = Title
  of "settings", "how", "credits", "heroes":
    result.screen = Title
    result.pages.add(case name
      of "settings": Page.Settings
      of "how": How
      of "credits": Credits
      else: Roster)
  of "select", "locked":
    result.screen = Select
    result.me = 0
    result.canPick = {Thump, Moss, Digby, Khep, Nox, Mira, Newt}
    result.selectLeft = 14.2
    result.picks[0] = Pick(name: "Selene", hero: Thump, hasHero: true, isHuman: true,
      isLocked: name == "locked")
    result.picks[1] = Pick(name: "Ada", hero: Halley, hasHero: true, isLocked: true, isHuman: true)
    result.picks[2] = Pick(name: "Laika", hero: Laika, hasHero: name == "locked", isHuman: false)
    for seat in 3..5: result.picks[seat] = Pick(isHidden: true)
  of "won", "lost", "podium", "results":
    setMatch result
    result.screen = if name in ["won", "lost"]: Verdict else: Podium
    result.winner = if name == "lost": 1 else: 0
    result.windows = if name == "lost": [0'i32, 1] else: [2'i32, 0]
    result.podium = [result.at(1010, 760), result.at(1330, 700), result.at(1640, 760)]
    result.podiumSeats = [1'i8, 0, 2]
    result.isFirstWin = true
    result.showsTable = name == "results"
  else:
    setMatch result
    if name == "pause": add result.pages, Pause
    elif name == "table": result.showsTable = true
    elif name == "play":
      result.lesson = UseQ
      result.bodies[4].isPointed = true
      result.bodies[5].top = result.at(2300, 500)
      result.bodies[5].foot = result.at(2300, 640)
      result.bodies[2].top = result.at(400, 1500)
      result.bodies[2].foot = result.at(400, 1600)
      add result.threats, Threat(kind: Shot, at: result.at(-300, 300), left: 0.8)
    elif name == "crab":
      result.ball = Ball(phase: Up, lands: 26.3, left: 26.3)
      result.crab = CrabMark(top: result.at(1000, 480), isUp: true, isAwake: true, hp: 700,
        maxHp: 1000, share: [0.2'f32, 0.1])
      result.todo = BeatCrab
      result.bodies[0].hp = 150
      result.you.isCovered = true
      result.lesson = Hit
    elif name == "sky":
      result.you.where = Sky
      result.you.skyLeft = 6.1
      result.you.hasLand = true
      result.you.land = result.at(1000, 640)
      result.you.free = result.at(1240, 560)
      result.bodies[0].where = Sky
      result.lesson = Land
    elif name == "cards":
      result.you.where = Sky
      result.you.skyLeft = 8.6
      add result.you.hand, BigLunch
      add result.you.hand, Soup
      add result.you.hand, Piano
      result.bodies[0].where = Sky
      result.lesson = TakeCard
