## Moss's bearing and moves.

import ../../../rig/moves
import ../[bearing, movetext]

let MossBearing* = Bearing(quick: 0.85, loose: 0.9, drag: 1.5, weight: 1.1, cadence: 0.72,
    ground: 1.1, lift: 1.1, reach: 1.1, heels: 0.5, lands: 0, bounce: 1.2,
    sway: 1.5, twist: 1.1, lean: 0, toesOut: 0.3, breath: 1.7, restless: 0.6, chin: 8,
    stand: "it 0 | hips lean -2 | chest lean -6 turn 5 | head nod -2 tilt 4 turn -4 | face corners .3",
    run: """
      land .0   | hips turn -11 tilt 5 lean -3              | chest turn 13 lean 10 tilt 2 | head nod -10 | body squash .01
      low  .13  | hips turn -7 tilt -19 down .09 lean -1 side -.07 | chest turn 10 lean 15 tilt 5 | head nod -13 tilt -5 | body squash .06
      high .34  | hips turn 6 tilt -8 up .07 lean -4       | chest turn -5 lean 4 tilt 3  | head nod -7 tilt -3  | body stretch .035""",
    air: "it 0 | hips lean 4 | chest lean 14 | head nod 16 | legs1 up .52 fwd .1 out -.04 toe 20 | legs2 up .52 fwd .02 out -.04 toe 20 | body squash .1 | face straining",
    idle: @["""
      length 8.6
      a 0    | hips side -.075 tilt -4 turn 2 | chest tilt 3
      b 2.4  | hips side .08 tilt 4.6 turn -3 | chest tilt -4 turn 4
      c 4.4  | hips side .085 tilt 4 turn -3.4 | chest tilt -3 turn 6
      d 6.8  | hips side -.07 tilt -4 turn 2 | chest tilt 3 turn 0"""])

let MossMoves* = [
    says(Attack, """
      length .85  hit .18
      load   hit*.62  snap  | hips lean -24 back .32 down .1 | chest lean 28 | head nod 10 | body squash .12 | face lids .5 brows .5 effort .5
      fire   hit      slam  | hips lean 12 fwd .38 up .04 | chest lean 20 | head nod -6 | body stretch .13 | face brows .7 effort .8
      past   hit+.1   loose | hips lean 2 fwd .05 | chest lean 12 | head nod 0 | body squash .02
      peer   hit+.3   soft  | hips lean -2 fwd 0 down 0 | chest lean -13 | head nod -6 tilt 8 | body stretch .02 | face corners .5
      home   end      loose"""),
    says(Q, """
      length .95  hit .2
      wind   hit*.62  snap  | hips turn -34 tilt 10 back .05 down .08 | chest turn -8 lean 6 tilt 12 | head turn 10 nod 4 | body squash .08 | face straining
      sling  hit      slam  | hips turn 26 tilt -9 fwd .1 down .02 | chest turn 24 lean 14 tilt -8 | head nod -2 | body stretch .06 | face furious
      past   hit+.12  loose | hips turn 34 tilt -6 fwd .04 | chest turn 36 lean 8
      look   hit+.36  soft  | hips turn 5 tilt 0 fwd 0 | chest turn 6 lean -12 tilt 0 | head nod -4 turn 0 | body squash 0 | face happy
      home   end      loose"""),
    says(Space, """
      length 1.1  hit .06
      in     .06      snap  | hips lean 0 turn 0 tilt 0 | chest lean 0 turn 0 tilt 0 | head nod 0 turn 0 tilt 0 | body squash .1 | face straining
      round  .45      firm  | body squash .04
      out    .72      snap  | chest lean -20 | head nod -6 | body stretch .06 | face surprised
      look   .92      soft  | chest lean -8 | head nod 0 tilt 8 | body stretch 0 | face calm
      home   end      loose"""),
    says(R, """
      length 1.75  hit .35
      draw   hit*.52  firm  | hips down .26 lean 2 | chest lean 16 | head nod 20 | body squash .22 | face lids 1 brows .3
      rise   hit      slam  | hips up .2 lean -16 | chest lean -42 | head nod -6 | body stretch .26 | face brows -.8 mouth .5 corners .4 lids -.3
      hold   hit+.3   float | hips up .13 lean -12 | chest lean -36 | head nod -10 | body stretch .15
      hold2  hit+.75  float | hips up .08 lean -7 | chest lean -28 tilt 6 | head nod -12 tilt 6 | body stretch .08 | face proud
      down   hit+1.05 soft  | hips up 0 lean -2 | chest lean -8 tilt 0 | head nod -2 tilt 0 | body squash .03 | legs home
      home   end      loose"""),
    says(Hop, """
      length .8  lands .5
      dip    .05      snap  | hips down .12 | chest lean 12 | body squash .13
      up     .17      snap  | hips up .03 lean -9 | chest lean -20 | head nod -4 | legs up .34 back .1 toe 20 | body stretch .12 | face surprised
      hang   hit*.62  soft  | hips lean 0 | chest lean -14 | legs up .42 fwd .05 | body stretch .03
      reach  hit-.06  firm  | legs up .05 fwd .05 | chest lean -6
      land   hit+.07  snap  | hips down .16 | chest lean 20 | head nod 8 | body squash .16 | legs home | face lids .5
      home   end      loose"""),
    says(Land, """
      length .7  hit .03
      down   hit+.06  snap  | hips down .18 | chest lean 22 | head nod 8 | body squash .15
      rise   hit+.3   soft  | hips up .02 | chest lean -10 | head nod -4 | body stretch .04
      home   end      loose"""),
    says(Sail, """
      length 1.9  lands 1.18
      up     hit*.16  snap  | hips lean -14 | chest lean -24 | head nod -4 | legs up .3 back .1 toe 20 | body stretch .12 | face surprised
      row    hit*.34  soft  | hips lean -2 tilt 6 | chest lean -18 | legs1 up .3 out .5 fwd .5 toe 0 | legs2 up .15 out .3 back .4 toe 50 | body stretch .02 | face happy
      pull   hit*.52  soft  | hips tilt -6 | chest lean -12 | legs1 up .1 out .2 back .5 toe 50 | legs2 up .35 out .4 fwd .2 toe 10
      row2   hit*.7   soft  | hips tilt 6 | chest lean -18 | legs1 up .3 out .5 fwd .5 toe 0 | legs2 up .15 out .3 back .4 toe 50
      reach  hit-.07  firm  | hips lean 0 tilt 0 | chest lean -6 | legs up .05 fwd .05 out .1 toe 0 | face lids -.3 brows .5 mouth .5
      land   hit+.07  snap  | hips down .2 | chest lean 22 | head nod 8 | body squash .18 | legs home | face lids .6
      rise   hit+.34  soft  | hips up .02 | chest lean -12 | head nod -4 tilt 6 | body stretch .04 | face calm
      home   end      loose"""),
    says(Fall, """
      length 2.5  lands 1.2
      dive   .12      firm  | hips lean 0 | chest lean 0 | head nod 0 look 0 | body stretch .06 | face straining
      slam   hit+.05  slam  | hips down .1 | body squash .26
      bounce hit+.2   snap  | hips down 0 | body stretch .08
      still  hit+.42  soft  | body squash .03
      legs   hit+.66  snap  | hips up .04 | body stretch .07 | chest lean 8 | face surprised
      look   hit+.9   soft  | hips up 0 | chest lean -16 turn 22 | head nod -4 turn 12 look 1 | body stretch 0 | face calm
      look2  end-.1   soft  | chest lean -14 turn -14 | head turn -8
      home   end+.1   loose"""),
    says(Win, """
      repeat from a  length 1.9
      in     .22      firm  | hips down .08 | chest lean 8 | body squash .08 | face happy
      a      .55      snap  | hips tilt 15 up .04 side .1 lean -8 turn 8 | chest tilt -14 lean -26 turn -16 | head tilt -10 nod -4 | leg1 up .5 fwd .25 toe 20 | body stretch .08
      a2     1.02     snap  | hips tilt 0 down .08 side 0 lean 2 turn 0 | chest tilt 0 lean 8 turn 0 | head tilt 0 nod 4 | leg1 fwd .1 | body squash .1
      b      1.5      snap  | hips tilt -15 up .04 side -.1 lean -8 turn -8 | chest tilt 14 lean -26 turn 16 | head tilt 10 nod -4 | offleg1 up .5 fwd .25 toe 20 | body stretch .08
      b2     1.97     snap  | hips tilt 0 down .08 side 0 lean 2 turn 0 | chest tilt 0 lean 8 turn 0 | head tilt 0 nod 4 | offleg1 fwd .1 | body squash .1
      a3     2.45     snap  | hips tilt 15 up .04 side .1 lean -8 turn 8 | chest tilt -14 lean -26 turn -16 | head tilt -10 nod -4 | leg1 up .5 fwd .25 toe 20 | body stretch .08"""),
    says(Lose, """
      repeat from out  length 2
      sigh   .4       soft  | hips up .03 | chest lean -10 | head nod -8 | body stretch .05 | face lids .6 brows -.8 mouth .4 corners -.3
      drop   1.0      loose | hips down .2 lean 3 | chest lean 20 | head nod 14 tilt 5 | body squash .08 | face lids .4 brows -1 mouth 0 corners -.6
      out    2.6      float | hips down .22 | chest lean 23 | head nod 17 tilt 7
      in     4.4      float | hips down .19 | chest lean 18 | head nod 12 tilt 2"""),
    says(PoseStill, """
      repeat from b  length 5
      a      .7       soft  | hips lean -9 tilt 4 turn -6 up .03 | chest lean -34 turn -10 | head nod 2 tilt -4 turn 6 | leg1 up .52 fwd .3 toe 34 | body stretch .05 | face proud
      b      2.7      float | hips lean -10 up .045 | chest lean -38 | head nod 0 tilt -5
      c      4.7      float | hips lean -8 up .02 | chest lean -33 | head nod 3 tilt -2"""),
    says(Dizzy, """
      repeat from a  length 1.5
      a      .32      float | hips side .06 tilt 7 | chest tilt 20 lean 8 turn 22 | head tilt 18 nod 6 turn 10 look 0 | face dizzy
      b      .7       float | hips side 0 tilt 0 | chest tilt 2 lean 24 turn 0 | head tilt 2 nod 10 turn 0
      c      1.07     float | hips side -.06 tilt -7 | chest tilt -20 lean 6 turn -22 | head tilt -18 nod 4 turn -10
      d      1.45     float | hips side 0 tilt 0 | chest tilt -2 lean -16 turn 0 | head tilt -2 nod -10 turn 0"""),
    says(Rooted, """
      repeat from pull  length 1.2
      look   .22      firm  | hips down .06 | chest lean 26 | head nod 22 look .6 | face surprised
      pull   .55      firm  | hips up .08 tilt 9 back .07 lean -9 | chest lean -24 turn -14 | head nod 4 tilt -10 | body stretch .09 tremble .25 | face straining
      sink   .85      loose | hips down .1 tilt 0 back 0 lean 0 | chest lean 18 turn 0 | head nod 10 tilt 0 | body squash .09 tremble 0
      pull2  1.17     firm  | hips up .08 tilt -9 back .07 lean -9 | chest lean -24 turn 14 | head nod 4 tilt 10 | body stretch .09 tremble .25
      sink2  1.47     loose | hips down .1 tilt 0 back 0 lean 0 | chest lean 18 turn 0 | head nod 10 tilt 0 | body squash .09 tremble 0"""),
    says(Tumble, """
      repeat from a  length 1
      a      .2       loose | chest lean 0 | head nod 0 | body squash .04 | face surprised
      b      .6       loose | body squash .02"""),
    says(Flat, """
      repeat from lie  length 1
      down   .07      firm  | chest lean 0 | head nod 0 | body squash .16 | face hurt
      lie    .3       loose | body squash 0
      still  .8       float | body squash .01"""),
    says(Getup, """
      length .8
      legs   end*.35  snap  | hips up .05 | chest lean 6 | body stretch .08 | face lids .3
      up     end*.75  soft  | hips up .02 | chest lean -14 | head nod -4 tilt 8 | body stretch .03 | face brows .4
      home   end      loose""")]
