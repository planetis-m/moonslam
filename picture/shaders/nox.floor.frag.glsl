// Nox's night, jaws and slits on the ground, the claws and the mark's eye.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;
layout(location = 0) in vec2 vQ;
layout(location = 1) in vec3 vW;
layout(location = 2) flat in vec4 vP;
layout(location = 3) flat in vec4 vX;
layout(location = 4) flat in vec4 vY;
layout(location = 5) flat in vec3 vL;
layout(location = 6) flat in vec3 vS;

#include "nightsky.glsl"

const vec3 LIT = vec3(.2902, .2196, .7059), SHADE = vec3(.1451, .0941, .4314),
    EDGE = vec3(.6157, .549, .9647), DEEP = vec3(.0471, .0235, .149),
    CLOUD = vec3(.1098, .0667, .349), BRIGHT = vec3(.2078, .1451, .6039);

float almond(vec2 p, float a, float h) {
  h = max(h, a*.01);
  float R = (a*a + h*h)/(2.*h);
  return length(vec2(p.x, abs(p.y) + R - h)) - R;
}

vec3 window(vec3 w, float left) {
  float px = w.z, m = milk(w.xy), gm = grad(m), much = sat((m - .3)*1.7)*left;
  const vec3 STARS = vec3(.95, .92, 1.), DUST = vec3(.46, .37, .92);
  vec3 o = mix(mix(DEEP, CLOUD, fill(.57 - m, gm)), BRIGHT, fill(.82 - m, gm));
  if (much > 0.)
    o = mix(o, DUST, max(grain(w.xy, .31, 5., much*.75, px),
        grain(w.xy + 7.3, .17, 11., much, px)));
  o = mix(o, STARS, max(stars(w.xy, .8, .7*left, 3., .025, .085, px)*.8,
      sparks(w.xy, 2.3, .66*left, 71., .24, .66, px)));
  return mix(o, STARS, falling(w.xy, 7., px)*step(.5, left));
}

void feather(inout vec4 c, vec2 p, float L, float W, float dip, vec4 o) {
  float t = -p.y/L;
  if (t > 1. || p.y > 6.*uView.w*G) return;
  p.x -= (o.w - .5)*1.6*W*t*t;
  float u = clamp(t, .002, .998), w = W*2.75*pow(u, 1.15)*sqrt(1. - u),
      k = w*(1.15/u - .5/(1. - u))/L, x = abs(p.x), side = p.x < 0. ? 0. : 1.,
      d = p.y > 0. ? length(p) : (x - w)/sqrt(1. + k*k);
  float nick = .5 + .3*fract(o.z*7.3 + side*.47);
  d = max(d, (.02*sat(x/max(w, 1e-4)*1.8 - .8) - abs(t - nick - .12*x/W))*L*.8);
  ringed(c, INK, d, 2.6);
  if (d > G) return;
  bool lit = side > .5;
  put(c, lit ? LIT : SHADE, d);
  over(c, lit ? EDGE : LIT, engrave(-p.y*.8 - x*.6,
      G, lit ? .2 : .26, uPrint.x*1.25)*fill(d, G));
  float e = -p.y - dip*L*(1. - .5*x/W), ink_ = 1.2*uView.w*.5*G;
  put(c, vL, max(d, abs(e - .07*L) - .014*L));
  put(c, INK, max(d, e - ink_));
  put(c, lit ? vL : vS, max(d, e));
  if (lit) put(c, PAPER, max(max(d, e + .05*L), abs(d + .11*W) - .03*W));
  put(c, mix(EDGE, INK, fill(e, G)), max(x - .028*W*(1.4 - t), d));
}

void cloak(inout vec4 c, vec2 q, float l, float R, float n, float lead, float long_,
    float wide, float dip, float sway) {
  float s = TAU/n, u = R*s;
  if (u < 4.*G || l > R + (lead + .1)*u + 3.*G || l < R - long_*1.25*u) return;
  float j = floor(atan(q.x, q.y)/s);
  for (int i = -1; i <= 2; i++) {
    float f = j + float(i), id = mod(f + n, n);
    vec4 o = h4(vec2(id + 3., n));
    float b = (f + .5)*s;
    vec2 e = vec2(sin(b), cos(b)), v = vec2(q.x*e.y - q.y*e.x,
        dot(q, e) - R - lead*u*(.55 + .45*o.y));
    float L = u*long_*(.86 + .34*o.x), t = v.y/L;
    v.x += sway*u*sin(uClock*1.5 + id*1.9)*t*t;
    feather(c, v, L, u*wide, dip, o);
  }
}

void jaws(inout vec4 c, vec2 q, float l, float R, float n, float tip, float thin, float dip,
    float turn, float bend) {
  float s = TAU/n, u = R*s, a = atan(q.x, q.y);
  if (l > R + 4.*G) return;
  float j = floor(a/s - turn);
  for (int i = -1; i <= 2; i++) {
    float f = j + float(i), id = mod(f + n*4., n);
    vec4 o = h4(vec2(id + 9., n));
    float b = (f + .5 + turn)*s;
    vec2 e = vec2(sin(b), cos(b));
    float at = min(tip*(1. + .22*(o.y - .5)), R*.86), L = R - at;
    vec2 v = vec2(q.x*e.y - q.y*e.x, at - dot(q, e));
    float t = clamp(-v.y/L, 0., 1.);
    v.x += bend*u*t*(1. - t);
    feather(c, v, L, u*.6*(1. - thin), dip, o);
  }
}

void eye(inout vec4 c, vec2 p, float A, float open, float pupil, vec2 look, float s,
    float px, vec3 light, vec3 shade) {
  if (open < .02) return;
  float d = almond(p, A, A*.6*open), in_ = fill(d + .03*A, px), R = A*.56;
  vec2 g = p - look*A;
  float rho = length(g), a = atan(g.y, g.x);
  over(c, INK, fill(d - .085*A, px));
  over(c, light, fill(d - .05*A, px));
  over(c, DEEP, fill(d, px));
  over(c, shade, fill(rho - R, px)*in_);
  over(c, light, max(bars(a*7.64, .46, px/max(rho, px)*7.64)*fill(rho - R*.94,
      px)*fill(R*.4 + R*.1*sin(a*24.) - rho, px), fill(abs(rho - R*.95) - R*.045, px))*in_);
  float pu = almond(g.yx, R*.9, R*mix(.035, .6, pupil));
  over(c, mix(light, PAPER, .6), fill(pu - .03*A, px)*in_);
  over(c, DEEP, fill(pu, px)*in_);
  vec2 m = vec2(g.x*s, g.y) - vec2(-.24, .22)*A;
  over(c, PAPER, fill(max(length(m) - .115*A, .098*A - length(m - vec2(.045, -.04)*A)),
      px)*in_);
}

vec4 night(vec2 q) {
  float R = vP.x, In = vP.y, l = length(q);
  vec4 c = vec4(0.);
  const float N = 40.;
  if (vP.w < .5 && l < R + G && l > In - G) {
    vec3 w = skyAt(vW);
    c = vec4(window(w, vP.z), 1.);
    if (vX.z > 0.) {
      vec2 p = w.xy - vX.xy;
      float s = p.x < 0. ? -1. : 1.;
      p = spin(vec2(abs(p.x) - vY.z*2.3, p.y), .22);
      if (abs(p.x) < vY.z*1.2 && abs(p.y) < vY.z)
        eye(c, p, vY.z, vX.z, vY.x, vec2(vY.y, -.06), s, w.z, vec3(.46, .37, .92),
            vec3(.23, .16, .58));
    }
    c *= fill(l - R, G)*fill(In - l, G);
  }
  if (vP.w < .5 && In > .2) {
    float u = In*TAU/N;
    if (l < In + u*2.1 && l > In*.4)
      jaws(c, q, l, In + u*2., N, In - u*.9, 0., .34, .5, .8);
  }
  cloak(c, q, l, R, N, 1.7, 2.5, .66, .36, 0.);
  return c;
}

vec4 maw(vec2 q) {
  float r = vP.x, l = length(q);
  vec4 c = vec4(0.);
  float torn = vP.z;
  if (l > r*(1. + .3*torn) + 4.*G) return c;
  jaws(c, q, l, r*(1. + .3*torn), vP.w, r*(1. - vP.y) + r*.95*torn, torn*torn*torn, .34,
      .55*(1. - vP.y) - .5*torn, 1.5*(1. - torn));
  return c;
}

vec4 slit(vec2 q) {
  float r = vP.x, d = almond(q.yx, r*.8, r*mix(.012, .42, vP.y));
  vec4 c = vec4(0.);
  ringed(c, INK, d - .075, 2.2);
  put(c, vL, d - .075);
  put(c, INK, d - .012);
  if (d < G) over(c, window(skyAt(vW), 1.), fill(d, G));
  return c;
}

vec4 claws(vec2 q) {
  float r = vP.x, k = vP.y, l = length(q), a = atan(q.x, q.y)*vP.z;
  vec4 c = vec4(0.), hot = vec4(0.);
  const float A = .8727;
  for (int i = 0; i < 3; i++) {
    float f = float(i), K = sat((k - .09*f)/(1. - .09*f)),
        head = mix(-A*.55, A*(1. - .06*f), outq(K/.4)),
        tail = mix(-A, A*1.03, sm((K - .16)/.84)), span = max(head - tail, 1e-3),
        u = (a - tail)/span;
    float w = (.115 - .022*f)*vP.w*(1. - .45*K)*2.3*sat(u)*pow(sat(1. - u), .42),
        m = r - (.115 - .022*f)*vP.w - .36*f - .05*f*f,
        d = max(abs(l - m) - w, max(tail - a, a - head)*l);
    if (w < .004) continue;
    ringed(c, INK, d, 4.6);
    ringed(c, vL, d, 2.6);
    put(c, vS, d);
    put(hot, PAPER, max(d, (l - m) - w*.35));
  }
  over(c, hot.rgb/max(hot.a, 1e-3), hot.a);
  return c;
}

vec4 gaze(vec2 p) {
  float A = vP.x, cutd = -9.;
  if (vP.z > 0.) {
    const vec2 n = vec2(.48, .877);
    float e = dot(p, n), s = e < 0. ? -1. : 1.;
    cutd = (.04 + .22*vP.z)*A - abs(e);
    p -= s*(n*.22 + vec2(n.y, -n.x)*.3)*vP.z*A;
  }
  float w = A*(.13 - .09*vP.z), d = max(almond(p, A, A*.62*vP.y), cutd),
      l = max(d, -d - w*(1. - .55*abs(p.x)/A)), rho = length(p), a = atan(p.y, p.x);
  vec4 c = vec4(0.);
  ringed(c, INK, l, 2.6);
  put(c, vL, l);
  put(c, vS, max(l, p.y + .3*p.x));
  put(c, PAPER, max(max(d + w*.28, -d - w*.52), max(.12*A - p.y, p.x - .1*A)));
  float t = sat((rho - A*.34)/(A*.2)), ray =
      max(max(d + w*1.9, abs(rho - A*.44) - A*.1),
      abs(fract(a*3.1831) - .5)*rho*.314 - .04*A*t*(1. - vP.z));
  ringed(c, INK, ray, 1.5);
  put(c, vL, ray);
  return c;
}

void main() {
  int kind = int(vX.w + .5);
  if (kind < 3 && outside(vW.xz) > .04) discard;
  paper(vQ);
  vec4 c;
  switch (kind) {
    case 0:
      c = night(vQ);
      break;
    case 1:
      c = maw(vQ);
      break;
    case 2:
      c = slit(vQ);
      break;
    case 3:
      c = claws(vQ);
      break;
    default:
      c = gaze(vQ);
  }
  if (c.a < .004) discard;
  oCol = c;
}

