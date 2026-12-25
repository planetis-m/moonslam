## Turns the move scripts in `moves/` into the clips that the game plays. Run
## it from the repository's root after changing a script; without names it does
## all heroes, and without a folder it writes to the game's own:
##
##     bake_moves [--art:FOLDER] [HERO ...]

import std/[cmdline, dirs, paths, strutils, syncio]
import ../rig/[character, clips]
import moves/bake

proc main() {.raises.} =
  var art = path"art"
  var names: seq[string] = @[]
  for arg in commandLineParams():
    if arg.startsWith("--art:"): art = path(arg.substr(6))
    else: add names, arg
  createDir art / path"clips"
  for hero in HeroKind:
    if len(names) == 0 or hero.fileName in names:
      let clips = hero.clipsOf
      save clips, hero.clipFile(art)
      echo hero, ": run ", clips.gaits[Run].length, " s a stride"

try: main()
except: quit "can't write the clips"
