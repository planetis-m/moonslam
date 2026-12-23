// What is sewn, with a Guard's badge: the umbrella, the parachute, letters.
//// head
#include "straps.glsl"
//// detail
if (id == 5) guardCheck(s, vX.zw, 2, 1);
else if (id == 6) guardDots(s, vX.zw, 1);
else if (id == 9) guardFlap(s, vX.zw, vec2(.21, .145));
else if (id == 7) {
  paint(s, uInks(2), uInks(3), bars(vX.z/.2, .5));
  s.tone *= .3;
}
else if (id == 15) {
  vec2 q = mat2(.97, .24, -.24, .97)*(vX.zw - vec2(7.6, 1.2));
  float d = max(abs(q.x), abs(q.y)) - .21;
  paint(s, uInks(4), uInks(5), cut(d));
  s.line = max(s.line, max(pen(d, .014), cut(abs(d)
      - .05)*bars((abs(q.x) > abs(q.y) ? q.y : q.x)/.1, .25)));
}
