## Looks that share one shader, which picks by number, so that the game starts
## sooner: each pair of a vertex and a fragment shader takes the driver up to a
## second on a computer's first run. `tools/bake_shaders` joins them.

const
  # Fragment shaders, of things that cover few pixels.
  Worn* = ["worn_moonboots", "worn_skates", "worn_glove", "worn_soup",
    "worn_cardboard", "worn_backfire", "worn_superball", "worn_hottrail",
    "worn_piano", "worn_doubletap", "worn_eviction", "worn_straw",
    "worn_parachute", "worn_sender", "worn_cactus", "worn_leadboots",
    "worn_biglunch"]
  Small* = ["plain", "acorn", "ball", "bird", "boot", "crescent", "digbypit",
    "dish", "flame", "laikapaw", "lump", "mirapit", "mirarim", "newtpit",
    "petal", "rubble", "sewn", "shard", "shine"]
  Grown* = ["apple", "bit", "bramble", "flower", "gong", "hedge", "life",
    "mound", "oak", "scarf", "seed", "works"]
  # Vertex shaders: what moves without bones, and what is worn.
  Moving* = ["still", "bird", "bramble", "canopy", "floorturn", "flower",
    "gong", "hedge", "life", "mound", "oak", "petal", "scarf", "seed"]
  Clothing* = ["worn", "worn_cactus", "worn_doubletap", "worn_hottrail",
    "worn_leadboots", "worn_parachute"]

func familyOf*(shader: string): (string, int) =
  ## The fragment shader of a look, and its number there.
  let name = if shader.len == 0: "plain" else: shader
  result = (shader, 0)
  for i, x in Worn:
    if x == name: result = ("worn", i)
  for i, x in Small:
    if x == name: result = ("small", i)
  for i, x in Grown:
    if x == name: result = ("grown", i)

func isFamily*(name: string): bool = name in ["worn", "small", "grown"]

func moverOf*(name: string): (string, int) =
  ## The vertex shader of what moves so, and its number there.
  result = (name, 0)
  for i, x in Moving:
    if x == name: result = ("moving", i)
  for i, x in Clothing:
    if x == name: result = ("clothing", i)
