// Parts of Digby's machine that fly off, with Digby's own fur and paint.
// PLAIN
// Numbers: 0 uFace, 1 uGaze, 2 uWork.
//// head
#include "fur.glsl"
//// detail
vec3 q = vQ;
float y = -q.z - .85, turn = atan(q.x, q.y), nh = dot(s.N, normalize(s.L + s.V));
metal(s, id == 56 ? 0. : 1.);
if (id == 54) {
  float kn = max(-.158 - y, y + .106);
  draw(s, .75*cut(kn)*bars(turn/TAU*56., .3));
  s.tone += .03;
} else if (id == 56) {
  drill(s, uWork.x);
}
s.line = sat(s.line);
