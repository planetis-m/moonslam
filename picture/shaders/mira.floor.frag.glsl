// Mira's splinters, circle and skating trail.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;

layout(location = 0) in vec2 vQ;
layout(location = 1) in vec3 vW;
layout(location = 2) flat in vec4 vP;
layout(location = 3) flat in vec3 vL;
layout(location = 4) flat in vec3 vS;
layout(location = 5) flat in int vK;
const vec3 GLASS = vec3(.9922, .9765, 1.), LILAC = vec3(.7647, .749, .9529),
    DEEP = vec3(.5608, .5255, .8314);
const float S = TAU/7.;
float H;  // half the width of a pen line

void cut(inout vec4 o, float x, float w, float a) {
  float g = near(x);
  over(o, GLASS, fill(abs(x - w - 1.3*H) - 1.3*H, g)*a);
  over(o, INK, fill(abs(x) - w, g)*a);
}

void splinter(inout vec4 o, vec2 p, float L, float w) {
  if (L < .02) return;
  float at = .34*L, x = abs(p.x), a = (x*at - (p.y)*w)/length(vec2(at, w)),
      b = (x*(L - at) - (L - p.y)*w)/length(vec2(L - at, w)), d = max(a, b);
  ringed(o, INK, d, 3.);
  put(o, vL, d);
  put(o, GLASS, max(d, p.x));
}

vec4 feet(vec2 q) {
  float l = length(q), u = atan(q.x, q.y)/S, b = (fract(u) - .5)*S, r = .97*vP.x,
      d = max(abs(l*cos(b) - r) - vP.y*H, abs(l*sin(b)) - r*.4816 + .085);
  vec4 o = vec4(0.);
  ringed(o, INK, d, 2.);
  put(o, vL, d);
  return o;
}

vec4 cracked(vec2 q) {
  float l = length(q), a = atan(q.x, q.y), u = a/(PI/6.) + 4., i = floor(u), f = u - i;
  vec4 o = vec4(0.);
  if (i < 0. || i > 7.) return o;
  vec4 k = h4(vec2(i + 3., 7.));
  float r0 = 1.36 - .05*k.x, high = (.26 + .26*k.y)*mix(.18, 1., vP.x),
      r1 = r0 + high*(1. + (f - .5)*(k.z < .5 ? -1.1 : 1.1)),
      side = (min(f, 1. - f)*PI/6.)*l;
  float d = max(max(r0 - l, l - r1), .045 - side);
  ringed(o, INK, d, 3.);
  put(o, f < .5 ? GLASS : vL, d);
  if (vP.y > .5) over(o, vS, engrave(l*5. + a*3., G*5., .45, uPrint.x)*fill(d, G));
  return o;
}

vec4 clock(vec2 q) {
  float l = length(q), u = atan(q.x, q.y)/S + .5, i = mod(floor(u) + 7., 7.),
      b = (fract(u) - .5)*S;
  vec2 p = l*vec2(sin(b), cos(b));
  vec4 o = vec4(0.);
  float k = sm(vP.x*7. - i)*vP.y, L = (i < .5 ? .95 : .4)*k;
  splinter(o, vec2(p.x, p.y - 1.42), L, (i < .5 ? .17 : .12)*k);
  return o;
}

vec4 circle(vec2 q) {
  float r = vP.x, k = vP.y, l = length(q), y = abs(q.y), to = k*PI*.5,
      a = atan(abs(q.x), y);
  vec4 o = vec4(0.);
  if (vP.z > .5) {
    over(o, INK, fill(abs(r - l) - 1.1*H, G)*.8);
    return o;
  }
  if (a < to && k > 0.) cut(o, r - l - .08, .06*sat((to - a)*r/1.1), 1.);
  float m = fract((y - 1.9)/1.5)*1.5, dash = min(abs(m - .45) - .45, abs(m - 1.2) - .1),
      d = max(max(abs(q.x) - .035, dash), max(1.9 - y, y - r + .7));
  ringed(o, INK, d, 2.);
  put(o, vL, d);
  vec2 h = vec2(q.x, y - r);
  d = max(abs(h.x) - .8, abs(h.y) - .2);
  ringed(o, INK, d, 3.);
  put(o, h.y < 0. ? vL : vS, d);
  over(o, INK, stroke(abs(h.x) - .27, G, 1.6)*fill(d, G));
  put(o, GLASS, max(d + .05, abs(h.y + .07) - .03));
  if (k > 0. && k < 1.) {
    vec2 t = vec2(abs(q.x), y) - (r - .1)*vec2(sin(to), cos(to));
    d = star(spin(t, uClock*5.), 4., .55, .1);
    ringed(o, INK, d, 3.);
    put(o, GLASS, d);
  }
  return o;
}

vec4 skate(vec2 q) {
  float L = vP.x, y = q.y/L;
  vec4 o = vec4(0.);
  if (y < -.02 || y > vP.y + .02) return o;
  float t = clamp(y, .002, .998), w = vP.w*2.3*pow(t, .62)*(1. - t);
  float v = t*6. + q.x*.55/vP.w*.3, i = floor(v),
      d = max(max(abs(q.x) - w, (abs(v - i - .5) - .5)*L/6. + .03), y*L - vP.y*L)
      + vP.z*(.14 + .24*h1(vec2(i, 3.)));
  ringed(o, INK, d, 3.4);
  ringed(o, vL, d, 1.8);
  put(o, q.x > 0. ? LILAC : GLASS, d);
  return o;
}

void main() {
  if (outside(vW.xz) > .04) discard;
  paper(vQ);
  H = uView.w*.5*G;
  vec4 o;
  switch (vK) {
    case 0:
      o = cracked(vQ);
      break;
    case 1:
      o = clock(vQ);
      break;
    case 2:
      o = circle(vQ);
      break;
    case 3:
      o = skate(vQ);
      break;
    default:
      o = feet(vQ);
  }
  if (o.a < .004) discard;
  oCol = o;
}

