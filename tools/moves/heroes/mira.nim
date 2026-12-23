## Mira's bearing and moves.

import ../../../rig/moves
import ../[bearing, movetext]

let MiraBearing* = Bearing(quick: 0.95, loose: 0.6, drag: 1.7, weight: 0.75, cadence: 0.62,
    ground: 0.66, lift: 0.7, reach: 1.9, heels: 0.55, lands: -1, sway: 1.1,
    twist: 1.1, swing: 1.05, lean: 0.55, low: -0.02, wide: 0.55, stagger: 2.6,
    toesOut: 0.55, breath: 1.1, restless: 0.5, chin: 10, stand: "it 0 | hips lean -3 side -.05 tilt -6 turn -10 | chest lean -9 tilt 8 turn 16 | head nod -3 tilt -8 turn 10 | off out .4 up .3 fwd .8 palm 40 wrist -34 grip .05 elbow 16 | hand out .98 down .12 back .4 palm 60 wrist -20 grip .06",
    run: """
      land .0   | hips turn -22 tilt -2 down .03 lean 0  | chest turn 30 lean -4 tilt 5 | head nod -4 tilt -4 turn -4 | hand out .2 up .45 fwd .78 palm 50 wrist -30 grip .04 | off out .6 down .28 back .6 wrist 16 grip .04
      low  .12  | hips turn -16 tilt -4 down .09 lean 3  | chest turn 25 lean 1 tilt 7  | head nod -7 | hand out .16 up .58 fwd .72 wrist -12 | off out .62 down .2 back .6 wrist -4 | body squash .02
      high .34  | hips turn 8 tilt -1 up .16 lean -3     | chest turn -10 lean -9 tilt 2 | head nod -2 | hand out .5 down .4 fwd .5 wrist 18 | off out .5 up .62 fwd .35 wrist -26 | body stretch .06""",
    air: "it 0 | hips turn -12 | chest lean -16 turn 14 tilt -8 | head nod -6 tilt 10 | hand high in .02 up .95 elbow 20 wrist 14 grip .05 | off out .8 up .08 fwd .45 wrist -20 grip .05 | leg up .5 fwd .95 toe 60 | offleg up .4 back .95 toe 75 | body stretch .08",
    idle: @["""
      length 6.1
      a 0    | off out .44 down .52 fwd .6 wrist -38 | hand out .44 down .82 back .19 wrist -12
      b 1.8  | off out .54 down .44 fwd .62 wrist -30 | hand out .47 down .76 back .24 wrist -2
      c 3.7  | off out .5 down .36 fwd .53 wrist -17 | hand out .5 down .8 back .28 wrist -16"""])

let MiraMoves* = [
    says(Attack, """
      turns  length .74  hit .14
      lift   hit*.5   snap  | hips up .05 back .06 turn -16 | chest turn -34 lean -14 tilt -8 | head nod -4 tilt 6 | hand high out .5 back .2 wrist -40 palm 40 grip .1 | off out .5 up .5 fwd .5 wrist -20 grip .05 | body stretch .12 | face lids .4 brows .3
      flick  hit      slam  | hips turn 18 fwd .12 lean 20 | chest turn 30 lean 42 tilt 6 | head nod -40 tilt 0 | hand mid .04 fwd 1.6 up .16 wrist 10 big .25 grip 0 | off out .7 back .9 up .3 wrist -30 | body stretch .14 | face proud
      hold   hit+.2   float | hips turn 14 fwd .08 lean 14 | chest turn 22 lean 28 | head nod -24 | hand mid .1 fwd 1.3 up .34 wrist -24 | off out .9 back .6 up .4 | body stretch .06
      home   end      soft"""),
    says(Q, """
      length .95  hit .18
      pluck  hit*.5   snap  | hips turn 26 down .16 | chest turn 58 lean 6 tilt -14 | head turn -30 nod -4 | hand out .45 up .6 back .45 wrist 30 grip .8 | off mid -.3 up .1 fwd .7 | body squash .12 | face lids .5 brows .5
      throw  hit      slam  | hips turn -12 fwd .1 down .04 | chest turn -20 lean 10 tilt 8 | head turn 0 nod -10 | hand out .2 fwd 1.45 up .1 wrist -20 big .25 grip 0 | off wide back .5 up .2 | body stretch .1 | face furious
      round  hit+.2   firm  | hips turn 0 fwd 0 up .06 | chest turn 0 lean -6 tilt 0 | hands wide up .1 grip .05 | body spin -210 stretch .1 | face proud
      open   hit+.42  firm  | hips up .02 | chest lean -10 | head nod -4 tilt -8 | hand high out .4 wrist -30 | off wide down .1 fwd .3 | body spin -360 stretch .04
      home   end      soft"""),
    says(Space, """
      length .98  hit .09
      shut   .09      snap  | hips up .06 | chest lean -4 turn -20 | head nod -4 | hands chest in .1 grip .5 | body stretch .16 | face asleep
      whirl  .29      firm  | hips up .1 | chest turn 0 | hands chest in .15 up .1 | body stretch .22 spin 420
      stop   .49      snap  | hips up .02 | chest lean -14 turn 20 tilt 8 | head nod -6 tilt -10 | hand high out .3 grip .05 wrist -30 | off wide up .05 fwd .3 grip .05 wrist 20 | body stretch .06 spin 720 | face proud
      held   .72      float | chest lean -18 turn 26 | hand high out .4 back .1
      home   end      soft"""),
    says(Space2, """
      length .84  hit .09
      shut   .09      snap  | hips up .06 | chest lean -4 turn 20 | head nod -4 | hands chest in .1 grip .5 | body stretch .16 | face asleep
      whirl  .27      firm  | hips up .1 | chest turn 0 | body stretch .22 spin -420
      stop   .45      snap  | hips down .1 | chest lean 10 turn -14 | head nod -14 tilt 10 | hands wide down .1 fwd .3 grip .05 wrist -30 | body stretch 0 spin -720 | face proud
      home   end      soft"""),
    says(Glide, """
      length .85  hit .28
      drop   .1       snap  | hips down .34 fwd .1 lean 16 | chest lean 40 turn -10 | head nod -34 | hand mid .1 fwd 1.15 up .15 grip .05 | off out .7 back .9 up .3 grip .05 | leg back .8 up .06 toe 70 | body stretch .1
      slide  hit      float | hips down .38 fwd .14 | chest lean 44 turn 10 | leg back 1.3 up .12 toe 75 | body stretch .14
      up     hit+.2   firm | hips down .04 fwd .02 lean 0 | chest lean -10 turn 0 | head nod -4 | hand out .3 up .85 back .1 | off out .65 down .35 back .3 | leg back .5 | body stretch .06 | face proud
      home   end      soft  | legs home"""),
    says(R, """
      length 1.1  hit .2
      sink   hit*.5   snap  | hips down .26 | chest lean 30 turn -16 | head nod 0 | hands mid .3 down .5 fwd .7 grip .1 | body squash .16 | face lids .8
      call   hit      slam  | hips up .12 | chest lean -20 turn 0 | head nod -14 | hands out .5 up .9 fwd .1 grip 0 big .25 wrist -20 | body stretch .22 | face lids -.6 brows .6 mouth .4
      open   hit+.3   soft  | hips up .1 | chest lean -22 | hands out .7 up .7 back .1 wrist -30 | body stretch .14 | face proud
      home   end      soft"""),
    says(Call, """
      repeat from a  length 1.5
      a      .3       soft  | hips up .08 side -.05 tilt -5 | chest lean -16 tilt 12 turn 14 | head nod -10 tilt -12 | hand high out .3 fwd .1 palm 90 grip 0 | off out .85 down .24 fwd .4 palm 160 grip 0 | body stretch .12 | face proud
      b      1.05     float | hips up .08 side .05 tilt 5 | chest lean -16 tilt -4 turn -8 | hand high out .4 back .1 | off out .9 down .1 fwd .3
      c      1.8      float | hips side -.05 tilt -5 | chest tilt 12 turn 14 | hand high out .3 fwd .1 | off out .85 down .24 fwd .4"""),
    says(Page, """
      length 1.15  hit .3
      reach  hit*.55  snap  | hips side .1 tilt 8 down .06 | chest tilt 26 lean 4 turn 20 | head tilt 12 nod -8 | hand out 1 down .3 fwd .4 palm 160 grip .3 | off out .3 up .5 fwd .7 grip .3 | body squash .08 | face straining
      over   hit      slam  | hips side 0 up .1 tilt 0 | chest tilt 0 lean -10 turn 0 | hand overhead big .25 grip .2 | off wide down .1 back .3 | body stretch .22 | face furious
      down   hit+.16  snap  | hips side -.14 tilt -10 down .16 | chest tilt -30 lean 16 turn 40 | head tilt -14 nod -16 | hand in 1.1 down .35 fwd .5 palm 0 grip 0 | off wide up .5 back .3 | body squash .12
      stay   hit+.42  float | hips down .1 | chest tilt -24 lean 8 turn 34 | hand in 1.1 down .2 fwd .5 | off wide up .6 back .2 | face proud
      home   end      soft"""),
    says(Halt, """
      length 1.3  hit .14
      catch  hit      snap  | hips back .05 down .2 lean -4 | chest lean -14 turn 24 tilt 6 | head nod -4 | hand out .3 up .42 fwd .85 wrist -30 grip .05 | off wide up .2 back .5 wrist -20 grip .05 | offleg fwd .75 in .04 toe 40 | leg back .4
      draw   hit+.3   soft  | hips back .04 up .05 lean -6 | chest lean -24 turn 28 tilt 10 | head nod -8 tilt -10 | hand high out .4 fwd .2 wrist -40 | off wide up .1 back .3 wrist -30 | body stretch .1 | offleg fwd .2 in .06 toe 60 | leg back .05 | face proud
      held   hit+.7   float | hips up .06 | chest lean -20 turn 24 | hand high out .5 fwd .3
      home   end      soft"""),
    says(Stay, """
      repeat from look  length 12
      plus   .8       soft  | hips side -.07 tilt -7 turn -14 | chest lean -10 tilt 10 turn 20 | head nod -4 tilt -10 | off out .5 down .1 fwd .74 palm 40 wrist -30 grip .05 elbow 16 | hand out .95 down .2 back .2 palm 60 wrist -20 grip .06 | leg back .5 in .3 toe 60
      look   2.6      soft  | hips side -.06 tilt -5 turn -6 | chest lean -6 tilt 4 turn -10 | head nod 6 tilt 12 turn 16 look .3 | hand mid .34 fwd .7 up .3 palm -90 wrist -10 grip .7 elbow 20 | off out .9 down .16 back .1 | face lids .35 corners .3
      other  4.2      soft  | head nod 2 tilt -14 turn -6 | chest turn -4 tilt 0 | hand mid .46 fwd .68 up .38 wrist 6 | face lids .2 corners .5
      offer  5.8      soft  | hips side .07 tilt 7 turn 10 | chest lean -14 tilt -10 turn -16 | head nod -6 tilt 8 turn -10 look 1 | hand out .8 up .3 fwd .6 palm 150 wrist -20 grip .05 | off wide up .1 back .4 | leg out .5 fwd .1 toe 50 | face proud
      lift   7.8      float | hips side .09 up .05 | chest lean -10 tilt -16 | head tilt 12 | hand high out .5 | off out .95 down .05 fwd .2 | leg out .6 up .3 toe 70 | body stretch .05
      down   9.4      soft  | hips side 0 tilt 0 up 0 turn 0 | chest lean -8 tilt 2 turn 4 | head tilt 0 turn 0 | hands out .9 down .1 fwd .3 wrist -20 | leg back .1 | body stretch 0 | face calm
      plus2  11.4     soft  | hips side -.07 tilt -7 turn -14 | chest lean -10 tilt 10 turn 20 | head nod -4 tilt -10 | off out .5 down .1 fwd .74 | hand out .95 down .2 back .2 | leg back .5 in .3 toe 60
      again  14.6     soft  | hips side -.06 tilt -5 turn -6 | chest lean -6 tilt 4 turn -10 | head nod 6 tilt 12 turn 16 look .3 | hand mid .34 fwd .7 up .3 palm -90 wrist -10 grip .7 | off out .9 down .16 back .1 | face lids .35 corners .3"""),
    says(Hop, """
      length .8  lands .5
      dip    .04      snap  | hips down .1 | chest lean 4 | hands out .5 down .2 fwd .4 grip .05 | body squash .1
      up     .15      snap  | hips up .04 | chest lean -10 | head nod -8 | hands overhead wrist 20 | body stretch .2 | legs up .04 in .12 toe 75
      beat   hit*.62  firm  | chest lean -8 | hands overhead back .1 | body stretch .1 | leg up .1 in .3 fwd .2 toe 75 | offleg up .1 in .3 back .2 toe 75
      reach  hit-.06  firm | hand out .4 up .8 | off out .6 down .2 fwd .5 | leg up .02 fwd .16 toe 50 | offleg up .16 back .2 toe 70
      land   hit+.08  soft | hips down .16 | chest lean 6 | head nod -6 | hand out .5 down .4 fwd .5 | off out .7 up .3 back .3 | legs home | body squash .1
      home   end      soft"""),
    says(Sail, """
      length 1.85  lands 1.18
      up     hit*.16  snap  | hips up .04 | chest lean -10 | head nod -6 | hands overhead wrist 20 | legs up .04 back .1 toe 75 | body stretch .2 | face calm
      line   hit*.38  soft  | chest lean -14 turn 12 | head nod -8 tilt -8 | hand high out .3 grip .05 wrist -30 | off wide up .15 fwd .3 grip .05 | leg up .5 fwd 1 toe 60 | offleg up .35 back .9 toe 75 | body stretch .1 | face proud
      held   hit*.56  float | chest lean -19 turn 18 | hand high out .45 back .1 | leg up .46 | offleg up .4
      turn   hit*.8   firm  | body spin 360 | chest lean -4 turn 0 | head tilt 0 nod -4 | hands chest in .1 up .1 grip .5 | legs up .05 in .02 back 0 fwd 0 toe 75
      reach  hit-.06  firm | hand out .35 up .8 grip .05 | off out .65 down .3 fwd .4 grip .05 | leg up .02 fwd .1 toe 40 | offleg up .15 back .5 toe 70 | body stretch .12
      land   hit+.09  soft | hips down .18 | chest lean 6 | head nod -6 | hand out .5 down .45 fwd .5 | off out .7 up .3 back .35 | leg home | offleg back .5 toe 60 | body squash .1
      bow    hit+.36  soft  | hips up .04 | chest lean -12 turn 14 | head nod -4 tilt -8 | hand high out .4 wrist -30 | off wide down .1 fwd .3 | body stretch .05 | face proud
      home   end      soft  | legs home"""),
    says(Fall, """
      length 2.5  lands 1.2
      dive   .12      firm  | hips lean 4 | chest lean -4 | head nod 10 look 0 | hands chest in .1 grip .5 | body stretch .16 spin 0 | legs up .02 in .1 toe 80 | face asleep
      spin   hit*.6   float | body stretch .2 spin 360 | hands chest in .12
      brake  hit-.06  firm | chest lean -14 | head nod 16 | hand out .3 up .95 grip 0 | off out .7 down .3 back .4 grip 0 | leg up .3 fwd .4 toe 50 | offleg up .05 back .5 toe 70 | body stretch .12 spin 540 | face lids -.4
      bloom  hit+.06  slam | hips down .56 | chest lean 30 | head nod 10 | hand out .5 down .6 fwd .6 | off out .7 up .35 back .5 | leg back .7 | offleg fwd .7 | body squash .24 spin 720
      bow    hit+.36  soft  | hips down .52 | chest lean 44 turn 20 | head nod 20 | hand mid .2 down .5 fwd .9 | off wide up .3 back .4 | body squash .08 | face asleep
      rise   hit+.8   soft  | hips up .03 | chest lean -14 turn 6 | head nod -8 look 1 | hands high out .4 | body stretch .1 | leg back .4 | offleg fwd .1 | face proud
      home   end      soft  | legs home"""),
    says(Land, """
      length .7  hit .03
      down   hit+.06  snap | hips down .3 | chest lean 16 | head nod -10 | hand out .55 down .4 fwd .5 grip .05 | off out .2 up .85 back .1 elbow 20 grip .05 | leg back .3 | offleg fwd .2 | body squash .12
      rise   hit+.3   soft | hips up .02 | chest lean -12 | head nod -4 | hand out .6 down .3 fwd .4 | off out .6 up .3 back .2 | body stretch .06
      home   end      soft  | legs home"""),
    says(Win, """
      repeat from in  length 1.16
      bow    .5       soft  | hips down .3 | chest lean 34 turn 10 | head nod 16 | hands wide down .2 fwd .3 grip .05 | leg back .7 | face happy
      in     1.1      firm  | hips up .06 down 0 | chest lean -8 turn 0 | head nod -8 | hands mid .3 fwd .7 up .05 grip .05 | body stretch .14 spin 0 | leg up .5 out .3 toe 70
      out    1.45     firm  | hips down .1 up 0 | chest lean 0 | hands wide up .06 | body stretch 0 spin 60 | leg up .5 out .9 toe 60
      round  1.8      firm  | hips up .1 down 0 | chest lean -8 | hands mid .25 fwd .7 up .1 | body stretch .16 spin 250 | leg up .55 out .3 toe 70
      in2    2.26     firm  | hips up .06 | body stretch .14 spin 360 | hands mid .3 fwd .7 up .05 | leg up .5 out .3 toe 70"""),
    says(Lose, """
      repeat from out  length 3.4
      sigh   .5       soft  | hips up .06 | chest lean -18 turn 10 | head nod -14 | hands high out .4 grip .05 wrist -40 | body stretch .12 | face lids .6 brows -.8 corners -.4
      sink   1.5      loose | hips down .6 | chest lean 40 turn 0 | head nod 24 | hands out .3 down .2 fwd .9 | body squash .06 | leg back .5 | offleg fwd .9
      fold   2.3      soft  | hips down .66 | chest lean 74 | head nod 30 tilt 10 | hands mid .1 down .5 fwd 1.1 wrist 30 | leg back .5 | offleg fwd 1 | face asleep
      out    4        float | chest lean 78 | hands mid .16 down .5 fwd 1.12 wrist 10
      in     5.7      float | chest lean 70 | hands mid .08 down .44 fwd 1.08 wrist 40
      out2   7.4      float | chest lean 78 | hands mid .16 down .5 fwd 1.12 wrist 10"""),
    says(Dizzy, """
      repeat from a  length 1.9
      a      .28      soft  | hips up .04 side .1 tilt 7 | chest tilt 12 lean 0 | head tilt 26 nod 4 look 0 | hand overhead grip .05 | off out .7 up .3 fwd .4 grip .05 | body spin 0 | leg up .3 out .3 toe 70 | face dizzy
      b      .9       float | hips side .02 fwd .08 tilt 0 | chest tilt 2 lean 12 | head tilt 4 nod 12 | hand overhead out .2 | off out .7 up .1 fwd .5 | body spin 120
      c      1.52     float | hips side -.1 fwd 0 tilt -7 | chest tilt -12 lean 0 | head tilt -26 nod 4 | hand out .3 up .6 | off out .8 down .1 fwd .3 | body spin 240
      d      2.18     float | hips side .1 fwd 0 tilt 7 | chest tilt 12 lean 0 | head tilt 26 nod 4 | hand overhead | off out .7 up .3 fwd .4 | body spin 360"""),
    says(Rooted, """
      repeat from pull  length 1.3
      look   .18      firm  | chest lean 24 | head nod 24 look .5 | hands out .7 down .1 fwd .3 grip .05 | face surprised
      pull   .5       firm  | hips up .06 side .08 | chest lean -16 tilt 14 turn -20 | head nod 6 tilt -12 | hand high out .5 | off out .9 down .1 back .3 | body stretch .14 tremble .2 | face straining
      slack  .8       soft  | hips down .06 side 0 | chest lean 14 tilt 0 turn 0 | head nod 8 tilt 0 | hands out .8 down .2 fwd .4 | body squash .06 tremble 0
      pull2  1.15     firm  | hips up .06 side -.08 | chest lean -16 tilt -14 turn 20 | head nod 6 tilt 12 | off high out .5 | hand out .9 down .1 back .3 | body stretch .14 tremble .2
      slack2 1.45     soft  | hips down .06 side 0 | chest lean 14 tilt 0 turn 0 | head nod 8 tilt 0 | hands out .8 down .2 fwd .4 | body squash .06 tremble 0
      pull3  1.8      firm  | hips up .06 side .08 | chest lean -16 tilt 14 turn -20 | head nod 6 tilt -12 | hand high out .5 | off out .9 down .1 back .3 | body stretch .14 tremble .2"""),
    says(Tumble, """
      repeat from a  length 1.1
      a      .2       loose | chest lean -26 tilt 8 turn 12 | head nod -20 | hand high out .3 grip 0 | off wide up .2 back .4 grip 0 | leg up .1 fwd .5 toe 70 | offleg up .1 back .6 toe 70 | body stretch .12 | face surprised
      b      .5       loose | chest lean -18 tilt -8 turn -12 | head nod -14 | hand wide back .3 | off high out .3 | leg up .1 fwd .3 toe 70 | offleg up .16 back .4 toe 70 | body stretch .06"""),
    says(Flat, """
      repeat from lie  length 1.6
      down   .07      firm  | chest lean -4 tilt 0 turn 0 | head nod 8 | hands wide up .3 grip 0 | legs up .2 fwd .2 out .1 toe 40 | body squash .08 | face hurt
      lie    .3       loose | chest lean -8 | head nod 2 tilt 16 | hand mid .1 up .7 fwd .3 palm -90 wrist 40 | off wide up .3 | leg up .3 fwd .4 toe 60 | offleg up .02 out .1 toe 70 | body squash 0 | face asleep
      still  1.1      float | chest lean -12 | head tilt 22 | hand mid .12 up .72 fwd .28 | off wide up .4 | leg up .34 fwd .36"""),
    says(Getup, """
      length .78
      thread end*.3   firm  | chest lean -30 | head nod -26 | hands wide back .3 down .2 grip 0 | leg up .3 fwd .5 toe 60 | offleg up .1 fwd .3 toe 60 | body stretch .1 | face asleep
      drawn  end*.58  snap  | body flip 12 drop .02 stretch .14 | hips up .04 | chest lean -26 | head nod -20 | hands wide back .4 | legs back .2
      up     end*.8   snap  | body flip 0 drop 0 stretch .12 | hips up .06 | chest lean -10 | head nod -4 | hands high out .4 | face proud
      home   end      soft  | legs home"""),
    says(PoseStill, """
      repeat from b  length 6.4
      a      .8       soft  | hips turn -16 up .04 side -.04 tilt -6 | chest turn 10 lean -14 tilt 8 | head turn 22 tilt -10 nod -4 look 0 | hand high out .42 fwd .06 wrist 24 grip .05 | off out .95 up .02 fwd .3 palm 60 wrist -24 grip .05 | leg back .56 up .4 out .24 toe 70 | body stretch .06 | face proud
      b      3.4      float | hips up .055 | chest lean -17 turn 14 | head turn 16 tilt -14 | hand high out .5 back .04 wrist 12 | off out .98 up .1 fwd .24 wrist -10 | leg back .6 up .46 out .22 toe 74
      c      6.6      float | hips up .035 | chest lean -12 turn 6 | head turn 26 tilt -6 | hand high out .38 fwd .1 wrist 34 | off out .92 down .04 fwd .36 wrist -34 | leg back .52 up .38 out .26 toe 66
      d      9.8      float | hips up .055 | chest lean -17 turn 14 | head turn 16 tilt -14 | hand high out .5 back .04 wrist 12 | off out .98 up .1 fwd .24 wrist -10 | leg back .6 up .46 out .22 toe 74"""),
    says(StillAttack, """
      turns  length .74  hit .14
      lift   hit*.5   snap  | hips up .05 back .06 turn -16 | chest turn -34 lean -14 tilt -8 | head nod -4 tilt 6 | hand high out .5 back .2 wrist -40 palm 40 grip .1 | off out .5 up .5 fwd .5 wrist -20 grip .05 | body stretch .12 | face lids .4 brows .3
      flick  hit      slam  | hips turn 18 fwd .12 lean 20 | chest turn 30 lean 42 tilt 6 | head nod -40 tilt 0 | hand mid .04 fwd 1.6 up .16 wrist 10 big .25 grip 0 | off out .7 back .9 up .3 wrist -30 | leg back 1.05 up .5 toe 70 | body stretch .14 | face proud
      hold   hit+.2   float | hips turn 14 fwd .08 lean 14 | chest turn 22 lean 28 | head nod -24 | hand mid .1 fwd 1.3 up .34 wrist -24 | off out .9 back .6 up .4 | leg back 1 up .62 toe 75 | body stretch .06
      home   end      soft  | legs home"""),
    says(StillQ, """
      length .95  hit .18
      pluck  hit*.5   snap  | hips turn 26 down .16 | chest turn 58 lean 6 tilt -14 | head turn -30 nod -4 | hand out .45 up .6 back .45 wrist 30 grip .8 | off mid -.3 up .1 fwd .7 | body squash .12 | leg back .55 up .25 toe 60 | face lids .5 brows .5
      throw  hit      slam  | hips turn -12 fwd .1 down .04 | chest turn -20 lean 10 tilt 8 | head turn 0 nod -10 | hand out .2 fwd 1.45 up .1 wrist -20 big .25 grip 0 | off wide back .5 up .2 | body stretch .1 | leg out .4 back .2 | face furious
      round  hit+.2   firm  | hips turn 0 fwd 0 up .06 | chest turn 0 lean -6 tilt 0 | hands wide up .1 grip .05 | body spin -210 stretch .1 | leg up .5 out .55 fwd .1 toe 60 | face proud
      open   hit+.42  firm  | hips up .02 | chest lean -10 | head nod -4 tilt -8 | hand high out .4 wrist -30 | off wide down .1 fwd .3 | body spin -360 stretch .04 | leg out .1 back .45
      home   end      soft  | legs home"""),
    says(StillSpace, """
      length .98  hit .09
      shut   .09      snap  | hips up .06 | chest lean -4 turn -20 | head nod -4 | hands chest in .1 grip .5 | body stretch .16 | leg up .4 out .1 toe 70 | face asleep
      whirl  .29      firm  | hips up .1 | chest turn 0 | hands chest in .15 up .1 | body stretch .22 spin 420 | leg up .5 out .2 toe 75
      stop   .49      snap  | hips up .02 | chest lean -14 turn 20 tilt 8 | head nod -6 tilt -10 | hand high out .3 grip .05 wrist -30 | off wide up .05 fwd .3 grip .05 wrist 20 | body stretch .06 spin 720 | leg out .16 back .5 toe 50 | face proud
      held   .72      float | chest lean -18 turn 26 | hand high out .4 back .1
      home   end      soft  | legs home"""),
    says(StillSpace2, """
      length .84  hit .09
      shut   .09      snap  | hips up .06 | chest lean -4 turn 20 | head nod -4 | hands chest in .1 grip .5 | body stretch .16 | offleg up .4 out .1 toe 70 | face asleep
      whirl  .27      firm  | hips up .1 | chest turn 0 | body stretch .22 spin -420 | offleg up .5 out .2 toe 75
      stop   .45      snap  | hips down .1 | chest lean 10 turn -14 | head nod -14 tilt 10 | hands wide down .1 fwd .3 grip .05 wrist -30 | body stretch 0 spin -720 | offleg out .1 back .6 toe 50 | face proud
      home   end      soft  | legs home"""),
    says(StillR, """
      length 1.1  hit .2
      sink   hit*.5   snap  | hips down .26 | chest lean 30 turn -16 | head nod 0 | hands mid .3 down .5 fwd .7 grip .1 | body squash .16 | leg back .3 out .1 | face lids .8
      call   hit      slam  | hips up .12 | chest lean -20 turn 0 | head nod -14 | hands out .5 up .9 fwd .1 grip 0 big .25 wrist -20 | body stretch .22 | leg back .4 up .1 toe 70 | face lids -.6 brows .6 mouth .4
      open   hit+.3   soft  | hips up .1 | chest lean -22 | hands out .7 up .7 back .1 wrist -30 | body stretch .14 | leg back .45 | face proud
      home   end      soft  | legs home"""),
    says(StillCall, """
      repeat from a  length 1.5
      a      .3       soft  | hips up .08 side -.05 tilt -5 | chest lean -16 tilt 12 turn 14 | head nod -10 tilt -12 | hand high out .3 fwd .1 palm 90 grip 0 | off out .85 down .24 fwd .4 palm 160 grip 0 | body stretch .12 | leg back .4 | face proud
      b      1.05     float | hips up .08 side .05 tilt 5 | chest lean -16 tilt -4 turn -8 | hand high out .4 back .1 | off out .9 down .1 fwd .3
      c      1.8      float | hips side -.05 tilt -5 | chest tilt 12 turn 14 | hand high out .3 fwd .1 | off out .85 down .24 fwd .4"""),
    says(StillPage, """
      length 1.15  hit .3
      reach  hit*.55  snap  | hips side .1 tilt 8 down .06 | chest tilt 26 lean 4 turn 20 | head tilt 12 nod -8 | hand out 1 down .3 fwd .4 palm 160 grip .3 | off out .3 up .5 fwd .7 grip .3 | body squash .08 | leg out .5 | face straining
      over   hit      slam  | hips side 0 up .1 tilt 0 | chest tilt 0 lean -10 turn 0 | hand overhead big .25 grip .2 | off wide down .1 back .3 | body stretch .22 | leg out .2 up .1 | face furious
      down   hit+.16  snap  | hips side -.14 tilt -10 down .16 | chest tilt -30 lean 16 turn 40 | head tilt -14 nod -16 | hand in 1.1 down .35 fwd .5 palm 0 grip 0 | off wide up .5 back .3 | body squash .12 | offleg out .55 | leg out .2
      stay   hit+.42  float | hips down .1 | chest tilt -24 lean 8 turn 34 | hand in 1.1 down .2 fwd .5 | off wide up .6 back .2 | face proud
      home   end      soft  | legs home""")]
