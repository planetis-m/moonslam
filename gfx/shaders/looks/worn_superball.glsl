// Worn: the superball.
// Numbers: 0 live, 1 fit, 2 floor.
//// detail
if (id == 1) {
  vec3 q = vQ - vec3(0, -.44, .28);
  float w = (q.y*4.2 + q.x*2.6 - q.z*1.5)*.6 + 1.3*vn3(q*3.9 + 3.);
  s.tone *= .2;
  paint(s, uInks(2), uInks(3), bars(w, .46));
  float a = atan(q.x, q.z)*.7958, v = asin(clamp(q.y/.28, -1., 1.))*.95;
  float k = max(bars(a + v, .085), bars(a - v, .085));
  s.line = max(s.line*(1. - k), .6*(max(bars(a + v, .15), bars(a - v, .15)) - k));
  paint(s, uInks(4), uInks(5), k);
}
