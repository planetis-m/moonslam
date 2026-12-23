// The paving: slabs, painted marks, wounds, tremors, slime and the dial.
// PLAIN
// Numbers: 0 uTremor (8), 8 uTremorWay (8), 16 uWound (12), 28 uBlow (4), 32
// uSlime (2), 34 uDial.
//// head
const vec3 HONEY = vec3(.8706, .7333, .5412), HONEY_ = vec3(.5686, .3961, .6196);
const vec3 CLAY = vec3(.7804, .5804, .4078), CLAY_ = vec3(.5176, .2588, .3686);
const vec3 WILDW = vec3(.7882, .6667, .502), WILDW_ = vec3(.5216, .3725, .5961);
const vec3 SLATE = vec3(.6588, .7255, .8235), SLATE_ = vec3(.3333, .3804, .6353);
const vec3 LILAC = vec3(.6588, .6314, .7882), LILAC_ = vec3(.3569, .3059, .6);
const vec3 WILDC = vec3(.5765, .6471, .7608), WILDC_ = vec3(.2941, .3412, .6);
const vec3 OLDW = vec3(.8118, .7529, .698), OLDW_ = vec3(.502, .4078, .6235);
const vec3 OLDC = vec3(.7373, .749, .8157), OLDC_ = vec3(.3804, .4078, .651);
const vec3 PALE = vec3(.902, .8549, .7765), PALE_ = vec3(.5725, .502, .7294);
const vec3 ENAMEL = vec3(.4784, .4588, .6353), ENAMEL_ = vec3(.2549, .2314, .4667);
const vec3 BRASS = vec3(.8863, .7059, .3529), BRASS_ = vec3(.6118, .4157, .2588);
const vec3 MOSSW = vec3(.6627, .6314, .3216), MOSSW_ = vec3(.2745, .3647, .2941);
const vec3 MOSSC = vec3(.5333, .651, .6039), MOSSC_ = vec3(.2, .349, .3725);
const vec3 SOILW = vec3(.498, .498, .2431), SOILW_ = vec3(.2157, .2863, .2471);
const vec3 SOILC = vec3(.3725, .5176, .502), SOILC_ = vec3(.1569, .2902, .3333);
const vec3 TUFTW = vec3(.5882, .6039, .2588), TUFTW_ = vec3(.2275, .3569, .2824);
const vec3 TUFTC = vec3(.4353, .6235, .549), TUFTC_ = vec3(.1647, .3333, .3765);
const vec3 SANDW = vec3(.8627, .7725, .5647), SANDW_ = vec3(.5725, .4392, .6039);
const vec3 SANDC = vec3(.7529, .7765, .8392), SANDC_ = vec3(.4157, .4392, .6706);
const vec3 ICE = vec3(.8275, .902, .9373), ICE_ = vec3(.498, .6118, .8118);
const vec3 PAINTED = vec3(.4784, .4588, .6353), PAINTED_ = vec3(.2549, .2314, .4667);
const float PAINT = .48;

#include "tiles.glsl"

#define uTremor(i) NUMBER(0 + (i))
#define uTremorWay(i) NUMBER(8 + (i))

vec4 tremor(vec2 p) {
  vec4 o = vec4(0.);
  for (int i = 0; i < 8; i++) {
    vec4 w = uTremor(i), k = uTremorWay(i);
    if (w.w == 0.) break;
    vec2 d = p - w.xy;
    float l = max(length(d), 1e-3), x = w.z - l, far = k.w*3.5;
    if (x <= 0. || x >= far) continue;
    float lv = log2(max(l*.7, 1.)), kk = floor(lv), f = lv - kk, n = 6.*exp2(kk),
        b = atan(d.x, d.y);
    f = f*f*(3. - 2.*f);
    float swing = 1. + .34*mix(sin(n*b), sin(2.*n*b), f)*cos(uClock*46. - x*2.);
    d /= l;
    float s = w.w*swing*(k.z > 3.1 ? 1. : smoothstep(cos(k.z), cos(k.z*.7), dot(d, k.xy))),
        u = 1. - x/far, e = u*u*u, a = TAU*x/k.w, c = .5 - .5*cos(a);
    o.xyz += s*vec3(e*c, d*(3.*u*u/far*c - e*PI/k.w*sin(a)));
    o.w = max(o.w, e*c*swing*min(s*2.2, 1.));
  }
  return o;
}

#define uWound(i) NUMBER(16 + (i))
#define uBlow(i) NUMBER(28 + (i))
#define uSlime(i) NUMBER(32 + (i))
#define uDial NUMBER(34)
vec2 gX, gY, gSun;
float gPx, gFine, gFoot, gGap, gBold;

float reach(vec2 e) {
  return length(vec2(dot(e, gX), dot(e, gY)));
}

struct Slab {
  float d;
  vec2 n, id, m, h;
};

Slab courses(vec2 q, float H, float W, float slip, float seed, vec2 X, vec2 Y) {
  float k = floor(q.y/H), y = q.y - k*H, c = H*(.41 + .18*h1(vec2(k, seed)));
  bool up = y > c;
  float row = k*2. + (up ? 1. : 0.);
  vec2 yy = up ? vec2(c, H) : vec2(0., c);
  float x = q.x + slip*W*h1(vec2(row, seed + 7.)), j = floor(x/W);
  x -= j*W;
  vec2 o = h2(vec2(j + 41., row*3. + seed));
  float a = W*(.24 + .16*o.x), b = W*(.6 + .16*o.y);
  vec2 xx = x < a ? vec2(0., a) : x < b ? vec2(a, b) : vec2(b, W),
      m = vec2(x, y) - vec2(xx.x + xx.y, yy.x + yy.y)*.5,
      h = vec2(xx.y - xx.x, yy.y - yy.x)*.5, e = h - abs(m);
  return Slab(min(e.x, e.y), e.x < e.y ? X*sign(m.x) : Y*sign(m.y),
      vec2(j*3. + (x < a ? 0. : x < b ? 1. : 2.), row), m, h);
}

Slab ringed(float r, float A, float r0, float r1, float n, float turn, vec2 R, vec2 Q) {
  float u = A*n + turn, i = floor(u), t = (u - i - .5)*TAU/n, b = PI/n;
  vec2 m = vec2(t*r, r - (r0 + r1)*.5), e = vec2(r*sin(b - abs(t)), min(r - r0, r1 - r));
  return Slab(min(e.x, e.y), e.x < e.y ? Q*sign(t) : R*sign(m.y), vec2(mod(i, n), n), m,
      vec2(r*b, (r1 - r0)*.5));
}

Slab crazy(vec2 p, float size, float seed) {
  vec2 q = p/size, i = floor(q), k = q - i, a = vec2(9.), b = vec2(9.), id = i;
  float A = 99., B = 99.;
  for (int y = -1; y <= 1; y++)
    for (int x = -1; x <= 1; x++) {
      vec2 c = vec2(x, y), w = c + .5 + (h2(i + c + seed) - .5)*.74 - k;
      float e = dot(w, w);
      if (e < A) {
        B = A;
        b = a;
        A = e;
        a = w;
        id = i + c;
      } else if (e < B) {
        B = e;
        b = w;
      }
    }
  vec2 u = b - a;
  float l = max(length(u), 1e-3);
  return Slab((B - A)/(2.*l)*size, u/l, id, -a*size, vec2(size*.5));
}

void inlay(inout Surf s, float c, float edge, vec3 lit, vec3 shade) {
  s.lit = mix(s.lit, lit, c*gBold);
  s.shade = mix(s.shade, shade, c*gBold);
  s.line = max(s.line*(1. - c), edge*.75);
  s.shine *= 1. - c;
}

void mark(inout Surf s, int of, vec4 D, float seed, vec2 p, bool warm) {
  float d = D.x, g = reach(D.yz), sun = dot(D.yz, gSun);
  if (d > .7) return;
  if (of == 7) {
    gFoot = min(gFoot, d);
    return;
  }
  if (of == 8) {
    float a = atan(D.z, D.y)/TAU, n = floor(TAU*D.w/.74), k = d - .15;
    gGap = min(gGap, d);
    if (d < .33) {
      inlay(s, fill(d, g), 0., warm ? SOILW : SOILC, warm ? SOILW_ : SOILC_);
      if (d > -.03) {
        float u = a*n, i = floor(u), t = (u - i - .5)*TAU/n*(D.w + d);
        vec2 e = vec2(PI/n*(D.w + d) - abs(t), .16 - abs(k));
        float o = h1(vec2(i, seed)), j = min(e.x, e.y) - .012;
        vec2 dir = e.x < e.y ? vec2(-D.z, D.y) : D.yz;
        float gj = reach(dir), in_ = fill(-e.y, g);
        s.lit = mix(s.lit, (warm ? PALE : SANDC)*(.88 + .09*o), in_);
        s.shade = mix(s.shade, warm ? PALE_ : SANDC_, in_);
        s.line = mix(s.line, fill(j, gj), in_);
        s.shine = mix(s.shine, 0., in_);
      }
    }
    if (d < 0.) {
      vec2 i0 = floor(p/.38);
      float top = -1., e = 9.;
      vec4 kt = vec4(0.);
      for (int y = -1; y <= 1; y++)
        for (int x = -1; x <= 1; x++) {
          vec2 c = i0 + vec2(x, y);
          vec4 k = h4(c + 77.);
          vec2 q = p - (c + .5 + (k.xy - .5)*.8)*.38;
          float w = k.z*TAU, k_ = starf(vec2(q.x*cos(w) - q.y*sin(w),
              q.x*sin(w) + q.y*cos(w)), 6., .2 + .1*k.z, .27);
          if (k_ < g && k.w > top) {
            top = k.w;
            e = k_;
            kt = k;
          }
        }
      if (top >= 0.) {
        float c = fill(e, g)*fill(d + .02, g), t = floor(kt.x*3.)*.5;
        s.lit = mix(s.lit, (warm ? TUFTW : TUFTC)*(.88 + .22*t), c);
        s.shade = mix(s.shade, (warm ? TUFTW_ : TUFTC_)*(.86 + .28*t), c);
        s.line = max(s.line, .5*ln(e, .012, g));
      }
    }
    return;
  }
  if (d > .14 + g*2.) return;
  if (of == 16) {
    // Paint rolled on around the ring and walked on since: ragged at the edge,
    // thin in streaks, chipped off, gone from the joints. From afar only its mean.
    float a = atan(p.x*sign(p.y), abs(p.y))*9.87, r = length(p), worn = vn(p*.8 + 3.),
        keep = .8 - .22*worn;
    if (gFine > 0.) {
      float streak = vn(vec2(a*1.1, r*24.)), chip = vn(p*6.5) + .35*vn(p*19.);
      d += gFine*(.03*vn(vec2(a*5., r*17.)) + .012*vn(p*31.) - .012);
      float thin = smoothstep(.3, .62, streak + .55 - .75*worn),
          left = smoothstep(.18, .3, chip - .3*worn + .06);
      keep = mix(keep, (.42 + .58*thin)*left, gFine);
    }
    float c = PAINT*keep*fill(d, g)*(1. - s.line);
    s.lit = mix(s.lit, PAINTED, c);
    s.shade = mix(s.shade, PAINTED_, c);
    return;
  }
  float c = min(fill(d, g), 2.*max(D.w, .004)/g);
  float k = of >= 14 ? .45 : of == 5 ? .6 : 1.;
  if (of == 0 || of == 14) {
    c *= k;
    s.line = max(s.line, c);
    s.shine = max(s.shine*(1. - c), ln(d - .028, .014, g)*sat(-sun*1.7)*.9*k);
  } else if (of == 5) {
    c *= k;
    s.line = max(s.line, c);
    s.shine = max(s.shine*(1. - c), ln(d - .022, .01, g)*sat(-sun*1.7)*.7*k);
  } else if (of == 4 || of == 15) {
    float j = smoothstep(.36, .62, vn(p*vec2(9., 13.)) + .22*vn(p*31.));
    s.shine = max(s.shine, c*(.35 + .55*j)*k);
  } else if (of == 10) {
    vec2 q = D.yz*(d + D.w);
    float d2 = length(q + gSun*.26) - D.w, d3 = length(q - gSun*.2) - D.w, c = fill(d, g),
        rough = .1*(facet(p*2.7) - .5);
    s.lit = mix(s.lit, s.shade, .34*c*fill(-d2 + rough, g));
    s.lit = mix(s.lit, min(s.lit*1.13, 1.), c*fill(-d3 - rough, g));
    s.line = max(s.line, ln(d + rough*.4, .02, g)*sat(sun + .3)*.9);
  } else if (of == 9) {
    float w = facet(p*1.1)*.5;
    d += w - .2;
    inlay(s, fill(d, g), 0., warm ? SANDW : SANDC, warm ? SANDW_ : SANDC_);
    s.line = max(s.line, .35*ln(d + .35, .02, g)*step(.3, w) + .28*ln(d + .8, .018, g));
  } else {
    float e = ln(d, .016, g);
    vec3 a = of == 1 ? BRASS : of == 2 ? ENAMEL : of == 6 ? CLAY : of == 3 ? PALE : of == 13
        ? mix(OLDW, CLAY, .34) : warm ? OLDW : OLDC,
        b = of == 1 ? BRASS_ : of == 2 ? ENAMEL_ : of == 6 ? CLAY_ : of == 3 ? PALE_
        : of == 13 ? mix(OLDW_, CLAY_, .34) : warm ? OLDW_ : OLDC_;
    inlay(s, c, e, a, b);
    if (of == 1) s.shine = max(s.shine, ln(d + D.w*.55, .01, g)*c*sat(sun*1.5));
  }
}

//// detail
{
  vec2 p = vQ.xz;
  vec4 rise = tremor(p);
  if (rise.x > 0.) {
    vec3 to = uCam.xyz - vP;
    vec2 e = to.xz/max(to.y, 1.);
    p += e*tremor(p + e*rise.x).x;
    s.N = normalize(vec3(-rise.y, 1., -rise.z));
  }
  vec2 a = abs(p);
  gX = dFdx(p);
  gY = dFdy(p);
  gPx = max(length(gX), length(gY));
  gFine = sat(1.75 - gPx*52.);
  gSun = normalize(uSun.xz);
  gFoot = 9.;
  {
    float H = uView.y*s.px;
    gBold = 1. - .36*smoothstep(8., 20., H) + .3*smoothstep(38., 62., H);
  }
  bool warm = p.y > 0.;
  float r = max(length(p), 1e-3);
  vec2 toB = vec2(a.x - 45., p.y);
  float rb = max(length(toB), 1e-3), base = rb - 9., bowl = r - 12.,
      alley = max(a.y - 8., a.x - 40.);
  vec2 l = a - vec2(25., 15.5), la = abs(l);
  float rl = length(l), lamp = max(max(la.x, la.y), (la.x + la.y)*.70711) - 3.1;
  vec2 q = vec2(max(a.x - 22., 0.), p.y);
  float ro = max(length(q), 1e-3), v = ro - 20.4, road = abs(v) - 3.4,
      bend = a.x > 22. ? ro/20.4 : 1.;
  vec2 V = vec2(q.x*sign(p.x), p.y)/ro, S = vec2(abs(V.y), -sign(p.y*p.x)*abs(V.x)),
      R = p/r, Q = vec2(-R.y, R.x), Rb = vec2(toB.x*sign(p.x), toB.y)/rb,
      Qb = vec2(-Rb.y, Rb.x);
  float way = a.x > 22. ? sign(p.x)*(22. + atan(q.x, a.y)*20.4) : p.x;
  int zone = base < 0. ? 5 : bowl < 0. ? 4 : lamp < 0. ? 3 : road < 0. ? 2 : alley < 0. ? 1
      : 0;
  Slab b;
  float jw = .03, A = 0., own = 0., bz = p.y;
  vec3 lit = warm ? WILDW : WILDC, shade = warm ? WILDW_ : WILDC_, L2 = lit, S2 = shade;
  if (zone == 2) {
    float k = abs(v) - (3.4 - .27);
    if (k > -.27) {
      float u = way/2.74 + (v > 0. ? .5 : 0.), i = floor(u), m = (u - i - .5)*2.74*bend;
      vec2 e = vec2(1.37*bend - abs(m), .27 - abs(k));
      b = Slab(min(e.x, e.y), e.x < e.y ? S*sign(m) : V*sign(v)*sign(k),
          vec2(i, v > 0. ? 900. : 901.), vec2(m, k), vec2(1.37, .27));
      own = 1.;
    } else if (warm) b = courses(vec2(v + 2.86, way), 3.9, 5.72, 0., 3., V, S);
    else
      b = courses(vec2(v + 2.86, abs(way) + .085*v*v),
          4.1, 5.72, 0., 5., V, normalize(S*sign(way) + .17*v*V));
  } else if (zone == 1) {
    const float B = 2.667, D = .44;
    vec2 c = floor(p/B), m = p - (c + .5)*B, e = abs(m);
    bz = (c.y + .5)*B;
    float d1 = B*.5 - max(e.x, e.y), d2 = (B - D - e.x - e.y)*.70711;
    b = Slab(min(d1, d2), d2 < d1 ? sign(m)*.70711
        : e.x > e.y ? vec2(sign(m.x), 0.) : vec2(0., sign(m.y)), c, m, vec2(B*.5));
    if (d2 < 0.) {
      vec2 z = floor(p/B + .5), n = p - z*B;
      b = Slab((D - abs(n.x) - abs(n.y))*.70711, sign(n)*.70711, z + 300., n, vec2(D*.7));
      own = 1.;
    }
  } else if (zone == 3) {
    float t = lamp + 3.1;
    vec2 n = la.x > la.y ? vec2(1., 0.) : vec2(0., 1.);
    if ((la.x + la.y)*.70711 > max(la.x, la.y)) n = vec2(.70711);
    n *= sign(l)*sign(p);
    vec2 T = vec2(-n.y, n.x);
    float w = dot(l*sign(p), T), y = t < 2.45
        ? min(t - 1.2, 2.45 - t) : min(t - 2.45, 3.1 - t),
        x = t < 2.45 ? t*.41421 - abs(w) : t*.41421 - abs(w);
    x *= .92388;
    b = Slab(min(x, y), x < y ? T*sign(w) : n*(t < 2.45 ? sign(t - 1.82) : sign(t - 2.78)),
        n*3. + (t < 2.45 ? 60. : 70.) + sign(p)*9., vec2(w, t - 1.8), vec2(t*.41421, .6));
    own = t < 2.45 ? 0. : 1.;
  } else if (zone == 5) {
    A = atan(Rb.y, Rb.x)/TAU;
    vec4 k = rb < 4.35 ? vec4(3., 4.35, 16., 0.) : rb < 6.35 ? vec4(4.35, 6.35, 22., .5)
        : rb < 8.35 ? vec4(6.35, 8.35, 28., 0.) : vec4(8.35, 9., 24., .5);
    b = ringed(rb, A, k.x, k.y, k.z, k.w, Rb, Qb);
    bz = sin((b.id.x + .5 - k.w)/k.z*TAU)*(k.x + k.y)*.5;
    b.id += sign(p.x)*50.;
    own = rb > 8.35 ? 1. : 0.;
  } else if (zone == 4) {
    A = atan(p.x, -p.y)/TAU;
    Q = vec2(-R.y, R.x);
    vec4 k = r < 5.25 ? vec4(1.5, 5.25, 16., .5) : r < 8.3 ? vec4(5.25, 8.3, 8., 0.)
        : r < 8.8 ? vec4(8.3, 8.8, 1., 0.) : r < 10.95 ? vec4(8.8, 10.95, 24., 0.)
        : vec4(10.95, 12., 20., .5);
    b = ringed(r, A, k.x, k.y, k.z, k.w, R, Q);
    bz = -cos((b.id.x + .5 - k.w)/k.z*TAU)*(k.x + k.y)*.5;
    if (k.z < 2.)
      b = Slab(min(r - 8.3, 8.8 - r), R*sign(r - 8.55), vec2(1., 777.), vec2(0.), vec2(9.));
  } else if (warm)
    b = courses(p + vec2(0., 1.3), 6.3, 11.4, 1., 9., vec2(1., 0.), vec2(0., 1.));
  else b = crazy(p, 2.9, 17.);
  vec4 o = h4(b.id + float(zone)*37. + (zone == 0 && !warm ? 500. : 0.));
  if (zone == 4 && r > 8.8) o.w = 0.;
  {
    float k = sat(.5 + bz/15. + (o.x - .5)*(zone == 1 ? .34 : .2));
    vec3 old = mix(OLDC, OLDW, k), old_ = mix(OLDC_, OLDW_, k);
    float c;
    c = fill(alley, gPx);
    lit = mix(lit, old, c);
    shade = mix(shade, old_, c);
    c = fill(road, reach(V));
    lit = mix(lit, warm ? HONEY : SLATE, c);
    shade = mix(shade, warm ? HONEY_ : SLATE_, c);
    c = fill(lamp, gPx);
    lit = mix(lit, old*1.03, c);
    shade = mix(shade, old_, c);
    c = fill(min(bowl, base), gPx);
    lit = mix(lit, old, c);
    shade = mix(shade, old_, c);
  }
  if (own > .5) {
    if (zone == 2) {
      lit = warm ? CLAY : LILAC;
      shade = warm ? CLAY_ : LILAC_;
    } else if (zone == 1) {
      lit = ENAMEL;
      shade = ENAMEL_;
    } else {
      lit *= .9;
    }
  }
  lit *= 1. + (o.y - .5)*(own > .5 ? .05 : .075);
  if (o.z > .92 && own < .5 && zone != 4) {
    lit = mix(lit, warm ? CLAY : LILAC, .28);
    shade = mix(shade, warm ? CLAY_ : LILAC_, .28);
  }
  s.lit = lit;
  s.shade = shade;
  s.soft = .4;
  s.h = dot(p, vec2(.8, .6));
  s.dh = reach(vec2(.8, .6));
  s.spec = min(lit*1.1 + .05, 1.);
  gGap = 9.;
  {
    float g = reach(b.n), chip = b.d < .3 && gFine > 0.
        ? .15*gFine*sat(facet(p*1.9 + o.xy*7.)*3.2 - 2.05) : 0., d = b.d - chip,
        sun = dot(b.n, gSun), seam = sat(b.d*2./g);
    s.line = min(fill(d - jw, g), 2.*(jw + chip)/g);
    float rim = d - jw - .034;
    s.lit *= 1. + .045*fill(d - .13 - .07*o.z, g) - .1*fill(rim, g)*sat(-sun*1.6);
    s.shine = ln(rim, .017, g)*sat(sun*1.6)*.9*seam;
    if (!warm && zone != 1 && b.d < .03 + g) {
      float c = ln(b.d, .021, g)*smoothstep(.44, .56, vn(p*.29 + 3.));
      s.line *= 1. - c;
      s.lit = mix(s.lit, ICE, c);
      s.shade = mix(s.shade, ICE_, c);
    }
    if (gFine > 0.) {
      s.line = max(s.line, .42*gFine*fill(ticks(p + o.zw*30., 1.9, .2), gPx));
      if (o.w > .93 && own < .5) {
        float c = crack(b.m, b.h, o.zxyw), k = fill(c, gPx);
        if (zone == 0 || zone == 2) s.line = max(s.line, k);
        else inlay(s, fill(c - .012, gPx), ln(c - .012, .012, gPx), BRASS, BRASS_);
      }
    }
  }
  if (zone == 4) {
    vec3 on = BRASS;
    if (r < 5.25) {
      float t1 = (fract(A*8. + .5) - .5)*TAU/8., t2 = (fract(A*8.) - .5)*TAU/8.;
      vec2 e1 = r*vec2(cos(t1), sin(t1)), e2 = r*vec2(cos(t2), sin(t2));
      float d1 = (abs(e1.y) - .66*(5.05 - e1.x)/3.55)*.983,
          d2 = (abs(e2.y) - .52*(3.95 - e2.x)/2.45)*.978;
      bool big = d1 < 0.;
      float d = big ? d1 : d2, t = big ? t1 : t2, g = gPx;
      if (d < g && r > 1.5) {
        vec2 ax = R*cos(t) - Q*sin(t), n = vec2(-ax.y, ax.x)*sign(t);
        bool day = dot(n, gSun) > 0.;
        float c = fill(d, g);
        inlay(s, c, 0., day ? PALE : mix(ENAMEL, OLDC, .3), day ? PALE_ : ENAMEL_);
        s.line = max(s.line*(1. - c), max(ln(d, .02, g), ln(big ? e1.y : e2.y, .014, g)*c));
        s.shine *= 1. - c;
      } else s.line = max(s.line, ln(min(d1, d2), .02, g));
      if (r < 1.62) {
        float c = fill(r - 1.5, reach(R));
        s.lit = mix(s.lit, mix(OLDC, OLDW, .5)*1.05, c);
        s.shade = mix(s.shade, mix(OLDC_, OLDW_, .5), c);
        s.line *= 1. - c;
        s.shine *= 1. - c;
        s.line = max(s.line, ln(r - 1.5, .02, reach(R)));
        float w = ln(r - 1.36, .035, reach(R));
        inlay(s, w, 0., BRASS, BRASS_);
      }
    } else if (r < 8.3) {
      float t = (fract(A*8. + .5) - .5)*TAU/8., i = mod(floor(A*8. + .5), 8.);
      vec2 c = vec2(r*sin(t), r*cos(t) - 6.8);
      float e = length(c), g = gPx, k = cos(i*TAU/8.), x = i < 4. ? -c.x : c.x,
          y = sqrt(max(.94*.94 - c.y*c.y, 1e-4)), face = -(x + k*y);
      float in_ = fill(e - .94, g);
      if (e < 1.3) {
        float past = sat((uDial.x*8. - i)*3.);
        inlay(s, in_, 0., ENAMEL, ENAMEL_);
        float m = in_*fill(face, max(grad(face), 1e-4));
        if (abs(k) < .99 || k > 0.)
          inlay(s, m, 0., mix(PALE, on, past), mix(PALE_, BRASS_, past));
        s.line = max(s.line, ln(e - .94, .022, g));
        float w = ln(e - 1.09, .034, g);
        inlay(s, w, 0., BRASS, BRASS_);
        s.line = max(s.line, ln(e - 1.145, .012, g));
      }
    } else if (r < 8.8) {
      float u = A*64., i = floor(u + .5), t = (u - i)*TAU/64.*r, g = reach(Q);
      bool big = mod(i, 8.) < .5;
      float gr = reach(R), len_ = fill(abs(r - 8.55) - (big ? .19 : .11), gr);
      s.lit = s.lit*.95;
      s.line = max(s.line, ln(t, big ? .034 : .018, g)*len_);
      float h = uDial.x, past = fill((A - h)*TAU*r, g)*step(.0005, h),
          w = ln(r - 8.55, .045, gr)*past;
      inlay(s, w, 0., on, BRASS_);
    }
    if (r > 5.2 && r < 11.2) {
      float w = max(max(ln(r - 5.25, .042, reach(R)), ln(r - 8.3, .036, reach(R))),
          max(ln(r - 8.8, .036, reach(R)), ln(r - 10.95, .042, reach(R))));
      inlay(s, w, 0., BRASS, BRASS_);
    }
    if (r > 5. && r < 9.4) {
      float d = length(p - 8.55*vec2(sin(uDial.x*TAU), -cos(uDial.x*TAU))),
          k = step(.0005, uDial.x);
      if (d < .5) {
        inlay(s, fill(d - .2, gPx)*k, ln(d - .2, .02, gPx)*k, on, BRASS_);
      }
    }
  }
  if (zone == 1) {
    if (own > .5) {
      if (gPx < .045) {
        float g = gPx, k = fill(starf(b.m, 4., .27, .3), g);
        s.lit = mix(s.lit, BRASS, k);
        s.shade = mix(s.shade, BRASS_, k);
      }
    }
    if (a.y < .9) {
      const float B = 2.667;
      float i = floor(p.x/B + .5);
      vec2 c = p - vec2(i*B, 0.);
      float e = length(c), g = gPx;
      if (e < .9) {
        {
          float o_ = fill(e - .7, g);
          s.lit = mix(s.lit, mix(OLDC, OLDW, .5), o_);
          s.shade = mix(s.shade, mix(OLDC_, OLDW_, .5), o_);
          s.line *= 1. - o_;
          s.shine *= 1. - o_;
        }
        float in_ = fill(e - .62, g), k = clamp((abs(i) - 9.)/4., -1., 1.), x = c.x*sign(i),
            face = -(x + k*sqrt(max(.62*.62 - c.y*c.y, 1e-4)));
        inlay(s, in_, 0., ENAMEL, ENAMEL_);
        inlay(s, in_*fill(face, max(grad(face), 1e-4))*step(-.99, k), 0., PALE, PALE_);
        inlay(s, ln(e - .66, .03, g), 0., BRASS, BRASS_);
        s.line = max(s.line, ln(e - .71, .012, g));
      }
    }
    float g = reach(vec2(0., 1.)), w = max(ln(a.y - 7.8, .04, g), ln(a.y - 7.58, .018, g));
    inlay(s, w, 0., BRASS, BRASS_);
  }
  if (zone == 5) {
    float g = reach(Rb), w = max(ln(rb - 4.35, .036, g), ln(rb - 8.35, .04, g));
    inlay(s, w, 0., BRASS, BRASS_);
  }
#define MARK(of, D, seed) mark(s, of, D, seed, p, warm);
  vec4 here = rec(square(p));
  DRAWINGS(p, here, MARK) if (here.z > 0. && gGap > .33) {
    float g = gPx, near_ = 9., dt = 9., kt = 1.;
    vec2 n0 = vec2(0.), nt = n0;
    int i0 = int(here.x + here.y*2.), n = i0 + int(here.z);
    for (int i = i0; i < n; i++) {
      vec4 k = rec(i);
      vec2 q = p - k.xy;
      float l = max(length(q), 1e-4), d = l - k.z;
      if (d < near_) {
        near_ = d;
        n0 = q/l;
      }
      if (d < g*.5 && dt > 8.) {
        dt = d;
        nt = q/l;
        kt = k.w;
        if (d < -g) break;
      }
    }
    if (near_ < .2) {
      float in_ = fill(near_, g), away_ = sat(-dot(n0, gSun));
      s.line = max(s.line, .62*fill(near_ - .025 - .085*away_, g)*(1. - in_));
      if (in_ > 0.) {
        bool rough = kt > 1.5;
        vec3 A1 = (warm ? MOSSW : MOSSC)*(rough ? kt - 2. : kt),
            A2 = warm ? MOSSW_ : MOSSC_;
        s.lit = mix(s.lit, A1, in_);
        s.shade = mix(s.shade, A2, in_);
        s.line *= 1. - in_;
        s.shine *= 1. - in_;
        s.soft = mix(s.soft, .85, in_);
        s.spec = mix(s.spec, A1*1.16 + .03, in_);
        float side = dot(nt, gSun), w = .034*sat(.35 - side*1.1);
        if (dt < -g) s.line = max(s.line, in_*.75*min(fill(-dt - w, g), 2.*w/g));
        s.shine = max(s.shine, in_*.8*ln(dt + .085, .016, g)*sat(side*2.4 - 1.1));
        if (rough && gFine > 0.)
          s.line = max(s.line, in_*.5*gFine*fill(ticks(p + 7., .62, .3), g));
      }
      for (int i = n; i < n + int(here.w); i++) {
        vec4 k = rec(i);
        vec2 z = p - k.xy;
        float d = starf(z, 5., k.z, .6), c = fill(d, g), core = fill(length(z) - .044, g);
        vec3 F = warm ? (k.w > .5 ? vec3(.9412, .8627, .6824) : vec3(.902, .698, .2824))
            : (k.w > .5 ? vec3(.7529, .6902, .902) : vec3(.8471, .8745, .9176)),
            F_ = warm ? vec3(.6471, .4157, .5255) : vec3(.4157, .3843, .7216);
        s.line = max(s.line*(1. - c), .9*ln(d - .014, .018, g));
        s.lit = mix(s.lit, mix(F, warm ? CLAY : BRASS, core), c);
        s.shade = mix(s.shade, F_, c);
        s.shine *= 1. - c;
      }
    }
  }
  {
    vec2 z = p - uSlime(0).xy;
    float l_ = length(z), e = l_ - uSlime(0).z;
    if (abs(e) < .3) {
      float t = fract((atan(z.x, z.y) - uSlime(1).x)*uSlime(0).w/TAU)*TAU*uSlime(0).z;
      if (t < uSlime(1).y) {
        e += .04*sin(t*2.3) + .02*sin(t*5.1);
        float g = gPx, w = .085*smoothstep(0., 1.4, t)*(.85 + .15*sin(t*3.7)),
            c = min(fill(abs(e) - w, g), 2.*w/g), k = vn(vec2(t*2.1, 3.));
        s.lit = mix(s.lit, min(s.lit*1.07 + .04, 1.), c);
        s.shine = max(s.shine*(1. - c), c*smoothstep(.4,
            .55, k)*(ln(abs(e) - w*.55, .016, g)));
        if (gNight) s.glow = max(s.glow, .3*c*smoothstep(.45, .8, k));
      }
    }
  }
  if (gFoot < .6) {
    s.shut = max(s.shut, fill(gFoot - .055 - .05*facet(p*3.1), gPx));
    s.dark += .25*fill(gFoot - .3, gPx);
    s.tone = max(s.tone, .3*fill(gFoot - .2 - .1*facet(p*2.3), gPx));
  }
  for (int i = 0; i < 12; i++) {
    vec4 w = uWound(i);
    if (w.z == 0.) break;
    vec2 z = p - w.xy;
    float R0 = abs(w.z), e = length(z);
    if (e > R0*1.25) continue;
    float an = atan(z.y, z.x)/TAU, k_ = floor(w.w)*.01, sd = fract(w.w)*91.;
    float g = gPx;
    if (w.z > 0.) {
      const float N = 9.;
      float d = 9., u = an*N + sd*.077, i0 = floor(u);
      for (int j = 0; j < 2; j++) {
        float n = i0 + float(j), id = mod(n + 90., N) + sd,
            off = (h1(vec2(id, 5.)) - .5)*.55, k = e*1.25 + id*3.7,
            zz = (mix(h1(vec2(floor(k), id)), h1(vec2(floor(k) + 1., id)), fract(k))
            - .5)*.62/(1. + e*.55), len_ = R0*(.55 + .5*h1(vec2(id, 9.)));
        float across = abs(u - n - off - zz)*TAU/N*e;
        d = min(d, max(across - .085*k_*sat(1.05 - e/len_)*(.45 + .55*sat(e*.9)),
            (e - len_)*.6));
      }
      float ringA = R0*(.34 + .1*(h1(vec2(i0, sd)) - .5) + .05*(zig(an*31. + sd) - .5)),
          ringB = R0*(.62 + .16*(h1(vec2(i0, sd + 4.)) - .5) + .05*(zig(an*47. + sd) - .5));
      d = min(d, abs(e - ringA) - .035*k_);
      if (h1(vec2(i0, sd + 2.)) > .45) d = min(d, abs(e - ringB) - .024*k_);
      float c = fill(d, g)*sat(k_*4.);
      s.line = max(s.line, c);
      s.shine = max(s.shine*(1. - c), ln(d - .04, .018, g)*.8*k_*step(e, R0));
      s.lit *= 1. - .07*k_*fill(e - ringA, g);
    } else {
      float n = 34., u = an*n + sd*.31, k = floor(u + .5),
          len_ = R0*(.45 + .55*h1(vec2(mod(k, n), sd))), t = (u - k)/n*TAU*e,
          wd = .16*sat(1. - e/len_)*min(1., e*1.6)*k_;
      float c = max(fill(abs(t) - wd, g), fill(e - R0*k_*(.26 + .08*zig(an*19. + sd)), g));
      s.lit = mix(s.lit, s.shade*.8, c*.56);
      s.shade = mix(s.shade, s.shade*.55, c*.5);
      s.shine *= 1. - c;
    }
  }
  {
    vec2 w = (a - vec2(26., 25.5))*sign(p);
    const float R = 1.25, DEEP = 1.6;
    if (dot(w, w) < R*R) {
      vec3 D = normalize(vP - uCam.xyz);
      float A_ = dot(D.xz, D.xz), B_ = dot(w, D.xz),
          y = -D.y*(-B_ + sqrt(max(B_*B_ - A_*(dot(w, w) - R*R), 0.)))/max(A_, 1e-5),
          g = s.px*1.25;
      int v = p.x < 0. ? (p.y < 0. ? 0 : 2) : (p.y < 0. ? 3 : 1);
      s.line = 0.;
      s.shine = 0.;
      s.shut = 0.;
      s.tone = 0.;
      s.soft = .3;
      s.dh = g;
      if (y < DEEP) {
        vec2 H = w + D.xz*(y/-D.y);
        float an = atan(H.x, H.y)/TAU, row = floor(y/.4),
            t = fract(an*11. + .5*mod(row, 2.)) - .5;
        s.lit = (warm ? SANDW : SANDC)*(.8 - .1*row);
        s.shade = (warm ? SANDW_ : SANDC_)*(.78 - .16*row);
        s.h = y*1.4;
        s.dh = g*1.4;
        s.dark = .12 + .1*row;
        s.line = max(fill(abs(fract(y/.4 + .5) - .5)*.4 - .022, g),
            fill((.5 - abs(t))/11.*TAU*R - .02, g));
        s.shut = fill(R - length(H + uSun.xz*(y/uSun.y)), g*2.);
      } else {
        vec2 P = w + D.xz*(DEEP/-D.y);
        float q_ = max(length(P), 1e-3), u = (atan(P.x, P.y) + uBlow(v).z + .75*q_)/TAU*5.,
            k = abs(fract(u) - .5)/5.*TAU*q_, c =
            max(fill(k - .185 - .22*q_, g), max(fill(q_ - .24, g), fill(1.12 - q_, g)));
        s.glow = 1.;
        s.lit = mix(mix(vec3(.9412, .6902, .298), vec3(1., .851, .549), fill(q_ - .78, g)),
            mix(vec3(.3569, .2, .3137), vec3(.4902, .2902, .3451),
            max(fill(q_ - .15, g), fill(k - .1 - .12*q_, g)*step(.24, q_)*step(q_, 1.12))),
            c);
      }
    }
  }
  if (gNight && rise.w > .25) {
    mainLight(vP);
    float k = fill(.36 - rise.w, grad(rise.w))*sat(gEdge*8. + .5);
    s.glow = max(s.glow, k*.85);
    s.lit = mix(s.lit, vec3(.27, .22, .53), k);
  }
}
