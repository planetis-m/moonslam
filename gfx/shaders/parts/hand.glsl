// Thump's open hand.
#include "ink.glsl"

float hand(vec2 p) {
  float d = length((p - vec2(0., -.115))/vec2(1., 1.06)) - .152;
  d = melt(d, cap(p, vec2(-.095, -.02), vec2(-.158, .235), .054, .047), .03);
  d = melt(d, cap(p, vec2(-.035, .02), vec2(-.055, .335), .056, .048), .03);
  d = melt(d, cap(p, vec2(.035, .02), vec2(.055, .325), .056, .048), .03);
  d = melt(d, cap(p, vec2(.095, -.03), vec2(.155, .205), .052, .043), .03);
  return melt(d, cap(p, vec2(.1, -.16), vec2(.285, .01), .058, .046), .04);
}

