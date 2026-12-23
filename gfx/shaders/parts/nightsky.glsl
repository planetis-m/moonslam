// The night sky in Nox's cloak and on the floor under Nox: dust, stars and the
// milky way, fixed to the view.
#include "light.glsl"
#include "ink.glsl"

vec3 skyAt(vec3 P) {
  vec3 l = uLook.xyz, r = normalize(vec3(-l.z, 1e-5, l.x)), u = cross(r, l),
      d = P - uCam.xyz;
  float k = max(44. - dot(uCam.xyz, l), 24.);
  vec3 q = uCam.xyz + d*(k/dot(d, l));
  return vec3(dot(q, r), dot(q, u), k/uView.z);
}

float dotted(float d, float r, float px) {
  return fill(d - r, px)*min(1., r/px*1.6);
}

float grain(vec2 w, float cell, float seed, float much, float px) {
  vec2 q = w/cell, c = floor(q);
  vec4 o = h4(c + seed);
  return dotted(length((q - c - .5 - (o.xy - .5)*.72)*cell),
      cell*(.06 + .21*o.z*o.z)*smoothstep(o.w, o.w + .2, much), px);
}

float stars(vec2 w, float cell, float share, float seed, float r0, float r1, float px) {
  vec2 q = w/cell, c = floor(q);
  vec4 o = h4(c + seed);
  return dotted(length((q - c - .5 - (o.xy - .5)*.7)*cell), mix(r0, r1, o.z*o.z*o.z),
      px)*step(o.w, share);
}

float spark(vec2 p, float R, float px) {
  vec2 a = max(abs(p), px*.3);
  return max(fill(a.x + a.y + 3.2*sqrt(a.x*a.y) - R, px*length(1. + 1.6*sqrt(a.yx/a.xy))),
      fill(length(p) - R*.17, px));
}

float sparks(vec2 w, float cell, float share, float seed, float r0, float r1, float px) {
  vec2 q = w/cell, c = floor(q);
  vec4 o = h4(c + seed);
  return o.w > share ? 0. : spark((q - c - .5 - (o.xy - .5)*.6)*cell,
      mix(r0, r1, o.z*o.z)*(.88 + .12*sin(uClock*(1.1 + 1.7*o.x) + o.y*40.)), px);
}

float falling(vec2 w, float cell, float px) {
  vec2 q = w/cell, c = floor(q);
  float T = uClock/9. + h1(c + 31.), n = floor(T), k = (T - n)/.085;
  if (k > 1.) return 0.;
  vec4 o = h4(c + n*17.);
  vec2 p = (q - c)*cell, a = vec2(.15 + .5*o.x, .72 + .2*o.y)*cell,
      d = normalize(vec2(o.z - .35, -.75))*cell*.62;
  float h = 1. - (1. - k)*(1. - k), e = max(0., k*1.5 - .5);
  return fill(cap(p, a + d*h, a + d*e*e, .055, .004), px)*step(.02, h);
}

float milk(vec2 w) {
  vec2 q = mat2(.8, .6, -.6, .8)*w;
  float b = fract(q.y/6.6 + .5*(vn(vec2(q.x*.17, 3.)) - .5)) - .5;
  float m = 1. - 2.*abs(b) + .46*(vn(q*vec2(.4, .95) + 4.) - .5)
      + .17*(vn(q*vec2(1.5, 3.1) + 9.) - .5);
  return m - .5*(1. - smoothstep(.02, .13,
      abs(b - .05 + .22*(vn(vec2(q.x*.55, 8.)) - .5))));
}

