## The two manners several heroes share: how the heavy and the light hit and leap.

import ../../rig/moves
import movetext

let HeavyMoves* = [
    says(Attack, """
      turns  length .62  hit .27
      heave  hit*.62  firm  | hips up .02 back .12 turn -14 | chest lean -20 turn -28 | head nod 6 | hand high back .25 grip 1 | off mid .12 fwd .85 up .05 grip .3 | leg up .24 fwd .24 | body stretch .1 | face straining
      smash  hit      slam  | hips down .24 fwd .2 turn 10 | chest lean 48 turn 22 | head nod -28 | hand bite mid .05 fwd 1.12 down .86 big .25 | off back grip .8 | leg fwd .5 out .1 | body squash .15 | face furious
      past   hit+.1   loose | chest lean 54 turn 30 | hand mid -.1 fwd .92 down 1.02 | body squash .1
      heft   hit+.25  soft  | hips down .12 fwd .04 | chest lean 24 turn 8 | head nod -16 | hand out .3 down .6 fwd .45 | off guard | face calm
      home   end      loose"""),
    says(Leap, """
      like leap
      dip    .06      snap  | hips down .24 lean 12 | chest lean 30 | hands out .5 down .5 back .6 grip 1 | body squash .14
      push   hit*.24  snap  | hips up .04 lean -4 | chest lean -18 | head nod 2 | hands mid .4 up .9 fwd .2 grip 1 | body stretch .15 | leg back .3 up .04 toe 50 | offleg back .1 up .02 toe 40
      tuck   hit*.55  soft  | hips lean -6 | chest lean -22 | head nod -4 | hands mid .34 up .9 back .3 elbow 30 | legs up .36 back .24 toe 40
      reach  hit-.09  firm  | hips lean 4 | chest lean -8 | hands mid .3 up .95 back .05 | legs up .04 fwd .1 toe -8 | body stretch .1
      land   hit+.06  slam  | hips down .34 lean 20 | chest lean 46 | head nod -18 | hands bite mid .3 down 1 fwd .85 | body squash .16 | legs out .14
      rise   hit+.34  soft  | hips down .08 lean 6 | chest lean 20 | head nod -10 | hands out .4 down .7 fwd .3 | body squash 0""")]

let LightMoves* = [
    says(Attack, """
      turns  length .6  hit .25
      lift   hit*.62  soft  | hips up .03 back .07 turn -22 | chest turn -42 lean -9 tilt -7 | head nod -4 tilt 6 | hand wide up .75 back .12 wrist -38 palm 40 grip .1 | off mid .15 fwd .85 down .12 wrist 30 grip .05 | leg up .1 back .34 toe 55 | body stretch .12 | face lids .4 brows .2
      slash  hit      snap  | hips fwd .2 down .02 turn 24 | chest turn 40 lean 8 tilt 9 | head nod -4 tilt 0 | hand mid .1 fwd 1.55 down .05 wrist 12 big .2 | off wide back .45 up .3 wrist -34 | leg fwd .5 | face proud
      trail  hit+.17  float | hips turn 38 | chest turn 74 lean 5 | hand in -.75 fwd .72 down .35 wrist 44 | off wide back .15 up .42
      home   end      soft"""),
    says(Leap, """
      like leap
      dip    .06      soft  | hips down .12 | chest lean 6 | hands out .3 down .7 fwd .3 grip .05 | body squash .06
      push   hit*.24  snap | hips up .04 | chest lean -12 | head nod -4 | hand out .2 up .9 fwd .3 grip .05 | off out .6 down .3 back .5 grip .05 | leg back .5 up .1 toe 70 | offleg fwd .42 up .2 toe 40 | body stretch .12
      tuck   hit*.55  soft | hips up .03 | chest lean -16 turn 12 tilt -8 | head nod -8 | hand high out .1 | off out .75 up .05 fwd .5 | leg back .7 up .42 toe 70 | offleg fwd .7 up .46 toe 60 | body stretch .04
      reach  hit-.07  firm | chest lean -8 turn 6 tilt 0 | hand out .4 up .75 back .1 | off out .7 down .25 fwd .4 | leg back .4 up .22 toe 60 | offleg fwd .24 up .03 toe 30 | body stretch .05
      land   hit+.09  soft | hips down .16 | chest lean 8 turn 0 | head nod -6 | hand out .5 down .45 fwd .5 | off out .7 up .25 back .35 | legs home | body squash .07
      rise   hit+.3   soft  | hips up .02 | chest lean -10 | head nod -2 | hands out .7 down .4 fwd .3 | body stretch .03""")]
