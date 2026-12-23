## The window and what happens in it. The game draws with SDL's GPU API, which
## can't share a window with the `SDL_Renderer` of kit's `openRender`, so this
## reads the events itself.

import kit/[input, sdl, types]
import ../core/pools
import ../ui/scene
import controls

const
  SdlHeader = "<SDL3/SDL.h>"
  AltKeys = 0x0300'u32        # SDL_KMOD_ALT

# Not in kit's bindings yet.
proc SDL_StartTextInput(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_StopTextInput(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowPixelDensity(window: nil ptr SDL_Window): float32
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetDisplayForWindow(window: nil ptr SDL_Window): SDL_DisplayID
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetCurrentDisplayMode(display: SDL_DisplayID): nil ptr SDL_DisplayMode
  {.importc, header: SdlHeader, cdecl.}

type
  Desk* = object
    window*: nil ptr SDL_Window ## nil only in tests
    width*, height*: float32  ## in points
    density*: float32 = 1     ## pixels in a point
    refresh*: float32 = 1'f32 / 60 ## seconds between two pictures of the screen
    isHidden*: bool           ## minimized
    lostKeys*: bool           ## in the last `read`
    isClosed*: bool
    isTyping: bool

proc measure*(d: var Desk) =
  ## Its size and screen now.
  if d.window != nil:
    var x, y = cint(0)
    if SDL_GetWindowSize(d.window, addr x, addr y) and x > 0 and y > 0:
      d.width = float32(x)
      d.height = float32(y)
    let density = SDL_GetWindowPixelDensity(d.window)
    if density > 0: d.density = density
    let mode = SDL_GetCurrentDisplayMode(SDL_GetDisplayForWindow(d.window))
    if mode != nil and mode.refresh_rate > 1: d.refresh = 1 / mode.refresh_rate

proc openDesk*(title: string; width, height: int): Desk {.raises.} =
  var title = title
  let window = SDL_CreateWindow(title.toCString, cint(width), cint(height),
    SDL_WINDOW_RESIZABLE or SDL_WINDOW_HIGH_PIXEL_DENSITY)
  if window == nil: raise Failure
  result = Desk(window: window, width: float32(width), height: float32(height))
  result.measure

proc setTyping*(d: var Desk; on: bool) =
  ## Whether keys also give text, while a field is edited.
  if on != d.isTyping and d.window != nil:
    discard if on: SDL_StartTextInput(d.window) else: SDL_StopTextInput(d.window)
  d.isTyping = on

proc toggleFullscreen(d: Desk) =
  let isFull = (SDL_GetWindowFlags(d.window) and SDL_WINDOW_FULLSCREEN) != 0'u64
  discard SDL_SetWindowFullscreen(d.window, not isFull)

proc close*(d: var Desk) =
  if d.window != nil: SDL_DestroyWindow(d.window)
  d.window = nil

func buttonOf(button: uint8): MouseButton =
  case int(button)
  of 1: MouseButton.Left
  of 2: MouseButton.Middle
  of 3: MouseButton.Right
  of 4: MouseButton.X1
  else: MouseButton.X2

proc forget(ui: var UiInput) =
  ui.moved = false
  ui.down = false
  ui.up = false
  ui.wheel = 0
  ui.keys.len = 0
  ui.repeats = {}
  ui.typed.setLen 0

proc read*(d: var Desk; ui: var UiInput; c: var Controls; plays, clicks: bool;
    now: float32; settings: Settings) =
  ## Everything that happened since the last call. When the player `plays`, keys
  ## also go to the hero, and buttons if it `clicks`; letting go always does.
  ui.forget
  d.lostKeys = false
  var e {.noinit.}: SDL_Event
  while SDL_PollEvent(addr e):
    case e.`type`
    of uint32(SDL_EVENT_QUIT), uint32(SDL_EVENT_WINDOW_CLOSE_REQUESTED): d.isClosed = true
    of uint32(SDL_EVENT_WINDOW_FOCUS_LOST): d.lostKeys = true
    of uint32(SDL_EVENT_WINDOW_MINIMIZED): d.isHidden = true
    of uint32(SDL_EVENT_WINDOW_RESTORED), uint32(SDL_EVENT_WINDOW_MAXIMIZED): d.isHidden = false
    of uint32(SDL_EVENT_WINDOW_MOUSE_ENTER): ui.isHere = true
    of uint32(SDL_EVENT_WINDOW_MOUSE_LEAVE): ui.isHere = false
    of uint32(SDL_EVENT_KEY_DOWN):
      let code = int(e.key.scancode)
      if code <= ord(high(Key)):
        let key = Key(code)
        let isAlt = (uint32(e.key.`mod`) and AltKeys) != 0'u32
        if key == Key.F11 or (key == Key.Return and isAlt):
          if not e.key.repeat: d.toggleFullscreen
        else:
          ui.keys.add key
          if e.key.repeat: ui.repeats.incl key
          elif plays: c.press key, now, settings
    of uint32(SDL_EVENT_KEY_UP):
      let code = int(e.key.scancode)
      if code <= ord(high(Key)):
        c.release Key(code), now, settings
    of uint32(SDL_EVENT_TEXT_INPUT): ui.typed.add fromCString(e.text.text)
    of uint32(SDL_EVENT_MOUSE_MOTION):
      ui.mouse = vec2(e.motion.x, e.motion.y)
      ui.isHere = true
      ui.moved = true
    of uint32(SDL_EVENT_MOUSE_BUTTON_DOWN):
      ui.mouse = vec2(e.button.x, e.button.y)
      let button = buttonOf(e.button.button)
      if button == MouseButton.Left:
        ui.down = true
        ui.isDown = true
      if clicks: c.press button, now, settings
    of uint32(SDL_EVENT_MOUSE_BUTTON_UP):
      let button = buttonOf(e.button.button)
      if button == MouseButton.Left:
        ui.up = true
        ui.isDown = false
      c.release button, now, settings
    of uint32(SDL_EVENT_MOUSE_WHEEL): ui.wheel -= e.wheel.y
    else: discard
