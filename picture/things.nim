## What the painter opens once for the looks: the shaders that few looks use,
## and the models that effects show.

import std/colors
import kit/[ddcore, types]

type
  Print* {.pure.} = enum
    ## A shader of its own: `<name>.vert.glsl` and `<name>.frag.glsl`. Later
    ## ones lie over earlier ones, and those `AirPrints` over all on the ground.
    Pit = "pit", DigbyHole = "digby.hole", DigbyBeam = "digby.beam", DigbyMarks = "digby.marks",
    KhepInk = "khep.ink", LaikaPaw = "laika.paw", LaikaSigns = "laika.signs",
    MiraFloor = "mira.floor", NewtHole = "newt.hole", NoxFloor = "nox.floor",
    ThumpRings = "thump.rings", ItemFloor = "item", Rope = "rope",
    DigbyAir = "digby.marks", KhepAir = "khep.ink", LaikaAir = "laika.signs",
    LaikaHigh = "laika.signs", NoxAir = "nox.floor",
    ItemAir = "item", Signs = "pin", Words = "word"

  Model* {.pure.} = enum
    ## Named after the files in `art/models`.
    DigbyBit = "heroes_digby.bit", DigbyMound = "heroes_digby.mound",
    KhepBall = "heroes_khep.ball", LaikaSputnik = "heroes_laika.sputnik",
    MiraBolt = "heroes_mira.bolt", MiraShard = "heroes_mira.shard",
    MossAcorn = "heroes_moss.acorn", MossBird = "heroes_moss.bird",
    MossBramble = "heroes_moss.bramble", MossFlower = "heroes_moss.flower",
    MossHedge = "heroes_moss.hedge", MossOak = "heroes_moss.oak",
    MossSeed = "heroes_moss.seed", NewtApple = "heroes_newt.apple",
    NewtFall = "heroes_newt.fall", NewtPellet = "heroes_newt.pellet",
    NewtSlab = "heroes_newt.slab", NoxCrescent = "heroes_nox.crescent",
    SuperballBall = "items_superball.ball", PianoFall = "items_piano.fall",
    PianoLid = "items_piano.lid", EvictionPaper = "items_eviction",
    EvictionBoot = "items_eviction.boot", SenderLetter = "items_sender.letter",
    SenderMark = "items_sender.mark", UmbrellaOpen = "items_umbrella.open",
    ParachuteCanopy = "items_parachute.canopy", ParachuteHandle = "items_parachute.handle",
    CactusSpine = "items_cactus.spine", MoonbootsPrint = "items_moonboots.print",
    GlovePrint = "items_glove.print", SoupBowl = "items_soup.bowl",
    SkatesFlame = "items_skates.flame"

  Thing* = object
    ## A model in its place for one frame.
    model*: Model
    place*: Mat4
    team*: Color              ## recolours its team ink
    numbers*: array[8, Vec4]  ## what its look's shader reads
    count*: int               ## how many of them
    shadow*: bool = true
    flash*: float32
    drawn*: float32 = 1

const AirPrints* = {DigbyAir..Words}

func rowsOf*(print: Print): int =
  ## Vectors that its shader reads for one copy.
  case print
  of Pit, DigbyBeam, LaikaPaw, NewtHole: result = 2
  of ItemFloor, ItemAir: result = 3
  of MiraFloor, Words: result = 4
  of DigbyHole, DigbyMarks, DigbyAir, KhepInk, KhepAir, Rope, LaikaSigns, LaikaAir, LaikaHigh,
      NoxFloor, NoxAir, Signs: result = 5
  of ThumpRings: result = 6
