## Halley's bearing and moves.

import ../../../rig/moves
import ../[bearing, movetext]

let HalleyBearing* = Bearing(quick: 1.08, loose: 1.2, cadence: 0.98, lift: 1.2, reach: 1.1, heels: 1.35, lands: 0.6,
    bounce: 1.3, twist: 1.15, lean: 1.25, stagger: 1.3, toesOut: 0.26,
    restless: 1.5, chin: 14, stand: "it 0 | hips side .03 tilt 3 lean -2 turn 8 | chest lean -4 turn -8 | head nod -3 tilt 5 turn 4 | hands out .28 down .88 fwd .1 elbow 20 grip .4 | face corners .4",
    run: """
      land .0   | hips turn -12 tilt -4 down .03 lean 10  | chest turn 12 lean 20 tilt 12 | head nod -17 tilt -7 | hand out .3 up .02 fwd .72 elbow 18 grip .4 palm 20 | off out .55 down .4 back .62 elbow 14 grip .4 | body squash .02
      low  .12  | hips turn -9 tilt -9 down .12 lean 13   | chest turn 10 lean 27 tilt 17 | head nod -22 tilt -9 | hand out .34 up .16 fwd .76 | off out .6 down .28 back .72 | body squash .07
      high .34  | hips turn 6 tilt -2 up .13 lean 7       | chest turn -4 lean 14 tilt 2  | head nod -11 tilt -1 | hand out .42 down .68 fwd .12 | off out .4 down .62 fwd .05 | body stretch .07""",
    air: "it 0 | hips turn -26 lean 14 | chest turn -16 lean 20 tilt -6 | head nod -20 tilt 6 | hand out .35 up .95 back .2 elbow 16 grip .15 | off out .3 down .38 fwd .66 elbow 14 grip .15 | leg up .62 out .3 fwd .45 toe 0 | offleg up .55 out .3 back .4 toe 35 | body stretch 0 | face happy",
    idle: @["""
      length 3.6
      a 0    | hips down 0
      b .3   | hips down .055 | chest lean 2 | hands out .32 down .86 fwd .12
      c .55  | hips up .06 | chest lean -7 | head nod -6 | hands out .38 down .82 fwd .16
      d .82  | hips down .06 | chest lean 3 | head nod 0 | hands out .32 down .86 fwd .12
      e 1.08 | hips up .06 | chest lean -7 | head nod -6 | hands out .38 down .82 fwd .16
      f 1.4  | hips down .02 | chest lean -4 | head nod -3 | hands out .28 down .88 fwd .1
      g 2.6  | hips down 0""",
    """
      length 9.7
      a 0    | chest turn -12 | head turn 6
      b 5.4  | chest turn -12 | head turn 6
      c 6.1  | chest turn 8 | head turn 26 nod -6
      d 7.3  | chest turn 9 | head turn 30 nod -4
      e 8.1  | chest turn -14 | head turn -4"""])

let HalleyMoves* = [
    says(Attack, """
      turns  length .52  hit .13
      coil   hit*.5   snap  | hips turn -26 back .08 down .05 tilt -4 | chest turn -60 lean -8 tilt -8 | head nod 2 | hand ear back .5 up .2 elbow 40 grip 1 | off mid .12 fwd .92 up .16 palm 20 grip .1 | leg back .2 out .06 | offleg fwd .24 out .05 | body stretch .06 | face lids .6 brows .5 effort .8
      hit    hit      slam  | hips turn 26 fwd .27 down .1 tilt 4 | chest turn 46 lean 28 tilt 10 | head nod -12 | hand mid .08 fwd 1.55 up .16 wrist 20 big .22 grip 0 | off hip back .4 elbow 44 grip 1 | body stretch .08 | face furious
      past   hit+.08  loose | hips turn 34 fwd .16 | chest turn 68 lean 30 tilt 4 | hand mid -.1 fwd .95 down .5 wrist 30
      back   hit+.24  firm  | hips turn 12 fwd .05 down .05 | chest turn 26 lean 12 tilt 0 | hand out .3 fwd .5 down .6 wrist 0 grip .7 | off out .3 back .1 down .6 grip .8 | body stretch 0 | face calm
      home   end      loose | legs home"""),
    says(Frenzy, """
      like attack
      coil | hips turn -26 up .04 back .1 | chest turn -54 lean -14 | hand high out .2 back .25 grip .4 | off mid .1 fwd 1 up .4 | leg up .22 back .2 toe 40 | body stretch .1
      hit  | hips turn 32 fwd .28 down .14 | chest turn 60 lean 34 | hand mid .08 fwd 1.5 up .1 | body stretch .12 | leg fwd .4
      past | chest turn 78 lean 42 | hand mid -.1 fwd .85 down .7
      back | hips turn 14 down .08 | chest turn 32 lean 18 | leg home | face lids .8 brows .7 effort .5"""),
    says(Q, """
      length .8  hit .16
      wind   hit*.58  snap  | hips turn -38 back .16 up .03 lean -8 | chest turn -78 lean -26 tilt 12 | head nod 10 | hand overhead back .55 elbow 20 grip .3 | off mid .1 fwd 1 up .45 grip .1 | offleg up .44 fwd .36 toe -10 | body stretch .15 | face straining
      hurl   hit      slam  | hips turn 26 fwd .36 down .12 lean 10 | chest turn 48 lean 42 tilt -8 | head nod -22 | hand mid .16 fwd 1.5 up .1 wrist -16 big .25 grip 0 | off hip back .5 elbow 40 grip 1 | offleg fwd .6 | body stretch .13 | face furious
      past   hit+.1   loose | hips turn 42 fwd .3 down .2 | chest turn 84 lean 54 | hand mid -.1 fwd .7 down .9 wrist 30 | leg up .5 back .5 toe 60 | body squash .08
      look   hit+.3   soft  | hips turn 14 fwd .08 down .06 lean 0 | chest turn 24 lean 15 tilt 0 | head nod -5 | hand out .3 fwd .5 down .6 wrist 0 grip .4 | off out .3 fwd .3 down .7 grip .6 | leg home | body squash 0 | face corners .9 lids .8
      home   end      loose | legs home"""),
    says(Space, """
      length .7  lands .24
      glide  .08      slam | hips turn -76 down .06 lean -4 | chest turn -46 lean 12 tilt 4 | head nod -8 | hand out .4 up .7 back .5 | off out .35 fwd .85 down .15 | leg up .34 out .2 fwd .1 toe 0 | offleg up .12 out .34 toe 0 | body stretch .06 | face happy
      low    hit*.8   snap | hips down .16 lean 6 | chest lean 20 | hand out .55 up .45 back .45 | off out .5 down .35 fwd .6 | body squash .08
      land   hit+.08  snap | hips turn -44 down .24 lean 8 | chest turn -20 lean 26 tilt 0 | head nod -14 | hand out .6 up .25 back .5 | off out .35 down .8 fwd .45 | legs out .14 | body squash .14
      home   end      loose | legs home"""),
    says(Jump, """
      length .6  hit .32
      up     hit*.4   snap | hips turn -60 lean -8 | chest turn -40 lean -8 | head nod -4 | hand out .3 up .95 fwd .1 | off out .55 down .45 back .4 | leg up .5 out .16 fwd .2 toe 10 | offleg up .2 out .26 toe 30 | body stretch .14 | face happy
      on     hit+.06  snap | hips turn -78 down .26 lean 2 | chest turn -44 lean 16 | head nod -10 | hand out .6 up .4 back .4 | off out .4 down .45 fwd .7 | legs up .24 out .3 toe 0 | body squash .15
      up2    hit+.24  soft | hips down .12 lean -2 | chest lean 4 | hand out .5 up .55 back .3 | off out .5 down .3 fwd .6 | body squash 0
      home   end      loose"""),
    says(Ride, """
      repeat from right  length 2.2
      left   .3       soft | hips turn -80 down .12 lean 4 tilt 6 | chest turn -48 lean 10 tilt 9 | head nod -9 tilt -6 | hand out .5 up .55 back .55 | off out .4 down .4 fwd .7 | legs up .18 out .3 toe 0 | body squash .03 | face happy
      right  1.35     float | hips turn -72 down .18 lean -8 tilt -6 | chest turn -36 lean -6 tilt -9 | head nod -5 tilt 6 | hand out .6 down .35 back .5 | off out .4 up .3 fwd .7
      left2  2.5      float | hips turn -80 down .12 lean 4 tilt 6 | chest turn -48 lean 10 tilt 9 | head nod -9 tilt -6 | hand out .5 up .55 back .55 | off out .4 down .4 fwd .7"""),
    says(RideAttack, """
      length .52  hit .13
      coil   hit*.5   snap  | hips turn -84 down .14 | chest turn -86 lean -6 | head nod -4 | hand high back .4 elbow 30 grip 1 | off wide fwd .5 up .2 | legs up .18 out .3 toe 0 | body stretch .06 | face lids .6 brows .5 effort .8
      hit    hit      slam  | hips turn -66 down .2 | chest turn 14 lean 22 | head nod -12 | hand mid .08 fwd 1.5 up .1 big .24 grip 0 | off wide back .4 up .2 grip 1 | face furious
      past   hit+.09  loose | chest turn 30 lean 28 | hand mid -.1 fwd .9 down .5
      home   end      loose"""),
    says(Barrel, """
      repeat from two  length .44
      up     .16      snap | hips up .06 lean -4 | chest lean -14 | head nod -4 | hand out .3 up .95 | off out .5 down .3 fwd .6 | leg up .5 fwd .3 toe 10 | offleg up .1 back .3 toe 50 | body stretch .18 | face happy
      down   .37      snap | hips down .18 | chest lean 22 | head nod -6 | hand out .55 down .4 fwd .4 | off out .6 up .35 back .4 | legs up .18 out .24 toe 0 | body squash .14
      one    .59      soft | hips down .05 tilt 7 lean 4 turn 14 | chest lean 13 tilt -10 turn -16 | head tilt 4 nod -8 | hand out .5 up .65 fwd .3 | off out .55 down .5 back .35 | leg up .66 fwd .56 out .04 toe -14 | offleg up .03 back .12 out .04 toe -4 | body squash 0
      two    .81      soft | hips tilt -7 turn -14 | chest tilt 10 turn 16 | head tilt -4 | off out .5 up .65 fwd .3 | hand out .55 down .5 back .35 | offleg up .66 fwd .56 toe -14 | leg up .03 back .12 toe -4
      one2   1.03     soft | hips tilt 7 turn 14 | chest tilt -10 turn -16 | head tilt 4 | hand out .5 up .65 fwd .3 | off out .55 down .5 back .35 | leg up .66 fwd .56 toe -14 | offleg up .03 back .12 toe -4"""),
    says(Space2, """
      length .6  lands .2
      off    hit*.4   snap | hips turn -30 up .04 lean 4 tilt 10 | chest lean 14 turn -20 tilt 10 | hand mid .3 up .95 fwd .4 | off out .8 down .3 back .4 | leg up .5 out .2 fwd .35 toe 10 | offleg up .1 out .2 back .45 toe 60 | body stretch .14 | face happy
      land   hit+.07  snap | hips down .24 | chest lean 28 turn 8 | head nod -12 | hand out .3 down .85 fwd .6 | off out .65 up .2 back .6 | legs out .12 | body squash .14
      rise   hit+.22  soft | hips up .02 | chest lean -4 turn 0 | hands out .4 down .6 back .1 | body stretch .04
      home   end      loose | legs home"""),
    says(Backflip, """
      length 1.02  lands .5
      kick   .06      snap | hips down .06 back .1 | chest lean -20 | head nod -6 | hand high back .3 grip 1 | off out .35 up .5 fwd .6 grip .6 | leg fwd .5 up .12 toe -10 | offleg up .3 fwd .2 | body stretch .14 | face furious
      tuck   hit*.42  firm  | body flip 185 squash .1 | hips lean 20 | chest lean 34 | head nod 10 | hands mid .34 down .6 fwd .55 grip .8 | legs up .6 fwd .42 toe 20 | face happy
      open   hit-.07  firm | hips lean 0 | chest lean -4 | head nod 0 | hand out .3 up .9 back .1 grip 0 | off out .6 down .5 back .3 grip 0 | leg up .06 fwd .26 toe -8 | offleg up .2 back .1 toe 30 | body flip 340 stretch .12
      land   hit+.07  snap | hips down .32 | chest lean 34 | head nod -12 | hand out .35 down .85 fwd .5 | off out .65 up .2 back .55 | legs out .14 | body flip 360 squash .17
      tada   hit+.3   soft  | hips up .03 | chest lean -10 | head nod -6 | hands high out .5 | body stretch .1
      home   end      loose | legs home"""),
    says(R, """
      length 1  hit .3
      small  hit*.52  firm  | hips down .3 | chest lean 36 turn -16 | head nod 14 | hands in .06 down .5 fwd .5 elbow 34 grip 1 | body squash .17 tremble .5 | face straining
      burst  hit      slam | hips up .12 | chest lean -22 turn 0 | head nod -26 | hand high out .5 big .25 grip 0 | off out .6 up .55 fwd .35 big .25 grip 0 | leg up .42 fwd .25 out .1 toe 20 | offleg up .1 back .3 out .16 toe 55 | body stretch .2 tremble 0 | face surprised corners 1
      hang   hit+.16  soft | hand high out .7 | off out .75 up .4 fwd .35 | leg up .46 fwd .2 out .1 | offleg up .14 back .28 out .14
      land   hit+.36  snap  | hips down .16 | chest lean 16 | head nod -10 | hands guard grip 1 | body squash .12 | legs home | face furious
      home   end      loose"""),
    says(Sail, """
      length 1.8  lands 1.18
      up     hit*.17  snap  | hips lean -5 | chest lean -18 | head nod 10 | hands out .3 up .95 grip .1 | legs back .3 up .04 toe 65 | body stretch .18 | face happy
      tuck   hit*.31  firm  | body flip 50 stretch 0 | chest lean 28 | head nod 18 | hands knee grip .8 | legs up .6 fwd .5 toe 30 | face straining
      round  hit*.58  soft  | body flip 300
      open   hit*.72  firm | chest lean -14 | head nod 4 | hand out .3 up .85 fwd .2 grip .05 | off out .6 down .45 back .4 grip .05 | leg up .4 fwd .2 toe 30 | offleg up .05 back .5 toe 60 | body flip 360 stretch .1 | face happy
      reach  hit-.07  firm | hips lean 0 | chest lean 2 | hand out .45 up .7 back .3 | off out .4 down .25 fwd .7 | leg up .04 fwd .28 toe -10 | offleg up .14 back .1 toe 25
      land   hit+.08  snap | hips down .3 | chest lean 34 | head nod -12 | hand out .3 down .85 fwd .6 grip .3 | off out .65 up .2 back .6 grip .8 | legs out .12 | body squash .16 | face lids .5 brows .4
      rise   hit+.3   soft  | hips up .02 | chest lean -4 | head nod -2 | hands out .4 down .66 back .15 grip .4 | body stretch .05 | legs home | face calm
      home   end      loose"""),
    says(PoseStill, """
      repeat from b  length 5
      a      .6       soft  | hips side .05 tilt 3 turn 12 | chest lean -11 turn -4 | head nod -4 tilt 9 turn 10 | hand out .8 down .12 fwd .2 elbow 6 palm 40 grip .75 | off out .28 down .88 fwd .1 elbow 20 grip .4 | leg fwd .2 out .05 toe 0 | face proud corners .8
      b      2.5      float | hips side .055 up .02 | chest lean -15 | head nod -7 tilt 10 turn 16
      c      4.6      float | hips side .04 up 0 tilt 2 | chest lean -10 | head nod -3 tilt 6 turn 2"""),
    says(Win, """
      repeat from down  length 1.5
      low    .2       firm  | hips down .24 | chest lean 26 | head nod 4 | hands out .12 down .35 fwd .45 palm -80 grip 1 | body squash .16 | face happy
      up     .46      snap  | hips up .34 | chest lean -12 | head nod -12 | hands out .08 down .15 fwd .45 palm -80 grip 1 | leg up .42 back .3 toe 60 | offleg up .3 fwd .2 toe 30 | body spin 180 stretch .18
      down   .74      snap  | hips down .22 | chest lean 22 | head nod -4 | hands out .12 down .3 fwd .48 palm -80 grip 1 | legs home | body spin 360 squash .16
      pump   .98      snap  | hips up .06 side .1 tilt 10 | chest tilt -12 lean -6 turn -24 | head tilt 12 nod -8 | hands out .12 down .08 fwd .5 palm -80 grip 1 | body stretch .12
      pump2  1.2      snap  | hips down .1 | hands out .12 down .35 fwd .5 palm -80 grip 1 | body squash .08
      pump3  1.42     snap  | hips up .06 | hands out .12 down .08 fwd .5 palm -80 grip 1 | body stretch .12
      dip    1.68     firm  | hips down .24 side 0 tilt 0 | chest lean 26 tilt 0 turn 0 | head nod 4 tilt 0 | hands out .12 down .35 fwd .45 palm -80 grip 1 | body squash .16
      up2    1.96     snap  | hips up .34 | chest lean -12 | head nod -12 | hands out .08 down .15 fwd .45 palm -80 grip 1 | leg up .42 back .3 toe 60 | offleg up .3 fwd .2 toe 30 | body spin 540 stretch .18"""),
    says(Land, """
      length .55  hit .03
      down   hit+.05  snap  | hips turn -40 down .28 | chest turn -22 lean 28 tilt 6 | head nod -14 | hand out .6 up .3 back .55 grip .2 | off out .35 down .85 fwd .5 grip .1 | legs out .16 | body squash .14 | face happy
      rise   hit+.24  soft  | hips turn -10 up .02 | chest turn -10 lean -4 tilt 0 | head nod 0 | hand out .4 down .5 back .3 | off out .4 down .5 fwd .3 | body stretch .04
      home   end      loose | legs home"""),
    says(Leap, """
      length 1.05  lands .6
      dip    .05      snap  | hips turn -20 down .2 | chest turn -30 lean 26 | head nod -14 | hand out .4 down .5 back .6 grip .8 | off out .35 down .6 fwd .5 | body squash .14 | face brows .5 effort .7
      push   hit*.22  snap  | hips turn -40 up .04 | chest turn -10 lean -8 | head nod -10 | hand out .55 down .3 back .7 | off mid .15 up .85 fwd .7 grip .1 | body stretch .2 | leg back .5 up .04 toe 62 | offleg up .4 fwd .3 toe 10
      tuck   hit*.52  soft | hips turn -26 lean 14 tilt 0 | chest turn -16 lean 20 tilt -6 | head nod -20 tilt 6 | hand out .35 up .95 back .2 | off out .3 down .38 fwd .66 | leg up .64 out .3 fwd .45 toe 0 | offleg up .56 out .3 back .4 toe 35 | body stretch 0 | face happy
      reach  hit-.07  firm | hips turn -30 tilt 0 | chest turn -20 lean 12 tilt 0 | hand out .4 up .85 back .2 | off out .3 down .45 fwd .5 | leg up .15 fwd .35 | offleg up .15 back .2 | body stretch .1
      land   hit+.08  snap  | hips turn -40 down .3 | chest turn -20 lean 32 | head nod -14 | hand out .6 up .3 back .55 | off out .3 down .85 fwd .55 | body squash .16 | legs out .16 | face lids .5 brows .4 corners .4
      rise   hit+.28  soft  | hips turn -8 up .02 | chest turn -8 lean -4 | head nod -2 | hand out .4 down .55 back .25 | off out .4 down .55 fwd .25 | body stretch .05 | face calm
      home   end      loose | legs home""")]
