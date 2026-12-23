// Worn: the soup.
// Numbers: 0 live, 1 fit, 2 floor.
//// head
#define live NUMBER(0)
//// detail
if (id == 1) {
  vec2 q = vec2(vX.z*.38, vX.w);
  float d = min(length((q - vec2(.3, .05))*vec2(1., 1.5)) - .05,
      length((q - vec2(2.2, -.05))*vec2(1.4, 1.)) - .045) + .02*(vn(q*30.) - .5);
  paint(s, uInks(2), uInks(3), cut(d));
}
if (id == 2) {
  paint(s, uInks(2), uInks(3), 1.);
  s.dark = .5;
}
if (id == 3) {
  vec2 o = vec2(vQ.x, dot(vQ.yz - vec2(-.06, .4), vec2(-.342, .94)));
  float d = (length(o/vec2(.38, .34)) - live.x)*.36, k = cut(d),
      e = min(length(o - vec2(.13 + .02*sin(live.y), -.08)) - .062,
      min(length(o - vec2(-.04, .15 + .02*sin(live.y*.8))) - .045,
      length(o - vec2(-.17 + .02*sin(live.y*.7 + 1.), -.09)) - .035));
  s.tone *= .2;
  paint(s, uInks(10), uInks(11), cut(e));
  s.line = max(s.line, pen(e, .8));
  paint(s, uInks(2), uInks(3), 1. - k);
  s.line = max(s.line*k, pen(d, 1.)*step(.04, live.x)*step(live.x, .96));
}
if (m == 4) s.glow = .35;
