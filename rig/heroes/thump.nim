## Thump: a drum with arms. The skin gives where a hand lands and rings on.

import std/math
import kit/springs
import ../../core/kinds
import ../[actor, figure, maths, model, moves, performer, pose, rigging]
import thump_figure

export ThumpShape, ThumpTemper

type
  ThumpParts* = object
    skin: Spring
    hitAt: Seconds
    loud: float32
    near: array[2, bool]         ## the hands that are at the skin
    step: array[2, float32]
    hp: float32
    birdAt, flopAt: Seconds
    jump: float32
    lift, goes: float32
    rest: Spring                 ## what is left of the flop's last leap
    press, hums, closeness: Spring

const
  SkinKick: float32 = 6.5
  SkinPace: float32 = 50.26548
  SkinDamp: float32 = 0.17
  FloatPace: float32 = 15
  SkinHeight: float32 = 0.45     # above the head joint
  SkinR: float32 = 0.95

proc initThump*(): ThumpParts =
  result = ThumpParts(hitAt: LongAgo, near: [true, true], step: [9'f32, 9], hp: -1, birdAt: LongAgo,
    flopAt: LongAgo, rest: startAt(0))

func nextWave(p: Performer): (int, float32) =
  ## Which drum beat of the tour comes next, and in how long; 0 for none.
  result = (0, 0'f32)
  if p.actor.posing != InPlay:
    let t = p.since(R) - 0.8
    if t > 0 and t < 5: result = if t < 2.2: (1, 1.6 - t) else: (2, 3.2 - t)
  else:
    for w in p.actor.waves:
      if w.n > 0 and ((p.doing == Tour2 and w.n < 2) or w.radius <= 34):
        let left = -w.radius / w.speed
        if result[0] == 0 or abs(left) < abs(result[1]): result = (w.n, left)

proc plays(p: Performer): bool =
  ## Time for a solo: it has nothing to do, and it is this seat's turn.
  let e = p.actor
  let turn = (p.t + Seconds(e.seat) * 5.3) / 17
  result = (e.act == None or e.actT > 5) and e.posing == InPlay and length(p.now.v) < 0.3 and
    e.flags * {Root, Slow, Burning, Under} == {} and
    (if p.doing == Solo: p.now.t < 4.1 else: turn - floor(turn) < 0.012 and p.t > 6)

proc thumpRule*(p: var Performer): (bool, Move) =
  ## The move, if it isn't simply what the unit does.
  let e = p.actor
  let acts = e.act != None and e.actT < e.actDur + 0.1
  if not acts and e.flags * {Air, Stun} == {} and e.at.y < 0.05:
    let (beat, left) = p.nextWave
    if beat > 0:
      for act in [(if beat > 1: Tour3 else: Tour2), Tap]:
        let model = p.puppet.model
        let hit = model.moves[act].hit
        if left < hit and left > hit - (if p.doing == act: model.moves[act].length else: 0.06'f32):
          return (true, act)
    if p.plays: return (true, Solo)
  if not acts and (p.doing in {None, Hop, Sail, Tour2, Tour3, Tap, Solo} or
      (e.act == Attack and e.at.y > 0.01)):
    result = (true, None)
  elif e.act == Attack and p.choose(BigBlow, e.values[0] > 1.5): result = (true, BigBlow)
  elif e.act == Attack and p.choose(Second, e.values[0] > 0.5): result = (true, Second)
  else: result = (false, None)

proc beaten(d: var ThumpParts; now: Seconds; much: float32) =
  ## Something hits the skin, or shakes it.
  d.skin.v -= much * SkinKick
  if much > d.loud * exp(float32(d.hitAt - now) * 3.2):
    d.hitAt = now
    d.loud = much
  if much > 0.3 and now - d.birdAt > 0.5:
    d.birdAt = now
    d.jump = min(1'f32, much)

proc skin(p: var Performer; d: var ThumpParts) =
  let e = p.actor
  if d.hp < 0: d.hp = e.hp
  let head = p.rig.place(Head).inverse
  var deep: float32 = 0
  for i in 0..<2:
    let mitt = ArmBones[i] + 4
    let at = head * p.rig.at(mitt)
    let above = at.y / e.size - SkinHeight - 0.42 * p.rig.joints[mitt].size.x
    let over = length(at.x, at.z) / e.size < SkinR
    if over and above < 0: deep = max(deep, -above)
    if over and above < 0.03 and not d.near[i]:
      let hard = p.doing == Q or (p.doing == R and p.puppet.sinceHit > -0.05)
      beaten d, p.t, (if hard: 1'f32 else: 0.5)
    d.near[i] = over and above < (if d.near[i]: 0.12'f32 else: 0.03)
  for i in 0..<2:
    let since = p.puppet.feet.each[i].since
    if since < d.step[i] - 0.05 and not p.puppet.airborne: beaten d, p.t, 0.22
    d.step[i] = since
  if e.hp < d.hp - 1: beaten d, p.t, 0.4
  d.hp = e.hp
  follow d.skin, 0, SkinPace, e.dt, SkinDamp
  let press = d.press.eased(min(0.2'f32, deep), e.dt, 0.03)
  move p.rig, Hide, vec3(0, max(-0.24'f32, min(d.skin.x, 0.1) - press) * e.size, 0)
  let since = p.since(d.hitAt)
  let hums = d.hums.eased(e.values[0] > 1.5 and p.since(Q) > 0.4, e.dt, 0.3)
  let rings = d.loud * exp(-since * 3.2)
  let near = d.closeness.eased(min(2'f32, e.values[0]), e.dt, 0.24)
  let hum = float32(p.t * 1.5 - floor(p.t * 1.5))
  p.numbers[0] = if hums > 0.02 and rings < 0.3 * hums:
      vec4(hum, 0.34 * hums, float32(p.t) * 3, near)
    else: vec4(since * 2.6, rings, since * 5, near)

proc flop(p: var Performer; d: var ThumpParts) =
  ## The belly flop goes higher than the unit does, and lands flat.
  let e = p.actor
  let hit = p.puppet.sinceHit
  let lift = if p.doing == Space and e.at.y > 0 and hit < 0:
      0.7 * pulse((p.now.t / (p.now.t - hit) - 0.3) / 0.7)
    else: 0'f32
  let change = lift - d.lift
  if abs(change) > 0.02 + 8 * e.dt:
    d.rest.x -= change
    d.rest.v += d.goes
    d.goes = 0
  elif e.dt > 0:
    d.goes = change / e.dt
  d.lift = lift
  follow d.rest, 0, FloatPace, e.dt
  if abs(lift + d.rest.x) > 0.001: whole p.rig, place(vec3(0, (lift + d.rest.x) * e.size, 0))
  if p.doing == Space and hit >= 0 and p.t - d.flopAt > 1: d.flopAt = p.t - hit
  let since = p.since(d.flopAt)
  if since < 1:
    let tall = 1 - (since / 0.055 * 0.42 * exp(1 - since / 0.055) -
      0.1 * sin(since * 14) * exp(-since * 7) * min(1'f32, since / 0.1))
    let wide = 1 / sqrt(tall)
    stretchAll p.rig, vec3(wide, tall, wide), flat(e.at) * (1 - wide)

proc thumpParts*(p: var Performer; d: var ThumpParts) =
  ## The skin, the bird on the rim, and the belly flop.
  skin p, d
  for i in 0..<2:
    # a fist on the ground stays above it
    let mitt = ArmBones[i] + 4
    let under = 0.45 * p.rig.joints[mitt].size.x - p.rig.at(mitt).y
    if under > 0:
      var at = p.rig.place(mitt)
      at.at.y += under - 0.12 * (1 - exp(-under / 0.12))
      put p.rig, mitt, at
  let long = 0.3 + 0.12 * d.jump
  let gone = min(1'f32, p.since(d.birdAt) / long)
  move p.rig, Bird, vec3(0, 4 * (0.12 + 0.2 * d.jump) * gone * (1 - gone) * p.actor.size, 0)
  flop p, d

proc thumpNumbers*(p: var Performer) =
  ## Look: 0 the skin's ring, 1 the face, 2 the gaze.
  let skin = p.numbers[0]
  plainNumbers p
  p.numbers[2] = p.numbers[1]
  p.numbers[1] = p.numbers[0]
  p.numbers[0] = skin
