// Laika's arcs, paw, flames, bolts, leash, collar and burnt seams.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;
layout(location = 0) in vec2 vQ;
layout(location = 1) in vec3 vW;
layout(location = 2) flat in vec4 vP;
layout(location = 3) flat in vec4 vR;
layout(location = 4) flat in vec3 vD;
layout(location = 5) flat in vec3 vE;
layout(location = 6) flat in float vL;
layout(location = 7) flat in int vK;
const vec3 BALL = vec3(.902, .9333, .3451), OLIVE = vec3(.5961, .6431, .1725),
    BURNT = vec3(.2941, .1961, .3882);

#include "paw.glsl"

void sided(inout vec4 o, float d, float w, float loud) {
  if (loud > .01) {
    ringed(o, INK, d, w + 5.2*loud);
    ringed(o, PAPER, d, w + 3.8*loud);
  }
  ringed(o, vD, d, w);
  ringed(o, vD.b > vD.r ? vec3(.043, .12, .37) : vec3(.3, .03, .17), d, w*.5);
}

vec4 arc(vec2 q) {
  float R = vP.x, A = vP.y, torn = vP.w;
  vec2 p = vec2(q.x + R, q.y);
  vec4 o = vec4(0.);
  float l = length(p), u = atan(p.y, p.x)/A,
      th = vP.z*pow(sat(1. - u*u), .55)*(1. - .5*torn),
      d = max(max(l - R, R - th - l), (abs(u) - 1.)*A*l);
  if (torn > 0.)
    d = max(d, (torn*.62 - .5 + abs(fract((u*.5 + .5)*vR.x) - .5))*2.*A*l/vR.x);
  sided(o, d, vR.y, vR.z);
  put(o, BALL, d);
  put(o, OLIVE, max(d, l - R + th*.62));
  put(o, PAPER, max(d, R - th*.3 - l));
  return o;
}

vec4 pads(vec2 q) {
  vec4 o = vec4(0.);
  float r = vP.x, d = paw(q/r)*r;
  if (d > 5.*G) return o;
  if (vP.z > 0.) {
    float h = (vW.x*.8 - vW.z*.6)*4.6;
    put(o, BURNT, max((abs(fract(h) - .5) - .5*vP.z)/4.6, d));
    over(o, vD, stroke(d + 1.2*G, G, 2.*vR.x));
    return o;
  }
  float b = min(vR.x, 1.);
  over(o, INK, stroke(d, G, 4.4*vR.x)*b);
  over(o, vD, stroke(d + 1.4*G, G, 2.2*vR.x)*b);
  if (vP.y > 0.) put(o, vD, d + .3*r*(1. - vP.y));
  return o;
}

float tongue(vec2 q, float L, float W, float lean, float t) {
  float y = q.x/L, x = q.y - lean*y*y - W*.45*sin(t - y*4.)*sat(y*1.5);
  return max(abs(x) - W*pow(sat(1. - y), .85)*(.3 + .7*smoothstep(-.12, .28, y)),
      max(-q.x - .06*W, q.x - L*.97));
}

vec4 flame(vec2 q) {
  float W = vP.x, y = q.x/vL, t = uClock*vP.y + vR.x,
      lick = W*(.75*sin(t - y*3.2) + .35*sin(t*1.7 + vR.x*2.3 - y*7.))*y*y,
      side = fract(vR.x*.37) > .5 ? 1. : -1., d, in_;
  vec4 o = vec4(0.);
  if (vP.w > .5) {
    q.y *= side;
    float a = .85 + .15*sin(t*1.1), b = .8 + .2*sin(t*.9 + 2.);
    d = min(tongue(q, vL, W*.6, W*.55, t), min(
        tongue(q + vec2(0., W*.62), vL*.62*a, W*.46, -W*.5, t + 1.7),
        tongue(q - vec2(0., W*.66), vL*.46*b, W*.4, W*.45, t + 3.1)));
    in_ = min(tongue(q, vL*.62*vP.z, W*.34, W*.3, t),
        tongue(q + vec2(0., W*.55), vL*.34*vP.z, W*.22, -W*.2, t + 1.7));
  } else {
    float w = W*sqrt(sat((y + .05)*6.))*pow(sat(1. - y), .8),
        y2 = q.x/(vL*(.6 + .1*sin(t*1.3)));
    d = min(abs(q.y - lick) - w, abs(q.y - side*W*.62 - lick*.8)
        - .52*W*sqrt(sat((y2 + .05)*6.))*pow(sat(1. - y2), .8));
    d = max(d, max(-q.x - .05*vL, q.x - vL));
    in_ = abs(q.y - lick*.7) - w*.62*vP.z + .16*W + y*W*.5;
  }
  sided(o, d, vR.y, 0.);
  put(o, BALL, d);
  if (vP.w < .5) put(o, OLIVE, max(d, (q.y - lick)*side + W*.45*(1. - y)));
  put(o, PAPER, max(d, in_));
  return o;
}

float jagged(vec2 q, float n, float W, float stray, float seed) {
  float x = q.x/vL*n, i = clamp(floor(x), 0., n - 1.), f = sat(x - i),
      s = mod(i, 2.) < .5 ? 1. : -1.;
  float a = i < .5 ? 0. : -s*stray*(.55 + .45*h1(vec2(i, seed))),
      b = i > n - 1.5 ? 0. : s*stray*(.55 + .45*h1(vec2(i + 1., seed))), m = (b - a)*n/vL,
      w = W*(1.15 - q.x/vL)*(1.25 - .55*f);
  return max((abs(q.y - mix(a, b, f)) - w*sqrt(1. + m*m))/sqrt(1. + m*m),
      max(-q.x, q.x - vL));
}

vec4 bolt(vec2 q) {
  float k = vP.y, n = max(3., floor(vL*1.1 + .5)),
      d = jagged(q, n, vP.x*(1. - .55*k), vP.z, vR.x + 1.);
  vec4 o = vec4(0.);
  float x = q.x/vL*n;
  if (k > .35) d = max(d, ((k - .35)/.65*.66 - .5 + abs(fract(x) - .5))*vL/n);
  sided(o, d, vR.y, 0.);
  put(o, BALL, d);
  put(o, PAPER, d + vP.x*.42*(1. - k));
  return o;
}

vec4 leash(vec2 q) {
  float L = vL*vP.z, y = q.x/L, x = q.y - vP.y*4.*y*(1. - y), s = q.x + x*.9,
      d = max(abs(x) - vP.x, max(-q.x, q.x - L)),
      e = abs(length(vec2(q.x - L - vP.w*.6, q.y)) - vP.w) - vP.x*.8;
  vec4 o = vec4(0.);
  sided(o, min(d, e), vR.x, 0.);
  put(o, BALL, d);
  put(o, vE, max(d, (abs(fract(s*2.4) - .5) - .2)/2.4));
  put(o, OLIVE, max(d, -x - vP.x*.45));
  put(o, vec3(.9137, .9294, .9569), e);
  put(o, vec3(.451, .4863, .651), max(e, q.x - L - vP.w*.6));
  return o;
}

vec4 collar(vec2 q) {
  float l = length(q), a = atan(q.y, q.x), n = 7., d = abs(l - vP.x) - vP.y,
      s = a*vP.x + (l - vP.x)*.9;
  vec4 o = vec4(0.);
  if (vP.z > 0.) d = max(d, (vP.z*.62 - .5 + abs(fract(a/TAU*n) - .5))*TAU*vP.x/n);
  sided(o, d, vR.x, 0.);
  put(o, BALL, d);
  put(o, vE, max(d, (abs(fract(s*2.4) - .5) - .2)/2.4));
  return o;
}

vec4 seam(vec2 q) {
  float s = q.x + vP.w, W = vP.x*sqrt(sat(min(q.x + .15, vL - q.x + .15)/.7)),
      hot = mix(vP.y, vP.z, sat(q.x/vL)), x = q.y - (zig(s*1.3 + vR.x) - .5)*W*.7,
      w = W*(.5 + .55*zig(s*2.7 + vR.x*3. + 9.)),
      d = max(abs(x)*.9 - w, max(-q.x - .15, q.x - vL - .15));
  vec4 o = vec4(0.);
  put(o, BURNT, d);
  float h = max(d + .03, abs(x)*.9 - w*.62*hot + .05);
  if (hot > .02) {
    ringed(o, INK, h, 1.4);
    put(o, vD, h);
    put(o, BALL, h + .05);
    put(o, PAPER, h + .13);
  }
  return o;
}

void main() {
  if (vW.y < .3 && outside(vW.xz) > .04) discard;
  paper(vQ);
  vec4 o;
  switch (vK) {
    case 0:
      o = arc(vQ);
      break;
    case 1:
      o = pads(vQ);
      break;
    case 2:
      o = flame(vQ);
      break;
    case 3:
      o = bolt(vQ);
      break;
    case 4:
      o = leash(vQ);
      break;
    case 6:
      o = collar(vQ);
      break;
    default:
      o = seam(vQ);
  }
  if (o.a < .004) discard;
  oCol = o;
}

