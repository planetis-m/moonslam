## Digby's bearing and moves.

import ../../../rig/moves
import ../[bearing, movetext]

let DigbyBearing* = Bearing(quick: 0.95, loose: 1.05, drag: 1.4, weight: 1.2, cadence: 1.5,
    ground: 1.05, lift: 1.3, heels: 0.8, lands: 0, lean: 0.8, wide: 1.25,
    stagger: 1.3, toesOut: 0.5, breath: 1.5, restless: 0.9, chin: 11, stand: "it 0 | hips side -.2 turn -8 tilt -4 | chest turn -14 lean 4 tilt 6 | head nod -4 turn 6 | hand out .5 down .55 fwd .5 elbow 20 | off mid .1 fwd .9 down .4 elbow 30 grip .3 | face corners .4",
    run: """
      a .0   | hips turn 8 tilt 6 down .05 lean 5 side .1      | chest turn 22 lean 11 tilt 6   | head nod -8 turn -10 tilt -4 | hand out .6 down .34 fwd .68 elbow 14 grip 1 | off out 1 down .05 back .1 elbow 20 grip 0 | body squash .02
      b .14  | hips turn 14 tilt -16 down .35 lean 7 side -.75 | chest turn 22 lean 14 tilt -15 | head nod -10 turn -14 tilt 8 | off out .7 down .2 back .65 | body squash .1
      c .34  | hips turn 6 tilt -14 up .2 lean 4 side -.5      | chest turn 22 lean 9 tilt -13  | head nod -6 turn -12 tilt 7  | off out .4 down .55 back .1 | body stretch .07
      d .5   | hips turn -8 tilt -6 down .05 lean 5 side -.1   | chest turn 22 lean 11 tilt -6  | head nod -8 turn -8 tilt 4   | off out .25 down .1 fwd .8 | body squash .02
      e .64  | hips turn -14 tilt 16 down .35 lean 7 side .75  | chest turn 22 lean 14 tilt 15  | head nod -10 turn -6 tilt -8 | off out .4 up .15 fwd .95 | body squash .1
      f .84  | hips turn -6 tilt 14 up .2 lean 4 side .5       | chest turn 22 lean 9 tilt 13   | head nod -6 turn -8 tilt -7  | off out .9 up .1 fwd .5 | body stretch .07""",
    air: "it 0 | hips lean 34 back .1 | chest lean 34 | head nod -44 | hand mid .1 fwd 1.05 up .02 grip 1 | off mid .3 fwd .62 up .12 elbow 30 grip .8 | leg up .12 back .6 toe 55 | offleg up .3 back .2 toe 30 | body stretch .08 | face straining",
    idle: @["""
      length 9.2
      a 0   | hips side -.2 tilt -4 turn -8 | chest tilt 6 turn -14 lean 4
      b 3.9 | hips side -.26 tilt -5 turn -10 | chest tilt 7 turn -11 lean 3
      c 4.7 | hips side .12 tilt 6 turn 2 | chest tilt -6 turn -20 lean 6
      d 8.2 | hips side .14 tilt 7 turn 4 | chest tilt -7 turn -17 lean 5""",
    """
      length 6.1
      a 0    | head nod -4 turn 6 tilt 0
      b 2.0  | head nod -2 turn 16 tilt 3
      c 2.25 | head nod -16 turn 18
      d 2.5  | head nod -7 turn 18
      e 2.75 | head nod -19 turn 14
      f 3.0  | head nod -9 turn 10 tilt 0
      g 3.3  | head nod -17 turn 4
      h 4.3  | head nod -5 turn -12 tilt -4"""])

let DigbyMoves* = [
    says(Attack, """
      length .66  hit .12
      draw   hit*.5   snap  | hips back .35 down .1 turn -14 | chest turn -32 lean -4 tilt 6 | head nod -4 | hand out .5 down .3 back .1 elbow 10 grip 1 | off mid .2 fwd .9 up .1 grip .2 | body squash .07 | face lids .4 brows .6 effort .7
      bore   hit      slam  | hips fwd .85 down .3 turn 16 | chest turn 42 lean 22 tilt -4 | head nod -20 | hand mid .3 fwd 1.5 down .22 big .14 | off out .85 back .5 up .2 grip 0 | leg fwd .9 | body stretch .13 | face furious
      brrt   hit+.09  snap  | body tremble .6 | chest lean 24
      past   hit+.2   loose | hips fwd .6 turn 20 | chest turn 46 lean 17 | body tremble 0
      home   end      loose | leg home"""),
    says(Rip, """
      length .66  hit .12
      draw   hit*.5   snap  | hips back .2 down .25 turn -10 tilt 6 | chest turn -20 lean 8 tilt 14 | head nod -4 | hand out .8 down .75 fwd .1 elbow 10 grip 1 | off out .7 up .1 fwd .5 grip .2 | body squash .1 | face lids .4 brows .6 effort .7
      rip    hit      slam  | hips fwd .6 up .1 turn 16 | chest turn 40 lean -6 tilt -12 | head nod -14 | hand mid .1 fwd 1.3 up .5 big .14 | off out .9 back .3 down .2 grip 0 | leg fwd .7 | body stretch .16 | face furious
      brrt   hit+.09  snap  | body tremble .6
      past   hit+.2   loose | hips fwd .4 turn 22 | chest turn 52 lean -8 | hand mid -.2 fwd 1 up .7 | body tremble 0
      home   end      loose | leg home"""),
    says(Q, """
      length 1.2  hit .18
      lift   hit*.62  firm  | hips up .3 back .3 | chest lean -20 turn -16 | head nod -8 | hand out .4 up 1 back .05 elbow 20 grip 1 | off out .7 up .3 fwd .5 grip 0 | leg up .6 fwd .3 | body stretch .14 | face straining
      stab   hit      bite  | hips down .5 fwd .5 | chest lean 44 turn 20 | head nod -16 | hand mid .35 fwd .9 down 1 big .2 | off out .9 up .3 back .5 | leg fwd .8 out .2 | body squash .16 | face furious
      kick   hit+.1   snap  | hips up .3 back .4 | chest lean -12 turn 0 | head nod 4 | hand out .4 fwd .9 up .5 | off out .9 up .4 fwd .1 | body stretch .12 | face surprised
      look   hit+.36  soft  | hips back 0 down .15 | chest lean 22 turn 10 | head nod 0 | hand out .5 down .1 fwd .9 | off mid .3 up .95 fwd .75 palm 40 grip .1 | body stretch 0
      new    hit+.68  firm  | hips back .2 up .1 | chest lean -8 turn -10 | head nod 10 turn -14 | hand out .4 fwd .9 up .1 | off out .5 down .2 fwd .6 grip .6 | body squash .05 | face happy
      home   end      loose | leg home"""),
    says(Space, """
      length .6  hit .05
      reach  .07      snap  | hips up .2 lean -4 | chest lean -10 | head nod -14 | hand mid .2 up 1.3 fwd .2 grip 1 | off mid .3 up 1.2 fwd .2 grip 0 | leg up .2 back .7 toe 60 | offleg up .1 back .3 toe 50 | body stretch .2 | face happy
      kick   .17      snap  | hips lean 6 | chest lean -4 | leg up .1 back .2 toe 60 | offleg up .3 back .8 toe 60
      kick2  .27      snap  | leg up .3 back .8 toe 60 | offleg up .1 back .1 toe 50
      home   end      loose | legs home"""),
    says(Space2, """
      length 2.2  hit .7
      wait   .38      soft  | hands out .5 down .5 fwd .4 grip 1
      up     .54      snap  | hips lean -4 | chest lean -8 | head nod 0 | hand mid .2 up 1.3 grip 1 | off out .3 down .8 grip .5 | legs up .1 back .4 toe 60 | body stretch .16
      burst  hit      slam  | hand mid .2 up 1.3 big .2 | off out .4 down .8 | body stretch .24 | face furious
      open   hit+.13  snap  | chest lean -14 | hand out .9 up .7 | off wide up .7 grip 0 | legs up .4 out .5 fwd .2 toe 10 | body stretch .04 | face happy
      land   hit+.31  snap  | hips down .5 | chest lean 20 | head nod -8 | hand out .7 down .4 fwd .5 | off out .9 down .3 fwd .3 | legs up 0 out .4 | body squash .2
      left   hit+.6   firm  | hips down .1 turn 12 | chest lean 6 turn 30 | head turn 54 nod -4 tilt 4 | off mid .5 up 1 fwd .7 palm 40 grip .1 | legs home | body stretch .04 squash 0 | face surprised
      left2  hit+.78  float | head turn 60
      right  hit+.98  firm  | hips turn -14 | chest turn -36 | head turn -50 tilt -4
      right2 hit+1.18 float | head turn -56
      home   end      loose | face happy"""),
    says(R, """
      length 2.5  hit .4
      open   hit*.5   firm  | hips up .3 back .5 | chest lean -24 | head nod 2 | hand out 1.1 up .5 back .2 grip 1 | off wide up .55 back .2 grip 0 | leg up .5 fwd .4 | body stretch .16 | face happy mouth .8
      wait   hit*.84  float | hips back .6 | chest lean -27 | off wide up .6 back .3
      grab   hit      slam  | hips fwd .9 down .4 | chest lean 34 turn 8 | head nod -16 | off mid -.1 fwd 1.3 down .2 big .25 grip .8 | hand mid .3 fwd 1 down .9 big .2 | leg fwd .8 | body squash .12 | face furious
      down   hit+.14  snap  | hips lean -4 | chest lean 6 turn 0 | hand mid .2 up 1.3 fwd .2 | off mid .1 fwd .9 up .3 grip 1 | leg up .2 back .7 toe 60 | offleg up .1 back .2 toe 50 | body stretch .12 squash 0
      kick   hit+.26  snap  | leg up .1 back .2 toe 60 | offleg up .3 back .8 toe 60
      kick2  hit+.38  snap  | leg up .3 back .8 toe 60 | offleg up .1 back .2 toe 60
      rise   hit+.78  firm  | hips lean 0 down 0 fwd 0 | chest lean -8 | head nod 0 | hand mid .2 up 1.3 fwd 0 | off out .4 down .8 | legs up .1 back .4 toe 60 | body stretch .2 | face furious
      open2  hit+1.12 snap  | chest lean -16 | hand out .9 up .8 | off wide up .8 grip 0 | legs up .4 out .6 fwd .2 toe 10 | body stretch .05 | face happy
      land   hit+1.36 snap  | hips down .5 | chest lean 18 | head nod -6 | hand out .7 down .3 fwd .5 | off out .9 down .3 fwd .3 | legs up 0 out .4 | body squash .22
      bow    hit+1.66 firm  | hips down 0 | chest lean -12 turn 10 | head nod -8 tilt 6 | off out .8 up .5 fwd .3 palm 60 | hand out .8 down .1 fwd .5 | legs home | body stretch .06 squash 0
      home   end      loose"""),
    says(Hop, """
      length .8  lands .5
      dip    .04      snap  | hips down .15 | chest lean 14 | head nod -6 | hand out .45 fwd .8 down .8 grip 1 | off out .8 up .2 | body squash .12
      up     .15      snap  | hips up .1 | chest lean -6 | hand out .45 fwd .8 down .75 | off wide up .7 grip 0 | leg up .3 back .5 toe 40 | offleg up .6 fwd .4 | body stretch .16 | face happy
      hang   hit*.62  soft  | hand out .5 fwd .8 down .3 | off wide up .5 | leg up .5 fwd .4 toe 0 | offleg up .3 back .4 toe 40
      reach  hit-.06  firm  | hand out .8 up .1 fwd .5 | off wide up .4 | legs up .05 fwd .1 out .2 toe 0
      land   hit+.07  snap  | hips down .5 | chest lean 14 | hand out .7 down .3 fwd .5 | off out .8 down .4 fwd .3 | body squash .2 | legs home
      home   end      loose"""),
    says(Sail, """
      length 1.85  lands 1.18
      up     hit*.16  snap  | hips lean -8 | chest lean -16 | head nod 6 | hand out .8 up .3 fwd .3 | off wide up .7 grip 0 | leg up .4 fwd .4 toe 10 | offleg up .1 back .5 toe 60 | body stretch .16 | face surprised
      hold   hit*.34  firm  | body flip -22 stretch .04 | chest lean 8 | head nod -2 | hand out .3 up .1 fwd 1 | off mid .2 up .85 fwd .05 elbow 70 grip .6 | leg up .1 back .6 toe 60 | offleg up .5 fwd .5 toe 10 | face lids 1 brows -.6 mouth .6 corners -.5
      run    hit*.5   soft  | chest tilt 7 | leg up .5 fwd .5 toe 10 | offleg up .1 back .6 toe 60
      run2   hit*.66  soft  | chest tilt -7 | leg up .1 back .6 toe 60 | offleg up .5 fwd .5 toe 10
      peep   hit*.82  soft  | body flip -8 | chest tilt 4 | leg up .5 fwd .5 toe 10 | offleg up .1 back .5 toe 60 | face lids 0 brows 1 mouth .8
      reach  hit-.06  firm  | body flip 0 stretch .1 | hips lean 0 | chest lean 0 tilt 0 | head nod 8 | hand out .7 up .2 fwd .5 | off wide up .5 grip 0 | legs up .03 fwd .16 toe -10
      land   hit+.08  snap | hips down .3 | chest lean 34 | head nod -12 | hand out .4 down .8 fwd .5 grip .6 | off out .7 up .25 back .5 grip .4 | legs out .12 | body squash .16 | face lids .8 brows .3
      rise   hit+.3   soft  | hips up .02 | chest lean -4 | head nod -2 | hands out .4 down .66 back .15 grip .4 | body stretch .05 | legs home | face happy
      home   end      loose"""),
    says(Fall, """
      length 2.6  lands 1.2
      drop   .15      firm  | hips lean -4 | chest lean -6 | head nod -10 | hand mid .2 up 1.3 fwd .2 grip 1 | off mid .4 up 1.1 fwd .2 grip 0 | leg up .2 back .8 toe 60 | offleg up .1 back .2 toe 50 | body stretch .16 | face happy
      kick   hit*.32  soft  | leg up .1 back .2 | offleg up .3 back .8 toe 60
      kick2  hit*.52  soft  | leg up .3 back .8 | offleg up .1 back .2 toe 50 | face surprised
      over   hit-.12  firm  | chest lean 6 | hand mid .4 fwd .8 up .2 | off wide up .8 | legs up .5 fwd .4 out .4 toe 0 | body stretch .02
      slam   hit+.05  slam  | hips down .5 | chest lean 30 turn 12 | head nod -8 | hand bite mid .3 fwd .9 down .9 | off out .9 back .4 up .5 | legs out .4 | body squash .3 | face furious
      brrt   hit+.16  snap  | body tremble .5
      stay   hit+.42  soft  | hips down .4 | chest lean 24 | body squash .14 tremble 0
      left   hit+.78  firm  | hips down 0 turn 12 | chest lean 2 turn 30 | head turn 52 nod -6 | hand out .6 fwd .7 down .3 | off mid .5 up 1 fwd .7 palm 40 | legs home | body stretch .05 | face surprised
      right  hit+1.05 firm  | hips turn -12 | chest turn -34 | head turn -48
      home   end      loose | face happy"""),
    says(Win, """
      repeat from a  length 2
      in     .3       firm  | hips down .4 side 0 tilt 0 | chest lean 14 tilt 0 turn 0 | head nod 0 tilt 0 | hand out .5 up .7 fwd .4 grip 1 | off out .7 down .1 fwd .5 grip 1 | legs up 0 out .15 | body squash .14 | face happy
      a      .62      snap  | hips up .4 side .6 tilt 10 | chest lean -14 tilt -12 turn 12 | head nod -8 tilt -8 | hand out .5 up 1.15 fwd .1 | off out .9 up .7 grip 1 | offleg up .9 out .7 | body stretch .15
      b      .96      snap  | hips down .4 side 0 tilt 0 | chest lean 14 tilt 0 turn 0 | head nod 0 tilt 0 | hand out .5 up .75 fwd .4 | off out .7 down .1 fwd .5 | offleg up 0 out .15 | body squash .14
      c      1.28     snap  | hips up .4 side -.6 tilt -10 | chest lean -14 tilt 12 turn -12 | head nod -8 tilt 8 | hand out .5 up 1.15 fwd .1 | off out .7 up 1 grip 1 | leg up .9 out .7 | body stretch .15
      d      1.62     snap  | hips down .4 side 0 tilt 0 | chest lean 14 tilt 0 turn 0 | head nod 0 tilt 0 | hand out .5 up .7 fwd .4 | off out .7 down .1 fwd .5 | leg up 0 out .15 | body squash .14"""),
    says(Lose, """
      repeat from low  length 7
      cough  .35      snap  | hips up .1 back .2 | chest lean -8 turn -14 | head nod 8 turn -20 | hand out .5 fwd .8 down .1 | off out .7 down .2 fwd .4 grip 0 | body stretch .06 | face surprised
      drop   1.2      loose | hips down .9 side -.2 back .3 | chest lean 28 turn -10 tilt 4 | head nod 20 turn -16 tilt 6 | hand out .4 down .8 fwd .5 | off out .3 down .9 fwd .2 | body squash .14 | face lids .4 brows -.9 mouth 0 corners -.7
      low    2.6      float | chest lean 31 | head nod 24
      bend   3.3      firm  | hips down .6 | chest lean 26 turn -34 | head nod 16 turn -22 | off mid -.35 fwd .9 down .3 grip 1 elbow 50 | body squash .1
      knock  3.5      snap  | off mid -.45 fwd 1.05 down .55
      knock2 3.68     snap  | off mid -.35 fwd .9 down .25
      knock3 3.86     snap  | off mid -.45 fwd 1.05 down .55
      hark   4.6      soft  | chest lean 30 turn -36 | head nod 10 turn -34 tilt -14 | off mid -.2 fwd .9 down .3
      sigh   5.6      soft  | hips up .05 | chest lean 2 turn -12 tilt 0 | head nod 2 turn -10 tilt 0 | off out .4 down .7 fwd .2 grip 0 | body stretch .06
      sink   6.6      loose | hips down .9 | chest lean 28 turn -10 tilt 4 | head nod 20 turn -16 tilt 6 | off out .3 down .9 fwd .2 | body squash .14"""),
    says(Dizzy, """
      repeat from a  length 1.9
      a      .24      soft  | hips side .6 down .15 | chest tilt 10 lean 2 turn -12 | head tilt 18 nod 0 look 0 | hand out .9 down .35 fwd .5 | off out .7 down .5 fwd .2 grip 0 | face dizzy
      b      .48      float | head tilt 0 nod 17 | hand out .6 down .35 fwd .9
      c      .72      float | hips side .1 fwd .6 | chest tilt 2 lean 13 turn 14 | head tilt -18 nod 0 | hand mid .2 down .35 fwd 1.1 | off out .9 down .3 back .2
      d      .96      float | head tilt 0 nod -17
      e      1.2      float | hips side -.6 fwd 0 | chest tilt -10 lean 2 turn 6 | head tilt 18 nod 0 | hand out .3 down .4 fwd 1 | off out .8 down .4 fwd .5
      f      1.44     float | head tilt 0 nod 17
      g      1.68     float | hips side -.1 back .6 | chest tilt -2 lean -11 turn -16 | head tilt -18 nod 0 | hand out .7 down .35 fwd .6 | off out .5 down .5 fwd .7
      h      1.92     float | head tilt 0 nod -17"""),
    says(Rooted, """
      repeat from heave  length 1.5
      look   .2       firm  | hips down .3 | chest lean 26 | head nod 20 look .5 | hand out .7 down .4 fwd .6 | off out .5 down .6 fwd .4 | face surprised
      heave  .6       firm  | hips up .6 side -.5 tilt 8 | chest lean -22 tilt 20 turn -20 | head nod -8 | hand out .7 fwd .9 up .2 | off mid .4 down 1 fwd .5 grip 1 | body stretch .2 tremble .4 | face straining
      give   .95      loose | hips down .5 side 0 tilt 0 | chest lean 24 tilt 0 turn 0 | head nod 14 | hand out .7 down .3 fwd .6 | off out .7 down .6 fwd .4 grip .3 | body squash .2 tremble 0
      heave2 1.35     firm  | hips up .6 side .5 tilt -8 | chest lean -22 tilt -20 turn 24 | head nod -8 | hand out .7 fwd .9 up .3 | off wide up .9 back .2 grip 0 | body stretch .2 tremble .4 | face straining
      give2  1.7      loose | hips down .5 side 0 tilt 0 | chest lean 24 tilt 0 turn 0 | head nod 14 | hand out .7 down .3 fwd .6 | off out .7 down .6 fwd .4 grip .3 | body squash .2 tremble 0"""),
    says(Tumble, """
      repeat from a  length .9
      a      .18      loose | hips turn 16 | chest lean -10 turn 24 | head nod -10 | hand wide up .6 | off wide down .2 back .2 grip 0 | leg up .7 fwd .6 out .4 toe 20 | offleg up .2 back .6 out .4 toe 50 | body stretch .08 | face surprised
      b      .45      loose | hips turn -16 | chest lean 6 turn -24 | head nod 4 | hand wide down .1 fwd .5 | off wide up .8 | leg up .2 back .6 out .4 toe 50 | offleg up .7 fwd .6 out .4 toe 20 | body squash .05"""),
    says(Flat, """
      repeat from a  length .8
      down   .07      firm  | chest lean 10 turn 0 | hips turn 0 | head nod 8 | hands wide up .2 fwd .3 grip 0 | legs up .4 fwd .4 out .3 | body squash .16 | face hurt
      a      .26      soft  | hips turn 14 | chest turn 14 lean 0 | head nod 4 tilt 8 | hand wide fwd .6 up .2 | off wide back .1 up .1 | leg up .8 fwd .6 out .3 toe 20 | offleg up .2 fwd .2 out .3 toe -10 | body squash 0
      b      .66      soft  | hips turn -14 | chest turn -14 | head tilt -8 | hand wide back .1 up .1 | off wide fwd .6 up .2 | leg up .2 fwd .2 out .3 toe -10 | offleg up .8 fwd .6 out .3 toe 20"""),
    says(Getup, """
      length .85
      curl   end*.2   firm  | hips turn 0 lean -4 | chest lean 22 turn 0 | head nod 14 tilt 0 | hand out .6 down .6 fwd .2 grip 1 | off out .7 fwd .4 up .2 | legs up .8 fwd .7 toe 10 | body squash .1 | face straining
      roll   end*.5   snap  | body flip 10 drop .02 | hips down .5 lean 6 | chest lean 24 | head nod -4 | hand out .4 down .7 fwd .8 | off mid .4 fwd .8 down .7 | legs home | body squash .14
      up     end*.76  snap  | body flip 0 drop 0 stretch .1 | hips down 0 | chest lean -8 | head nod -8 | hand out .7 down .2 fwd .5 | off out .8 up .2 fwd .3 | face brows .5 corners .3
      home   end      loose"""),
    says(Lamp, """
      length 3
      up     .5       soft  | hips side -.3 | chest lean 2 turn -6 tilt -4 | head nod 12 turn 10 tilt 8 | off mid .2 up .85 fwd .7 grip .5 elbow 40 | body squash .03 | face lids .3 brows .5
      knock  .78      snap  | off mid .05 up 1.05 fwd .66 | head nod 15
      knock2 .96      snap  | off mid .3 up .8 fwd .8 | head nod 11
      knock3 1.14     snap  | off mid .05 up 1.05 fwd .66 | head nod 16
      look   1.7      soft  | chest lean -2 | head nod 2 turn 0 tilt 0 | off out .5 up .5 fwd .7 grip .2 | body stretch .03 | face happy
      down   2.2      soft  | off mid .2 fwd .9 down .3
      home   end      loose"""),
    says(Tug, """
      length 3.5
      pull   .4       snap  | hips fwd .9 side .4 lean 6 | chest turn 30 lean 22 | head nod -18 turn -8 | hand out .4 fwd 1.4 down .1 | off out .9 back .5 up .4 grip 0 | leg fwd .8 | body stretch .1 | face surprised
      hold   .85      firm  | hips back .8 side -.3 | chest turn 2 lean -18 | head nod -2 | hand out .4 fwd 1.1 | off mid .1 fwd 1 down .1 grip 1 | leg fwd .4 | body squash .06 tremble .3 | face straining
      pull2  1.2      snap  | hips fwd .4 | chest turn 26 lean 10 | hand out .4 fwd 1.4 | body stretch .08
      win    1.65     firm  | hips back .9 down .1 | chest turn -14 lean -22 | hand out .6 fwd .6 | off mid 0 fwd .9 down .1 | body tremble 0 squash .08
      let    2.1      loose | hips back 0 down 0 side -.2 | chest turn -20 lean 8 | head nod 8 turn -16 | hand out .5 down .5 fwd .5 | off mid -.1 fwd .9 down .2 grip 0 | leg home | body squash 0 | face happy
      pat    2.4      snap  | off mid -.3 fwd .95 down .5
      pat2   2.6      snap  | off mid -.2 fwd .85 down .2
      pat3   2.8      snap  | off mid -.3 fwd .95 down .5
      home   end      loose"""),
    says(Lost, """
      length 4.2
      left   .55      firm  | hips turn 14 side -.3 | chest turn 30 lean 5 | head turn 52 nod -4 | off mid .5 up 1 fwd .7 palm 40 grip .1 | face lids .35 brows -.2
      left2  1.3      float | head turn 60
      right  1.75     firm  | hips turn -12 side .3 | chest turn -34 | head turn -50
      right2 2.5      float | head turn -58
      shrug  2.9      snap  | hips turn 0 side 0 up .1 | chest turn -6 lean -8 | head turn 0 nod 6 tilt 14 | off out .9 up .2 fwd .4 palm 80 shrug 24 | hand out .7 down .2 fwd .5 | body stretch .05 | face happy
      shrug2 3.4      float | head tilt 10
      home   end      loose"""),
    says(PoseStill, """
      repeat from b  length 9
      a      .6       firm  | hips side -.2 tilt -4 turn -10 | chest lean -4 tilt 5 turn -4 | head nod -8 turn 24 tilt -4 | hand out .62 down .42 fwd .62 elbow 20 grip 1 | off hip elbow 40 grip .9 | leg out .2 fwd .3 | face proud
      b      2.4      float | chest lean -8 | head nod -9 turn 30 | hand down .36 | body stretch .05
      c      3.6      firm  | chest lean -4 | head nod -14 turn -34 tilt 4 | hand down .42 | body stretch 0 | face surprised
      d      5        float | chest lean -7 | head turn -38 | hand down .37 | body stretch .04
      e      6.2      firm  | chest lean -4 | head nod -8 turn 24 tilt -4 | hand down .42 | body stretch 0 | face proud
      dip    7.9      soft  | hips down .05 | chest lean 5 | hand down .5 | body squash .06
      heave  8.35     firm  | hips up .02 side -.3 | chest lean -13 | head nod -10 | hand out .6 up .7 fwd .5 elbow 10 | body stretch .08
      hold   9        float | head turn 30 | hand up .74
      drop   9.5      firm  | hips down .06 side -.2 | chest lean 2 | hand out .62 down .5 fwd .62 elbow 20 | body squash .07
      b2     11.4     float | hips down 0 | chest lean -8 | head nod -9 turn 30 | hand down .36 | body stretch .05"""),
    says(Land, """
      length .7  hit .03
      stick  hit+.05  slam  | hips down .3 | chest lean 34 turn 14 | head nod -16 | hand mid .2 down .9 fwd .85 grip 1 | off out .7 up .45 back .4 grip .3 | leg fwd .3 out .1 | offleg back .3 out .1 | body squash .18
      pull   hit+.3   firm  | hips up .02 | chest lean -8 turn -10 | head nod -2 | hand out .4 down .1 fwd .8 | off mid .3 down .1 fwd .6 grip .8 | body stretch .06
      home   end      loose | legs home""")]
