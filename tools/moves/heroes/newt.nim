## Newt's bearing and moves.

import ../../../rig/moves
import ../[bearing, movetext]

let NewtBearing* = Bearing(quick: 0.92, loose: 1.05, drag: 1.5, weight: 0.9, cadence: 0.5, lift: 1.1,
    reach: 1.2, heels: 0.8, lands: -0.2, twist: 0.7, lean: 0.8, stagger: 1.6,
    toesOut: 0.42, breath: 1.2, restless: 0.7, chin: 16, stand: "it 0 | hips side .03 fwd .04 tilt 4 lean -5 | chest lean 4 turn 5 tilt -3 | head nod -3 tilt -6 | off in .3 down .55 back .42 elbow 50 palm 60 grip .5 | hand out .7 down .1 fwd .52 elbow -80 palm -90 wrist 0 grip .2 | face brows .2 corners .25",
    run: """
      land  0   | hips turn -14 tilt -3 down .08 lean 7 | chest turn 10 lean 15 tilt 3 | head nod -11 | hand out .72 up .2 fwd .5 elbow -80 palm -90 | off in .3 down .55 back .42 elbow 50 palm 60 grip .5 | body squash .04
      low   .06 | hips turn -12 tilt -6 down .16 lean 9 | chest turn 9 lean 21 tilt 5 | head nod -17 | hand out .7 up .28 fwd .5 elbow -80 palm -90 | body squash .1
      off   .13 | hips turn -6 tilt -4 up 0 lean 5 | chest turn 4 lean 13 tilt 3 | head nod -10 | hand out .7 up .1 fwd .52 elbow -80 palm -90 | body stretch .12
      high  .22 | hips turn 2 tilt 0 up .25 lean 0 | chest turn -2 lean 4 tilt 0 | head nod -3 | hand out .72 down .14 fwd .48 elbow -80 palm -90 | body stretch .05
      hang  .36 | hips turn 10 tilt 2 up .26 lean -3 | chest turn -8 lean -2 tilt -2 | head nod 0 | hand out .74 down .2 fwd .46 elbow -80 palm -90 | body stretch 0
      near  .45 | hips up .03 lean 2
      land2 .5  | hips turn 14 tilt 3 down .08 lean 7 | chest turn -10 lean 15 tilt -3 | head nod -11 | hand out .72 up .2 fwd .5 elbow -80 palm -90 | off in .3 down .55 back .42 elbow 50 palm 60 grip .5 | body squash .04
      low2  .56 | hips turn 12 tilt 6 down .16 lean 9 | chest turn -9 lean 21 tilt -5 | head nod -17 | hand out .7 up .28 fwd .5 elbow -80 palm -90 | body squash .1
      off2  .63 | hips turn 6 tilt 4 up 0 lean 5 | chest turn -4 lean 13 tilt -3 | head nod -10 | hand out .7 up .1 fwd .52 elbow -80 palm -90 | body stretch .12
      high2 .72 | hips turn -2 tilt 0 up .25 lean 0 | chest turn 2 lean 4 tilt 0 | head nod -3 | hand out .72 down .14 fwd .48 elbow -80 palm -90 | body stretch .05
      hang2 .86 | hips turn -10 tilt -2 up .26 lean -3 | chest turn 8 lean -2 tilt 2 | head nod 0 | hand out .74 down .2 fwd .46 elbow -80 palm -90 | body stretch 0
      near2 .95 | hips up .03 lean 2""",
    air: "it 0 | hips lean -10 | chest lean 8 | head nod -8 | hand mid .26 fwd .6 down .4 palm 20 grip .1 | off mid .34 fwd .45 down .6 palm 20 grip .1 | leg out .62 up .62 fwd .15 toe 50 | offleg out .62 up .5 back .05 toe 60 | body squash .04 | face surprised",
    idle: @["""
      length 8
      a 0    | chest turn 5 lean 4 | head nod -3 tilt -6 | hand out .7 down .1 fwd .52
      b 1.4  | chest turn 9 lean -5 | head nod -16 tilt 6 turn -16 | hand out .66 up .02 fwd .54
      c 3.2  | chest turn 10 lean -7 | head nod -19 tilt 10 turn -20 | hand out .66 up .06 fwd .54
      d 4.6  | chest turn 5 lean 4 | head nod -3 tilt -6 | hand out .7 down .1 fwd .52
      e 6.4  | chest turn 3 lean 5""",
    """
      length 8
      a 0    | hips side .03 tilt 4 up 0
      b 1.5  | hips side -.05 tilt -4 up .02 | chest tilt 3 | head tilt 5
      c 3    | hips side -.02 tilt 0 up .3 | chest lean -4 | head nod -10
      d 4.4  | hips side -.04 tilt -3 up 0 | chest lean 4 | head nod -3
      e 5.8  | hips side .03 tilt 4 | chest tilt -3 | head tilt -6"""])

let NewtMoves* = [
    says(Attack, """
      length .72  hit .15
      draw   hit*.5   snap  | hips back .2 up .06 turn -10 lean -6 | chest turn -18 lean -14 tilt -4 | head nod 4 | hand mid .56 fwd .4 up .25 elbow -80 palm -90 grip .15 | body stretch .07 | face lids .7 brows .5 corners .3
      push   hit      slam  | hips fwd .4 down .14 turn 10 lean 6 | chest turn 18 lean 25 | head nod -15 | hand mid .05 fwd 1.5 up .12 elbow -80 palm -90 wrist -45 big .25 grip 0 | leg back .5 | body stretch .1 | face brows .7 mouth .4 corners .5
      drift  hit+.13  loose | hips back .3 up .2 turn 2 lean -4 | chest turn 4 lean -9 | head nod 1 | hand mid .3 fwd 1.05 up .42 wrist -10 elbow -80 palm -90 | leg up .5 fwd .6 toe -14 | body stretch .03 | face calm
      hang   hit+.3   float | hips back .2 | chest lean -6 | hand mid .5 fwd .9 up .3 wrist 0 elbow -80 palm -90
      home   end      loose | leg home"""),
    says(DropBlow, """
      length 1.2  hit .15
      reach  hit*.7   snap  | hips up .12 side .26 tilt 10 | chest lean 2 turn -12 tilt 7 | head nod -16 turn -26 tilt 4 | hand out 1.5 up .38 fwd .3 elbow 0 palm -200 wrist -30 grip 0 | off in .3 down .55 back .42 elbow 50 palm 60 grip .5 | offleg out .5 up .14 | body stretch .15 | face lids 1 brows .9 mouth .3
      grab   hit+.07  snap  | hips up .12 side .24 tilt 10 | hand out 1.45 up .44 fwd .28 elbow 0 palm -230 wrist -10 grip 1 | body stretch .12
      hang   hit+.34  soft  | hips up .4 side .1 tilt -5 | chest lean -4 turn -10 tilt 2 | head nod -12 turn -8 tilt 0 | hand out 1.35 up .6 fwd .28 elbow 0 palm -240 grip 1 | leg up .3 back .3 toe 40 | offleg up .34 back .1 out .1 toe 40 | body stretch .2 | face straining
      pull   hit+.55  slam  | hips down .6 side -.1 tilt -4 turn 12 | chest lean 32 turn 24 tilt -4 | head nod -10 turn 0 | hand in .1 down .8 fwd .3 elbow 30 palm -270 grip 1 | body squash .2 | leg out .2 | offleg out .3 | face furious
      sink   hit+.64  firm  | hips down .66 side -.12 tilt -4 turn 12 | chest lean 36 turn 26 | body squash .23 | face proud
      up     hit+.9   soft  | hips down .1 | chest lean 6 | head nod 0 | hand mid .5 down .3 fwd .6 palm -195 grip .2 | body stretch .04 | legs home
      home   end      loose"""),
    says(Q, """
      length 1.15  hit .2
      pick   hit*.5   snap  | hips back .3 down .3 turn -14 | chest lean -15 turn -18 tilt -6 | head nod 8 | hand firm high up 1.0 back .55 out .25 grip .6 | off mid .1 fwd 1 up .1 palm 60 grip .1 | body squash .06 | face straining
      bowl   hit      slam  | hips fwd .5 down .55 turn 14 lean 10 | chest lean 32 turn 14 | head nod -26 | hand mid .25 fwd 1.0 down .9 palm -185 big .25 grip 0 | off back .8 up .5 out .6 palm 0 grip .1 | leg back 1 out .1 | offleg fwd .6 | body stretch .08 | face furious
      reach  hit+.12  firm  | hips fwd .55 down .5 | chest lean 27 turn 20 | hand mid .2 fwd 1.3 up .1 palm -195
      watch  hit+.42  soft  | hips fwd .3 up .1 turn 6 tilt 8 lean 4 | chest lean 16 turn 12 tilt 8 | head nod -12 tilt 14 | hand mid .35 fwd 1.05 up .4 palm -240 | off back .3 up .25 out .85 | leg up .5 back .7 in .6 toe 50 | body stretch .04 | face lids 1 brows .8 corners .3
      still  hit+.7   float | hips fwd .26 | chest lean 13 tilt 6 | head tilt 10
      home   end      loose | leg home | offleg home"""),
    says(Q2, """
      length 1  hit .05
      clap   hit      snap  | hips down .25 back .1 | chest lean 16 turn 0 | head nod -6 | hands mid .32 fwd .95 up .14 palm 90 grip 0 elbow 30 big .2 | body squash .08 | face lids .5 brows .7 effort .8
      press  .42      float | hips down .5 back .15 | chest lean 24 | head nod -10 | hands mid .1 fwd .86 up .08 grip .1 shrug 12 | body squash .17 tremble .5 | face straining
      burst  .52      slam | hips up .35 back .05 | chest lean -15 | head nod -14 | hand out .5 up .95 fwd .2 grip 0 palm 30 | off out .8 up .2 fwd .4 grip 0 palm 30 | body stretch .18 tremble 0 | face surprised corners .8
      open   .62      firm | hips up .3 | chest lean -13 | hand out .55 up 1 fwd .1 | off out .85 up .1 fwd .3
      fall   .8       soft | hips up 0 | chest lean -3 | hand out .7 up .3 | off out .7 down .5 fwd .2 | body stretch .02 | face happy
      home   end      loose"""),
    says(R, """
      length 2.95  hit .2
      hold   hit*.58  snap  | hips down .6 back .1 | chest lean 34 turn 0 | head nod 18 | hand mid .14 down .35 fwd .6 elbow 40 palm -195 grip 1 | off mid .14 down .35 fwd .6 elbow 40 grip 1 | body squash .2 tremble .5 | face lids 0 brows .8 effort 1 corners -.4
      open   hit      slam | hips up .5 | chest lean -14 | head nod -28 | hand out .4 up 1 fwd .15 palm -190 big .25 grip 0 | off out .8 up .15 fwd .4 palm 170 big .25 grip 0 | leg up .5 fwd .3 out .2 toe 20 | offleg up .1 back .3 out .3 toe 50 | body stretch .2 tremble 0 | face lids 1 brows 1 mouth .8 corners .8
      hang   hit+.12  firm | chest lean -14 | hand out .45 up 1.05 palm -195 | off out .8 up .25 fwd .35 | leg up .46 fwd .25 out .2 | offleg up .1 back .28 out .28 | body stretch .15
      down   hit+.4   soft | hips up .1 | chest lean -9 | hand out .5 up .9 palm -195 | off out .75 down .1 fwd .4 | legs home | body stretch .06
      under  hit+1.05 soft | hips down .16 | chest lean 3 | head nod -12 | hand out .5 up .6 fwd .3 palm -195 | off out .6 down .45 fwd .4 | body stretch 0 | face calm
      lift   hit+1.7  float | hips up .18 | chest lean -13 | head nod -24 | hand high out .6 up .95 palm -190 | off high out .6 up .95 palm 170 | body stretch .08 | face happy
      keep   hit+2.6  float | hips up .1 | chest lean -10 | head nod -20 | hand high out .68 up 1.02 palm -195 | off high out .68 up 1.02
      home   end      loose | legs home"""),
    says(Bring, """
      length .85  hit .45
      lift   .24      soft  | hips up .2 | chest lean -12 | head nod -16 | hand out .32 up 1.15 fwd .15 palm 0 grip 0 | body stretch .09
      down   hit      slam  | hips down .4 | chest lean 24 | head nod -10 | hand bite mid .45 down .75 fwd .75 palm 0 big .25 grip 0 | body squash .14 | face proud
      sink   hit+.09  firm  | hips down .46 | chest lean 27 | body squash .16
      home   end      loose"""),
    says(Ceiling, """
      repeat from b  length 4.6
      go     .08      snap  | hips up .4 | chest lean -12 | head nod -10 | hands wide up .55 palm 40 grip 0 | legs up .35 out .2 toe 40 | body stretch .15 | face happy
      turn   .28      soft  | hips up 0 | chest lean 6 | head nod 2 | hands out .7 down .05 fwd .3 palm 50 | legs home | body stretch .02
      a      .6       soft  | chest lean -7 | head nod -14 | hand in .3 down .55 back .42 elbow 50 palm 60 grip .5 | off in .3 down .55 back .42 elbow 50 palm 60 grip .5 | face proud
      b      2.1      float | chest lean -9 turn 5 | head nod -16 tilt 5
      c      3.7      float | chest lean -6 turn -5 | head nod -12 tilt -5
      a2     5.2      float | chest lean -7 turn 0 | head nod -14 tilt 0"""),
    says(OverQ, """
      like q
      pick | hips down .1 back .1 | body stretch .04
      bowl | hips down .1 fwd .2 | chest lean 8 turn 10 | head nod -14 | hand mid .3 fwd .7 up .95 palm 0 grip 0 | off out .6 down .2 back .3 | legs home
      reach hit+.12 firm | hips fwd .1 down 0 | chest lean -4 | hand mid .35 fwd .8 up 1 palm 0
      watch hit+.42 soft | hips fwd 0 up 0 tilt 0 | chest lean -8 tilt 4 | head nod -24 tilt 8 | hand mid .4 fwd .9 up .7 palm 0 | off in .3 down .55 back .42 elbow 50 palm 60 grip .5 | face lids 1 brows .8
      still hit+.7 float | chest lean -6 | head nod -20 tilt 4"""),
    says(Down, """
      length .75  hit .04
      knees  hit+.05  snap | hips down .6 | chest lean 22 | head nod -12 | hand out .45 down .6 fwd .5 palm 30 grip 0 | off out .7 up .45 back .4 palm 30 grip 0 | legs out .16 | body squash .17
      sink   hit+.13  firm | hips down .62 | chest lean 24 | hand out .45 down .7 fwd .5 palm 30 | off out .7 up .3 back .4 | body squash .19
      rise   hit+.4   soft | hips up .1 | chest lean -7 | head nod 2 | hand out .6 down .6 fwd .2 palm 0 | off out .6 down .5 back .2 | body stretch .07
      home   end      loose | legs home"""),
    says(Land, "like down"),
    says(Hop, """
      length .78  hit .5
      dip    .05      snap  | hips down .3 | chest lean 12 | body squash .09
      step   .17      snap  | hips up .1 lean -2 | chest lean 2 | head nod -2 | hand out .7 up .05 fwd .45 elbow -80 palm -90 | off in .3 down .55 back .42 elbow 50 palm 60 grip .5 | leg up 1 fwd .7 out .05 toe 0 | offleg up .1 back .1 toe 60 | body stretch .1 | face proud
      stand  .33      soft  | hips up .1 | chest lean -4 | leg up .2 fwd .2 toe 0 | offleg up .7 fwd .55 toe 10 | body stretch .04
      land   hit      snap  | hips down .3 | chest lean 14 | legs home | body squash .11
      home   end      loose"""),
    says(Tumble, """
      repeat from b  length 1.1
      a      .16      loose | chest lean 6 | head nod -14 | hands mid .22 fwd 1.1 up .5 palm 20 grip 0 | legs out .1 back .4 up .1 toe 60 | body stretch .1 | face surprised
      b      .5       soft | chest lean -10 | head nod -20 | hand out .4 up .75 back .2 palm 60 | off out .6 down .45 fwd .4 palm 60 | leg out .3 up .65 fwd .3 toe 10 | offleg out .4 up .2 back .3 toe 45 | body squash .05
      c      .82      firm  | chest lean 4 | hands out .3 down .5 fwd .1 palm 60 | legs out .2 back .5 up .1 toe 70 | body stretch .13
      a2     1.26     soft  | chest lean 6 | head nod -14 | hands mid .22 fwd 1.1 up .5 palm 20 grip 0 | legs out .1 back .4 up .1 toe 60 | body stretch .1"""),
    says(Getup, """
      length .84
      stiff  end*.26  firm  | hips lean 0 | chest lean -2 | head nod 0 | hands in .1 down .85 fwd .05 palm 10 grip .4 | legs down .1 toe 0 | body stretch .08 | face lids .5 brows .5
      up     end*.72  soft  | body flip 0 drop 0 stretch .1 | hips up .1 | chest lean -4 | head nod -4 | legs home
      home   end      loose"""),
    says(Sail, """
      length 1.85  lands 1.18
      up     hit*.17  firm  | hips lean -4 | chest lean -10 | head nod 6 | hands out .5 up .3 fwd .2 grip .1 | legs up .1 back .15 toe 40 | body stretch .1 | face brows .6 lids -.2
      sit    hit*.38  soft  | body flip 36 stretch 0 | hips lean -8 | chest lean 2 | head nod 14 | off back .3 up .9 out .1 elbow 60 | hand out .72 fwd .4 elbow -80 palm -90 | leg up .6 fwd .9 toe 20 | offleg up .42 fwd .7 in .1 toe 10 | face happy
      rock   hit*.57  soft  | body flip 2 | head tilt 9 nod 4 | leg up .8 fwd .5 toe -10 | hand out .6 up .55 fwd .3 elbow -80 palm -90
      rock2  hit*.76  soft  | body flip 28 | head tilt -4 nod 12 | leg up .45 fwd .95 toe 40 | hand out .72 fwd .4 elbow -80 palm -90
      stand  hit-.07  firm | hips lean 0 | chest lean -2 | head nod 4 tilt 0 | hand out .4 up .6 grip .1 | off out .55 down .45 fwd .3 grip .1 | leg up .04 fwd .26 toe 0 | offleg up .18 back .1 toe 30 | body flip 0
      land   hit+.09  snap | hips down .3 | chest lean 22 | head nod -10 | hand out .5 down .65 fwd .5 palm 30 | off out .75 up .2 back .3 | legs home | body squash .14
      rise   hit+.4   soft  | hips up .14 | chest lean -4 | head nod -2 | body stretch .04 | face calm corners .4
      home   end      loose | hands home"""),
    says(Fall, """
      length 2.2  lands 1.2
      sit    .3       soft  | body flip 0 | hips lean -14 | chest lean -6 | head nod 14 | hand out .5 down .1 fwd .6 elbow -80 palm -90 grip .3 | off out .5 down .2 fwd .5 palm 0 grip .6 | leg up .7 fwd .8 in .2 toe -10 | offleg up .5 fwd .8 toe -10 | face calm
      brace  hit-.12  soft | hips lean -4 | chest lean -2 | head nod 10 | hand out .35 up .9 palm 20 | off out .6 down .2 fwd .55 palm 20 | leg up .3 fwd .3 toe 20 | offleg up .05 back .2 toe 45 | body stretch .12
      down   hit+.04  slam | hips down .6 lean 0 | chest lean 22 | head nod -10 | hand out .5 down .75 fwd .5 palm 0 | off out .75 up .35 back .35 palm 0 | legs out .2 | body squash .2 | face surprised
      sink   hit+.12  firm | hips down .66 | chest lean 27 | hand out .5 down .82 fwd .5 palm 0 | off out .75 up .25 back .35 | body squash .22
      rise   hit+.46  soft | hips up .12 | chest lean -8 | head nod -14 | hand out .6 down .5 fwd .3 elbow -80 palm -90 | off out .55 down .6 back .1 palm 165 | body stretch .09 | face happy
      look   hit+.72  soft  | hips up 0 | chest lean -2 | head nod -6 | off in .3 down .55 back .42 elbow 50 palm 60 grip .5 | hand out .7 down .1 fwd .52 elbow -80 palm -90 | legs home
      home   end      loose"""),
    says(Dizzy, """
      like dizzy
      a | hands out .3 down .8 fwd .05 palm 60 grip 0
      b | hands out .22 down .8 fwd .22 palm 60
      c | hands out .34 down .76 fwd .02 palm 60
      d | hands out .4 down .72 back .1 palm 60"""),
    says(Rooted, """
      like rooted
      look | hands out .5 down .5 fwd .2 palm 60 grip .3
      pull | hand high out .4 palm 60
      sink | hands out .4 down .6 fwd .3 palm 60
      pull2 | hand out .5 down .3 back .3 palm 60
      sink2 | hands out .4 down .6 fwd .3 palm 60"""),
    says(Flat, """
      like flat
      down | hand out .5 up .7 fwd .3 palm 60 grip 0
      lie | hand out .45 up .8 fwd .06 palm 60
      still | hand out .5 up .75 fwd .06 palm 60"""),
    says(Win, """
      repeat from b  length 4.4
      jump   .28      snap  | hips up .4 | chest lean -10 | head nod -14 | hands high out .7 grip 0 | legs up .4 out .3 toe 40 | body stretch .17 | face happy
      a      1.0      soft  | hips up .1 | chest lean -4 tilt 0 | head nod -14 tilt 0 | hand out .55 down .32 fwd .55 elbow -80 palm -90 grip .2 | off out .55 down .32 fwd .55 palm 170 grip .1 | legs up .85 fwd .75 in .5 toe 10 | body spin 0 stretch 0
      b      2.1      float | chest lean -8 tilt 5 | head tilt 8 | body spin 90
      c      3.2      float | chest lean -4 tilt 0 | head tilt 0 | body spin 180
      d      4.3      float | chest lean -8 tilt -5 | head tilt -8 | body spin 270
      a2     5.4      float | chest lean -4 tilt 0 | head tilt 0 | body spin 360"""),
    says(Lose, """
      repeat from out  length 3.4
      look   .5       soft  | chest lean -8 | head nod -16 | hand out .5 down .3 fwd .4 elbow -80 palm -90 shrug 14 | off out .5 down .3 fwd .4 palm 165 shrug 14 | face lids -.2 brows -.7 mouth .2 corners -.3
      think  1.0      soft  | hips side .05 tilt 5 | chest lean 6 | head nod 2 tilt 12 | hand mid .14 up .22 fwd .5 elbow 20 grip .8 palm 60 | off mid .1 down .1 fwd .4 elbow 30 grip .8 | face lids .4 brows .5
      bonk   1.42     slam  | hips down .55 | chest lean 16 | head nod 24 tilt 0 | hand out .6 down .1 fwd .2 palm -195 grip 0 | off out .6 down .1 fwd .2 grip 0 | body squash .2 | face hurt
      up     1.62     firm  | hips down .2 | chest lean 8 | head nod 10 | body stretch .03
      rub    2.0      soft  | hips down .24 tilt 0 | chest lean 18 | head nod 14 tilt -10 | hand mid .3 up .85 back .1 palm -195 grip .2 | off in .1 down .8 fwd .2 | face dizzy
      out    3.6      float | hips down .3 side .03 | chest lean 27 tilt 2 | head nod 22 tilt -6 | hand out .1 down .85 fwd .25 palm -195 | face lids .4 brows -1 mouth 0 corners -.6
      in     5.4      float | hips down .27 side -.03 | chest lean 23 tilt -2 | head nod 18 tilt 2 | hand in 0 down .85 fwd .22 palm -195 | off in 0 down .85 fwd .22
      out2   7.0      float | hips down .3 side .03 | chest lean 27 tilt 2 | head nod 22 tilt -6 | hand out .1 down .85 fwd .25 palm -195"""),
    says(Tea, """
      length 5.2
      call   .6       soft  | head nod 4 turn -14 | hand out .6 up .05 fwd .7 palm 100 grip .3
      take   1.0      soft  | hand mid .5 up .1 fwd .8 elbow 20 palm 90 grip .8 | head nod 2 turn -8
      lift   1.7      soft  | chest lean -5 | head nod -6 turn 0 | hand mid .2 up .7 fwd .85 elbow 40 palm 90 grip .8 | face lids .5
      sip    2.2      float | hips up .03 | chest lean -10 | head nod -17 | hand mid .15 up 1 fwd .9 elbow 45 palm 90 grip .8 | face lids 1 corners .4
      drink  2.9      float | chest lean -13 | head nod -24 | hand mid .15 up 1.12 fwd .88 elbow 45 palm 90 grip .8
      ah     3.6      soft  | hips up 0 | chest lean 2 | head nod 2 | hand mid .4 up .1 fwd .75 elbow 20 palm 90 grip .8 | face lids .2 mouth .4 corners 1
      give   4.4      soft  | hand out .6 up .1 fwd .7 palm 100 grip .1 | face corners .4 mouth 0
      home   end      soft"""),
    says(PoseStill, """
      repeat from b  length 6
      a      .9       soft  | hips side .12 tilt 8 turn 14 | chest lean -12 turn -8 tilt -10 | head nod -14 tilt -12 turn -20 look 0 | hand out .78 up .4 fwd .35 elbow -80 palm -90 grip .2 | off in .3 down .55 back .42 elbow 50 palm 60 grip .5 | leg fwd .35 out .06 toe 26 | face lids -.35 brows .3 corners .5
      b      3.0      float | hips side .14 up .03 tilt 9 turn 14 | chest lean -14 turn -8 tilt -11 | head nod -17 tilt -14 turn -23 look 0 | hand out .78 up .46 fwd .35 elbow -80 palm -90 grip .15
      c      5.0      float | hips side .1 tilt 7 turn 14 | chest lean -10 turn -8 tilt -9 | head nod -10 tilt -10 turn -18 look 0 | hand out .78 up .34 fwd .37 elbow -80 palm -90 grip .25
      a2     6.9      float | hips side .12 tilt 8 turn 14 | chest lean -12 turn -8 tilt -10 | head nod -14 tilt -12 turn -20 look 0 | hand out .78 up .4 fwd .35 elbow -80 palm -90 grip .2""")]
