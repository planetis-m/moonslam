## Compiles all shaders of the game to SPIR-V, into `gfx/shaders/spv`, turns that into
## Metal's language for macOS, into `gfx/shaders/msl`, and removes what no source makes
## any more. Needs `glslang` and `spirv-cross` on PATH; most systems have packages of
## those names. Run it from the repository's root after a change to a
## shader or to `gfx/families`.
##
## What there is to compile:
## - `*.vert.glsl` and `*.frag.glsl` in `gfx/shaders`, see `variantsOf`
## - those in `picture/shaders`, one shader each: the effects
## - `gfx/shaders/looks`: materials, see `Look`
## `gfx/shaders/parts` holds what they share. `#include "<part>.glsl"` takes a
## part in once, however often it is asked for. The tool adds the version, and
## VERT or FRAG.

import std/[cpuinfo, dirs, files, json, os, osproc, parseutils, paths, streams, strutils, syncio]
import ../gfx/families

const
  Sources = path"gfx/shaders"
  Effects = path"picture/shaders"
  Target = path"gfx/shaders/spv"
  MetalTarget = path"gfx/shaders/msl"
  WordChars = {'a'..'z', 'A'..'Z', '0'..'9', '_'}
  GlslTypes = ["void", "float", "int", "bool", "vec2", "vec3", "vec4", "ivec2", "ivec3",
    "ivec4", "uvec2", "uvec3", "uvec4", "mat2", "mat3", "mat4"]

type
  Look = object
    ## A file in `looks` is up to eight sections, each after a line such as
    ## `//// detail`. "both heads" goes before the other two heads. A look gets
    ## fragment shaders of its own if it has a head, detail or own, and vertex
    ## shaders if it moves the vertices. Words in its comments leave out what it
    ## never needs:
    ##   SKINNED  only for shapes with bones
    ##   CHEAP    for crowds, lit per figure
    ##   PENLESS  no contour lines
    ##   PLAIN    never outlined, never fades; it can be painted in
    name, text: string
    vertexHead, before, move: string ## `before` comes before the bones
    head, detail: string
    own: string               ## replaces how the surface is lit

  Job = object
    name, stage: string       ## the name without `.spv`
    source: string

func has(jobs: seq[Job]; name: string): bool =
  result = false
  for job in jobs:
    if job.name == name: return true

func has(look: Look; word: string): bool = look.text.contains(word)

func variantsOf(name: string): seq[string] =
  ## Each is a list of defines; "" is the plain one.
  case name
  of "body.vert": @["", "SKIN", "CHEAP"]
  of "body.frag": @["CHEAP"]
  of "depth.vert": @["", "SKIN", "EYE", "SKIN EYE"]
  of "who.vert": @["", "SKIN"]
  of "tiles.frag": @["", "SPREAD"]
  of "present.frag": @["", "COPY", "SHRINK"]
  else: @[""]

# -----------------------------------------------------------------------------
# Sources

proc expand(text: string; seen: var seq[string]; file: string): string {.raises.} =
  ## The text with its parts in place of the includes; `seen` are those it has.
  const Include = "#include \""
  result = ""
  var isFirst = true
  for line in text.splitLines:
    if not isFirst: add result, '\n'
    isFirst = false
    if line.startsWith(Include) and line.endsWith('"'):
      let name = line.substr(Include.len, line.len - 2)
      if name notin seen:
        add seen, name
        let part = Sources / path("parts/" & name)
        if not fileExists(part): quit file & ": there is no part " & name
        add result, expand(readFile(part), seen, name)
    else: add result, line

proc partsOf(file: string): seq[string] {.raises.} =
  result = @[]
  discard expand(readFile(Sources / path(file)), result, file)

proc readLook(name: string): Look {.raises.} =
  const Mark = "//// "
  let file = Sources / path("looks/" & name & ".glsl")
  if not fileExists(file): quit "families.nim: there is no look " & name
  result = Look(name: name, text: readFile(file))
  var both, section = ""
  for line in result.text.splitLines:
    if line.startsWith(Mark): section = line.substr(Mark.len)
    else:
      case section
      of "": discard          # what it says about itself
      of "both heads": add both, line & "\n"
      of "vertex head": add result.vertexHead, line & "\n"
      of "before": add result.before, line & "\n"
      of "move": add result.move, line & "\n"
      of "head": add result.head, line & "\n"
      of "detail": add result.detail, line & "\n"
      of "own": add result.own, line & "\n"
      else: quit $file & ": there is no section " & section
  result.vertexHead = both & result.vertexHead
  result.head = both & result.head

# -----------------------------------------------------------------------------
# Families: many looks in one shader

func namesIn(head: string): seq[string] =
  ## What it defines outside of braces: functions, variables and structs.
  result = @[]
  var depth, i = 0
  var isStart = true          # a declaration can begin here
  var isTyped = false         # the word before was the type of one
  var isStruct = false
  while i < head.len:
    if head[i] in WordChars:
      let first = i
      i += skipWhile(head, WordChars, i)
      if depth > 0: continue
      let word = head.substr(first, i - 1)
      let next = i + skipWhitespace(head, i)
      let isNew = isStruct or
        isTyped and next < head.len and head[next] in {'(', '=', ';', '['}
      if isNew and word notin result: add result, word
      isStruct = word == "struct"
      isTyped = isStart and word in GlslTypes
      isStart = isStart and word == "const"
    else:
      case head[i]
      of '{': inc depth
      of '}': dec depth
      else: discard
      if head[i] in {'\n', ';', '}'}: isStart = true
      elif head[i] notin Whitespace: isStart = false
      if head[i] notin Whitespace:
        isTyped = false
        isStruct = false
      inc i

func renamed(code: string; names: seq[string]; ending: string): string =
  result = ""
  var i = 0
  while i < code.len:
    let first = i
    i += skipWhile(code, WordChars, i)
    if i > first:
      let word = code.substr(first, i - 1)
      add result, word
      # After a dot it is a field.
      if word in names and (first == 0 or code[first - 1] != '.'): add result, ending
    else:
      add result, code[i]
      inc i

func undone(code: string): string =
  ## Takes back its macros.
  result = ""
  for line in code.splitLines:
    let text = line.strip
    if text.startsWith("#define "):
      add result, "#undef " & parseIdent(text, "#define ".len) & "\n"

proc joinLooks(name: string; members: openArray[string]; base: seq[string]): Look {.raises.} =
  ## One look with the code of many; `uKind` picks its colours. What each defines
  ## gets its number, so that names don't clash.
  result = Look(name: name)
  var cases = ""
  for i, member in members.pairs:
    if member != "plain":
      let look = readLook(member)
      if look.own.len > 0: quit member & " can't be in a family, it lights itself"
      var seen = base
      let head = expand(look.head, seen, member)
      let names = namesIn(head)
      let ending = "N" & $i
      add result.head, renamed(head, names, ending) & "\nvoid detail" & $i &
        "(inout Surf s, int m, int id) {\n" & renamed(look.detail, names, ending) & "\n}\n" &
        undone(head & look.detail)
      add cases, "case " & $i & ": detail" & $i & "(s, m, id); break;\n"
  result.detail = "switch (int(uKind + .5)) {\n" & cases & "default: break; }"

proc joinMovers(name: string; members: openArray[string]; base: seq[string];
    forLines: bool): Look {.raises.} =
  ## The same for how they move; `uMover` picks.
  const At = "(inout vec3 p, inout vec3 n, inout vec3 g"
  const Pick = "switch (int(uMover + .5)) {\n"
  result = Look(name: name, before: Pick, move: Pick)
  for i, member in members.pairs:
    if member != "still":
      let look = readLook(member)
      if not (forLines and look.has("PENLESS")):
        var seen = base
        let head = expand(look.vertexHead, seen, member)
        let names = namesIn(head)
        let ending = "N" & $i
        add result.vertexHead, renamed(head, names, ending) & "\nvoid before" & $i & At &
          ", int part) {\n" & renamed(look.before, names, ending) & "\n}\nvoid move" & $i & At &
          ") {\n" & renamed(look.move, names, ending) & "\n}\n" &
          undone(head & look.before & look.move)
        add result.before, "case " & $i & ": before" & $i & "(p, n, g, part); break;\n"
        add result.move, "case " & $i & ": move" & $i & "(p, n, g); break;\n"
  add result.before, "default: break; }"
  add result.move, "default: break; }"

# -----------------------------------------------------------------------------
# What to compile

proc plan(jobs: var seq[Job]; name: string; variant = ""; look = Look();
    folder = Sources) {.raises.} =
  ## `name` is a file without `.glsl`, such as "body.vert"; the result is called
  ## body[.<look>][.<define>].vert.
  let dot = name.rfind('.')
  let stage = name.substr(dot + 1)
  var made = name.substr(0, dot - 1)
  if look.name.len > 0: add made, "." & look.name
  var source = "#version 450\n#define " & stage.toUpperAscii & "\n"
  for word in variant.splitWhitespace:
    add made, "." & word.toLowerAscii
    add source, "#define " & word & "\n"
  add made, "." & stage
  if jobs.has(made): quit made & " is made twice"
  var seen: seq[string] = @[]
  let text = expand(readFile(folder / path(name & ".glsl")), seen, name)
  let head = expand((if stage == "vert": look.vertexHead else: look.head), seen, look.name)
  let own =
    if look.own.len > 0: look.own
    elif variant.contains("CHEAP"): "col = mix(easy(s), s.lit, s.glow);"
    else: "col = press(s);"
  add source, text.multiReplace([
    ("@HEAD", head),
    ("@BEFORE", look.before),
    ("@MOVE", look.move),
    ("@LOOKHEAD", head),
    ("@DETAIL", look.detail),
    ("@OWN", own)])
  add jobs, Job(name: made, stage: stage, source: source)

proc shadersIn(folder: Path): seq[string] {.raises.} =
  result = @[]
  for _, file in walkDir(folder, relative = true, checkDir = true):
    let name = $file
    if name.endsWith(".vert.glsl") or name.endsWith(".frag.glsl"):
      add result, name.substr(0, name.len - ".glsl".len - 1)

proc planLook(jobs: var seq[Job]; look: Look) {.raises.} =
  let isPlain = look.has("PLAIN")
  let skin = if look.has("SKINNED"): "SKIN " else: ""
  let isInFamily = look.name in Worn or look.name in Small or look.name in Grown
  if not isInFamily and (look.head.len > 0 or look.detail.len > 0 or look.own.len > 0):
    plan jobs, "body.frag",
      (if look.has("CHEAP"): "CHEAP" elif isPlain: "" else: "GHOST"), look
  let moves = look.move.len > 0 or look.before.len > 0
  if moves and look.name notin Moving and look.name notin Clothing:
    plan jobs, "body.vert", skin & (if look.has("CHEAP"): "CHEAP" else: ""), look
    plan jobs, "depth.vert", skin, look
    if not isPlain:
      plan jobs, "depth.vert", skin & "EYE", look
      plan jobs, "who.vert", skin, look
    # Pen lines follow only the bones of what moves after them.
    if not look.has("PENLESS") and (look.before.len > 0 or skin.len == 0):
      plan jobs, "line.vert", "", look

proc planMovers(jobs: var seq[Job]; name: string; members: openArray[string]; skin: string;
    base: seq[string]) {.raises.} =
  let look = joinMovers(name, members, base, forLines = false)
  plan jobs, "body.vert", skin, look
  plan jobs, "depth.vert", skin, look
  plan jobs, "depth.vert", skin & " EYE", look
  plan jobs, "who.vert", skin, look
  plan jobs, "line.vert", "", joinMovers(name, members, base, forLines = true)

proc planAll(): seq[Job] {.raises.} =
  result = @[]
  for name in shadersIn(Sources):
    for variant in variantsOf(name): plan result, name, variant
  for name in shadersIn(Effects): plan result, name, folder = Effects
  for _, file in walkDir(Sources / path"looks", relative = true, checkDir = true):
    planLook result, readLook($file.changeFileExt(""))
  let surface = partsOf("body.frag.glsl")
  plan result, "body.frag", "GHOST", joinLooks("worn", Worn, surface)
  plan result, "body.frag", "GHOST", joinLooks("small", Small, surface)
  plan result, "body.frag", "GHOST", joinLooks("grown", Grown, surface)
  let vertex = partsOf("body.vert.glsl")
  planMovers result, "moving", Moving, "", vertex
  planMovers result, "clothing", Clothing, "SKIN", vertex

# -----------------------------------------------------------------------------
# Compiling

proc start(job: Job): Process {.raises.} =
  result = startProcess("glslang", args = ["-V", "-g0", "--target-env", "vulkan1.0",
    "--stdin", "-S", job.stage, "-o", $(Target / path(job.name & ".spv"))],
    options = {poUsePath, poStdErrToStdOut})
  let input = inputStream(result)
  write input, job.source
  close input

proc complain(job: Job; said: seq[string]) =
  ## Shows the lines that are wrong; their numbers are of the text put together.
  const Mark = "ERROR: stdin:"
  echo job.name, ":"
  let lines = job.source.splitLines
  for text in said:
    var line = 0
    if text.startsWith(Mark) and parseInt(text, line, Mark.len) > 0 and line in 1..lines.len:
      echo "  ", text.substr(Mark.len), " in: ", lines[line - 1].strip
    elif text.startsWith("ERROR: "): echo "  ", text

proc compile(jobs: seq[Job]): int {.raises.} =
  ## As many at once as there are processors; how many failed.
  result = 0
  let many = max(1, countProcessors())
  for first in countup(0, jobs.len - 1, many):
    var running: seq[Process] = @[]
    for i in first ..< min(first + many, jobs.len): add running, start(jobs[i])
    for i, p in running.pairs:
      let (said, _) = readLines(p)
      if waitForExit(p) != 0:
        complain jobs[first + i], said
        inc result
      close p

# -----------------------------------------------------------------------------
# Metal

proc run(args: openArray[string]): string {.raises.} =
  let p = startProcess("spirv-cross", args = args, options = {poUsePath, poStdErrToStdOut})
  let (said, _) = readLines(p)
  result = said.join("\n")
  if waitForExit(p) != 0: quit "spirv-cross " & args.join(" ") & ":\n" & result
  close p

proc bindingsOf(tree: var JsonTree; kind: string): seq[(int, int)] =
  ## The set and binding of each resource of a kind.
  result = @[]
  for name, list in tree.root.pairs:
    if name == kind:
      for resource in list.items:
        var at = (0, 0)
        for key, value in resource.pairs:
          if key == "set": at[0] = int(getInt(value))
          elif key == "binding": at[1] = int(getInt(value))
        add result, at

proc translate(job: Job) {.raises.} =
  ## Metal has no sets, but one row of buffers and one of textures. SDL wants the
  ## uniforms first among the buffers, then the storage buffers, which SPIR-V counts
  ## on from the textures.
  let file = $(Target / path(job.name & ".spv"))
  var tree = parseJson(run([file, "--reflect"]))
  let uniforms = bindingsOf(tree, "ubos")
  let textures = bindingsOf(tree, "textures")
  var args = @[file, "--msl", "--msl-version", "20100", "--output",
    $(MetalTarget / path(job.name & ".msl"))]
  proc place(args: var seq[string]; at: (int, int); buffer, texture: int) =
    add args, "--msl-resource-binding"
    for n in [at[0], at[1], buffer, texture, texture]: add args, $n
  for at in uniforms: place args, at, at[1], 0
  for at in textures: place args, at, 0, at[1]
  for at in bindingsOf(tree, "ssbos"):
    place args, at, uniforms.len + at[1] - textures.len, 0
  discard run(args)

proc main() {.raises.} =
  for tool in ["glslang", "spirv-cross"]:
    if findExe(tool).len == 0:
      quit "bake_shaders needs " & tool & " on PATH; most systems have a package of that name"
  let jobs = planAll()
  let failed = compile(jobs)
  for _, file in walkDir(Target):
    if not jobs.has($file.splitFile.name): removeFile file
  if failed > 0: quit $failed & " of " & $jobs.len & " shaders failed"
  createDir MetalTarget
  for job in jobs: translate job
  for _, file in walkDir(MetalTarget):
    if not jobs.has($file.splitFile.name): removeFile file

try: main()
except ErrorCode as e: quit "bake_shaders: " & $e
