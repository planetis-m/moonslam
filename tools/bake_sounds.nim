## Makes the game's sounds out of the recorded clips, once, so that the game only
## has to load them:
##
##   nimony c -r -d:release --nimcache:nimcache/bake -p:../kit/src \
##     tools/bake_sounds.nim [art folder]
##
## Reads `sounds/*.wav` and `music/*.ogg` in the art folder, which is
## `art` by default, and writes `sounds.pack` there. The music isn't
## copied: the game streams the `.ogg` files. Only this tool needs `sounds/`, which
## isn't in the repository. To put a sound of your own into the pack, see
## `replace_sound`.

import std/[cmdline, dirs, paths, syncio]
import ../sound/[bank, names, pieces, specs]
import bake/[encode, packs, render]

proc main() {.raises.} =
  let art = if paramCount() > 0: path(paramStr(1)) else: path("art")
  var r = newRenderer(openPacks(art / path"sounds", art / path"music"))
  var b = newBank()
  for name in SoundName:
    for i in 0 ..< Specs[name].takes:
      add b, name, r.render(name, i)
  var tunes = 0
  for style in Style:
    for part in Part:
      let tune = r.packs.tune($style & "." & $part)
      b.tunes[style][part] = tune
      if tune.file != "": inc tunes
  if r.packs.warned.len > 0:
    # A bank with holes would only hide what is wrong.
    quit "Nothing was written: " & $r.packs.warned.len & " files couldn't be read."
  let file = art / path"sounds.pack"
  let scratch = art / path"sounds.pack.ogg"
  let (bank, streams, data) = b.pack(scratch)
  discard tryRemoveFile(scratch)
  save bank, streams, data, file
  echo $file, ": ", bank.takes.len, " takes, ", (bank.samples.len * 2) div 1_000_000,
    " MB in ", data.len div 1_000_000, ", ", tunes, " tunes"

try: main()
except ErrorCode as e: quit("bake_sounds: " & $e)
