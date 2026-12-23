## Moves every hero has unless it brings its own.

import ../../rig/moves
import movetext

let CommonMoves* = [
  says(Q, "like throw"),
  says(Space, "like leap"),
  says(R, "like release"),
  says(Q2, "like release"),
  says(Space2, "like release"),
  says(R2, "like release"),
  says(Fall, "like meteor"),
  says(Win, "like dance"),
  says(Lose, "like slump"),
  says(Attack, """
    turns  length .5  hit .17
    coil   hit*.5   firm  | hips turn -24 back .1 down .07  | chest turn -48 lean -5 tilt 8  | head nod 3  | hand back out .72 up .04 palm 30 grip 1 | off mid .06 fwd .95 up .04 grip .2 | legs out .15 | body squash .07 | face lids .3 brows .7 corners -.4 effort .6
    hit    hit      slam  | hips turn 28 fwd .24 down .09   | chest turn 46 lean 23 tilt -6  | head nod -12 | hand mid 0 fwd 1.6 up .05 palm 0 big .25 grip 0 | off hip back .36 elbow 30 grip 1 | body stretch .1 | face furious
    past   hit+.075 firm  | hips turn 33 fwd .2             | chest turn 60 lean 27 tilt -10 | hand mid -.34 fwd 1.2 down .1 wrist 15
    back   hit+.2   firm  | hips turn 12 fwd .06 down .05   | chest turn 22 lean 11 tilt 0   | hand mid .16 fwd .66 down .02 wrist 0 grip .6 | off guard grip .8 | body stretch 0 | face calm
    home   end      loose"""),
  says(Throw, """
    length .85  hit .36
    dip    hit*.3   firm  | hips down .15 back .03 | chest lean 24 turn -10 | head nod 6 | hands mid .2 down .66 fwd .5 grip .6 | body squash .14 | face lids .4 brows .5 corners -.6 effort .7
    raise  hit*.74  firm  | hips up .05 back .16 lean -8 | chest lean -30 turn -12 | head nod 14 | hands out .4 up .8 back .15 elbow 15 grip 1 | body stretch .12 | leg up .4 fwd .36 toe -10
    throw  hit      slam  | hips fwd .3 down .08 lean 10 | chest lean 32 turn 4 | head nod -16 | hands mid .7 fwd 1.4 up .2 wrist -10 big .25 grip 0 | leg fwd .56 | body stretch .13 | face furious
    past   hit+.1   loose | hips fwd .24 down .16 | chest lean 50 | hands mid .6 fwd .75 down .85 wrist 25 | body squash .08
    gather hit+.27  soft  | hips fwd .08 down .06 lean 0 | chest lean 14 turn 0 | head nod -4 | hands out .3 down .5 fwd .3 elbow 25 wrist 0 grip .5 | body squash 0 | face calm
    home   end      loose | leg home"""),
  says(Sweep, """
    length .9  hit .15
    coil   hit*.38  snap  | hips turn -22 down .15 | chest turn -36 lean 13 | head nod -6 | hand wide back .3 down .1 grip 1 | off mid -.2 fwd .6 down .12 grip .8 | legs out .12 | body squash .12 | face lids .4 brows .8 effort .8
    hit    hit      slam  | hips turn 0 down .06 | chest turn 22 lean 9 tilt -8 | hand wide up .06 fwd .3 big .25 grip .2 | off wide up .1 back .2 big .25 grip .2 | body spin 66 stretch .08 | leg up .22 out .42 toe 30 | face furious
    round  hit+.2   firm  | hips down .12 | chest turn 40 lean 12 tilt -4 | hand mid -.1 fwd .95 | off wide back .45 up .1 | body spin 270 squash .08 | leg out .14
    settle hit+.42  soft  | hips down .04 | chest turn 14 lean 5 tilt 0 | hand mid .3 fwd .6 down .2 grip .6 | off guard grip .6 | body spin 360 squash 0 | face calm
    home   end      loose"""),
  says(Leap, """
    length 1.05  lands .6
    dip    .05      snap  | hips down .16 | chest lean 22 | head nod -14 | hands out .4 down .62 back .5 grip .9 | body squash .12 | face brows .5 effort .7
    push   hit*.22  snap | hips up .03 | chest lean -10 | head nod -8 | hand mid .3 up .95 fwd .4 grip .9 | off out .4 down .55 back .6 grip .9 | leg back .42 up .04 toe 62 | offleg back .2 up .02 toe 50 | body stretch .18
    tuck   hit*.52  soft | hips lean 12 | chest lean 22 | head nod 2 | hand out .5 up .5 back .45 grip .8 | off mid .3 fwd .95 up .1 grip .3 | leg up .5 fwd .45 toe 15 | offleg up .2 back .35 toe 55 | body stretch 0 | face happy
    reach  hit-.07  firm | hips lean 0 | chest lean 5 | head nod 8 | hand out .35 up .85 back .3 grip .8 | off out .4 down .15 fwd .75 grip .2 | leg up .05 fwd .32 toe -12 | offleg up .16 back .12 toe 30 | body stretch .08
    land   hit+.08  snap | hips down .3 | chest lean 36 | head nod -12 | hand out .3 down .85 fwd .6 grip .3 | off out .65 up .2 back .6 grip .8 | legs out .12 | body squash .16 | face lids .5 brows .4 corners -.5
    rise   hit+.28  soft  | hips up .02 | chest lean -4 | head nod -2 | hands out .4 down .66 back .15 grip .4 | body stretch .05 | face calm
    home   end      loose"""),
  says(Hop, """
    length .75  lands .5
    dip    .04      snap  | hips down .08 | chest lean 10 | hands out .3 down .7 back .3 | body squash .1
    up     .15      snap | hips up .03 | chest lean -2 | hand out .35 up .6 fwd .5 | off out .5 down .55 back .5 | leg up .1 back .24 toe 50 | offleg up .05 back .1 toe 45 | body stretch .12
    hang   hit*.62  soft | chest lean 8 | hand out .4 up .35 fwd .6 | off out .6 down .35 back .5 | leg up .36 fwd .16 | offleg up .24 back .08 toe 30 | body stretch .02
    reach  hit-.06  firm | chest lean 4 | hand out .5 down .1 fwd .55 | off out .6 up .25 back .4 | leg up .04 fwd .2 toe -8 | offleg up .08 back .08 toe 15
    land   hit+.06  snap  | hips down .15 | chest lean 18 | hands out .4 down .74 fwd .2 | body squash .12 | legs home
    home   end      loose"""),
  says(Release, """
    length .6  hit .1
    hit    hit      slam  | hips turn 26 fwd .34 down .1 | chest turn 52 lean 26 | head nod -12 | hand mid .05 fwd 1.6 up .06 big .25 grip 0 | off back grip 1 | leg fwd .56 | body stretch .16 tremble 0 | face furious
    past   hit+.12  loose | hips fwd .24 | chest turn 74 lean 32 | hand mid -.4 fwd .9 down .25
    gather hit+.28  soft  | hips fwd .06 down .05 turn 6 | chest turn 14 lean 10 | hand mid .2 fwd .6 down .1 grip .6 | off guard grip .6 | face calm
    home   end      loose | leg home"""),
  says(Meteor, """
    length 2.1  lands 1.2
    dive   .12      firm  | hips lean 8 | chest lean 6 turn 12 | head nod 14 look 0 | hand mid .1 up .95 grip 1 | off wide down .3 back .3 grip 1 | leg up .05 back .3 toe 60 | offleg up .4 fwd .3 toe 40 | body stretch .1 | face furious
    fall   hit*.5   float | chest lean 10 turn -6 | hand mid .16 up .92 fwd .1 | off wide back .4 | leg up .1 back .22 | offleg up .46 fwd .26
    brace  hit-.03  float | hips lean 0 | chest lean 0 turn 14 | head nod 26 | hand high back .2 | off mid .3 fwd .85 down .3 grip .2 | leg up .22 fwd .3 toe -5 | offleg up .06 back .2 toe 40 | body stretch .2
    slam   hit+.055 slam  | hips fwd .06 | chest lean 52 turn 28 | head nod 8 | hand bite in .2 down 1.12 fwd .8 | off back .5 up .55 out .7 | leg back .56 out .1 | offleg fwd .34 out .16 | body squash .24
    sink   hit+.13  snap  | hips down .42
    hold   hit+.34  soft  | hips down .4 | chest lean 46 turn 23 | head nod -30 | hand in .2 down 1.05 fwd .8 | body squash .08 | face lids .2 brows .9 corners .6
    rise   hit+.62  firm  | hips down .02 fwd 0 | chest lean -2 turn 0 | head nod -4 look 1 | hands hip elbow 30 | body stretch .07 | legs out .12
    stand  end-.1   soft  | hips down 0 | chest lean 2 | body stretch 0 | face calm
    home   end+.1   loose | legs home"""),
  says(Sail, """
    length 1.8  lands 1.18
    up     hit*.16  snap  | hips lean -6 | chest lean -14 | head nod 8 | hands out .4 up .9 grip .1 | leg up .4 fwd .3 toe 20 | offleg up .05 back .3 toe 60 | body stretch .16 | face surprised
    lie    hit*.4   soft | chest lean 4 | head nod -24 | hand out .5 up .75 back .3 | off out .55 down .5 fwd .55 | leg up .2 back .5 toe 60 | offleg up .1 back .6 toe 60 | body flip -38 stretch .06 | face happy
    kick   hit*.6   soft | chest tilt 10 | hand out .5 up .3 fwd .7 | off out .6 down .5 back .45 | leg up .1 back .6 toe 60 | offleg up .45 fwd .2 toe 20 | body flip -26
    kick2  hit*.78  soft | chest tilt -8 | hand out .6 down .5 back .45 | off out .5 up .3 fwd .7 | leg up .45 fwd .2 toe 20 | offleg up .1 back .5 toe 60 | body flip -8 stretch .02
    reach  hit-.07  firm | hips lean 0 | chest lean 4 tilt 0 | head nod 6 | hand out .4 up .8 back .25 | off out .45 down .2 fwd .65 | leg up .04 fwd .28 toe -10 | offleg up .14 back .1 toe 25 | body flip 0 stretch .1
    land   hit+.08  snap | hips down .3 | chest lean 34 | head nod -12 | hand out .3 down .85 fwd .6 grip .3 | off out .65 up .2 back .6 grip .8 | legs out .12 | body squash .16 | face lids .5 brows .4
    rise   hit+.3   soft  | hips up .02 | chest lean -4 | head nod -2 | hands out .4 down .66 back .15 grip .4 | body stretch .05 | legs home | face calm
    home   end      loose"""),
  says(Land, """
    length .55  hit .03
    down   hit+.05  snap | hips down .26 | chest lean 30 | head nod -12 | hand out .35 down .85 fwd .5 grip .4 | off out .65 up .1 back .55 grip .8 | body squash .14
    rise   hit+.24  soft  | hips up .02 | chest lean -3 | head nod 0 | hands out .4 down .7 back .1 | body stretch .04
    home   end      loose"""),
  says(Dance, """
    repeat from a  length 1.84
    in     .2       firm  | hips down .1 | hands guard grip .8 | body squash .08 | face happy
    a      .43      snap  | hips up .03 side .13 tilt 9 turn 16 | chest tilt -12 turn -14 lean -4 | head tilt 14 | hand high out .3 | off hip elbow 40 | body stretch .1 | offleg up .22 out .34 toe 20
    a2     .66      snap  | hips down .13 side .04 tilt 0 | chest tilt 4 lean 12 | head nod 8 tilt 4 | hand ear out .35 | off guard | body squash .12 | offleg out .1
    b      .89      snap  | hips up .03 side -.13 tilt -9 turn -16 | chest tilt 12 turn 14 lean -4 | head nod 0 tilt -14 | off high out .3 | hand hip elbow 40 | body stretch .1 | leg up .22 out .34 toe 20
    b2     1.12     snap  | hips down .13 side -.04 tilt 0 | chest tilt -4 lean 12 | head nod 8 tilt -4 | off ear out .35 | hand guard | body squash .12 | leg out .1
    c      1.35     snap  | hips up .06 side 0 turn 0 | chest lean -10 tilt 0 turn 0 | head nod -14 tilt 0 | hands high out .4 | body stretch .16 | legs home
    c2     1.58     snap  | hips down .17 | chest lean 22 | head nod 6 | hands out .1 down .3 fwd .6 elbow 30 | body squash .15
    d      1.81     snap  | hips up .06 | chest lean -12 | head nod -16 | hands high out .25 | body stretch .17
    d2     2.04     snap  | hips down .16 | chest lean 20 | head nod 6 | hands guard elbow 25 | body squash .14"""),
  says(Wave, """
    length 1.9  hit .3
    up     .3       snap  | hips side .08 tilt 5 up .02 | chest lean -8 tilt -8 | head nod -8 tilt 8 | hand high out .55 grip 0 | off hip elbow 40 grip .9 | body stretch .08 | face happy
    out    .55      firm  | hand high out .95 | head tilt 12
    in     .8       firm  | hand high out .3 | head tilt 6
    out2   1.05     firm  | hand high out .95 | head tilt 12
    in2    1.3      firm  | hand high out .3 | head tilt 6
    out3   1.55     firm  | hand high out .8
    home   end      loose"""),
  says(PoseStill, """
    repeat from b  length 5
    a      .55      soft  | hips side .06 tilt 7 turn 8 | chest lean -8 tilt -8 turn -12 | head nod -3 tilt 6 | hand hip elbow 40 grip .9 | off out .3 down .84 fwd .04 grip .5 | legs out .04 | face proud
    b      2.4      float | hips side .07 up .015 | chest lean -12 | head nod -5 tilt 7 turn 4
    c      4.4      float | hips side .055 up 0 | chest lean -8 | head nod -2 tilt 4 turn -4"""),
  says(Slump, """
    repeat from out  length 2
    sigh   .32      soft  | hips up .02 | chest lean -8 | head nod -10 | hands out .2 down .85 shrug 14 grip 0 | body stretch .04 | face lids .6 brows -.8 mouth .4 corners -.3
    drop   .85      loose | hips down .16 back .05 lean 10 | chest lean 34 | head nod 24 tilt 6 | hands in .02 down .9 fwd .3 shrug -8 palm -20 | body squash .06 | face lids .35 brows -1 mouth 0 corners -.6
    out    2.3      float | hips down .17 side .03 | chest lean 37 tilt 2 | head nod 27 tilt 8 | hands in .02 down .92 fwd .32
    in     3.7      float | hips down .15 side -.03 | chest lean 31 tilt -2 | head nod 22 tilt 2 | hands in 0 down .9 fwd .27"""),
  says(Dizzy, """
    repeat from a  length 1.4
    a      .3       float | hips side .11 down .06 lean 2 | chest tilt 9 lean 10 | head tilt 20 nod 8 turn 14 look 0 | hands out .3 down .8 fwd .05 grip 0 | face dizzy
    b      .65      float | hips side .02 fwd .1 down .08 lean 8 | chest tilt 0 lean 20 | head tilt 2 nod 14 turn 0 | hands out .22 down .8 fwd .22
    c      1.0      float | hips side -.11 fwd 0 down .05 lean 2 | chest tilt -10 lean 8 | head tilt -20 nod 6 turn -14 | hands out .34 down .76 fwd .02
    d      1.35     float | hips side -.02 back .1 down .04 lean -6 | chest tilt 0 lean -10 | head tilt -2 nod -14 turn 0 | hands out .4 down .72 back .1"""),
  says(Rooted, """
    repeat from pull  length 1
    look   .2       firm  | hips down .1 | chest lean 22 | head nod 22 look .6 | hands out .5 down .5 fwd .2 grip .3 | face surprised
    pull   .48      firm  | hips up .05 side .09 back .06 | chest lean -10 tilt 11 turn -18 | head nod 4 tilt -10 | hand high out .4 | off out .5 down .3 back .3 | body stretch .09 tremble .25 | face straining
    sink   .72      loose | hips down .13 side 0 fwd .04 | chest lean 26 tilt 0 turn 0 | head nod 10 tilt 0 | hands out .4 down .6 fwd .3 | body squash .09 tremble 0
    pull2  1.02     firm  | hips up .05 side -.09 back .06 | chest lean -10 tilt -11 turn 18 | head nod 4 tilt 10 | off high out .4 | hand out .5 down .3 back .3 | body stretch .09 tremble .25
    sink2  1.26     loose | hips down .13 side 0 fwd .04 | chest lean 26 tilt 0 turn 0 | head nod 10 tilt 0 | hands out .4 down .6 fwd .3 | body squash .09 tremble 0"""),
  says(Tumble, """
    repeat from a  length 1
    a      .2       loose | chest lean -10 tilt 8 turn 14 | head nod -14 | hand high out .5 grip 0 | off wide down .3 back .2 grip 0 | leg up .34 fwd .3 out .1 toe 20 | offleg up .1 back .26 out .1 toe 50 | body stretch .05 | face surprised
    b      .46      loose | chest lean 10 tilt -8 turn -12 | head nod 4 | hand wide fwd .4 | off high out .4 back .1 | leg up .12 back .26 out .15 toe 50 | offleg up .4 fwd .3 out .12 toe 20 | body squash .03"""),
  says(Flat, """
    repeat from lie  length 1
    down   .07      firm | chest lean 14 tilt 0 turn 0 | head nod 14 | hand out .5 up .7 fwd .3 grip 0 | off out .7 down .45 fwd .35 grip 0 | legs up .24 fwd .3 out .14 toe 10 | body squash .1 | face hurt
    lie    .3       loose | chest lean 0 | head nod 6 | hand out .45 up .8 fwd .06 | off out .7 down .55 fwd .08 | leg up .06 fwd .06 out .16 toe 24 | offleg up .14 fwd .14 out .1 toe 10 | body squash 0
    still  .8       float | chest lean 2 | head nod 8 tilt 6 | hand out .5 up .75 fwd .06 | off out .7 down .6 fwd .08"""),
  says(Getup, """
    length .78
    curl   end*.2   firm  | hips lean -4 | chest lean 32 | head nod 26 | hands out .5 down .1 fwd .35 grip .6 | legs up .62 fwd .5 toe 10 | body squash .08 | face straining
    roll   end*.52  snap  | body flip 10 drop .02 | hips down .3 lean 10 | chest lean 38 | head nod -10 | hands mid .3 fwd .8 down .3 | legs home
    up     end*.76  snap  | body flip 0 drop 0 stretch .09 | hips down 0 fwd .02 | chest lean -4 | head nod -4 | hands out .4 down .3 fwd .4 | face brows .4
    home   end      loose""")]
