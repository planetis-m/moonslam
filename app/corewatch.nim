## The small picture of a core that the moon is about to reach while the player
## is elsewhere. It keeps away from fights.

import std/math
import kit/types
import ../core/points
import ../game/[arena, defs, state]
import ../gfx/camera
import ../picture/effects
import aim

type
  CoreWatch* = object
    eye*: Eye
    isOpen: bool
    core: Point
    left: float32             ## seconds that it stays
    calm: float32 = 9         ## seconds without a fight
    hp: float32
    x, z: Spring

const
  Soon: float32 = 3           ## seconds until the moon is there
  Elsewhere: float32 = 22
  StayFor: float32 = 2
  CalmAfter: float32 = 0.7
  FightNear: float32 = 15
  High: float32 = 34
  Tilt = degrees(50)

func isShown*(i: CoreWatch): bool = i.isOpen and i.calm > CalmAfter

proc feelFight(i: var CoreWatch; fx: Effects) =
  let me = fx.seen.me
  i.calm += fx.dt
  if fx.heroAt(me):
    let hero = fx.seen.units[me]
    if hero.hp < i.hp - 1: i.calm = -0.8
    i.hp = hero.hp
    for u in 0..<MaxHeroes:
      if fx.heroAt(u) and fx.seen.units[u].team != hero.team and
          (within(fx.seen.units[u].p, hero.p, FightNear) or
          fx.isInPicture(fx.seen.units[u].p, 1, 1)):
        i.calm = min(i.calm, 0)

proc update*(i: var CoreWatch; fx: Effects; aspect: float32) =
  ## `aspect` is that of its place in the window.
  let moon = fx.seen.moon
  let ball = fx.seen.units[MoonPlace].p
  let was = i.isShown
  feelFight i, fx
  i.left -= fx.dt
  if fx.seen.me != Nobody and moon.phase == Play and moon.side != NoTeam and
      moon.hitsIn <= Soon and not moon.isHidden and
      distance(Cores[moon.side], fx.focus) > Elsewhere:
    i.left = StayFor
    if not i.isOpen or i.core != Cores[moon.side]:
      i.core = Cores[moon.side]
      i.isOpen = true
      let to = lerp(i.core, ball, 0.35)
      jump i.x, float64(to.x)
      jump i.z, float64(to.z)
  if (was and not i.isShown) or i.left <= 0: i.isOpen = false
  if i.isOpen:
    let to = lerp(i.core, ball, 0.35)
    let x = float32(i.x.follow(float64(to.x), 11, float64(fx.dt)))
    let z = float32(i.z.follow(float64(to.z), 11, float64(fx.dt)))
    let side: float32 = if fx.seen.team == 1: -1 else: 1
    i.eye = lookingAt(vec3(x, High * sin(Tilt), z + High * cos(Tilt) * side), vec3(x, 1, z), 30,
      aspect)
