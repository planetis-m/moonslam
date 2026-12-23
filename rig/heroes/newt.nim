## Newt: floats, walks on the ceiling, carries an apple tree on the back, and
## has three things going round them.

import std/math
import ../../core/kinds
import ../[actor, face, figure, maths, moves, performer, pose, rigging, springs]
import newt_figure

export NewtShape, NewtTemper

type
  Pellet* = object
    ## The small planet over the open hand: the shape `heroes_newt.pellet`.
    shown*: bool
    at*, turn*: Vec3
    size*: float32

  NewtParts* = object
    up, busy: Seconds            ## when it last was on the ceiling, or did something
    born: bool
    orbit: float32
    ring: array[3, Ease]         ## the middle of what goes round
    peek: Ease                   ## the head's height, a little late
    fruit, under: Vec3
    light, over, sits, kick, hangs, grabs, ripe, loose, dizzy, out1, high, goes: Ease
    tea, sips, serves, float1, world, push, tips: Ease
    pellet*: Pellet

const
  TreeTop = Vec3(x: 0.04, y: 0.96, z: -0.4)   # from the tree's joint
  Apple: float32 = 0.165
  AppleRests: float32 = 0.203
  FallAt: float32 = 1.2
  ToHead: float32 = 0.22
  ToGround: float32 = 0.58
  Hops: float32 = 0.26
  Moons = [Pebble, Cup, Core]
  Far = [1.02'f32, 1.14, 0.96]
  High = [0.46'f32, 0.34, 0.5]
  Sizes = [2'f32, 1.9, 1.8]
  Tilt: float32 = 0.13

proc initNewt*(seed: int): NewtParts =
  result = default(NewtParts)
  result.up = LongAgo
  result.born = true
  result.orbit = wrap(float32(seed) * 2.4, Tau)

proc newtRule*(p: var Performer; d: var NewtParts): (bool, Move) =
  let e = p.actor
  let above = Hero1 in e.flags
  let busy = e.act != None and e.act != Land
  let acts = busy and e.actT < e.actDur + 0.25
  if above: d.up = p.t
  if busy or length(e.v.x, e.v.z) > 0.3 or e.at.y > 0.1 or
      e.flags * {Stun, Root, Air, Hero1} != {} or d.busy > p.t:
    d.busy = p.t
  if e.flags * {Air, Stun} != {}:
    return if e.act == Space: (true, Down) else: (false, None)
  if above and (not acts or e.act == Space): return (true, Ceiling)
  let over = p.choose(OverQ, above)
  if acts and over and e.act == Q: return (true, OverQ)
  if e.act == Attack and p.choose(DropBlow, e.values[1] > 1.5): return (true, DropBlow)
  let since = p.since(d.up)
  if e.act == Space or (not acts and e.posing == InPlay and since < 0.5):
    return (true, if since < 0.7: Down else: None)
  if not acts and p.since(R) > 2.85 and p.since(R) < 3.6: return (true, Bring)
  let idle = p.since(d.busy) - 9
  if idle > 0 and wrap(idle, 26) < 5.2 and e.posing == InPlay: return (true, Tea)
  result = (false, None)

proc palm(p: Performer): Vec3 =
  let hand = p.rig.at(HandR)
  result = hand + (p.rig.at(MittR) - hand) * 0.6

proc bonk(p: var Performer; d: var NewtParts) =
  ## Lost: an apple falls on their head and rolls away.
  let e = p.actor
  let falls = p.now.t - FallAt
  let since = falls - ToHead
  let head = p.rig.at(Head, 0, 0.42, 0.06)
  if since < 0: d.under = head
  if falls <= 0:
    d.fruit = p.rig.at(AppleA0)
  else:
    let share = min(1'f32, falls / ToHead)
    var at = d.fruit + (d.under - d.fruit) * share
    if since < 0:
      at.y = mix(d.fruit.y, d.under.y + Apple, share * share)
    else:
      let high = d.under.y + Apple - AppleRests
      let pull = (2 + high / ToGround) / ToGround
      let rolls = since - ToGround
      let far = 0.95 * min(1'f32, since / ToGround) + 0.28 * clamp(rolls / Hops, 0, 1) +
        0.12 * (1 - exp(-3 * max(0'f32, rolls - Hops)))
      at = d.under + e.face * far
      at.y = AppleRests + max(0'f32, if rolls < 0: high + 2 * since - pull * since * since
        else: 2.2 * rolls * (1 - rolls / Hops))
    p.rig.scale AppleA0, 1 + 0.3 * share
    let turn = aboutAxis(Upright.y, yawOf(e.face)) *
      aboutAxis(Upright.x, -1.2 * share - 3 * clamp(since, 0, 1.2))
    p.rig.put AppleA0, Place(axes: turn, at: at + turn.y * (Apple * 1.3))

proc apples(p: var Performer; d: var NewtParts) =
  ## Picks one from the tree and throws it.
  let e = p.actor
  let (now, hit) = (p.now.t, p.now.hit)
  let gone = e.values[2] > 0
  let throws = p.doing == Q or p.doing == OverQ
  let grabs = d.grabs.eased(throws and now > hit * 0.3 and now < hit, e.dt, 0.06)
  let ripe = d.ripe.eased(not gone and not (throws and now >= hit and now < hit + 0.5), e.dt,
    (if gone or throws: 0.05'f32 else: 1.2))
  p.rig.scale AppleE0, ripe * (1 + 1.1 * grabs)
  if grabs > 0.001:
    p.rig.put AppleE0, Place(axes: p.rig.place(AppleE0).axes, at: p.palm + vec3(0, 0.2, 0)), grabs
  # the big one hangs loose when it is ready
  let loose = d.loose.eased((if e.values[1] > 1.5: 1'f32 elif e.values[1] > 0.5: 0.3 else: 0), e.dt,
    0.5)
  if loose > 0.001:
    p.rig.scale AppleG0, 1 + 0.7 * loose
    var at = p.rig.place(AppleG0)
    at.at.y += (0.42 + 0.06 * wave(p.t, 2.3)) * loose * e.size
    p.rig.put AppleG0, at
  if p.doing == Lose: p.bonk d

proc orbit(p: var Performer; d: var NewtParts; lit: bool) =
  ## What goes round them trails behind.
  let e = p.actor
  let act = p.doing
  let now = p.now.t
  let shows = e.posing == Portrait
  let hips = p.rig.at(Hips)
  if d.born and shows: p.feels Surprised, 0.48, 9
  if d.born or length(d.ring[0].x - hips.x, d.ring[2].x - hips.z) > 5:
    d.ring = [startAt(hips.x), startAt(hips.y), startAt(hips.z)]
    d.born = false
  d.ring[0].follow hips.x, 20, e.dt
  d.ring[1].follow hips.y, 13, e.dt
  d.ring[2].follow hips.z, 20, e.dt
  d.ring[1].x = clamp(d.ring[1].x, hips.y - 0.5, hips.y + 1.6)
  let middle = vec3(d.ring[0].x, d.ring[1].x, d.ring[2].x)
  let stunned = Stun in e.flags
  let dizzy = d.dizzy.eased(stunned or (act == Lose and now > 1.3 and now < 4), e.dt, 0.35)
  let gathers = act == Q2 and now < 0.5
  let out1: float32 = if gathers: 0.42 elif act == Q2: 1.35 elif act == R and now < p.now.hit: 0.5
    elif lit: 1.45 elif act == Win: 1.2 else: 1
  let far = d.out1.eased(out1, e.dt, (if gathers: 0.35'f32 else: 0.3))
  let high = d.high.eased((if lit: 1.7'f32 else: 1), e.dt, 0.3)
  let speed: float32 = if stunned: 7 elif act == Win: 2.2 elif gathers: 4 else: 0.6
  d.orbit = wrap(d.orbit + e.dt * d.goes.eased(speed, e.dt, 0.5), 10 * Tau)
  let head = p.rig.at(Head, 0, 0.62, 0.1)
  for i in 0..<3:
    let n = float32(i)
    let angle = d.orbit + n * 2.1
    let sways = 0.05 * wave(p.t, 1.3, n * 2) + Tilt * wave(p.t, -0.2, angle)
    var at = middle + (heading(angle) * (Far[i] * far) + vec3(0, High[i] * high + sways, 0)) *
      e.size
    if dizzy > 0.001:
      let round = d.orbit + n * 2.094
      let there = head + heading(round) * (0.6 * e.size) + vec3(0, 0.05 * sin(round * 2), 0)
      at += (there - at) * dizzy
    template turning(pace: float32): float32 = float32(p.t * pace)
    let turn = if i == 1: turnXYZ(0.14 * wave(p.t, 1.1), angle + 1.2,
      0.14 * wave(p.t, 0.9, Tau / 4))
      else: turnXYZ(turning(0.5 + 0.2 * n), turning(0.7), n)
    p.rig.scale Moons[i], (if shows: 0'f32 else: Sizes[i])
    p.rig.put Moons[i], Place(axes: turn.axes, at: at)
  # the free hand holds the cup while the other one strikes, and in a landing
  let holds = act in {Attack, Land, Fall}
  let serves = d.serves.eased(holds, e.dt, (if holds: 0.15'f32 else: 0.7))
  if serves > 0.001:
    p.rig.put Cup, Place(axes: aboutAxis(Upright.y, yawOf(e.face)),
      at: p.rig.at(MittL, 0, -0.12, 0) + vec3(0, 0.1 * e.size, 0)), serves
  let tea = d.tea.eased(act == Tea and now > 0.55 and now < 4.5, e.dt, 0.45)
  if tea > 0.001:
    let sips = d.sips.eased(now > 1.8 and now < 3, e.dt, 0.5)
    p.rig.put Cup, Place(axes: aboutAxis(Upright.y, yawOf(e.face)) *
      aboutAxis(Upright.x, -0.75 * sips), at: p.palm + vec3(0, 0.1 * e.size, 0)), tea

proc holdsWorld(p: var Performer; d: var NewtParts) =
  ## The pellet over the open palm.
  let e = p.actor
  let act = p.doing
  let open = -p.rig.place(MittR).axes.z.y
  let still = act == PoseStill
  let holds = e.posing != Portrait and e.flags * {Stun, Hero1} == {} and e.where == Ground and
    act notin {Q, R, Tea, Lose, DropBlow} and open > 0.12 and
    not (act == Attack and p.now.t >= p.now.hit)
  let size = d.world.eased((if not holds: 0'f32 elif still: 0.85 else: 0.42), e.dt,
    (if holds: 0.4'f32 else: 0.07))
  d.pellet.shown = size > 0.01
  if d.pellet.shown:
    let push = d.push.eased(act == Attack and p.now.t < p.now.hit, e.dt, 0.1)
    let tips = d.tips.eased((if still: 0.46'f32 else: 0), e.dt, 0.5)
    let off = vec3(-e.face.z, 0, e.face.x) * tips + e.face * (0.3 * push) +
      vec3(0, (0.12 + 0.42 * size + 0.03 * wave(p.t, 2.1)) * (1 - push), 0)
    d.pellet = Pellet(shown: true, at: p.palm + off * e.size,
      turn: vec3(0.5, float32(p.t * 1.6), 0.35), size: size * e.size)

proc newtParts*(p: var Performer; d: var NewtParts) =
  let e = p.actor
  let act = p.doing
  let (now, hit) = (p.now.t, p.now.hit)
  let since = p.since(R)
  let above = Hero1 in e.flags
  let light = d.light.eased(since < 3.1 and since > 0.2 and e.where == Ground, e.dt, 0.5)
  # the tree stays off the ground
  var top = p.rig.at(Tree, TreeTop)
  let under = 0.55 * e.size + e.at.y - top.y
  if under > 0:
    top.y += under * under / (under + 0.12)
    p.rig.aim Tree, top, unit(TreeTop)
  let over = d.over.eased(above and e.values[0] < 0.74, e.dt, 0.35)
  let way = 1 - 2 * over
  let sits = if act == Win: 0.9 + 0.1 * wave(p.t, 1.9)
    elif act == PoseStill: 0.05 + 0.035 * wave(p.t, 1.5)
    else: 0'f32
  p.rig.move Hips, vec3(0, 0.34 * light + d.sits.eased(sits, e.dt, 0.5) +
    0.12 * way * d.kick.eased(act == Attack and now > hit and now < hit + 0.2, e.dt, 0.22) +
    0.34 * way * d.hangs.eased(act == DropBlow and now > hit + 0.08 and now < hit + 0.34, e.dt,
    0.21), 0)
  p.apples d
  p.orbit d, light > 0.5
  # the glasses lift when the head drops
  let y = p.rig.at(Head).y
  if abs(d.peek.x - y) > 3: d.peek = startAt(y)
  d.peek.follow y, 26, e.dt
  let drop = max(0'f32, d.peek.x - y)
  let lift = min(0.2'f32, drop * drop * 1.7 / (drop + 0.05)) +
    d.float1.eased((if above: 0.15'f32 elif light > 0.5: 0.12 else: 0), e.dt, 0.4)
  p.rig.move Glasses, vec3(0, lift + 0.008 * wave(p.t, 1.7), 0.25 * lift)
  p.holdsWorld d
  if over > 5e-4: p.rig.whole p.tip(180 * over, 0, 1.1 - (p.shift.y - e.at.y))
