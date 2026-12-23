## The whole program: first without a window, then as somebody plays it.

import std/syncio
import app/[game, window]

proc main() {.raises.} =
  testGame()
  testWindow()
  echo "ok"

try: main()
except ErrorCode as e: quit "failed: " & $e
