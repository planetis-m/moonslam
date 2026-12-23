## Laika's bearing and moves.

import ../../../rig/moves
import ../[bearing, movetext]

let LaikaBearing* = Bearing(quick: 1.12, loose: 1.2, drag: 0.9, cadence: 0.78, ground: 0.95, lift: 1.1,
    reach: 1.1, heels: 0.9, lands: -0.6, lean: 0.4, low: 0.03, wide: 1.3,
    stagger: 1.6, toesOut: 0.16, breath: 1.6, restless: 1.5, chin: 12, stand: "it 0 | hips lean 14 back .2 | chest lean 30 | head nod -24 | hand out .36 down .3 fwd .5 elbow 40 palm 20 wrist -30 grip 1 | off mid .4 down .34 fwd 1.12 elbow 26 wrist 66 palm 10 grip .2 | face lids -.1 mouth .5 corners .8",
    run: """
      a .0   | hips back .74 down .22 lean 52 | chest lean 84 | head nod -58 | hands out .1 down .8 fwd .1 | body squash .04
      b .16  | hips back .84 down .2 lean 58 | chest lean 74 | head nod -50 | hands out .1 down .7 fwd .3 | body squash 0
      c .36  | hips back .9 down .02 lean 72 | chest lean 84 | head nod -54 | body stretch .04
      d .52  | hips back .88 down .04 lean 80 | chest lean 98 | head nod -64 | body stretch .02
      e .68  | hips back .8 down .06 lean 74 | chest lean 102 | head nod -67 | body squash .0
      f .84  | hips back .72 down .08 lean 56 | chest lean 95 | head nod -64 | hands out .1 down .8 back .1 | body squash .05""",
    air: "it 0 | hips lean 58 | chest lean 70 | head nod -50 | hands out .22 down .3 back .78 elbow 5 grip .9 | leg up .2 back .85 toe 75 | offleg up .28 back .65 toe 70 | body stretch .08 | face happy",
    idle: @["""
      length 5.3
      a 0    | hips side 0 up 0 | chest tilt 0
      b 1.1  | hips side .05 up .02 | chest tilt -5 | off up .1
      c 1.3  | hips side -.05 up .02 | chest tilt 5 | off up -.06
      d 1.5  | hips side .05 up .02 | chest tilt -5 | off up .1
      e 1.7  | hips side -.05 up .02 | chest tilt 5 | off up -.06
      f 2.0  | hips side 0 up 0 | chest tilt 0 | off up 0
      g 4.2  | hips side .03 | chest tilt -2""",
    """
      length 7.9
      a 0    | head tilt 0 turn 0
      b 2.6  | head tilt 0 turn 0
      c 2.85 | head tilt 27 turn 8
      d 4.1  | head tilt 25 turn 8
      e 4.35 | head tilt -24 turn -10
      f 5.5  | head tilt -22 turn -10
      g 5.9  | head tilt 0 turn 0"""])

let LaikaMoves* = [
    says(Attack, """
      length .84  hit .13
      crouch hit*.5   snap  | hips back .3 down .12 lean 24 | chest lean 56 turn -14 | head nod -44 | hand mid .34 fwd .35 up .1 elbow 50 grip 1 | off mid .34 fwd .8 down .75 grip .5 | body squash .12 | face lids .4 brows .6 effort .7
      woof   hit      slam  | hips fwd .34 lean 2 | chest lean 12 turn 12 | head nod -14 | hand mid .16 fwd 1.5 up .1 palm 0 wrist 0 big .25 grip 1 | off back .5 down .35 out .3 | body stretch .13 | face brows .5 mouth 1 corners .3 effort 1
      kick   hit+.08  loose | hips back .12 up .1 lean -14 | chest lean -26 turn -8 | head nod 2 | hand mid .3 fwd 1 up .72 | off out .4 up .15 fwd .5 | body stretch .1
      down   hit+.27  firm  | hips back .16 down .12 lean 14 | chest lean 36 turn 0 | head nod -28 | hand mid .36 fwd .95 down .14 elbow 40 | off mid .36 fwd .85 down .2 wrist 40 | body squash .06 | face lids .1 brows .3 mouth .5 corners .8 effort 0
      home   end      loose"""),
    says(Q, """
      length 1.1  hit .18
      wind   hit*.58  snap  | hips turn 34 back .14 down .24 | chest turn 66 lean 40 tilt 14 | head nod -18 turn -14 | off back .8 down .5 out .3 elbow 10 grip .7 | hand mid .4 fwd .7 down .3 grip 1 | body squash .13 | face lids .3 brows .3 corners .9 effort .6
      throw  hit      slam  | hips turn -20 fwd .24 up .08 lean -4 | chest turn -26 lean -4 tilt -6 | head nod -34 turn 0 | off mid .22 fwd 1.1 up .85 big .25 grip 0 wrist -20 | hand back .4 down .6 out .3 | body stretch .2 | face happy
      after  hit+.13  loose | hips turn -26 up .2 lean -12 | chest turn -40 lean -26 tilt 0 | head nod -44 look 0 | off up 1.35 fwd .35 out .1 | body stretch .22 | offleg up .6 back .7 toe 60
      watch  hit+.45  soft  | hips turn 0 up .1 lean 2 back .05 | chest turn 0 lean 2 | head nod -46 | off mid .32 fwd .95 up .12 wrist 66 grip .2 | hand out .3 down .3 fwd .5 | body stretch .06 | offleg home | face lids -.2 mouth .9 corners 1
      home   end      loose"""),
    says(Space, """
      length .98  lands .42
      yank   .1       firm  | hips back .1 lean 30 | chest lean 14 | head nod 10 | hands out .3 down .7 fwd .8 grip .3 | legs up .2 fwd .5 toe 20 | body stretch .2 | face surprised
      fly    hit*.62  firm | hips lean 66 up .05 | chest lean 82 | head nod -56 look 0 | hand out .16 fwd 1.4 up .22 grip .4 | off out .4 back .7 down .3 grip .9 | leg back 1 up .35 toe 75 | offleg back .45 up .5 toe 45 | body stretch .2 | face happy
      down   hit-.07  firm  | hips lean 30 | chest lean 62 | head nod -46 | hands out .2 fwd .9 down .8 | legs up .15 fwd .5 toe 0 | body stretch .06
      land   hit+.07  snap  | hips down .3 back .8 lean 40 | chest lean 92 | head nod -64 | hands bite out .3 down 1.2 fwd 1 grip .4 | legs fwd .3 out .3 up 0 | body squash .16 | face lids .4 brows .4 mouth .6
      skid   hit+.22  soft  | hips up .1 back .8 lean 78 | chest lean 98 | hands out .3 down 1.1 fwd .9 | legs home | body squash .02 | face happy
      home   end      loose"""),
    says(R, """
      length 2.1  hit .3
      sit    hit*.56  snap  | hips down .5 back .2 lean 6 | chest lean 44 | head nod 12 | hands mid .26 down 1 fwd .7 grip .6 | legs fwd .5 out .35 | body squash .15 drop .14 | face lids .7 brows -.3 mouth 0 corners -.2
      howl   hit      snap  | hips down .52 lean -8 | chest lean 6 | head nod -36 look 0 | hands mid .3 down 1 fwd .6 | body squash .02 drop .2 | face lids 1 brows -.8 mouth .9 corners -.2
      long   hit+.2   firm  | hips lean -14 | chest lean -20 | head nod -66 | body stretch .15
      longer hit+.75  float | chest lean -24 tilt 5 | head nod -70 tilt 6 | body stretch .2
      long2  hit+1.25 float | chest lean -20 tilt -5 | head nod -64 tilt -6 | body stretch .15
      listen hit+1.5  snap  | hips down .3 lean 6 back .1 | chest lean 26 tilt 0 | head nod -20 tilt 0 look 1 | hands mid .3 fwd .9 down .1 wrist 60 | body squash .06 drop 0 | face lids -.6 brows .4 mouth .7 corners .7
      home   end      loose | legs home"""),
    says(Ready, """
      repeat from b  length 1
      a      .2       firm  | hips lean 12 back .1 down .04 | chest lean 28 | head nod -25 | hand mid .36 fwd .95 down .14 elbow 40 grip 1 | off mid .36 fwd .8 down .2 wrist 44 elbow 26 grip .4 | face lids .1 brows .3 mouth .5 corners .6
      b      .8       float | chest lean 26 tilt 2 | hand up -.1
      c      1.4      float | chest lean 30 tilt -2 | hand up -.18
      d      2        float | chest lean 26 tilt 2 | hand up -.1"""),
    says(Hop, """
      length .8  lands .5
      dip    .04      snap  | hips down .1 back .3 lean 30 | chest lean 56 | head nod -40 | hands out .2 down .8 fwd .6 | body squash .14
      up     .15      snap  | hips lean 0 fwd .1 | chest lean 6 | head nod -20 | hands mid .3 up .15 fwd .95 wrist 66 | body stretch .18 | legs back .5 up .05 toe 66 | face happy
      kick   hit*.66  soft  | hips lean 62 up .1 | chest lean 74 | head nod -50 | hands out .2 fwd .95 down .6 wrist 20 | body stretch .06 | legs up .75 back .9 toe 80
      land   hit+.06  snap  | hips down .16 back .3 lean 26 | chest lean 54 | head nod -38 | hands out .3 down .9 fwd .8 | body squash .13 | legs home
      home   end      loose"""),
    says(Sail, """
      length 1.8  lands 1.18
      up     hit*.16  snap  | hips lean 20 | chest lean 10 | head nod 6 | hands out .3 up .4 fwd .7 grip .2 | leg back .5 up .1 toe 70 | offleg back .3 up .2 toe 60 | body stretch .16 | face surprised
      swim   hit*.32  soft  | hips lean 56 | chest lean 72 tilt 5 | head nod -56 look 0 | hand out .16 fwd 1.1 up .2 | off out .16 fwd .4 down .6 | leg back .8 up .1 toe 75 | offleg up .3 fwd .2 toe 40 | body stretch .08 | face happy
      swim2  hit*.48  soft  | chest tilt -5 | hand fwd .4 down .6 | off fwd 1.1 up .2 | leg up .3 fwd .2 toe 40 | offleg back .8 up .1 toe 75
      swim3  hit*.64  soft  | chest tilt 5 | hand fwd 1.1 up .2 | off fwd .4 down .6 | leg back .8 up .1 toe 75 | offleg up .3 fwd .2 toe 40
      swim4  hit*.8   soft  | hips lean 44 | chest lean 66 tilt -5 | hand fwd .4 down .6 | off fwd 1.1 up .1 | leg up .3 fwd .2 toe 40 | offleg back .6 up .1 toe 70
      reach  hit-.06  firm  | hips lean 30 | chest lean 60 tilt 0 | head nod -46 | hands out .2 fwd .9 down .8 | legs up .15 fwd .5 toe 0 | body stretch .06
      land   hit+.07  snap  | hips down .3 back .4 lean 36 | chest lean 84 | head nod -58 | hands bite out .3 down 1.1 fwd 1 grip .4 | legs fwd .3 out .3 up 0 | body squash .16 | face lids .4 brows .4 mouth .6
      rise   hit+.32  soft  | hips up .02 back .1 lean 12 | chest lean 30 | head nod -26 look 1 | hands out .4 down .5 fwd .6 | legs home | body stretch .04 | face happy
      home   end      loose"""),
    says(Fall, """
      length 3  lands 1.2
      out    .12      firm | hips lean 74 | chest lean 88 | head nod -52 look 0 | hand out .35 fwd 1 up .4 grip 0 | off out .7 back .3 down .4 grip 0 | leg up .5 back .35 out .4 toe 40 | offleg up .3 back 1 out .5 toe 65 | body stretch .05 | face happy
      paddle hit*.36  float | chest tilt 12 turn 14 | hand out .4 fwd .5 down .6 | off out .4 fwd .9 up .4 | leg back .3 up .5 | offleg back 1.1 up .3
      padd2  hit*.6   float | chest tilt -12 turn -14 | hand out .35 fwd 1 up .4 | off out .6 back .2 down .6 | leg back 1.1 up .3 | offleg back .3 up .5
      brace  hit-.05  float | hips lean 40 | chest lean 70 tilt 0 turn 0 | head nod -44 | hands out .4 down .9 fwd .8 | legs up .3 back 0 fwd .3 out .5 toe 0 | face surprised
      slam   hit+.05  slam  | hips down .44 back .6 lean 40 | chest lean 96 | head nod -66 | hands bite out .5 down 1.2 fwd .9 | legs out .7 up 0 fwd .2 | body squash .28 | face lids .7 brows .4 mouth .6 corners .3
      stay   hit+.3   soft  | hips down .4 | body squash .12
      up     hit+.55  firm  | hips down .02 back .15 lean 14 | chest lean 40 | head nod -10 look 0 | hands out .5 down .6 fwd .5 grip .4 | legs out .3 fwd 0 | body squash 0 | face asleep
      shaken hit+1.1  soft  | chest lean 40 | face lids .9
      here   hit+1.32 snap  | hips up .1 lean -6 back 0 | chest lean -14 | head nod -20 look 1 | hands mid .36 up .15 fwd .95 wrist 66 | body stretch .13 | face happy
      home   end      loose | legs home"""),
    says(Win, """
      repeat from round  length 5
      see    .35      snap  | hips down .1 lean 14 | chest lean 30 turn 46 | head turn 60 nod 0 look 0 | hands out .1 fwd .8 down .2 grip .5 | body squash .1 | face surprised
      round  .8       firm  | hips lean 24 turn 24 back .2 | chest lean 46 turn 66 tilt 14 | head turn 66 nod -20 | hands out .1 fwd .9 down .4 | body spin 250 stretch .06 | leg up .3 | face happy
      more   1.15     firm  | body spin 560 | leg up 0 | offleg up .3
      again  1.5      firm  | hips turn 20 | body spin 900 stretch .06 | leg up .3 | offleg up 0
      flop   1.9      snap  | hips down .56 lean -8 turn 0 back 0 | chest lean 14 turn 0 tilt 0 | head nod -16 turn 0 tilt 24 | hands mid .3 down 1 fwd .6 | body spin 1080 squash .16 stretch 0 drop .18 | legs fwd .5 out .4 up 0 | face dizzy
      sway   2.6      float | chest lean 12 tilt -4 | head tilt -20 | body squash 0
      laugh  3.2      soft  | chest lean 0 tilt 0 | head nod -28 tilt 8 | face happy
      jump   3.7      snap  | hips up .14 down 0 lean -4 | chest lean -20 | head nod -30 tilt 0 | hands out .3 up 1.1 fwd .3 grip .3 | body stretch .2 drop 0 | legs up .5 back .4 toe 60 fwd 0
      see2   4.35     snap  | hips down .1 up 0 lean 14 | chest lean 30 turn 46 | head turn 60 nod 0 | hands out .1 fwd .8 down .2 grip .5 up 0 | body squash .1 stretch 0 | legs home | face surprised"""),
    says(Lose, """
      repeat from up  length 5
      sigh   .4       soft  | hips down .1 lean 4 | chest lean 14 | head nod -20 look 0 | hands out .15 down .85 fwd .4 grip .4 | face lids .6 brows -.9 mouth .3 corners -.5
      sit    1        loose | hips down .56 back .1 lean -2 | chest lean 40 | head nod 22 tilt 6 | hands mid .22 down 1 fwd .6 grip .3 | legs fwd .5 out .3 | body squash .08 drop .18 | face lids .4 brows -1 mouth 0 corners -.8
      wait   2.7      float | hips down .57 | chest lean 44 | head nod 26 tilt 8
      up     3.3      soft  | chest lean 24 | head nod -30 tilt -16 | face lids 1 brows -1 corners -.5
      hope   4.5      float | head nod -32 tilt -18
      down   5.5      soft  | chest lean 44 | head nod 26 tilt 8 | face lids .4 corners -.8"""),
    says(Dizzy, """
      repeat from a  length 1.4
      a      .28      float | hips down .52 back .1 lean -4 side .06 | chest tilt 9 lean 12 | head tilt 26 nod 2 turn 18 look 0 | hands mid .36 down 1 fwd .7 grip 0 | legs fwd .5 out .4 | body drop .16 | face dizzy
      b      .62      float | hips side 0 | chest tilt 0 lean 28 | head tilt 4 nod 12 turn 0
      c      .96      float | hips side -.06 | chest tilt -9 lean 12 | head tilt -26 nod 2 turn -18
      d      1.3      float | hips side 0 | chest tilt 0 lean -4 | head tilt -4 nod -22 turn 0"""),
    says(Rooted, """
      repeat from pull  length 1.1
      look   .18      firm  | hips back .1 | chest lean 60 | head nod 16 tilt 16 look .3 | hands out .3 down .8 fwd .3 grip .4 | face surprised
      pull   .5       firm  | hips back .9 down .24 lean 40 turn 10 | chest lean 88 turn -14 tilt 8 | head nod -60 tilt -20 turn -14 | hands mid .36 down 1.1 fwd 1.1 grip .9 | body stretch .13 tremble .35 | face straining
      slack  .76      loose | hips back .2 down .06 lean 16 turn 0 | chest lean 46 turn 0 tilt 0 | head nod -24 tilt 12 turn 0 | hands mid .36 down .7 fwd .7 grip .4 | body squash .1 tremble 0
      pull2  1.1      firm  | hips back .9 down .24 lean 40 turn -10 | chest lean 88 turn 14 tilt -8 | head nod -60 tilt 20 turn 14 | hands mid .36 down 1.1 fwd 1.1 grip .9 | body stretch .13 tremble .35
      slack2 1.36     loose | hips back .2 down .06 lean 16 turn 0 | chest lean 46 turn 0 tilt 0 | head nod -24 tilt 12 turn 0 | hands mid .36 down .7 fwd .7 grip .4 | body squash .1 tremble 0"""),
    says(Tumble, """
      repeat from a  length 1
      a      .16      loose | hips lean 34 | chest lean 44 tilt 10 turn 12 | head nod -34 | hand out .2 fwd 1.15 up .1 grip 0 | off out .2 fwd .4 down .9 grip 0 | leg up .5 fwd .4 toe 20 | offleg up .1 back .7 toe 70 | body stretch .06 | face surprised
      b      .38      loose | chest tilt -10 turn -12 | off out .2 fwd 1.15 up .1 | hand out .2 fwd .4 down .9 | offleg up .5 fwd .4 toe 20 | leg up .1 back .7 toe 70"""),
    says(Flat, """
      repeat from lie  length 1.2
      down   .07      firm  | chest lean 16 tilt 0 turn 0 | head nod 22 | hands out .2 fwd .95 up .1 grip 0 | legs up .5 fwd .9 out .2 toe 0 | body squash .12 | face hurt
      lie    .3       loose | chest lean 6 | head nod 12 tilt 16 | hands out .14 fwd .85 wrist 70 grip .2 | legs up .45 fwd 1 out .35 toe 30 | body squash 0
      still  .9       float | head nod 14 tilt 20 | hands wrist 80"""),
    says(Getup, """
      length 1.25
      curl   end*.12  firm  | hips lean -4 | chest lean 40 | head nod 26 | hands out .3 fwd .8 down .1 grip .6 | legs up .65 fwd .6 toe 10 | body squash .1 | face straining
      roll   end*.32  snap  | body flip 10 drop .02 | hips down .3 back .4 lean 30 | chest lean 76 | head nod -46 | hands mid .4 fwd .9 down 1 | legs home
      up     end*.5   snap  | body flip 0 drop 0 stretch .06 squash 0 | hips down 0 back .15 lean 14 | chest lean 38 | head nod -10 look 0 | hands out .5 down .6 fwd .5 | face asleep
      shaken end*.88  soft  | chest lean 34 | face lids .8
      home   end      loose"""),
    says(Toss, """
      length 4.1
      find   .4       firm  | hips turn 14 | chest turn 26 lean 38 tilt -10 | head nod 6 turn 24 look 0 | off hip out .2 fwd .3 grip .2 | face lids .2 mouth .2
      show   .85      soft  | hips turn 0 down .08 | chest turn 0 lean 30 tilt 0 | head nod -16 turn 0 | off mid .3 fwd 1.1 down .1 palm -80 wrist 0 grip .5 | body squash .08 | face happy
      up     1.06     snap  | hips up .1 | chest lean 10 | head nod -46 | off mid .3 fwd 1 up .75 grip 0 | body stretch .13
      see    1.5      soft  | hips up .02 | chest lean 14 | head nod -52 | off mid .3 fwd 1.05 up .2 | body stretch .04
      got    1.84     snap  | hips down .1 | chest lean 34 | head nod -14 | off mid .3 fwd 1.1 down .12 grip .8 | body squash .1 stretch 0
      up2    2.16     snap  | hips up .16 | chest lean 4 | head nod -52 | off mid .3 fwd 1 up .95 grip 0 | body stretch .16 | legs back .2 up .1 toe 40
      see2   2.7      soft  | hips up .02 | chest lean 10 | head nod -58 | off mid .3 fwd 1.05 up .2 | legs home | body stretch .04
      got2   3.14     snap  | hips down .16 | chest lean 38 | head nod -10 | off mid .3 fwd 1.1 down .16 grip .8 | body squash .13 stretch 0
      back   3.6      firm  | hips turn 14 down 0 | chest turn 26 lean 30 tilt -8 | off hip out .2 fwd .3 | body squash 0
      home   end      loose"""),
    says(Bow, """
      length 2.3
      down   .3       snap  | hips up .16 back .9 lean 84 | chest lean 122 | head nod -96 look 1 | hands out .1 down 1.1 fwd 1.4 grip .4 | body stretch .1 | face happy
      there  1.3      float | hips up .18 side .06 | chest lean 124 | body stretch .13
      up     1.55     snap  | hips up .1 back 0 lean -4 | chest lean -4 | head nod -24 | hands mid .36 fwd .95 up .2 wrist 66 | body stretch .14 | legs up .2 back .3 toe 50
      down2  1.8      snap  | hips down .1 | chest lean 34 | head nod -26 | body squash .1 stretch 0 | legs home
      home   end      loose"""),
    says(Scratch, """
      length 3
      lift   .35      firm  | hips side .06 tilt 4 | chest tilt 14 lean 22 turn 8 | head tilt 24 nod -14 look 0 | off ear out .42 fwd .3 up .2 elbow 40 wrist 30 grip .3 | face lids .9 corners .3 mouth .3
      rub    1.35     soft  | chest tilt 16 | face lids 1
      what   1.65     firm  | hips side 0 tilt 0 | chest tilt 0 lean 28 turn 0 | head tilt -10 nod 6 | off mid .3 fwd 1.05 up .1 palm -40 wrist 20 grip .1 | face surprised
      hm     2.3      soft  | head tilt 22 | face calm brows -.4
      home   end      loose"""),
    says(Doze, """
      repeat from in  length 5
      turn   .5       soft  | hips back .2 down .2 lean 30 turn 20 | chest lean 60 turn 30 | head nod -30 turn 30 look 0 | hands out .2 down 1 fwd .7
      down   1.2      firm  | hips down .74 back .7 lean 66 turn 0 | chest lean 94 turn 0 | head nod -84 turn 0 | hand out .3 down 1.1 fwd 1.1 grip .2 | off mid .3 down 1.1 fwd 1.2 grip .2 | legs fwd .5 out .6 | body squash .1 drop .22 | face lids .5 mouth .2 corners .5
      in     2.6      float | hips down .73 | chest lean 92 | head nod -78 tilt 8 | body squash .04 | face asleep
      out    4.6      float | hips down .75 | chest lean 95 | head nod -80 tilt 9 | body squash .1
      in2    6.6      float | hips down .73 | chest lean 92 | head nod -78 tilt 8 | body squash .04"""),
    says(Catch, """
      length .9
      dip    .06      snap  | hips down .16 back .2 | chest lean 44 | hands out .2 down .6 fwd .6 | body squash .13
      snap_  .2       snap  | hips up .24 back 0 lean -12 | chest lean -28 | head nod -58 look 0 | hands out .1 up 1 fwd .7 grip 0 | legs up .55 back .5 toe 70 | body stretch .22 | face happy
      down   .46      snap  | hips down .14 up 0 lean 14 | chest lean 34 | head nod -40 | hands mid .36 fwd .95 up .1 wrist 60 | legs home | body squash .1 stretch 0
      home   end      loose"""),
    says(PoseStill, """
      repeat from b  length 5
      a      .6       firm  | hips lean 0 back 0 up .06 turn 10 | chest lean -8 turn 16 tilt 4 | head nod -20 turn -18 tilt -8 look 0 | hand out .5 up .02 fwd .55 elbow 60 grip 1 | off mid .3 fwd .95 up .16 wrist 84 elbow 6 grip .4 | leg back .3 | body stretch .08 | face proud
      b      2.8      float | chest lean -11 | head nod -24 turn -16 tilt -10
      c      5        float | chest lean -7 | head nod -18 turn -22 tilt -6
      d      7.2      float | chest lean -11 | head nod -24 turn -16 tilt -10"""),
    says(Land, """
      length .65  hit .03
      fours  hit+.05  snap  | hips down .24 back .3 lean 34 | chest lean 72 | head nod -52 | hands bite out .28 down 1.05 fwd .9 grip .3 | legs out .2 fwd .25 | body squash .16
      shake  hit+.28  soft  | hips up .04 back .15 lean 14 | chest lean 34 tilt 10 | head nod -24 tilt -14 | hands out .3 down .6 fwd .5 | body stretch .05 | face happy
      home   end      loose | legs home""")]
