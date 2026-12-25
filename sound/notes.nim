## Notes, chords, and random numbers that are the same for the same seed.

import std/math

type
  Random* = object
    ## Mulberry32.
    state: uint32

func initRandom*(seed: uint32): Random = Random(state: seed)

func next*(r: var Random): float64 =
  ## The next number in 0 ..< 1.
  let t = r.state + 0x6D2B79F5'u32
  r.state = t
  var e = (t xor (t shr 15)) * (1'u32 or t)
  e = (e + (e xor (e shr 7)) * (61'u32 or e)) xor e
  result = float64(e xor (e shr 14)) / 4294967296.0

func between*(r: var Random; low, high: float64): float64 =
  low + (high - low) * r.next()

func nameSeed*(name: string): uint32 =
  result = 7
  for c in name:
    result = (result xor uint32(ord(c))) * 16777619'u32

func shuffled*(count: int; seed: string): seq[int] =
  ## The numbers 0 ..< count in an order that depends only on `seed`.
  result = newSeq[int](count)
  for i in 0 ..< count: result[i] = i
  var r = initRandom(nameSeed(seed))
  for i in countdown(count - 1, 1):
    let k = int(floor(r.next() * float64(i + 1)))
    swap(result[i], result[k])

func roundHalfUp*(x: float64): int {.inline.} =
  int(floor(x + 0.5))

const
  Letters = "C D EF G A B"

func letterStep(c: char): int =
  ## Semitones above C, or -1.
  result = -1
  if c != ' ':
    for i in 0 ..< len(Letters):
      if Letters[i] == c: result = i

func parseNote*(s: string): float64 {.raises.} =
  ## The MIDI number of a note such as `"Bb4"` or, with cents, `"C5+11"`.
  ## Raises `ValueError`.
  var i = 0
  let step = if len(s) > 0: letterStep(s[0]) else: -1
  if step < 0: raise ValueError
  inc i
  var note = step
  if i < len(s) and s[i] == '#':
    inc note
    inc i
  elif i < len(s) and s[i] == 'b':
    dec note
    inc i
  let below = i < len(s) and s[i] == '-'
  if below: inc i
  if i >= len(s) or s[i] notin {'0'..'9'}: raise ValueError
  let digit = ord(s[i]) - ord('0')
  inc i
  note += 12 * ((if below: -digit else: digit) + 1)
  result = float64(note)
  if i < len(s):
    let flat = s[i] == '-'
    if s[i] notin {'+', '-'} or i + 1 >= len(s): raise ValueError
    inc i
    var cents = 0
    while i < len(s):
      if s[i] notin {'0'..'9'}: raise ValueError
      cents = cents * 10 + ord(s[i]) - ord('0')
      inc i
    result += float64(if flat: -cents else: cents) / 100

func chordWall*(chord: string): array[5, int] {.raises.} =
  ## The five lowest notes of a chord from A4 up, as MIDI numbers. A chord is
  ## a letter, an optional `#` or `b`, and an optional `m` or `sus`.
  ## Raises `ValueError`.
  let step = if len(chord) > 0: letterStep(chord[0]) else: -1
  if step < 0: raise ValueError
  var i = 1
  var root = step
  if i < len(chord) and chord[i] == '#':
    inc root
    inc i
  elif i < len(chord) and chord[i] == 'b':
    dec root
    inc i
  let kind = substr(chord, i)
  let third =
    if kind == "": 4
    elif kind == "m": 3
    elif kind == "sus": 5
    else: raise ValueError
  let tones: array[3, int] = [(root + 12) mod 12, (root + third + 12) mod 12,
    (root + 19) mod 12]
  result = default(array[5, int])
  var found = 0
  var note = 69
  while found < 5:
    if note mod 12 == tones[0] or note mod 12 == tones[1] or
        note mod 12 == tones[2]:
      result[found] = note
      inc found
    inc note
