## Khep's bearing and moves.

import ../../../rig/moves
import ../[bearing, movetext]

let KhepBearing* = Bearing(quick: 0.92, loose: 0.8, drag: 1.3, weight: 1.15, cadence: 0.92,
    ground: 1.1, lift: 1.25, reach: 1.1, heels: 0.6, lean: 0.8, low: 0.05,
    wide: 1.25, toesOut: 0.45, breath: 1.4, restless: 0.75, chin: 12, stand: "it 0 | hips side -.08 turn 8 tilt -7 lean -5 fwd .04 | chest turn 14 lean -15 tilt 8 | head turn -12 nod 7 tilt -3 | hand out .3 down .55 fwd .6 elbow 26 palm 30 grip .3 | off hip out .34 elbow 56 grip .9 | hands2 mid .12 down .3 fwd .5 elbow 30 grip .8 | face proud",
    run: """
      land .0   | hips turn -14 tilt 11 down .07 lean 8 side -.05  | chest turn 12 lean 12 tilt -13 | head nod -12 tilt 7  | hand out .3 down .4 fwd .7 elbow 30 grip .5 | off out .4 down .75 back .1 elbow 26 grip .7 | hands2 mid .1 down .3 fwd .5 grip .8 | body squash .05
      low  .14  | hips turn -9 tilt -10 down .17 lean 11 side -.08 | chest turn 8 lean 19 tilt 13   | head nod -17 tilt -7 | hand out .25 down .3 fwd .8 | off out .45 down .7 back .25 | body squash .09
      high .35  | hips turn 5 tilt -7 up .06 lean 5 side -.05      | chest turn -5 lean 9 tilt 9    | head nod -9 tilt -4  | hand out .36 down .55 fwd .5 | off out .4 down .7 fwd .1 | body stretch .06""",
    air: "it 0 | hips lean 8 | chest lean 26 | head nod -18 | hand out .4 fwd .85 up .08 elbow 34 grip .3 | off out .4 fwd .8 down .3 elbow 34 grip .3 | hands2 mid .4 fwd .7 down .5 grip .3 | leg up .5 fwd .5 out .12 toe 0 | offleg up .3 fwd .25 out .12 toe 20 | body squash .05 | face happy")

let KhepMoves* = [
    says(Attack, """
      turns  length .62  hit .16
      draw   hit*.55  snap  | hips back .16 down .1 lean -6 | chest lean -14 turn -14 | head nod -2 | hands mid .3 fwd .55 grip .1 | body squash .1 | face lids .5 brows .8 effort .9
      hit    hit      slam  | hips fwd .34 down .16 lean 12 | chest lean 40 turn 12 | head nod -30 | hands mid .3 fwd 1.4 grip 0 | leg back .5 | body stretch .14 | face furious
      past   hit+.09  loose | hips fwd .4 | chest lean 48 turn 20
      back   hit+.27  firm  | hips back .06 down .08 lean 0 | chest lean 6 turn 4 | head nod -6 | hands mid .3 fwd .8 | leg home | body stretch 0 | face proud
      home   end      loose"""),
    says(Q, """
      length 1.05  hit .2
      about  hit*.68  firm  | body spin 158 flip -50 squash .1 | hips down .08 lean 14 | chest lean 34 | head nod -10 | hands mid .42 down .9 fwd .7 grip .2 | legs up .2 fwd .1 toe 40 | face lids .4 brows .8 effort 1
      kick   hit      slam  | body snap spin 180 flip -56 stretch .16 | hips up .04 lean 16 | chest lean 34 | head nod -44 | hands bite mid .46 down 1.02 fwd .5 | legs up .3 back .5 toe 70 | face furious
      hang   hit+.1   loose | body flip -60
      down   hit+.34  firm  | body spin 205 flip 0 squash .1 | hips down .16 lean 4 | chest lean 26 | head nod -20 | hands mid .4 down .8 fwd .6 | legs home
      look   hit+.58  soft  | body spin 360 squash 0 | hips up .02 lean 0 | chest lean -4 | head nod -6 | hands home | face proud corners .8
      home   end      loose"""),
    says(Q2, """
      length .8  hit .02
      one    hit+.03  snap  | chest turn -14 tilt -8 lean 2 | head turn 26 tilt 8 nod -8 | off high out .3 up .5 back .5 elbow 60 grip 1 | face calm corners .5
      out1   hit+.07  snap  | off high out .4 up .7 back .3
      two    hit+.14  snap  | off high out .3 up .5 back .5
      out2   hit+.2   snap  | off high out .4 up .7 back .3
      three  hit+.28  snap  | off high out .3 up .5 back .5 | body squash .05
      home   end      loose"""),
    says(Mount, """
      length .55  hit .03
      up     .05      snap  | hips lean -6 | chest lean -14 | hands high fwd .5 | body stretch .16 | legs up .2 | face straining
      on     .19      snap  | hips down .12 lean 30 | chest lean 44 | head nod -36 | hands out .5 down .6 fwd .5 | body squash .14
      home   end      loose"""),
    says(Ride, """
      repeat from a  length 2.6
      lie    .2       firm  | hips down .1 lean 34 | chest lean 46 | head nod -48 | hands out .5 down .6 fwd .5 | hands2 out .5 down .5 | legs up .1 out .3 | body squash 0 | face proud lids .45
      a      .9       float | hips tilt 4 | chest tilt -4 | head turn 8 tilt 3
      b      2.2      float | hips tilt -4 | chest tilt 4 | head turn -8 tilt -3
      a2     3.5      float | hips tilt 4 | chest tilt -4 | head turn 8 tilt 3"""),
    says(RideAttack, """
      length .55  hit .16
      dip    hit*.6   snap  | hips back .1 lean 44 | chest lean 74 | head nod -10 | body squash .1 | legs up .1 out .3 | face lids .4 brows .8 effort .9
      hit    hit      slam  | hips fwd .22 lean 14 | chest lean 6 | head nod -66 | body stretch .14 | face furious
      past   hit+.09  loose | chest lean -8 | head nod -60
      home   end      loose | hips lean 34 | chest lean 46 | head nod -48 | legs up .1 out .3 | body stretch 0"""),
    says(Space2, """
      length .9  lands .42
      push   .06      snap  | hips down .1 lean 10 | chest lean 20 | hands out .4 down .8 back .2 | body squash .12 | face straining
      fly    hit*.45  soft | hips up .04 lean -14 | chest lean -20 | head nod 10 | hand out .4 up .85 fwd .3 grip .1 | off out .6 down .3 back .55 grip .1 | hand2 out .6 down .1 fwd .6 | off2 out .6 down .5 back .4 | leg up .4 fwd .25 out .1 toe 20 | offleg up .15 back .4 out .1 toe 60 | body stretch .14 | face happy
      land   hit+.07  snap | hips down .3 lean 8 | chest lean 34 | head nod -18 | hand out .35 down .85 fwd .5 | off out .65 up .15 back .5 | legs out .2 | body squash .18
      rise   hit+.24  soft  | hips up .03 lean 0 | chest lean -8 | head nod -8 | hands out .3 down .8 | body stretch .04 | face proud
      home   end      loose | legs home"""),
    says(R, """
      length 1.7  hit .3
      open   hit*.62  snap  | hips up .1 back .12 lean -6 | chest lean -30 | head nod 14 | hands high out .5 up .9 back .1 grip 1 | hands2 wide up .4 | body stretch .2 | face straining
      hit    hit      slam  | hips down .14 fwd .2 | chest lean 38 | head nod -16 | hands bite mid .3 fwd 1.1 up .25 big .25 | hands2 mid .2 fwd .8 | body squash .14 | face furious
      burn   hit+.2   firm  | hips back .2 down .06 lean -8 | chest lean -22 turn 30 | head nod -4 turn 26 tilt 10 | hand mid .2 up .5 fwd .7 elbow 60 palm 60 grip 0 | off back .3 out .4 down .4 | leg back .4 | body stretch .1 | face surprised
      shade  hit+.75  soft  | hips back .08 | chest lean -6 turn 22 | head turn 14 nod -8 | hand mid .12 up .52 fwd .5 elbow 70 palm 80 | off out .3 down .5 fwd .6 | face straining corners .5
      home   end      loose | leg home"""),
    says(Catch, """
      length .75  hit .06
      take   hit      slam  | hips back .24 down .16 lean -8 | chest lean -20 | head nod 4 | leg back .6 | offleg back .3 | body squash .16 | face surprised
      hold   hit+.12  firm  | hips back .3 down .2 | chest lean -10 | head nod -8 | face straining effort 1
      push   hit+.34  soft  | hips fwd .04 down .04 lean 4 | chest lean 16 | head nod -14 | legs home | body squash 0 | face proud corners .9
      home   end      loose"""),
    says(Await, """
      repeat from a  length 1.1
      in     .16      firm  | hips down .16 back .06 | chest lean 6 | head nod -10 | hands wide fwd .5 up .05 grip 0 palm -20 | hands2 wide fwd .5 | leg back .3 | body squash .06 | face happy brows .5
      a      .4       soft  | hips down .12 side .05 | hands wide fwd .6 up .16
      b      .95      soft  | hips down .16 side -.05 | hands wide fwd .5 up .02
      a2     1.5      soft  | hips down .12 side .05 | hands wide fwd .6 up .16"""),
    says(Haul, """
      repeat from a  length .92
      about  .3       firm  | body spin 180 flip -30 | hips up .16 lean 26 | chest lean 62 | head nod -44 | hands mid .5 down 1 fwd .5 | face straining effort 1
      a      .5       soft  | body stretch .04 | hips side .05 tilt 5 | chest tilt -5 | head tilt 5
      b      .96      soft  | body squash .04 | hips side -.05 tilt -5 | chest tilt 5 | head tilt -5
      a2     1.42     soft  | body stretch .04 | hips side .05 tilt 5 | chest tilt -5 | head tilt 5"""),
    says(Hop, """
      length .75  lands .5
      dip    .04      snap  | hips down .1 lean 6 | chest lean 16 | hands out .3 down .8 fwd .2 | body squash .12
      up     .16      snap | hips up .04 | chest lean -14 | head nod 4 | hand out .4 up .6 fwd .4 grip .1 | off out .6 down .4 back .4 grip .1 | leg up .12 back .26 toe 50 | offleg up .06 back .12 toe 45 | body stretch .14 | face happy
      hang   hit*.62  soft | chest lean -4 | hand out .45 up .4 fwd .5 | off out .6 down .3 back .4 | leg up .3 fwd .1 | offleg up .22 back .05 toe 30
      land   hit+.06  snap  | hips down .2 | chest lean 24 | head nod -10 | hands out .4 down .7 fwd .3 | body squash .16 | legs home | face calm
      home   end      loose"""),
    says(Rise, """
      repeat from low  length .8
      sink   .35      firm  | hips down .2 | chest lean 34 | head nod -26 | hands out .4 down .85 fwd .5 grip .4 | legs out .16 | body squash .1 | face straining
      low    .9       soft  | hips down .22 | body squash .12 tremble .15 | chest lean 36
      high   1.3      soft  | hips down .14 | body squash .04 tremble .35 | chest lean 30 | head nod -30
      low2   1.7      soft  | hips down .22 | body squash .12 tremble .15 | chest lean 36 | head nod -26"""),
    says(Sail, """
      length 1.85  lands 1.18
      up     hit*.16  snap  | hips lean -6 | chest lean -18 | head nod 8 | hands out .4 up .9 grip .1 | hands2 out .5 down .2 fwd .4 | legs up .1 back .3 toe 50 | body stretch .14 | face surprised
      beat   hit*.32  soft  | body flip -30 stretch .04 | hips lean 8 | chest lean 0 | head nod -20 | hands wide up .7 back .2 grip 0 | hands2 wide down .3 | legs up .3 back .3 toe 40
      beat2  hit*.46  soft  | hands wide down .3 back .1 | hands2 wide up .5 | face happy
      beat3  hit*.6   soft  | body flip -24 | hands wide up .7 back .2 | hands2 wide down .3
      beat4  hit*.74  soft  | body flip -12 | hands wide down .3 back .1 | hands2 wide up .5
      reach  hit-.07  firm | hips lean 0 | chest lean 0 | head nod 4 | hand out .5 up .65 back .2 | off out .5 down .2 fwd .6 | hands2 out .5 down .1 | leg up .05 fwd .28 toe -5 | offleg up .15 back .1 toe 25 | body flip 0 stretch .1
      land   hit+.07  snap  | hips down .3 | chest lean 28 | head nod -10 | hands out .5 down .7 fwd .4 | body squash .18 | legs out .14 | face lids .5 brows .5
      rise   hit+.34  soft  | hips up .02 | chest lean -14 | head nod 4 | hands home | hands2 home | legs home | body stretch .05 | face proud
      home   end      loose"""),
    says(Fall, """
      length 2.1  lands 1.2
      dive   .14      firm | hips lean 20 | chest lean 40 | head nod -10 look 0 | hand out .3 fwd .9 up .3 grip 1 | off out .6 up .4 back .5 grip .2 | hand2 out .5 down .3 back .5 | off2 out .5 down .5 back .5 | leg up .35 back .1 toe 40 | offleg up .15 back .5 toe 60 | body stretch .1 | face furious
      fall   hit*.5   float | chest lean 34 turn 8 | hand out .25 fwd 1 up .15 | off out .6 up .55 back .4 | leg up .4 back .05 | offleg up .18 back .5
      brace  hit-.04  float | hips lean 0 | chest lean -16 | head nod 10 | hands high out .4 back .2 grip 1 | legs up .03 fwd .08 toe -5 | body stretch .2
      slam   hit+.06  slam  | hips down .4 | chest lean 62 | head nod -20 | hands bite out .3 down 1.1 fwd .6 grip 1 | legs out .3 | body squash .26
      hold   hit+.36  soft  | hips down .38 | chest lean 54 | head nod -36 | hands out .3 down 1.05 fwd .6 | body squash .1 | face proud
      rise   hit+.68  firm  | hips up .02 | chest lean -8 | head nod -8 look 1 | hands hip elbow 40 grip .9 | legs home | body stretch .07
      home   end      loose"""),
    says(Win, """
      repeat from a  length 3.2
      in     .25      firm  | hips down .14 | chest lean 20 | head nod 2 | hands mid .3 down .3 fwd .5 | body squash .12 | face happy
      show   .55      snap  | hips up .04 side -.06 turn 14 tilt -6 | chest lean -20 turn 18 tilt 6 | head nod -14 turn -10 | off high out .7 up .7 grip 0 | off2 high out .5 | body stretch .14 | face proud corners 1
      a      1.0      soft  | hips up .02 side -.06 | chest lean -14 turn 18 | head nod -10 turn -10
      look   1.6      soft  | hips side .02 turn 6 tilt 4 | chest lean 6 turn 26 tilt -4 | head nod 6 turn 4 tilt 8 | off out .3 down .1 fwd .6 grip .2 | off2 out .2 down .2 fwd .5 | body stretch 0 | face happy lids .7
      pat    2.2      soft  | chest lean 10 turn 24 | head nod 10
      in2    2.9      firm  | hips down .1 | chest lean 16 turn 10 | off mid .3 down .3 fwd .5 | body squash .08
      up     3.3      snap  | hips up .05 side -.06 turn 14 tilt -6 | chest lean -22 turn 18 tilt 6 | head nod -16 turn -10 tilt 0 | off high out .7 up .7 grip 0 | off2 high out .5 | body stretch .14 | face proud corners 1
      a2     4.2      soft  | hips up .02 side -.06 | chest lean -14 turn 18 | head nod -10 turn -10"""),
    says(Lose, """
      repeat from a  length 3
      sigh   .4       soft  | hips up .02 | chest lean -10 | head nod -12 | hands out .3 down .8 fwd .3 grip 0 | body stretch .05 | face lids .6 brows -.8 corners -.4
      lean   1.1      loose | hips fwd .12 down .12 lean 8 | chest lean 40 | head nod 26 tilt 8 | off in .02 down .9 fwd .3 | body squash .06 | face lids .3 brows -1 corners -.7
      a      2        soft  | hips fwd .12 down .13 | chest lean 42 | head nod 30 tilt 9
      b      3.4      soft  | hips fwd .1 down .11 | chest lean 36 | head nod 24 tilt 6
      a2     5        soft  | hips fwd .12 down .13 | chest lean 42 | head nod 30 tilt 9"""),
    says(Polish, """
      length 5
      look   .5       soft  | hips side .03 tilt 3 | chest lean 14 turn 6 tilt -4 | head nod 10 tilt 12 | face calm lids .7 brows .3
      haa    1.05     soft  | hips fwd .06 down .08 | chest lean 34 tilt 0 | head nod 14 tilt 0 | body squash .06 | face mouth .7 lids .6
      rub    1.5      firm  | hips fwd .04 down .05 | chest lean 28 | head nod 6 tilt -8 | face mouth 0 lids .6 corners .3
      rub2   2.6      soft  | hips side -.05 | chest tilt 5 | head tilt 9
      rub3   3.6      soft  | hips side .03 | chest tilt -5 | head tilt -6
      see    4.1      firm  | hips up .03 back .04 | chest lean -16 tilt 5 | head nod -4 tilt 14 | body stretch .06 | face proud corners 1
      stay   4.7      soft  | chest lean -14 | head tilt 11
      home   end      loose"""),
    says(Rest, """
      repeat from a  length 9
      about  .55      firm  | body spin 172 squash .04 | hips down .06 | chest lean 8 | head nod 6 | hands out .3 down .7 fwd .3 | face calm
      back   1.0      loose | hips back .34 down .1 lean -16 | chest lean -12 | head nod 2 | hand mid -.12 down .2 fwd .5 elbow 40 grip .8 | off mid -.12 down .28 fwd .52 elbow 40 grip .8 | leg fwd .5 | offleg fwd .22 out .06 | body squash .03 | face lids .6
      a      2.2      soft  | head nod -26 turn 10 | hand2 out .3 up .5 fwd .7 grip .2 | off2 mid 0 fwd .6
      one    3.0      firm  | head turn -4 | hand2 out .5 up .7 fwd .6
      two    3.8      firm  | head turn -18 nod -30 | hand2 out .2 up .7 fwd .7
      three  4.6      firm  | head turn -26 | hand2 out .4 up .55 fwd .8
      lost   6.2      soft  | head nod 4 turn 0 tilt 12 | hand2 mid .1 up .1 fwd .6 grip .7 | face lids .35
      again  8.2      soft  | head nod -10 tilt 4 | face lids .6
      a2     11.2     soft  | head nod -26 turn 10 tilt 0 | hand2 out .3 up .5 fwd .7 grip .2"""),
    says(Getup, """
      length .8
      curl   end*.2   firm  | hips lean -6 | chest lean 26 | head nod 16 | hands out .5 fwd .6 grip .6 | legs up .5 fwd .5 | body squash .12 | face straining
      roll   end*.5   snap  | body flip 0 | hips down .24 | chest lean 34 | head nod -14 | hands out .4 down .8 fwd .5 grip .3 | legs home | body squash .12
      up     end*.75  snap  | hips up .03 | chest lean -14 tilt 6 | head nod 2 tilt -10 | hands out .5 down .6 | body stretch .1 | face surprised
      home   end      loose | face calm"""),
    says(PoseStill, """
      repeat from b  length 5.4
      a      .6       soft  | hips side -.07 tilt -7 turn -8 up .02 | chest lean -14 tilt 9 turn -14 | head nod -2 tilt -5 turn 12 | off hip out .34 elbow 56 grip 1 | off2 mid .1 down .1 fwd .6 grip .7 | hand out .2 down .9 grip .8 elbow 20 | hand2 mid .1 down .16 fwd .6 grip .7 | leg out .06 | offleg fwd .22 out .1 toe 0 | face proud corners .7
      b      2.6      float | hips side -.08 up .03 | chest lean -17 | head nod -6 tilt -8 turn 18
      c      4.9      float | hips side -.06 up .01 | chest lean -13 | head nod -1 tilt -4 turn 6"""),
    says(Dizzy, """
      repeat from a  length 1.5
      a      .3       float | hips side .11 down .08 lean 2 | chest tilt 10 lean 12 | head tilt 22 nod 8 turn 16 look 0 | hands out .5 down .6 fwd .2 grip 0 | face dizzy
      b      .68      float | hips side .02 fwd .1 down .1 lean 8 | chest tilt 0 lean 22 | head tilt 2 nod 14 turn 0 | hands out .4 down .6 fwd .4
      c      1.05     float | hips side -.11 fwd 0 down .07 lean 2 | chest tilt -11 lean 10 | head tilt -22 nod 6 turn -16 | hands out .5 down .55 fwd .1
      d      1.42     float | hips side -.02 back .1 down .06 lean -6 | chest tilt 0 lean -8 | head tilt -2 nod -14 turn 0 | hands out .6 down .5
      a2     1.8      float | hips side .11 down .08 lean 2 back 0 | chest tilt 10 lean 12 | head tilt 22 nod 8 turn 16 | hands out .5 down .6 fwd .2"""),
    says(Tumble, """
      repeat from a  length .8
      a      .16      loose | chest lean 20 tilt 8 turn 14 | head nod -10 | hand wide up .3 fwd .4 grip 0 | off out .3 fwd .8 grip 0 | leg up .4 fwd .4 out .1 toe 20 | offleg up .1 back .2 out .2 toe 50 | face surprised
      b      .36      loose | chest lean 26 tilt -8 turn -12 | hand out .3 fwd .8 | off wide up .3 fwd .4 | leg up .1 back .2 out .2 toe 50 | offleg up .4 fwd .4 out .1 toe 20"""),
    says(Flat, """
      repeat from lie  length .5
      down   .07      firm | chest lean 14 tilt 0 turn 0 | head nod 14 | hand out .5 up .65 fwd .5 grip 0 | off out .7 down .4 fwd .5 grip 0 | legs up .3 fwd .3 out .2 toe 10 | body squash .1 | face hurt
      lie    .2       snap  | hand out .3 fwd .9 up .1 | off wide up .2 fwd .5 | leg up .1 fwd .2 out .1 toe 30 | offleg up .4 fwd .4 out .2 toe 0
      lie2   .45      snap  | hand wide up .2 fwd .5 | off out .3 fwd .9 up .1 | leg up .4 fwd .4 out .2 toe 0 | offleg up .1 fwd .2 out .1 toe 30
      lie3   .7       snap  | hand out .3 fwd .9 up .1 | off wide up .2 fwd .5 | leg up .1 fwd .2 out .1 toe 30 | offleg up .4 fwd .4 out .2 toe 0"""),
    says(Land, """
      length .65  hit .03
      down   hit+.06  slam  | hips down .28 lean 8 | chest lean 36 | head nod -22 | hand out .55 down .75 fwd .55 grip 1 | off out .7 down .6 fwd .3 grip 1 | hands2 out .5 down .2 fwd .6 grip .6 | legs out .28 | body squash .18
      rise   hit+.3   soft  | hips up .03 lean 0 | chest lean -12 | head nod 2 | hands out .4 down .6 fwd .2 | hands2 home | body stretch .06
      home   end      loose | legs home""")]
