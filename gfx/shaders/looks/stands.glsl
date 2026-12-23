// The stands, their boards and the show of lamps.
// PLAIN
// Numbers: 0 uBow, 1 uLamps, 2 uShow (3).
//// vertex head
#define uBow NUMBER(0)

#include "bow.glsl"
//// move
if (p.y > 250.) {
  p.y -= 500.;
  float k = 1. - bowed(sign(p.z)*(abs(p.z) > 29.3 ? 38.2 : 20.4))*.76;
  if (p.y > 2.3) p.y = 2.3 + (p.y - 2.3)*k;
} else bow(p, n);
//// head
#define uBow NUMBER(0)
#define uLamps NUMBER(1).x

float toSteps(float side, float u) {
  float a = abs(u);
  int k = int(side) & 3;
  return k == 0 ? min(min(abs(a - 7.9), abs(a - 20.)), abs(a - 32.5)) : k == 2
      ? abs(a - 5.1) : a;
}

float arch(vec2 p, float w, float h) {
  return p.y > h - w ? length(vec2(p.x, p.y - h + w)) - w : max(abs(p.x) - w, -p.y);
}

float flat_(float y) {
  return step(.7, y);
}

#define uShow(i) NUMBER(2 + (i))
const vec4 STROKE[114] = vec4[](vec4(1., 0., 0., 1.),
    vec4(0., 1., 0., 5.), vec4(0., 5., 1., 6.), vec4(1., 6., 3., 6.), vec4(3., 6., 4., 5.),
    vec4(4., 5., 4., 1.), vec4(4., 1., 3., 0.), vec4(3., 0., 1., 0.), vec4(1., 5., 2., 6.),
    vec4(2., 6., 2., 0.), vec4(0., 5., 1., 6.), vec4(1., 6., 3., 6.), vec4(3., 6., 4., 5.),
    vec4(4., 5., 4., 4.), vec4(4., 4., 0., 0.), vec4(0., 0., 4., 0.), vec4(0., 5., 1., 6.),
    vec4(1., 6., 3., 6.), vec4(3., 6., 4., 5.), vec4(4., 5., 4., 4.), vec4(4., 4., 3., 3.),
    vec4(3., 3., 2., 3.), vec4(3., 3., 4., 2.), vec4(4., 2., 4., 1.), vec4(4., 1., 3., 0.),
    vec4(3., 0., 1., 0.), vec4(1., 0., 0., 1.), vec4(3., 0., 3., 6.), vec4(3., 6., 0., 2.),
    vec4(0., 2., 4., 2.), vec4(4., 6., 0., 6.), vec4(0., 6., 0., 3.), vec4(0., 3., 3., 3.),
    vec4(3., 3., 4., 2.), vec4(4., 2., 4., 1.), vec4(4., 1., 3., 0.), vec4(3., 0., 1., 0.),
    vec4(1., 0., 0., 1.), vec4(4., 5., 3., 6.), vec4(3., 6., 1., 6.), vec4(1., 6., 0., 5.),
    vec4(0., 5., 0., 1.), vec4(0., 1., 1., 0.), vec4(1., 0., 3., 0.), vec4(3., 0., 4., 1.),
    vec4(4., 1., 4., 2.), vec4(4., 2., 3., 3.), vec4(3., 3., 1., 3.), vec4(1., 3., 0., 2.),
    vec4(0., 6., 4., 6.), vec4(4., 6., 1., 0.), vec4(1., 3., 0., 4.), vec4(0., 4., 0., 5.),
    vec4(0., 5., 1., 6.), vec4(1., 6., 3., 6.), vec4(3., 6., 4., 5.), vec4(4., 5., 4., 4.),
    vec4(4., 4., 3., 3.), vec4(3., 3., 1., 3.), vec4(1., 3., 0., 2.), vec4(0., 2., 0., 1.),
    vec4(0., 1., 1., 0.), vec4(1., 0., 3., 0.), vec4(3., 0., 4., 1.), vec4(4., 1., 4., 2.),
    vec4(4., 2., 3., 3.), vec4(0., 1., 1., 0.), vec4(1., 0., 3., 0.), vec4(3., 0., 4., 1.),
    vec4(4., 1., 4., 5.), vec4(4., 5., 3., 6.), vec4(3., 6., 1., 6.), vec4(1., 6., 0., 5.),
    vec4(0., 5., 0., 4.), vec4(0., 4., 1., 3.), vec4(1., 3., 3., 3.), vec4(3., 3., 4., 4.),
    vec4(0., 6., 0., 1.), vec4(0., 1., 1., 0.), vec4(1., 0., 3., 0.), vec4(3., 0., 4., 1.),
    vec4(4., 1., 4., 6.), vec4(4., 5., 3., 6.), vec4(3., 6., 1., 6.), vec4(1., 6., 0., 5.),
    vec4(0., 5., 0., 4.), vec4(0., 4., 1., 3.), vec4(1., 3., 3., 3.), vec4(3., 3., 4., 2.),
    vec4(4., 2., 4., 1.), vec4(4., 1., 3., 0.), vec4(3., 0., 1., 0.), vec4(1., 0., 0., 1.),
    vec4(0., 6., 4., 6.), vec4(2., 6., 2., 0.), vec4(0., 0., 0., 6.), vec4(4., 0., 4., 6.),
    vec4(0., 3., 4., 3.), vec4(4., 6., 0., 6.), vec4(0., 6., 0., 0.), vec4(0., 0., 4., 0.),
    vec4(0., 3., 3., 3.), vec4(0., 0., 0., 6.), vec4(0., 6., 2., 2.), vec4(2., 2., 4., 6.),
    vec4(4., 6., 4., 0.), vec4(1., 0., 0., 1.), vec4(0., 1., 0., 5.), vec4(0., 5., 1., 6.),
    vec4(1., 6., 3., 6.), vec4(3., 6., 4., 5.), vec4(4., 5., 4., 1.), vec4(4., 1., 3., 0.),
    vec4(3., 0., 1., 0.));
const int GLYPH[18] = int[](0, 8, 10, 16,
    27, 30, 38, 49, 51, 66, 77, 82, 93, 95, 98, 102, 106, 114);

float glyph(int n, vec2 p) {
  float d = 9.;
  if (p.x < -1. || p.x > 5. || p.y < -1. || p.y > 7.) return d;
  for (int i = GLYPH[n]; i < GLYPH[n + 1]; i++) {
    vec2 q = p - STROKE[i].xy, e = STROKE[i].zw - STROKE[i].xy;
    d = min(d, length(q - e*sat(dot(q, e)/max(dot(e, e), 1e-4))));
  }
  return d;
}

vec2 wheel(vec2 p, vec2 h, float v, float n) {
  float a = asin(clamp(p.y/h.y, -1., 1.)*.93)/asin(.93), k = floor(v + a*.5 + .5),
      y = a - 2.*(k - v), u = h.x*.4;
  return vec2((glyph(int(mod(k + n, n) + .5), vec2(p.x/u + 2., y*3.9 + 3.)) - .62)*u, a);
}

float slot(vec2 p, vec2 h, float r) {
  vec2 q = abs(p) - h + r;
  return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r;
}

void number(inout Surf s, vec2 p, vec2 h, float v, float n, float on, float g) {
  float d = slot(p, h, .1);
  if (d > .12) return;
  vec2 w = wheel(p, h, v, n);
  float in_ = fill(d, g), dim = smoothstep(.62, 1., abs(w.y));
  vec3 a = gNight ? mix(vec3(1., .8118, .4471),
      vec3(.7216, .4078, .2275), step(.8, abs(w.y)))
      : mix(vec3(.949, .8941, .7765), vec3(.7686, .651, .7059), step(.8, abs(w.y)));
  paint(s, mix(a, vec3(.1725, .1059, .2745), fill(w.x, g)),
      mix(mix(a, vec3(.6039, .5098, .7412), .6), vec3(.1412, .0824, .251), fill(w.x, g)),
      in_);
  in_ *= 1. - on;
  paint(s, vec3(.1098, .0706, .2118), vec3(.0824, .051, .1647), in_);
  if (gNight) s.glow = max(s.glow, fill(d, g)*on);
  s.line = max(s.line*(1. - fill(d, g)), .9*stroke(d, g, 1.6));
}

void board(inout Surf s, vec2 p) {
  float g = max(grad(p.x), grad(p.y)), alarm = uShow(2).x, r = length(p);
  vec2 q = vec2(abs(p.x), p.y);
  bool left = p.x < 0.;
  s.calm = 0.;
  s.soft = 0.;
  s.shine = 0.;
  s.line = 0.;
  vec3 brass = vec3(.8784, .6667, .2353), brassD = vec3(.6039, .3529, .2275),
      slateL = vec3(.2902, .2275, .4471), slateD = vec3(.1647, .1137, .298),
      us = vec3(.3098, .7686, .9569), them = vec3(.949, .3922, .3529),
      usD = vec3(.1843, .4549, .8157), themD = vec3(.7216, .2235, .3725);
  s.lit = slateL;
  s.shade = slateD;
  vec3 mine = left ? us : them, mineD = left ? usD : themD;
  float rim = min(max(q.x - 6.55, abs(q.y) - 2.28), 9.);
  rim = r < 3.3 ? 9. : rim;
  if (r > 3.15) {
    float k = stroke(rim, g, 1.3);
    paint(s, brass, brassD, k);
  }
  if (r > 3.05) {
    {
      vec2 c = vec2(q.x - 3.95, p.y + .78);
      float i = clamp(floor(c.x + .5), 0., 2.);
      c.x -= i;
      float l = length(c), d = l - .46, on = sat((left ? uShow(1).x : uShow(1).y) + i - 2.),
          in_ = fill(d, g), lit = in_*fill(l - .47*on, g)*step(.01, on);
      paint(s, brass, brassD, fill(abs(d - .045) - .045, g));
      paint(s, vec3(.1098, .0706, .2118), vec3(.0824, .051, .1647), in_);
      paint(s, mine, mineD, lit);
      float hi = lit*fill(max(l - .34, .3 - length(c - vec2(.09, -.09))), g);
      paint(s, mix(mine, vec3(1.), .75), mix(mineD, vec3(1.), .5), hi);
      if (gNight) s.glow = max(s.glow, lit);
      s.line = max(s.line, .9*max(stroke(d, g, 1.3), stroke(d - .09, g, 1.)));
    }
    {
      float u = .13;
      bool see = uShow(2).y > .5;
      vec2 e = (vec2(p.x, p.y) - vec2(left ? -4.95 : 4.95, .22))/u;
      float n = see ? 5. : left ? 2. : 4., k = e.x/5.5 + n*.5, c = floor(k);
      if (c >= 0. && c < n && e.y > -1. && e.y < 7.) {
        int j = int(c), l = left ? (see ? int[](12, 13, 14, 11, 14)[j]
            : int[](10, 11, 0, 0, 0)[j]) : (see
            ? int[](12, 13, 16, 11, 14)[j] : int[](12, 13, 14, 15, 0)[j]);
        float d = glyph(l, vec2((k - c)*5.5 - .75, e.y)) - .62;
        float k2 = fill(d*u, g);
        paint(s, mine, mineD, k2);
        if (gNight) s.glow = max(s.glow, k2*.8);
      }
    }
  }
  if (r < 3.3) {
    float a = atan(p.x, p.y)/TAU;
    a += step(a, 0.);
    float full = uShow(1).z, arc = uShow(0).w, n = floor(a*60. + .5),
        tick = abs(a*60. - n)*TAU/60.*r - (mod(n, 5.) < .5 ? .055 : .028),
        long_ = mod(n, 5.) < .5 ? .4 : .24;
    paint(s, brass, brassD, fill(abs(r - 2.94) - .15, g));
    s.line = max(s.line, .9*max(stroke(r - 3.09, g, 1.2), stroke(r - 2.79, g, 1.2)));
    if (r < 2.79) {
      vec3 sky = vec3(.1686, .1529, .3922), skyD = vec3(.1137, .0941, .2745);
      paint(s, sky, skyD, fill(r - 2.79, g));
      float rest = fill(a - arc, g/max(r, .1)/TAU)*step(.001, arc), who = uShow(2).z;
      float ring = fill(abs(r - 2.45) - .24, g);
      paint(s, mix(vec3(.2392, .2275, .5255),
          mix(vec3(.851, .6118, .302), who > 0. ? us : them, abs(who)), rest),
          mix(vec3(.1647, .1451, .3843), mix(vec3(.6039, .3529, .2902),
          who > 0. ? usD : themD, abs(who)), rest), ring);
      if (gNight) s.glow = max(s.glow, ring*rest);
      paint(s, mix(vec3(.5608, .549, .8118), vec3(.2275, .1216, .2902), rest),
          mix(vec3(.4157, .4, .7059), vec3(.1725, .0902, .251), rest),
          fill(max(tick, abs(r - 2.66 + long_*.5) - long_*.5), g));
      for (int i = 0; i < 9; i++) {
        vec4 o = h4(vec2(float(i) + 40., 7.));
        vec2 c = vec2(o.x*4. - 2., o.y*3.6 - 1.5);
        if (length(c) < 2.1) {
          float d = starf(p - c, 4., .06 + .07*o.z, .3);
          paint(s, vec3(.8118, .7765, .949), vec3(.6039, .5725, .8392), fill(d, g));
        }
      }
      vec2 m = p - vec2(0., .5);
      float R = 1.34, d = length(m) - R, ph = full*2. - 1.,
          term = m.x - sqrt(max(R*R - m.y*m.y, 0.))*(1. - 2.*full), lit = max(d, -term);
      paint(s, vec3(.3529, .298, .5804), vec3(.251, .2039, .4353), fill(d, g));
      paint(s, vec3(.9569, .9176, .8157), vec3(.7176, .6392, .8392), fill(lit, g));
      if (gNight) s.glow = max(s.glow, fill(lit, g));
      s.line = max(s.line*(1. - fill(d, g)), .9*stroke(d, g, 1.5));
      {
        vec2 e = vec2(abs(m.x) - .5, m.y - .04);
        float wake = uShow(1).w, y = max(length(e*vec2(1., 1.1)) - .2,
            wake > .5 ? e.y - .06 - .3*e.x : e.y - .03);
        float mouth = wake > .5 ? max(abs(length(m - vec2(0., -.98)) - .42) - .05,
            -(m.y + .74)) : slot(m - vec2(.07, -.58), vec2(.24, .045), .045);
        float k = fill(min(y, mouth), g);
        paint(s, vec3(.2, .1255, .3098), vec3(.1647, .102, .2706), k);
      }
      {
        float b = arc*TAU;
        vec2 h = vec2(sin(b), cos(b));
        float v = cap(p, h*1.62, h*2.62, .13, .02) + 1. - uShow(0).z;
        paint(s, brass, brassD, fill(v, g));
        if (gNight) s.glow = max(s.glow, fill(v, g));
        s.line = max(s.line*(1. - fill(v, g)), .9*stroke(v, g, 1.3));
      }
      {
        vec2 c = p - vec2(0., -1.53), h = vec2(.42, .52);
        float o = slot(c, vec2(1.08, .66), .2);
        paint(s, brass, brassD, fill(o, g));
        s.line = max(s.line*(1. - fill(o, g)), .9*stroke(o, g, 1.3));
        number(s, c + vec2(.5, 0.), h, uShow(0).x, 10., uShow(0).z, g);
        number(s, c - vec2(.5, 0.), h, uShow(0).y, 10., uShow(0).z, g);
      }
    }
    if (alarm > 0.) {
      float k = fill(abs(r - 2.94) - .15, g)*alarm;
      s.lit = mix(s.lit, vec3(1., .9137, .6588), k);
      s.shade = mix(s.shade, vec3(1., .851, .4941), k);
      s.glow = max(s.glow, k);
    }
  }
}

//// detail
if (m/2 == 10) board(s, vX.zw*(vQ.z*uBow.x > 0. && uBow.y > .5 ? -1. : 1.));
else {
  float side = floor(vX.z/200. + .5), u = vX.z - 200.*side, o_ = vX.w,
      warm = sat(.5 + vQ.z/22.);
  int kind = m/2;
  float len = kind == 3 ? 3.1 : 2.3, q = u/len + h1(vec2(float(id), side*7.))*5.,
      c = floor(q);
  vec4 o = h4(vec2(c + 300., float(id)*9. + side));
  warm = sat(warm + (o.x - .5)*.5*(1. - abs(warm*2. - 1.)));
  s.lit = mix(uInks(m*2), uInks(m*2 + 2), warm)*(.94 + .11*o.y);
  s.shade = mix(uInks(m*2 + 1), uInks(m*2 + 3), warm);
  float g = grad(vX.z), gy = grad(vQ.y), j = min(q - c, 1. - q + c)*len - .022;
  s.soft = .4;
  s.shine *= .5;
  vec3 deep = mix(vec3(.1059, .102, .251), vec3(.1686, .0824, .2118), warm),
      brass = vec3(.7843, .6, .2471);
  if (id < 48 && kind != 9 && kind != 8) s.line = max(s.line, .6*fill(j, g));
  if (kind == 0 || kind == 6) {
    float y = (vQ.y > 250. ? vQ.y - 500. : vQ.y)/.8, r = floor(y),
        w = (kind == 6 ? vX.z : u/1.7) + .5*mod(r, 2.);
    s.line = max(s.line, .6*fill(min(min(y - r, 1. - y + r)*.8,
        min(fract(w), 1. - fract(w))*1.5) - .025, max(g, gy)));
  }
  if (kind == 8) {
    vec2 a = vec2((fract(u/2.4) - .5)*2.4, vQ.y - 8.32);
    float G = max(g, gy), in_ = arch(a, .72, 1.72), rim = arch(a, .86, 1.86);
    s.line = max(s.line, .8*stroke(rim, G, .9));
    float k = fill(in_, G);
    s.lit = mix(s.lit, mix(s.lit, deep, .8), k);
    s.shade = mix(s.shade, deep, k*.85);
    float side2 = fill(-arch(a + vec2(-.15, .1), .72, 1.72), G)*k;
    s.lit = mix(s.lit, mix(uInks(m*2), uInks(m*2 + 2), warm)*1.12, side2);
    s.shade = mix(s.shade, mix(uInks(m*2 + 1), uInks(m*2 + 3), warm)*1.25, side2);
    s.line = max(s.line, .8*stroke(in_, G, 1.1));
    vec2 b = vec2((fract(u/2.4 + .5) - .5)*2.4, a.y - 1.42);
    float disc = length(b) - .15;
    s.lit = mix(s.lit, brass, fill(disc, G));
    s.line = max(s.line, .9*stroke(disc, G, 1.));
    if (gNight) {
      float id2 = floor(u/2.4);
      if (h1(vec2(id2 + 500., side)) < .4*uLamps) {
        float fl = length((a - vec2(0., .5))*vec2(1., .8)) - .62;
        s.lit = mix(s.lit, vec3(.6039, .3529, .2039), k*fill(fl, G));
        s.shade = mix(s.shade, vec3(.6039, .3529, .2039), k*fill(fl, G));
        float f2 = length((a - vec2(0., .42))*vec2(1.7, 1.)) - .15;
        s.lit = mix(s.lit, vec3(1., .851, .4941), fill(f2, G));
        s.shade = mix(s.shade, vec3(1., .851, .4941), fill(f2, G));
      }
    }
  }
  if (kind == 9) {
    float t = floor(u/.5 + .5), n = abs(t),
        L = mod(n, 20.) < .5 ? .95 : mod(n, 10.) < .5 ? .72 : mod(n, 5.) < .5 ? .52 : .28,
        y = o_ - 10.38;
    float tick = max(abs(u - t*.5) - .035, y - .1 - L);
    s.line = max(s.line, .75*fill(max(tick, .06 - y), g));
    s.line = max(s.line, .6*stroke(y - .08, grad(o_), 1.));
  }
  if (kind == 11) {
    metal(s, 1.);
    s.shine *= .6;
    s.line = 0.;
    if (gNight) {
      s.lift = .55;
      if (id == 114) s.glow = uLamps*flat_(abs(vO.x) + abs(vO.z));
    }
  }
  if (id == 109) {
    vec2 c = vec2(sign(vQ.x)*81.4, 0.);
    float r = length(vQ.xz - c), a = atan(vQ.x - c.x, vQ.z)/TAU, ring_ = floor(r/.92),
        n = 6.*ring_ + 3., w = a*n + .37*ring_, G = grad(vQ.x) + grad(vQ.z),
        h = h1(vec2(floor(w), ring_ + 60.));
    vec3 A = mix(uInks(m*2), uInks(m*2 + 2), .35),
        B = mix(uInks(m*2 + 1), uInks(m*2 + 3), .35);
    s.lit = A*(.9 + .18*h);
    s.shade = B*(.92 + .14*h);
    s.line = .6*fill(min(min(fract(r/.92), 1. - fract(r/.92))*.92,
        ring_ < 1. ? 9. : min(fract(w), 1. - fract(w))/n*TAU*r) - .02, G);
    float moon = max(r - 1.62, 1.35 - length(vQ.xz - c - vec2(sign(vQ.x)*.45, .35)));
    s.lit = mix(s.lit, brass, fill(moon, G));
    s.line = max(s.line, .8*stroke(moon, G, 1.));
  }
  if (kind == 7) {
    s.line = max(s.line, .8*fill(crack(vec2(u*.5, vQ.y*.6), vec2(1.), o), g));
  }
  if (gNight && uLamps > 0. && id < 70 && kind != 8) {
    float r = floor((vQ.y - 2.5)/1.9 + .35),
        d = length(vec2(toSteps(side, u), (vQ.y - 2.5 - r*1.9)*1.25))
        - 1.15*uLamps*(.8 + .3*h1(vec2(r, side + floor(u*.1))));
    if (r >= 0. && r < 3.5) {
      float G = max(g, gy), k = fill(d, G), in_ = fill(d + .42, G), up = flat_(vO.y);
      vec3 a = mix(vec3(.4353, .251, .2196), vec3(.6118, .3882, .2196), up);
      a = mix(a, mix(vec3(.5608, .3529, .2275), vec3(.7882, .5412, .2706), up), in_);
      a = mix(a, a*.36, max(s.line*.9, .8*stroke(d, G, .9)));
      s.lit = mix(s.lit, a, k);
      s.glow = max(s.glow, k);
    }
  }
}
