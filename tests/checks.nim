## `check`, with which the tests say what must hold.

import std/syncio

func fail*(file: string; line: int; why: string) {.noreturn, noinline.} =
  {.cast(noSideEffect).}:
    echo file, "(", line, ") doesn't hold", (if len(why) > 0: ": " else: ""), why
    quit 1

template check*(cond: bool; why = "") =
  ## Ends the program unless it holds, and says where.
  if not cond:
    let at = instantiationInfo()
    fail(at.filename, at.line, why)
