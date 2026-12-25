## Which screen the program is in and which pages lie over it. `enter` is the only
## way from one screen to the next.

{.feature: "staticContracts".}

import ../core/[pools, screens]
import ../ui/scene

type
  Flow* = object
    screen*: Screen
    age*: float32             ## seconds in this screen, on the picture's clock
    pages*: List[4, Page]     ## the last one lies on top

proc enter*(f: var Flow; screen: Screen) =
  f.screen = screen
  f.age = 0
  f.pages.len = 0

proc open*(f: var Flow; page: Page) =
  ## Once at most.
  for i in 0..<f.pages.len:
    if f.pages.items[i] == page: return
  add f.pages, page

proc close*(f: var Flow) =
  ## The page on top.
  if f.pages.len > 0: dec f.pages.len

func isPaused*(f: Flow): bool = f.screen == Play and f.pages.len > 0
  ## Whether the match stands still.

func isPlaying*(f: Flow): bool = f.screen == Play and f.pages.len == 0
  ## Whether keys and buttons go to the hero.
