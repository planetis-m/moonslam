## Dealing: the best item of each kind for a hero against these enemies, with
## some chance. An item's worth is its place in the hero's build, how well it
## fits, a lean toward its kind, and up to `Luck`.

import ../core/[chance, pools]
import ../game/[defs, state]

const
  BestOfBuild: float32 = 0.8
  LessInBuild: float32 = 0.12 ## for each place further down
  FitPart: float32 = 0.5
  Luck: float32 = 0.25

func isSturdy(role: Role): bool = role in {Tank, Bruiser, Support}

func foesOf(w: World; h: HeroId; kinds: set[HeroKind]): float32 =
  ## How many enemies are one of these.
  result = 0
  for i in 0..<MaxHeroes:
    if w.units[i].team == other(w.units[h].team) and w.heroes[i].kind in kinds: result += 1

func foesUpClose(w: World; h: HeroId): float32 =
  result = 0
  for i in 0..<MaxHeroes:
    if w.units[i].team == other(w.units[h].team) and Heroes[w.heroes[i].kind].attack.isMelee:
      result += 1

func foesWhoHeal(w: World; h: HeroId): float32 =
  result = 0
  for i in 0..<MaxHeroes:
    if w.units[i].team == other(w.units[h].team) and
        w.heroes[i].has * {Straw, Soup} != {}:
      result += 1

func fit(w: World; h: HeroId; item: ItemKind): float32 =
  ## How well it suits the hero here.
  let kind = w.heroes[h].kind
  let role = Heroes[kind].role
  let isMelee = Heroes[kind].attack.isMelee
  case item
  of LeadBoots: result = w.foesOf(h, {Thump, Digby, Newt, Mira, Khep, Moss}) * 0.36
  of Umbrella: result = w.foesOf(h, {Nox, Mira, Newt, Laika, Digby}) * 0.34
  of Cactus: result = w.foesUpClose(h) * 0.33 + (if isMelee: 0.15'f32 else: -0.2'f32)
  of Sender: result = w.foesOf(h, {Halley, Thump, Moss, Mira}) * 0.3
  of Parachute:
    result = (if isSturdy(role): 0.3'f32 else: 0.7'f32) + float32(w.heroes[h].unused) * 0.1
  of BigLunch: result = if isMelee: 0.45 else: 0
  of Soup: result = if role == Support: 0.6 else: 0.2
  of Eviction:
    result = (w.foesOf(h, {Moss}) + w.foesWhoHeal(h) * 0.6) *
      (if isMelee: 0.2'f32 else: 0.3'f32)
  of HotTrail: result = if isMelee: 0 else: 0.4
  of Piano: result = if kind in {Digby, Thump}: 0.75 else: 0
  of Cardboard: result = 0.56
  of Backfire, Superball, DoubleTap, Straw, Moonboots, Skates, Glove: result = 0

func leaning(role: Role; card: CardKind): float32 =
  case card
  of Attack: result = if isSturdy(role): 0.05 else: 0.3
  of Guard: result = if isSturdy(role): 0.3 else: 0
  of Trick: result = 0.12

func inBuild(kind: HeroKind; item: ItemKind): float32 =
  result = 0
  for i in 0..<4:
    if Heroes[kind].build[i] == item: result = BestOfBuild - float32(i) * LessInBuild

proc deal*(w: var World; h: HeroId; c: var Chance) =
  ## Fills the hero's hand, best first. Nothing for whoever has no room left.
  w.heroes[h].hand.len = 0
  if w.heroes[h].items.len == ItemSlots: return
  let kind = w.heroes[h].kind
  var best = default(array[CardKind, ItemKind])
  var worth: array[CardKind, float32] = [-1, -1, -1]
  for item in ItemKind:
    # Laika's Q is no bank shot, so the trail would do nothing.
    if item notin w.heroes[h].has and not (item == HotTrail and kind == Laika):
      let card = Items[item].card
      let score = inBuild(kind, item) + w.fit(h, item) * FitPart +
        leaning(Heroes[kind].role, card) + c.roll * Luck
      if score > worth[card]:
        worth[card] = score
        best[card] = item
  for n in 0..<HandSize:
    var next = CardKind.Attack
    for card in CardKind:
      if worth[card] > worth[next]: next = card
    if worth[next] >= 0: add w.heroes[h].hand, best[next]
    worth[next] = -2
