// Paving stones that jump, tip or were struck.
// PLAIN
// Numbers: 0 uFrame (24), 24 uHit (8), 32 uThud (3), 35 uHitOn (2).
//// head
#include "tiles.glsl"

#define uFrame(i) NUMBER(0 + (i))
#define uHit(i) NUMBER(24 + (i))
#define uThud(i) NUMBER(32 + (i))
#define uHitOn(i) NUMBER(35 + (i)/4)[(i)%4]
const vec3 HOT = vec3(1., .9647, .8118), BRASS = vec3(.949, .7333, .2275),
    BRASS_ = vec3(.7333, .4157, .1804);

vec4 carved(vec2 w, int k) {
  vec4 D0 = vec4(9., 0., 1., 0.);
#define TAKE(of, D, seed) D0 = D;
  DRAWINGS(w, rec(25920 + k), TAKE) return D0;
}

float seg_(vec2 p, vec2 a, vec2 b) {
  vec2 v = b - a;
  return length(p - a - v*clamp(dot(p - a, v)/dot(v, v), 0., 1.));
}

float bow_(vec2 p, vec2 c, float r, float from, float to) {
  p -= c;
  float m = (from + to)*.0087266, h = (to - from)*.0087266;
  vec2 q = vec2(cos(m)*p.x + sin(m)*p.y, abs(cos(m)*p.y - sin(m)*p.x));
  return atan(q.y, q.x) < h ? abs(length(q) - r) : length(q - r*vec2(cos(h), sin(h)));
}

float ringing(vec3 P, int id) {
  float b = 0.;
  for (int i = 0; i < 8; i++) {
    vec4 h = uHit(i);
    if (h.w <= 0. || int(uHitOn(i)) != id) continue;
    const float FAR = 11., HURRY = 3.1;
    float d = distance(P.xz, h.xy), front = FAR*(1. - exp(-h.z*HURRY));
    if (d > front || d > FAR*.98) continue;
    float lit = -log(1. - d/FAR)/HURRY;
    b = max(b, h.w*exp(-d*.17)*exp(-(h.z - lit)*5.5)*smoothstep(0., .45, front - d));
  }
  return b;
}

//// detail
{
  bool warm = (m & 1) == 0;
  vec2 q = vX.zw;
  vec2 sun = normalize(uSun.xz);
  if (m < 4) {
    vec4 F = uFrame(min(id, 23));
    bool wall = id < 16;
    if (m < 2) {
      float k = floor(vX.x/50. + .5);
      vec4 o = h4(vec2(float(id)*7. + k, k*3. + 11.));
      s.lit *= .955 + .075*o.x;
      s.soft = .3;
      s.spec = min(s.lit*1.08 + .06, 1.);
      if (vO.y > .97) {
        vec2 jX = dFdx(q), jY = dFdy(q);
        float g = max(length(jX), length(jY)),
            e = wall ? 1. - length(vec2(max(abs(q.x) - F.z, 0.), q.y)) : 1. - q.y,
            big = step(abs(q.x), 1.16)*(wall ? 1. : 0.);
        s.line = max(s.line, .8*fill(ticks(q + o.zw*30., 1.05, .34*(1. - big)), g));
        if (o.w > .62 && big < .5 && wall)
          s.line = max(s.line, fill(crack(vec2(fract(q.x*.4) - .5, q.y)*vec2(2.5, 1.),
              vec2(1.25, 1.), o.yxwz), g));
        float b = e < .3 ? ringing(vP, id) : 0., w = ln(e - .125, .028 + .06*min(b, 1.), g);
        s.lit = mix(s.lit, BRASS, w);
        s.shade = mix(s.shade, BRASS_, w);
        s.line = max(s.line, .8*ln(e - .168 - .06*min(b, 1.), .01, g))*(1. - w);
        s.shine *= 1. - w;
        if (b > 0.) {
          s.lit = mix(s.lit, HOT, min(b, 1.)*w);
          s.glow = max(s.glow, min(b*1.3, 1.)*w);
        }
        vec2 l = vec2(dot(sun, F.xy), dot(sun, vec2(F.y, -F.x)));
        if (big > .5) {
          const float R = .735;
          vec2 z = q/R;
          if (F.w != 0.) {
            z = F.w*vec2(z.y, -z.x);
            l = F.w*vec2(l.y, -l.x);
          }
          float r = length(z), gg = g/R;
          vec2 zX = dFdx(z), zY = dFdy(z);
          s.line = max(s.line, ln(r - 1.165, .02, gg));
          s.shine = max(s.shine, ln(r - 1.2, .012, gg)*sat(dot(z/r, -l)*1.6));
          s.line = max(s.line, ln(r - 1.24, .008, gg));
          if (r < 1.12) {
            vec4 D = carved(z, id), E = carved(z + l*.105, id);
            float gd = length(vec2(dot(D.yz, zX), dot(D.yz, zY))),
                ge = length(vec2(dot(E.yz, zX), dot(E.yz, zY))), c = fill(D.x, gd);
            s.lit = mix(s.lit, mix(s.lit, s.shade, .2), c);
            s.shut = max(s.shut, c*fill(-E.x, ge));
            s.line = max(s.line, .55*ln(D.x, .012, gd));
            s.shine = max(s.shine*(1. - c), ln(D.x - .03, .017, gd)*sat(-dot(D.yz, l)*1.8));
            s.dark += .25*c;
          }
        } else if (!wall && o.y > .52) {
          vec2 z = q + vec2(0., .1);
          float gg = g, r = length(z), d = o.z < .3
              ? starf(z, 8., .46, .42) : o.z < .55
              ? max(r - .44, .4 - length(z - vec2(.17, .06))) : o.z < .8
              ? abs(r - .34) - .055 : (abs(z.x)*.8 + abs(z.y) - .42)*.78;
          float c = fill(d, gg);
          vec2 z2 = z + l*.07;
          float r2 = length(z2), d2 = o.z < .3
              ? starf(z2, 8., .46, .42) : o.z < .55
              ? max(r2 - .44, .4 - length(z2 - vec2(.17, .06))) : o.z < .8
              ? abs(r2 - .34) - .055 : (abs(z2.x)*.8 + abs(z2.y) - .42)*.78;
          s.lit = mix(s.lit, mix(s.lit, s.shade, .18), c);
          s.shut = max(s.shut, c*fill(-d2, gg));
          s.line = max(s.line, .5*ln(d, .01, gg));
        }
      }
    } else {
      float row = q.y < .34 ? 0. : q.y < 1.1 ? 1. : 2.,
          y0 = row < .5 ? 0. : row < 1.5 ? .34 : 1.1,
          y1 = row < .5 ? .34 : row < 1.5 ? 1.1 : 2.02, W = row < .5 ? 2.3 : 1.55 + .25*row,
          x = q.x/W + h1(vec2(row, float(id) + 5.))*3., i = floor(x);
      float j0 = i + .34*(h1(vec2(i, row*7. + float(id))) - .5),
          j1 = i + 1. + .34*(h1(vec2(i + 1., row*7. + float(id))) - .5);
      if (x < j0) {
        j1 = j0;
        j0 = i - 1. + .34*(h1(vec2(i - 1., row*7. + float(id))) - .5);
        i -= 1.;
      } else if (x > j1) {
        j0 = j1;
        i += 1.;
        j1 = i + 1. + .34*(h1(vec2(i + 1., row*7. + float(id))) - .5);
      }
      vec4 o = h4(vec2(i, row*13. + float(id)*3.));
      float dx = min(x - j0, j1 - x)*W, dy = min(q.y - y0, y1 - q.y), gx = grad(q.x),
          gy = grad(q.y), chip = .1*sat(facet(vec2(q.x, q.y)*3.1 + o.xy*9.)*3. - 1.95),
          d = min(dx, dy) - chip, g = dx < dy ? gx : gy;
      s.lit *= .955 + .075*o.x;
      s.soft = .3;
      s.spec = min(s.lit*1.08 + .05, 1.);
      s.line = max(s.line, fill(d - .02, g));
      s.shine = max(s.shine*.6, ln(y1 - q.y - .045 - chip, .012, gy)*step(dy, dx)*.8);
      s.line = max(s.line, .8*fill(ticks(q + o.zw*20., .95, .3), max(gx, gy)));
      s.shut = max(s.shut, fill(1.955 - q.y, gy));
      if (abs(q.y - 1.1) < .62) {
        float b = min(ringing(vP, id), 1.);
        if (b > 0.) {
          float c = fill(abs(q.y - 1.1) - .1 - .48*b, gy)*(1. - s.line);
          s.lit = mix(s.lit, HOT, .55*c);
          s.glow = max(s.glow, .8*c);
        }
      }
    }
    for (int i = 0; i < 3; i++) {
      vec4 t = uThud(i);
      if (int(t.w) != id) continue;
      vec3 d = vP - vec3(t.x, 2.2, t.y);
      float e = length(d);
      if (e > 2.6) continue;
      vec2 T = normalize(vec2(-uFrame(id).y, uFrame(id).x));
      vec2 f = uFrame(id).xy;
      float a = atan(dot(d.xz, f), abs(dot(d.xz, T)) + abs(d.y)*sign(d.y + 1e-3))/TAU,
          open_ = 1. - smoothstep(16., 24., t.z);
      const float N = 11.;
      float u_ = a*N + t.x*3.7, i0 = floor(u_), best = 9.;
      for (int j = 0; j < 2; j++) {
        float n = i0 + float(j), c = mod(n + 110., N),
            off = (h1(vec2(c, 5. + t.y)) - .5)*.6, k = e*2.1 + c*3.7,
            zz = (mix(h1(vec2(floor(k), c)), h1(vec2(floor(k) + 1., c)), fract(k))
            - .5)*.7/(1. + e*.8), L = open_*(1. + 1.4*h1(vec2(c, 9. + t.x)));
        best = min(best, max(abs(u_ - n - off - zz)*TAU/N*e - .055*sat(1.1 - e/max(L, .01)),
            (e - L)*.6));
      }
      best = min(best, max(abs(e - .52*open_ - .1*(facet(vec2(a*20., t.x)) - .5)) - .022,
          .1 - open_));
      float g = s.px*1.2;
      s.line = max(s.line, fill(best, g));
    }
  } else if (id >= 32 && id < 64) {
    int pair = id - 32;
    vec2 qX = dFdx(q), qY = dFdy(q);
    float g = max(length(qX), length(qY)), r = length(q), a_ = atan(q.x, q.y);
    s.soft = .3;
    if ((m == 14 || m == 15) && vO.y > .05 && pair != 3) {
      float d = length(q - vec2(.05, .03)) - .175;
      for (int k = 0; k < 2; k++) {
        float n = k == 0 ? 6. : 10., R = k == 0 ? .485 : .81,
            u = a_/TAU*n + (k == 0 ? .3 : .8), i = floor(u);
        vec4 o = h4(vec2(mod(i, n), float(k) + 60.));
        float w = (i + .5 + (o.x - .5)*.36 - (k == 0 ? .3 : .8))/n*TAU;
        vec2 c = (R + (o.y - .5)*.09)*vec2(sin(w), cos(w));
        d = min(d, length(q - c) - (k == 0 ? .095 + .045*o.z : .052 + .034*o.z));
      }
      float c = fill(d, g);
      s.lit = mix(s.lit, warm ? vec3(.9725, .9098, .7686) : vec3(.902, .8863, .9647), c);
      s.shade = mix(s.shade, warm ? vec3(.702, .5686, .7686) : vec3(.5529, .5255, .7843),
          c);
      s.line = max(s.line*(1. - c), .8*ln(d - .012, .012, g));
      s.tone *= 1. - c;
    } else if (m == 13) {
      float R = r + .022*sin(a_*3. + 1.) + .012*sin(a_*7.), y = R*13. + .35*sin(a_*2.),
          split = abs(a_ - 1.05 - .1*sin(r*17.))*r - .03*smoothstep(.1, .62, r);
      s.line = max(s.line, .55*bars(y, .075 + .05*h1(vec2(floor(y + .5), 3.))));
      s.line = max(s.line, fill(max(split, .1 - r), g)*step(r, .66));
      vec2 z = q - vec2(-.17, -.06);
      z.x = abs(z.x);
      float heart = max(length(vec2(z.x - .062, z.y - .045)) - .088, -9.);
      heart = min(heart, max((z.x + .86*(-z.y) - .15)*.76, z.y - .05));
      float k = fill(abs(heart) - .013, g), arrow =
          min(seg_(q, vec2(-.4, -.2), vec2(-.255, -.115)),
          seg_(q, vec2(-.09, -.012), vec2(.07, .085))) - .012;
      s.line = max(s.line*(1. - fill(abs(heart) - .05, g)*.8), max(k, fill(arrow, g)));
    } else if (pair == 4 && m <= 11 && m >= 10) {
      vec2 e = vec2(abs(q.x), q.y), h = vec2(q.x/.66, (q.y + .06)/.8);
      float skin = length(h), d = 9.;
      d = min(d, bow_(e, vec2(.285, .235), .155, 212., 338.) - .017);
      d = min(d, bow_(e, vec2(.285, .125), .235, 48., 128.)
          - .026*sat(1.6 - abs(e.x - .285)*4.));
      for (int i = 0; i < 3; i++) {
        float w = (236. + 32.*float(i))*.0174533;
        vec2 t = vec2(cos(w), sin(w));
        d = min(d, seg_(e, vec2(.285, .235) + t*.165, vec2(.285, .235) + t*.215) - .009);
      }
      d = min(d, seg_(q, vec2(-.045, .24), vec2(-.095, -.075)) - .013);
      d = min(d, bow_(q, vec2(-.03, -.085), .066, 170., 330.) - .015);
      d = min(d, bow_(q, vec2(0., -.2), .185, 226., 314.) - .017);
      d = min(d, bow_(q, vec2(0., -.385), .085, 215., 325.) - .01);
      d = min(d, bow_(e, vec2(.16, -.315), .045, 300., 420.) - .01);
      d = min(d, max(abs(skin - 1.)*.66 - .012, -q.y - .42));
      if (skin > 1. && r < .97) {
        float n = 19., u = a_/TAU*n, i = floor(u);
        vec2 c = .885*vec2(sin((i + .5)/n*TAU), cos((i + .5)/n*TAU)), z = q - c;
        float l = length(z), w = atan(z.x, z.y)/TAU;
        d = min(d, max(abs(fract(l*15. - w + h1(vec2(i, 2.))) - .5)/15. - .011, l - .115));
      }
      vec2 k = q - vec2(.2, .52);
      d = min(d, max(abs(k.x + k.y*.35 + .05*(facet(vec2(k.y*9., 3.)) - .5)*2.)
          - .016*sat(1. - abs(k.y)*2.8), abs(k.y) - .33));
      s.line = max(s.line, fill(d, g));
      s.shine = max(s.shine, .7*ln(d - .018,
          .01, g)*step(0., -vO.x*sun.x - vO.z*sun.y + .15));
    } else if (pair == 5 && vP.y > .66 && r < .42) {
      vec2 e = vec2(abs(q.x + .02), q.y);
      float d = min(length(e - vec2(.105, .075)) - .026,
          bow_(e, vec2(0., .02), .15, 215., 325.) - .013);
      s.line = max(s.line, fill(d, g));
    } else if (m == 19) {
      float y = r*8. - .8*sin(a_*2.);
      s.lit = mix(s.lit, vec3(.7255, .8627, .9176), .8*bars(y, .06));
      s.shine = max(s.shine, fill(length((q - sun*.34)*vec2(1., 1.6)) - .11, g));
      s.line = max(s.line, ln(r - .795, .012, g));
    }
  } else if (m == 4) {
    metal(s, 1.);
    s.soft = .5;
    float b = ringing(vP, id);
    if (b > 0.) {
      s.lit = mix(s.lit, HOT, min(b, 1.));
      s.glow = max(s.glow, min(b*1.4, 1.));
      s.line *= 1. - min(b, 1.);
    }
  } else if (m == 5) metal(s, .7);
  else if (m == 20) {
    float u_ = vX.z*2.6, g = grad(u_), t = abs(fract(u_) - .5);
    float c = fill(.3 - t, g);
    s.lit = mix(s.lit, vec3(.9098, .8235, .6353), c);
    s.shade = mix(s.shade, vec3(.6157, .498, .6588), c);
    s.line = max(s.line, .5*ln(t - .3, .02, g));
    s.soft = .5;
  } else if (m == 22) {
    float v_ = vX.w/.9236, u_ = vX.z, gv = grad(v_),
        c = fill(abs(fract(v_ + .1) - .5) - .1, gv);
    s.lit = mix(s.lit, vec3(.9529, .8784, .7059), c);
    s.shade = mix(s.shade, vec3(.6902, .5608, .7529), c);
    s.line = max(s.line, max(.6*ln(abs(fract(v_ + .1) - .5) - .1, .018, gv),
        .45*bars(u_*13., .1)));
    s.soft = .4;
  } else if (m == 21) s.soft = .7;
}
