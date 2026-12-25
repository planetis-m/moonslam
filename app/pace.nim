## How finely to draw: what the settings say, or as finely as the machine can.

import ../gfx/[quality, renderer]
import ../ui/scene
import desk

type
  Pace* = object
    wanted: Fineness
    width, height, density: float32 ## of the window, when it last chose
    tempo: Tempo

proc choices(d: Desk): seq[Step] =
  stepsFor(float64(d.density), float64(d.width * d.height), float64(1 / d.refresh))

proc openPace*(d: Desk): Pace = Pace(tempo: openTempo(choices(d)))

func quality*(p: Pace): Quality =
  case p.wanted
  of Automatic: p.tempo.step.quality
  of Best: Fine
  of Good: Middling
  of Fast: Coarse

proc settle*(p: var Pace; r: var Renderer; d: Desk; wanted: Fineness) =
  ## Chooses anew when the window or the setting has changed.
  if wanted != p.wanted or d.width != p.width or d.height != p.height or
      d.density != p.density:
    p.wanted = wanted
    p.width = d.width
    p.height = d.height
    p.density = d.density
    r.pixelsPerPoint = d.density
    if wanted == Automatic:
      turn p.tempo, choices(d)
      apply r, p.tempo.step.quality, p.tempo.step.scale, float64(d.density)
    else:
      apply r, p.quality, fixedScale(p.quality, float64(d.density), float64(d.width * d.height)),
        float64(d.density)

proc judge*(p: var Pace; r: var Renderer; d: Desk; took, worked: float32) =
  ## After each frame: a step coarser or finer if it asks for that.
  if p.wanted == Automatic and
      p.tempo.frame(float64(took), float64(d.refresh), float64(worked)):
    apply r, p.tempo.step.quality, p.tempo.step.scale, float64(d.density)

func every*(p: Pace): int =
  ## Refreshes of the screen for each picture.
  if p.wanted == Automatic: p.tempo.step.every else: 1
