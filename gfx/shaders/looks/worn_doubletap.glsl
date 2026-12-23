// Worn: Double Tap.
// SKINNED
// Numbers: 0 live, 1 fit, 2 floor.
//// vertex head
#include "fitted.glsl"
#define live NUMBER(0)
//// before
if (part == 1) {
  float a = live.x, l = .3*live.y, t = clamp((p.y - .1)/.3, 0., 1.), o = p.y - .1 - .3*t,
      f = a*t, c = cos(f), q = sin(f), e = abs(a) < .01 ? .5*f*t : (1. - c)/a,
      h = abs(a) < .01 ? t : q/a;
  p = vec3(l*e + p.x*c + o*q, .1 + l*h - p.x*q + o*c, p.z);
  n = vec3(n.x*c + n.y*q, n.y*c - n.x*q, n.z);
}
fitted(part, p, n, g);
//// move
if (p.y > -9.) p.y = max(p.y, mix(NUMBER(2).x, p.y, .03));
//// head
#define live NUMBER(0)
//// detail
if (m == 2) metal(s, 1.);
if (id == 5) {
  s.tone *= .5;
  s.line = max(s.line, pen(abs(vQ.x + .03) - .005, .7)*step(vQ.y, .84)*step(0., vQ.z));
}
if (id == 4) paint(s, uInks(0), uInks(1), cut(abs(vQ.y - .475) - .02));
