// Worn: the parachute, packed.
// SKINNED
// Numbers: 0 live, 1 fit, 2 floor.
//// vertex head
#include "fitted.glsl"
#define live NUMBER(0)
//// before
if (part == 6) {
  vec3 U = vec3(live.x, sqrt(max(1. - live.x*live.x - live.y*live.y, .01)), live.y),
      B = normalize(vec3(0., 0., 1.) - U*U.z), X = cross(U, B), S = vec3(0., -.04, .22),
      T = B, N = U;
  float r = .14, l = -p.y - r*1.5708;
  if (l < 0.) {
    float a = -p.y/r;
    T = B*cos(a) - U*sin(a);
    N = B*sin(a) + U*cos(a);
    S += N*r;
  } else {
    S += B*r;
    float R = .22, H = max(live.z + dot(U, S) - .05, .3), q = l - (H - R) - R*1.5708;
    if (l < H - R) {
      T = -U;
      N = B;
      S -= U*l;
    } else if (q < 0.) {
      float a = (l - H + R)/R;
      T = B*sin(a) - U*cos(a);
      N = B*cos(a) + U*sin(a);
      S += B*R*(1. - cos(a)) - U*(H - R + R*sin(a));
    } else {
      float b = live.w*min(q/1.4, 1.), a = 2.*b;
      S += B*R - U*H + (B*cos(b) + X*sin(b))*q
          + U*.035*min(q*3., 1.)*(1. + sin(q*6. + p.x*5.));
      T = B*cos(a) + X*sin(a);
      X = X*cos(a) - B*sin(a);
    }
  }
  p = S + X*p.x + N*p.z;
  n = X*n.x - T*n.y + N*n.z;
  g = X*g.x - T*g.y + N*g.z;
}
fitted(part, p, n, g);
//// move
if (p.y > -9.) p.y = max(p.y, mix(NUMBER(2).x, p.y, .03));
//// head
#define live NUMBER(0)

#include "straps.glsl"
//// detail
if (id == 5) guardCheck(s, vX.zw, 2, 1);
else if (id == 8) {
  float k = vX.z*6., f = fract(k);
  if (mod(floor(k), 2.) > .5) guardCheck(s, vec2(f*.34, vX.w), 2, 1);
  s.line = max(s.line, pen(min(f, 1. - f)*.34, .02));
}
