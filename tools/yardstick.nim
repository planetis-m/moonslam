## Plays whole matches between bots, seeds 1 to 10, without a picture: how long
## each took, who won and how, and what a tick costs. Then the balance: how often
## each side and each hero won, and what they did a match.
##
##   yardstick [matches]
##
## Every match must end; 6,000 of them took 13,300 ticks on average. How often a
## hero wins is only sure to 3 % after 400 matches and to 1 % after 4,000.

import std/[cmdline, monotimes, parseutils, syncio, times]
import ../core/[pools, ticks]
import ../game/[defs, state]
import ../match/match

const MostTicks = 60 * 60 * 20    # twenty minutes

type
  Outcome = object
    ticks: int32
    winner: int8
    ended: bool
    kills: int32
    missed: int               ## what a full pool dropped
    spent: float64            ## microseconds for a tick

  Record = object
    ## Of one hero, over all matches.
    played, won: int
    score: Score

proc play(m: var Match): Outcome =
  while m.phase == Select: m.stepMatch
  let first = m.tick
  let begun = getMonoTime()
  result = Outcome()
  while m.phase != Over and m.tick - first < MostTicks:
    m.decide
    m.stepMatch
    result.missed += m.world.events.missed + m.world.hits.missed
  result.ticks = m.tick - first
  result.spent = float64((getMonoTime() - begun).inNanoseconds) * 1e-3 / float64(result.ticks)
  result.ended = m.phase == Over
  result.winner = m.world.winner
  result.missed += m.world.shots.missed + m.world.zones.missed + m.world.waves.missed +
    m.world.tracks.missed + m.world.props.missed + m.world.lights.missed
  for h in 0..<MaxSeats: result.kills += m.world.heroes[h].score.kills

proc add(r: var Record; score: Score; won: bool) =
  inc r.played
  if won: inc r.won
  r.score.kills += score.kills
  r.score.deaths += score.deaths
  r.score.crabs += score.crabs
  r.score.slams += score.slams
  r.score.kicks += score.kicks

func each(count: int32; played: int): float64 =
  ## A match, to one decimal.
  float64(int(float64(count) / float64(played) * 10 + 0.5)) / 10

proc main() =
  var matches = 10
  if paramCount() > 0: discard parseInt(paramStr(1), matches)
  if matches < 1: quit "yardstick [matches]"
  var records = default(array[HeroKind, Record])
  var wins: array[2, int] = [0, 0]
  var (ticks, ended, missed, spent) = (0, 0, 0, 0.0)
  for seed in 1..matches:
    var m = newMatch(MatchSetup(seed: uint32(seed)))
    let o = m.play
    echo "seed ", seed, ": ", o.ticks, " ticks, windows ", m.world.windows[0], ":",
      m.world.windows[1], ", ", o.kills, " kills, ", o.spent, " us a tick",
      (if o.ended: "" else: ", NOT ENDED")
    ticks += int(o.ticks)
    spent += o.spent
    missed += o.missed
    if o.ended:
      inc ended
      inc wins[o.winner]
    for h in 0..<MaxSeats:
      add records[m.world.heroes[h].kind], m.world.heroes[h].score,
        o.ended and teamOf(h) == o.winner
  echo ended, " of ", matches, " ended; mean ", ticks div matches, " ticks, ",
    spent / float64(matches), " us a tick; ", missed, " dropped by full pools"
  echo "wins: west ", wins[0], ", east ", wins[1]
  echo "hero: matches, won; a match: kills, deaths, slams, kicks, crabs"
  for hero in HeroKind:
    let r = records[hero]
    if r.played > 0:
      echo hero, ": ", r.played, ", ", r.won * 100 div r.played, " %; ",
        each(r.score.kills, r.played), ", ", each(r.score.deaths, r.played), ", ",
        each(r.score.slams, r.played), ", ", each(r.score.kicks, r.played), ", ",
        each(r.score.crabs, r.played)

main()
