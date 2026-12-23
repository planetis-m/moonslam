## Thump's bearing and moves.

import ../../../rig/moves
import ../[bearing, movetext]

let ThumpBearing* = Bearing(quick: 0.85, loose: 0.8, drag: 1.5, weight: 1.35, cadence: 0.62,
    ground: 1.15, lift: 1.1, heels: 0.4, lands: 0, lean: 0.55, low: 0.02,
    wide: 1.5, stagger: 1.2, toesOut: 0.42, breath: 1.6, restless: 0.65, chin: 5,
    stand: "it 0 | hips lean 3 | chest lean -3 | head nod -3 | hands out .7 down .5 fwd .2 elbow 30 palm 34 shrug 5 grip .85 | face corners .35",
    run: """
      land .0   | hips turn -16 tilt 9 down .03 side -.1 lean 4   | chest turn 36 lean 4 tilt 9    | head turn 24 nod -5 tilt 9 | hand out .56 down .26 fwd .85 elbow 30 palm 34 grip .95 shrug 4 | off out .82 down .3 back .8 elbow 26 palm 34 grip .95 shrug 4 | body squash .03
      low  .13  | hips turn -11 tilt -16 down .18 side -.28 lean 6 | chest turn 29 lean 9 tilt -21 | head turn 20 nod -9 tilt -10 | hand out .44 down .16 fwd 1 | off out .76 down .36 back .95 | body squash .1
      high .34  | hips turn 8 tilt -13 up .32 side -.14 lean 2     | chest turn -9 lean 1 tilt -17 | head turn -6 nod -1 tilt -16 | hand out .92 down .36 fwd .2 | off out .86 down .4 fwd .05 | body stretch .06""",
    air: "it 0 | hips lean -8 back .05 | chest lean -16 | head nod 6 | hands mid .26 up 1.05 back .05 elbow 20 grip 1 | leg up .5 fwd .35 out .12 toe 0 | offleg up .3 back .2 out .12 toe 40 | body stretch .08 | face furious",
    idle: @["""
      length 7.4
      a 0   | hand out .7 down .5 fwd .2 | off out .7 down .5 fwd .2
      b 1.9 | hand out .74 down .46 fwd .34 | off out .72 down .52 fwd .06
      c 3.8 | hand out .7 down .52 fwd .08 | off out .7 down .48 fwd .3
      d 5.6 | hand out .76 down .44 fwd .16 | off out .74 down .46 fwd .2""",
    """
      length 12.6
      a 0   | chest lean -3 | head nod -3 tilt 0 | body stretch 0
      b 4.4 | chest lean -2 | head nod -2 tilt 4
      c 6.3 | chest lean -13 | head nod -12 tilt 7 | body stretch .05
      d 8.6 | chest lean -12 | head nod -12 tilt -5 | body stretch .04
      e 10.2 | chest lean 4 | head nod 3 tilt 0 | body squash .03"""])

let ThumpMoves* = [
    says(Attack, """
      turns  length .95  hit .2
      wind   hit*.5   snap  | hips turn -26 back .26 up .08 tilt 8 | chest turn -56 lean -14 tilt 12 | head turn -36 nod -2 | hand out .95 up .42 back .5 elbow 20 grip 1 | off out .62 down .25 fwd .62 grip .9 | body stretch .12 | face lids .4 brows .6 corners -.4 effort .8
      hook   hit      slam  | hips turn 28 fwd .55 down .22 | chest turn 52 lean 24 tilt -14 | head turn 34 nod -10 | hand mid .12 fwd 1.36 down .12 elbow 24 big .25 | off out .8 down .2 back .55 | leg fwd .9 | body squash .12 | face furious
      round  hit+.11  loose | hips turn 34 fwd .2 | chest turn 72 lean 12 tilt -6 | head turn 54 | hand mid -.72 fwd .72 down .15
      heft   hit+.32  soft  | hips turn 8 fwd .05 down .05 | chest turn 14 lean 2 tilt 0 | head turn 10 | hand out .3 down .42 fwd .72 | off out .7 down .5 fwd .1 | body squash 0 | face calm
      home   end      loose | leg home"""),
    says(Second, """
      turns  length 3  hit .2
      wind   hit*.5   snap  | hips turn -26 back .26 up .08 tilt 8 | chest turn -56 lean -14 tilt 12 | head turn -36 nod -2 | hand out .95 up .42 back .5 elbow 20 grip 1 | off out .62 down .25 fwd .62 grip .9 | body stretch .12 | face lids .4 brows .6 corners -.4 effort .8
      hook   hit      slam  | hips turn 28 fwd .55 down .22 | chest turn 52 lean 24 tilt -14 | head turn 34 nod -10 | hand mid .12 fwd 1.36 down .12 elbow 24 big .25 | off out .8 down .2 back .55 | leg fwd .9 | body squash .12 | face furious
      round  hit+.11  loose | hips turn 34 fwd .2 | chest turn 72 lean 12 tilt -6 | head turn 54 | hand mid -.72 fwd .72 down .15
      heft   hit+.3   firm  | hips turn 0 fwd 0 down .03 | chest turn 4 lean -8 tilt 0 | head turn 2 nod -4 | hands out .62 up .56 fwd .2 elbow 40 grip 1 | body stretch .04 | face lids .3 brows .5 corners .3 effort .4
      wait   hit+.7   float | hands out .66 up .6 fwd .16 | leg home
      wait2  hit+1.5  float | hands out .6 up .54 fwd .22
      down   hit+2.3  soft  | chest lean -3 turn 0 | hands out .7 down .4 fwd .2 | body stretch 0 | face calm
      home   end      loose"""),
    says(BigBlow, """
      length 1.15  hit .2
      heave  hit*.5   snap  | hips up .14 back .3 | chest lean -20 | head nod -8 | hands mid .62 up 1.25 back .25 elbow 40 grip 1 | leg up .8 fwd .5 | body stretch .15 | face straining
      smash  hit      slam  | hips down .3 fwd .3 | chest lean 34 | head nod -8 | hands bite mid .85 fwd .95 down .88 big .25 | leg fwd .8 out .3 | offleg out .3 | body squash .2 | face furious
      stay   hit+.16  soft  | chest lean 30 | hands mid .85 fwd .92 down .88 | body squash .1
      up     hit+.44  soft  | hips down .05 fwd 0 | chest lean -4 | head nod -4 | hands out .66 down .45 fwd .5 | body stretch .03 | face corners .7
      home   end      loose | legs home"""),
    says(Q, """
      length 1.05  hit .28
      crouch hit*.25  snap  | hips down .2 | chest lean 8 | hands out .8 down .4 fwd .2 grip 1 | body squash .14
      wide   hit*.66  firm  | hips up .26 back .1 | chest lean -16 | head nod -8 | hands out .8 up .95 back .08 elbow 16 palm 40 grip 1 | leg up .9 fwd .3 | body stretch .22 | face lids -.6 brows .3 mouth .15 corners .2 effort .5
      drum   hit      slam  | hips down .36 fwd .3 | chest lean 4 | head nod 4 | hands mid .6 up .84 fwd .1 elbow 80 big .25 | leg fwd .3 | body squash .3 | face lids .1 brows .6 mouth 1 corners .5 effort 0
      off    hit+.12  loose | hips up .12 | chest lean -14 | hands out .85 up .9 back .1 elbow 20 | body stretch .14
      spread hit+.34  soft | hips up 0 fwd 0 | chest lean -6 | hand out .8 down .45 fwd .25 elbow 20 | off out .8 down .5 fwd .05 elbow 20 | body stretch 0 | face happy
      home   end      loose | leg home"""),
    says(Space, """
      length 1.5  lands .8
      press  .07      snap  | hips down .3 | chest lean 18 | head nod -10 | hands out .7 down .75 back .4 grip 1 | body squash .18 | face brows .4 effort .8
      off    .16      snap  | hips up .1 | chest lean -10 | head nod -6 | hands out .55 up .95 fwd .1 | leg back .6 up .05 toe 60 | offleg back .3 up .02 toe 50 | body stretch .2 flip -14 | face happy
      top    .33      soft | chest lean -8 | hand out .6 up .75 back .3 grip .2 | off out .7 down .5 fwd .35 grip .2 | leg up .5 fwd .5 out .3 toe 10 | offleg up .2 fwd .1 out .3 toe 30 | body flip -56 stretch 0 | face surprised
      flap   hit*.54  soft | hand out .7 down .5 fwd .35 | off out .6 up .75 back .3 | offleg up .5 fwd .5 out .3 toe 10 | leg up .2 fwd .1 out .3 toe 30
      flap2  hit*.65  soft | hand out .6 up .75 back .3 | off out .7 down .5 fwd .35 | leg up .5 fwd .5 out .3 toe 10 | offleg up .2 fwd .1 out .3 toe 30 | body flip -44
      tips   hit*.8   firm | chest lean 6 | head nod 6 | hand out .5 up .95 back .2 | off out .75 up .3 fwd .5 | leg up .3 back .3 out .3 toe 50 | offleg up .1 back .6 out .4 toe 65 | body flip 24 | face hurt
      flop   hit+.02  slam | chest lean -4 | head nod -4 | hand out .6 up .75 fwd .15 grip 0 | off out .85 down .35 fwd .15 grip 0 | legs up .1 out .6 back .1 toe 60 | body flip 90 drop -.2 | face lids 1 mouth .8 corners -1
      push   hit+.26  firm  | body flip 46 drop -.1 | hands out .7 fwd .62 down .1 elbow 40 grip 1 | legs home | face straining
      up     hit+.46  snap  | body flip 0 drop 0 stretch .05 | chest lean -6 | hands out .8 down .2 fwd .2 | face proud
      home   end      loose | legs home"""),
    says(R, """
      length 1.6  hit .8
      one    hit*.21  snap  | hips down .1 | chest lean 4 tilt -8 | hand slam mid .4 up .94 fwd .05 elbow 80 grip 1 | off out .5 up 1.15 elbow 40 grip 1 | body squash .08 | face lids .3 brows .5 effort .5
      two    hit*.4   snap  | chest lean 2 tilt 8 | off slam mid .4 up .94 fwd .05 elbow 80 | hand out .46 up 1.2 elbow 40
      three  hit*.56  snap  | hips up 0 | chest lean 0 tilt -6 | hand slam mid .4 up .94 fwd .05 elbow 80 | off out .4 up 1.2 elbow 50 | body squash 0
      four   hit*.7   snap  | chest lean -4 tilt 5 | off slam mid .4 up .94 fwd .05 elbow 80 | hand out .34 up 1.2 elbow 50 | body stretch .06
      five   hit*.82  snap  | hips up .14 | chest lean -9 tilt -3 | hand slam mid .5 up .96 fwd .05 elbow 80 | off out .3 up 1.2 elbow 60 | body stretch .13 tremble .5
      beat   hit      slam  | hips down .34 fwd .1 | chest lean 6 tilt 0 | head nod 4 | hands mid .6 up .8 fwd .1 elbow 80 big .25 | body squash .28 tremble 0 | face lids .1 brows .6 mouth 1 corners .6 effort 0
      out    hit+.17  snap  | hips up .1 | chest lean -16 | head nod -10 | hands out .85 up .72 back .1 elbow 10 | body stretch .15 | face happy
      hold   hit+.5   float | hips up .06 | chest lean -12 | hands out .9 up .6 | body stretch .08
      home   end      loose"""),
    says(Tour2, """
      length 1.15  hit .42
      wide   hit*.62  firm  | chest lean -12 | head nod -6 | hands wide up .25 back .35 grip 1 | body stretch .1 | face lids -.4 brows .3 effort .4
      clash  hit      slam  | chest lean 4 | head nod -4 | hands mid .5 up .7 fwd .8 big .25 | body squash .12 | face lids .1 brows .6 mouth 1 corners .6
      ring   hit+.12  loose | hands out .75 up .5 fwd .3 | body stretch .05
      home   end      loose"""),
    says(Tour3, """
      length 1.9  hit .5
      rear   hit*.62  firm  | hips up .14 back .2 | chest lean -24 | head nod -8 | hands mid .6 up 1.2 back .5 elbow 30 grip 1 | body stretch .17 | face straining
      end    hit      slam  | hips down .34 | chest lean 28 | head nod -10 | hands bite out .3 down 1 fwd .6 big .25 | body squash .28 | face furious
      down   hit+.2   soft  | chest lean 24 | hands out .3 down 1 fwd .6 | body squash .16
      up     hit+.45  snap  | hips up .1 | chest lean -20 | head nod -14 | hands out .5 up .92 back .1 | body stretch .17 | face happy
      hold   hit+.95  float | chest lean -16 | hands out .6 up .88 | body stretch .1
      home   end      loose"""),
    says(Tap, """
      length .8  hit .18
      raise  hit*.55  snap  | chest lean -9 | head nod -4 | hands out .5 up 1.06 elbow 40 grip 1 | body stretch .08 | face lids -.2 effort .4
      beat   hit      slam  | hips down .22 | chest lean 2 | head nod 2 | hands mid .6 up .84 fwd .1 elbow 80 big .25 | body squash .2 | face lids .1 brows .6 mouth 1 corners .6
      off    hit+.14  loose | hips up 0 | chest lean -8 | hands out .8 up .42 fwd .1 elbow 20 | body stretch .06
      home   end      loose"""),
    says(Solo, """
      length 4.1
      lift   .5       soft  | chest lean -8 | head nod -2 | hand out .34 up 1.05 elbow 60 grip .9 | off out .4 up .8 elbow 60 grip .9 | body stretch .04 | face lids .3 brows .2 corners .6
      one    .85      snap  | chest lean -5 tilt -4 | hand slam mid .4 up .94 fwd .05 elbow 80 | off out .4 up 1.05 | body squash .03
      two    1.2      snap  | chest tilt 4 | off slam mid .4 up .94 fwd .05 elbow 80 | hand out .34 up 1.05
      three  1.55     snap  | chest tilt -4 | hand slam mid .4 up .94 fwd .05 elbow 80 | off out .34 up 1.05
      four   1.72     snap  | chest tilt 2 | off slam mid .4 up .94 fwd .05 elbow 80 | hand out .5 up .9
      hush   2.15     soft  | chest lean -10 tilt 6 | head nod -4 tilt 12 | hands out .66 up .66 fwd .1 elbow 30 | body stretch .05 | face lids .85 corners .8
      listen 2.9      float | chest tilt 7 | hands out .68 up .7
      dum    3.12     slam  | chest lean 0 tilt 0 | head nod 2 tilt 0 | hands mid .6 up .9 fwd .05 elbow 80 | body squash .1 | face lids 0 mouth .5 corners 1
      home   end      loose"""),
    says(Hop, """
      length .8  lands .5
      dip    .04      snap  | hips down .14 | chest lean 8 | hands out .6 down .7 back .2 | body squash .14
      up     .15      snap | chest lean -8 | hand out .5 up .8 grip .2 | off out .7 down .5 fwd .3 grip .2 | leg up .1 back .3 toe 50 | offleg up .3 fwd .3 | body stretch .14 | face surprised
      hang   hit*.62  soft | chest tilt 8 | hand out .7 down .4 fwd .4 | off out .5 up .8 | leg up .4 fwd .4 | offleg up .05 back .3 toe 40 | body stretch .03
      reach  hit-.06  firm | chest tilt 0 | hand out .5 up .7 back .2 | off out .7 down .3 fwd .5 | leg up .05 fwd .3 out .15 toe -5 | offleg up .18 back .1 out .15 toe 25
      land   hit+.07  snap | hips down .3 | chest lean 10 | hand out .6 down .75 fwd .45 | off out .85 up .3 back .3 | legs home | body squash .24 | face lids .5 brows .4
      home   end      loose"""),
    says(Sail, """
      length 1.8  lands 1.1
      hold   hit*.18  firm  | hips lean 6 | chest lean -8 tilt 8 | head nod 6 tilt 4 | hand mid .34 up .94 fwd .05 elbow 80 grip .7 | off wide down .5 fwd .1 grip .2 | leg up .1 back .8 toe 60 | offleg up .5 fwd .8 toe 0 | body flip -16 | face surprised
      walk   hit*.34  soft  | body flip -34 stretch .12 | chest tilt 20 | head tilt 10 | off wide up .95 back .2 | leg up .6 fwd .9 toe 0 | offleg up .1 back .8 toe 60
      walk2  hit*.54  soft  | body flip -26 stretch .04 | chest tilt 5 | head tilt 0 | off wide up .1 back .35 | leg up .1 back .8 toe 60 | offleg up .6 fwd .9 toe 0 | face happy
      walk3  hit*.74  soft  | body flip -8 | chest tilt 19 | head tilt 9 | off wide up .95 back .1 | leg up .6 fwd .9 toe 0 | offleg up .1 back .8 toe 60
      feet   hit-.09  firm | hips lean 0 | chest lean 2 tilt 0 | head nod 0 tilt 0 | hand out .5 up .85 back .15 grip 1 | off out .7 down .3 fwd .55 grip 1 | leg up .05 fwd .35 out .15 toe -5 | offleg up .2 back .1 out .15 toe 25 | body flip 0 stretch .16 | face straining
      land   hit+.06  snap | hips down .34 | chest lean 16 | hand out .5 down .85 fwd .55 | off out .85 up .35 back .4 | legs home | body squash .28 | face lids .6 brows .5 corners -.2
      up     hit+.36  soft | hips down 0 | chest lean -8 | head nod -6 | hand out .7 down .55 fwd .3 | off out .7 down .5 fwd .1 | body stretch .05 | face happy
      home   end      loose"""),
    says(Fall, """
      length 2.5  lands 1.2
      drop   .15      firm  | hips lean 4 | chest lean -4 | head nod -12 | hands out .4 up 1 grip .4 | leg up .3 fwd .3 | offleg up .1 back .2 toe 40 | body stretch .14 | face surprised
      kick   hit*.45  float | hands out .55 up .92 back .1 | leg up .1 back .2 toe 40 | offleg up .4 fwd .3 toe 0
      brace  hit-.08  firm  | chest lean 0 | head nod -4 | hands out .6 up .9 grip 1 | legs up .05 fwd .05 toe 0 | body stretch .22 | face straining
      slam   hit+.05  slam  | hips down .34 | chest lean 20 | head nod 6 | hands bite out .45 down .92 fwd .5 | legs out .3 | body squash .3 | face furious
      stay   hit+.38  soft  | chest lean 15 | head nod -6 | hands out .45 down .92 fwd .5 | body squash .2
      up     hit+.78  firm | hips down 0 | chest lean -12 | head nod -8 | hand out .7 down .45 fwd .3 | off out .7 down .5 fwd .1 | body stretch .08 | face happy
      home   end      loose | legs home"""),
    says(Win, """
      repeat from a  length 2.4
      in     .25      firm  | hips down .1 | hands out .5 up .9 elbow 50 grip 1 | body squash .08 | face happy
      a      .55      snap  | hips side .16 tilt 8 up .05 | chest tilt -8 turn 12 lean -6 | head nod -4 tilt -8 | hand slam mid .4 up .94 fwd .05 elbow 80 | off out .8 up 1 elbow 30 | offleg up .7 out .5 | body stretch .04
      b      .85      snap  | hips side -.16 tilt -8 up .05 | chest tilt 8 turn -12 | head tilt 8 | off slam mid .4 up .94 fwd .05 elbow 80 | hand out .8 up 1 elbow 30 | leg up .7 out .5 | offleg up 0 out .1
      c      1.15     snap  | hips side .16 tilt 8 up .05 | chest tilt -8 turn 12 | head tilt -8 | hand slam mid .4 up .94 fwd .05 elbow 80 | off out .8 up 1 elbow 30 | offleg up .7 out .5 | leg up 0 out .1
      d      1.45     snap  | hips side 0 tilt 0 down .3 | chest tilt 0 turn 0 lean 4 | head nod 2 tilt 0 | hands slam mid .6 up .86 fwd .05 elbow 80 | legs up 0 out .2 | body squash .2 | face mouth 1
      e      1.75     snap  | hips up .1 | chest lean -18 | head nod -12 | hands out .62 up .95 back .1 elbow 10 | body stretch .17 | face happy
      f      2.35     float | hips up .06 | chest lean -14 | hands out .72 up .85 | body stretch .1
      g      2.65     snap  | hips down .14 | chest lean 0 | head nod 0 | hands out .5 up .9 elbow 50 | body squash .1"""),
    says(Lose, """
      repeat from low  length 6
      sigh   .45      soft  | hips up .05 | chest lean -8 | head nod -8 | hands out .55 down .5 | body stretch .06 | face lids .5 brows -.8 mouth .5 corners -.3
      drop   1.1      loose | hips down .3 back .1 | chest lean 14 | head nod 20 | hands out .4 down .9 fwd .4 grip 0 | body squash .16 | face lids .35 brows -1 mouth 0 corners -.8
      low    2.3      float | hips down .3 | chest lean 17 tilt 3 | head nod 22 tilt 4 | hands out .4 down .92 fwd .42 | body squash .16
      lift   4.2      float | chest lean 12 tilt -4 | head nod 12 tilt -3 | hand mid .3 up 1.12 fwd .15 elbow 80 | body squash .1
      tap    4.6      firm  | chest lean 13 | hand mid .3 up .94 fwd .12 elbow 80
      tap2   5        soft  | hand mid .3 up 1.02 fwd .12 elbow 80
      fall   6.1      soft  | hips down .3 | chest lean 16 tilt -2 | head nod 21 tilt -3 | hand out .4 down .92 fwd .42 | body squash .17
      rest   7.4      float | chest lean 14 tilt 0 | head nod 20 tilt 0"""),
    says(Dizzy, """
      repeat from a  length 1.8
      a      .22      soft  | hips side .16 down .06 | chest tilt 8 lean 0 | head tilt 17 nod 0 look 0 | hands out .6 down .72 fwd .1 grip 0 shrug -4 | face dizzy
      b      .44      float | head tilt 0 nod 17
      c      .66      float | hips side .05 fwd .14 | chest tilt 2 lean 9 | head tilt -17 nod 0 | hands out .5 down .7 fwd .4
      d      .88      float | head tilt 0 nod -17
      e      1.12     float | hips side -.16 fwd 0 | chest tilt -8 lean 0 | head tilt 17 nod 0 | hands out .66 down .7 fwd .05
      f      1.34     float | head tilt 0 nod 17
      g      1.56     float | hips side -.05 back .14 | chest tilt -2 lean -9 | head tilt -17 nod 0 | hands out .7 down .66 back .2
      h      1.8      float | head tilt 0 nod -17"""),
    says(Rooted, """
      repeat from heave  length 1.4
      look   .2       firm  | hips down .08 | chest lean 14 | head nod 8 look .6 | hands out .66 down .4 fwd .3 | face surprised
      heave  .55      firm  | hips up .14 side -.2 tilt 8 | chest lean -6 tilt 16 | head nod -6 tilt 5 | hand out .5 down .9 fwd .1 grip 1 | off out .9 up .3 | body stretch .14 tremble .3 | face straining
      give   .88      loose | hips down .18 side 0 tilt 0 | chest lean 8 tilt 0 | head nod 4 tilt 0 | hands out .6 down .6 fwd .3 | body squash .14 tremble 0
      heave2 1.25     firm  | hips up .14 side .2 tilt -8 | chest lean -6 tilt -16 | head nod -6 tilt -5 | off out .5 down .9 fwd .1 grip 1 | hand out .9 up .3 | body stretch .14 tremble .3
      give2  1.58     loose | hips down .18 side 0 tilt 0 | chest lean 8 tilt 0 | head nod 4 tilt 0 | hands out .6 down .6 fwd .3 | body squash .14 tremble 0"""),
    says(Tumble, """
      repeat from a  length .8
      a      .18      loose | hips turn 14 | chest lean -8 turn 18 | head nod -8 | hand wide up .7 grip 0 | off wide down .1 grip 0 | leg up .5 fwd .4 out .3 toe 20 | offleg up .1 back .4 out .3 toe 50 | body stretch .06 | face surprised
      b      .4       loose | hips turn -14 | chest lean 6 turn -18 | head nod 2 | hand wide down .1 | off wide up .7 | leg up .1 back .4 out .3 toe 50 | offleg up .5 fwd .4 out .3 toe 20 | body squash .04"""),
    says(Flat, """
      repeat from a  length .9
      down   .07      firm  | chest lean 10 turn 0 tilt 0 | hips turn 0 | head nod 8 | hands wide up .2 fwd .3 grip 0 | legs up .4 fwd .4 out .3 | body squash .16 | face hurt
      a      .3       soft  | hips turn 16 | chest turn 20 lean 0 | head nod 0 | hand wide fwd .5 up .2 | off wide back .1 up .1 | leg up .6 fwd .5 out .3 toe 20 | offleg up .1 fwd .1 out .3 toe -10 | body squash 0
      b      .75      soft  | hips turn -16 | chest turn -20 | hand wide back .1 up .1 | off wide fwd .5 up .2 | leg up .1 fwd .1 out .3 toe -10 | offleg up .6 fwd .5 out .3 toe 20"""),
    says(Getup, """
      length .85
      curl   end*.2   firm  | hips turn 0 lean -4 | chest lean 20 turn 0 | head nod 12 | hands out .66 down .3 back .3 grip 1 | legs up .7 fwd .6 toe 10 | body squash .12 | face straining
      roll   end*.5   snap  | body flip 10 drop .02 | hips down .3 lean 6 | chest lean 22 | head nod -4 | hands out .4 fwd .8 down .7 | legs home | body squash .14
      up     end*.76  snap  | body flip 0 drop 0 stretch .1 | hips down 0 | chest lean -8 | head nod -8 | hands out .85 down .1 fwd .2 | face brows .5 corners .3
      home   end      loose"""),
    says(PoseStill, """
      repeat from b  length 9
      a      .6       firm  | hips side .1 tilt 5 turn 10 down .03 | chest lean -2 tilt -6 turn -4 | head nod -4 tilt -5 | hand out .55 down .86 fwd .25 elbow 24 grip 1 | off out .5 down .72 fwd .1 elbow 30 grip 1 | offleg out .2 | face proud
      b      2.2      float | hips down .01 | chest lean -8 | head nod -7 tilt -7 | hand down .8 | off down .66 | body stretch .05
      c      4.2      float | hips down .04 | chest lean 0 | head nod -3 tilt -4 | hand down .88 | off down .74 | body stretch 0
      d      6.2      float | hips down .01 | chest lean -8 | head nod -7 tilt -7 | hand down .8 | off down .66 | body stretch .05
      e      7.9      float | hips down .04 | chest lean 0 | head nod -3 tilt -4 | hand down .88 | off down .74 | body stretch 0
      dip    8.25     soft  | hips down .1 | chest lean 9 | head nod 2 | hand down .92 fwd .35 | body squash .08
      cheer  8.6      snap  | hips up .02 | chest lean -12 | head nod -10 | hand out .55 up .98 fwd 0 elbow 20 | body stretch .09 | face happy
      hold   9.2      float | hand up 1.03 | body stretch .06
      drop   9.55     slam  | hips down .1 | chest lean 6 | head nod 0 | hand out .55 down .9 fwd .28 elbow 24 | body squash .1 | face proud
      still  10.2     soft  | hips down .03 | chest lean -1 | head nod -4 | body squash 0
      b2     11.2     float | hips down .01 | chest lean -8 | head nod -7 tilt -7 | hand down .8 fwd .25 | off down .66 | body stretch .05"""),
    says(Land, """
      length .7  hit .03
      down   hit+.06  slam  | hips down .32 | chest lean 14 | head nod 4 | hands out .7 down .7 fwd .4 grip 1 | legs out .22 | body squash .3 | face straining
      stay   hit+.2   soft  | hips down .24 | body squash .18
      up     hit+.42  soft  | hips up .02 | chest lean -8 | head nod -4 | hands out .7 down .5 fwd .2 | body stretch .06 | face calm
      home   end      loose | legs home""")]
