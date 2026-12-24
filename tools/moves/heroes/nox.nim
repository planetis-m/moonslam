## Nox's bearing and moves.

import ../../../rig/moves
import ../[bearing, movetext]

let NoxBearing* = Bearing(quick: 0.95, loose: 0.6, drag: 1.8, cadence: 1.05, ground: 0.85, lift: 1.1,
    reach: 1.25, heels: 1.15, lands: -0.5, lean: 1.1, low: -0.02, wide: 0.7,
    stagger: 1.9, toesOut: 0.45, breath: 1.2, restless: 0.5, stand: "it 0 | hips turn -20 lean -4 side -.02 tilt -3 | chest turn -12 lean -4 tilt 5 | head turn 4 nod -3 tilt -9 | hands in .2 down .5 back .1 wrist 60 grip .8",
    run: """
      a .0   | hips turn -24 side -.2 tilt -20 down .02 back .06 lean 24 | chest turn 26 lean 40 tilt 16 | head turn 0 nod -40 tilt -6 | hand out .62 fwd .5 down .2 wrist -20 grip .25 | off out .6 back .85 down .15 wrist -30 grip .2 | body squash .1
      b .25  | hips turn 0 side 0 tilt 0 up .24 fwd .16 lean 36 | chest turn 0 lean 58 tilt 0 | head turn 0 nod -54 | hand out .45 down .6 back .2 grip .3 | off out .45 down .55 back .35 grip .3 | body stretch .16""",
    air: "it 0 | hips lean 14 | chest lean 24 tilt 8 | head nod -30 tilt -6 | hand out .55 up .75 fwd .35 elbow 30 grip .35 wrist -20 | off out .8 up .5 back .2 elbow 30 grip .35 wrist -20 | legs out .9 up .55",
    idle: @["""
      length 6.7
      a 0    | hips side .04 tilt 3 | chest tilt -5 lean -2 | body stretch .035
      b 1.9  | hips side .01 tilt 1 | chest tilt -1 lean 1 | body squash .035
      c 3.6  | hips side -.04 tilt -3 | chest tilt 5 lean -2 | body stretch .035
      d 5.2  | hips side -.01 tilt -1 | chest tilt 1 lean 1 | body squash .035"""])

let NoxMoves* = [
    says(Attack, """
      turns  length .62  hit .1
      out    hit*.62  firm  | hips turn -18 back .06 | chest turn -36 lean 8 tilt -8 | head turn 0 nod -12 tilt 0 | hand out .5 down .12 fwd .2 wrist -30 grip .15 | body stretch .06 | face lids .5 brows .8 effort .4
      hit    hit      slam  | hips turn 22 fwd .36 down .04 | chest turn 34 lean 36 tilt 8 | head nod -30 | hand in .1 fwd 1.4 up .02 wrist 10 big .25 grip .3 | off out .55 back .35 up .05 big .25 grip .2 | body stretch .14 | legs out .2 up .15 | face furious
      past   hit+.09  snap  | hips turn 38 fwd .28 | chest turn 80 lean 38 tilt 12 | hand in .85 fwd .55 down .25 wrist 40 | legs out .1
      stay   hit+.26  soft  | hips turn 10 fwd .06 | chest turn 26 lean 16 tilt 0 | head nod -14 | hand mid .1 fwd .42 down .4 wrist 50 grip .7 | off in .2 down .5 back .1 wrist 60 grip .8 | body stretch 0 | legs out 0 up 0 | face calm
      home   end      loose"""),
    says(Ambush, """
      length .8  hit .1
      burst  hit*.5   snap  | hips up .1 | chest lean -14 turn 0 | head turn 0 nod -2 tilt 0 | hands out .55 fwd .3 up .15 grip .1 wrist -30 | body stretch .2 | legs up .5 out .5 | face lids -.6 brows .9 mouth .9
      close  hit      slam  | hips fwd .42 up .02 | chest lean 42 | head nod -34 | hands in .15 fwd 1.4 up .05 big .25 grip .4 wrist 0 | body stretch .14 | legs up .4 out .4 | face furious
      cross  hit+.09  snap  | chest lean 54 | hands in .75 fwd .75 down .4 grip .7 | body squash .14 | legs up 0 out .1
      bask   hit+.34  soft  | hips fwd .06 | chest lean 2 | head nod -4 tilt 14 | hands out .35 fwd .45 down .2 grip .4 | body squash 0 | legs up 0 out 0 | face proud
      home   end      loose"""),
    says(Q, """
      length .9  hit .14
      draw   hit*.5   snap  | hips turn 26 down .08 back .06 | chest turn 64 lean 20 tilt 10 | head turn 0 nod -14 tilt 0 | hand in .75 fwd .3 down .3 wrist 40 grip .9 | body squash .12 | legs fwd -.2 | face lids .55 brows .3
      cut    hit      slam  | hips turn -16 fwd .24 | chest turn -22 lean 24 tilt -12 | head nod -18 | hand out .2 fwd 1.4 up .1 wrist -30 big .25 grip 0 | body stretch .13 spin 0 | legs out .35 | face brows .5 mouth .3
      wrap   hit+.12  firm  | hips turn -10 fwd .1 | chest turn -20 lean 6 tilt -8 | hand out .3 down .3 fwd .4 grip .6 | body spin -120 | legs out .6 up .45
      round  hit+.26  firm  | hips turn 0 | chest turn -8 lean 0 | hands in .2 down .5 back .1 wrist 60 grip .8 | body spin -280
      look   hit+.44  soft  | hips fwd .02 | chest tilt -5 | head nod -4 tilt -12 | body stretch 0 spin -360 | legs out .1 up 0 | face proud
      home   end      loose"""),
    says(Space, """
      length 1.15  lands .6
      sink   .05      snap  | hips down .14 lean 16 | chest lean 40 | head turn 0 nod -38 | hands out .35 down .3 back .35 | body squash .22 | legs out .3
      open   hit*.3   snap | hips up .04 lean 36 | chest lean 46 | head nod -46 | hand out .45 up .8 back .3 grip .1 | off out .6 up .25 fwd .6 grip .1 | legs up .7 out .9 | body stretch .12 | face lids -.5 brows .6 mouth .5
      glide  hit*.65  float | hips lean 42 | chest lean 52 | hand out .4 up .95 back .1 | off out .5 down .1 fwd .85 | legs up .1 out 1
      strike hit-.06  firm  | hips lean 14 | chest lean 18 | head nod -20 | hands out .5 fwd .95 up .45 grip 0 | body stretch .18 | legs up 0 out .9
      close  hit+.06  slam  | hips down .22 lean 12 | chest lean 58 | head nod -36 | hands bite mid .1 fwd .9 down .8 grip .6 | body squash .28 | legs up 0 out .7 fwd .5 | face furious
      rise   hit+.3   soft  | hips down .03 lean 0 | chest lean 8 | head nod -8 tilt 8 | hands in .2 down .5 back .1 wrist 60 grip .8 | body squash 0 | legs out 0 fwd 0 | face proud
      home   end      loose"""),
    says(Space2, """
      length .7  lands .2
      arch   .05      slam  | hips lean -18 up .04 | chest lean -26 | head turn 0 nod 10 | hands out .5 fwd .7 up .6 grip .2 | body stretch .16 | legs up .6 out .4 | face happy
      land   hit+.08  snap  | hips down .1 lean -4 | chest lean 26 | head nod -26 | hands out .5 down .5 fwd .5 | body squash .18 | legs up 0 out .3
      home   end      loose"""),
    says(R, """
      length 1.5  hit .25
      shut   hit*.55  firm  | hips down .14 | chest lean 34 | head turn 0 nod 14 tilt 0 | hands mid .16 fwd .35 up .05 grip 1 | body squash .26 tremble .3 | legs out -.5 | face asleep
      open   hit      slam  | hips up .16 | chest lean -24 | head nod -8 | hands wide up .85 big .25 grip 0 | body stretch .28 tremble 0 | legs up .8 out 1 | face lids -1 brows .8 mouth 1
      hold   hit+.55  float | hips up .22 | chest lean -20 | head nod -4 | hands wide up .75 back .1 | body stretch .22 | legs up .65 out .9
      sink   hit+.9   soft  | hips up 0 | chest lean 4 | head nod -6 | hands out .5 down .1 fwd .2 | body stretch 0 | legs up 0 out .1 | face proud
      home   end      loose"""),
    says(Hop, """
      length .75  lands .5
      press  .04      snap  | hips down .08 | chest lean 14 | head nod -12 | hands in .2 down .5 back .1 wrist 60 grip .8 | body squash .18 | legs out .4
      up     .15      snap  | hips up .04 | chest lean 4 | body stretch .26 | legs out -.4 up -.4
      open   hit*.62  soft  | chest lean 10 | body squash .04 | legs out .6 up .7
      reach  hit-.06  firm  | body stretch .06 | legs out .7 up .5
      land   hit+.07  snap  | hips down .1 | chest lean 18 | body squash .22 | legs out .6 up 0
      home   end      loose"""),
    says(Sail, """
      length 1.85  lands 1.18
      up     hit*.15  snap  | hips up .04 lean -8 | chest lean -10 | head nod 4 | hands out .4 up .6 | legs up .1 out -.3 | body stretch .18 | face lids -.4 brows .4
      open   hit*.36  firm | hips lean 34 | chest lean 42 | head nod -42 | hand out .5 up .75 fwd .3 grip .1 | off out .7 down .3 back .45 grip .1 | legs up .6 out .9 | body stretch .06 | face proud
      bank   hit*.56  soft | hips tilt 12 | chest tilt 14 | head tilt -10 | hand out .6 up .8 back .1 | off out .7 down .45 fwd .2
      bank2  hit*.77  soft | hips tilt -10 lean 28 | chest tilt -12 lean 34 | head tilt 8 | hand out .7 down .45 fwd .2 | off out .6 up .8 back .1
      fold   hit-.06  firm | hips lean 4 tilt 0 | chest lean 8 tilt 0 | head nod -10 tilt 0 | hand out .4 up .8 fwd .1 | off out .5 down .2 fwd .65 | legs up 0 out .5 | body stretch .12
      land   hit+.07  snap  | hips down .2 | chest lean 40 | head nod -26 | hands mid .3 fwd .5 down .5 | legs out .8 | body squash .24
      rise   hit+.32  soft  | hips down 0 lean 0 | chest lean 2 | head nod -4 tilt 6 | hands in .2 down .5 back .1 wrist 60 grip .8 | legs out 0 | body squash 0 | face calm
      home   end      loose"""),
    says(Fall, """
      length 2.3  lands 1.2
      dive   .12      firm  | hips lean 36 | chest lean 62 | head nod -30 look 0 | hands in .1 down .8 back .4 grip .8 | body stretch .3 | legs out -.4 up -.2 | face lids .4 brows .5
      fall   hit*.5   float | hips lean 40 | chest lean 66 | legs out -.35
      brake  hit-.08  firm | hips lean -6 | chest lean -8 | head nod -6 | hand out .35 up .95 grip 0 | off out .7 down .2 fwd .5 grip 0 | legs up .9 out .9 | body stretch .1 | face lids -.4 brows .3
      down   hit+.08  snap | hips down .2 lean 0 | chest lean 34 | head nod -22 | hand out .4 down .7 fwd .6 | off out .75 up .3 back .5 | legs up 0 out .95 | body squash .3 | face proud
      pool   hit+.36  soft  | hips down .16 | chest lean 22 | head nod -14 | hands in .2 down .5 back .1 wrist 60 grip .8 | body squash .22 | legs out .6
      rise   hit+.8   soft  | hips down 0 | chest lean -6 | head nod -4 tilt 10 look 1 | body stretch .06 | legs out 0
      home   end      loose"""),
    says(Win, """
      repeat from b  length 4.8
      low    .25      firm  | hips down .12 | chest lean 22 turn -24 | hands in .2 down .5 back .1 wrist 60 grip .8 | body squash .2 | legs out .3 | face asleep
      whirl  .75      snap  | hips up .14 | chest lean -10 turn 20 | head nod -10 | hands wide up .3 grip 0 | body stretch .2 spin 210 | legs up .6 out .9 | face happy
      round  1.3      soft  | hips up .1 | body spin 360 | hands wide up .45
      b      1.9      firm  | hips down .08 up 0 side .1 tilt 6 | chest lean 12 turn 14 tilt -8 | head nod -10 tilt 26 turn 8 | hands in .2 down .5 back .1 wrist 60 grip .8 | body squash .12 | legs out -.2 up 0 | face proud
      c      3.1      soft  | hips up .06 down 0 side 0 tilt 0 | chest lean -12 turn 0 tilt 0 | head nod -6 tilt 0 turn 0 | hands wide up .5 grip 0 | body stretch .14 | legs up .5 out .8
      d      4.3      firm  | hips down .08 up 0 side -.1 tilt -6 | chest lean 12 turn -14 tilt 8 | head nod -10 tilt -26 turn -8 | hands in .2 down .5 back .1 wrist 60 grip .8 | body squash .12 | legs out -.2 up 0
      e      5.5      soft  | hips up .06 down 0 side 0 tilt 0 | chest lean -12 turn 0 tilt 0 | head nod -6 tilt 0 turn 0 | hands wide up .5 grip 0 | body stretch .14 | legs up .5 out .8
      f      6.7      firm  | hips down .08 up 0 side .1 tilt 6 | chest lean 12 turn 14 tilt -8 | head nod -10 tilt 26 turn 8 | hands in .2 down .5 back .1 wrist 60 grip .8 | body squash .12 | legs out -.2 up 0"""),
    says(Lose, """
      repeat from out  length 3
      sigh   .35      soft  | hips up .04 | chest lean -10 | head nod -10 | hands in .2 down .5 back .1 wrist 60 grip .8 | body stretch .12 | face lids .5 brows -.8 corners -.4
      melt   1.3      loose | hips down .28 up 0 | chest lean 20 | head nod -4 tilt 8 look 0 | body squash .34 | legs out .9 | face lids .45 brows -1 corners -.8
      out    2.6      float | hips down .3 side .04 | chest lean 22 | head tilt 14 turn 14 | legs out .95
      in     4.2      float | hips down .27 side -.04 | chest lean 18 | head tilt 4 turn -10 | legs out .85
      out2   5.6      float | hips down .3 side .04 | chest lean 22 | head tilt 14 turn 14 | legs out .95"""),
    says(Dizzy, """
      repeat from a  length 1.5
      a      .28      float | hips side .13 down .05 tilt 6 | chest tilt 14 lean 12 | head tilt 32 nod 6 turn 22 look 0 | hand out .4 down .7 fwd .1 grip 0 | off out .5 down .55 back .1 grip 0 | body squash .06 | legs out .15 | face dizzy
      b      .65      float | hips side .02 fwd .12 tilt 0 | chest tilt 0 lean 26 | head tilt 2 nod 14 turn 0 | hands out .3 down .75 fwd .3
      c      1.02     float | hips side -.13 fwd 0 tilt -6 | chest tilt -14 lean 10 | head tilt -32 nod 4 turn -22 | off out .4 down .7 fwd .1 | hand out .5 down .55 back .1
      d      1.4      float | hips side -.02 back .12 tilt 0 | chest tilt 0 lean -12 | head tilt -2 nod -14 turn 0 | hands out .55 down .55 back .15"""),
    says(Rooted, """
      repeat from pull  length 1.2
      look   .18      firm  | chest lean 30 | head nod 10 look .6 | hands in .2 down .5 back .1 wrist 60 grip .8 | body squash .14 | legs out .5 | face surprised
      pull   .55      firm  | hips up .1 side .1 | chest lean 6 tilt 14 turn -20 | head nod -12 tilt -14 | hand high out .5 grip 0 | off out .6 down .1 back .3 grip 0 | body stretch .32 tremble .3 | legs out .6 up -.2 | face straining
      slack  .82      loose | hips down .08 side 0 | chest lean 28 tilt 0 turn 0 | head nod 6 tilt 0 | hands out .4 down .5 fwd .3 | body squash .14 tremble 0
      pull2  1.2      firm  | hips up .1 side -.1 | chest lean 6 tilt -14 turn 20 | head nod -12 tilt 14 | off high out .5 grip 0 | hand out .6 down .1 back .3 grip 0 | body stretch .32 tremble .3
      slack2 1.47     loose | hips down .08 side 0 | chest lean 28 tilt 0 turn 0 | head nod 6 tilt 0 | hands out .4 down .5 fwd .3 | body squash .14 tremble 0"""),
    says(Tumble, """
      repeat from a  length .9
      a      .2       loose | chest lean -12 tilt 10 turn 16 | head nod -16 | hand high out .6 grip 0 | off wide down .4 back .3 grip 0 | body stretch .1 | legs out .6 up .5 | face surprised
      b      .46      loose | chest lean 14 tilt -10 turn -14 | head nod 6 | hand wide fwd .5 | off high out .5 back .2 | body squash .06 | legs out .3 up -.3"""),
    says(Flat, """
      repeat from lie  length 1
      splash .07      firm | chest lean 10 tilt 0 turn 0 | head nod 12 | hand out .5 up .75 fwd .2 grip 0 | off out .75 down .45 fwd .3 grip 0 | legs out .9 up .1 | body squash .3 | face hurt
      lie    .3       loose | chest lean 0 | head nod 4 | hand out .5 up .85 | off out .75 down .55 fwd .1 | legs out .7 | body squash .24
      still  .8       float | head nod 6 tilt 8 | legs out .8"""),
    says(Getup, """
      length .78
      pull   end*.25  firm  | chest lean 28 | head nod 20 | hands in .2 down .5 back .1 wrist 60 grip .8 | body squash .3 | legs out .3 up 0 | face straining
      pour   end*.55  snap  | body flip 8 drop .02 squash .1 | hips down .2 lean 8 | chest lean 30 | head nod -14 | legs out .5
      up     end*.8   snap  | body flip 0 drop 0 stretch .16 | hips down 0 lean 0 | chest lean -6 | head nod -6 | legs out -.1 | face brows .5
      home   end      loose"""),
    says(Doze, """
      repeat from in  length 6
      down   1.2      soft  | hips down .26 turn -30 | chest lean 16 turn -24 | head nod -2 tilt 18 | hands in .2 down .5 back .1 wrist 60 grip .8 | body squash .32 | legs out .7 fwd .3 | face lids .7 corners .3
      in     3.6      float | hips down .25 | head tilt 15 | body squash .27 | legs out .6 | face lids .8
      out    6.6      float | hips down .27 | head tilt 19 | body squash .33 | legs out .72 | face lids .72
      in2    9.6      float | hips down .25 | head tilt 15 | body squash .27 | legs out .6 | face lids .8"""),
    says(PoseStill, """
      # a to f takes 9.4 seconds, in which breath and hovering come round too: else it jumps
      repeat from b  length 6
      a      .7       soft  | hips turn -24 side .06 tilt 5 | chest turn -14 lean -4 tilt -7 | head turn 18 tilt 12 nod -8 | hand out .76 up .13 fwd .42 elbow -60 wrist 40 palm -12 grip .3 | off in .2 down .5 back .1 wrist 60 grip .8 | legs out .15 | face proud
      b      2.6      float | hips side .07 | chest lean -7 | head tilt 17 turn 23 | hand out .77 up .15 fwd .42 elbow -60 wrist 28 palm -12 grip .18 | legs out .2
      c      4.5      float | hips side .05 | chest lean -3 | head tilt 10 turn 15 | hand out .75 up .12 fwd .44 elbow -60 wrist 48 palm -12 grip .45 | legs out .1
      d      6.3      float | hips side .07 | chest lean -7 | head tilt 17 turn 23 | hand out .77 up .15 fwd .42 elbow -60 wrist 28 palm -12 grip .18 | legs out .2
      e      8.2      float | hips side .05 | chest lean -3 | head tilt 10 turn 15 | hand out .75 up .12 fwd .44 elbow -60 wrist 48 palm -12 grip .45 | legs out .1
      f      10.1     float | hips side .06 | chest lean -4 | head tilt 12 turn 18 | hand out .76 up .13 fwd .42 elbow -60 wrist 40 palm -12 grip .3 | legs out .15"""),
    says(Land, """
      length .7  hit .03
      pool   hit+.06  snap  | hips down .16 | chest lean 46 | head nod -34 | hand out .2 down .7 fwd .5 grip .2 | off out .5 up .1 back .6 grip .3 | legs out .9 up 0 | body squash .3
      rise   hit+.34  soft  | hips up .04 | chest lean 4 | head nod -6 tilt 8 | hands in .2 down .5 back .1 wrist 40 grip .8 | legs out 0 | body stretch .1
      home   end      loose""")]
