## The sound system, and what a player hears of a match.

import std/syncio
import sound/[director, mixer]

proc main() {.raises.} =
  testMixer()
  testDirector()
  echo "ok"

try: main()
except ErrorCode as e: quit "failed: " & $e
