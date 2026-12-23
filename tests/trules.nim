## The rules of the game, against numbers worked out by hand: what they stand on,
## the systems, every item, and each hero.

import std/syncio
import ../game/defs
import rules/[basics, digby, ground, halley, items, khep, laika, mira, moss, newt, nox, sixes,
  thump]

testBasics()
testGround()
testItems()
testDigby()
testHalley()
testKhep()
testLaika()
testMira()
testMoss()
testNewt()
testNox()
testThump()
for kind in HeroKind: testSixOf kind
echo "ok"
