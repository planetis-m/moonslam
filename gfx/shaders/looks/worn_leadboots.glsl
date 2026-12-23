// Worn: the lead boots.
// SKINNED
// Numbers: 0 live, 1 fit, 2 floor.
//// vertex head
#include "fitted.glsl"
#define live NUMBER(0)
//// before
bool cap = part % 3 == 1;
vec4 y = uBone((part - part % 3)*3 + 1);
vec3 o = uBone(part*3 + 1).xyz;
vec2 D = vec2(.2588, .9659), e = vec2(y.x, y.z);
float b = dot(e, D), h = y.w + b*.2, q = max(h/(.46*length(vec2(b, y.y))), 0.),
    t = max(atan(-b, y.y) - (q < 1. ? asin(q) : 3.*q - 1.43), 0.), u = dot(p.xz, D) - .2,
    c = cos(t), k = sin(t);
if (t > 0. && (part % 3 > 0 || u > 0.)) {
  vec2 m = vec2(u*c - p.y*k, u*k + p.y*c), r = vec2(1. - cos(live.x), sin(live.x));
  if (cap) m += .29*vec2((c - 1.)*r.y + k*r.x, k*r.y - (c - 1.)*r.x);
  p.xz += D*(m.x - u);
  p.y = m.y;
  float l = dot(n.xz, D);
  n.xz += D*(l*(c - 1.) - n.y*k);
  n.y = l*k + n.y*c;
  l = dot(g.xz, D);
  g.xz += D*(l*(c - 1.) - g.y*k);
  g.y = l*k + g.y*c;
}
float d = min(min(h, y.w - b*.33), h + .46*(b*c + y.y*k))
    - abs(dot(e, vec2(D.y, -D.x)))*.291 - min(NUMBER(2).x, 0.);
if (d < 0.) p -= vec3(o.x, o.yz)*(d/dot(o, o));
fitted(part, p, n, g);
//// move
if (p.y > -9.) p.y = max(p.y, mix(NUMBER(2).x, p.y, .03));
//// head
#define live NUMBER(0)
//// detail
if (id == 14) {
  paint(s, uInks(0), uInks(1), bars(vX.z/.13, .4));
  s.tone *= .4;
} else if (m == 0) {
  s.tone *= .4;
  metal(s, .7);
}
