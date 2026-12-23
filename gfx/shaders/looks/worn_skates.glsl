// Worn: the jet skates.
// Numbers: 0 live, 1 fit, 2 floor.
//// head
#define live NUMBER(0)
//// detail
if (m == 1) {
  vec2 q = vQ.zy - vec2(vQ.z > .1 ? .36 : -.14, .14);
  float r = length(q), a = atan(q.x, q.y) + live.z;
  paint(s, uInks(12), uInks(13), cut(.105 - r));
  s.line = max(s.line, max(pen(r - .1, .9),
      bars(a*5./6.2832, .22)*cut(r - .095)*cut(.03 - r)));
}
if (m == 2) {
  s.tone *= .3;
  paint(s, uInks(14), uInks(15), cut(abs(vQ.z - .06) - .1));
}
if (m == 4) {
  float t = -.42 - vQ.z, a = atan(vQ.x - .43, vQ.y - .43);
  paint(s, uInks(10), uInks(11), cut(t + .8*(1. - abs(dot(s.N, s.V)))
      - .5 - .16*zig(a*1.6 + floor(uClock*14.)*3.7)));
  s.glow = 1.;
}
