// A splinter of Mira's mirror.
// Numbers: 0 uTwin, 1 uFew.
//// head
#define uTwin NUMBER(0).x

#include "glass.glsl"

#define uFew NUMBER(1).x
//// detail
if (id == 1) {
  mirror(s);
  const mat3 S = mat3(-1., 0., 0., 0., 0., 1., 0., 1., 0.);
  vec4 o = star(now(vec3(1., 0., 0.), S, s.N));
  if (o.y <= uFew) glint(s, now(vec3(0., .06, mix(-.15, .35, o.z)) - vQ, S, s.N), o.x, .26);
} else if (id == 2) crest(s);
else {
  s.tone = .05;
  s.shine = cut(.955 - dot(s.N, normalize(s.L + s.V)));
}
paler(s);
