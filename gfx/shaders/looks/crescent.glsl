// Nox's crescent.
// PLAIN
//// head
const vec3 CRATERS[10] = vec3[](vec3(-.07454, .57015, .046),
    vec3(.15425, .57983, .028), vec3(.03602, .51374, .015), vec3(-.28766, .52655, .031),
    vec3(-.18671, .49603, .014), vec3(.35443, .49647, .036), vec3(.48557, .40141, .016),
    vec3(-.48123, .4143, .02), vec3(.6245, .22852, .021), vec3(-.6384, .21924, .015));
//// detail
if (m == 0) {
  float back = vX.z - .085, d = 9.;
  vec3 c = vec3(0.);
  for (int i = 0; i < 10; i++) {
    float k = length(vQ.xz - CRATERS[i].xy) - CRATERS[i].z;
    if (k < d) {
      d = k;
      c = CRATERS[i];
    }
  }
  paint(s, vec3(.6667, .5725, .9804), vec3(.3961, .2706, .8314), cut(d));
  paint(s, vec3(.5176, .4039, .9176), vec3(.2784, .1843, .6902),
      cut(max(d, c.z*.86 - length(vQ.xz - c.xy - c.z*vec2(.34, -.3)))));
  s.line = max(s.line, pen(d, .7));
  if (back < 0.) ink(s, 2);
  s.line = max(s.line, max(pen(back, .8), cut(abs(vX.z - .629) - .011)));
} else {
  s.dark -= .08;
  s.shine = cut(abs(vX.z - .74) - .022)*step(0., s.N.y);
  s.tone = .1;
}
if (gNight) s.glow = .72;
