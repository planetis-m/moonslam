## Pictures of the interface's screens over a picture of the arena.
##
##   screens FOLDER WIDTH HEIGHT BACK.png [name ...]
##
## Run it with SDL_VIDEO_DRIVER=offscreen from the game's folder. See `samples`.

import std/[cmdline, colors, parseutils, paths, syncio]
import kit/[sdl, types]
import ../game/[defs, state]
import ../gfx/hud
import ../gfx
import ../gfx/decoding
import ../ui/[scene, screen]
import samples, staging

proc tell(s: var Scene; name: string) =
  ## What happened a moment ago.
  if name == "play":
    s.events.add Event(kind: UnitHit, unit: 0, other: 3, at: point(1108, 420) * (s.width / 1920),
      amount: 62)
    s.events.add Event(kind: UnitHit, unit: 4, other: 0, at: point(862, 420) * (s.width / 1920),
      amount: 134)
    s.events.add Event(kind: Healed, unit: 0, other: 0, at: point(800, 460) * (s.width / 1920),
      amount: 28)
    s.lastSlam = LastSlam(team: 1, by: 0, windows: 2)
    s.events.add Event(kind: CoreSlammed, unit: 0)

proc main() {.raises.} =
  let folder = paramStr(1)
  var width = 0
  var height = 0
  discard parseInt(paramStr(2), width)
  discard parseInt(paramStr(3), height)
  if not SDL_Init(SDL_INIT_VIDEO): quit "no video"
  var r = openRenderer(width, height, path("gfx/shaders/spv"))
  var back = openHud(r)
  var picture = decodeImage(readFile(paramStr(4)))
  let behind = r.openPicture(picture.width, picture.height, picture.pixels)
  let eye = lookingAt(vec3(0, 14, 12), vec3(0, 0, 0), 35, 1.5)
  for name in SampleNames:
    var isWanted = paramCount() < 5
    for i in 5..paramCount():
      if paramStr(i) == name: isWanted = true
    if isWanted:
      var ui = openInterface(r, path("art"),
        path("ui/drawings.txt"))
      var s = sample(name, float32(width), float32(height))
      var answer = Answer()
      let age = s.age
      # From its start to a moment in which all of it can be seen.
      let steps = if name == "play": 14 elif name == "how": 90 else: 50
      s.now -= float32(steps) * s.dt
      for i in 0..steps:
        s.events.len = 0
        if i == 1: s.tell name
        s.now += s.dt
        s.age = age - float32(steps - i) * s.dt
        var input = UiInput(isHere: true, mouse: vec2(-1, -1))
        if name == "cards": input.mouse = vec2(s.width / 2, s.height - 100)
        elif name == "title": input.mouse = vec2(s.width * 0.06, s.height * 0.617)
        r.begin()
        r.addPicture(back, behind, rect(0, 0, s.width, s.height))
        ui.draw(r, s, input, answer)
      var pixels = r.finishAndRead(eye, 0.016)
      saveSolid(folder & "/" & name & "-" & paramStr(3) & ".png", pixels, width, height)
      ui.close
  r.close

try: main()
except ErrorCode as e: quit "failed: " & $e & ", " & $SDL_GetError()
