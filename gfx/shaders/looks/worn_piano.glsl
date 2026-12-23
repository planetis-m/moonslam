// Worn: the piano.
// Numbers: 0 live, 1 fit, 2 floor.
//// detail
if (id == 2) {
  float g = dot(vQ.xy, vec2(.83, .56));
  s.tone *= .3;
  paint(s, vec3(.62, .55, .82), vec3(.4, .33, .62),
      max(cut(abs(g + .06) - .042), cut(abs(g - .035) - .016)));
}
if (id == 4) {
  float x = (vQ.x + .365)*9.589, i = floor(x + .5), j = mod(i, 7.);
  bool b = i > .5 && i < 6.5 && j != 0. && j != 3.;
  float w = .1043, d = b ? max((abs(x - i) - .31)*w, vQ.y - .4) : .19*w;
  s.tone *= .2;
  s.line = max(s.line, .75*bars(x, .1));
  paint(s, uInks(10), uInks(11), cut(d));
  s.line *= 1. - cut(d);
}
if (id == 5) {
  s.line = max(s.line, .7*bars(vX.z/.05 + vX.w/.069, .24));
  s.tone *= .3;
}
if (m == 2) metal(s, 1.);
