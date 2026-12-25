## What the tools that take pictures share: saving them, reading numbers, and
## putting heroes and the moon into a world without a match.

import std/[parseutils, syncio]
import kit/ffi/stb
import ../core/[points, pools]
import ../game/[defs, state, turn]

proc save*(file: string; pixels: var seq[uint8]; width, height: int) =
  var name = file
  if stbi_write_png(name.toCString, cint(width), cint(height), 4, addr pixels[0],
      cint(width * 4)) == 0: quit "can't write " & file

proc saveSolid*(file: string; pixels: var seq[uint8]; width, height: int) =
  ## Nothing shows through.
  for i in 0..<len(pixels) div 4: pixels[i * 4 + 3] = 255
  save file, pixels, width, height

proc numberOf*(s: string): float32 =
  var x = 0.0
  if parseFloat(s, x) == 0: quit "not a number: " & s
  result = float32(x)

proc enter*(w: var World; u: HeroId; hero: HeroKind; team: int8; p: Point) =
  ## Without the fall from the sky.
  addHero w, u, hero, team
  w.units[u].alive = true
  w.units[u].p = p
  w.units[u].prev = p
  w.units[u].hp = w.units[u].stats.maxHp
  w.heroes[u].where = Ground
  w.heroes[u].isOpening = false
  w.heroes[u].hasLand = false

proc raiseMoon*(w: var World; p, v: Point) =
  ## It lies at `p` or rolls, `v` metres a second.
  w.moon = Moon(phase: Play, since: w.tick, until: w.tick + MoonPatience, warned: true)
  w.units[MoonPlace].alive = true
  w.units[MoonPlace].p = p
  w.units[MoonPlace].prev = p
  w.units[MoonPlace].v = v
  w.units[MoonPlace].h = 0
