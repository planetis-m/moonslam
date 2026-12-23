// A small bird of the meadow, and the flap of its wings.
// Numbers: 0 uBird.
//// vertex head
#define uBird NUMBER(0)

void beat(inout vec2 v, float a) {
  v = vec2(cos(a)*v.x - sin(a)*v.y, sin(a)*v.x + cos(a)*v.y);
}

void fly(inout vec3 p, inout vec3 n, inout vec3 g) {
  float s = sign(p.x), x = abs(p.x) - .14;
  if (x > 0.) {
    float a = s*uBird.x*(.7 + .7*x);
    vec2 q = vec2(s*x, p.y);
    beat(q, a);
    beat(n.xy, a);
    beat(g.xy, a);
    p.xy = vec2(s*.14, 0.) + q;
  }
}

//// move
fly(p, n, g);
//// head
#include "plants.glsl"
//// detail
s.dark -= .08;
if (id == 96) {
  float e = length(vec2(abs(vQ.x) - .072, vQ.z - .27)) - .026;
  draw(s, cut(e));
} else if (id == 109) {
  draw(s, .7*pen(abs(fract((vX.z - abs(vX.w)*.2)*6.) - .5) - .42, .6)*step(.2, vX.z));
  s.lit = mix(s.lit, vec3(.851, .7608, 1.), step(.62, vX.z));
  s.shade = mix(s.shade, vec3(.6039, .4549, .902), step(.62, vX.z));
}
s.line = sat(s.line);
