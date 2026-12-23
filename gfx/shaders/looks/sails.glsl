// The great flags and the boards of the stands.
// PENLESS PLAIN
// Numbers: 0 uBow, 1 uBeat, 2 uShake, 3 uLamps, 4 uBeatF.
//// both heads
#define uBow NUMBER(0)

vec3 flagWave(float u, float v, float t, vec4 o) {
  float L = u/3.5, k = 1.75, w = 4.3 + 1.1*o.z, ph = u*k - t*w + o.y*TAU,
      ph2 = u*3.1 - t*w*1.37 + v*1.5 + o.z*TAU, A = .4*L*(1.3 - .3*L), B = .11*L;
  return vec3(A*sin(ph) + B*sin(ph2), A*k*cos(ph) + B*3.1*cos(ph2), ph2);
}

vec3 greatWave(float u, float v, float t, vec4 o, float us) {
  float k1 = 1.15, k2 = .8, a1 = u*k1 + v*.5 - t*1.7 + o.x*TAU,
      a2 = v*k2*1.6 - u*.45 + t*1.25 + o.y*TAU, a3 = u*2.3 - v*1.4 + t*2.3 + o.z*TAU,
      A = .2 + .26*us;
  return vec3(A*sin(a1) + A*.7*sin(a2) + A*.32*sin(a3)*(1. + us) + us*.25*sin(t*9. + u*.8),
      A*k1*cos(a1) - A*.7*.45*cos(a2) + A*.32*2.3*cos(a3),
      A*.5*cos(a1) + A*.7*k2*1.6*cos(a2) - A*.32*1.4*cos(a3));
}

vec2 longWave(float u, float v, float t, vec4 o) {
  float a1 = v*1.5 - t*2.1 + o.x*TAU, a2 = u*2.6 + v*.7 - t*1.3 + o.y*TAU, L = v/5.25;
  return vec2(L*(.12 + .13*sin(a1) + .09*sin(a2)), L*(.55*cos(a2) - .35*cos(a1)));
}

#define uShake NUMBER(2)
//// vertex head
#include "bow.glsl"

#define uBeat NUMBER(1).x
layout(location = 11) out float vFold;
layout(location = 12) flat out vec4 vWhich;

float sunk(float y, float z) {
  return y > 2.3 ? 2.3 + (y - 2.3)*(1. - bowed(z)*.76) : y;
}

//// move
// PENLESS: without contour lines.
{
  int kind = int(aM.x + .5);
  float u = aX.z, v = aX.w, L = aM.w/255., t = uBeat;
  vec4 o = h4(vec2(aM.y + float(kind)*300., 31.));
  vFold = 1.;
  vWhich = vec4(aM.y, aX.x, o.x, o.y);
  vX.y = 9.;
  if (kind == 0) {
    vec3 at = vec3(p.x, sunk(p.y - v, p.z) + v, p.z);
    float a = -.3 + .3*sin(t*.21 + p.x*.05) + .13*sin(t*.63 + o.x*TAU), c = cos(a),
        s_ = sin(a);
    vec3 W = flagWave(u, v, t, o);
    float side = W.x, slope = W.y, ph2 = W.z;
    p = at + vec3(c, 0., s_)*u*(1. - .06*L) + vec3(-s_, 0., c)*side;
    p.y += -.3*L*L*(1. + .35*sin(t*1.1 + o.x*TAU)) + .06*L*sin(ph2 + 1.);
    n = normalize(vec3(-s_, 0., c) - vec3(c, 0., s_)*slope);
  } else if (kind == 1) {
    float s_ = L*(.05*sin(t*1.7 + p.x*.6 + p.z*.5) + .025*sin(t*3.1 + o.x*TAU));
    p += n*(s_ + .03*L);
    p.y = sunk(p.y, p.z) + .3*s_;
  } else if (kind == 2) {
    float d = greatWave(u, v, t, o, vQ.x*uBow.x < 0. ? uShake.x : uShake.y).x;
    p.y = sunk(p.y, p.z);
    p += n*d*L*(1. - .5*bowed(p.z));
  } else if (kind == 3) {
    p.y -= 500.;
    float z = sign(p.z)*(abs(p.z) > 29.3 ? 38.2 : 20.4);
    p.y = sunk(p.y, z);
    p += n*max(longWave(u, v, t, o).x, 0.);
  } else if (kind != 6) {
    float a = t*(1.1 + .3*o.x) + o.y*TAU, d = L*(.3*sin(a) + .1*sin(a*2.3 + u*5.)),
        f = kind == 4 ? v*.2*sin(t*(4. + o.z) - u*22.) : 0.;
    vec3 S = normalize(vec3(n.x, 0., n.z) + vec3(0., 1e-4, 0.));
    if (kind == 7) S = vec3(sin(o.x*TAU), 0., cos(o.x*TAU))*.3;
    if (kind == 5) {
      p += g*v*max(.075, 1.3*distance(p, uCam.xyz)/uView.z);
      if (abs(n.y) > .5) S = g;
    }
    p.y = sunk(p.y, p.z);
    p += S*(d + f);
    p.y += abs(d)*.12;
    vFold = .4 + .6*sin(t*(4. + o.z) - u*22. + 1.);
  } else p.y = sunk(p.y, p.z);
}
//// head
#define uLamps NUMBER(3).x
#define uBeatF NUMBER(4).x
layout(location = 11) in float vFold;
layout(location = 12) flat in vec4 vWhich;
const vec3 DYE[18] = vec3[](vec3(.4353, .5961, .7529),
    vec3(.2706, .3882, .6235), vec3(.2824, .4, .5922), vec3(.1922, .2784, .5137),
    vec3(.7765, .8314, .8784), vec3(.5176, .5804, .7608), vec3(.7608, .4902, .4588),
    vec3(.5451, .2706, .4157), vec3(.5529, .302, .3686), vec3(.3686, .1608, .3137),
    vec3(.902, .8039, .7373), vec3(.6667, .4941, .6118), vec3(.8392, .6706, .3216),
    vec3(.5647, .3529, .3686), vec3(.4275, .3451, .5608), vec3(.2627, .1961, .4314),
    vec3(.9098, .8549, .7373), vec3(.6392, .5725, .7294));
//// detail
{
  int who = vQ.x*uBow.x < -6. ? 0 : vQ.x*uBow.x > 6. ? 1 : 2;
  float u = vX.z, v = vX.w, g = max(grad(u), grad(v)), no = vWhich.x;
  s.line = 0.;
  s.shine = 0.;
  s.soft = .25;
  int D = who*6;
  vec3 a = DYE[D], a1 = DYE[D + 1], b = DYE[D + 2], b1 = DYE[D + 3], c = DYE[D + 4],
      c1 = DYE[D + 5];
  bool cloth = m < 5;
  float hem = 9.;
  if (m == 0) {
    int k = int(mod(no*5., 4.));
    hem = min(min(.7 - .16*u/3.5 - abs(v), 3.5 - .85*(1. - abs(v)/.54)*step(2.5, u) - u),
        9.);
    if (k == 0) {
      float x = bars(v/.42 + .5, .5);
      a = mix(a, c, x);
      a1 = mix(a1, c1, x);
    } else if (k == 1) {
      float x = fill(u - 1.15, g);
      a = mix(b, a, 1. - x);
      a1 = mix(b1, a1, 1. - x);
      float d = max(length(vec2(u - .58, v)) - .36, .32 - length(vec2(u - .74, v - .06)));
      a = mix(a, c, fill(d, g));
      a1 = mix(a1, c1, fill(d, g));
    } else if (k == 2) {
      float x = fill(abs(v) - .16, g);
      a = mix(a, c, x);
      a1 = mix(a1, c1, x);
    } else {
      float x = fill(v, g);
      a = mix(a, b, x);
      a1 = mix(a1, b1, x);
      float d = starf(vec2(v, u - .7), 5., .4, .42);
      a = mix(a, c, fill(d, g));
      a1 = mix(a1, c1, fill(d, g));
    }
  } else if (m == 1) {
    float drop = .3 + .86*(1. - u*u);
    hem = (1. - v)*drop;
    float f = bars(atan(u*1.25, .35 + v*drop)*3.2 + .25, .5);
    if (mod(no, 2.) > .5) {
      a = c;
      a1 = c1;
      b = DYE[D];
    }
    float trim_ = fill(hem - .14, g*1.2);
    a = mix(a, trim_ > 0. && mod(no, 2.) < .5 ? c : b, trim_);
    a1 = mix(a1, mod(no, 2.) < .5 ? c1 : DYE[D + 1], trim_);
    vec3 k = mix(a, a1, .45*f*(1. - trim_));
    a = k;
    s.line = max(s.line, .45*pen(hem - .14, .8));
    hem = min(hem, (1. - abs(u))*1.4 + .02);
  } else if (m == 2) {
    vec2 q = vec2(u, v)*(vQ.z*uBow.x > 0. && uBow.y > .5 ? -1. : 1.), h = vec2(5.15, 2.98);
    hem = min(h.x - abs(q.x), h.y - abs(q.y));
    float band = fill(hem - .42, g), in_ = fill(abs(hem - .56) - .055, g);
    a = mix(a, b, band);
    a1 = mix(a1, b1, band);
    a = mix(a, c, in_);
    a1 = mix(a1, c1, in_);
    {
      float d = who == 0 ? max(length(q) - 1.75, 1.5 - length(q - vec2(.72, .3)))
          : max(length(q) - 1.7, 0.);
      vec3 l = c, l1 = c1;
      a = mix(a, l, fill(d, g));
      a1 = mix(a1, l1, fill(d, g));
      s.line = max(s.line, .8*stroke(d, g, 1.));
      if (who != 0) {
        for (int i = 0; i < 4; i++) {
          vec2 e = vec2[](vec2(-.6, .55), vec2(.62, .85),
              vec2(.45, -.65), vec2(-.55, -.75))[i];
          float r = float[](.42, .26, .5, .22)[i], x = length(q - e) - r;
          a = mix(a, b, fill(x, g));
          a1 = mix(a1, b1, fill(x, g));
        }
      }
      for (int i = 0; i < 6; i++) {
        vec2 e = vec2[](vec2(-3.6, .9), vec2(-2.7, -1.2),
            vec2(3.3, 1.2), vec2(2.7, -.9), vec2(4., -.6), vec2(-4.1, -.5))[i];
        float x = starf(q - e, 5., .42, .42);
        a = mix(a, c, fill(x, g));
        a1 = mix(a1, c1, fill(x, g));
      }
    }
  } else if (m == 3) {
    hem = min((1. - abs(u))*1., 9.);
    float end = 4.7 + .55*(1. - abs(u)) - v;
    hem = min(hem, end);
    float t = fill(hem - .13, g);
    a = mix(a, c, t);
    a1 = mix(a1, c1, t);
    vec2 q = vec2(u, v - 1.15);
    float d = max(length(q) - .62, .56 - length(q - vec2(.22, -.12)));
    a = mix(a, c, fill(d, g));
    a1 = mix(a1, c1, fill(d, g));
    float x = fill(abs(v - 2.75) - .16, g) + fill(abs(v - 3.35) - .16, g)
        + fill(abs(v - 3.95) - .16, g);
    a = mix(a, b, x*(1. - t));
    a1 = mix(a1, b1, x*(1. - t));
  } else if (m == 4) {
    int k = int(mod(vWhich.y, 3.));
    a = k == 0 ? a : k == 1 ? c : b;
    a1 = k == 0 ? a1 : k == 1 ? c1 : b1;
  }
  if (cloth) {
    s.lit = a;
    s.shade = a1;
    s.line = max(s.line, .9*fill(hem - s.px*1.1*uView.w, s.px));
    float fo = vFold, us = who == 0 ? uShake.x : uShake.y;
    vec4 o = h4(vec2(vWhich.x + float(m)*300., 31.));
    if (m == 0) fo = flagWave(u, v, uBeatF, o).y*.9 + .35;
    else if (m == 2) {
      vec3 W = greatWave(u, v, uBeatF, o, us);
      fo = .3 + W.y*.95*sign(vQ.z) + W.z*.5;
    }
    else if (m == 3) fo = .32 + longWave(u, v, uBeatF, o).y;
    float fold = fill(fo, grad(fo));
    s.lit = mix(s.lit, mix(s.lit, s.shade, .62), fold);
    if (!gNight) s.N = normalize(uSun.xyz);
    else {
      s.N = normalize(vec3(s.N.x, .9, s.N.z));
      s.lift = .28;
      s.shade = mix(s.shade, s.shade*.8, fold);
    }
  }
  if (m == 6) metal(s, 1.);
  if (m == 7) {
    float on = step(vWhich.z*.7 + .15*fract(vWhich.y*.618), uLamps - .02);
    s.lit = mix(vec3(.9137, .8392, .6902), vec3(1., .8353, .4784), on);
    s.shade = vec3(.6353, .5294, .651);
    if (gNight) s.glow = on;
  }
}
