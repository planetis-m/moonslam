## Draws the frame: shadow maps, figures with their ink and outlines, the sky,
## effects, what stands behind walls, and the HUD.
##
## Shapes and paints stay on the GPU. Each frame only sends one small record
## per figure, the bones, and the effects. Figures that share a shape and a
## look are drawn together; what a view can't see is left out of its list.

import std/[colors, math, paths, tables]
import kit/[errors, geometry, gpu, sdl]
import ../core/points
import camera, device, families, lighting, palette, pipelines, placing, shapes

const Dry* = Vec4(x: 0, y: 99, z: 0, w: 0)  ## `Figure.wet` of what is painted

type
  ShapeId* = distinct int
  LookId* = distinct int
  PictureId* = distinct int
  EffectId* = distinct int

  Tones* = object
    ## An ink: its colour in light and in shade.
    light*, shade*: Color

  Pen* = object
    ## The contour lines drawn over a figure.
    width*: float32 = 1.05
    outward*: float32 = 0.35   ## how far outside the edge they sit
    thin*: float32 = 0.42      ## their width in light
    pull*: float32 = 0         ## metres towards the eye
    dark*: Color = Color(0x2A0F3AFF)
    light*: Color = Color(0x4A1C3CFF)

  Look* = object
    ## A material: inks, and optionally a shader from `shaders/looks`.
    shader*: string       ## "" for the plain look
    moves*: bool          ## the shader also moves vertices
    mover*: string        ## moves them with this look's shader instead; for
                          ## shapes with bones
    inks*: seq[Tones]     ## by the shape's ink numbers
    sides*: seq[int]      ## the ink that takes the team's colour, and perhaps
                          ## one that takes its dark tone
    lift*: float32        ## 1 keeps figures readable at night
    calm*, glow*: float32
    rays*: bool           ## ground: light is hatched outwards from its source
    twoSided*: bool
    opens*: bool          ## the floor: left out where `openFloor` says so
    reach*: float32       ## metres that bones move parts away from the middle
    plain*: bool          ## never outlined and never fades: its shader has
                          ## no variants for that
    cheap*: bool          ## for crowds: one light and shadow test per figure
    cheapHeight*: float32 = 1
    hasPen*: bool = true
    pen*: Pen

  Clear* {.pure.} = enum
    ## What must not cast a shadow in its own light.
    Nothing, Moon, Lamp

  Fade* {.pure.} = enum
    Gone     ## vanishes
    Sketch   ## to pen strokes
    Hidden   ## to strokes that show in passing bands
    Glass

  Figure* = object
    ## One thing to draw this frame.
    shape*: ShapeId
    look*: LookId
    place*: Mat4 = Mat4Identity
    team*: Color
    outline*: bool          ## a line in the team's colour, and a silhouette
                            ## behind walls
    edge*: Color            ## the outline's colour; without one, the team's
    yours*: bool            ## the player's own figure
    group*: int             ## figures with the same number, but 0, are parts of
                            ## one: a single line goes around them
    shadow*: bool = true
    clear*: Clear
    flash*: float32         ## 0..1 when hit
    shine*: float32         ## light of its own, for the moon
    drawn*: float32 = 1     ## how much of the ink is on the paper
    fade*: Fade
    faded*: float32         ## 0 solid to 1
    wet*: Vec4 = Dry
      ## Paints it in. x: how strong its lines
      ## are on the bare paper, or below 0 to start from its flat colours; y:
      ## how far the paint got, -9 none, in screen heights; z, w: from where,
      ## up from the bottom left.

  Blocker* = object
    ## Something tall that hides figures: a thick segment.
    a*, b*: Point
    radius*, height*: float64
    group*: int   ## the figure it is, if it is one
    soft*: bool   ## something small, like a crab: behind nothing else, others
                  ## than you show in full instead of as silhouettes

  EffectLayer* {.pure.} = enum
    Ground   ## on the floor, under figures' outlines
    Air      ## over figures, behind what is nearer
    Top      ## over everything in the scene

  Corner* = object
    ## A second view of the same frame, laid over a part of the picture.
    eye*: Eye          ## its aspect is taken from the box
    box*: Rect         ## in points; empty for none

  Part* {.pure.} = enum
    ## What `skip` leaves out, to see what it costs.
    Sun, Lamps, Bodies, Alone, Lines, Sky

  Stretch* {.pure.} = enum
    ## The frame in pieces that the card can be timed on.
    Upload, SunShadow, LampShadows, Main, Inset, Final

  Counts* = object
    ## What the last frame took.
    figures*, drawCalls*, triangles*, strokes*, shadowTriangles*: int

  InstanceData = object
    ## Mirrors `Instance` in shaders/parts/instance.glsl.
    place: array[3, Vec4]
    material, state, ghost, rows, line, inkDark, inkLit, nib, wet: Vec4
    stop, stopSize: array[3, Vec4]

  GpuShape = object
    skinned: bool
    bones: int
    vertices, skinning, triangles, hull: GpuBuffer
    points, strokes, hullStrokes: GpuBuffer
    triangleCount, hullCount, strokeCount, hullStrokeCount: int
    center: Vec3
    radius: float32

  PipeKind {.pure.} = enum
    ## One way of drawing shapes; see `pipelineLook`.
    Solid, Cheap,
    Veil,          ## the depth of what fades
    Shadow, Line,
    Who            ## for `lines.frag`: which figure is where

  GpuLook = object
    look: Look
    kind, mover: float32  ## its numbers in families.nim
    wet: Vec4             ## how far all its figures are painted
    drawn: float32        ## and drawn
    shared: seq[Vec4]     ## numbers that every figure of the look reads
    firstShared: int      ## where they are in this frame's rows
    firstFixed: int       ## where its lasting numbers are among the paints
    pipes: array[PipeKind, array[bool, PipelineId]]  ## stiff, skinned

  Seen = object
    ## What the processor remembers of a figure.
    shape, look: int
    at: Vec3
    radius, reach: float32
    shadow, outline, yours: bool
    ghost: bool
    clear: Clear
    mark, group: int
    hidden: bool        ## behind a wall
    bare: bool          ## behind nothing but soft ones
    small: bool         ## so few pixels high that its hull does
    coarse: bool        ## so small that its hull's lines do

  Rims {.pure.} = enum
    ## What `lines.frag` draws at a time.
    Seen, Behind, Front

  Outline = object
    ## The part of the screen that some outlines can reach.
    reach: int          ## how far a line gets, in pixels
    low, high: Vec2     ## in clip space

  Batch = object
    shape, look: int
    members: seq[int]

  Run = object
    first, count: int
    coarse: bool        ## all are so small that their hull's lines do

  View {.pure.} = enum
    Eye, Inset, Sun, Moonlamp, Lamp1, Lamp2

  Fit {.pure.} = enum
    ## How the picture gets to the window.
    Copy, Shrink, Enlarge

  Effect = object
    vertex, fragment: string
    pipe: PipelineId
    rows: int

  EffectRun = object
    effect, first, count: int

  EffectList = object
    rows: seq[Vec4]
    runs: seq[EffectRun]
    stream: Stream

  Target = object
    ## The picture before it is fitted to the window.
    color, resolved, depth: Canvas

  Figures = object
    ## Who is where on the screen: `who.frag` writes it.
    who, depth: Canvas
    tiles, spread: Canvas  ## see `tiles.frag`

  WindowUniform = object
    hole, wide: Vec4

  Renderer* = object
    device: GpuDevice
    ownsDevice: bool
    window: nil ptr SDL_Window
    folder: Path
    frame: Canvas              ## stands in for a window
    frameFormat, depthFormat: SDL_GPUTextureFormat
    target: Target
    inset: Target              ## for `Corner`; as large as it has ever been
    figures: Figures
    sunMap, lampMap: Canvas
    sampler: GpuSampler
    corners, strokeQuads: GpuBuffer
    strokeRoom: int
    shapes: seq[GpuShape]
    looks: seq[GpuLook]
    pictures: seq[GpuTexture]
    paints: seq[Vec4]
    paintOf: Table[(int, uint32), int]
    paintsSent: int
    instances: seq[InstanceData]
    seen: seq[Seen]
    rows: seq[Vec4]
    visible: seq[uint32]
    batches: seq[Batch]
    batchOf: Table[(int, int), int]
    runs: array[View, seq[Run]]
    single: seq[int]           ## outlined and fading figures, drawn alone
    singleSlots: array[View, seq[int]]
    instanceStream, rowStream, paintStream, visibleStream: Stream
    effects: seq[Effect]
    effectLists: array[EffectLayer, EffectList]
    hudRows: seq[Vec4]
    outlined*: seq[Vec2]   ## for `addShape`: the points of one shape
    hudRuns: seq[HudRun]
    edges: seq[Vec4]           ## of the HUD's free shapes, in pixels
    hudStream, edgeStream: Stream
    openings: seq[Vec4]        ## triangles of floor to leave out
    openStream: Stream
    outlineRows: seq[Vec4]     ## `Outline`s
    outlineStream: Stream
    outlines: array[bool, array[Rims, Outline]]  ## of a corner, of the eye
    skyWet: Vec4
    pipelines*: Pipelines
    skyPipe, windowPipe, hudPipe, openPipe: PipelineId
    tilePipe, spreadPipe, rimPipe, behindPipe: PipelineId
    fitPipes: array[Fit, PipelineId]
    nextMark: int
    groups: seq[(int, int)]    ## each group's mark in this frame
    hole: Vec4
    holeWide: Vec4
    lighting*: Lighting
    walls*: seq[Blocker]       ## set once the arena is known
    passing: seq[Blocker]      ## this frame's; see `hide`
    stops, others: seq[Blocker] ## for `findHidden`
    used, marks: seq[int]
    shadowSize*: int = 3072    ## 2048 to 4096
    sharpness*: float32 = 1    ## pixels drawn per pixel of the window
    pixelsPerPoint*: float32 = 1
    counts*: Counts
    skip*: set[Part]           ## for `tools/bench`
    timed*: bool               ## sends each stretch by itself and waits for it;
                               ## without a window only
    spent*: array[Stretch, float64]  ## milliseconds of the last timed frame
    began: uint64

  HudRun* = object
    ## Boxes that share a picture and a clip rectangle.
    picture*: PictureId
    clip*: Rect          ## in points; empty for none
    first*, count*: int

const
  SceneFormat = SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM
  ShadowFormat = SDL_GPU_TEXTUREFORMAT_D32_FLOAT
  Samples = SDL_GPU_SAMPLECOUNT_2
  FigureMark = 1'u8
  OpenMark = 128'u8       # the stencil's value where the floor is left out
  TileSize = 8            # pixels; tiles.frag and lines.frag know it too
  FrontDepth = 0.02'f32   # what shows through walls gets depths below this;
                          # who.frag and lines.frag know it too
  MoonRadius = 2.8
  Teams = [Color(0), Color(0x4FD8FFFF), Color(0xFF5A4EFF'u32), Color(0xD9DCF2FF'u32),
    Color(0xC9BFD6FF'u32)]  ## what a figure's `team` usually is
  SmallRadius = 32'f32    # pixels; figures below it are drawn with their hull
  LeastPixels = 1.5'f32   # a triangle; the pen follows the hull of shapes
                          # with more. Not their bodies: hulls mix inks
  OpenRows = 2            # vec4s of a triangle of open floor
  OutlineRows = 2         # vec4s of an `Outline`
  OutlineKinds = 3        # as many as `Rims`
  HudRows = 7            ## vec4s of a HUD box
  Painted = SDL_GPU_TEXTUREUSAGE_COLOR_TARGET or SDL_GPU_TEXTUREUSAGE_SAMPLER
  ShadowUse = SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET or SDL_GPU_TEXTUREUSAGE_SAMPLER

func `==`*(a, b: PictureId): bool {.borrow.}

proc `=copy`*(dest: var Renderer; src: Renderer) {.error.}

func howMoves(look: Look): string =
  if len(look.mover) > 0: look.mover
  elif look.moves: look.shader
  else: ""

func kind(look: Look): PipeKind = (if look.cheap: Cheap else: Solid)

# -----------------------------------------------------------------------------
# Pipelines

proc pipelineLook(r: Renderer; look: Look; kind: PipeKind; skinned: bool):
    PipelineLook =
  ## The state each way of drawing needs.
  let mine = if len(look.shader) > 0: "." & look.shader else: ""
  let (family, _) = familyOf(look.shader)
  # What can fade always uses the shader that can, and blends, so that there
  # is one pipeline to open.
  let fades = not look.cheap and (family.isFamily or not look.plain)
  let own =
    if look.cheap: mine
    elif fades: "." & family & ".ghost"
    else: "." & family
  let moved =
    if len(look.howMoves) > 0: "." & moverOf(look.howMoves)[0]
    elif not skinned and not look.cheap and
        (family.isFamily or family == "floor"): ".moving"
    else: ""
  let skin = if skinned: ".skin" else: ""
  func shader(file: string; samplers, buffers, uniforms: int): ShaderUse =
    ShaderUse(file: file, samplers: samplers, buffers: buffers,
      uniforms: uniforms)
  result = PipelineLook(colorFormat: SceneFormat, depthFormat: r.depthFormat,
    samples: Samples, input: if skinned: Skinned else: Stiff)
  let cull = not look.twoSided
  case kind
  of Solid, Cheap:
    result.vertex = shader("body" & moved & skin & ".vert", 0, 4, 1)
    result.fragment = shader("body" & own & ".frag", 2, 3, 1)
    result.cullBack = cull
    result.writesDepth = true
    if kind == Cheap:
      result.vertex = shader("body" & moved & ".cheap.vert", 1, 4, 1)
      result.fragment = shader("body" & own & ".cheap.frag", 2, 3, 1)
    else:
      # Not where the floor is left out, see `drawOpenFloor`.
      result.stencil = Stencil(test: SDL_GPU_COMPAREOP_EQUAL,
        pass: SDL_GPU_STENCILOP_REPLACE, mask: OpenMark, writes: 255)
      if fades: result.blend = Mix
  of Veil:
    result.vertex = shader("depth" & moved & skin & ".eye.vert", 0, 4, 1)
    result.fragment = shader("none.frag", 0, 0, 0)
    result.blend = Hidden
    result.cullBack = cull
    result.writesDepth = true
  of Shadow:
    result.vertex = shader("depth" & moved & skin & ".vert", 0, 4, 2)
    result.fragment = shader("none.frag", 0, 0, 0)
    result.writesDepth = true
    result.colorFormat = NoFormat
    result.depthFormat = ShadowFormat
    result.samples = SDL_GPU_SAMPLECOUNT_1
  of Line:
    result.input = None
    result.blend = Mix
    # The lines of a shape with bones follow only those,
    # but what is worn moves before its bones.
    let movedLine = if skinned and len(look.mover) == 0: "" else: moved
    result.vertex = shader("line" & movedLine & ".vert", 0, 6, 1)
    result.fragment = shader("line.frag", 0, 3, 1)
  of Who:
    result.vertex = shader("who" & moved & skin & ".vert", 0, 4, 1)
    result.fragment = shader("who.frag", 0, 3, 1)
    result.cullBack = cull
    result.writesDepth = true
    result.depthFormat = ShadowFormat
    result.samples = SDL_GPU_SAMPLECOUNT_1

proc ask(r: var Renderer; look: int; kind: PipeKind; skinned: bool) {.raises.} =
  let how = pipelineLook(r, r.looks[look].look, kind, skinned)
  r.looks[look].pipes[kind][skinned] = r.pipelines.ask(how)

proc needPipe(r: var Renderer; look: int; kind: PipeKind; skinned: bool)
    {.raises.} =
  ## Waits for a pipeline that nobody prepared, or that isn't open yet.
  if r.looks[look].pipes[kind][skinned].isNone:
    r.ask(look, kind, skinned)
  need r.pipelines, r.looks[look].pipes[kind][skinned]

proc askEffect(r: var Renderer; effect: int) {.raises.} =
  r.effects[effect].pipe = r.pipelines.ask(PipelineLook(
    vertex: ShaderUse(file: r.effects[effect].vertex, uniforms: 1),
    fragment: ShaderUse(file: r.effects[effect].fragment, uniforms: 1),
    input: Rows, rows: r.effects[effect].rows, blend: Over,
    stencil: Stencil(test: SDL_GPU_COMPAREOP_GREATER_OR_EQUAL),
    colorFormat: SceneFormat, depthFormat: r.depthFormat, samples: Samples))

proc openEffect*(r: var Renderer; name: string; rows: int): EffectId {.raises.} =
  ## An effect of your own, from the shaders `<name>.vert` and `<name>.frag`: it
  ## takes `rows` vec4s for each copy of a square.
  result = EffectId(len(r.effects))
  add r.effects, Effect(vertex: name & ".vert", fragment: name & ".frag", rows: rows)
  askEffect r, int(result)

# -----------------------------------------------------------------------------
# Opening

proc openPicture*(r: var Renderer; width, height: int; pixels: nil pointer):
    PictureId {.raises.} =
  ## A picture from RGBA bytes, for the HUD.
  result = PictureId(len(r.pictures))
  add r.pictures, uploadTexture(r.device, SceneFormat, width, height, 4, pixels)

proc updatePicture*(r: var Renderer; id: PictureId; x, y, width, height: int;
    pixels: nil pointer; rowPixels: int) {.raises.} =
  ## Replaces part of a picture. Rows of `pixels` are `rowPixels` apart.
  let size = rowPixels * height * 4
  var info = SDL_GPUTransferBufferCreateInfo(
    usage: SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD, size: uint32(size))
  let staging = SDL_CreateGPUTransferBuffer(r.device, addr info)
  if staging == nil: raise Failure
  defer: SDL_ReleaseGPUTransferBuffer(r.device, staging)
  let mapped = SDL_MapGPUTransferBuffer(r.device, staging, false)
  if mapped == nil: raise Failure
  copyMem(mapped, pixels, size)
  SDL_UnmapGPUTransferBuffer(r.device, staging)
  let commands = openCommands(r.device)
  let pass = SDL_BeginGPUCopyPass(commands)
  var source = SDL_GPUTextureTransferInfo(transfer_buffer: staging,
    pixels_per_row: uint32(rowPixels), rows_per_layer: uint32(height))
  var region = SDL_GPUTextureRegion(texture: r.pictures[int(id)],
    x: uint32(x), y: uint32(y), w: uint32(width), h: uint32(height), d: 1)
  SDL_UploadToGPUTexture(pass, addr source, addr region, false)
  SDL_EndGPUCopyPass(pass)
  submit(commands)

func sceneLook(r: Renderer): PipelineLook =
  PipelineLook(colorFormat: SceneFormat, depthFormat: r.depthFormat,
    samples: Samples)

proc askOpenPipe(r: var Renderer) {.raises.} =
  var how = r.sceneLook
  how.vertex = ShaderUse(file: "open.vert", uniforms: 1)
  how.fragment = ShaderUse(file: "none.frag")
  how.input = Rows
  how.rows = OpenRows
  how.blend = Hidden
  how.stencil = Stencil(pass: SDL_GPU_STENCILOP_REPLACE, writes: OpenMark)
  r.openPipe = r.pipelines.ask(how)

proc askWindowPipe(r: var Renderer) {.raises.} =
  var how = r.sceneLook
  how.vertex = ShaderUse(file: "window.vert", uniforms: 2)
  how.fragment = ShaderUse(file: "window.frag", samplers: 1, uniforms: 2)
  how.blend = Mix
  how.depth = SDL_GPU_COMPAREOP_GREATER
  r.windowPipe = r.pipelines.ask(how)

proc askRimPipes(r: var Renderer) {.raises.} =
  var how = r.sceneLook
  how.vertex = ShaderUse(file: "lines.vert")
  how.fragment = ShaderUse(file: "lines.frag", samplers: 3,
    buffers: 3, uniforms: 1)
  how.input = Rows
  how.rows = OutlineRows
  how.blend = Mix
  r.rimPipe = r.pipelines.ask(how)
  how.depth = SDL_GPU_COMPAREOP_GREATER
  r.behindPipe = r.pipelines.ask(how)
  how = PipelineLook(colorFormat: SceneFormat, depthFormat: NoFormat,
    vertex: ShaderUse(file: "present.vert"),
    fragment: ShaderUse(file: "tiles.frag", samplers: 1, uniforms: 1))
  r.tilePipe = r.pipelines.ask(how)
  how.fragment.file = "tiles.spread.frag"
  r.spreadPipe = r.pipelines.ask(how)

proc askFitPipe(r: var Renderer; fit: Fit) {.raises.} =
  let file =
    case fit
    of Copy: "present.copy.frag"
    of Shrink: "present.shrink.frag"
    of Enlarge: "present.frag"
  r.fitPipes[fit] = r.pipelines.ask(PipelineLook(
    colorFormat: r.frameFormat, depthFormat: NoFormat,
    vertex: ShaderUse(file: "present.vert"),
    fragment: ShaderUse(file: file, samplers: 1, uniforms: 1)))

proc setUp(r: var Renderer) {.raises.} =
  r.pipelines = openPipelines(r.device, r.folder)
  let wanted = SDL_GPU_TEXTUREFORMAT_D24_UNORM_S8_UINT
  r.depthFormat =
    if SDL_GPUTextureSupportsFormat(r.device, wanted, SDL_GPU_TEXTURETYPE_2D,
        SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET): wanted
    else: SDL_GPU_TEXTUREFORMAT_D32_FLOAT_S8_UINT
  r.sampler = openSampler(r.device, SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE,
    SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE)
  r.corners = uploadBuffer(r.device, SDL_GPU_BUFFERUSAGE_INDEX,
    @[0'u32, 1'u32, 2'u32, 0'u32, 2'u32, 3'u32])
  const Storage = SDL_GPU_BUFFERUSAGE_GRAPHICS_STORAGE_READ
  # What a full match reaches, with room to spare: nothing grows in play.
  r.instances = newSeqOfCap[InstanceData](1024)
  r.seen = newSeqOfCap[Seen](1024)
  r.rows = newSeqOfCap[Vec4](8192)
  r.visible = newSeqOfCap[uint32](4096)
  r.batches = newSeqOfCap[Batch](256)
  r.single = newSeqOfCap[int](128)
  for view in View:
    r.runs[view] = newSeqOfCap[Run](256)
    r.singleSlots[view] = newSeqOfCap[int](128)
  r.groups = newSeqOfCap[(int, int)](32)
  r.passing = newSeqOfCap[Blocker](32)
  r.stops = newSeqOfCap[Blocker](32)
  r.others = newSeqOfCap[Blocker](32)
  r.used = newSeqOfCap[int](64)
  r.marks = newSeqOfCap[int](64)
  r.openings = newSeqOfCap[Vec4](2048)
  r.outlineRows = newSeqOfCap[Vec4](32)
  r.hudRows = newSeqOfCap[Vec4](2048)
  r.hudRuns = newSeqOfCap[HudRun](64)
  r.edges = newSeqOfCap[Vec4](1024)
  for layer in EffectLayer:
    r.effectLists[layer].rows = newSeqOfCap[Vec4](4096)
    r.effectLists[layer].runs = newSeqOfCap[EffectRun](32)
  r.instanceStream = openStream(r.device, Storage, 512 * sizeof(InstanceData))
  r.rowStream = openStream(r.device, Storage, 4096 * 16)
  r.paintStream = openStream(r.device, Storage, 1024 * 16)
  r.visibleStream = openStream(r.device, Storage, 4096 * 4)
  r.hudStream = openStream(r.device, SDL_GPU_BUFFERUSAGE_VERTEX, 64 * 1024)
  r.openStream = openStream(r.device, SDL_GPU_BUFFERUSAGE_VERTEX, 16 * 1024)
  r.outlineStream = openStream(r.device, SDL_GPU_BUFFERUSAGE_VERTEX, 16 * 1024)
  r.edgeStream = openStream(r.device, Storage, 1024 * 16)
  for layer in EffectLayer:
    r.effectLists[layer].stream =
      openStream(r.device, SDL_GPU_BUFFERUSAGE_VERTEX, 64 * 1024)
  var white = 0xFFFFFFFF'u32
  discard r.openPicture(1, 1, addr white)

  var sky = r.sceneLook
  r.skyWet = Dry
  sky.vertex = ShaderUse(file: "sky.vert", uniforms: 1)
  sky.fragment = ShaderUse(file: "sky.frag", uniforms: 2)
  r.skyPipe = r.pipelines.ask(sky)
  r.hudPipe = r.pipelines.ask(PipelineLook(
    colorFormat: r.frameFormat, depthFormat: NoFormat, input: Rows,
    rows: HudRows, blend: Over,
    vertex: ShaderUse(file: "hud.vert", uniforms: 1), fragment: ShaderUse(
    file: "hud.frag", samplers: 1, buffers: 1, uniforms: 1)))
  askOpenPipe r
  askWindowPipe r
  askRimPipes r
  for fit in Fit: askFitPipe r, fit

proc openRenderer(folder: Path): Renderer {.raises.} =
  let device = SDL_CreateGPUDevice(SDL_GPU_SHADERFORMAT_SPIRV, false, nil)
  if device == nil: raise Failure
  result = Renderer(device: device, ownsDevice: true, folder: folder,
    paintOf: initTable[(int, uint32), int](),
    batchOf: initTable[(int, int), int](),
    paintsSent: -1)

proc openRenderer*(window: nil ptr SDL_Window; shaders: Path): Renderer
    {.raises.} =
  ## Draws to a window that has no `SDL_Renderer`. `shaders` is the folder of
  ## compiled shaders, `gfx/shaders/spv`.
  result = openRenderer(shaders)
  if not SDL_ClaimWindowForGPUDevice(result.device, window): raise Failure
  result.window = window
  result.frameFormat = SDL_GetGPUSwapchainTextureFormat(result.device, window)
  result.setUp()

proc openRenderer*(width, height: int; shaders: Path): Renderer {.raises.} =
  ## Draws to memory only; `finishAndRead` returns the picture.
  result = openRenderer(shaders)
  result.frameFormat = SceneFormat
  result.frame = openCanvas(result.device, width, height, SceneFormat, Painted)
  result.setUp()

func pictureHeight*(r: Renderer): float64 =
  ## In pixels, of the last frame.
  float64(r.target.color.height)

proc vsync*(r: Renderer; on: bool) =
  if r.window != nil:
    discard SDL_SetGPUSwapchainParameters(r.device, r.window,
      SDL_GPU_SWAPCHAINCOMPOSITION_SDR,
      if on: SDL_GPU_PRESENTMODE_VSYNC else: SDL_GPU_PRESENTMODE_IMMEDIATE)
    discard SDL_ClearError() # or a later failure would show this one's message

proc close(device: GpuDevice; target: var Target) =
  close(device, target.color)
  close(device, target.resolved)
  close(device, target.depth)

proc close(device: GpuDevice; figures: var Figures) =
  close(device, figures.who)
  close(device, figures.depth)
  close(device, figures.tiles)
  close(device, figures.spread)

proc close(device: GpuDevice; shape: var GpuShape) =
  close(device, shape.vertices)
  close(device, shape.skinning)
  close(device, shape.triangles)
  close(device, shape.hull)
  close(device, shape.points)
  close(device, shape.strokes)
  close(device, shape.hullStrokes)

proc close*(r: var Renderer) =
  ## Releases everything. The renderer can't be used afterwards.
  let (device, window) = (r.device, r.window)
  if device != nil:
    discard SDL_WaitForGPUIdle(device)
    close r.pipelines
    close(device, r.frame)
    close(device, r.target)
    close(device, r.inset)
    close(device, r.figures)
    close(device, r.sunMap)
    close(device, r.lampMap)
    close(device, r.sampler)
    close(device, r.corners)
    close(device, r.strokeQuads)
    for i in 0..<len(r.shapes): close(device, r.shapes[i])
    for i in 0..<len(r.pictures): close(device, r.pictures[i])
    close(r.instanceStream)
    close(r.rowStream)
    close(r.paintStream)
    close(r.visibleStream)
    close(r.hudStream)
    close(r.edgeStream)
    close(r.openStream)
    close(r.outlineStream)
    for layer in EffectLayer: close(r.effectLists[layer].stream)
    r = Renderer(device: nil)
    if window != nil: SDL_ReleaseWindowFromGPUDevice(device, window)
    SDL_DestroyGPUDevice(device)

# -----------------------------------------------------------------------------
# Shapes, looks and paints

proc upload[T](r: Renderer; usage: SDL_GPUBufferUsageFlags; items: seq[T]):
    GpuBuffer {.raises.} =
  if len(items) > 0: result = uploadBuffer(r.device, usage, items)
  else: result = nil

proc openShape*(r: var Renderer; s: Shape; lines = true;
    ball = Vec4(x: 0, y: 0, z: 0, w: 0)): ShapeId {.raises.} =
  ## Sends a shape to the GPU, once. Draw it as often as you like. Without
  ## `lines` it is for looks that have no pen. `ball` is a centre and a radius
  ## around what the look's shader makes of the shape, if that is elsewhere
  ## than its vertices.
  const Storage = SDL_GPU_BUFFERUSAGE_GRAPHICS_STORAGE_READ
  if len(s.vertices) == 0 or len(s.triangles) == 0:
    fail(FormatMismatch, "a shape without triangles")
  var edges, hullEdges: seq[ShapeEdge] = @[]
  if lines:
    edges = if len(s.edges) > 0: s.edges else: strokes(s, s.triangles)
    hullEdges = if len(s.edges) > 0: s.edges else: strokes(s, s.hull)
  var (low, high) = (s.vertices[0].position, s.vertices[0].position)
  for v in s.vertices:
    let p = v.position
    low = vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
    high = vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
  var center = (low + high) * 0.5
  var radius: float32 = 0
  if ball.w > 0:
    center = vec3(ball.x, ball.y, ball.z)
    radius = ball.w
  else:
    for v in s.vertices:
      radius = max(radius, length(v.position - center))
  result = ShapeId(len(r.shapes))
  add r.shapes, GpuShape(skinned: len(s.skinning) > 0,
    bones: len(s.bones),
    vertices: r.upload(SDL_GPU_BUFFERUSAGE_VERTEX, s.vertices),
    skinning: r.upload(SDL_GPU_BUFFERUSAGE_VERTEX, s.skinning),
    triangles: r.upload(SDL_GPU_BUFFERUSAGE_INDEX, s.triangles),
    hull: r.upload(SDL_GPU_BUFFERUSAGE_INDEX, s.hull),
    points: r.upload(Storage, if lines: inkPoints(s) else: @[]),
    strokes: r.upload(Storage, edges),
    hullStrokes: r.upload(Storage, hullEdges),
    triangleCount: len(s.triangles) div 3, hullCount: len(s.hull) div 3,
    strokeCount: len(edges), hullStrokeCount: len(hullEdges),
    center: center, radius: radius)
  if len(edges) > r.strokeRoom:
    # The quads that strokes are drawn as, shared by all shapes.
    r.strokeRoom = max(65536, len(edges))
    var quads = newSeqOfCap[uint32](r.strokeRoom * 6)
    for i in 0..<r.strokeRoom:
      let v = uint32(i * 4)
      add quads, v
      add quads, v + 1
      add quads, v + 2
      add quads, v + 2
      add quads, v + 1
      add quads, v + 3
    close(r.device, r.strokeQuads)
    r.strokeQuads = uploadBuffer(r.device, SDL_GPU_BUFFERUSAGE_INDEX, quads)

proc paintFor(r: var Renderer; look: int; team: Color): int =
  ## Where the look's inks start in the paint buffer, tinted for the team.
  let key = (look, if len(r.looks[look].look.sides) == 0: 0'u32 else: uint32(team))
  result = r.paintOf.getOrDefault(key, -1)
  if result < 0:
    result = len(r.paints)
    let tones = inkOf(team)
    let l = r.looks[look].look
    for i, ink in l.inks:
      var (light, shade) = (ink.light, ink.shade)
      if len(l.sides) > 0 and l.sides[0] == i:
        (light, shade) = (tones.light, tones.shade)
      elif len(l.sides) > 1 and l.sides[1] == i:
        (light, shade) = (tones.shade, tones.deep)
      add r.paints, vec(light)
      add r.paints, vec(shade)
    r.paintOf[key] = result

proc openLook*(r: var Renderer; look: Look): LookId {.raises.} =
  if len(look.inks) == 0:
    fail(BadOperation, "a look needs at least one ink")
  result = LookId(len(r.looks))
  add r.looks, GpuLook(look: look, kind: float32(familyOf(look.shader)[1]),
    mover: float32(moverOf(look.howMoves)[1]), wet: Dry, drawn: 1)
  # A match shouldn't have to add paints, as they are sent all at once.
  for team in Teams: discard r.paintFor(int(result), team)

proc paintIn*(r: var Renderer; look: LookId; wet: Vec4;
    drawn: float32 = 1) =
  ## Paints in everything with this look, from now on; `Dry` ends it. See
  ## `Figure.wet`, which goes before it, and `Figure.drawn`.
  r.looks[int(look)].wet = wet
  r.looks[int(look)].drawn = drawn

proc paintSkyIn*(r: var Renderer; wet: Vec4) =
  ## The same for the sky, which has no lines or flat colours to start from.
  r.skyWet = wet

proc prepare*(r: var Renderer; look: LookId; skinned: bool; outline = false;
    fades = false) {.raises.} =
  ## Says what figures with this look will need, for `prepareNext`. Whatever
  ## a frame needs and isn't there yet is opened by the frame, which then
  ## takes longer; `pipelines.late` counts those.
  let l = int(look)
  r.ask(l, if r.looks[l].look.cheap: Cheap else: Solid, skinned)
  r.ask(l, Shadow, skinned)
  if r.looks[l].look.hasPen: r.ask(l, Line, skinned)
  if outline: r.ask(l, Who, skinned)
  if fades: r.ask(l, Veil, skinned)

proc toPrepare*(r: Renderer): int =
  ## How many pipelines aren't open yet.
  r.pipelines.left

proc prepareNext*(r: var Renderer): bool =
  ## Keeps the pipelines coming that `prepare` asked for; false when all are
  ## open. Call it now and then; see `Pipelines.threads`.
  work r.pipelines
  result = r.toPrepare > 0

# -----------------------------------------------------------------------------
# Collecting the frame

proc share*(r: var Renderer; look: LookId; numbers: openArray[Vec4]) =
  ## Numbers that all figures of a look read as `SHARED(i)`. They count from
  ## the next `begin` and stay until they are replaced.
  let l = int(look)
  shrink r.looks[l].shared, 0
  for n in numbers: add r.looks[l].shared, n

proc fix*(r: var Renderer; looks: openArray[LookId];
    numbers: openArray[Vec4]) =
  ## Numbers that never change, sent to the GPU once. The figures of `looks`
  ## read them as `FIXED(i)`.
  for look in looks: r.looks[int(look)].firstFixed = len(r.paints)
  for n in numbers: add r.paints, n

proc begin*(r: var Renderer) =
  ## Forgets the last frame's figures, effects and HUD.
  shrink r.instances, 0
  shrink r.seen, 0
  shrink r.rows, 0
  shrink r.single, 0
  shrink r.hudRows, 0
  shrink r.hudRuns, 0
  shrink r.edges, 0
  shrink r.passing, 0
  shrink r.openings, 0
  r.nextMark = 0
  shrink r.groups, 0
  for l in 0..<len(r.looks):
    r.looks[l].firstShared = len(r.rows)
    for i in 0..<len(r.looks[l].shared):
      let n = r.looks[l].shared[i]
      add r.rows, n
  for b in 0..<len(r.batches):
    shrink r.batches[b].members, 0
  for layer in EffectLayer:
    shrink r.effectLists[layer].rows, 0
    shrink r.effectLists[layer].runs, 0

func rowOf(m: Mat4; i: int): Vec4 =
  Vec4(x: m.m[0][i], y: m.m[1][i], z: m.m[2][i], w: m.m[3][i])

proc draw*(r: var Renderer; f: Figure; bones: openArray[Mat4];
    numbers: openArray[Vec4]) {.raises.} =
  ## Adds a figure to the frame. `bones` take each bone's part from the rest
  ## pose to where it is, before `place`; a stiff shape takes none. `numbers`
  ## are what the look's shader reads as `NUMBER(i)`.
  let (shape, look) = (int(f.shape), int(f.look))
  let who = len(r.instances)
  let skinned = r.shapes[shape].skinned
  if skinned and len(bones) < max(1, r.shapes[shape].bones):
    # The rest would follow another figure's bones.
    fail(BadOperation, "a figure with " & $r.shapes[shape].bones &
      " bones got " & $len(bones))
  let firstBone = len(r.rows)
  if skinned:
    for m in bones:
      for i in 0..<3: add r.rows, rowOf(m, i)
  let firstNumber = len(r.rows)
  for n in numbers: add r.rows, n

  let whole = if skinned: f.place * bones[0] else: f.place
  let c = r.shapes[shape].center
  let at = whole * vec4(c.x, c.y, c.z, 1)
  let size = length(vec3(whole.m[0][0], whole.m[0][1], whole.m[0][2]))
  let radius = r.shapes[shape].radius * size
  let tall = max(size, max(
    length(vec3(whole.m[1][0], whole.m[1][1], whole.m[1][2])),
    length(vec3(whole.m[2][0], whole.m[2][1], whole.m[2][2]))))
  let l = addr r.looks[look].look
  let wet = if f.wet.y < 9: f.wet else: r.looks[look].wet
  let still = l.plain or l.cheap
  let fading = f.faded > 0
  let alone = f.outline or fading
  if alone and still:
    fail(BadOperation, "a plain or cheap look can't be outlined or fade")
  var seen = Seen(shape: shape, look: look, at: vec3(at.x, at.y, at.z),
    radius: radius,
    # Limbs reach beyond the resting shape's ball.
    reach: if skinned: radius * 1.7 + 0.5 else: r.shapes[shape].radius * tall,
    shadow: f.shadow and f.faded <= 0, outline: f.outline, yours: f.yours,
    ghost: fading, clear: f.clear, mark: 0, hidden: false)
  if l.moves: seen.reach = seen.reach * 1.7 + 0.5
  seen.reach = max(seen.reach, l.reach)
  if fading and f.fade == Gone and f.faded >= 1: return
  if alone:
    var mark = 0
    if f.group != 0:
      for (group, its) in r.groups:
        if group == f.group: mark = its
    if mark == 0:
      r.nextMark = r.nextMark mod 126 + 1
      mark = r.nextMark
      if f.group != 0: add r.groups, (f.group, mark)
    seen.mark = mark
    seen.group = f.group
    add r.single, who
  else:
    var batch = r.batchOf.getOrDefault((shape, look), -1)
    if batch < 0:
      batch = len(r.batches)
      add r.batches, Batch(shape: shape, look: look, members: newSeqOfCap[int](16))
      r.batchOf[(shape, look)] = batch
    add r.batches[batch].members, who
  add r.seen, seen

  let paint = r.paintFor(look, f.team)
  let edge = vec(if a(f.edge) == 0: f.team else: f.edge)
  let yours: float32 = if f.yours: 1 else: 0
  let rays: float32 = if l.rays: 1 else: 0
  let hides: float32 = if f.fade == Sketch: 0 else: 1
  let first: float32 = if skinned: float32(firstBone) else: -1
  # Its place in its batch, which a look's shader reads as `uNth`.
  let place = if alone: 0 else: len(r.batches[
    r.batchOf.getOrDefault((shape, look), 0)].members) - 1
  add r.instances, InstanceData(
    place: [rowOf(f.place, 0), rowOf(f.place, 1), rowOf(f.place, 2)],
    material: vec4(l.lift, l.calm, rays, l.glow),
    state: vec4(f.shine, f.flash, f.drawn * r.looks[look].drawn,
      float32(seen.mark)),
    ghost: if f.fade == Glass: vec4(0, 0, f.faded, l.cheapHeight)
      else: vec4(f.faded, hides, 0, l.cheapHeight),
    rows: vec4(first, float32(firstNumber), float32(paint), float32(place)),
    line: vec4(edge.x, edge.y, edge.z, yours),
    inkDark: vec(l.pen.dark), inkLit: vec(l.pen.light),
    nib: vec4(l.pen.width, l.pen.outward, l.pen.thin, l.pen.pull),
    wet: wet,
    stopSize: [vec4(0, 0, float32(r.looks[look].firstShared),
      float32(r.looks[look].firstFixed)), vec4(0, 0, 0, 0),
      vec4(0, 0, r.looks[look].kind, r.looks[look].mover)])

proc draw*(r: var Renderer; f: Figure) {.raises.} =
  r.draw(f, [], [])

proc addEffects*(r: var Renderer; layer: EffectLayer; effect: EffectId;
    rows: openArray[Vec4]; count: int) =
  ## The first `count` copies of an effect that `rows` holds, one after the
  ## other; for a pool that is filled from the front.
  if count <= 0: return
  let e = int(effect)
  template list: untyped = r.effectLists[layer]
  let last = len(list.runs) - 1
  if last < 0 or list.runs[last].effect != e:
    add list.runs, EffectRun(effect: e, first: len(list.rows), count: count)
  else: list.runs[last].count += count
  for i in 0..<count * r.effects[e].rows: add list.rows, rows[i]

proc addEffect*(r: var Renderer; layer: EffectLayer; effect: EffectId;
    rows: openArray[Vec4]) =
  ## Adds one copy of an effect; copies in a row of one effect are drawn
  ## together. Later ones lie over earlier ones.
  addEffects r, layer, effect, rows, 1

proc hide*(r: var Renderer; wall: Blocker) =
  ## A wall for this frame only, such as a hedge: figures behind it show as
  ## behind `walls`.
  add r.passing, wall

proc openFloor*(r: var Renderer; a, b, c: Point) =
  ## Leaves a triangle of the floor out of this frame, so that what is below
  ## it shows, or the sky. Ground effects are drawn over the gap.
  add r.openings, vec4(a.x, a.z, b.x, b.z)
  add r.openings, vec4(c.x, c.z, 0, 0)

proc openFloor*(r: var Renderer; p: Point; radius: float32) =
  ## The same for a disc.
  const Corners = 48
  const Step: float32 = 2 * Pi / 48
  for i in 0..<Corners:
    openFloor r, p, offset(p, headingDir(float32(i) * Step), radius),
      offset(p, headingDir(float32(i + 1) * Step), radius)

proc openFloor*(r: var Renderer; p, dir: Point; start, finish, half: float32) =
  ## The same for a trench from `start` to `finish` along `dir`, `half` wide
  ## to each side, with square ends.
  let side = perpendicular(dir) * -half
  let (a, b) = (p + dir * start, p + dir * finish)
  openFloor r, a - side, a + side, b + side
  openFloor r, a - side, b + side, b - side

proc addBox*(r: var Renderer; picture: PictureId; clip: Rect;
    rows: array[HudRows, Vec4]) =
  ## Adds one box to the HUD; see hud.nim.
  let last = len(r.hudRuns) - 1
  if last < 0 or r.hudRuns[last].picture != picture or
      r.hudRuns[last].clip != clip:
    add r.hudRuns, HudRun(picture: picture, clip: clip,
      first: len(r.hudRows) div HudRows, count: 1)
  else:
    inc r.hudRuns[last].count
  for row in rows: add r.hudRows, row

func hudEdges*(r: Renderer): int = len(r.edges)
  ## How many edges the HUD's shapes have so far; see hud.nim.

proc addHudEdge*(r: var Renderer; ends: Vec4) = add r.edges, ends

# -----------------------------------------------------------------------------
# Who hides whom

proc nearSegment(x, z: float64; w: Blocker): float64 =
  ## Squared distance to the wall's middle line.
  let p = point(float32(x), float32(z))
  let d = p - nearestOnSegment(w.a, w.b, p)
  result = float64(d.dot(d))

proc hides(w: Blocker; s: Seen; radius: float64; eye: Vec3): bool =
  let low = max(0.0, float64(s.at.y) - radius)
  let i = min(1.0, (w.height - low) / max(0.01, float64(eye.y) - low))
  result = false
  if i > 0:
    let a = float64(eye.x - s.at.x) * i
    let o = float64(eye.z - s.at.z) * i
    let reach = (w.radius + radius) * (w.radius + radius)
    for n in 0..4:
      if nearSegment(float64(s.at.x) + a * float64(n) * 0.25,
          float64(s.at.z) + o * float64(n) * 0.25, w) < reach:
        return true

proc hidesPoint(w: Blocker; x, y, z: float64; eye: Vec3): bool =
  result = false
  if y < w.height:
    let a = min(1.0, (w.height - y) / max(0.01, float64(eye.y) - y))
    let (o, s) = ((float64(eye.x) - x) * a, (float64(eye.z) - z) * a)
    for n in 0..6:
      if nearSegment(x + o * float64(n) / 6, z + s * float64(n) / 6, w) <
          w.radius * w.radius:
        return true

proc stopAt(instance: var InstanceData; walls: openArray[Blocker]) =
  for k in 0..2:
    # The rest of `stopSize` says where numbers are.
    let kept = instance.stopSize[k]
    if k < len(walls):
      let w = walls[k]
      instance.stop[k] = vec4(w.a.x, w.a.z, w.b.x, w.b.z)
      instance.stopSize[k] = vec4(float32(w.radius), float32(w.height), kept.z,
        kept.w)
    else: instance.stopSize[k] = vec4(0, 0, kept.z, kept.w)

proc findOthers(r: var Renderer; eye: Eye) =
  ## Up to three figures that stand before yours.
  var you = -1
  for i in r.single:
    let s = r.seen[i]
    if s.yours and s.outline and not s.ghost and s.at.y >= 0 and
        (you < 0 or s.radius > r.seen[you].radius): you = i
  shrink r.others, 0
  if you < 0: return
  let me = r.seen[you]
  shrink r.marks, 0
  for i in r.single:
    let s = r.seen[i]
    var isWall = false
    for w in r.walls:
      if w.group != 0 and w.group == s.group: isWall = true
    for w in r.passing:
      if w.group != 0 and w.group == s.group: isWall = true
    let size = min(float64(s.radius), 2.2)
    if s.outline and not s.ghost and s.at.y >= 0 and s.mark != me.mark and
        s.clear != Moon and not isWall and
        float64(dot(s.at - me.at, eye.back)) >= -0.85 * size:
      var known = -1
      for k in 0..<len(r.marks):
        if r.marks[k] == s.mark: known = k
      let at = point(s.at.x, s.at.z)
      let wall = Blocker(a: at, b: at, radius: size * 0.9,
        height: float64(s.at.y) + size)
      if known >= 0:
        if r.others[known].radius < wall.radius: r.others[known] = wall
      elif len(r.others) < 3 and wall.hides(me, min(float64(me.radius), 2.2),
          eye.at):
        add r.others, wall
        add r.marks, s.mark

func front(s: Seen): bool = s.hidden and (s.yours or s.bare)
  ## Whether it shows through what is before it.

proc findHidden(r: var Renderer; eye: Eye; dt: float64) =
  ## Which outlined figures are behind something, and how much of yours.
  var moon = Blocker(a: point(0, 0), b: point(0, 0), radius: 0, height: 0)
  for i in r.single:
    if r.seen[i].clear == Moon:
      let at = r.seen[i].at
      let on = point(at.x, at.z)
      moon = Blocker(a: on, b: on, radius: MoonRadius,
        height: float64(at.y) + MoonRadius)
  func isThere(s: Seen): bool = s.outline and not s.ghost and s.at.y >= 0
  func size(s: Seen): float64 =
    if s.clear == Moon: MoonRadius else: min(float64(s.radius), 2.2)
  r.findOthers(eye)
  shrink r.used, 0
  var (you, share) = (-1, 0.0)
  for k in 0..<len(r.single):
    let i = r.single[k]
    let s = r.seen[i]
    if s.isThere:
      let radius = s.size
      shrink r.stops, 0
      if moon.radius > 0 and s.clear != Moon and moon.hides(s, radius, eye.at):
        add r.stops, moon
      for w in r.walls:
        if len(r.stops) < 3 and (w.group == 0 or w.group != s.group) and
            w.hides(s, radius, eye.at):
          add r.stops, w
          if w.group != 0: add r.used, w.group
      for w in r.passing:
        if len(r.stops) < 3 and (w.group == 0 or w.group != s.group) and
            w.hides(s, radius, eye.at):
          add r.stops, w
          if w.group != 0: add r.used, w.group
      let tall = len(r.stops)
      if s.yours:
        for w in r.others:
          if len(r.stops) < 3: add r.stops, w
      stopAt r.instances[i], r.stops
      r.seen[i].hidden = len(r.stops) > 0
      r.seen[i].bare = len(r.stops) > 0 and not s.yours
      for w in r.stops:
        if not w.soft: r.seen[i].bare = false
      if s.yours and len(r.stops) > 0:
        if you < 0 or s.radius > r.seen[you].radius: you = i
        if you == i:
          var covered = 0
          for x in -1..1:
            for y in -1..1:
              let p = s.at + eye.right * float32(float64(x) * 0.42 * radius) +
                eye.up * float32(float64(y) * 0.58 * radius)
              var hit = false
              for n in 0..<tall:
                if r.stops[n].hidesPoint(float64(p.x), max(0.0, float64(p.y)),
                    float64(p.z), eye.at): hit = true
              if hit: inc covered
          share = float64(covered) / 9
          r.hole = vec4(s.at.x, s.at.y, s.at.z, r.hole.w)
          r.holeWide = vec4(float32(radius * 1.1), float32(radius * 1.25), 0, 0)
      # In front of everything, see `who.frag`.
      r.instances[i].stopSize[1].w = float32(ord(r.seen[i].front))
  for i in r.single:
    # Figures behind it show through, it doesn't itself.
    if r.seen[i].isThere and r.seen[i].group != 0 and r.seen[i].group in r.used:
      r.seen[i].hidden = false
      r.seen[i].bare = false
      r.instances[i].stopSize[1].w = 0
  let goal = share * share * (3 - 2 * share)
  r.hole.w += float32((goal - float64(r.hole.w)) * (1 - exp(-dt * 9)))
  if you < 0: r.hole.w = 0

# -----------------------------------------------------------------------------
# What each view sees

func isCoarse(r: Renderer; i: int; scale: float32): bool =
  ## Whether figure `i` has more triangles than its pixels need, at `scale`
  ## pixels a metre.
  let shape = r.seen[i].shape
  let size = r.seen[i].radius * scale
  result = scale > 0 and r.shapes[shape].hullCount < r.shapes[shape].triangleCount and
    size * size * float32(PI) < LeastPixels * float32(r.shapes[shape].triangleCount)

proc coarse(r: Renderer; run: Run; eye: Eye; height: int): bool =
  ## Whether all of them are.
  let scale = float32(height) / 2 * projection(eye).m[1][1]
  for n in run.first..<run.first + run.count:
    let i = int(r.visible[n])
    let depth = dot(eye.at - r.seen[i].at, eye.back)
    if depth < r.seen[i].radius or not r.isCoarse(i, scale / depth): return false
  result = true

proc coarsen(r: var Renderer; view: View; eye: Eye; height: int) =
  for b in 0..<len(r.batches):
    let run = r.runs[view][b]
    if run.count > 0:
      r.runs[view][b].coarse = r.coarse(run, eye, height)

proc listView(r: var Renderer; view: View; sight: Frustum) =
  ## Appends what the view sees to the visible list, batch by batch.
  let lamp = view in {Moonlamp, Lamp1, Lamp2}
  let casting = view notin {View.Eye, Inset}
  let own = if view == Moonlamp: Moon else: Lamp
  shrink r.runs[view], 0
  shrink r.singleSlots[view], 0
  for b in 0..<len(r.batches):
    let first = len(r.visible)
    for i in r.batches[b].members:
      if (not casting or r.seen[i].shadow) and
          not (lamp and r.seen[i].clear == own) and
          sight.sees(r.seen[i].at, r.seen[i].reach):
        add r.visible, uint32(i)
    add r.runs[view], Run(first: first, count: len(r.visible) - first)
  for i in r.single:
    if (not casting or r.seen[i].shadow) and
        not (lamp and r.seen[i].clear == own) and
        sight.sees(r.seen[i].at, r.seen[i].reach):
      add r.singleSlots[view], len(r.visible)
      add r.visible, uint32(i)
    else:
      add r.singleSlots[view], -1

proc listOutlines(r: var Renderer; view: View; eye: Eye; width, height: int) =
  ## Where outlined figures are on the screen.
  var rims: array[Rims, Outline] = [Outline(), Outline(), Outline()]
  let (m, turn) = (projection(eye), viewMatrix(eye))
  let scale = float32(height) / 2 * m.m[1][1]    # pixels a metre, a metre away
  let line = r.lighting.sheet.view.w * 0.5
  proc put(o: var Outline; reach: int; low, high: Vec2) =
    if o.reach == 0: o = Outline(reach: reach, low: low, high: high)
    else:
      o.reach = max(o.reach, reach)
      o.low = vec2(min(o.low.x, low.x), min(o.low.y, low.y))
      o.high = vec2(max(o.high.x, high.x), max(o.high.y, high.y))
  for k in 0..<len(r.single):
    let s = r.seen[r.single[k]]
    if s.outline and r.singleSlots[view][k] >= 0:
      let at = turn * vec4(s.at.x, s.at.y, s.at.z, 1)
      let near = max(-at.z - s.reach, 0.1)
      # The widest line of lines.frag there.
      let px = max(-at.z - s.radius, 0.1) / scale
      let grow = pow(clamp(0.0105 / px, 0.2, 12), 0.42) * line * 1.5 *
        max(1, 0.75 / line)
      let reach = min(int(ceil((if s.yours: 7.4'f32 else: 4) * grow)) + 1, 24)
      var (low, high) = (vec2(-1, -1), vec2(1, 1))
      if -at.z > s.reach * 1.1:
        let (rx, ry) = (s.reach * m.m[0][0] / near + float32(2 * reach) /
          float32(width), s.reach * m.m[1][1] / near + float32(2 * reach) /
          float32(height))
        let (x, y) = (at.x * m.m[0][0] / -at.z, at.y * m.m[1][1] / -at.z)
        low = vec2(max(x - rx, -1), max(y - ry, -1))
        high = vec2(min(x + rx, 1), min(y + ry, 1))
      if view == Eye and s.front: put rims[Front], reach, low, high
      else:
        put rims[Rims.Seen], reach, low, high
        if view == Eye and s.hidden: put rims[Behind], reach, low, high
  r.outlines[view == Eye] = rims
  for kind in Rims:
    let o = rims[kind]
    add r.outlineRows, vec4(o.low.x, o.low.y, o.high.x, o.high.y)
    add r.outlineRows, vec4(float32(o.reach), float32(ord(kind)), 0, 0)

# -----------------------------------------------------------------------------
# Drawing

proc useLook(r: var Renderer; pass: RenderPass; look: int; kind: PipeKind;
    skinned: bool) =
  SDL_BindGPUGraphicsPipeline(pass,
    r.pipelines.handle(r.looks[look].pipes[kind][skinned]))

proc drawBody(r: var Renderer; pass: RenderPass; shape: int; hull: bool;
    first, count: int) =
  let s = addr r.shapes[shape]
  var streams = [SDL_GPUBufferBinding(buffer: s.vertices),
    SDL_GPUBufferBinding(buffer: s.skinning)]
  let streamCount: uint32 = if s.skinned: 2 else: 1
  SDL_BindGPUVertexBuffers(pass, 0, addr streams[0], streamCount)
  var indices = SDL_GPUBufferBinding(
    buffer: if hull: s.hull else: s.triangles)
  SDL_BindGPUIndexBuffer(pass, addr indices,
    SDL_GPU_INDEXELEMENTSIZE_32BIT)
  let triangles = if hull: s.hullCount else: s.triangleCount
  SDL_DrawGPUIndexedPrimitives(pass, uint32(triangles * 3), uint32(count), 0,
    0, uint32(first))
  inc r.counts.drawCalls
  r.counts.triangles += triangles * count

proc drawStrokes(r: var Renderer; pass: RenderPass; shape: int; hull: bool;
    first, count: int) =
  let s = addr r.shapes[shape]
  var buffers: array[2, SDL_GPUBufferPtr] = [s.points,
    if hull: s.hullStrokes else: s.strokes]
  SDL_BindGPUVertexStorageBuffers(pass, 4, addr buffers[0], 2)
  var indices = SDL_GPUBufferBinding(buffer: r.strokeQuads)
  SDL_BindGPUIndexBuffer(pass, addr indices,
    SDL_GPU_INDEXELEMENTSIZE_32BIT)
  let strokes = if hull: s.hullStrokeCount else: s.strokeCount
  SDL_DrawGPUIndexedPrimitives(pass, uint32(strokes * 6), uint32(count), 0, 0,
    uint32(first))
  inc r.counts.drawCalls
  r.counts.strokes += strokes * count

proc bindBuffers(r: Renderer; pass: RenderPass) =
  ## The buffers every shape shader reads.
  var vertex: array[4, SDL_GPUBufferPtr] = [r.instanceStream.buffer,
    r.rowStream.buffer, r.paintStream.buffer, r.visibleStream.buffer]
  SDL_BindGPUVertexStorageBuffers(pass, 0, addr vertex[0], 4)

proc lap(r: var Renderer; commands: var GpuCommands; stretch: Stretch)
    {.raises.} =
  ## Ends a stretch. SDL has no clock on the card: when timing, wait for it.
  if not r.timed: return
  var fence = SDL_SubmitGPUCommandBufferAndAcquireFence(commands)
  if fence == nil: raise Failure
  let waited = SDL_WaitForGPUFences(r.device, true, addr fence, 1)
  SDL_ReleaseGPUFence(r.device, fence)
  if not waited: raise Failure
  commands = openCommands(r.device)
  let now = SDL_GetPerformanceCounter()
  r.spent[stretch] = float64(now - r.began) * 1000 /
    float64(SDL_GetPerformanceFrequency())
  # What the processor does from here on counts for the next one.
  r.began = now
  pushVertexUniform(commands, 0, r.lighting.sheet)
  pushFragmentUniform(commands, 0, r.lighting.sheet)

proc drawShadows(r: var Renderer; commands: GpuCommands; view: View;
    matrix: Mat4; x, y, size: int; clear: bool) {.raises.} =
  let map = if view == Sun: r.sunMap.texture else: r.lampMap.texture
  var depth = SDL_GPUDepthStencilTargetInfo(texture: map,
    clear_depth: 1,
    load_op: if clear: SDL_GPU_LOADOP_CLEAR else: SDL_GPU_LOADOP_LOAD,
    store_op: SDL_GPU_STOREOP_STORE,
    stencil_load_op: SDL_GPU_LOADOP_DONT_CARE,
    stencil_store_op: SDL_GPU_STOREOP_DONT_CARE, cycle: clear)
  pushVertexUniform(commands, 1, matrix)
  var noColor = SDL_GPUColorTargetInfo()
  let pass = SDL_BeginGPURenderPass(commands, addr noColor, 0, addr depth)
  if pass == nil: raise Failure
  var port = SDL_GPUViewport(x: float32(x), y: float32(y), w: float32(size),
    h: float32(size), min_depth: 0, max_depth: 1)
  SDL_SetGPUViewport(pass, addr port)
  var clip = SDL_Rect(x: cint(x), y: cint(y), w: cint(size), h: cint(size))
  SDL_SetGPUScissor(pass, addr clip)
  r.bindBuffers(pass)
  let before = r.counts.triangles
  for b in 0..<len(r.batches):
    let run = r.runs[view][b]
    if run.count > 0:
      let (shape, look) = (r.batches[b].shape, r.batches[b].look)
      r.useLook(pass, look, Shadow, r.shapes[shape].skinned)
      r.drawBody(pass, shape, not r.looks[look].look.moves, run.first,
        run.count)
  for k in 0..<len(r.single):
    let i = r.single[k]
    let slot = r.singleSlots[view][k]
    if slot >= 0:
      let (shape, look) = (r.seen[i].shape, r.seen[i].look)
      r.useLook(pass, look, Shadow, r.shapes[shape].skinned)
      r.drawBody(pass, shape, not r.looks[look].look.moves, slot, 1)
  r.counts.shadowTriangles += r.counts.triangles - before
  r.counts.triangles = before
  SDL_EndGPURenderPass(pass)

proc setPort(pass: RenderPass; width, height: int; far: float32) =
  var port = SDL_GPUViewport(x: 0, y: 0, w: float32(width),
    h: float32(height), min_depth: 0, max_depth: far)
  SDL_SetGPUViewport(pass, addr port)

proc drawEffects(r: var Renderer; pass: RenderPass; layer: EffectLayer) =
  if len(r.effectLists[layer].runs) == 0: return
  var indices = SDL_GPUBufferBinding(buffer: r.corners)
  SDL_BindGPUIndexBuffer(pass, addr indices, SDL_GPU_INDEXELEMENTSIZE_32BIT)
  # On the ground they spare the figures.
  SDL_SetGPUStencilReference(pass, if layer == Ground: 0'u8 else: 255)
  for run in r.effectLists[layer].runs:
    SDL_BindGPUGraphicsPipeline(pass,
      r.pipelines.handle(r.effects[run.effect].pipe))
    var rows = SDL_GPUBufferBinding(
      buffer: r.effectLists[layer].stream.buffer, offset: uint32(run.first * 16))
    SDL_BindGPUVertexBuffers(pass, 0, addr rows, 1)
    SDL_DrawGPUIndexedPrimitives(pass, 6, uint32(run.count), 0, 0, 0)
    inc r.counts.drawCalls

proc sampled(r: Renderer; canvas: Canvas): SDL_GPUTextureSamplerBinding =
  sampled(canvas.texture, r.sampler)

proc bindMaps(r: Renderer; pass: RenderPass) =
  ## The shadow maps and buffers that surface shaders read.
  var maps = [
    sampled(r, r.sunMap),
    sampled(r, r.lampMap)]
  SDL_BindGPUFragmentSamplers(pass, 0, addr maps[0], 2)
  SDL_BindGPUVertexSamplers(pass, 0, addr maps[0], 1)
  var buffers: array[3, SDL_GPUBufferPtr] = [r.instanceStream.buffer,
    r.rowStream.buffer, r.paintStream.buffer]
  SDL_BindGPUFragmentStorageBuffers(pass, 0, addr buffers[0], 3)

proc drawSingles(r: var Renderer; pass: RenderPass; kind: PipeKind;
    wanted: proc(s: Seen): bool {.nimcall.}; view: View) =
  ## Draws one part of every figure that is drawn alone.
  if Alone in r.skip: return
  for k in 0..<len(r.single):
    let slot = r.singleSlots[view][k]
    let s = r.seen[r.single[k]]
    if slot >= 0 and wanted(s) and
        (kind != Line or r.looks[s.look].look.hasPen):
      r.useLook(pass, s.look, kind, r.shapes[s.shape].skinned)
      if kind == Line: r.drawStrokes(pass, s.shape, s.coarse, slot, 1)
      else: r.drawBody(pass, s.shape, s.small or kind == Who, slot, 1)

proc findSmall(r: var Renderer; eye: Eye; height: int) =
  let scale = float32(height) / 2 * projection(eye).m[1][1]
  for k in 0..<len(r.single):
    let i = r.single[k]
    let depth = dot(eye.at - r.seen[i].at, eye.back)
    r.seen[i].small = r.seen[i].radius * scale < SmallRadius * depth
    r.seen[i].coarse = r.isCoarse(i, scale / depth)

proc drawBatches(r: var Renderer; pass: RenderPass; rays: bool; view: View) =
  if Bodies in r.skip: return
  for b in 0..<len(r.batches):
    let run = r.runs[view][b]
    let (shape, look) = (r.batches[b].shape, r.batches[b].look)
    if run.count > 0 and r.looks[look].look.rays == rays and
        not (r.looks[look].look.opens and len(r.openings) > 0):
      r.useLook(pass, look, r.looks[look].look.kind,
        r.shapes[shape].skinned)
      r.drawBody(pass, shape, false, run.first, run.count)

proc drawOpenFloor(r: var Renderer; pass: RenderPass; view: View) =
  ## The floor around what is left out.
  proc mark(r: Renderer; pass: RenderPass; reference: uint8) =
    SDL_BindGPUGraphicsPipeline(pass, r.pipelines.handle(r.openPipe))
    SDL_SetGPUStencilReference(pass, reference)
    var rows = SDL_GPUBufferBinding(buffer: r.openStream.buffer)
    SDL_BindGPUVertexBuffers(pass, 0, addr rows, 1)
    SDL_DrawGPUPrimitives(pass, 3, uint32(len(r.openings) div OpenRows), 0, 0)
  r.mark(pass, OpenMark)
  SDL_SetGPUStencilReference(pass, 0)
  for b in 0..<len(r.batches):
    let run = r.runs[view][b]
    let (shape, look) = (r.batches[b].shape, r.batches[b].look)
    if run.count > 0 and r.looks[look].look.opens:
      r.useLook(pass, look, Solid, r.shapes[shape].skinned)
      r.drawBody(pass, shape, false, run.first, run.count)
  r.mark(pass, 0)

proc drawTiles(r: Renderer; commands: GpuCommands; pipe: PipelineId;
    source, target: Canvas) {.raises.} =
  var tiles = SDL_GPUColorTargetInfo(texture: target.texture,
    load_op: SDL_GPU_LOADOP_DONT_CARE, store_op: SDL_GPU_STOREOP_STORE,
    cycle: true)
  let pass = SDL_BeginGPURenderPass(commands, addr tiles, 1, nil)
  if pass == nil: raise Failure
  SDL_BindGPUGraphicsPipeline(pass, r.pipelines.handle(pipe))
  var binding = sampled(r, source)
  SDL_BindGPUFragmentSamplers(pass, 0, addr binding, 1)
  SDL_DrawGPUPrimitives(pass, 3, 1, 0, 0)
  SDL_EndGPURenderPass(pass)

proc drawWho(r: var Renderer; commands: GpuCommands; view: View;
    width, height: int) {.raises.} =
  ## Which outlined figure is where.
  let rims = r.outlines[view == Eye]
  let reach = max(rims[Rims.Seen].reach, rims[Front].reach)
  if reach == 0 and r.hole.w <= 0.01: return
  var who = SDL_GPUColorTargetInfo(texture: r.figures.who.texture,
    load_op: SDL_GPU_LOADOP_CLEAR, store_op: SDL_GPU_STOREOP_STORE,
    cycle: true)
  var depth = SDL_GPUDepthStencilTargetInfo(texture: r.figures.depth.texture,
    clear_depth: 1, load_op: SDL_GPU_LOADOP_CLEAR,
    store_op: SDL_GPU_STOREOP_STORE,
    stencil_load_op: SDL_GPU_LOADOP_DONT_CARE,
    stencil_store_op: SDL_GPU_STOREOP_DONT_CARE, cycle: true)
  let pass = SDL_BeginGPURenderPass(commands, addr who, 1, addr depth)
  if pass == nil: raise Failure
  r.bindBuffers(pass)
  var buffers: array[3, SDL_GPUBufferPtr] = [r.instanceStream.buffer,
    r.rowStream.buffer, r.paintStream.buffer]
  SDL_BindGPUFragmentStorageBuffers(pass, 0, addr buffers[0], 3)
  setPort(pass, width, height, 1)
  if view == Eye:
    r.drawSingles(pass, Who,
      proc(s: Seen): bool {.nimcall.} = s.outline and not s.front, view)
    setPort(pass, width, height, FrontDepth)
    r.drawSingles(pass, Who,
      proc(s: Seen): bool {.nimcall.} = s.outline and s.front, view)
  else:
    r.drawSingles(pass, Who, proc(s: Seen): bool {.nimcall.} = s.outline,
      view)
  SDL_EndGPURenderPass(pass)

  var you = 0
  for i in r.single:
    if r.seen[i].yours and r.seen[i].outline: you = r.seen[i].mark
  if r.outlines[view == Eye][Front].reach > 0 and you > 0:
    # In front of everything it has a higher one, see `who.frag`.
    for i in r.single:
      if r.seen[i].mark == you and r.seen[i].front: you += 128
  let around = (reach + TileSize) div TileSize
  pushFragmentUniform(commands, 0, vec4(float32(around), float32(you) / 255,
    0, 0))
  r.drawTiles(commands, r.tilePipe, r.figures.who, r.figures.tiles)
  r.drawTiles(commands, r.spreadPipe, r.figures.tiles, r.figures.spread)
  pushFragmentUniform(commands, 0, r.lighting.sheet)

proc drawRims(r: var Renderer; pass: RenderPass; view: View; kind: Rims) =
  ## Outlines, and silhouettes of what walls hide.
  if r.outlines[view == Eye][kind].reach == 0: return
  SDL_BindGPUGraphicsPipeline(pass, r.pipelines.handle(
    if kind == Behind: r.behindPipe else: r.rimPipe))
  var maps = [
    sampled(r, r.figures.depth),
    sampled(r, r.figures.who),
    sampled(r, r.figures.spread)]
  SDL_BindGPUFragmentSamplers(pass, 0, addr maps[0], 3)
  var rows = SDL_GPUBufferBinding(buffer: r.outlineStream.buffer)
  SDL_BindGPUVertexBuffers(pass, 0, addr rows, 1)
  var indices = SDL_GPUBufferBinding(buffer: r.corners)
  SDL_BindGPUIndexBuffer(pass, addr indices, SDL_GPU_INDEXELEMENTSIZE_32BIT)
  # The eye's three come first.
  let first = ord(kind) + (if view == Eye: 0 else: OutlineKinds)
  SDL_DrawGPUIndexedPrimitives(pass, 6, 1, 0, 0, uint32(first))
  inc r.counts.drawCalls

proc drawBehind(r: var Renderer; commands: GpuCommands; pass: RenderPass;
    width, height: int) =
  ## Figures seen through walls: silhouettes, but yours in full.
  if r.hole.w > 0.01:
    let hole = WindowUniform(hole: r.hole, wide: r.holeWide)
    pushVertexUniform(commands, 1, hole)
    pushFragmentUniform(commands, 1, hole)
    SDL_BindGPUGraphicsPipeline(pass, r.pipelines.handle(r.windowPipe))
    var who = sampled(r, r.figures.who)
    SDL_BindGPUFragmentSamplers(pass, 0, addr who, 1)
    var indices = SDL_GPUBufferBinding(buffer: r.corners)
    SDL_BindGPUIndexBuffer(pass, addr indices, SDL_GPU_INDEXELEMENTSIZE_32BIT)
    SDL_DrawGPUIndexedPrimitives(pass, 6, 1, 0, 0, 0)
  r.drawRims(pass, Eye, Behind)
  if r.outlines[true][Front].reach > 0:
    r.bindMaps(pass)
    setPort(pass, width, height, FrontDepth)
    # Effects in the air leave a reference that no body passes.
    SDL_SetGPUStencilReference(pass, FigureMark)
    r.drawSingles(pass, Solid, front, Eye)
    r.drawSingles(pass, Line, front, Eye)
    setPort(pass, width, height, 1)
    r.drawRims(pass, Eye, Front)

proc drawScene(r: var Renderer; commands: GpuCommands; view: View;
    width, height: int) {.raises.} =
  let night = r.lighting.sheet.sweep.z < -900 and
    r.lighting.sheet.sweep.w == 0
  let corner = view == Inset
  let colors = if corner: r.inset.color.texture else: r.target.color.texture
  let resolved = if corner: r.inset.resolved.texture
    else: r.target.resolved.texture
  let depths = if corner: r.inset.depth.texture else: r.target.depth.texture
  var color = SDL_GPUColorTargetInfo(texture: colors,
    clear_color: if night: SDL_FColor(r: 0.078, g: 0.063, b: 0.2, a: 1)
      else: SDL_FColor(r: 1, g: 0.984, b: 0.941, a: 1),
    load_op: SDL_GPU_LOADOP_CLEAR, store_op: SDL_GPU_STOREOP_RESOLVE,
    resolve_texture: resolved, cycle: true,
    cycle_resolve_texture: true)
  var depth = SDL_GPUDepthStencilTargetInfo(texture: depths,
    clear_depth: 1, load_op: SDL_GPU_LOADOP_CLEAR,
    store_op: SDL_GPU_STOREOP_DONT_CARE,
    stencil_load_op: SDL_GPU_LOADOP_CLEAR,
    stencil_store_op: SDL_GPU_STOREOP_DONT_CARE, cycle: true)
  r.drawWho(commands, view, width, height)
  let pass = SDL_BeginGPURenderPass(commands, addr color, 1, addr depth)
  if pass == nil: raise Failure
  setPort(pass, width, height, 1)
  r.bindBuffers(pass)
  r.bindMaps(pass)
  func solid(s: Seen): bool {.nimcall.} = not s.ghost
  func ghostly(s: Seen): bool {.nimcall.} = s.ghost
  # What hides most comes first, the floor last.
  r.drawBatches(pass, rays = false, view)
  SDL_SetGPUStencilReference(pass, FigureMark)
  r.drawSingles(pass, Solid, solid, view)
  SDL_SetGPUStencilReference(pass, 0)
  if len(r.openings) > 0: r.drawOpenFloor(pass, view)
  r.drawBatches(pass, rays = true, view)
  if Sky notin r.skip:
    SDL_BindGPUGraphicsPipeline(pass, r.pipelines.handle(r.skyPipe))
    pushFragmentUniform(commands, 1, r.skyWet)
    SDL_DrawGPUPrimitives(pass, 3, 1, 0, 0)
  r.drawEffects(pass, Ground)
  r.bindMaps(pass)
  for b in 0..<len(r.batches):
    let run = r.runs[view][b]
    let look = r.batches[b].look
    if run.count > 0 and r.looks[look].look.hasPen and
        Lines notin r.skip:
      r.useLook(pass, look, Line, r.shapes[r.batches[b].shape].skinned)
      r.drawStrokes(pass, r.batches[b].shape, run.coarse, run.first,
        run.count)
  r.drawSingles(pass, Line, solid, view)
  r.drawSingles(pass, Veil, ghostly, view)
  SDL_SetGPUStencilReference(pass, 0)
  r.drawSingles(pass, Solid, ghostly, view)
  r.drawSingles(pass, Line, ghostly, view)
  r.drawRims(pass, view, Seen)
  r.drawEffects(pass, Air)
  # Who is behind what holds for the eye only, so a corner has no silhouettes.
  if view == Eye: r.drawBehind(commands, pass, width, height)
  # At depth 0 nothing is in front.
  setPort(pass, width, height, 0)
  r.drawEffects(pass, Top)
  SDL_EndGPURenderPass(pass)

proc openTarget(r: Renderer; w, h: int): Target {.raises.} =
  result = Target(color: openCanvas(r.device, w, h, SceneFormat,
      SDL_GPU_TEXTUREUSAGE_COLOR_TARGET, Samples),
    resolved: openCanvas(r.device, w, h, SceneFormat, Painted),
    depth: openCanvas(r.device, w, h, r.depthFormat,
      SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET, Samples))

proc drawCorner(r: var Renderer; commands: GpuCommands; corner: Corner)
    {.raises.} =
  ## The scene again, into a part of the picture.
  let k = r.pixelsPerPoint * r.sharpness
  let (x, y) = (int(floor(corner.box.x * k + 0.5)),
    int(floor(corner.box.y * k + 0.5)))
  let w = int(floor((corner.box.x + corner.box.w) * k + 0.5)) - x
  let h = int(floor((corner.box.y + corner.box.h) * k + 0.5)) - y
  let (x0, y0) = (max(x, 0), max(y, 0))
  let x1 = min(x + w, r.target.resolved.width)
  let y1 = min(y + h, r.target.resolved.height)
  if x1 <= x0 or y1 <= y0: return
  if r.inset.color.width < w or r.inset.color.height < h:
    let (wide, high) = (max(w, r.inset.color.width), max(h, r.inset.color.height))
    close(r.device, r.inset)
    r.inset = r.openTarget(wide, high)
  r.lighting.aimSheet(corner.eye, w, h, float64(k), float64(r.sharpness))
  pushVertexUniform(commands, 0, r.lighting.sheet)
  pushFragmentUniform(commands, 0, r.lighting.sheet)
  r.findSmall(corner.eye, h)
  r.drawScene(commands, Inset, w, h)
  let copy = SDL_BeginGPUCopyPass(commands)
  var here = SDL_GPUTextureLocation(texture: r.inset.resolved.texture,
    x: uint32(x0 - x), y: uint32(y0 - y))
  var there = SDL_GPUTextureLocation(texture: r.target.resolved.texture,
    x: uint32(x0), y: uint32(y0))
  SDL_CopyGPUTextureToTexture(copy, addr here, addr there, uint32(x1 - x0),
    uint32(y1 - y0), 1, false)
  SDL_EndGPUCopyPass(copy)

proc drawFrame(r: var Renderer; commands: GpuCommands; texture: GpuTexture;
    width, height: int) {.raises.} =
  ## Fits the scene to the window and lays the HUD over it.
  let fit =
    if r.target.resolved.width == width and
      r.target.resolved.height == height: Copy
    elif r.target.resolved.width > width: Shrink
    else: Enlarge
  need r.pipelines, r.fitPipes[fit]
  var color = SDL_GPUColorTargetInfo(texture: texture,
    load_op: SDL_GPU_LOADOP_DONT_CARE, store_op: SDL_GPU_STOREOP_STORE)
  let pass = SDL_BeginGPURenderPass(commands, addr color, 1, nil)
  if pass == nil: raise Failure
  let (w, h) = (r.target.resolved.width, r.target.resolved.height)
  pushFragmentUniform(commands, 0, vec4(float32(w), float32(h),
    float32(width), float32(height)))
  SDL_BindGPUGraphicsPipeline(pass, r.pipelines.handle(r.fitPipes[fit]))
  var picture = sampled(r, r.target.resolved)
  SDL_BindGPUFragmentSamplers(pass, 0, addr picture, 1)
  SDL_DrawGPUPrimitives(pass, 3, 1, 0, 0)

  if len(r.hudRuns) > 0:
    need r.pipelines, r.hudPipe
    let k = r.pixelsPerPoint
    let screen = vec4(float32(width) / k, float32(height) / k, k, 0)
    pushVertexUniform(commands, 0, screen)
    pushFragmentUniform(commands, 0, screen)
    SDL_BindGPUGraphicsPipeline(pass, r.pipelines.handle(r.hudPipe))
    var rows = SDL_GPUBufferBinding(buffer: r.hudStream.buffer)
    SDL_BindGPUVertexBuffers(pass, 0, addr rows, 1)
    var edges: array[1, SDL_GPUBufferPtr] = [r.edgeStream.buffer]
    SDL_BindGPUFragmentStorageBuffers(pass, 0, addr edges[0], 1)
    var indices = SDL_GPUBufferBinding(buffer: r.corners)
    SDL_BindGPUIndexBuffer(pass, addr indices, SDL_GPU_INDEXELEMENTSIZE_32BIT)
    for run in r.hudRuns:
      var clip = SDL_Rect(x: 0, y: 0, w: cint(width), h: cint(height))
      if run.clip.w > 0:
        let (x0, y0) = (clamp(int(run.clip.x * k), 0, width),
          clamp(int(run.clip.y * k), 0, height))
        let (x1, y1) = (clamp(int((run.clip.x + run.clip.w) * k), x0, width),
          clamp(int((run.clip.y + run.clip.h) * k), y0, height))
        clip = SDL_Rect(x: cint(x0), y: cint(y0), w: cint(x1 - x0),
          h: cint(y1 - y0))
      if clip.w > 0 and clip.h > 0:
        SDL_SetGPUScissor(pass, addr clip)
        var letters = sampled(r.pictures[int(run.picture)], r.sampler)
        SDL_BindGPUFragmentSamplers(pass, 0, addr letters, 1)
        SDL_DrawGPUIndexedPrimitives(pass, 6, uint32(run.count), 0, 0,
          uint32(run.first))
        inc r.counts.drawCalls
  SDL_EndGPURenderPass(pass)

proc sizeTargets(r: var Renderer; width, height: int) {.raises.} =
  let w = max(1, int(float32(width) * r.sharpness + 0.5))
  let h = max(1, int(float32(height) * r.sharpness + 0.5))
  if r.target.color.width != w or r.target.color.height != h:
    close(r.device, r.target)
    r.target = r.openTarget(w, h)
    # Corners are parts of the window, so they fit too.
    close(r.device, r.figures)
    r.figures = Figures(
      who: openCanvas(r.device, w, h, SceneFormat, Painted),
      tiles: openCanvas(r.device, w div TileSize + 1, h div TileSize + 1,
        SceneFormat, Painted),
      spread: openCanvas(r.device, w div TileSize + 1, h div TileSize + 1,
        SceneFormat, Painted),
      depth: openCanvas(r.device, w, h, ShadowFormat, ShadowUse))
  if r.sunMap.width != r.shadowSize:
    close(r.device, r.sunMap)
    close(r.device, r.lampMap)
    r.sunMap = openCanvas(r.device, r.shadowSize, r.shadowSize, ShadowFormat, ShadowUse)
    r.lampMap = openCanvas(r.device, r.shadowSize, r.shadowSize, ShadowFormat, ShadowUse)

proc needPipes(r: var Renderer) {.raises.} =
  ## Opens what this frame draws with, if it isn't open.
  for b in 0..<len(r.batches):
    if len(r.batches[b].members) > 0:
      let l = r.batches[b].look
      let skinned = r.shapes[r.batches[b].shape].skinned
      r.needPipe(l, r.looks[l].look.kind, skinned)
      r.needPipe(l, Shadow, skinned)
      if r.looks[l].look.hasPen: r.needPipe(l, Line, skinned)
  for k in 0..<len(r.single):
    let s = r.seen[r.single[k]]
    let skinned = r.shapes[s.shape].skinned
    let hasPen = r.looks[s.look].look.hasPen
    if s.ghost: r.needPipe(s.look, Veil, skinned)
    r.needPipe(s.look, Solid, skinned)
    if s.shadow: r.needPipe(s.look, Shadow, skinned)
    if hasPen: r.needPipe(s.look, Line, skinned)
    if s.outline:
      r.needPipe(s.look, Who, skinned)
  for layer in EffectLayer:
    for n in 0..<len(r.effectLists[layer].runs):
      need r.pipelines, r.effects[r.effectLists[layer].runs[n].effect].pipe
  need r.pipelines, r.skyPipe
  need r.pipelines, r.tilePipe
  need r.pipelines, r.spreadPipe
  need r.pipelines, r.rimPipe
  need r.pipelines, r.behindPipe
  if len(r.openings) > 0: need r.pipelines, r.openPipe
  if r.hole.w > 0.01: need r.pipelines, r.windowPipe

proc render(r: var Renderer; commands: var GpuCommands; eye: Eye; dt: float64;
    corner: Corner; texture: GpuTexture; width, height: int) {.raises.} =
  r.counts = Counts(figures: len(r.instances))
  r.sizeTargets(width, height)
  r.lighting.aimSheet(eye, r.target.color.width, r.target.color.height,
    float64(r.sharpness * r.pixelsPerPoint), float64(r.sharpness))
  r.lighting.aimShadows(eye, r.shadowSize)
  r.findHidden(eye, dt)
  r.findSmall(eye, r.target.color.height)
  r.needPipes()
  shrink r.visible, 0
  r.listView(Eye, sightOf(eye))
  r.coarsen(Eye, eye, r.target.color.height)
  var corner = corner
  let doubled = corner.box.w > 0 and corner.box.h > 0
  shrink r.outlineRows, 0
  r.listOutlines(Eye, eye, r.target.color.width, r.target.color.height)
  if doubled:
    corner.eye.aspect = corner.box.w / corner.box.h
    r.listView(Inset, sightOf(corner.eye))
    r.coarsen(Inset, corner.eye,
      int(corner.box.h * r.pixelsPerPoint * r.sharpness))
    r.listOutlines(Inset, corner.eye,
      int(corner.box.w * r.pixelsPerPoint * r.sharpness),
      int(corner.box.h * r.pixelsPerPoint * r.sharpness))
  if r.lighting.sunEye.used:
    r.listView(Sun, sightOf(r.lighting.sunEye.matrix))
  const Lamps = [Moonlamp, Lamp1, Lamp2]
  for n in 0..<LampTiles:
    if r.lighting.lampEyes[n].used:
      r.listView(Lamps[n], sightOf(r.lighting.lampEyes[n].matrix))

  r.began = SDL_GetPerformanceCounter()
  let copy = SDL_BeginGPUCopyPass(commands)
  r.instanceStream.refill(copy, r.instances)
  r.rowStream.refill(copy, r.rows)
  r.visibleStream.refill(copy, r.visible)
  if r.paintsSent != len(r.paints):
    r.paintStream.refill(copy, r.paints)
    r.paintsSent = len(r.paints)
  for layer in EffectLayer:
    r.effectLists[layer].stream.refill(copy, r.effectLists[layer].rows)
  r.hudStream.refill(copy, r.hudRows)
  r.edgeStream.refill(copy, r.edges)
  r.openStream.refill(copy, r.openings)
  r.outlineStream.refill(copy, r.outlineRows)
  SDL_EndGPUCopyPass(copy)
  r.lap(commands, Upload)

  pushVertexUniform(commands, 0, r.lighting.sheet)
  pushFragmentUniform(commands, 0, r.lighting.sheet)
  if r.lighting.sunEye.used and Sun notin r.skip:
    let matrix = r.lighting.sunEye.matrix
    r.drawShadows(commands, Sun, matrix, 0, 0, r.shadowSize, true)
  r.lap(commands, SunShadow)
  let tile = r.shadowSize div 2
  var clear = true
  for n in 0..<LampTiles:
    if r.lighting.lampEyes[n].used and Part.Lamps notin r.skip:
      let matrix = r.lighting.lampEyes[n].matrix
      r.drawShadows(commands, Lamps[n], matrix, (n and 1) * tile,
        (n shr 1) * tile, tile, clear)
      clear = false
  r.lap(commands, LampShadows)
  r.drawScene(commands, Eye, r.target.color.width,
    r.target.color.height)
  r.lap(commands, Main)
  if doubled: r.drawCorner(commands, corner)
  r.lap(commands, Inset)
  r.drawFrame(commands, texture, width, height)
  r.lap(commands, Final)

proc finish*(r: var Renderer; eye: Eye; dt: float64; corner = Corner())
    {.raises.} =
  ## Draws everything added since `begin` and shows it in the window. `corner`
  ## is a second view over it, under the HUD.
  var commands = openCommands(r.device)
  if r.window == nil:
    r.render(commands, eye, dt, corner, r.frame.texture, r.frame.width,
      r.frame.height)
  else:
    var texture: SDL_GPUTexturePtr = nil
    var w, h = 0'u32
    if not SDL_WaitAndAcquireGPUSwapchainTexture(commands, r.window,
        addr texture, addr w, addr h):
      discard SDL_CancelGPUCommandBuffer(commands)
      raise Failure
    # No picture: the window is minimized.
    if texture != nil:
      r.render(commands, eye, dt, corner, texture, int(w), int(h))
  submit(commands)

proc finishAndRead*(r: var Renderer; eye: Eye; dt: float64;
    corner = Corner()): seq[uint8] {.raises.} =
  ## Like `finish` for a renderer without a window, and returns the picture:
  ## RGBA bytes, rows from the top.
  var commands = openCommands(r.device)
  r.render(commands, eye, dt, corner, r.frame.texture, r.frame.width,
      r.frame.height)
  result = readCanvas(r.device, commands, r.frame)

proc wait*(r: Renderer) =
  ## Until the GPU has nothing left to do; for measuring.
  discard SDL_WaitForGPUIdle(r.device)
