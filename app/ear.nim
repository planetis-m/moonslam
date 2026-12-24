## The sound of the program: the director for a match, and what the interface
## asks for. Without a sound card there is none.

{.feature: "staticContracts".}

import std/paths
import ../core/[pools, screens]
import ../sound/sounds
import ../picture/[director, effects, seen]
import ../ui/scene

type
  Ear* = ref object
    sounds: Sounds
    director: Director
    volume, music: float32 = -1

proc openEar*(art: Path): nil Ear {.raises.} =
  ## None if there is no sound card.
  try: result = Ear(sounds: openSounds(art), director: newDirector())
  except ErrorCode as e:
    if e == ResourceExhaustedError: result = nil
    else: raise e

proc apply*(e: Ear; settings: Settings) =
  if e.volume != settings.volume or e.music != settings.music:
    e.volume = settings.volume
    e.music = settings.music
    e.sounds.volume float64(e.volume), float64(e.music)
  e.sounds.band.pick settings.band

proc show*(e: Ear; screen: Screen) =
  if screen != Loading: e.director.show e.sounds, screen

proc hear*(e: Ear; views: Views; fx: Effects) =
  ## After each tick.
  e.director.hear e.sounds, views, fx.focus

proc introduce*(e: Ear; hero: HeroKind) = e.director.introduce e.sounds, hero

proc update*(e: Ear; views: Views; fx: Effects; eclipse: float32; isPaused: bool; answer: Answer;
    treads: openArray[Tread]; dt: float32) =
  ## Once a frame.
  for i in 0..<answer.sounds.len: e.sounds.play answer.sounds.items[i]
  var view = SoundFrame(focus: fx.focus, height: fx.eye.at.y, night: fx.night,
    eclipse: eclipse, isPaused: isPaused)
  view.ways = fx.threats.ways
  e.director.update e.sounds, views, view, treads, dt

proc close*(e: Ear) = e.sounds.close
