## How a failure is reported, as in kit: the reason stands in `SDL_GetError()`, and an
## `ErrorCode` is raised.

import kit/sdl

proc fail*(code: ErrorCode; msg: string) {.raises, noreturn.} =
  var msg = msg
  SDL_SetError("%s", toCString(msg))
  raise code
