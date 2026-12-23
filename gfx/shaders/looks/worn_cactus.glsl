// Worn: the cactus.
// SKINNED
// Numbers: 0 live, 1 fit, 2 floor.
//// vertex head
#include "fitted.glsl"
#define live NUMBER(0)
//// before
int who = int(live.z + .5);
vec4 z = vec4[9](vec4(.1, 1.5, 1., 0.), vec4(0., 1.15, .62, .86),
    vec4(0., 1., 1., 0.), vec4(0., 1., 1., 0.), vec4(.08, 1.3, 1., 0.),
    vec4(.12, 1.45, 1., 0.), vec4(0., 1., 1., 0.), vec4(.16, 1.2, 1., 0.),
    vec4(.1, 1.4, 1., 0.))[who];
float r = max(length(p.xz), 1e-4), a = atan(p.x, p.z);
vec2 d = p.xz/r;
if (part == 0) {
  p.y = -1. + (.6 + .7*(p.y + 1.))*z.z*(1. - z.w*smoothstep(1.2, .8, abs(a)));
  if (r > 1.14)
    r = 1.14 + (r - 1.14)*z.y*(1. + live.y*smoothstep(.2, .85, cos(a - live.x)));
  if (r > .95) r += z.x;
  p.xz = d*r;
} else {
  p.xz += d*z.x;
  p.y -= clamp(p.y - .12, 0., 1.5)*(1. - float[9](1.,
      .6, .62, .75, .9, .7, .6, .9, .9)[who]);
}
fitted(part, p, n, g);
//// move
if (p.y > -9.) p.y = max(p.y, mix(NUMBER(2).x, p.y, .03));
//// head
#define live NUMBER(0)
//// detail
if (id == 11) {
  float q = fract(vX.z) - .5;
  s.line = max(s.line, stroke(q, grad(vX.z), .8));
  s.tone += .3*smoothstep(.34, .06, abs(q));
}
