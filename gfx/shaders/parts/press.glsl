// The engraved look: day, night, lamps, shadows and bursts of light.
#include "light.glsl"
#include "ink.glsl"
#include "tones.glsl"

layout(set = 2, binding = 0) uniform sampler2D uSunDepth;
layout(set = 2, binding = 1) uniform sampler2D uLampDepth;
// A point of a surface, before it is lit.
struct Surf {
  vec3 P, N, V, L;  // place, normal, ways to the eye and to the light
  float px;  // metres a pixel
  vec3 lit, shade;  // its colour in light and out of it
  float h, dh;  // what the engraving counts, and its change a pixel
  float tone, dark;  // more ink where the light falls, and where it doesn't
  float line, soft;  // how much pen ink lies here, and how pale that is
  vec3 spec;  // colour of the shine
  float shine;
  float glow;  // 1 needs no light
  float shut;  // 1 no light gets here
  float self;  // lit by its own figure at night
  float rays;  // engraved in rays around the light
  float lift;  // keeps its colours at night
  float calm;  // less ink from far away
};

#include "metal.glsl"

void paint(inout Surf s, vec3 lit, vec3 shade, float k) {
  s.lit = mix(s.lit, lit, k);
  s.shade = mix(s.shade, shade, k);
}

// What lies between the two is painted only where `c` is below 0, and near there.
#define REGION(c) { float c_ = (c); if (c_ > -3.*grad(c_)) { Surf keep = s;
#define END_REGION if (c_ <= 0.) s = keep; } }

float gInk = 0.;  // how much ink lies here, for what fades
const float T0 = .1;  // light falls on what turns further to it
float shadeShine = 1.;

// How far a texel's weight reaches: a cubic B-spline, for two texels at once.
vec2 curve(vec2 e) {
  e = abs(e);
  vec2 q = max(2. - e, 0.), r = max(1. - e, 0.);
  return (q*q*q - 4.*r*r*r)/6.;
}

// How much of the light is hidden, and how far in front the hider is. Each
// gather reads 2 x 2 of the texels around the point: four for a smooth outline,
// one is enough where a texel is `small`, less than a pixel.
vec2 hidden(sampler2D m, float size, vec2 b, vec2 f, vec2 q, vec2 wx, vec2 wy, float z,
    vec2 dz) {
  vec4 s = textureGather(m, (b + q + 1.)/size),
      far = z + dot(q - f, dz) + vec4(dz.y, dz.x + dz.y, dz.x, 0.) - s,
      w = wx.xyyx*wy.yyxx*step(0., far);  // 01 11 10 00
  return vec2(dot(w, vec4(1.)), dot(w, far));
}

vec2 shadowField(sampler2D m, float size, vec2 t, float z, vec2 dz, float bias,
    bool small) {
  t -= .5;
  vec2 b = floor(t), f = t - b, r = vec2(0.);
  z -= bias;
  if (small)
    r = hidden(m, size, b, f, vec2(0.), vec2(1. - f.x, f.x), vec2(1. - f.y, f.y), z, dz);
  else
    for (int k = 0; k < 4; k++) {
      vec2 q = vec2(k & 1, k >> 1)*2. - 1.;
      r += hidden(m, size, b, f, q, curve(vec2(q.x, q.x + 1.) - f.x),
          curve(vec2(q.y, q.y + 1.) - f.y), z, dz);
    }
  return vec2(r.x, r.y/max(r.x, 1e-4) + bias);
}

vec2 sunShadow(vec3 P, vec3 N) {
  vec3 c = (uSunM*vec4(P, 1.)).xyz;
  if (any(greaterThan(abs(c.xy - .5), vec2(.499)))) return vec2(0.);
  vec3 n = normalize((uSunM*vec4(N, 0.)).xyz*vec3(uSunMap.x*uSunMap.y,
      uSunMap.x*uSunMap.z, uSunMap.w));
  vec2 slope = clamp(-n.xy/min(n.z, -.12), vec2(-6.), vec2(6.))*uSunMap.yz/uSunMap.w;
  vec2 r = shadowField(uSunDepth, uSunMap.x,
      c.xy*uSunMap.x, c.z, slope, .02/uSunMap.w,
      max(uSunMap.y, uSunMap.z)*uView.z < distance(uCam.xyz, P));
  return vec2(r.x, r.y*uSunMap.w);
}

// The lamps' maps look straight down, two by two in one picture.
float lampShadow(int k, vec3 P, vec3 N) {
  vec4 T = uTile[k];
  if (T.z <= 0.) return 0.;
  mat4 A = uTileM[k];
  vec4 h = A*vec4(P, 1.);
  if (h.w < T.x) return 0.;
  vec3 c = h.xyz/h.w;
  if (any(greaterThan(abs(c.xy - .5), vec2(.497)))) return 0.;
  float depth = T.x*T.y/(T.y - T.x);
  vec2 g = depth*N.xz/(dot(N, uLight[k].xyz - P)*A[0].x);
  return shadowField(uLampDepth, T.w*2., (c.xy + vec2(k & 1, k >> 1))*T.w, c.z,
      clamp(g, vec2(-2.), vec2(2.))/T.w, .03*depth/(h.w*h.w),
      T.z*uView.z < distance(uCam.xyz, P)).x;
}

float voice(Surf s) {
  return 1. - s.calm*.68*smoothstep(5., 19., uView.y*s.px);
}

// A surface in two colours, engraved: `ink` lies in lines over `paper`. What
// is laid over both changes both, so that every light needs one engraving.
struct Print {
  vec3 paper, ink;
  float h, dh, a, lines;
};

void lay(inout Print p, vec3 c, float k) {
  p.paper = mix(p.paper, c, k);
  p.ink = mix(p.ink, c, k);
}

vec3 printed(Surf s, Print p) {
  float e = engrave(p.h, p.dh, p.a, uPrint.x);
  gInk = max(e*p.lines, s.line);
  return mix(p.paper, p.ink, e);
}

vec3 pressDay(Surf s) {
  float nl = dot(s.N, uSun.xyz), gT = max(grad(nl), 2.5e-3), loud = voice(s);
  vec2 sh = vec2(0.);
  if (nl > -.15) sh = sunShadow(s.P + s.N*(.012 + 2.2*max(uSunMap.y, uSunMap.z)), s.N);
  float go = max(length(vec2(dFdx(sh.x), dFdy(sh.x))), 2e-3),
      hid = max(clamp((sh.x - .46)/go + .5, 0., 1.), s.shut);
  float term = clamp((nl - T0)/gT + .5, 0., 1.), lit = term*(1. - hid),
      rim = max(clamp(1.25 - abs(nl - T0)/gT, 0., 1.)*(1. - hid),
      clamp(1.25 - abs(sh.x - .46)/go, 0., 1.)*term*step(.003, go)*(1. - s.shut));
  float a;
  if (lit > .5) {
    float f = 1. - sat((nl - T0)/.4);
    a = .6*f*f + s.tone;
  } else
    a = .14 + s.dark + .26*sat(1. - abs(nl - T0)*3.2) + .26*max(-s.N.y, 0.)
        - .2*max(dot(s.N, normalize(vec3(-uSun.x, -.35, -uSun.z))), 0.)
        + hid*term*.3*exp(-sh.y*1.1);
  vec3 deep = deeper(s.shade), paper = mix(s.shade, s.lit, lit);
  Print p = Print(paper, mix(paper, mix(deep, mix(s.lit, s.shade, .86), lit), loud),
      s.h, s.dh, min(a, .8), lit > .5 ? .5 : 1.);
  lay(p, hot(s.lit, s.shade), rim*.85*mix(1., loud, .5));
  lay(p, mix(mix(deep*.55, deep, s.soft), mix(s.shade*.3 + vec3(.03, 0., .05),
      s.shade*.8, s.soft), lit), s.line*loud);
  lay(p, mix(mix(s.shade, s.spec, .32), s.spec, lit),
      s.shine*mix(shadeShine, 1., lit)*loud);
  return printed(s, p);
}

vec3 pressSelf(Surf s) {
  float k = s.self;
  vec3 L = normalize(s.V*.62 + vec3(-.42*sign(-uSun.x), .62, .05));
  float t = dot(s.N, L)*.66 + .37 - s.dark*.42 - s.tone*.22;
  float p = clamp((t*mix(.72, 1., k) - .1*(1. - k))*3., 0., 2.999), i = floor(p);
  vec3 c0 = mix(vec3(.13, .1, .27), vec3(.27, .19, .66), k),
      c1 = mix(vec3(.22, .185, .4), vec3(.55, .47, .93), k),
      c2 = mix(vec3(.35, .31, .55), vec3(.86, .82, 1.), k),
      c3 = mix(vec3(.52, .48, .7), vec3(1., .985, .92), k);
  Print r = Print(i < .5 ? c0 : i < 1.5 ? c1 : c2,
      i < .5 ? c1 : i < 1.5 ? c2 : c3, s.h, s.dh, smoothstep(0., .86, p - i), 1.);
  lay(r, mix(mix(vec3(.05, .03, .15), vec3(.16, .09, .42), k),
      mix(vec3(.21, .16, .42), vec3(.42, .3, .8), k), s.soft), s.line);
  lay(r, mix(vec3(.62, .58, .8), vec3(1., 1., .97), k), s.shine);
  return printed(s, r);
}

// How far a pixel turns around a point `to` away on the ground.
float around(Surf s, vec2 to) {
  return perPixel(vec3(to.y, 0., -to.x)/max(dot(to, to), 1e-3), s.N, s.V, s.px);
}

// Lit by a lamp with strength `b`; `to` leads there on the ground.
Print inLight(Surf s, float b, float warm, vec2 to, float loud) {
  vec3 c0 = nDark(s.lit), c1 = mix(nMid(s.lit), nEmber(s.lit), warm),
      c2 = mix(nMoon(s.lit), nWarm(s.lit), warm);
  if (s.lift > 0.) {
    c0 = mix(c0, deeper(s.shade), s.lift);
    c1 = mix(c1, s.shade*mix(vec3(.96, .92, 1.06), vec3(1.04, .9, .7), warm) + .02, s.lift);
    c2 = mix(c2, s.lit*mix(vec3(.97, .97, 1.), vec3(1.03, .95, .8), warm), s.lift);
  }
  Print p = Print(c1, vec3(0.), s.h, s.dh, 0., .8);
  if (b < .02) {
    p.ink = mix(c1, c0, .65*loud*(1. - s.rays));
    p.a = .12 + s.dark*.7 + .25*max(-s.N.y, 0.);
  } else {
    p.ink = mix(c1, c2, mix(1., loud, .35));
    p.a = smoothstep(0., .86, b - s.tone*.35);
    if (s.rays > .5) {
      p.h = atan(to.x, to.y)*16.;
      p.dh = 16.*around(s, to);
    }
  }
  float bright = smoothstep(0., .35, b);
  lay(p, mix(c0*mix(.62, .9, s.soft), c1*mix(.46, .86, s.soft), bright), s.line*loud);
  lay(p, mix(c1, s.spec*mix(vec3(.93, .92, 1.), vec3(1., .95, .8), warm), bright),
      s.shine*(.25 + .75*bright)*loud);
  return p;
}

Print inDark(Surf s, vec3 L, float loud) {
  vec3 c0 = nDark(s.lit), c1 = nMid(s.lit);
  if (s.lift > 0.) {
    c0 = mix(c0, s.shade*vec3(.46, .4, .62) + vec3(.035, .02, .11), s.lift);
    c1 = mix(c1, s.shade*vec3(.96, .92, 1.06) + .02, s.lift);
  }
  float t = .1 + .07*s.N.y - s.dark*.18 + .037 - s.tone*.1 + .12*s.lift
      + .1*sat(dot(s.N, L));
  t *= 1. - .45*s.calm;
  Print p = Print(c0, mix(c0, c1, loud), s.h, s.dh, smoothstep(0., .86, sat(t*2.)), 1.);
  float b = 0.;
  if (uPrint.w > .001 && s.lift < .5) {
    float d = 1e3;
    vec2 to = vec2(0., 1.);
    int n = int(uCount.z);
    for (int i = 0; i < n; i++) {
      vec2 v = s.P.xz - uEye[i].xz;
      float e = length(v) - uEye[i].w;
      if (e < d) {
        d = e;
        to = v;
      }
    }
    float blind = sat(1. + d/3.2)*uPrint.w;
    if (blind > 0.)
      b = blind >= 1. ? 1. : engrave(atan(to.x, to.y)*16.,
          16.*around(s, to), blind*blind, uPrint.x*1.3);
    lay(p, c0*vec3(.6, .58, .74), b);
  }
  lay(p, c0*mix(.42, .7, s.soft), s.line*loud);
  lay(p, mix(c0, c1, .8), s.shine*.6*loud*(1. - b));
  return p;
}

vec3 gAt;  // on the surface itself; a look may move `s.P` for its light

vec3 pressNight(Surf s) {
  float bend = max(max(length(dFdx(s.N)), length(dFdy(s.N))), 2.5e-3), loud = voice(s);
  vec3 o = vec3(0.);
  uint near = lightsAt(s.P.xz);
  for (uint m = near & 7u; m != 0u; m &= m - 1u) {
    int i = findLSB(m);
    vec4 l = uLight[i];
    vec3 d = l.xyz - s.P;
    if (l.w > .01 && length(d.xz) < l.w + .1 && dot(d, s.N) > 0.)
      o[i] = lampShadow(i, s.P + s.N*.02, s.N);
  }
  {
    vec3 x = dFdx(o), y = dFdy(o);
    o = (o - .46)/max(sqrt(x*x + y*y), vec3(2e-3));
  }  // pixels into the shadow
  // One look at the lights finds the nearest edge of a pool, the two that are
  // brightest here and the one that matters most in the dark.
  float rim = 1e3, q = -9., edge = 0.;
  int atRim = 0, best = 0;
  vec2 b = vec2(0.);
  ivec2 by = ivec2(-1);
  for (uint m = near; m != 0u; m &= m - 1u) {
    int i = findLSB(m);
    vec4 l = uLight[i];
    if (l.w < .01) continue;
    vec3 d = l.xyz - s.P;
    float g = length(d.xz), k = 1. - g/l.w, e = 0.;
    float out_ = distance(l.xz, gAt.xz) - l.w;
    if (out_ < rim) {
      rim = out_;
      atRim = i;
    }
    if (g - l.w < s.px*8.) {
      float nl = dot(s.N, d)/length(d), face = clamp((nl - .05)/bend + .5, 0., 1.),
          c = (.4 + .6*k)*face*(.7 + .3*sat(nl*1.5))*(1. - s.shut);
      if (i < 3) {
        c *= 1. - clamp(o[i] + .5, 0., 1.);
        e = clamp(1.2 - abs(o[i]), 0., 1.)*face;
      }
      if (c > b.x) {
        b = vec2(c, b.x);
        by = ivec2(i, by.x);
      } else if (c > b.y) {
        b.y = c;
        by.y = i;
      }
    }
    if (k > q) {
      q = k;
      best = i;
      edge = e;
    }
  }
  if (by.x < 0) by.x = best;
  // What lies beside this light across a border that runs through the pixel: the
  // dark, or another light.
  float g = clamp(grad(rim), s.px*.35, s.px*8.), in_ = gHole > 0. ? 0. : fill(rim, g),
      other = in_ < 1. ? 1. - in_ : b.y > 0. ? sat(.5 - (b.x - b.y)/max(s.px*.075, 1e-4))
      : 0.;
  vec3 col = vec3(0.);
  [[dont_unroll]]
  for (int i = 0; i < 2; i++) {
    float k = i == 0 ? 1. - other : other;
    if (k <= 0.) continue;
    Print p;
    if (i == 1 && in_ < 1.) p = inDark(s, normalize(uLight[best].xyz - s.P), loud);
    else {
      float warm = uLightInk[by[i]].x, w = 1.1*uView.w;
      p = inLight(s, b[i], warm, uLight[by[i]].xz - s.P.xz, loud);
      lay(p, mix(vec3(.55, .3, .95), vec3(.93, .5, .2), warm), edge*.8*mix(1., loud, .5));
      lay(p, vec3(1., .87, .5), clamp(w + .5 - abs(rim/g + w),
          0., 1.)*(1. - s.lift)*uLightInk[atRim].x);
    }
    col += k*printed(s, p);
  }
  return col;
}

vec3 bursts(Surf s, vec3 col) {
  int n = int(uCount.w), who = -1;
  if (n == 0) return col;
  float b = 0.;
  vec3 to = vec3(0.);
  for (int i = 0; i < n; i++) {
    vec3 d = uGlow[i].xyz - s.P;
    float r = length(d), R = uGlow[i].w;
    if (r > R) continue;
    float a = uGlowInk[i].w*sat(dot(s.N, d/r)*2.6)*(1. - smoothstep(.1, .96, r/R));
    if (a > b) {
      b = a;
      who = i;
      to = d;
    }
  }
  if (who < 0) return col;
  float a = min(b, 1.);
  a = a*a*(1.5 - .5*a)*1.12;
  float h = s.h, dh = s.dh;
  if (s.rays > .5) {
    h = atan(to.x, to.z)*14.;
    dh = 14.*around(s, to.xz);
  }
  vec3 c = uGlowInk[who].rgb, hi = gNight ? s.lit*(c*.95 + .12) + c*.16
      : mix(s.lit, min(s.lit*(c + .35), 1.), .75);
  return mix(col, hi, engrave(h, dh, a*(1. - .7*s.lift), uPrint.x));
}

vec3 borders(Surf s, vec3 col) {
  if (gHole > -2. && s.lift < .5 && s.self <= 0.) {
    float g = grad(gHole);
    g = clamp(g, s.px*.35, s.px*4.);
    float w = 1.2*uView.w;
    col = mix(col, vec3(.1, .05, .24), clamp(w + 1.5 - abs(gHole/g + w*.6), 0., 1.));
    col = mix(col, vec3(.72, .52, 1.), clamp(w*.8 + .5 - abs(gHole/g - w), 0., 1.));
  }
  if (uSweep.w > .5 && abs(gLine) < 4.) {
    float a = gAlong, far = gLine + .85 + (zig(a*1.3 + 31.) - .5)*.55
        + (zig(a*6.1 + 3.) - .5)*.22, g1 = clamp(grad(gLine), s.px*.3, s.px*6.),
        g2 = clamp(grad(far), s.px*.3, s.px*6.), w = .8*uView.w;
    float paper = min(fill(gLine, g1), fill(-far, g2));
    float low = (uSweep.w < 1.5 ? far + .4 : .34 - gLine) + (zig(a*2.3 + 11.) - .5)*.16;
    col = mix(col, uSweep.w < 1.5 ? min(col, s.shade) : col*.45,
        fill(-low, g2)*(uSweep.w < 1.5 ? fill(far, g2) : fill(-gLine, g1)));
    col = mix(col, INK, max(clamp(w*1.6 + .5 - abs(far/g2 + w), 0., 1.),
        clamp(w + .5 - abs(gLine/g1), 0., 1.)));
    col = mix(col, vec3(1., .965, .875), min(clamp(far/g2 + .5, 0., 1.),
        clamp(-gLine/g1 - w*.5 + .5, 0., 1.))*paper);
  }
  return col;
}

vec3 press(Surf s) {
  vec3 col = gNight ? (s.self > 0. ? pressSelf(s) : pressNight(s)) : pressDay(s);
  return mix(bursts(s, col), s.lit, s.glow);
}

