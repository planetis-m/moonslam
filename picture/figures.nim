## Draws posed figures: heroes with what they wear and carry, the crab and the
## moon. `poses` fills the list for a match, menus fill their own.
##
## ```nim
## var figures = initFigures(art)
## while figures.openNext(r): showBar figures.progress  # at loading, once
## figures.prepare r                                    # once
## # each frame, between the renderer's `begin` and `finish`:
## figures.draw r, posed
## ```
##
## A figure whose shape isn't open yet is left out.

import std/[colors, paths]
import kit/[errors, geometry]
import ../core/points
import ../game/defs
import ../rig/[character, clothes, maths]
import ../gfx/[looks, renderer, shapes, worn]
import boards, creases

export Clear, Fade, Figure, Mat4, ItemParts

type
  FigureKind* {.pure.} = enum
    ## What a figure looks like. The heroes come first.
    Halley, Thump, Moss, Digby, Khep, Laika, Nox, Mira, Newt,
    Ball, Satellite, Scarf, Pellet, Seed, Crab, Moon, Item,
    Board                      ## a hero's picture; see `boards`

  Drawn* = object
    ## One figure. Its bones and numbers are ranges of the list's.
    body*: FigureKind
    item*: ItemKind            ## of an `Item`
    mirrored*: bool            ## an item made for the other side
    hero*: HeroKind            ## of a `Board`, whose bones are its foot and its top
    torn*: bool                ## a `Board` with a hole and a fold
    figure*: Figure            ## how to draw it; `shape` and `look` don't matter
    firstBone, firstNumber, numbers: int
    bones*: int

  Posed* = object
    figures*: seq[Drawn]
    bones*: seq[Mat4]           ## from the rest pose to the world
    numbers*: seq[Vec4]         ## what the looks read

  Printed = object
    print, card: ShapeId
    bones: seq[Mat4]
    numbers: seq[Vec4]

  Figures* = object
    models*: HeroModels        ## with their moves, once those are open
    art: Path
    near: bool
    opened: int
    shapes: array[FigureKind, ShapeId]
    looks: array[FigureKind, LookId]
    skinned: array[FigureKind, bool]
    items: array[ItemKind, WornShape]
    itemLooks: array[ItemKind, LookId]
    boards: array[HeroKind, array[bool, Printed]]
    cardLook: LookId

const
  MostBones* = 96              ## of one figure
  BodyCount = ord(FigureKind.Item)        # `Item` itself is no shape
  Shapes = BodyCount + ord(high(ItemKind)) + 1
  BoardCount = ord(high(HeroKind)) + 1
  ScarfJoints = 15
  ScarfReach: float32 = 4.4     # metres; it is 3.8 long, and wide at its end
  CardInks = [Tones(light: Color(0xFFFAEEFF'u32), shade: Color(0xCDC4E4FF'u32)),
    Tones(light: Color(0xC99A63FF'u32), shade: Color(0x7A4A52FF)),
    Tones(light: Color(0xA06A3CFF'u32), shade: Color(0x5A2A42FF)),
    Tones(light: Color(0x5A4A78FF), shade: Color(0x2A1D48FF))]
  Files: array[FigureKind, string] = ["", "", "", "", "", "", "", "", "",
    "heroes_khep.ball.shape", "heroes_laika.sputnik.shape", "", "heroes_newt.pellet.shape",
    "heroes_moss.seed.shape", "render_creatures_crab.shape", "render_moon_moon.shape", "", ""]
    ## In `art/models`; the heroes' bodies are read by `readBody`.
  Materials: array[FigureKind, Material] = [Halley, Thump, Moss,
    Digby, Khep, Laika, Nox, Mira, Newt,
    KhepBall, Sputnik, Scarf, Apple, Seed,
    Crab, Moon, Plain, Plain]

# The list

func heights*(): array[HeroKind, float32] =
  ## How high each hero reaches, standing.
  result = default(array[HeroKind, float32])
  for hero in HeroKind: result[hero] = heightOf(hero)

func bodyOf*(hero: HeroKind): FigureKind = FigureKind(ord(hero))

proc clear*(p: var Posed) =
  shrink p.figures, 0
  shrink p.bones, 0
  shrink p.numbers, 0

proc add*(p: var Posed; d: Drawn; bones: openArray[Mat4]; count: int;
    numbers: openArray[Vec4]) =
  ## Adds a figure with the first `count` of `bones`.
  var d = d
  d.firstBone = p.bones.len
  d.bones = count
  for i in 0..<count: add p.bones, bones[i]
  d.firstNumber = p.numbers.len
  d.numbers = numbers.len
  for i in 0..<numbers.len: add p.numbers, numbers[i]
  add p.figures, d

proc scarfNumbers(joints, wide: array[ScarfJoints, Vec3]): array[32, Vec4] =
  ## What the `Scarf` look reads: where the `ScarfJoints` joints are and which
  ## way the cloth is wide at each.
  result = default(array[32, Vec4])
  for i in 0..<ScarfJoints:
    result[i] = vec4(joints[i].x, joints[i].y, joints[i].z, 0)
  for i in 0..<ScarfJoints:
    result[ScarfJoints + i] = vec4(wide[i].x, wide[i].y, wide[i].z, 0)
  result[30] = vec4(0.31, 3.6, 0.6, 0)
  result[31] = vec4(0.007, 0.08, 0.4, 1.12)

proc placed(at, turn: Vec3; size: float32): Mat4 =
  matrix(Place(axes: turnXYZ(turn.x, turn.y, turn.z).axes.scaled(vec3(size, size, size)), at: at))

proc add*(p: var Posed; c: Character; bones: openArray[Mat4]; figure: Figure) =
  ## Adds a character after its `update`, which wrote `bones`, with what it
  ## holds that has a shape of its own.
  var d = Drawn(body: bodyOf(c.hero), figure: figure)
  add p, d, bones, c.bones, c.performer.numbers
  d.figure.flash = 0
  case c.hero
  of Halley:
    # Its joints count from the first, at the neck, so that the scarf has a place.
    let neck = c.halley.rope[0]
    var joints, wide = default(array[ScarfJoints, Vec3])
    for i in 0..<ScarfJoints:
      joints[i] = c.halley.rope[i] - neck
      wide[i] = c.halley.wide[i]
    d.body = Scarf
    add p, d, [placed(neck, vec3(0, 0, 0), 1)], 1, scarfNumbers(joints, wide)
  of Newt:
    if c.newt.pellet.shown:
      d.body = Pellet
      add p, d, [placed(c.newt.pellet.at, c.newt.pellet.turn, c.newt.pellet.size)], 1,
        [Vec4()] # it doesn't burn
  of Moss:
    if c.moss.seedShown:
      d.body = Seed
      add p, d, [placed(c.moss.seedAt, c.moss.seedTurn, c.moss.seedSize)], 1,
        [Vec4()] # nor is this one ripe
  else: discard

# Opening

proc initFigures*(art: Path; near = false): Figures =
  ## `art` holds `models`, `cuts`, `baked` and `clips`. `near` keeps the full bodies, for
  ## close-ups; else the reduced ones for play are read. Shadows and outlines
  ## use the coarser hulls either way. Only without `near` there are boards.
  Figures(models: heroModels(), art: art, near: near)

func steps(c: Figures): int = (if c.near: Shapes else: Shapes + BoardCount)

func progress*(c: Figures): float32 = float32(c.opened) / float32(c.steps)
  ## How much is open, 0 to 1.

proc openBody(c: var Figures; r: var Renderer; body: FigureKind) {.raises.} =
  if body == Scarf:
    # the look lays it along its joints, away from the neck
    c.shapes[body] = r.openShape(readBaked(c.art, "scarf"), ball = vec4(0, 0, 0, ScarfReach))
  else:
    let s =
      if body <= Newt:
        let hero = HeroKind(ord(body))
        readBody(c.art, hero, c.models[hero].body, c.near)
      else: readModel(c.art, Files[body])
    c.shapes[body] = r.openShape(s)
    c.skinned[body] = s.skinning.len > 0
    if body <= Newt:
      let hero = HeroKind(ord(body))
      try: loadMoves c.models[hero], hero, c.art
      except ErrorCode as e: fail(e, "read " & $hero.clipFile(c.art) & ": " & $e)
  c.looks[body] = r.openLook(lookOf(Materials[body]))

proc openBoard(c: var Figures; r: var Renderer; hero: HeroKind) {.raises.} =
  if ord(hero) == 0: c.cardLook = r.openLook(Look(inks: @CardInks, lift: 1))
  for torn in [false, true]:
    let name = boardName(hero, torn)
    let print = readBaked(c.art, name & "_print")
    c.boards[hero][torn] = Printed(print: r.openShape(print),
      card: r.openShape(readBaked(c.art, name & "_card")), bones: print.pose,
      numbers: print.numbers)

proc openNext*(c: var Figures; r: var Renderer): bool {.raises.} =
  ## Opens one more shape. Returns false when all are open.
  if c.opened < c.steps:
    if c.opened < BodyCount: openBody c, r, FigureKind(c.opened)
    elif c.opened >= Shapes: openBoard c, r, HeroKind(c.opened - Shapes)
    else:
      let item = ItemKind(c.opened - BodyCount)
      c.items[item] = r.openWorn(item, c.art)
      c.itemLooks[item] = r.openLook(lookOf(item))
    inc c.opened
  result = c.opened < c.steps

proc prepare*(c: Figures; r: var Renderer) {.raises.} =
  ## Says what will be drawn, for the renderer's `prepareNext`. Call it once,
  ## when all is open.
  for body in FigureKind:
    if body < Item:
      prepare r, c.looks[body], skinned = c.skinned[body], outline = true, fades = true
  for item in ItemKind:
    prepare r, c.itemLooks[item], skinned = true, outline = true, fades = true
  if not c.near:
    prepare r, c.cardLook, skinned = true, outline = true, fades = true
    # their pictures on the boards
    for hero in HeroKind: prepare r, c.looks[bodyOf(hero)], skinned = true

func joints*(c: Figures): ItemParts =
  ## Of which parts the items consist, once they are open, for whoever poses
  ## them.
  result = default(ItemParts)
  for item in ItemKind:
    for b in c.items[item].bones:
      add result[item], ItemPart(at: b.at, parent: b.parent)

# Drawing

func isOpen(c: Figures; d: Drawn): bool =
  if d.body == Board: Shapes + ord(d.hero) < c.opened
  elif d.body == Item: BodyCount + ord(d.item) < c.opened else: ord(d.body) < c.opened

proc drawBoard(c: Figures; r: var Renderer; d: Drawn; foot, top: Mat4) {.raises.} =
  ## The board and the hero printed on it.
  var f = d.figure
  f.shape = c.boards[d.hero][d.torn].card
  f.look = c.cardLook
  draw r, f, [foot, top], []
  f.shape = c.boards[d.hero][d.torn].print
  f.look = c.looks[bodyOf(d.hero)]
  f.shadow = false
  f.outline = false            # the board has one
  let count = c.boards[d.hero][d.torn].bones.len
  var bones = default(array[MostBones * 2, Mat4])
  for i in 0..<count:
    bones[i] = foot * c.boards[d.hero][d.torn].bones[i]
    if d.torn: bones[count + i] = top * c.boards[d.hero][d.torn].bones[i]
  draw r, f, bones.toOpenArray(0, (if d.torn: count * 2 else: count) - 1),
    c.boards[d.hero][d.torn].numbers

proc draw*(c: Figures; r: var Renderer; p: Posed) {.raises.} =
  ## Adds the figures to the frame.
  for i in 0..<p.figures.len:
    let d = p.figures[i]
    if not c.isOpen(d): discard
    elif d.body == Board: drawBoard c, r, d, p.bones[d.firstBone], p.bones[d.firstBone + 1]
    else:
      var f = d.figure
      f.shape = c.shapes[d.body]
      f.look = c.looks[d.body]
      if d.body == Item:
        f.shape = if d.mirrored: c.items[d.item].mirrored else: c.items[d.item].straight
        f.look = c.itemLooks[d.item]
      elif not c.skinned[d.body] and d.bones > 0: f.place = p.bones[d.firstBone]
      if d.body == Crab:
        let at = point(p.bones[d.firstBone].m[3][0], p.bones[d.firstBone].m[3][2])
        hide r, Blocker(a: at, b: at, radius: 1.2 * CrabRadius / 1.3,
          height: 2.6 * CrabRadius / 1.3, soft: true, group: CrabPlace + 1)
      draw r, f, p.bones.toOpenArray(d.firstBone, d.firstBone + d.bones - 1),
        p.numbers.toOpenArray(d.firstNumber, d.firstNumber + d.numbers - 1)
