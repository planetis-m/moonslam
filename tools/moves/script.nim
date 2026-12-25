## Reads the small language moves are written in.
##
## A move is a list of beats, one a line: a name, when it arrives, how it feels
## and what each part of the body does. `like NAME` starts from another move
## and changes some of its beats.

import std/[math, parseutils, strutils, syncio]
import ../../rig/[face, maths, moves]
import channels

type
  Feel* {.pure.} = enum
    Slam = "slam", Bite = "bite", Snap = "snap", Firm = "firm", Soft = "soft", Loose = "loose",
    Float = "float"

  Spot* = object
    ## Where a hand goes, in arm lengths from the shoulder or the middle.
    given*, mid*: bool
    x*, y*, z*: float32

  Say* {.pure.} = enum
    ## What a beat has to say of a channel.
    Nothing, Leave, Goal           ## `Leave`: it goes back to how it is at ease

  ScriptBeat* = object
    name*: string
    whenHit*, whenEnd*, when0*: float32  ## the time: hit * a + end * b + c
    feel*: Feel
    home*: bool                          ## everything returns to ease
    feels*: array[Posed, Feel]
    says*: array[Posed, Say]
    goal*: Pose                          ## where it says `Goal`
    hands*: array[4, Spot]
    big*: array[4, float32]              ## how much each hand grows, only as it strikes
    lifted*: int                         ## a bit for each foot off the ground

  Script* = object
    name*: string
    beats*: seq[ScriptBeat]
    repeats*: int = -1  ## the beat it starts over from
    turns*: bool        ## every other time it is done mirrored
    length*: float32 = 1
    hit*: float32
    big*: array[4, float32]  ## how much each hand grows as it strikes
    lands*: bool        ## the hit is when the feet touch the ground

const
  HeaderWords = ["repeat", "turns", "length", "hit", "lands"]

proc broken(move, why: string) {.noreturn.} =
  # the moves are part of the program, so a mistake in one is a bug in it
  quit "move " & move & ": " & why

# -----------------------------------------------------------------------------
# Lines

func beatLines*(text: string): seq[string] =
  ## One line a beat: comments and blanks gone, lines that go on with `|` joined.
  result = @[]
  for raw in splitLines(text):
    let note = find(raw, '#')
    let line = strip(if note >= 0: substr(raw, 0, note - 1) else: raw)
    if len(line) > 0:
      if line[0] == '|' and len(result) > 0:
        add result[len(result) - 1], " " & line
      else:
        add result, line

func parts(line: string): seq[string] =
  result = @[]
  for p in split(line, '|'): add result, strip(p)

func firstWord(s: string): string =
  let e = find(s, {' ', '\t', '|'})
  result = if e < 0: s else: substr(s, 0, e - 1)

func isHeader(line: string): bool =
  firstWord(line) in HeaderWords and find(line, '|') < 0

func headerMerged(old, changes: seq[string]): string =
  ## The old header's settings that `changes` leaves alone, then the changes.
  var kept: seq[string] = @[]
  var i = 0
  while i < len(old):
    let size = if old[i] == "repeat": 3 elif old[i] == "turns": 1 else: 2
    let gone = old[i] in changes or (old[i] == "hit" and "lands" in changes) or
      (old[i] == "lands" and "hit" in changes)
    if not gone:
      for k in i..<min(i + size, len(old)): add kept, old[k]
    i += size
  for c in changes: add kept, c
  result = join(kept, " ")

proc patched*(name: string; base, changes: seq[string]): seq[string] =
  ## The base move with the lines of a `like` move worked in.
  result = base
  for line in changes:
    let bits = parts(line)
    let words = splitWhitespace(bits[0])
    if words[0] in HeaderWords and len(bits) == 1:
      var at = -1
      for i in 0..<len(result):
        if at < 0 and isHeader(result[i]): at = i
      if at < 0: result = @[bits[0]] & result
      else: result[at] = headerMerged(splitWhitespace(result[at]), words)
    else:
      var at = -1
      for i in 0..<len(result):
        if at < 0 and firstWord(result[i]) == words[0]: at = i
      if at < 0: broken(name, "the move it is like has no beat " & words[0])
      if len(words) > 1:
        result[at] = line
      else:
        let old = parts(result[at])
        var joined = old[0]
        for i in 1..<len(old):
          var replaced = false
          for k in 1..<len(bits):
            if firstWord(bits[k]) == firstWord(old[i]): replaced = true
          if not replaced: add joined, " | " & old[i]
        for k in 1..<len(bits): add joined, " | " & bits[k]
        result[at] = joined

# -----------------------------------------------------------------------------
# Words

proc number(move, s: string): float32 =
  var x = 0.0
  if len(s) == 0 or parseBiggestFloat(s, x) != len(s):
    broken(move, "expected a number, got \"" & s & "\"")
  result = float32(x)

proc numberAt(move: string; words: seq[string]; i: int): float32 =
  number(move, (if i < len(words): words[i] else: ""))

func feelOf(word: string; feel: var Feel): bool =
  result = false
  for f in Feel:
    if $f == word:
      feel = f
      result = true

proc readTime(move, s: string; b: var ScriptBeat) =
  var i = 0
  while i < len(s):
    var sign: float32 = 1
    if s[i] in {'+', '-'}:
      if s[i] == '-': sign = -1
      inc i
    let word = substr(s, i, i + 2)
    if word == "hit" or word == "end":
      i += 3
      var k: float32 = 1
      if i < len(s) and s[i] == '*':
        let e = i + 1
        i = e
        while i < len(s) and s[i] in {'0'..'9', '.'}: inc i
        k = number(move, substr(s, e, i - 1))
      if word == "hit": b.whenHit += sign * k else: b.whenEnd += sign * k
    else:
      let e = i
      while i < len(s) and s[i] in {'0'..'9', '.'}: inc i
      b.when0 += sign * number(move, substr(s, e, i - 1))

func bodyWord(part, word: string; channel: var int; k: var float32): bool =
  ## The channel a word of the trunk, head or face moves, and by how much.
  channel = -1
  k = 1
  case part
  of "hips":
    case word
    of "fwd": channel = HipAhead
    of "back": (channel, k) = (HipAhead, -1'f32)
    of "up": channel = HipUp
    of "down": (channel, k) = (HipUp, -1'f32)
    of "side": (channel, k) = (HipSide, -1'f32)
    of "turn": (channel, k) = (HipTurn, Degree)
    of "lean": (channel, k) = (HipLean, Degree)
    of "tilt": (channel, k) = (HipTilt, Degree)
    else: discard
  of "chest":
    case word
    of "turn": (channel, k) = (ChestTurn, Degree)
    of "lean": (channel, k) = (ChestLean, Degree)
    of "tilt": (channel, k) = (ChestTilt, Degree)
    else: discard
  of "head":
    case word
    of "turn": (channel, k) = (HeadTurn, Degree)
    of "nod": (channel, k) = (HeadNod, Degree)
    of "tilt": (channel, k) = (HeadTilt, Degree)
    of "look": channel = Look
    else: discard
  of "body":
    case word
    of "squash": (channel, k) = (Squash, -1'f32)
    of "stretch": channel = Squash
    of "spin": (channel, k) = (Spin, Degree)
    of "flip": (channel, k) = (Flip, Degree)
    of "drop": (channel, k) = (Drop, -1'f32)
    of "tremble": channel = Tremble
    else: discard
  of "face":
    case word
    of "lids": channel = FaceAt
    of "brows": channel = FaceAt + 1
    of "mouth": channel = FaceAt + 2
    of "corners": channel = FaceAt + 3
    of "effort": channel = FaceAt + 4
    else: discard
  else: discard
  result = channel >= 0

const
  HipChannels = [HipAhead, HipUp, HipSide, HipTurn, HipLean, HipTilt]
  ChestChannels = [ChestTurn, ChestLean, ChestTilt]
  HeadChannels = [HeadTurn, HeadNod, HeadTilt, Look]
  BodyChannels = [Squash, Spin, Flip, Drop, Tremble]

proc set(b: var ScriptBeat; channel: int; goal: float32; feel: Feel) =
  b.says[channel] = Goal
  b.goal[channel] = goal
  b.feels[channel] = feel

proc freeAll(b: var ScriptBeat; channels: openArray[int]) =
  for c in channels: b.says[c] = Leave

proc freePart(b: var ScriptBeat; part: string) =
  case part
  of "hips": b.freeAll(HipChannels)
  of "chest": b.freeAll(ChestChannels)
  of "head": b.freeAll(HeadChannels)
  of "body": b.freeAll(BodyChannels)
  else:
    for i in 0..<5: b.says[FaceAt + i] = Leave

func spotNamed(word: string; s: var Spot): bool =
  result = true
  case word
  of "side": s = Spot(given: true, x: 0.17, y: -0.9, z: 0.1)
  of "hip": s = Spot(given: true, x: 0.2, y: -0.62, z: 0.1)
  of "guard": s = Spot(given: true, mid: true, x: 0.3, y: -0.1, z: 0.62)
  of "chest": s = Spot(given: true, mid: true, x: 0.16, y: -0.28, z: 0.42)
  of "front": s = Spot(given: true, x: -0.15, y: 0, z: 0.96)
  of "high": s = Spot(given: true, x: 0.15, y: 0.86, z: 0.22)
  of "overhead": s = Spot(given: true, mid: true, x: 0.2, y: 0.92, z: -0.05)
  of "back": s = Spot(given: true, x: 0.34, y: -0.3, z: -0.6)
  of "wide": s = Spot(given: true, x: 0.95, y: 0, z: 0.08)
  of "ear": s = Spot(given: true, x: 0.12, y: 0.42, z: 0.12)
  of "knee": s = Spot(given: true, mid: true, x: 0.42, y: -1, z: 0.42)
  else: result = false

func armWord(word: string; part: var int; k: var float32): bool =
  k = Degree
  result = true
  case word
  of "elbow": part = Twist
  of "wrist": part = Wrist
  of "palm": part = Palm
  of "shrug": part = Shrug
  of "reach": part = Reach
  of "grip": (part, k) = (Grip, 1'f32)
  else: result = false

func handsNamed(part: string): seq[int] =
  case part
  of "hand": @[1]
  of "off": @[0]
  of "hands": @[1, 0]
  of "hand2": @[3]
  of "off2": @[2]
  of "hands2": @[3, 2]
  else: @[]

func legsNamed(part: string): seq[int] =
  ## Feet by number: the left of a pair is even, the right odd.
  var name = part
  var pairs = @[0, 2]
  if len(name) > 0 and name[len(name) - 1] in {'1', '2'}:
    pairs = @[2 * (ord(name[len(name) - 1]) - ord('1'))]
    setLen name, len(name) - 1
  let sides = case name
    of "legs": @[1, 0]
    of "leg": @[1]
    of "offleg": @[0]
    else: @[]
  result = @[]
  for s in sides:
    for p in pairs: add result, s + p

func isNumber(s: string): bool =
  var x = 0.0
  len(s) > 0 and parseBiggestFloat(s, x) == len(s)

proc readHand(move: string; b: var ScriptBeat; hand: int; words: seq[string]; feel: Feel) =
  let arm = ArmAt[hand]
  var spot = Spot()
  var i = 1
  while i < len(words):
    let word = words[i]
    # "back" alone is a place; before a number it is a direction
    let place = word != "back" or i + 1 >= len(words) or not isNumber(words[i + 1])
    var part = 0
    var k: float32 = 0
    if place and spotNamed(word, spot):
      inc i
    elif word == "big":
      if b.whenHit != 1 or b.whenEnd != 0 or b.when0 != 0:
        broken(move, "a hand grows only as it strikes, at \"hit\"")
      b.big[hand] = numberAt(move, words, i + 1)
      i += 2
    elif armWord(word, part, k):
      set b, arm + part, numberAt(move, words, i + 1) * k, feel
      i += 2
    else:
      spot.given = true
      let x = numberAt(move, words, i + 1)
      case word
      of "mid":
        spot.mid = true
        spot.x = x
      of "out": spot.x = x
      of "in": spot.x = -x
      of "up": spot.y = x
      of "down": spot.y = -x
      of "fwd": spot.z = x
      of "back": spot.z = -x
      else: broken(move, "a hand can't \"" & word & "\"")
      i += 2
  if spot.given:
    b.hands[hand] = spot
    for t in 0..<4: b.feels[arm + t] = feel

proc readLeg(move: string; b: var ScriptBeat; leg: int; words: seq[string]; feel: Feel) =
  let first = LegAt + leg * 4
  for t in 0..<4: set b, first + t, 0, feel
  var up: float32 = 0
  var i = 1
  while i < len(words):
    let x = numberAt(move, words, i + 1)
    case words[i]
    of "out": b.goal[first] = x
    of "in": b.goal[first] = -x
    of "up":
      b.goal[first + 1] = x
      up = x
    of "down":
      b.goal[first + 1] = -x
      up = -x
    of "fwd": b.goal[first + 2] = x
    of "back": b.goal[first + 2] = -x
    of "toe": b.goal[first + 3] = x * Degree
    else: broken(move, "a leg can't \"" & words[i] & "\"")
    i += 2
  if up > 0.02: b.lifted = b.lifted or (1 shl leg)
  else: b.lifted = b.lifted and not (1 shl leg)

proc readPart(move: string; b: var ScriptBeat; text: string) =
  var words = splitWhitespace(text)
  if len(words) == 0: return
  let part = words[0]
  if part == "home":
    b.home = true
    return
  var feel = b.feel
  if len(words) > 1 and feelOf(words[1], feel): delete words, 1
  let goesHome = len(words) > 1 and words[1] == "home"
  let hands = handsNamed(part)
  let legs = legsNamed(part)
  if part in ["hips", "chest", "head", "body", "face"]:
    if goesHome:
      freePart b, part
    else:
      var i = 1
      if part == "face" and len(words) > 1:
        for mood in Mood:
          if $mood == words[1]:
            for t in 0..<4: set b, FaceAt + t, Moods[mood][FacePart(t)], feel
            set b, FaceAt + 4, Moods[mood][Effort], feel
            i = 2
      while i < len(words):
        var channel = 0
        var k: float32 = 0
        if not bodyWord(part, words[i], channel, k):
          broken(move, part & " can't \"" & words[i] & "\"")
        set b, channel, numberAt(move, words, i + 1) * k, feel
        i += 2
  elif len(hands) > 0:
    for h in hands:
      if goesHome:
        for t in 0..<ArmParts: b.says[ArmAt[h] + t] = Leave
      else:
        readHand(move, b, h, words, feel)
  elif len(legs) > 0:
    for l in legs:
      if goesHome:
        for t in 0..<4: b.says[LegAt + l * 4 + t] = Leave
        b.lifted = b.lifted and not (1 shl l)
      else:
        readLeg(move, b, l, words, feel)
  else:
    broken(move, "don't know the part \"" & part & "\"")

proc readHeader(s: var Script; words: seq[string]; again: var string) =
  var i = 0
  while i < len(words):
    let next = if i + 1 < len(words): words[i + 1] else: ""
    case words[i]
    of "repeat":
      if next != "from" or i + 2 >= len(words): broken(s.name, "\"repeat from NAME\"")
      again = words[i + 2]
      i += 3
    of "turns":
      s.turns = true
      inc i
    of "length":
      s.length = numberAt(s.name, words, i + 1)
      i += 2
    of "hit", "lands":
      s.lands = words[i] == "lands"
      s.hit = numberAt(s.name, words, i + 1)
      i += 2
    else: broken(s.name, "don't know \"" & words[i] & "\"")

proc readScript*(name: string; lines: seq[string]): Script =
  result = Script(name: name)
  var again = ""
  for line in lines:
    let bits = parts(line)
    let words = splitWhitespace(bits[0])
    var feel = Firm
    let plainHit = words[0] == "hit" and (len(bits) > 1 or len(result.beats) > 0 or
      len(words) != 2)
    if words[0] in HeaderWords and not plainHit:
      readHeader(result, words, again)
    else:
      if len(words) < 2: broken(name, "when does " & words[0] & " come?")
      if len(words) > 2 and not feelOf(words[2], feel):
        broken(name, "\"" & words[2] & "\" is not a way to move")
      var b = ScriptBeat(name: words[0], feel: feel, home: words[0] == "home",
        lifted: (if len(result.beats) > 0: result.beats[len(result.beats) - 1].lifted else: 0))
      for c in 0..<Posed: b.feels[c] = feel
      readTime(name, words[1], b)
      for k in 1..<len(bits): readPart(name, b, bits[k])
      if b.home: b.lifted = 0
      for hand in 0..<4: result.big[hand] += b.big[hand]
      add result.beats, b
  if len(result.beats) == 0: broken(name, "no beats")
  if len(again) > 0:
    for i in 0..<len(result.beats):
      if result.repeats < 0 and result.beats[i].name == again: result.repeats = i
    if result.repeats < 0: broken(name, "no beat called \"" & again & "\"")
