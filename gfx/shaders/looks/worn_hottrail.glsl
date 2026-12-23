// Worn: Hot Trail.
// SKINNED
// Numbers: 0 live, 1 fit, 2 floor.
//// vertex head
#include "fitted.glsl"
#define live NUMBER(0)
//// before
if (part == 1) {
  float h = max(length(p - vec3(0., .02, 1.02)) - .15, 0.), t = uClock;
  p.x += h*(.15*sin(t*7.1 + h*6.) + .05*sin(t*17. + h*13.));
  p.y += h*(.1*sin(t*9.3 + h*6. + 2.) - .3*live.y);
  p.z += h*(.45*live.y + .06*sin(t*12.1 + h*5.));
}
fitted(part, p, n, g);
//// move
if (p.y > -9.) p.y = max(p.y, mix(NUMBER(2).x, p.y, .03));
//// head
#define live NUMBER(0)
//// detail
if (id == 1) {
  float b = vQ.z - .7 - .05*sin(vQ.x*70. + vQ.y*50.);
  paint(s, uInks(2), uInks(3), cut(-b));
  s.tone *= .5;
}
if (id > 3) {
  float f = dot(s.N, s.V);
  s.tone = s.dark = -1.;
  paint(s, uInks(8), uInks(9), cut(.8 - f));
  s.shade = s.lit;
}
