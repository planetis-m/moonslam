// Sputnik.
// SKINNED
// Numbers: 0 uSat, 1 uEye1.
//// move
// For SKINNED shapes.
if (int(aM.y + .5) >= 22 && length((viewMatrix*vec4(uCam.xyz, 1.)).xyz) > .01)
  p = vec3(0., -9., 0.);
//// head
#define uSat NUMBER(0)
#define uEye1 NUMBER(1)
const int M_CHROME = 0;
const int M_BRASS = 1;
const int M_RUBBER = 2;
const int M_TEAM = 3;
const int M_GREEN = 4;
const int M_CREAM = 5;
const int M_PALE = 6;
const int M_TENNIS = 7;
const int M_TAPE = 8;
const int M_HOT = 9;
const int M_FLAME = 10;
const int M_GLASS = 11;

float paw(vec2 p) {
  float d = melt(length((p + vec2(0., .062))*vec2(1., 1.16)) - .108,
      length(vec2(abs(p.x) - .078, p.y + .104)) - .066, .07);
  for (int k = 0; k < 4; k++) {
    float a = (float(k) - 1.5)*.56, x = cos(a), y = sin(a);
    vec2 e = p - vec2(y*.205, x*.225 - .055);
    d = min(d, (length(vec2(e.x*x - e.y*y, (e.x*y + e.y*x)*.74)) - .054));
  }
  return d;
}

float drip(vec2 p, vec2 a, vec2 b, float r) {
  return min(cap(p, a, b, r, r*.72), length(p - b) - r*1.25);
}

float broken(vec2 p, float n, float far) {
  float d = 9.;
  for (float i = 0.; i < n; i++) {
    vec4 o = h4(vec2(i, 5. + n));
    float a = (i + .55*(o.x - .5))/n*TAU;
    vec2 v = vec2(cos(a), sin(a)), m = v*far*(.42 + .2*o.y)
        + far*.16*(o.z - .5)*vec2(-v.y, v.x), e = v*far*(.75 + .5*o.w);
    d = min(d, min(cap(p, v*far*.12, m, far*.03, far*.02),
        cap(p, m, e, far*.02, far*.002)));
  }
  return d;
}

void mirror(inout Surf s) {
  vec3 r = reflect(-s.V, s.N);
  float y = r.y, rim = y - .03 - .075*zig(r.x*3.3 + 20.)
      - .05*zig(r.z*4.1 + 40.) - .035*zig((r.x - r.z)*11. + 60.), dy = max(grad(y), 1e-4),
      T = uPrint.x;
  vec3 a, b, d, e, g;
  if (gNight) {
    a = vec3(.1843, .1647, .4549);
    b = vec3(.4157, .4, .7216);
    d = vec3(.0824, .0588, .2196);
    e = vec3(.2314, .1922, .4471);
    g = mix(vec3(.3294, .2863, .6039), vec3(1., .8627, .5412), sat(uSat.y));
  } else {
    a = vec3(.6627, .7216, .9176);
    b = vec3(.9608, .9686, .9922);
    d = vec3(.3373, .2824, .4941);
    e = vec3(.7529, .5608, .4549);
    g = vec3(1., .8902, .6902);
  }
  float high = max(cut(.93 - y), engrave(y*.6, dy*.6, .92*smoothstep(.34, .95, y), T)),
      low_ = max(cut(y + .52), engrave(y*.6, dy*.6, .92*smoothstep(-.1, -.55, y), T));
  vec3 sky = mix(b, a, high), floor_ = mix(e, g, low_),
      col = mix(sky, mix(d, floor_, cut(rim + .085)), cut(rim));
  col = mix(col, gNight ? vec3(.7255, .7059, .9333) : vec3(1.),
      stroke(rim - .012, max(grad(rim), 1e-4), .9));
  s.lit = col;
  s.shade = col*vec3(.82, .78, .95);
  s.tone = -1.;
  s.dark = -1.;
  s.glow = gNight ? uSat.w : 0.;
  float l = dot(r, s.L);
  s.shine = max(cut(.952 - l), .9*cut(abs(l - .885) - .012));
  s.spec = vec3(1., 1., .97);
}

//// detail
vec3 q = vQ;
float ax = abs(q.x), nh = dot(s.N, normalize(s.L + s.V)), fine = sat(1.7 - s.px*70.);
s.shine = 0.;
float sg = max(grad(vX.y), s.px*.5);
s.line = fill(vX.y - sg*1.1, sg);
if (id == 1) {
  vec3 u = normalize(q), D = normalize(vec3(.62, .4, -.42)), e_ = u - D;
  float dent = 1. - length(e_)/.42;
  if (dent > 0.) {
    vec4 a = uBone(0), b = uBone(1), c_ = uBone(2);
    s.N = normalize(s.N - 1.6*dent*(1. - dent)*normalize(e_ + 1e-4)*mat3(normalize(a.xyz),
        normalize(b.xyz), normalize(c_.xyz)));
  }
  mirror(s);
  float lon = atan(q.x, q.z)/TAU*36., k = length(
      vec2((fract(lon) - .5)*TAU*.54/36., q.y - .135)) - .0085;
  s.line = 0.;
  draw(s, .8*cut(k)*fine);
  draw(s, .55*pen(q.y - .168, .6)*fine);
  const vec3 K = vec3(-.70404, .59737, .38402);
  if (dot(u, K) > .55) {
    vec3 x = normalize(cross(vec3(0., 1., 0.), K));
    draw(s, cut(broken(vec2(dot(u, x), dot(u, cross(K, x))), 7., .46)));
  }
  float t = acos(clamp(u.y, -1., 1.));
  vec2 p = u.xz*t/max(sin(t), 1e-3)*.54;
  REGION(.64 - length(p))
    float d = paw(p*.72)/.72;
    d = min(d, min(drip(p, vec2(.125, -.15), vec2(.195, -.415), .028),
        drip(p, vec2(-.05, -.2), vec2(-.075, -.345), .024)));
    d = min(d, drip(p, vec2(-.27, .15), vec2(-.42, .205), .022));
    d = min(d, min(length(p - vec2(.365, .07)) - .022,
        min(length(p - vec2(.405, .14)) - .012, length(p - vec2(-.32, -.12)) - .016)));
    float in_ = cut(d);
    dye(s, M_GREEN, in_);
    s.tone *= 1. - in_;
    s.dark *= 1. - in_;
    s.glow = mix(s.glow, gNight ? .75 : 0., in_);
    s.shine *= 1. - in_;
    draw(s, pen(d, 1.));
    s.line *= mix(1., 0., cut(d + .008));
    s.shine = max(s.shine, .9*cut(abs(d + .021)
        - .0058)*cut(.4 - dot(normalize(p - vec2(0., .02) + 1e-4), vec2(-.75, .66)))*in_);
  END_REGION
} else if (id == 2) {
  float e = abs(vX.w);
  s.tone = .04;
  draw(s, .9*thread(e - .052, vX.z, .055, .7)*fine);
  s.shine = .85*cut(abs(nh - .93) - .025);
} else if (id == 3 || id == 9 || id == 20 || id == 8 || id == 12) {
  metal(s, 1.);
  if (id == 12) s.tone = min(s.tone, .1);
} else if (id == 4) {
  vec2 b = vec2(q.x, q.y + .185);
  s.shine = cut(abs(nh - .88) - .04);
  float d = min(max(abs(length(b - vec2(0., .016)) - .017), -b.y - b.x*.6 + .006),
      min(seg(b, vec2(.015, .008), vec2(-.018, -.032)),
      seg(b, vec2(-.018, -.032), vec2(.02, -.032)))) - .0052;
  draw(s, cut(d));
  s.shine *= 1. - cut(d - .004);
} else if (id == 5) s.shine = .9*cut(abs(nh - .92) - .03);
else if (id == 6) {
  vec2 e = vec2(q.x, dot(q, vec3(0., .90796, -.41906)));
  float w = length(e), joy = uEye1.y, stern = uEye1.z;
  s.tone = 0.;
  s.line = 0.;
  s.glow = max(s.glow, .5);
  dye(s, M_PALE, cut(w - .15));
  float ir = w - .112;
  dye(s, M_BRASS, cut(ir));
  draw(s, pen(ir, .9));
  s.lit = mix(s.lit, vec3(.9412, .6039, .1725), cut(max(ir, e.y + .01)));
  float pu = mix(w - .068, starf(e, 5., .1, .46), step(.5, uEye1.w));
  paint(s, vec3(.1647, .0627, .1882), vec3(.1098, .0314, .149), cut(pu));
  draw(s, .7*engrave(atan(e.y, e.x)*.12, .12*s.px/max(w, .02),
      .3*fine, uPrint.x)*cut(ir)*cut(-pu));
  s.shine = max(cut(length(e - vec2(-.04, .046)) - .03),
      cut(length(e - vec2(.042, -.04)) - .013));
  s.spec = vec3(1.);
  float top = mix(.178, -.03 + 1.2*joy*(.02 - e.x*e.x*4.), uEye1.x)
      - .105*stern*(1. - uEye1.x) + .1*stern*e.x,
      low_ = mix(-.18, -.04 - 2.4*e.x*e.x, joy)*(1. - uEye1.x) + (top - .001)*uEye1.x,
      lid = max(e.y - top, low_ - e.y), k = cut(-lid);
  dye(s, M_GREEN, k);
  s.shine *= 1. - k;
  s.line *= 1. - k;
  s.glow *= 1. - k;
  draw(s, cut(abs(lid) - .0085));
  draw(s, pen(w - .164, .8));
} else if (id == 10) {
  bool out_ = ax > 1.232;
  float x0 = out_ ? 1.25 : .74, wide = .475;
  vec2 o = vec2(ax - x0, q.z + .315) - .032, size = vec2(wide, .63) - .064,
      one = size/vec2(2., 3.), i = clamp(floor(o/one), vec2(0.), vec2(1., 2.)),
      b = o - (i + .5)*one, h_ = one*.5 - .013;
  float d = length(max(abs(b) - h_ + .018, 0.)) - .018, in_ = cut(d)*step(.5, abs(vO.y)),
      at_ = (i.x + (out_ ? 2. : 0.))*3. + i.y, side = sign(q.x), on_ = sat(uSat.x - at_);
  s.tone = 0.;
  dye(s, M_TEAM, in_);
  if (gNight) s.glow = max(s.glow, .5*in_);
  draw(s, pen(d, .8)*step(.5, abs(vO.y)));
  draw(s, .55*in_*fine*bars(b.x/.042, .1));
  s.shine = .85*in_*cut(abs(b.x + b.y*.7 - .02 - .1*(h1(vec2(at_, side)) - .5))
      - .016)*step(b.y, h_.y*.55)*step(-h_.y*.55, b.y);
  if (side > 0. && at_ == 4.) {
    paint(s, vec3(.9412, .7529, .4392), vec3(.7216, .4863, .251), in_);
    s.shine = 0.;
    s.line *= 1. - in_;
    draw(s, pen(d, .8));
    vec2 w = abs(fract(b/.052 + .5) - .5)*.052;
    paint(s, vec3(.8196, .5804, .2706), vec3(.5765, .3529, .1882),
        in_*max(cut(w.x - .0065), cut(w.y - .0065)));
    float bu = max(abs(b.x*.94 + b.y*.34), abs(b.y*.94 - b.x*.34)) - .03;
    paint(s, vec3(1., .9412, .6275), vec3(.8471, .6902, .3765), cut(bu)*in_);
    draw(s, pen(bu, .7)*in_);
  } else if (on_ > 0.) {
    float m = length(max(abs(b) - h_ + .058, 0.)) - .03,
        l = cut(max(m, b.y - h_.y*(on_*2. - 1.)))*in_;
    dye(s, M_HOT, l);
    s.glow = max(s.glow, l);
    s.shine *= 1. - l;
    s.line *= 1. - l;
    draw(s, .8*pen(m, .7)*in_);
  }
  if (side < 0. && out_) {
    float k = broken(vec2(ax - 1.49, q.z - .02), 6., .27);
    draw(s, cut(k));
    s.shine *= cut(-k);
  }
} else if (id == 11 || id == 18) s.shine = .9*cut(.95 - nh);
else if (id == 13) {
  vec3 p = q - vec3(.62362, .51853, -2.10192);
  p = normalize(vec3(p.x*.8 + p.z*.6, p.y, p.z*.8 - p.x*.6));
  float st = abs(p.z + 1.1*(p.x*p.x - p.y*p.y))*.105/length(vec3(2.2*p.x, -2.2*p.y, 1.))
      - .01;
  s.tone += .06;
  dye(s, M_PALE, cut(st));
  draw(s, pen(st, .6));
} else if (id == 14) {
  s.glow = .8;
  s.lit = vec3(.7843, 1., .6902);
  s.shade = vec3(.3451, .8784, .5412);
  s.shine = cut(.93 - nh);
} else if (id == 15) s.shine = .8*cut(.975 - nh);
else if (id == 16) s.tone = 0.;
else if (id == 17) {
  s.tone = 0.;
  draw(s, .5*fine*pen(vX.w - .012 - .006*sin(vX.z*23.), .6)*step(-.06, vX.z));
  draw(s, .5*fine*pen(vX.w + .021 + .005*sin(vX.z*17.), .6)*step(vX.z, .05));
} else if (id == 19) {
  float b = q.y - -.795;
  dye(s, M_CREAM, cut(abs(b) - .034));
  draw(s, .9*pen(abs(b) - .034, .8));
  s.shine = .9*cut(abs(nh - .9) - .035);
} else if (id == 21) {
  float w = length(q.xz), on_ = max(uSat.y, uSat.z);
  dye(s, M_PALE, 1. - sat(on_));
  s.glow = max(s.glow, sat(on_));
  s.lit = mix(s.lit, vec3(1., 1., .96), sat(on_ - 1.));
  draw(s, .8*(1. - sat(on_))*max(pen(w - .22, .8), pen(w - .11, .8)));
  s.shine = (1. - sat(on_))*cut(abs(nh - .9) - .04);
} else if (id == 22) {
  s.glow = 1.;
  s.line = 0.;
  s.lit = vec3(.9569, 1., .651);
  s.shade = s.lit;
} else if (id == 23) {
  float v = abs(vX.w), u = vX.z, w = v + 1.15*u
      - .34*vn(vec2(vX.w*2.4 + float(id), u*4.5 - uClock*7.));
  s.glow = 1.;
  s.line = 0.;
  s.lit = mix(vec3(1., .6039, .1804), vec3(1., .7765, .2431), cut(w - .92));
  s.lit = mix(s.lit, vec3(1., .9412, .651), cut(w - .48));
  s.shade = s.lit;
} else if (id == 24) {
  float y = dot(s.N, s.V);
  s.glow = 1.;
  s.line = 0.;
  s.lit = mix(vec3(1., .7765, .2431), vec3(1., .9647, .8), cut(.42 - y));
  s.shade = s.lit;
}
if (uSat.z > .01 && id < 21) {
  float k = uSat.z*.92, y = dot(s.N, normalize(vec3(uBone(0).z, uBone(1).z, uBone(2).z)));
  vec3 a = mix(s.lit*vec3(.4, .24, .3), vec3(1., .698, .2353), cut(.42 - y));
  s.lit = mix(s.lit, a, k);
  s.shade = mix(s.shade, a*.8, k);
  s.shine *= 1. - k;
}
s.line = sat(s.line);
