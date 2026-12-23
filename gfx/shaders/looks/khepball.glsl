// Khep's ball.
// Numbers: 0 uBall.
//// head
#define uBall NUMBER(0)

#include "rose.glsl"

const int M_CRUST = 0;
const int M_HOT = 1;
const int M_BRASS = 2;
const int M_IVORY = 3;
const int M_WOOD = 4;
const int M_STEEL = 5;
const int M_GREEN = 6;
const int M_YELLOW = 7;
const int M_CAP = 8;
const int M_GEM = 9;
const int M_STONE = 10;
const int M_DARK = 11;
const int M_TEAM = 12;

void blaze(inout Surf s, float k, float pale) {
  if (k <= 0.) return;
  float f = dot(s.N, s.V) + .5*(pale - .5);
  vec3 a = mix(vec3(.949, .549, .1098), vec3(1., .7098, .1725), cut(.44 - f));
  a = mix(a, vec3(1., .8314, .3216), cut(.68 - f));
  a = mix(a, vec3(1., .9216, .5961), cut(.88 - f));
  a = mix(a, vec3(.8784, .4627, .102), max(
      .75*engrave(s.h, s.dh, .06 + .4*sat(.62 - f), uPrint.x), .85*s.line));
  s.lit = mix(s.lit, a, k);
  s.shade = mix(s.shade, a, k);
  s.glow = max(s.glow, k);
  s.shine *= 1. - k;
  s.line *= 1. - k;
}

//// detail
vec3 q = vQ;
float R = uBall.x, burn = uBall.y, nh = dot(s.N, normalize(s.L + s.V)), sx = sign(q.x);
if (id >= 100) {
  float i = float(id - 100), deep = length(q), g = max(grad(vX.z), grad(vX.w)), t = uClock;
  vec4 z = h4(vec2(i, 3.)), y = h4(vec2(i, 9.));
  s.h = vX.x*R;
  s.dh = perPixel(normalize(vG), s.N, s.V, s.px);
  if (z.x < .34) paint(s, vec3(.2078, .1608, .4941), vec3(.0941, .0667, .2745), 1.);
  else if (z.x > .72) paint(s, vec3(.3529, .2667, .7059), vec3(.1725, .1137, .4), 1.);
  vec2 p = spin(vX.zw, -z.y*TAU), o = (y.xy - .5)*.24;
  float r = (.085 + .06*z.w)*(1. + .16*sin(t*(1.3 + 1.6*y.z) + y.w*TAU)),
      st = min(spark(p - o, r, .22), spark(spin(p - o, -PI*.25), r*.55, .36)), au = 0.,
      iv = fill(st, g);
  float band = abs(dot(q, vec3(.36, .8, .48)) + .07*sin(q.x*7. + 1.) + .05*sin(q.z*11.))
      - .17;
  vec2 cell = floor(vX.zw/.062);
  vec4 u = h4(cell + i*31.);
  paint(s, s.lit*vec3(1.42, 1.34, 1.18), s.shade*vec3(1.55, 1.42, 1.25), cut(band));
  iv = max(iv, step(.3 + 4.*max(0., band + .05),
      u.z)*fill(length(vX.zw - (cell + .2 + .6*u.xy)*.062) - .0035 - .0065*u.w*u.w, g));
  for (int k = 0; k < 6; k++) {
    vec4 d = h4(vec2(i*7. + float(k), 21.));
    vec2 e = p - (d.xy - .5)*.66;
    iv = max(iv, fill(length(e) - .006 - .011*d.z*d.z,
        g)*step(.1, length(e + (d.xy - .5)*.66 - o)));
  }
  vec2 e = p + o*1.5 + (o.x < 0. ? vec2(-.09, 0.) : vec2(.09, 0.));
  if (z.z < .22) au = fill(max(length(e) - .062, .052 - length(e - vec2(.026, .012))), g);
  else if (z.z < .42) {
    vec2 w = spin(e, -.5);
    w.y *= 3.;
    float b = length(e) - .04, ring = abs(length(w) - .08) - .01;
    au = max(fill(b, g), fill(max(ring, -max(b - .008, -w.y)), g*2.));
  }
  else if (z.z < .66) {
    vec2 a = vec2(-.17, -.1), b = vec2(-.05, .04), d = vec2(.08, -.03), f = vec2(.19, .12);
    float w = min(seg(p, a, b), min(seg(p, b, d), seg(p, d, f))),
        k = min(min(length(p - a), length(p - b)), min(length(p - d), length(p - f)))
        - .015;
    au = max(.9*stroke(w, g, 1.)*fill(.01 - k, g), fill(k, g));
  }
  dye(s, M_BRASS, au);
  s.lit = mix(s.lit, uInks(M_HOT*2), au);
  dye(s, M_IVORY, iv);
  s.glow = max(s.glow, .92*max(iv, .7*au));
  s.line *= 1. - .92*iv;
  float seam = vX.y;
  paint(s, vec3(.9412, .5882, .1647), vec3(.7843, .4, .1176),
      fill(seam - .011 - .024*uBall.z*uBall.z, grad(seam)));
  s.spec = vec3(1., .8902, .6275);
  float on_ = sat(burn*1.9 - .9*z.w), f = seam
      - .42*on_ - .02*on_*sin(vX.z*38. + i)*sin(vX.w*41.), hot = on_ > 0. ? cut(f) : 0.;
  if (hot < 1. && on_ > 0.)
    paint(s, vec3(.1647, .0627, .1882), vec3(.0863, .0314, .1098), cut(f - .035));
  float heat = max(hot, cut(deep - .985));
  blaze(s, heat, vn3(q*3.4 + vec3(z.x*5., -t*.42, t*.2)));
  s.lit = mix(s.lit, vec3(.7686, .3843, .102),
      heat*cut(vn3(q*4.6 + vec3(7., t*.17, 3.)) - .19));
  s.shade = mix(s.shade, s.lit, heat);
  s.lit = mix(s.lit, vec3(1., .9647, .8), iv*hot);
} else if (id == 1) {
  float f = vn3(q*5. + vec3(0., uClock*.35, uClock*.2));
  s.lit = mix(mix(vec3(.9608, .6039, .1333), vec3(1., .7882, .2667), cut(.46 - f)),
      vec3(1., .9529, .7686), max(burn, cut(.68 - f)));
  s.shade = s.lit;
  s.glow = 1.;
  s.line = 0.;
  s.shine = 0.;
} else if (id == 2) {
  float u = vX.z, v = abs(vX.w), in_ = v - .62*(1. - u) + .06;
  s.lit = mix(vec3(1., .7098, .1725), vec3(1., .8863, .4784), cut(in_));
  s.shade = s.lit;
  s.glow = 1.;
  s.line = 0.;
  s.shine = 0.;
} else {
  if (id == 3) {
    s.tone = .03;
  } else if (id == 4) {
    float k = min(length(vec2((fract(vX.z/TAU*5.) - .5)*.19, vX.w - .148)) - .034,
        .264 - vX.w), g = grad(vX.w);
    dye(s, M_IVORY, fill(k, g));
    draw(s, .8*stroke(k, g, .7));
    s.shine = cut(.95 - nh);
  } else if (id == 5) {
    metal(s, 1.);
    draw(s, .8*bars(vX.w/.03, .34)*step(.14, vX.w)*step(vX.w, .3));
  } else if (id == 6 || id == 22 || id == 19 || id == 24) metal(s, 1.);
  else if (id == 9) {
    metal(s, 1.);
    draw(s, .8*pen(length(vX.zw) - .115, .8));
  } else if (id == 7) {
    float l = max(abs(vX.w - .15) - .048, abs(vX.z - PI) - 1.9);
    s.shine = cut(abs(nh - .84) - .07);
    dye(s, M_IVORY, cut(l));
    s.shine *= 1. - cut(l);
    draw(s, .8*pen(l, .8));
    draw(s, cut(starf(vec2((vX.z - PI)*.11, vX.w - .15), 4., .038, .3)));
  } else if (id == 10) s.tone = .03;
  else if (id == 11) {
    draw(s, cut(length(vec3(q.x + .275, q.y - .055, abs(q.z) - .034)) - .017));
    draw(s, .8*pen(q.x + .305 + q.z*q.z*4., .8)*step(abs(q.z), .035));
  } else if (id == 12) {
    float eye = length(vec3(abs(q.x) - .066, q.y - .228, q.z - .118));
    dye(s, M_IVORY, cut(eye - .027));
    draw(s, cut(eye - .017));
    s.shine = max(s.shine, cut(length(vec3(abs(q.x) - .066, q.y - .236, q.z - .126))
        - .008));
    vec2 w = vec2(q.z + .045, (q.y - .055)*1.5);
    draw(s, .9*pen(max(length(w) - .085, -q.z - .13), .9)*step(.06, abs(q.x)));
    s.shine = max(s.shine, cut(.96 - nh));
  } else if (id == 13) draw(s, .9*pen(q.y - .188, .8));
  else if (id == 14) {
    s.tone = .04;
    draw(s, .8*pen(length(vec2(q.z + .1, q.y - .22)) - .105, .8)*step(.05, abs(q.x)));
  } else if (id == 15) {
    vec2 k = vX.zw;
    float w = .068 + .03*smoothstep(-.03, .08, k.y);
    vec2 a = vec2(abs(k.x) - w + .016, (fract(k.y/.052) - .5)*.052);
    dye(s, M_BRASS, fill(length(a) - .0115,
        max(grad(k.x), grad(k.y)))*step(abs(k.y), .14)*step(.5, abs(vO.y)));
  } else if (id == 16) s.tone = .05;
  else if (id == 17) {
    metal(s, 1.);
    draw(s, .9*fill(length(vec2((fract(vX.z/.29) - .5)*.29, vX.w)) - .017, grad(vX.w)));
  } else if (id == 18) blaze(s, 1., .7);
  else if (id == 36) {
    s.tone = -.05;
    draw(s, .6*pen(vX.w - .93, .7));
  } else if (id == 37) {
    vec2 k = vX.zw;
    float one = min(max(abs(k.x) - .0125, abs(k.y) - .046),
        min(seg(k, vec2(0., .042), vec2(-.022, .022)) - .01,
        max(abs(k.y + .04) - .01, abs(k.x) - .03)));
    draw(s, cut(one));
    draw(s, .8*pen(length(k) - .07, .8));
    s.shine = cut(.985 - nh)*(1. - cut(one - .01));
  } else if (id == 38) {
    draw(s, .8*pen(abs(vX.z) - .031, .7));
    s.dark -= .1;
  } else if (id == 20) {
    float a = dot(vO, vec3(.6, .2, .77));
    s.lit = mix(s.lit, vec3(.9137, .8667, 1.), step(.55, a));
    s.shade = mix(s.shade, vec3(.3569, .251, .6118), step(a, -.4));
    s.spec = vec3(1.);
  } else if (id == 21) {
    vec2 k = vec2(q.x, -q.z);
    float moon_ = length(k - vec2(.105, .035)) - .245;
    s.tone = -.05;
    paint(s, vec3(.5608, .5098, .8118), vec3(.3294, .2784, .6118),
        cut(moon_)*step(0., k.x + 0.)*step(.5, 1.)*cut(length(k) - .275));
    draw(s, .9*pen(length(k) - .275, .8));
    vec2 e = vec2(abs(k.x) - .125, k.y - .045);
    draw(s, cut(max(abs(length(e - vec2(0., .035)) - .062) - .0095, e.y + .004)));
    draw(s, cut(length(vec2(abs(k.x) - .036, (k.y + .098)*.8)) - .0125));
    draw(s, cut(max(abs(length(k - vec2(0., -.085)) - .085) - .008, k.y + .128)));
    paint(s, vec3(.949, .6353, .2902), vec3(.7216, .4392, .1725),
        cut(length(vec2(abs(k.x) - .195, k.y + .055)) - .034));
    vec2 u = k - vec2(0., .165);
    float cr = max(length(u) - .052, .044 - length(u - vec2(.022, .008)));
    dye(s, M_BRASS, cut(cr));
    draw(s, .8*pen(cr, .7));
  } else if (id == 23) draw(s, .7*bars(vX.x/.036, .2));
  else if (id == 25 || id == 26) {
    bool one = id == 25;
    vec2 k = vX.zw;
    if ((dot(vO, vec3(0., 0., 1.)) > 0.) != one) k.x = -k.x;
    float face_ = step(.5, abs(vO.z));
    k -= vec2(k.x*0. + (vX.z == k.x ? .015 : -.015), 0.);
    float w = (one ? min(min(min(min(min(min(
        min(min(min(min(min(min(min(min(min(min(
        min(min(min(min(min(min(seg(k, vec2(-.1701, -.044), vec2(-.1701, .044)),
        seg(k, vec2(-.1701, .044), vec2(-.1408, -.0147))),
        seg(k, vec2(-.1408, -.0147), vec2(-.1115, .044))),
        seg(k, vec2(-.1115, .044), vec2(-.1115, -.044))),
        seg(k, vec2(-.0616, -.044), vec2(-.0763, -.0293))),
        seg(k, vec2(-.0763, -.0293), vec2(-.0763, .0293))),
        seg(k, vec2(-.0763, .0293), vec2(-.0616, .044))),
        seg(k, vec2(-.0616, .044), vec2(-.0323, .044))),
        seg(k, vec2(-.0323, .044), vec2(-.0176, .0293))),
        seg(k, vec2(-.0176, .0293), vec2(-.0176, -.0293))),
        seg(k, vec2(-.0176, -.0293), vec2(-.0323, -.044))),
        seg(k, vec2(-.0323, -.044), vec2(-.0616, -.044))),
        seg(k, vec2(.0323, -.044), vec2(.0176, -.0293))),
        seg(k, vec2(.0176, -.0293), vec2(.0176, .0293))),
        seg(k, vec2(.0176, .0293), vec2(.0323, .044))),
        seg(k, vec2(.0323, .044), vec2(.0616, .044))),
        seg(k, vec2(.0616, .044), vec2(.0763, .0293))),
        seg(k, vec2(.0763, .0293), vec2(.0763, -.0293))),
        seg(k, vec2(.0763, -.0293), vec2(.0616, -.044))),
        seg(k, vec2(.0616, -.044), vec2(.0323, -.044))),
        seg(k, vec2(.1115, -.044), vec2(.1115, .044))),
        seg(k, vec2(.1115, .044), vec2(.1701, -.044))),
        seg(k, vec2(.1701, -.044), vec2(.1701, .044)))
        : min(min(min(min(min(min(min(min(min(
        min(min(min(min(min(min(min(min(min(seg(k, vec2(-.1701, -.044), vec2(-.1701, .044)),
        seg(k, vec2(-.1115, -.044), vec2(-.1115, .044))),
        seg(k, vec2(-.1701, 0.), vec2(-.1115, 0.))),
        seg(k, vec2(-.0616, -.044), vec2(-.0763, -.0293))),
        seg(k, vec2(-.0763, -.0293), vec2(-.0763, .0293))),
        seg(k, vec2(-.0763, .0293), vec2(-.0616, .044))),
        seg(k, vec2(-.0616, .044), vec2(-.0323, .044))),
        seg(k, vec2(-.0323, .044), vec2(-.0176, .0293))),
        seg(k, vec2(-.0176, .0293), vec2(-.0176, -.0293))),
        seg(k, vec2(-.0176, -.0293), vec2(-.0323, -.044))),
        seg(k, vec2(-.0323, -.044), vec2(-.0616, -.044))),
        seg(k, vec2(.0176, -.044), vec2(.0176, .044))),
        seg(k, vec2(.0176, .044), vec2(.0469, -.0147))),
        seg(k, vec2(.0469, -.0147), vec2(.0763, .044))),
        seg(k, vec2(.0763, .044), vec2(.0763, -.044))),
        seg(k, vec2(.1701, .044), vec2(.1115, .044))),
        seg(k, vec2(.1115, .044), vec2(.1115, -.044))),
        seg(k, vec2(.1115, -.044), vec2(.1701, -.044))),
        seg(k, vec2(.1115, 0.), vec2(.1555, 0.)))) - .0095;
    draw(s, face_*cut(w));
    draw(s, .8*face_*pen(abs(k.y) - .07, .7)*step(abs(k.x), .19));
    s.tone = -.05;
  } else if (id == 27) {
    vec2 k = vX.zw;
    float edge = max(abs(k.x), abs(k.y)), in_ = cut(edge - .152);
    paint(s, vec3(.7529, .4784, .2824), vec3(.4353, .251, .1882), 1. - in_);
    draw(s, .9*pen(edge - .152, .9)*step(edge, .19));
    draw(s, .8*in_*bars(k.x/.076 + .5, .07));
    float up = 9.;
    for (int j = -1; j <= 1; j += 2) {
      vec2 e = vec2(k.x - float(j)*.058, k.y);
      up = min(up, min(max(abs(e.x) - .012, max(-.075 - e.y, e.y - .03)),
          max(abs(e.x) + (e.y - .085)*.7 - .002, .022 - e.y)));
    }
    dye(s, M_IVORY, in_*cut(up));
    s.line *= 1. - in_*cut(up);
  } else if (id == 28) {
    s.tone = .03;
    float k = facet(q.xz*7. + q.y*5.);
    paint(s, vec3(.6039, .5608, .7843), vec3(.3608, .3216, .5804), cut(.62 - k));
  } else if (id == 30) s.shine = cut(abs(nh - .88) - .05)*.8;
  else if (id == 32) {
    float a = vX.z*8., f = clamp(8.*min(grad(vX.z), grad(fract(vX.z + .5))), 1e-4, 4.),
        odd = step(.5, fract(floor(a)*.5 + .01));
    dye(s, M_IVORY, odd);
    draw(s, .9*bars(a, .035, f));
    draw(s, .9*pen(vX.w - .9, .8));
    s.shine = cut(.965 - nh);
  } else if (id == 33) {
    vec2 k = vec2(vX.z - .27, (vX.w - .5)*.42);
    float st = starf(k, 8., .085, .42);
    dye(s, M_IVORY, cut(st));
    draw(s, .8*pen(st, .7));
    draw(s, .8*pen(min(vX.w, 1. - vX.w) - .08, .7));
    s.dark -= .1;
  } else if (id == 34) {
    draw(s, .75*bars(vX.z/TAU*14., .22)*step(vX.w, .52));
  } else if (id == 35) s.tone = .02;
  if (burn > 0.) {
    float k = id == 18 ? 0. : sat(burn*1.7 - .35);
    vec3 a = mix(vec3(.2902, .1216, .1333),
        vec3(1., .7098, .1725), cut(dot(s.N, s.V) - .36));
    s.lit = mix(s.lit, a, k*.92);
    s.shade = mix(s.shade, a*.85, k*.92);
    s.glow = max(s.glow, .75*k);
    s.shine *= 1. - k;
  }
}
s.line = sat(s.line);
