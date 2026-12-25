## What the command line says. Nothing from here gets into the player's profile.

import std/[opt, parseutils, smartcli, syncio]
import ../game/defs
import ../ui/scene

type Options* = object
  hero*: Opt[HeroKind]
  fineness*: Opt[Fineness]
  bots*: bool                 ## matches without a player, one after another
  seed*: Opt[uint32]
  seconds*: float32           ## then the program ends; 0 for never
  timing*: bool

proc refuse(option, value: string) {.noreturn.} =
  quit "--" & option & " can't be '" & value & "'; --help says more"

proc readOptions*(): Options =
  let given = cliapp("""Moonslam
Three against three: knock the moon into the other team's core.

Usage: moonslam [options]

Options:
  --hero=halley|thump|moss|digby|khep|laika|nox|mira|newt  whom to play this time
  --quality=auto|fast|good|best  how finely to draw this time
  --bots          watch bots play, one match after another
  --seed=N        the first match's random numbers
  --seconds=N     stop so long after loading
  --timing        measure each frame without waiting for the screen
  -h, --help      Show this help and exit""")
  result = Options(bots: given.bots, timing: given.timing)
  # The names above are in the order of `HeroKind` and `Fineness`; before them comes none.
  if given.hero != cliHeroNone: result.hero = some(HeroKind(ord(given.hero) - 1))
  if given.quality != cliQualityNone: result.fineness = some(Fineness(ord(given.quality) - 1))
  if len(given.seed) > 0:
    var seed = 0
    if parseInt(given.seed, seed) != len(given.seed): refuse "seed", given.seed
    result.seed = some(uint32(seed and 0xFFFFFFFF))
  if len(given.seconds) > 0 and
      parseFloat(given.seconds, result.seconds) != len(given.seconds):
    refuse "seconds", given.seconds
