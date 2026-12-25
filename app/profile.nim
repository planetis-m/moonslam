## What stays from one run to the next: the settings, the player's name and
## favourite hero, first wins and lessons learnt. One JSON file in kit's folder.

import std/[files, json, jsonfmt, paths, syncio]
import kit/files
import ../game/defs
import ../ui/scene

type
  Profile* = object
    settings*: Settings
    name*: string
    hero*: HeroKind
    hasPlayed*: bool          ## has slammed the moon once: no guided match any more
    golden*: set[HeroKind]    ## heroes with a win
    learnt*: set[Lesson]
    step*: int                ## how good the bots are: up after a win, down after a loss
    matches*: int             ## finished; the first three give advice

  Saved = object
    ## The same as JSON can hold it.
    settings: Settings
    name: string
    hero: HeroKind
    hasPlayed: bool
    golden: seq[HeroKind]
    learnt: seq[Lesson]
    step, matches: int

const Skills: array[6, float32] = [0.5, 0.65, 0.8, 1, 1.2, 1.4]

func cleaned*(name: string): string =
  ## Without spaces around it and at most `MaxName` letters long.
  var first = 0
  var last = len(name) - 1
  while first <= last and name[first] == ' ': inc first
  while last >= first and name[last] == ' ': dec last
  result = ""
  var letters = 0
  for i in first..last:
    # Bytes 10xxxxxx continue a letter.
    if (uint8(name[i]) and 0xC0'u8) != 0x80'u8: inc letters
    if letters <= MaxName: add result, name[i]

func botSkill*(p: Profile): float32 = Skills[p.step]

proc finished*(p: var Profile; hero: HeroKind; hasWon, wasGuided: bool): bool =
  ## After a match. Whether it was the first win with this hero.
  inc p.matches
  if not wasGuided: p.step = clamp(p.step + (if hasWon: 1 else: -1), 0, len(Skills) - 1)
  result = hasWon and hero notin p.golden
  if result: incl p.golden, hero

# The file

func toText*(p: Profile): string =
  var saved = Saved(settings: p.settings, name: p.name, hero: p.hero, hasPlayed: p.hasPlayed,
    golden: @[], learnt: @[], step: p.step, matches: p.matches)
  for hero in p.golden: add saved.golden, hero
  for lesson in p.learnt: add saved.learnt, lesson
  result = $(%saved) & "\n"

proc profileFrom*(text: string): Profile {.raises.} =
  var tree = parseJson(text)
  if tree.hasError: raise ValueError
  let saved = tree.fromJson(Saved)
  result = Profile(settings: saved.settings, name: cleaned(saved.name), hero: saved.hero,
    hasPlayed: saved.hasPlayed, step: clamp(saved.step, 0, len(Skills) - 1),
    matches: max(0, saved.matches))
  result.settings.volume = clamp(result.settings.volume, 0, 1)
  result.settings.music = clamp(result.settings.music, 0, 1)
  for hero in saved.golden: incl result.golden, hero
  for lesson in saved.learnt: incl result.learnt, lesson

proc profileFile*(): Path {.raises.} = storageFolder("kit", "moonslam") / path("player.json")

proc openProfile*(file: Path): Profile =
  ## A missing or damaged file gives the defaults. What was in a damaged one is
  ## kept beside it, since the next `save` writes over it.
  result = Profile()
  var text = ""
  try: text = readFile(file)
  except: return
  try: result = profileFrom(text)
  except:
    try: writeFile $file & ".damaged", text
    except: discard

proc save*(p: Profile; file: Path) =
  ## Without a place to keep it the game goes on.
  try: writeFile file, p.toText
  except: discard
