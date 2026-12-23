## Where the game's files are, whatever the working directory.

import std/[os, paths]

const
  Art* = "art"
  Shaders* = "gfx/shaders/spv"
  Drawings* = "ui/drawings.txt"

proc homeFolder*(): Path =
  ## The folder with the game's files: the program's own, or the nearest above
  ## it that has them. The program's own if there is none.
  let own = path(getAppDir())
  result = own
  var folder = own
  while true:
    if dirExists($(folder / path(Art))) and dirExists($(folder / path(Shaders))): return folder
    let above = parentDir(folder)
    if $above == $folder or ($above).len == 0: return
    folder = above
