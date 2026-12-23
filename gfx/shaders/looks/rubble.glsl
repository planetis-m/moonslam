// Broken stone.
// PLAIN
//// detail
if (vO.y < .8) {
  s.lit = mix(s.lit, vec3(.71, .6, .62), step(vO.y, .3));
  s.shade = mix(s.shade, vec3(.33, .22, .47), step(vO.y, .3));
  s.tone += .12;
}
s.h = dot(vQ, vec3(.62, .9, .3));
s.dh = grad(s.h);
