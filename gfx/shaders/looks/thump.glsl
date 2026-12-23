// Thump.
// Numbers: 0 uBeat, 1 uFace, 2 uGaze.
//// head
#define uBeat NUMBER(0)
const int M_HIDE = 0;
const int M_STONE = 1;
const int M_TEAM = 2;
const int M_BRASS = 3;
const int M_LEATHER = 4;
const int M_FELT = 5;
const int M_DARK = 6;
const int M_GREEN = 7;
const int M_BIRD = 8;
const vec3 GLOOM = vec3(.1686, .0784, .1137), EMBER = vec3(.8353, .4784, .1098),
    FLAME = vec3(1., .6235, .1333), GOLD = vec3(1., .8314, .3373),
    HEART = vec3(1., .9647, .8118), PALE = vec3(.9098, .8784, .7922),
    PALE2 = vec3(.6667, .6275, .5608), HAND = vec3(.4902, .2353, .2196),
    HAND2 = vec3(.3059, .1412, .1882);

void wipe(inout Surf s, float k) {
  s.line *= 1. - k;
  s.shine *= 1. - k;
}

void light(inout Surf s, vec3 ink, float k) {
  paint(s, ink, ink, k);
  s.glow = max(s.glow, k);
}

float gMost = 1e3;

float cutm(float d) {
  return fill(d, min(grad(d), gMost));
}

float penm(float d, float w) {
  return stroke(d, min(grad(d), gMost), w);
}

float taper(float d, float g, float w) {
  return stroke(d, min(g, gMost), w)*sat(w);
}

float saw(float x) {
  return abs(fract(x) - .5);
}

float box(vec2 p, vec2 h, float r) {
  p = abs(p) - h + r;
  return length(max(p, 0.)) + min(max(p.x, p.y), 0.) - r;
}

vec3 armOf(vec3 q) {
  vec2 p = vec2(abs(q.x) - 1.13, q.y - 1.68);
  return vec3(p.x*.9336 + p.y*.3584, p.y*.9336 - p.x*.3584, q.z);
}

void rock(inout Surf s, vec2 p, float e, float seed) {
  draw(s, .7*cutm(ticks(p + seed*3.7, .3, .42))*sat(1.7 - s.px*70.));
  float bite = max(0., facet(p*6.5 + seed*9.)*.65 + facet(p*17. + seed)*.35 - .5)*.2,
      k = e - bite;
  if (bite > .004) {
    float f = cutm(k);
    paint(s, PALE, PALE2, f);
    draw(s, .8*penm(k, .7));
  }
}

void moss(inout Surf s, float d, vec2 p) {
  d += (facet(p*8.) - .5)*.09 + (facet(p*29.) - .5)*.03;
  float k = cutm(d);
  wipe(s, k);
  dye(s, M_GREEN, k);
  draw(s, penm(d, .9));
  draw(s, .75*k*cutm(ticks(p*1.7 + 4., .09, .85))*sat(1.7 - s.px*110.));
}

void carve(inout Surf s, float d, float k_) {
  float g = min(grad(d), gMost), k = fill(d, g)*k_;
  vec2 to = vec2(dFdx(d), dFdy(d))/max(grad(d), 1e-6);
  paint(s, s.lit*vec3(.7, .7, .68), s.shade*vec3(.66, .66, .68), k);
  draw(s, stroke(d + g*.9, g, .5 + 1.6*sat(dot(to, vec2(-.35, .94))))*k_);
  s.shine = max(s.shine, stroke(d - g*1.4,
      g, 1.1)*step(.1, dot(to, vec2(.35, -.94)))*k_*.8);
}

#include "hand.glsl"

float stitch(float d, float along, float gap, float h, float r) {
  return max(abs(d) - h, saw(along/gap)*gap - r);
}

void painting(inout Surf s, vec2 q, float R0, float k, float near) {
  float z = .86/R0, R = length(q)*z, beat = R - uBeat.x*.86,
      push = uBeat.y*.045*sin(beat*30.)*exp(-beat*beat*60.);
  vec2 p = q*z*(1. - push/max(R, .05));
  float r = length(p), an = atan(p.x, p.y);
  s.tone = .02 + .2*smoothstep(.62, .8, r);
  s.dark -= .06;
  s.shine = uBeat.y*cut(abs(beat) - .012);
  float wear = facet(p*9.)*.62 + mix(.5, facet(p*23. + 7.), sat(2. - s.px*110.))*.38
      - mix(.6, .17, smoothstep(.05, .3, length(p - vec2(.03, -.04)))), keep = cut(-wear);
  float ray = saw(an*16./TAU)*2., sun = abs(r - .578) - .037;
  sun = min(sun, max(max(r - .77 + ray*.15, .64 - r), (ray - .78)*.12));
  float ks = cutm(sun)*keep;
  paint(s, vec3(.9176, .6275, .1725), vec3(.7255, .4157, .1333), ks);
  light(s, uInks(M_TEAM*2), ks*step(.62, r)*step(fract(an/TAU), near));
  draw(s, .85*penm(sun, .8)*keep);
  float h = hand((p + vec2(.036, .018)*k)/k)*k, kh = cut(h)*keep;
  paint(s, HAND, HAND2, kh);
  light(s, uInks(M_TEAM*2), kh*cut(r - .62*(near - 1.)));
  s.line *= 1. - kh*.6;
  draw(s, pen(h, 1.1)*keep);
  draw(s, .5*pen(wear, .6)*max(cut(h), cutm(sun)));
}

void wound(inout Surf s, float A, float r, float n) {
  float x = A/TAU*n + r*8.6;
  draw(s, .95*penm(saw(x)*.105, 1.1));
  s.tone = .04;
  s.shine = .9*cut(abs(r + .007) - .009)*step(.2, saw(x));
}

void moon(inout Surf s, vec2 t, float ph) {
  float d = length(t) - .049, term = cos(ph*PI)*sqrt(max(0., .0024 - t.y*t.y)),
      l = ph < 1. ? t.x - term : -t.x - term;
  carve(s, d, 1.);
  paint(s, PALE, PALE2, cutm(max(d + .004, l)));
}

void band(inout Surf s, float d) {
  float k = cut(d);
  wipe(s, k*.8);
  dye(s, M_TEAM, k);
  draw(s, pen(d, 1.2));
}

#define uFace NUMBER(1)
#define uGaze NUMBER(2)
const float POST[7] = float[7](1.2217, 1.5708, 1.9199, 2.2253, 2.5307, 2.8362, 3.1416),
    STONE[9] = float[9](0., .9425, 1.5708, 2.2253,
    2.8362, -2.8362, -2.2253, -1.5708, -.9425);

float dancer(vec2 p, float t) {
  p.x *= mod(t, 2.) < 1. ? 1. : -1.;
  float k = mod(floor(t*.5), 3.), d;
  vec2 hip = vec2(0., .235), neck = vec2(k > 1.5 ? -.03 : .02, .395);
  d = min(length(p - neck - vec2(k > 1.5 ? -.02 : .015, .096)) - .062,
      cap(p, neck, hip, .054, .04));
#define LIMB(a, b, c_, r) d = min(d, min(cap(p, a, b, r, r*.86), cap(p, b, c_, r*.86, r*.92)))
  if (k < .5) {
    LIMB(neck, vec2(.115, .43), vec2(.13, .56), .029);
    LIMB(neck, vec2(-.115, .37), vec2(-.135, .5), .029);
    LIMB(hip, vec2(.09, .13), vec2(.075, .012), .035);
    LIMB(hip, vec2(-.1, .16), vec2(-.055, .06), .035);
  } else if (k < 1.5) {
    LIMB(neck, vec2(.105, .46), vec2(.06, .59), .028);
    LIMB(neck, vec2(-.095, .46), vec2(-.06, .59), .028);
    LIMB(hip, vec2(.07, .12), vec2(.135, .015), .036);
    LIMB(hip, vec2(-.07, .12), vec2(-.135, .015), .036);
  } else {
    LIMB(neck, vec2(.07, .455), vec2(.13, .52), .029);
    LIMB(neck, vec2(-.12, .335), vec2(-.045, .27), .029);
    LIMB(hip, vec2(-.015, .12), vec2(-.02, .012), .036);
    LIMB(hip, vec2(.125, .215), vec2(.115, .1), .035);
  }
  return d;
}

const vec2 EYE = vec2(.3, 1.592);

float hole(vec2 e) {
  return length(e/vec2(1.07, 1.)) - .216;
}

void face(inout Surf s, vec2 f) {
  float lids = uFace.x, brow = uFace.y, gape = sat(uFace.z), grin = uFace.w,
      joy = max(grin, 0.), eff = uGaze.z, wide = max(-lids, 0.), shut = sat(lids),
      side = f.x > 0. ? 1. : -1.;
  vec2 deep = vec2(dot(s.V, normalize(cross(vec3(0., 1., 0.), s.N))),
      s.V.y)/max(dot(s.N, s.V), .35);
  vec2 k = f - vec2(-.13, 2.02);
  float cr = min(min(seg(k, vec2(.02, .06), vec2(-.045, -.05)),
      seg(k, vec2(-.045, -.05), vec2(.03, -.105))),
      min(seg(k, vec2(.03, -.105), vec2(-.004, -.156)),
      seg(k, vec2(.03, -.105), vec2(.105, -.15)))) - .0085*sat(1. + k.y*3.6);
  draw(s, cut(cr));
  s.shine = max(s.shine, .8*pen(cr - .009, 1.)*step(0., k.x + .04));
  vec2 sp = vec2(abs(f.x) - .615, f.y - 1.195 - .035*grin);
  float sr = length(sp);
  if (sr < .13) {
    float turn = atan(sp.y, sp.x)/TAU, arm_ = abs(fract(sr/.044 - turn) - .5)*.044;
    carve(s, max(.013 - (.022 - arm_), sr - .08), 1.);
  }
  vec2 e = vec2(abs(f.x), f.y) - EYE, e1 = vec2(f.x - deep.x*.065, f.y - deep.y*.065);
  e1 = vec2(e1.x*side, e1.y) - EYE;
  float h0 = hole(e), kh = cut(h0);
  if (h0 < .05) {
    wipe(s, kh);
    s.tone *= 1. - kh;
    s.shut = max(s.shut, kh);
    paint(s, GLOOM, GLOOM*.8, kh);
    float h1 = hole(e1) + .006;
    light(s, EMBER, kh*cut(-h1));
    float dizzy = step(.5, uGaze.w), laugh =
        smoothstep(.55, .95, joy)*smoothstep(.1, .35,
        shut)*(1. - dizzy)*sat((.8 - shut)*5.), ko = kh*cut(h1);
    vec2 g = e1 - vec2(uGaze.x*side*.05, uGaze.y*.05 - .012),
        gc = g - vec2(uGaze.x*side*.022, uGaze.y*.022);
    float r = length(g), R0 = .15 - .024*wide - .008*eff + .055*laugh,
        kg = cut(r - R0)*ko*(1. - dizzy);
    light(s, FLAME, kg);
    light(s, GOLD, cut(r - R0 + .022)*kg);
    light(s, HEART, cut(length(gc) - R0*.54)*kg);
    float sp = abs(fract(atan(e1.x*side, e1.y)/TAU + length(e1)/.06 - uClock*.7) - .5)*.06
        - .014;
    light(s, GOLD, dizzy*ko*cut(max(sp, length(e1) - .178)));
    float slant = brow*(brow > 0. ? .66 : .5) - .1*(1. - shut), bend = shut*1.1*e.x*e.x,
        up = mix(.14 + .12*wide, -.055, shut) + slant*e.x*(1. - .8*shut)
        - .055*eff*(1. - shut) - 1.3*e.x*e.x*(1. - shut)*sat(1. - abs(brow)) + bend,
        low = mix(-.235, -.06, shut) + (.125*joy + .055*eff)*(1. - shut)
        - joy*(1. - shut)*2.2*e.x*e.x + bend;
    up = mix(up, .215 - 2.2*e.x*e.x, laugh);
    low = mix(low, -.17 + .255*sqrt(max(0., 1. - e.x*e.x*25.)), laugh);
    float u = up - e.y, l = e.y - low, dim = kh*cut(u - .026)*(1. - shut);
    s.lit *= 1. - dim*vec3(.18, .34, .5);
    float kl = kh*max(cut(u), cut(l));
    s.glow *= 1. - kl;
    paint(s, uInks(M_STONE*2), mix(uInks(M_STONE*2 + 1), uInks(M_STONE*2), .16), kl);
    draw(s, kh*max(pen(u, 1.6), pen(l, 1.3)*step(-.2, low)));
    draw(s, .6*kh*pen(u + .024, .7)*cut(u));
  }
  draw(s, pen(h0, 2.));
  light(s, FLAME*.9, .9*pen(h0 - .014, 1.3)*step(e.y, -.07)*(1. - shut));
  vec2 b = vec2(abs(f.x) - EYE.x, f.y - EYE.y - .262 - .045*wide + .03*shut + .025*eff);
  b.y -= (brow > 0. ? .46 : .4)*brow*b.x - .035*brow;
  float br = 9.;
  for (int k = 0; k < 7; k++) {
    float t = float(k)/6.;
    vec2 o = vec2(mix(-.165, .14, t), .012 - .02*t);
    br = min(br, cap(b, o, o + vec2(.078, .054 - .09*t), .048 - .008*t, .008));
  }
  float kb = cut(br);
  wipe(s, kb);
  paint(s, uInks(M_GREEN*2), mix(uInks(M_GREEN*2 + 1), uInks(M_GREEN*2), .22), kb);
  draw(s, pen(br, 1.2));
  draw(s, .8*kb*cutm(ticks(b*vec2(1., 1.5) + 7.3, .075, .9)));
  float grit = max(max(-grin, 0.), eff)*(1. - gape),
      W = .46 + .055*joy - .14*wide*gape - .02*grit, Y = 1.165,
      upH = .054 + .036*grit + .055*gape, loH = .044 + .044*grit + (.165 + .055*joy)*gape,
      h = (upH + loH)*.5, sag = (upH - loH)*.5, rt = mix(h, .045, joy*gape),
      rb = min(h, .2);
#define MID(x) (Y + grin*.15*(min((x)*(x)/(W*W), 1.7) - .42))
#define GAP(p) (box(vec2((p).x, (p).y - MID((p).x) - sag), vec2(W, h), (p).y - MID((p).x) > sag ? rt : rb)*lean)
  float slope = grin*.3*f.x/(W*W), lean = 1./sqrt(1. + slope*slope), m = GAP(f);
  if (m < .1) {
    float km = cutm(m), kl = cutm(m - .026);
    wipe(s, kl);
    paint(s, mix(uInks(M_STONE*2), PALE, .5), mix(uInks(M_STONE*2 + 1), PALE2, .45),
        kl*(1. - km));
    draw(s, penm(m - .026, 1.1));
    s.shut = max(s.shut, km);
    s.tone *= 1. - km;
    paint(s, GLOOM, GLOOM*.8, km);
    vec2 in_ = f - deep*.17;
    float ring_ = length((in_ - vec2(0., Y - .03))/vec2(1.6, 1.)),
        lamp = km*smoothstep(.06, .4, gape)*bars(ring_/.05 - uBeat.z,
        .62*sat(1.12 - ring_*3.4));
    light(s, FLAME, lamp);
    vec2 q1 = f - deep*.045;
    light(s, EMBER, km*cut(-GAP(q1))*step(q1.y, MID(q1.x))*smoothstep(.1, .3, gape));
    float cx = f.x/.15 + .13*sin(f.x*8. + 1.), tc = floor(cx + .5), tx = (cx - tc)*.15,
        topY = MID(f.x) + upH, hu = mix(.076 + .01*(h1(vec2(tc, 5.)) - .5)*2.,
        upH + .008, grit);
    float a1 = box(vec2(tx, f.y - (topY + .05 - hu*.5)), vec2(.068, hu*.5 + .05), .018),
        cy = f.x/.15 + .5 + .1*sin(f.x*9.), lc = floor(cy + .5), ly = (cy - lc)*.15,
        hl = mix(0., loH - .002, grit) + (.07 + .016*(h1(vec2(lc, 9.)) - .5)*2.)*gape,
        lowY = MID(f.x) - loH;
    float a2 = box(vec2(ly, f.y - (lowY - .05 + hl*.5)), vec2(.066, hl*.5 + .05), .018),
        tt = max(hl < .012 ? a1 : min(a1, a2), m + .004), g3 = min(grad(tt), gMost),
        kt = fill(tt, g3)*km;
    bool gold = tc > 1.5 && tc < 2.5 && (a1 < a2 || hl < .012);
    s.glow *= 1. - kt;
    paint(s, gold ? uInks(M_BRASS*2) : vec3(.9647, .9373, .8471),
        gold ? uInks(M_BRASS*2) : vec3(.851, .8039, .6902), kt);
    s.dark = mix(s.dark, -.8, kt);
    draw(s, stroke(tt, g3, 1.1)*km);
    if (gold) {
      s.spec = vec3(1.);
      s.shine = max(s.shine, kt*cut(abs(tx - (f.y - topY)*.5 - .035) - .012));
    }
    draw(s, penm(m, 2.));
  }
  vec2 ck = vec2(abs(f.x) - W + .01, f.y - Y - grin*.087);
  float arc = abs(length(ck - vec2(-.045, 0.)) - .115);
  draw(s, joy*taper(arc, grad(arc), 1.6*sat(1. - abs(ck.y)*11.))*step(0., ck.x));
}

//// detail
vec3 q = vQ;
float ax = abs(q.x), sx = sign(q.x), R = length(q.xz), A = atan(q.x, q.z);
gMost = 1.4*s.px/max(abs(dot(s.N, s.V)), .1);
float sg = max(grad(vX.y), s.px*.5);
s.line = id == 10 ? 0. : fill(vX.y - sg*1.1, sg);
s.shine = 0.;
if (id == 1) {
  painting(s, q.xz, .86, 1.4, uBeat.w);
  vec2 p = q.xz;
  vec2 e = p - vec2(-.43, -.46);
  float u = dot(e, vec2(.73, -.68)), v = dot(e, vec2(.68, .73)) - .02*sin(u*17.),
      le = abs(u) - .18;
  draw(s, cut(max(abs(v) - .011*sat(-le*9.), le)));
  draw(s, cutm(max(stitch(v, u, .056, .046, .0085), le)));
  mat2 to = mat2(dFdx(vP.xz), dFdy(vP.xz))*inverse(mat2(dFdx(q.xz), dFdy(q.xz)));
  vec2 L = normalize(transpose(to)*s.L.xz);
  vec2 dt = p - vec2(-.37, .3);
  float dd = length(dt), up = dot(dt, L)/max(dd, 1e-4), gd = max(grad(dd), 1e-6);
  for (int i = 0; i < 3; i++)
    draw(s, taper(dd - .088*(1. - .3*float(i)),
        gd, (2.2 - .5*float(i))*sat(up*1.5 - .45 - .1*float(i))));
  s.shine = max(s.shine, taper(dd - .091, gd, 1.8*sat(-up*1.5 - .45)));
} else if (id == 2) wound(s, A, R - .842, 50.);
else if (id == 3) {
  bool top = q.y > 2.495;
  float in_ = 1.07 - R, u = q.y - 2.53 + in_;
  rock(s, vec2(A*1.03, u), min(min(abs(u + .006), .17 - u), q.y - 2.08), 1.);
  if (top) {
    int k = 0;
    for (int i = 1; i < 9; i++)
      if (abs(A - STONE[i]) < abs(A - STONE[k])) k = i;
    moon(s, vec2((A - STONE[k])*.985, R - .988), float(k)/4.);
  }
  band(s, max(abs(q.y - 2.285) - .072, in_ - .085));
} else if (id == 4) {
  vec2 f = vec2(A*.885, q.y);
  float back = abs(A), open = mix(.6, .92, (2. - q.y)*.8);
  s.shut = max(s.shut, cut(1.86 - q.y));
  s.dark += .62*smoothstep(1.7, 2.06, q.y);
  moss(s, q.y - .74 - .3*vn(vec2(A*2.1 + 3., 1.)), f);
  REGION(back - 1.015)
    int k = 0;
    for (int i = 1; i < 7; i++)
      if (abs(back - POST[i]) < abs(back - POST[k])) k = i;
    float y = abs(q.y - 1.315) - .345, ky = cut(y);
    wipe(s, ky);
    paint(s, uInks(M_STONE*2)*vec3(.72, .69, .7), uInks(M_STONE*2 + 1)*vec3(.7, .66, .72),
        ky);
    vec2 p = vec2((back - POST[k])*sx*.885, q.y - .992);
    float d = dancer(p, mod(float(k) + (sx > 0. ? 0. : 3.) + 1., 6.)), kd = cutm(d)*ky;
    paint(s, PALE, PALE2, kd);
    s.tone *= 1. - kd*.7;
    draw(s, penm(d, 1.3)*ky);
    if (k == 4 && sx < 0.) {
      float cr = p.x + .05*(facet(vec2(q.y*9., 3.)) - .5) + (q.y - 1.28)*.35;
      draw(s, stroke(cr, grad(cr), 1.7)*step(abs(q.y - 1.29), .3));
    }
    draw(s, pen(y, 1.4));
    float tri = max(saw(f.x/.115)*.23 - (1.775 - f.y), 1.69 - f.y), kt = cutm(tri);
    wipe(s, kt);
    paint(s, PALE, PALE2, kt);
    draw(s, penm(tri, 1.));
  END_REGION
  REGION(.945 - back)
    float hood = 1.345 - .05*f.x*f.x - q.y, k = cut(hood);
    s.shut = max(s.shut, k);
    s.shade *= 1. - k*vec3(.4, .42, .34);
    draw(s, .7*pen(hood, .8));
  END_REGION
  draw(s, max(pen(back - .945, 1.1), pen(back - 1.015, 1.1))*step(1.02, q.y));
  REGION(open - back)
    face(s, f);
  END_REGION
} else if (id == 5) {
  bool low = q.y < .668;
  float u = q.y - .862 + .9 - R;
  rock(s, vec2(A*.9, u), low ? 1. : abs(u), 3.);
  band(s, abs(q.y - .742) - .045);
  if (low) carve(s, max(saw(A*36./TAU)*.27 - (.858 - R), .772 - R), 1.);
} else if (id == 6) {
  float t = uClock, f = R - .37 - .055*sin(A*5. + t*2.3)
      - .04*sin(A*8. - t*3.7) - .025*sin(A*13. + t*6.1) - .1*uBeat.y;
  s.shut = 1.;
  s.dark += .2;
  wipe(s, cut(f - .115));
  light(s, EMBER, cut(f - .115));
  light(s, FLAME, cut(f - .045));
  light(s, GOLD, cut(f + .05));
  light(s, HEART, cut(f*.8 + .15));
} else if (id == 7 || id == 8) metal(s, 1.);
else if (id == 22) {
  metal(s, 1.);
  vec3 p = q - vec3(-.7212, 1.5367, .8839);
  draw(s, cut(min(max(abs(p.x) - .01, p.y + .015),
      length(vec2(abs(p.x), p.y + .022)) - .019))*step(0., p.z));
} else if (id == 9) {
  float x = vX.z/.098 + vX.w/.24;
  draw(s, penm(saw(x)*.083, 1.2));
  s.tone = .02;
} else if (id == 10) {
  float x = vX.x/.052 + vX.z*.5;
  draw(s, .9*penm(saw(x)*.052, .8));
  s.tone = .04;
} else if (id == 11) draw(s, .7*bars(vX.x/.022, .24));
else if (id == 12 || id == 13) {
  vec3 p = armOf(q);
  rock(s, abs(p.x) > abs(p.z) ? p.zy : p.xy, 1., float(id));
  if (id == 13)
    carve(s, abs(p.y + .77 - (saw(atan(p.x, p.z)*8./TAU) - .25)*.17) - .018, 1.);
} else if (id == 14) {
  vec3 p = armOf(q) - vec3(0., -1.45, 0.);
  float an = atan(p.x, p.z), t = atan(length(p.xz), p.y), x = an*8./TAU,
      star = (t - 1.16 + .5*saw(x)*2.)*.455, pad = (2.2 - t)*.455, k = cutm(star),
      kp = cut(pad);
  s.h = p.y + .3*p.z + .035*vn3(q*8.);
  s.dh = grad(s.h);
  s.tone = -.05;
  s.dark -= .12 + .5*step(.52, vn3(q*vec3(9., 22., 9.)));
  draw(s, .55*cutm(ticks(vec2(an*.42, p.y) + sx, .16, .5))*sat(1.7 - s.px*90.));
  float gr = abs(abs(p.z) - .155);
  draw(s, taper(gr, grad(p.z), 2.4*smoothstep(.06, -.1, p.y)));
  if (p.z > .1) {
    vec2 r = p.xy - vec2(-.02, -.115);
    float d = length(r) - .215 - .035*atan(r.y, r.x),
        on = smoothstep(.1, .2, p.z)*smoothstep(-.05,
        .02, r.x)*smoothstep(-.21, -.12, r.y)*(1. - smoothstep(.06, .15, r.y));
    draw(s, taper(d, grad(d), 2.*on));
  }
  if (sx > 0.) {
    vec2 w = vec2((an - .62)*sin(t), t - 1.62)*.455;
    w = mat2(.97, .24, -.24, .97)*w;
    float d = box(w, vec2(.095, .08), .02), kd = cut(d),
        side = abs(w.x)*.08 > abs(w.y)*.095 ? w.y : w.x;
    wipe(s, kd);
    paint(s, vec3(.9176, .6275, .1725), vec3(.6902, .4392, .1725), kd);
    draw(s, pen(d, 1.2));
    draw(s, cutm(stitch(d, side, .05, .024, .008)));
  }
  float kl = max(k, kp);
  wipe(s, kl);
  dye(s, M_LEATHER, kl);
  s.tone += .05*kl;
  draw(s, max(penm(star, 1.6), pen(pad, 1.6)));
  float st = cutm(max(abs(star + .03) - .0065,
      saw(length(vec2(saw(x)*TAU/8.*sin(t), t))*.455/.062)*.062 - .017));
  paint(s, PALE, vec3(.7098, .6039, .5255), st);
  if (pad < -.05) {
    vec2 r = vec2(p.x*sx, p.z)/max(length(p.xz), 1e-3)*(PI - t)*.35;
    float l = seg(r, vec2(-.105, .15), vec2(-.105, -.15));
    if (sx > 0.) l = min(l, seg(r, vec2(-.105, -.15), vec2(.115, -.15)));
    else
      l = min(min(l, seg(r, vec2(.01, -.01), vec2(.12, -.15))),
          min(r.x > .03 ? abs(length(r - vec2(.03, .07)) - .08) : 9.,
          min(seg(r, vec2(-.105, .15), vec2(.03, .15)),
          seg(r, vec2(-.105, -.01), vec2(.03, -.01)))));
    l += max(0., facet(r*19.) - .6)*.1 - .037;
    float kl = cutm(l);
    wipe(s, kl);
    paint(s, PALE, vec3(.7098, .6039, .5255), kl);
    draw(s, penm(l, 1.));
  }
  float sw = cutm(stitch(pad, an*26./TAU*.06, .06, .036, .0095));
  wipe(s, sw);
  paint(s, PALE, vec3(.7098, .6039, .5255), sw);
  draw(s, .7*penm(stitch(pad, an*26./TAU*.06, .06, .036, .0095), .6));
  vec2 nail = vec2((fract(x) - .5)*TAU/8.*sin(t), t - 1.05)*.455;
  float nd = length(nail) - .027, kn = cutm(nd);
  wipe(s, kn);
  dye(s, M_BRASS, kn);
  draw(s, penm(nd, 1.));
  s.shine = max(s.shine, cutm(length(nail + vec2(.007, .009)) - .009)*kn);
} else if (id == 16 || id == 17) {
  float x = ax - .43;
  rock(s, vec2(atan(x, q.z)*.27, q.y), 1., 5.);
  if (id == 17) {
    for (int k = 0; k < 2; k++) {
      float d = abs(x - (k == 0 ? -.098 : .128));
      draw(s, stroke(d, grad(x), 1.8)*smoothstep(.28, .36, q.z));
    }
    moss(s, .15 + .15*facet(q.xz*5.) - q.y, q.xz);
    if (q.y < .03) {
      vec2 p = vec2(x*sx, q.z - .05);
      float r = length(p), t = atan(p.y, p.x)/TAU, arm_ = abs(fract(r/.088 - t) - .5)*.088;
      carve(s, max(.024 - (.044 - arm_), r - .185), 1.);
    }
  }
} else if (id == 18) {
  draw(s, .8*bars((vX.z*1.2 + vX.w)/.03, .3));
  draw(s, .7*bars((vX.z*.8 - vX.w*1.4)/.041, .22));
} else if (id == 19) {
  vec3 h = q - vec3(.7906, 2.56, -.5958) - vec3(.044, .165, .04);
  draw(s, cut(min(length(h - vec3(.07, .014, .01)), length(h - vec3(.01, .014, .07)))
      - .014));
} else if (id == 20) draw(s, .5*pen(vX.w, .8));
s.line = sat(s.line);
