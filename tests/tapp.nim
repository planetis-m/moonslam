## The whole program: first without a window, then as somebody plays it.

import std/syncio
import app/[game, porch, window]

proc main() {.raises.} =
  testPorch()
  testGame()
  testWindow()
  echo "ok"

try: main()
except ErrorCode as e: quit "failed: " & $e
