// Moss's seeds.
// Numbers: 0 uRipe.
//// vertex head
#define uRipe NUMBER(0)
#define vRipe vExtra.x
//// move
vRipe = uRipe.x;
float far_ = length(p);
p *= 1. + vRipe*.22*smoothstep(.52, .7, far_)*step(-.49, p.z);
//// head
#define vRipe vExtra.x

#include "plants.glsl"
//// detail
float nh = dot(s.N, normalize(s.L + s.V));
vec3 q = vQ;
if (id == 100) {
  vec2 w = vec2(atan(q.x, q.y)*5., q.z*13.);
  vec4 r = h4(floor(w) + 9.);
  vec2 f = fract(w) - .5 - (r.xy - .5)*.5;
  draw(s, cut(cap(f, vec2(-.16, 0.), vec2(.16, .1*(r.z - .5)), .13*r.w, .05))*step(.25,
      r.z));
  s.dark -= .1;
  float a = abs(q.x*.94 + q.y*.34 + .03*sin(q.z*17. + q.y*8.) + .016*sin(q.z*41. + q.y*23.))
      - (.012 + .042*vRipe)*(.62 + .38*sin(q.z*11. + 1.)),
      b = abs(q.y*.9 - q.x*.42 + .4*q.z + .024*sin(q.x*19. + q.z*13.))
      - (.03*vRipe - .004)*(.6 + .4*sin(q.x*13.)), d = min(a, b);
  float k = cut(d);
  draw(s, pen(d - .01, 1.1));
  s.line *= 1. - k;
  s.dark *= 1. - k;
  paint(s, vec3(1., .949, .6275), vec3(1., .8235, .2431), k);
  s.glow = max(s.glow, k);
} else if (id == 101) {
  s.dark -= .1;
  draw(s, .7*pen(abs(fract(vX.z*7.) - .5) - .44, .7));
} else if (id == 102) {
  float t = vX.z;
  dye(s, M_LEAF, cut(t - .16));
  draw(s, .8*pen(t - .16, .7));
  s.shine = cut(.93 - nh)*step(.16, t);
  s.dark -= .2;
} else {
  grown(s, id, nh);
  if (id == 103) s.dark -= .2;
}
s.line = sat(s.line);
