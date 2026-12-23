// What only items show: flames, jets, the keys and the shadow of a piano, a sip.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;
layout(location = 0) in vec2 vQ;
layout(location = 1) flat in vec4 vP;
layout(location = 2) flat in vec2 vHow;
const vec3 ORANGE = vec3(1., .5882, .1647), PALE = vec3(1., .9412, .6588),
    NIGHT = vec3(.1647, .102, .2824), WINE = vec3(.6392, .149, .2902),
    CREAM = vec3(1., .9569, .8784), ASH = vec3(.7176, .6235, .7765),
    EBONY = vec3(.298, .2275, .4);
const vec2 CASE[12] = vec2[](vec2(-.42, .46),
    vec2(-.42, -.28), vec2(-.39, -.39), vec2(-.3, -.45), vec2(-.18, -.45), vec2(-.08, -.38),
    vec2(-.02, -.24), vec2(.1, -.12), vec2(.27, -.07), vec2(.38, 0.), vec2(.42, .1),
    vec2(.42, .46));

vec4 fire(vec2 p) {
  vec4 o = vec4(0.);
  float t = uClock, k = max(vP.x, 1.), s = vP.y, d = 9., e = 9.;
  for (int i = 0; i < 3; i++) {
    float f = float(i), H = (i == 0 ? 1.02 : i == 1
        ? .66 : .54)*k*(.88 + .12*sin(t*(8.3 + 2.1*f) + s*7. + f*2.)),
        x0 = i == 0 ? 0. : i == 1 ? -.21 : .22, u = clamp(p.y/H, 0., 1.);
    float bend = u*(.15*sin(t*7.3 + s*5. + f*2.1 - p.y*4.5)
        + .06*sin(t*15.7 + s*3. - p.y*9.) + vP.z*u),
        w = (i == 0 ? .235 : .155)*pow(1. - u, .8)*(1. - .55*exp(-9.*u)),
        x = abs(p.x - x0*(1. - .5*u) - bend);
    d = min(d, max(x - w, max(p.y - H, -p.y)));
    e = min(e, max(x - w*.5, max(p.y - H*.62, .05 - p.y)));
  }
  rim(o, INK, d, 2.3);
  lay(o, ORANGE, d);
  lay(o, PALE, max(e, d));
  return o;
}

float tongue(float x, float y, float h, float w) {
  float u = clamp(y/h, 0., 1.);
  return max(x - w*(.34 + 1.9*u)*pow(1. - u, 1.15), max(y - h, -y));
}

vec4 jet(vec2 p) {
  vec4 o = vec4(0.);
  float t = uClock, k = vP.x, s = vP.y, y = p.y,
      side = p.x + y*(.1*sin(t*31. + s - y*7.) + .05*sin(t*57. + s*3. - y*13.)),
      d = tongue(abs(side), y, k, .2*k), e;
  for (int i = 0; i < 2; i++) {
    float f = i == 0 ? 1. : -1., v = fract(t*5. + s*.3 + .5*float(i)), c = k*(.22 + .55*v);
    d = min(d, tongue(abs(side - f*.13*k*(1. - .5*v) - f*.35*(y - c)),
        y - c, k*.3*(1. - v), .05*k));
  }
  e = tongue(abs(side), y, k*.66, .11*k);
  rim(o, INK, d, 2.3);
  lay(o, ORANGE, d);
  lay(o, PALE, max(e, d));
  return o;
}

float keys(vec2 p) {
  float d = 9., s = 1.;
  for (int i = 0, j = 11; i < 12; j = i, i++) {
    vec2 e = CASE[j] - CASE[i], w = p - CASE[i], b = w - e*sat(dot(w, e)/dot(e, e));
    d = min(d, dot(b, b));
    bvec3 q = bvec3(p.y >= CASE[i].y, p.y < CASE[j].y, e.x*w.y > e.y*w.x);
    if (all(q) || all(not(q))) s = -s;
  }
  return s*sqrt(d);
}

vec4 shadow(vec2 p) {
  vec4 o = vec4(0.);
  float k = vP.x, far = 1. - k, l = p.x*.8 + p.y*.6, d = keys(p*(1. - .22*far)) - .02,
      torn = .16*far*(vn(vec2(l*16., (p.y*.8 - p.x*.6)*2.5 + vP.y)) - .35);
  float a = bars(l*15., .3 + .75*k*k, max(15.*grad(l), 1e-4));
  d += torn;
  over(o, NIGHT, fill(d, near(d))*max(a, sat(k*3. - 2.))*(.8 + .2*k));
  rim(o, INK, max(d, -d - .012), 1.1*k);
  return o;
}

vec4 ivory(vec2 p) {
  vec4 o = vec4(0.);
  float c = cos(vP.x), s = sin(vP.x), a = .2*abs(c), h = a + .14*abs(s),
      y = c*s < 0. ? -p.y : p.y, d = length(max(vec2(abs(p.x) - .96, abs(y) - h + .04), 0.))
      - .04;
  bool ebony = vP.y > .5;
  rim(o, INK, d, 2.);
  lay(o, ebony ? EBONY : c > 0. ? CREAM : ASH, d);
  lay(o, ebony ? INK : ASH, max(d, 2.*a - h - y));
  return o;
}

vec4 sip(vec2 p) {
  vec4 o = vec4(0.);
  float L = vHow.y, u = p.x/L, y = p.y - .22*L*u*(1. - u), a = vP.x*L, b = vP.y*L, x = p.x,
      t = sat((x - a)/max(b - a, 1e-3)), w = vP.z*(.35 + .65*t),
      d = length(vec2(max(max(a - x, x - b), 0.), y)) - w;
  rim(o, INK, d, 1.7);
  lay(o, CREAM, d);
  over(o, WINE, fill(d, near(d))*bars(x/.34 - y/.2 - vP.w, .5, near(x/.34 - y/.2)));
  return o;
}

void main() {
  paper(vQ);
  int kind = int(vHow.x + .5);
  vec4 o = kind == 0 ? fire(vQ) : kind == 4 ? jet(vQ) : kind == 1 ? shadow(vQ) : kind == 3
      ? ivory(vQ) : sip(vQ);
  if (o.a < .004) discard;
  oCol = o;
}

