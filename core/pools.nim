## Fixed arrays that remember what is in them. Nothing here allocates, and a
## full one drops what is added and counts it in `missed`.

{.feature: "staticContracts".}

import std/bitops

type
  Handle* = object
    ## An entry of a pool that may be gone; the default one is nobody.
    index*: int16
    generation*: uint16

  PlaceState* {.pure.} = enum
    Free, New, Used, Done

  Pool*[N: static int; T] = object
    ## Entries keep their place. At the end of a tick a `New` one becomes `Used`
    ## and a `Done` one `Free`; systems step only the `Used`.
    items*: array[N, T]
    place*: array[N, PlaceState]
    generation*: array[N, uint16]
    top*: range[0..N]         ## all places from here on are free
    missed*: int

  List*[N: static int; T] = object
    items*: array[N, T]
    len*: range[0..N]
    missed*: int

  Bits* = distinct uint64
    ## A set of units, or of anything else numbered 0..63.

# Lists

func add*[N: static int; T](list: var List[N, T]; item: T) =
  if list.len < N:
    list.items[list.len] = item
    inc list.len
  else:
    inc list.missed

func remove*[N: static int; T](list: var List[N, T]; i: int) {.
    requires: 0 <= i and i < list.len.} =
  ## Puts the last item into its place, so go through a list backwards.
  dec list.len
  list.items[i] = list.items[list.len]

# Pools

func keep*[N: static int; T](pool: var Pool[N, T]; item: T): Handle =
  ## Adds it for someone who will ask for it again.
  result = Handle()
  var i = 0
  while i < N and pool.place[i] != Free: inc i
  if i < N:
    pool.items[i] = item
    pool.place[i] = New
    inc pool.generation[i]
    if pool.generation[i] == 0: pool.generation[i] = 1
    if i >= pool.top: pool.top = i + 1
    result = Handle(index: int16(i), generation: pool.generation[i])
  else:
    inc pool.missed

func add*[N: static int; T](pool: var Pool[N, T]; item: T) =
  discard pool.keep(item)

func has*[N: static int; T](pool: Pool[N, T]; h: Handle): bool =
  h.generation != 0 and pool.generation[h.index] == h.generation and
    pool.place[h.index] in {New, Used}

func handle*[N: static int; T](pool: Pool[N, T]; i: int): Handle =
  Handle(index: int16(i), generation: pool.generation[i])

func finish*[N: static int; T](pool: var Pool[N, T]; h: Handle) =
  if pool.has(h): pool.place[h.index] = Done

func sweep*[N: static int; T](pool: var Pool[N, T]) =
  for i in 0..<pool.top:
    case pool.place[i]
    of New: pool.place[i] = Used
    of Done: pool.place[i] = Free
    of Free, Used: discard
  while pool.top > 0 and pool.place[pool.top - 1] == Free: dec pool.top

# Bits

func contains*(bits: Bits; i: int): bool = (uint64(bits) shr i and 1) == 1
func incl*(bits: var Bits; i: int) = bits = Bits(uint64(bits) or (1'u64 shl i))
func excl*(bits: var Bits; i: int) = bits = Bits(uint64(bits) and not (1'u64 shl i))
func isEmpty*(bits: Bits): bool = uint64(bits) == 0
func count*(bits: Bits): int = countSetBits(uint64(bits))

iterator items*(bits: Bits): range[0..63] =
  ## From the lowest up.
  var rest = uint64(bits)
  while rest != 0:
    let i = trailingZeroBits(rest)
    {.assume: i >= 0 and i < 64.}  # a bit of `rest` is set
    yield i
    rest = rest and (rest - 1)
