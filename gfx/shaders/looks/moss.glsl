// Moss.
// Numbers: 0 uFace, 1 uGaze, 2 uBud, 3 uBeds.
//// head
#include "plants.glsl"

const vec4 WORDS[42] = vec4[](vec4(-.5865, .03, -.4732, .03),
    vec4(-.5298, .03, -.5298, -.14), vec4(-.4222, -.14, -.4222, .03),
    vec4(-.3088, -.14, -.3088, .03), vec4(-.4222, -.055, -.3088, -.055),
    vec4(-.2578, -.14, -.2578, .03), vec4(-.0935, .03, -.2068, .03),
    vec4(-.2068, .03, -.2068, -.055), vec4(-.2068, -.055, -.0935, -.055),
    vec4(-.0935, -.055, -.0935, -.14), vec4(-.0935, -.14, -.2068, -.14),
    vec4(.2068, .03, .0935, .03), vec4(.0935, .03, .0935, -.055),
    vec4(.0935, -.055, .2068, -.055), vec4(.2068, -.055, .2068, -.14),
    vec4(.2068, -.14, .0935, -.14), vec4(.2578, -.14, .2578, .03),
    vec4(.3088, -.14, .3088, .03), vec4(.3088, .03, .3938, .03),
    vec4(.3938, .03, .4222, -.055), vec4(.4222, -.055, .3938, -.14),
    vec4(.3938, -.14, .3088, -.14), vec4(.5865, .03, .4732, .03),
    vec4(.4732, .03, .4732, -.14), vec4(.4732, -.14, .5865, -.14),
    vec4(.4732, -.055, .5582, -.055), vec4(-.3032, -.38, -.3032, -.21),
    vec4(-.3032, -.21, -.2182, -.21), vec4(-.2182, -.21, -.1898, -.295),
    vec4(-.1898, -.295, -.2182, -.38), vec4(-.2182, -.38, -.3032, -.38),
    vec4(-.1388, -.38, -.1388, -.21), vec4(-.1388, -.21, -.0255, -.21),
    vec4(-.0255, -.21, -.0255, -.38), vec4(-.0255, -.38, -.1388, -.38),
    vec4(.0255, -.21, .0538, -.38), vec4(.0538, -.38, .0822, -.2667),
    vec4(.0822, -.2667, .1105, -.38), vec4(.1105, -.38, .1388, -.21),
    vec4(.1898, -.38, .1898, -.21), vec4(.1898, -.21, .3032, -.38),
    vec4(.3032, -.38, .3032, -.21));
#define uFace NUMBER(0)
#define uGaze NUMBER(1)
#define uBud NUMBER(2).x
#define uBeds NUMBER(3).x
const vec2 BEDS[8] = vec2[](vec2(.51, .24),
    vec2(-.62, .19), vec2(-.05, -.49), vec2(.14, .27), vec2(-.66, -.1), vec2(.57, .12),
    vec2(-.05, .3), vec2(-.67, .04));

float tufts(vec2 q, float size, out vec4 r) {
  vec2 p = q/size, i = floor(p);
  r = h4(i + 40.);
  vec2 w = (p - i - .5 - (r.xy - .5)*.5)*size;
  float k = size/.085;
  return min(min(cap(w, vec2(-.007, -.02)*k, vec2(-.018, .012)*k, .0042*k, .001),
      cap(w, vec2(0., -.021)*k, vec2(.001, .03)*k, .0046*k, .001)),
      cap(w, vec2(.007, -.02)*k, vec2(.019, .006)*k, .004*k, .001));
}

//// detail
vec3 q = vQ - vec3(0., 0., .16);
float nh = dot(s.N, normalize(s.L + s.V));
vec2 o = vX.zw;
if (id == 1) {
  s.dark = s.dark*.5 - .1;
  float along = vX.x, crease = abs(fract(along/.105 + .5) - .5)*.105;
  if (along < 1.06)
    draw(s, pen(crease, .9)*smoothstep(.18, .3, along)*(1. - smoothstep(.96, 1.06, along)));
  s.shine = max(s.shine, cut(.985 - nh)*.8);
  vec3 w = vec3(q.x, q.y - 1.2, q.z - 1.15)/1.16 + vec3(0., 1.2, 1.15);
  float ax = abs(w.x);
  REGION(w.z - 1.12)
    vec2 e = vec2(ax - .185, w.y - 1.45);
    float shut = max(uFace.x, 0.), wide = max(-uFace.x, 0.), tryin = uGaze.z,
        grin = max(uFace.w, 0.), glum = max(-uFace.w, 0.), sx = sign(w.x);
    vec2 er = vec2(.112, .122);
    float in0 = (length(e/er) - 1.)*er.x;
    float k = -.26 + (uFace.y > 0. ? .62 : .24)*uFace.y,
        top = mix(mix(.052, .125, wide), -.074, shut) - .022*tryin*(1. - shut),
        low = mix(-.125, -.082, shut) + (.04*grin + .035*tryin)*(1. - shut);
    float up_ = e.y - top - e.x*k*(1. - .7*shut) + e.x*e.x*1.4*(1. - shut),
        down = low - e.x*e.x*1.2*grin - e.y, open_ = max(in0, max(up_, down)),
        white = cut(open_);
    float lid = max((length((e - vec2(0., .012))/(er*1.24)) - 1.)*er.x, -up_),
        kl = cut(lid);
    s.lit = mix(s.lit, s.lit*vec3(1.08, 1.06, 1.02), kl);
    s.line *= 1. - kl;
    draw(s, pen(lid, .9)*step(-.02, e.y));
    draw(s, .8*pen(up_ - .03, .5)*kl);
    draw(s, .6*pen(up_ - .055, .4)*kl);
    REGION(.02 - open_)
      paint(s, vec3(1., .985, .93), vec3(.8627, .7922, .749), white);
      s.dark = mix(s.dark, -.2, white);
      s.line *= 1. - white;
      s.shine *= 1. - white;
      vec2 g = vec2(e.x*sx - uGaze.x*.034, e.y + .008 - uGaze.y*.03);
      g.x += sx*.01;
      float di = length(g) - .07, ii = cut(di)*white*(1. - uGaze.w);
      paint(s, vec3(.8863, .5686, .1647), vec3(.6588, .3765, .1216), ii);
      paint(s, vec3(1., .7765, .2902), vec3(.8157, .5412, .1725),
          cut(length(g - vec2(0., -.026)) - .044)*ii);
      paint(s, vec3(.1647, .0627, .2039), vec3(.1098, .0392, .1725),
          cut(length(g) - .04)*ii);
      draw(s, pen(di, .8)*white*(1. - uGaze.w));
      float a = atan(g.y, g.x), sp = abs(fract(length(e)/.036 - a/TAU + uClock*.9)
          - .5)*.036 - .007;
      draw(s, cut(sp)*white*uGaze.w);
      float shade_ = cut(-(up_ + .022))*white;
      s.lit = mix(s.lit, s.lit*vec3(.8, .7, .74), shade_);
      s.shade = mix(s.shade, s.shade*vec3(.8, .72, .76), shade_);
      float spark = max(cut(length(g - vec2(-.026, .024)) - .019),
          cut(length(g - vec2(.024, -.028)) - .01))*white*(1. - uGaze.w);
      paint(s, vec3(1.), vec3(1., .97, .94), spark);
      s.line *= 1. - spark;
      s.dark -= spark;
      draw(s, cut(abs(up_) - .0075)*step(in0, .004));
      draw(s, pen(max(in0, down), .8)*step(up_, 0.));
  END_REGION
  draw(s, .8*pen((length((e - vec2(0., .02))/(er*vec2(1.22, 1.42))) - 1.)*er.x,
      .6)*step(e.y, -.06)*step(abs(e.x), .1));
  for (int j = 0; j < 3; j++) {
    float f = float(j - 1);
    vec2 p = e - vec2(.135, f*.03 - .02);
    draw(s, (.55 + .45*grin)*cut(cap(p, vec2(0.),
        vec2(.05 + .03*grin, f*.028 - .012), .0045, .0012)));
  }
  draw(s, cut(cap(vec2(ax, w.y), vec2(.03, 1.318), vec2(.05, 1.335), .01, .005))*step(1.5,
      w.z));
  float curve = 1.7*grin - 1.5*glum, mid = 1.078 - .012*grin, half_ = .17 + .05*grin;
  vec2 m = vec2(w.x, w.y - mid - curve*w.x*w.x);
  float hi = .012 + .024*uFace.z, lo = .012 + .105*uFace.z,
      dm = max(m.y > 0. ? m.y - hi*(1. - m.x*m.x/(half_*half_))
      : -m.y - lo*(1. - pow(abs(m.x)/half_, 2.4)), ax - half_),
      mi = cut(dm)*step(.03, uFace.z + max(glum - .4, 0.) + tryin*.5);
  REGION(w.z - 1.3)
    paint(s, vec3(.3529, .1098, .2353), vec3(.2118, .051, .1961), mi);
    s.dark *= 1. - mi;
    s.line *= 1. - mi;
    paint(s, vec3(.851, .4784, .3216), vec3(.5569, .2275, .3137),
        cut(max(dm + .004, length((m - vec2(0., -lo - .006))/vec2(1.25, 1.)) - .052))*(1.
        - tryin));
    float teeth = max(dm + .003, abs(abs(m.y + (lo - hi)*.5)
        - mix(.03, .0115, max(tryin, glum))) - .0105),
        kt = cut(teeth)*max(tryin, step(.35, glum))*mi;
    paint(s, vec3(1., .97, .86), vec3(.8549, .7843, .7294), kt);
    draw(s, .9*pen(abs(fract(w.x/.044 + .5) - .5)*.044, .6)*kt);
    draw(s, pen(dm, 1.)*(mi + step(uFace.z, .03)));
    draw(s, cut(abs(m.y) - .005)*step(ax, half_)*(1. - mi));
    draw(s, cut(cap(vec2(ax, w.y), vec2(half_ - .004, mid + curve*half_*half_),
        vec2(half_ + .024, mid + curve*half_*half_ + .014*grin - .02*glum), .005, .009)));
  END_REGION
  END_REGION
  REGION(min(w.y - 1.26, 1.36 - w.z))
    vec2 r = vec2(1., 1.7320508), p = vec2(atan(w.x, 1.2 - w.z + .3)*.4, w.y)/.105,
        a = mod(p, r) - r*.5, b = mod(p + r*.5, r) - r*.5,
        f = dot(a, a) < dot(b, b) ? a : b, i = p - f;
    f = abs(f);
    float d = max(f.x, f.x*.5 + f.y*.8660254) - .43;
    draw(s, .6*pen(d*.105, .7)*step(.18, h1(floor(i*2. + .5) + 90.)));
  END_REGION
} else if (id == 2 || id == 3) {
  s.dark -= .06;
  float a = atan(q.x - sign(q.x)*.5, vQ.z - (vQ.z > 0. ? .48 : -.46)), y = q.y/.1;
  vec2 p = vec2(a*1.9 + .5*mod(floor(y), 2.), y),
      f = vec2(fract(p.x) - .5, 1. - fract(p.y));
  if (id == 2) {
    float d = (length(f*vec2(1., .92)) - .6)*.1, g = max(grad(q.y), s.px);
    draw(s, stroke(d, g, .8)*step(2., y)*step(.3, h1(floor(p) + 5.)));
  }
} else if (id == 4) s.dark += .15;
else if (id == 6 || id == 7) {
  s.dh = grad(s.h);
  s.tone = .04 + .14*sat(1. - vX.z*2.2);
  s.dark -= .04;
  float a = abs(vX.w);
  draw(s, .75*pen(a - .36 + .1*sin(vX.z*7.),
      .6)*smoothstep(.1, .3, vX.z)*(1. - smoothstep(.7, .88, vX.z)));
  draw(s, .6*pen(vX.w + .06 - .05*sin(vX.z*8.),
      .5)*smoothstep(.3, .5, vX.z)*(1. - smoothstep(.8, .96, vX.z)));
} else if (id == 5) {
  s.shine = cut(.955 - nh);
  s.dark -= .35;
} else if (id == 8 || id == 91 || id == 94 || id == 88) metal(s, 1.);
else if (id >= 20 && id < 58) {
  s.tone = .02;
  s.dark -= .26;
  float g = max(grad(o.x), grad(o.y));
  if (id < 40) draw(s, .6*fill(ticks(o*1.3 + float(id), .42, .5)/1.3, g));
  float sg = 1.;
  if (id == 24) {
    vec2 a = o - vec2(0., -.86), p = vec2(dot(a, vec2(-1., -0.)),
        -dot(a, vec2(0., -1.)))/.15;
    if (dot(p, p) < 1.6)
      sg = min(abs(length(p) - .4) - .075, max(
          length(vec2(abs(fract(atan(p.x, p.y)/TAU*12.) - .5)*TAU/12.*length(p),
          length(p) - .76)*vec2(1., .42)) - .095, .5 - length(p)));
  }
  if (id == 26) {
    vec2 a = o - vec2(.8345, .2081), p = vec2(dot(a, vec2(.2419, -.9703)),
        -dot(a, vec2(.9703, .2419)))/.13;
    if (dot(p, p) < 1.6) sg = max(length(p) - .92, .78 - length(p - vec2(.42, .16)));
  }
  if (id == 27) {
    vec2 a = o - vec2(.7974, -.3222), p = vec2(dot(a, vec2(-.3746, -.9272)),
        -dot(a, vec2(.9272, -.3746)))/.13;
    if (dot(p, p) < 1.6)
      sg = max(abs(fract(length(p)/.3 - atan(p.x, p.y)/TAU) - .5)*.3 - .062,
          length(p) - .92);
  }
  if (id == 29) {
    vec2 a = o - vec2(-.5176, .6868), p = vec2(dot(a, vec2(.7986, .6018)),
        -dot(a, vec2(-.6018, .7986)))/.13;
    if (dot(p, p) < 1.6) sg = starf(p, 5., .98, .34);
  }
  if (id == 30) {
    vec2 a = o - vec2(-.8345, .2081), p = vec2(dot(a, vec2(.2419, .9703)),
        -dot(a, vec2(-.9703, .2419)))/.13;
    if (dot(p, p) < 1.6)
      sg = min(length(p) - .2, abs(length(p)
          - .34 - .52*pow(abs(cos(atan(p.x, p.y)*3.)), .6)) - .065);
  }
  if (id == 31) {
    vec2 a = o - vec2(-.7974, -.3222), p = vec2(dot(a, vec2(-.3746, .9272)),
        -dot(a, vec2(-.9272, -.3746)))/.13;
    if (dot(p, p) < 1.6)
      sg = min(min(abs(length(p) - .84) - .07, abs(length(p) - .48) - .07),
          length(p) - .16);
  }
  if (sg < .3) {
    float d = sg*.13, k = cut(d);
    s.soft = max(s.soft, .55*k*(1. - s.line));
    draw(s, k);
    s.lit = mix(s.lit, s.lit*1.18, cut(d - .007)*(1. - k));
    s.shade = mix(s.shade, s.shade*1.22, cut(d - .007)*(1. - k));
  }
  if (id == 32) {
    float d = 9.;
    vec2 a = vec2(-.4, -.6);
    for (int j = 1; j <= 7; j++) {
      vec2 b = vec2(-.4, -.6) + vec2(-.075, -.045)*float(j)
          + (h2(vec2(float(j), 7.)) - .5)*.07;
      d = min(d, seg(o, a, b) - .012 + .001*float(j));
      a = b;
    }
    draw(s, cut(d));
  }
  if (id == 28)
    for (int r = 0; r < 2; r++)
      for (int j = 0; j < 5; j++) {
        float x = .6 + float(j)*.036, z = -.5 - float(r)*.12;
        vec2 p = o - vec2(x, z);
        draw(s, j < 4 ? cut(cap(p, vec2(0., .04),
            vec2(.006*float(j - 2), -.04), .006, .004))
            : cut(cap(o, vec2(.575, z - .035), vec2(.725, z + .035), .006, .004)));
      }
} else if (id == 10) {
  float k = .62*smoothstep(.004, .011, s.px);
  dye(s, M_SHELL, k*.75);
  s.shade *= 1. - .28*k;
  s.lit *= 1. - .4*k;
  s.dark -= .3*k;
} else if (id == 11) {
  s.dark -= .2;
  s.tone = .1;
} else if (id == 13) {
  s.shine = 0.;
  s.tone = .08;
  if (vO.y < -.5) {
    s.dark -= .1;
    float z = mod(q.z + .43, .54), d = 9.;
    draw(s, .7*pen(min(z, .54 - z), .8));
    for (int i = 0; i < 42; i++) d = min(d, seg(q.xz, WORDS[i].xy, WORDS[i].zw));
    paint(s, vec3(1., .9412, .8118), vec3(.8902, .7961, .6588), cut(d - .0135));
    s.line *= 1. - cut(d - .0135);
  }
} else if (id == 60 || id == 61 || id == 95) {
  s.h = q.x*.8 + q.z*.6;
  s.dh = grad(s.h);
  vec4 r;
  float size = id == 60 ? .11 : .085, d = tufts(q.xz, size, r),
      g = grad(q.x) + grad(q.z)*.5;
  draw(s, .8*fill(d, g)*step(.35, r.z)*sat(1.7 - g*30.));
  if (id == 60 && vO.y > .3) {
    vec2 p = q.xz/size, w = (p - floor(p) - .5)*size;
    float f = length(w) - .021*(.7 + .3*pow(abs(cos(atan(w.x, w.y)*2.5)), .7)),
        k = step(r.w, .1);
    s.line *= 1. - k;
    paint(s, vec3(1., .98, .9), vec3(.8784, .8039, .7216), fill(f, g)*k);
    paint(s, vec3(1., .7529, .251), vec3(.7843, .4706, .1569), fill(length(w) - .007, g)*k);
  }
  if (id == 60 && uBeds > .01)
    for (int i = 0; i < 8; i++) {
      vec2 w = q.xz - BEDS[i];
      float R = .072*smoothstep(0., 1., uBeds - float(i));
      if (R < .004 || dot(w, w) > .02) continue;
      float l = length(w), f = l - R*(.7 + .3*pow(abs(cos(atan(w.x, w.y)*3. + float(i))),
          .6)), k = fill(f - .01, g);
      s.line *= 1. - k;
      s.dark *= 1. - k;
      paint(s, uInks(M_DEEP*2 + 1), uInks(M_DEEP*2 + 1), k);
      paint(s, vec3(1., .98, .9), vec3(.8784, .8039, .7216), fill(f, g));
      paint(s, vec3(1., .7529, .251), vec3(.7843, .4706, .1569), fill(l - R*.34, g));
    }
} else if (id == 64) {
  vec2 p = q.xz - vec2(-.265, -.07);
  float r = length(p);
  s.h = length(p - vec2(-.06, 0.));
  s.dh = grad(s.h);
  s.tone = .12;
  s.dark -= .2;
  for (int j = 0; j < 7; j++) {
    vec4 h = h4(vec2(float(j), 3.));
    float d = starf(p - (h.xy - .5)*.4, 4., .018 + .02*h.z, .22);
    paint(s, vec3(1., .9412, .7686), vec3(.8549, .7686, .9412), cut(d));
  }
  s.shine = max(s.shine, cut(abs(p.x*.7 + p.y*.7 + .13) - .014)*step(abs(p.x - p.y), .13));
  draw(s, pen(r - .245, 1.));
} else if (id == 70 || id == 71 || id == 87) {
  s.dh = grad(s.h);
  s.tone = .06;
  s.dark -= .12;
  if (id == 70) {
    float b = abs(fract(vX.w/.045 + .8*vn(vec2(vX.z*9., vX.w*20.))) - .5)*.045;
    draw(s, .7*pen(b, .7)*step(.35, vn(vec2(vX.z*14., floor(vX.w/.045)*3.))));
  }
} else if (id == 96) {
  float a = vX.z, b = vX.w;
  vec2 e = vec2(abs(sin(a))*sin(b), -cos(b)) - vec2(.62, .16);
  float front = step(0., cos(a));
  float d = (length(e) - .3)*.088, k = cut(d)*front;
  paint(s, vec3(1., .98, .92), vec3(.8784, .8157, .8627), k);
  s.line *= 1. - k;
  draw(s, pen(d, .8)*front);
  float i = (length(e - vec2(.02, -.02)) - .17)*.088;
  draw(s, cut(i)*front);
  s.shine = cut((length(e - vec2(-.05, .08)) - .06)*.088)*front;
  s.spec = vec3(1.);
} else if (id == 77) draw(s, .8*bars(vX.w/.01, .3));
else if (id == 82) {
  s.shine = cut(.978 - nh);
  s.dark -= .1;
} else if (id == 80 || id == 81) s.tone = .08;
else if (id == 63 || id == 62) s.dark -= .15;
else if (id == 90 || id == 92) {
  s.dark -= .1;
  if (id == 90) {
    s.N = normalize(s.N*.45 + vec3(0., .55*clamp(s.N.y*8. + .8, -1., 1.), 0.));
    draw(s, .9*pen(vX.w - .1, .6));
    float side = (.5 - abs(vX.z - .5))*(1. - vX.w)*.29 - .02;
    draw(s, .7*thread(side, vX.w*.4, .03, .5));
  }
} else if (id == 93) {
  s.dark -= .1;
  if (vO.y > -.4 && length(vX.zw) > .07)
    draw(s, .8*pen(abs(fract(atan(vX.z, vX.w)/TAU*14.) - .5)*.05, .6));
} else if (id == 97) {
  s.dark -= .2;
  float d = min(cap(o, vec2(.004, -.036), vec2(.004, .036), .009, .009),
      min(cap(o, vec2(.004, .036), vec2(-.022, .018), .009, .006),
      cap(o, vec2(-.018, -.038), vec2(.026, -.038), .007, .007)));
  draw(s, cut(d));
  draw(s, .7*pen(length(o) - .06, .7));
} else if (id == 89) {
  if (m == M_CREAM) dye(s, M_TEAM, cut(abs(sin(vX.z*2.5))*.05 - .003 - .043*uBud));
} else {
  grown(s, id, nh);
}
s.line = sat(s.line);
