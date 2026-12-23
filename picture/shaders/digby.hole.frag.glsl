// Digby's holes: a screw-shaped pit, or a trench cut along a line.
// It is seen into: a ray looks for the wall or the stair that it meets.
#include "hole.glsl"
layout(location = 0) out vec4 oCol;
layout(location = 0) in vec3 vP;
layout(location = 1) in vec2 vQ;
layout(location = 2) flat in vec4 vA;
layout(location = 3) flat in vec4 vB;
layout(location = 4) flat in vec4 vC;
layout(location = 5) flat in vec4 vD;
layout(location = 6) flat in vec3 vS;
const vec3 EARTH = vec3(.6627, .4431, .2902), EARTHD = vec3(.4157, .2353, .2824),
    LOAM = vec3(.4863, .2902, .2196), LOAMD = vec3(.2549, .1412, .2667),
    CLAY = vec3(.4275, .3529, .5255), CLAYD = vec3(.2118, .1647, .3608),
    BONE = vec3(1., .9412, .8118), BONED = vec3(.7176, .6235, .8471);

float px, fine;
vec3 gL;
bool gDark;

Surf earth(vec3 P, vec3 N, vec3 lit, vec3 shade) {
  Surf s = bare(P, N, gL);
  s.px = s.dh = px;
  s.h = P.y;
  s.lit = lit;
  s.shade = shade;
  return s;
}

vec3 printed(Surf s) {
  float f = 1. - sat((dot(s.N, s.L) - .1)/.4);
  return press(s, .6*f*f + s.tone);
}

void stone(inout Surf s, bool cold) {
  s.lit = cold ? vec3(.6157, .698, .8118) : vec3(.9412, .8118, .5961);
  s.shade = cold ? vec3(.3098, .3647, .6275) : vec3(.6039, .4353, .7059);
}

const float LIP = .26, STEP = .56;
float R, wide, K;

float rim(vec2 h) {
  vec2 u = h/max(length(h), 1e-4);
  return R*(1. + .055*facet(u*2.7 + vA.w*50.) + .03*facet(u*7.3 + vA.w*30.));
}

// Along the stair: whole numbers are the edges between two rounds of it.
float stair(vec2 h, float l) {
  return (R - l)/wide - atan(h.x, h.y)/TAU - vB.z;
}

float step_(float n, vec2 h) {
  return K*min(LIP + STEP*max(n + atan(h.x, h.y)/TAU + vB.z, 0.), vB.w);
}

float down(vec2 h) {
  float l = length(h);
  return l > rim(h) ? 0. : step_(floor(stair(h, l)), h);
}

void screw(vec2 q) {
  K = vB.y;
  float deepens = smoothstep(.02, .2, K);
  R = vA.z;
  wide = STEP*R/max(vB.w - LIP, .1);
  float l = length(q), d = l - rim(q);
  bool cold = vP.z < 0.;
  if (K > .004 && d < 0.) {
    vec3 D = normalize(vP - uCam.xyz);
    vec2 g = D.xz/-D.y, h = q;
    const int N = 26;
    float all = K*vB.w + .02, a = 0., b = 0., was = stair(q, l), lip = 9.;
    for (int i = 1; i <= N; i++) {
      b = all*float(i)/float(N);
      h = q + g*b;
      float v = stair(h, length(h)), n = floor(was);
      if (v - was > 0. && v - was < .5 && floor(v) > n) {
        float e = mix(a, b, (n + 1. - was)/(v - was));
        lip = min(lip, step_(n, q + g*e) - e);
      }
      if (down(h) <= b) break;
      a = b;
      was = v;
    }
    for (int i = 0; i < 6; i++) {
      float m = .5*(a + b);
      if (down(q + g*m) <= m) b = m;
      else a = m;
    }
    h = q + g*b;
    float y = b, lh = length(h), at = down(h);
    bool wall = y - at > .012 && down(q + g*a) - a > .012;
    vec3 P = vec3(vA.x + h.x, -y, vA.y + h.y),
        N3 = wall ? normalize(vec3(-h.x, 0., -h.y)) : vec3(0., 1., 0.);
    float v = stair(h, lh), u = fract(v), n = floor(v), deep = y/max(K, .01);
    bool top = wall ? deep < LIP : n + atan(h.x, h.y)/TAU + vB.z <= 0.;
    Surf s = earth(P, N3, wall ? LOAM : EARTH, wall ? LOAMD : EARTHD);
    vec3 lit = s.lit, shade = s.shade;
    stone(s, cold);
    if (!top) {
      s.lit = mix(s.lit, lit, deepens);
      s.shade = mix(s.shade, shade, deepens);
    }
    float up = y/max(gL.y, .1);
    vec2 sky = h + gL.xz*up;
    float shut = rim(sky) - length(sky);
    s.shut = clamp(.5 - shut/max(px*1.6, 1e-3), 0., 1.);
    float brink = 9.;
    if (wall) {
      s.h = y*1.7 + .4*facet(vec2(atan(h.x, h.y)*R*1.4, y*2.));
      s.dh = px*1.9;
      s.dark = .22;
      s.tone = .16;
    } else {
      float e = (1. - u)*wide, f = u*wide;
      brink = e;
      s.h = lh*1.3;
      s.dh = px*1.4;
      s.dark = .1;
      s.line = max(fill(e - 1.5*fine*px, px*1.2), fill(f - .9*fine*px, px*1.2));
      float bits = facet(h*2.6 + vA.w*40.);
      s.line = max(s.line, .55*fill(abs(bits - .5) - .012,
          px*2.6)*step(.09, e)*step(.05, f));
      s.shine = fill(abs(e - .085) - .022, px*1.1);
    }
    vec3 col = printed(s);
    if (gDark)
      col = mix(vec3(.13, .106, .31), mix(mix(vec3(.05, .028, .13), col, wall ? .5 : .34),
          vec3(.44, .36, .74), .75*fill(abs(brink - .07) - 1.1*fine*px, px)), deepens);
    if (at > K*(vB.w - .01) && !wall) col = mix(col, INK, deepens);
    col = mix(col, INK, deepens*fill(lip*length(g)/sqrt(1. + dot(g, g)) - 1.6*fine*px, px));
    over(col, sat(K*15. - .06)*fill(d, px));
  }
  float edge = sat(K*9.);
  if (edge > 0.) {
    float k = 11., an = atan(q.x, q.y)/TAU*k, i = floor(an);
    vec4 r = h4(vec2(mod(i, k), vA.w*97.));
    float len_ = (.16 + .42*r.y)*min(R, 1.6)*.55*edge, t = d/max(len_, .01),
        w = abs(an - i - .5 - (r.x - .5)*.5 - (zig(d*9. + r.z*40.) - .5)*.3*min(1.,
        1.6/R))/k*TAU*l;
    if (d > -.02 && t < 1.) over(INK, fill(w - .045*(1. - t), px));
    over(WHITE, fill(abs(d - .075 - .03*zig(an*5.)) - .032, px)*(gDark ? .3 : .9)*deepens);
    over(INK, sat(K*9.)*clamp(2.*fine + .5 - abs(d/px), 0., 1.));
  }
  if (o.a < .004) discard;
  oCol = o;
}

float half_(float x, float side) {
  float a = sat((vC.w - x)/(vA.z*1.5)), b = sat((x - vC.z)/max((vC.w - vC.z)*.5, .01));
  return vA.z*vB.y*sqrt(a*(2. - a))*b*(2. - b)*(.9
      + .17*facet(vec2(x*1.25, side*9. + vA.w*30.)));
}

float round_(float y) {
  float m = vB.w*.52, k = sat((y - m)/(vB.w - m));
  return sqrt(max(1. - k*k, 0.));
}

float beside(vec2 h, float y) {
  return abs(h.y) - half_(h.x, h.y > 0. ? 1. : 0.)*round_(y);
}

// An ammonite, or a bone: what lies in the ground.
void found(inout Surf s, vec2 p, float seed) {
  const float CELL = 3.1;
  float i = floor(p.x/CELL);
  vec4 k = h4(vec2(i, seed*31.));
  p -= vec2((i + .5 + (k.x - .5)*.4)*CELL, mix(1.25, vB.w*.62, k.y));
  float a = (k.z - .5)*1.6;
  p = mat2(cos(a), sin(a), -sin(a), cos(a))*p;
  float d, in_ = 0.;
  if (k.w < .55) {
    d = length(p) - .4;
    float l = length(p), t = atan(p.y, p.x)/TAU, v = log(max(l, .012)/.4)*1.15 - t;
    in_ = max(fill(abs(fract(v) - .5)*l*.9 - .018, px),
        fill(abs(fract(t*13. + v*.3) - .5)*l*.44 - .01, px)*step(.1, l));
  } else {
    vec2 q = vec2(abs(p.x), p.y);
    d = min(max(q.x - .42, abs(q.y) - .07),
        length(vec2(q.x - .47, abs(q.y) - .085)) - .105);
  }
  float g = px*1.25;
  s.line = max(s.line*(1. - fill(d - .03, g)), fill(d - 1.6*fine*px, g));
  if (d < g) {
    s.lit = BONE;
    s.shade = BONED;
    s.line = max(fill(abs(d) - 1.4*fine*px, g), in_*step(d, 0.));
    s.dark = 0.;
    s.tone = 0.;
  }
}

void slabs(vec2 q) {
  float side = q.y > 0. ? 1. : -1., cell = .74, x = q.x/cell;
  bool cold = vP.z < 0.;
  vec3 lit = cold ? vec3(.6157, .698, .8118) : vec3(.9412, .8118, .5961),
      shade = cold ? vec3(.3098, .3647, .6275) : vec3(.6039, .4353, .7059);
  if (gNight) {
    lit = mix(nMid(lit), lit, .35);
    shade = nMid(shade);
  }
  vec2 sun = -normalize(vec2(dot(gL.xz, vC.xy), dot(gL.xz, vec2(-vC.y, vC.x))) + 1e-4);
  for (int j = -1; j <= 1; j++) {
    float i = floor(x) + float(j);
    vec4 k = h4(vec2(i + 40., side + 3. + vA.w*60.));
    vec2 m = vec2((i + .5 + .3*(k.x - .5))*cell, side*(vA.z*.92 + .19 + .1*k.y));
    float t = min(sat((vC.w - m.x)/1.3), sat((m.x - vC.z)/2.2));
    t = t*t*(3. - 2.*t)*vB.y;
    if (t < .05) continue;
    float a = (k.z - .5)*1.3, cs = cos(a), sn = sin(a);
    vec2 h = vec2(.24 + .1*k.w, .13 + .06*k.x)*t, p = q - m, e = p - sun*.13*t;
    p = vec2(cs*p.x + sn*p.y, cs*p.y - sn*p.x);
    e = vec2(cs*e.x + sn*e.y, cs*e.y - sn*e.x);
    p.x += p.y*.4*(k.w - .5);
    e.x += e.y*.4*(k.w - .5);
    vec2 b = abs(p) - h, f = abs(e) - h;
    float d = max(b.x, b.y), low = max(f.x, f.y);
    over(INK, .75*fill(low, px));
    over(INK, fill(d - 1.5*fine*px, px));
    over(shade, fill(d, px));
    over(lit, fill(max(d, -(side*p.y + h.y*.35)), px));
    over(WHITE, fill(max(d + .02, abs(side*p.y - h.y*.72) - .018), px)*(gNight ? .4 : 1.));
  }
}

void cut_(vec2 q) {
  float d = beside(q, 0.), x = q.x;
  bool cold = vP.z < 0.;
  if (vD.z > 0.) slabs(q);
  if (d < 0. && vB.y > .01) {
    vec3 D = normalize(vP - uCam.xyz);
    vec2 g = D.xz/-D.y;
    g = vec2(dot(g, vC.xy), dot(g, vec2(-vC.y, vC.x)));
    const int N = 22;
    float a = 0., b = 0.;
    for (int i = 1; i <= N; i++) {
      b = vB.w*float(i)/float(N);
      if (beside(q + g*b, b) > 0.) break;
      a = b;
    }
    for (int i = 0; i < 6; i++) {
      float m = .5*(a + b);
      if (beside(q + g*m, m) > 0.) b = m;
      else a = m;
    }
    vec2 h = q + g*b;
    float y = b, side = h.y > 0. ? 1. : -1., m = vB.w*.52, k = sat((y - m)/(vB.w - m));
    vec2 w = vA.xy + vC.xy*h.x + vec2(-vC.y, vC.x)*h.y;
    vec2 across = vec2(-vC.y, vC.x)*-side*sqrt(max(1. - k*k, 0.));
    vec3 P = vec3(w.x, -y, w.y);
    Surf s = earth(P, normalize(vec3(across.x, k + .02, across.y)), EARTH, EARTHD);
    s.L = normalize(vec3(-vC.y*side*-.5, .8, vC.x*side*-.5));
    float f = y + .16*(zig(h.x*.9 + side*5.) - .5), px2 = px*1.35;
    if (f < .3) {
      stone(s, cold);
      s.line = fill(abs(fract(h.x*.8 + .37) - .5)/.8 - .012, px2);
    } else if (f < 1.) {
      float r = facet(vec2(h.x*2.6, y*3.4) + side*7.);
      s.line = .9*fill(abs(r - .56) - .022, px2*3.);
      if (r > .56) {
        s.lit = vec3(.8902, .7725, .5804);
        s.shade = vec3(.5765, .3961, .6118);
      }
    } else if (f > 1. + .42*(vB.w - 1.)) {
      s.lit = CLAY;
      s.shade = CLAYD;
    } else if (f > 1. + .2*(vB.w - 1.)) {
      s.lit = LOAM;
      s.shade = LOAMD;
    }
    float beds = min(min(abs(f - .3), abs(f - 1.)),
        min(abs(f - 1. - .2*(vB.w - 1.)), abs(f - 1. - .42*(vB.w - 1.))));
    s.line = max(s.line, fill(beds - 1.3*fine*px, px2));
    s.h = y*1.6 + .5*facet(vec2(h.x*.9, y*1.7));
    s.dh = px*2.;
    s.dark = .12;
    s.tone = .1;
    s.shut = 0.;
    if (vB.w > 2. && f > 1.05) found(s, vec2(h.x, y), side + vA.w*10.);
    float th = atan(h.y, y - m)*vA.z;
    if (k > .12) {
      float r = fract(h.x*.95 + th*.42);
      s.line = max(s.line, fill(abs(r - .5) - .06, px2*1.1)*sat((k - .12)*6.));
      s.shine = max(s.shine, .8*fill(abs(r - .66) - .035, px2*1.1)*sat((k - .12)*6.));
    }
    over(printed(s), fill(d, px));
  }
  over(WHITE, fill(abs(d - .07) - .03, px)*step(.03,
      vB.y)*(gNight ? .55 : .9)*fill(-(half_(x, 0.) - .04), px));
  over(INK, clamp(2.*fine + .5 - abs(d/px), 0., 1.)*fill(.03 - half_(x, 0.), px));
  float t = sat((vC.w + .5 - x)/clamp(vC.w - vC.z, 1., 4.5)), w = (.075 - .07*t)*vD.y,
      e = abs(length(vec2(max(x - vC.w + vA.z, 0.), q.y)) - vA.z - (vD.z > 0. ? .36 : .2));
  if (w > .004 && x > vC.z + .3) {
    over(INK, fill(e - w - 1.4*fine*px, px));
    over(vS, fill(e - w, px));
  }
  if (o.a < .004) discard;
  oCol = o;
}

void main() {
  px = -dot(uCam.xyz - vP, uLook.xyz)/uView.z;
  fine = uView.w*.5;
  whichPrint(vP);
  gL = mainLight(vP);
  gDark = gNight && gEdge > 0.;
  if (vB.x < .5) screw(vQ);
  else cut_(vQ);
}

