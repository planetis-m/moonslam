## Keys and mouse buttons as what they mean in the match. A press is kept until
## a tick has seen it, however short it was.

{.feature: "staticContracts".}

import std/math
import kit/[input, types]
import ../core/pools
import ../game/defs
import ../ui/scene

type
  Asked = object
    ## An ability the player wants.
    slot*: Slot
    wasTapped*: bool          ## released at once: the game helps to aim

  Controls* = object
    held*: set[Control]
    taps*: set[Control]       ## what went down since the last tick
    casts*: List[8, Asked]    ## since the last tick
    aiming*: Slot             ## the key held down to aim, or `Basic`
    aimedAt: float32
    walks*: bool              ## the right button leads, with `Mouse`

const TapFor: float32 = 0.2

func controlOf(key: Key; scheme: Scheme; control: var Control): bool =
  ## Whether the key means anything, and what.
  let walks = scheme == Keyboard
  result = true
  case key
  of Key.Up: control = Up
  of Key.Down: control = Down
  of Key.Left: control = Left
  of Key.Right: control = Right
  of Key.Q: control = Q
  of Key.Space: control = Space
  of Key.E, Key.R: control = R
  of Key.Digit1: control = Card1
  of Key.Digit2: control = Card2
  of Key.Digit3: control = Card3
  of Key.Return: control = Confirm
  of Key.Tab: control = Table
  of Key.A: control = if walks: Left else: Attack
  of Key.W:
    control = Up
    result = walks
  of Key.S:
    control = Down
    result = walks
  of Key.D:
    control = Right
    result = walks
  else: result = false

proc drop*(c: var Controls) =
  ## Lets go of everything, when the window or a page takes the keys.
  c.held = {}
  c.aiming = Basic
  c.walks = false

proc forget*(c: var Controls) =
  ## A tick has seen what was pressed.
  c.taps = {}
  c.casts.len = 0

proc press(c: var Controls; control: Control; now: float32; castsOnPress: bool) =
  incl c.held, control
  incl c.taps, control
  case control
  of Q, R:
    let slot = if control == Q: Slot.Q else: R
    if castsOnPress: add c.casts, Asked(slot: slot, wasTapped: true)
    else:
      c.aiming = slot
      c.aimedAt = now
  of Space: add c.casts, Asked(slot: Space)
  of Attack: c.aiming = Basic              # changes their mind
  else: discard

proc release(c: var Controls; control: Control; now: float32) =
  excl c.held, control
  if (control == Q and c.aiming == Q) or (control == R and c.aiming == R):
    add c.casts, Asked(slot: c.aiming, wasTapped: now - c.aimedAt <= TapFor)
    c.aiming = Basic

proc press*(c: var Controls; key: Key; now: float32; settings: Settings) =
  var control = Control.Up
  if controlOf(key, settings.scheme, control): press c, control, now, settings.castOnPress

proc release*(c: var Controls; key: Key; now: float32; settings: Settings) =
  var control = Control.Up
  if controlOf(key, settings.scheme, control): release c, control, now

proc press*(c: var Controls; button: MouseButton; now: float32; settings: Settings) =
  case button
  of MouseButton.Left: press c, Attack, now, settings.castOnPress
  of MouseButton.Right:
    if settings.scheme == Mouse: c.walks = true
    else: press c, Q, now, settings.castOnPress
  else: discard

proc release*(c: var Controls; button: MouseButton; now: float32; settings: Settings) =
  case button
  of MouseButton.Left: release c, Attack, now
  of MouseButton.Right:
    c.walks = false
    if settings.scheme == Keyboard: release c, Q, now
  else: discard

func isAiming*(c: Controls; now: float32): bool =
  ## Whether the key is held long enough to show where the cast goes.
  c.aiming != Basic and now - c.aimedAt > TapFor

func stick*(c: Controls): Vec2 =
  ## Where the walking keys point, right and up, at most 1 long.
  let x = float32(ord(Right in c.held) - ord(Left in c.held))
  let y = float32(ord(Up in c.held) - ord(Down in c.held))
  let size = sqrt(x * x + y * y)
  result = if size > 0: Vec2(x: x / size, y: y / size) else: Vec2(x: 0, y: 0)

func keyNames*(scheme: Scheme): array[Control, string] =
  ## For a keyboard as in the USA: kit can't ask what a key types.
  result = [Control.Up: "W", Control.Down: "S", Control.Left: "A", Control.Right: "D",
    Control.Attack: "", Control.Q: "Q", Control.Space: "Space", Control.R: "E",
    Card1: "1", Card2: "2", Card3: "3", Confirm: "Enter",
    Table: "Tab"]
  if scheme == Mouse:
    for control in Control.Up..Control.Right: result[control] = ""
    result[Control.Attack] = "A"
