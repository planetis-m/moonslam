// Nox, with the night sky in the cloak.
// Numbers: 0 uFace, 1 uGaze, 2 uNox.
//// head
#define uFace NUMBER(0)
#define uGaze NUMBER(1)
#define uNox NUMBER(2)
const int M_NIGHT = 0;
const int M_BONE = 1;
const int M_TEAM = 2;
const int M_MOON = 3;
const int M_DARK = 4;
const vec3 STARS[21] = vec3[21](vec3(-1.65, .5, 1.),
    vec3(-1.02, .6, 2.), vec3(-.52, .34, 3.), vec3(.02, .1, 4.), vec3(.16, -.5, 5.),
    vec3(.98, -.56, 6.), vec3(1.12, .08, 3.), vec3(-1.25, .34, 8.), vec3(-.62, -.36, 9.),
    vec3(0., .2, 10.), vec3(.64, -.42, 11.), vec3(1.22, .38, 11.), vec3(.3, .95, 12.),
    vec3(-.8, .8, 13.), vec3(-1.7, .3, 15.), vec3(-1.05, -.36, 16.), vec3(.02, -.46, 17.),
    vec3(1.22, -.34, 18.), vec3(.62, .1, 19.), vec3(.52, .52, 20.), vec3(-.42, .24, 15.));

vec4 gSky = vec4(0.), gOver = vec4(0.);
vec2 gCloud = vec2(0.);
float gRim = 0., gBlank = 0.;

void lay(inout vec4 o, vec3 c, float k) {
  o = o*(1. - k) + vec4(c, 1.)*k;
}

#include "nightsky.glsl"

vec2 picture(vec2 w, float px) {
  vec2 C = vec2(5.2, 4.4), q = w/C, c = floor(q);
  vec4 o = h4(c + 43.);
  if (o.w > .62) return vec2(0.);
  float a = (o.x - .5)*1.3;
  vec2 p = mat2(cos(a), -sin(a), sin(a), cos(a))*((q - c - .5)*C
      - (o.zy - .5)*vec2(.9, .8));
  int f = int(o.z*2.999)*7;
  float d = 9., n = 9.;
  for (int i = 0; i < 7; i++) {
    vec3 v = STARS[f + i];
    d = min(d, seg(p, v.xy, STARS[int(v.z)].xy));
    n = min(n, length(p - v.xy));
  }
  return vec2(fill(d - .55*px*uView.w*.5, px)*fill(.17 - n, px), fill(n - .072, px));
}

#define STAR (gNight ? vec3(.70, .64, 1.) : vec3(1., .975, .90))

void night(inout Surf s) {
  vec3 w = skyAt(s.P);
  float px = w.z, m = milk(w.xy), gm = grad(m), much = sat((m - .3)*1.7),
      near = sat(.024/px - 1.);
  gCloud = vec2(fill(.57 - m, gm), fill(.82 - m, gm));
  gSky = vec4(0.);
  vec3 star = STAR, dust = gNight ? vec3(.36, .3, .74)
      : mix(vec3(.47, .37, .95), vec3(.72, .63, 1.), gCloud.y);
  lay(gSky, dust, grain(w.xy, .31, 5., much*.75, px));
  lay(gSky, dust, grain(w.xy + 7.3, .17, 11., much, px));
  if (near > 0.) lay(gSky, dust, near*grain(w.xy + 3.1, .088, 17., much, px));
  vec2 pic = picture(w.xy, px);
  lay(gSky, dust*1.12, pic.x*.85);
  lay(gSky, star, pic.y);
  lay(gSky, mix(star, dust, .35), stars(w.xy, .8, .7, 3., .02, .07, px));
  lay(gSky, star, sparks(w.xy, 2.3, .66, 71., .2, .56, px));
  lay(gSky, star, falling(w.xy, 7., px));
}

vec2 onFace(vec3 q) {
  return vec2(q.x, (q.y - 1.5)*.89879 - (q.z - .05)*.43837);
}

float slit(vec2 p, float w, float h) {
  float R = (h*h + w*w)/(2.*w);
  return length(vec2(abs(p.x) + R - w, p.y)) - R;
}

vec3 byDay(Surf s) {
  float nl = dot(s.N, uSun.xyz), gT = max(grad(nl), 2.5e-3);
  vec2 sh = vec2(0.);
  if (nl > -.15) sh = sunShadow(s.P + s.N*(.012 + 2.2*max(uSunMap.y, uSunMap.z)), s.N);
  float go = max(length(vec2(dFdx(sh.x), dFdy(sh.x))), 2e-3),
      hid = clamp((sh.x - .46)/go + .5, 0., 1.), term = clamp((nl - T0)/gT + .5, 0., 1.),
      lit = term*(1. - hid);
  vec3 col = mix(mix(s.shade, vec3(.2157, .1569, .6235), gCloud.x),
      vec3(.3255, .2549, .8), gCloud.y);
  col = col*(1. - gSky.a) + gSky.rgb;
  float e = engrave(s.h, s.dh, lit*(.09 + .36*smoothstep(T0, .95, nl)), uPrint.x);
  gInk = e;
  col = mix(col, s.lit, e);
  float rim = max(clamp(1.1 - abs(nl - T0)/gT, 0., 1.)*(1. - hid),
      clamp(1.1 - abs(sh.x - .46)/go, 0., 1.)*term*step(.003, go));
  col = mix(col, vec3(.5412, .3608, .9412), rim*.7);
  col = mix(col, mix(vec3(.4549, .3765, .8863), vec3(.8235, .7765, 1.), lit), gRim);
  return bursts(s, mix(col, vec3(.0784, .0392, .2039), s.line));
}

//// detail
vec3 q = vQ;
float nh = dot(s.N, normalize(s.L + s.V)), nv = dot(s.N, s.V), pt = uView.w*.5, z = vX.z,
    w = vX.w;
bool claw = id >= 12 && id < 18;
s.shine = 0.;
vec2 p = onFace(q), e = vec2(abs(p.x) - .242, p.y - .02);
float L = uFace.x, B = uFace.y, O = uFace.z, W = uFace.w, E = uGaze.z, u = e.x + .017,
    a0 = abs(fract(w*46.) - .5)*2.;
float brow = p.y - (.284 - .04*abs(B) + .02*max(-L, 0.)
    + u*(.1 + .85*B)*smoothstep(.32, .12, abs(u)) - 1.3*u*u),
    rim = .016 - .01*(1. - a0)*(1. - a0) - z, gb = grad(brow), gr = grad(rim);
bool dark = m == M_NIGHT || (id == 2 && max(brow, rim) > 0.) || (claw && vX.y < 0.);
if (dark) {
  if (m != M_NIGHT) {
    ink(s, M_NIGHT);
    s.h = p.x*.6 + p.y;
    s.dh = grad(s.h);
  } else if (id == 1) {
    vec3 o = (q - vec3(0., 1.5, .02))*vec3(.88, 1., 1.);
    s.h = atan(length(o.xz), o.y)*.52;
    s.dh = grad(s.h);
    if (o.y > 0.) lay(gOver, STAR, spark(o.xz, .115, s.px*1.2));
  }
  s.line = 0.;
  s.tone = 0.;
  s.dark = -.06;
  s.spec = vec3(.7255, .651, 1.);
  night(s);
  if (id >= 20) {
    float aw = abs(w), gw = grad(w), side = w < 0. ? 0. : 1.,
        n1 = h1(vec2(float(id)*2. + side, 5.)), big = smoothstep(9., 24., 1./(gw*pt));
    gRim = max(fill(abs((1. - aw)/gw - 2.*pt) - mix(.3, 1., z)*pt, 1.),
        .85*big*fill(aw/gw - (1. - z)*pt, 1.)*step(.06, z));
    draw(s, cut(abs(z - .4 - .42*n1 + (1. - aw)*.15) - .012*sat((aw - .45)/.55))*step(.45,
        aw)*big);
    if (id >= 120) {
      float tip = z - .17*aw - (id >= 160 ? .6 : .56), gt = grad(tip);
      if (max(fill(-tip, gt), fill(abs(tip + .05) - .014, gt)) > .5) {
        dark = false;
        s.line = 0.;
        ink(s, M_TEAM);
      }
    }
    if (id == 91) {
      vec2 p = vec2(w*.145, (z - .66)*.62);
      p = vec2(p.x*.8 + p.y*.6, p.y*.8 - p.x*.6);
      float b = p.y + .01*(abs(fract(p.x/.042) - .5)*4. - 1.),
          i = (fract(p.x/.034) - .5)*.034;
      draw(s, cut(abs(b) - .011*(1. - p.x*p.x/.011)));
      lay(gOver, uInks(M_MOON*2), cut(max(max(abs(i) - .0055, abs(b - .2*i) - .026),
          abs(p.x) - .1)));
    }
    if (id == 163) {
      vec2 p = vec2(w*.144, (z - .4)*1.28);
      p = vec2(p.x*.985 - p.y*.17, p.y*.985 + p.x*.17);
      vec2 a = abs(p);
      float b = max(a.x, a.y) - .088 + .004*sin((p.x + p.y)*70.), l = a.x > a.y ? p.y : p.x,
          t = atan(p.x, p.y);
      if (b < 0.) {
        dark = false;
        s.line = gRim = 0.;
        paint(s, vec3(1., .8627, .5176), gNight
            ? vec3(.851, .5882, .2902) : vec3(.9569, .7098, .3373), 1.);
        s.h = t*3.;
        s.dh = 3.*turning(p, dFdx(p), dFdy(p));
        s.tone = .12;
        paint(s, vec3(1., .9843, .9176), gNight
            ? vec3(1., .851, .5569) : vec3(1., .9373, .7686),
            cut(length(p) - .032*(1. + .5*max(0., cos(t*9.)*2. - 1.))));
      }
      draw(s, cut(abs(b) - .004));
      lay(gOver, uInks(M_MOON*2), cut(max(abs(fract(l/.036) - .5)*.036 - .0058,
          abs(b) - .017))*step(abs(l), .082));
    }
  } else
    gRim = id == 2 ? fill(abs(brow - 2.4*pt*gb) - .8*pt*gb, gb) : claw ? 0.
        : fill(abs(nv/grad(nv) - 2.2*pt) - .75*pt, 1.);
  if (id == 1 && q.z < 0.) {
    vec2 p = vec2(abs(q.x) - .23, (q.y - 1.5)*.40674 + (q.z - .05)*.91355);
    float r = length(p), a = atan(p.x, -p.y),
        lash = max(max(abs(fract(a/.62 + .5) - .5)*.62*r - .26*(.245 - r), abs(a) - .93),
        .15 - r);
    lay(gOver, uInks(M_TEAM*2), cut(min(lash,
        max(r - .165, .157 - length(p - vec2(-.008, .05))))));
  }
  if (gNight) s.shine = gRim*.85;
} else if (id == 2) {
  s.h = atan(e.y, e.x)*9.;
  s.dh = 9.*turning(e, dFdx(p), dFdy(p));
  s.dark = s.dark*.4 - .08;
  s.line = 0.;
  {
    float d = z - .04 + .022*a0*a0;
    paint(s, vec3(.851, .7843, .9569), vec3(.6706, .5882, .8471), cut(d));
    draw(s, max(pen(d, .8), max(fill(-rim - 1.4*pt*gr, gr), fill(-brow - 1.6*pt*gb, gb))));
  }
  float r = .215, joy = max(W, 0.), shut = sat(L), awake = 1. - shut,
      bow = 1. - e.x*e.x/(r*r), meet = mix(-.32 + shut*shut*(.44 - .8*bow),
      -.16 + .26*bow, joy)*r + e.x*.4*B;
  float top = e.y - mix(meet, (.68 + .5*max(-L, 0.) + .1*bow)*r + e.x*(.1 + .55*B),
      awake*(1. - .4*E)), bot = mix(meet, (-1.12 + (.58 + .34*bow)*joy)*r,
      awake*(1. - .36*E)) - e.y, ball = length(e) - r*(1. - .16*shut*shut),
      eye_ = max(ball, max(top, bot)), in_ = cut(eye_);
  REGION(.04 - ball)
    vec3 T = uInks(M_TEAM*2), D = uInks(M_TEAM*2 + 1), K = vec3(.102, .0431, .2118),
        light = vec3(1.);
    float fire = uNox.y, dizzy = uGaze.w;
    vec2 at = vec2(p.x - sign(p.x)*.242, e.y), g = at - uGaze.xy*vec2(.05, .045);
    float rho = length(g);
    vec3 eye = mix(T, mix(T, light, .58), cut(.17 - length(g - vec2(0., .08))));
    eye = mix(eye, D, cut(-(ball + .028)));
    eye = mix(eye, D, .8*bars(atan(g.y, g.x)*4.4, .22)*cut(.115 - rho)*cut(rho - .165));
    eye = mix(eye, mix(eye, light, .55), fire*cut(ball + .028));
    float wide = sat(.14 + .62*smoothstep(-2., 2., max(gLine, gHole))
        + uNox.x*.75 + max(-L, 0.)*.4), pu = slit(g,
        mix(.02, .15, wide)*(1. - .8*dizzy), .172*(1. - .8*dizzy));
    eye = mix(eye, mix(eye, light, .55), cut(pu - .012));
    eye = mix(eye, K, cut(pu));
    float ri = floor(rho/.044), aa = atan(g.y, g.x)/TAU
        + uClock*(.22 + .3*h1(vec2(ri, 3.)))*(mod(ri, 2.)*2. - 1.);
    eye = mix(eye, K, dizzy*cut(abs(fract(rho/.044) - .5)*.044
        - .0085)*step(fract(aa + h1(vec2(ri, 9.))), .64));
    vec2 hl = at - vec2(-.076, .08) - uGaze.xy*.012;
    eye = mix(eye, light, max(cut(max(length(hl) - .052,
        .044 - length(hl - vec2(.021, -.018)))),
        cut(length(hl - vec2(.15, -.158)) - .018)));
    eye *= mix(light, vec3(.5, .46, .72), cut(-(top + .032))*(1. - .8*fire));
    gBlank = in_*(gNight ? cut(pu) : 1. - cut(pu));
    lay(gOver, eye, in_);
    s.line *= 1. - in_;
    lay(gOver, K, cut(abs(eye_ - .004) - .006
        - .009*smoothstep(-.05, .12, e.y) - .006*(1. - awake)));
  END_REGION
  float cw = .13 + .05*joy + .015*E, ax = abs(p.x), x = ax/cw,
      up = -.238 - .03*sin(PI*min(x*1.7, 1.)) + (.034 + .07*W)*x*x,
      gap = (.036*abs(W) + .02*E)*(1. - x*x*x*x) + .125*O*sqrt(max(0., 1. - x*x)),
      dm = max(max(p.y - up, up - gap - p.y), ax - cw), k = cut(dm)*step(.004, gap);
  float zig_ = abs(fract(p.x/.04 + .5) - .5)*2.,
      t1 = up - p.y - .036*zig_*sat(abs(W) + O + E),
      t2 = p.y - up + gap - .03*(1. - zig_)*sat(max(-W, 0.) + E);
  paint(s, vec3(.3294, .0745, .2471), vec3(.2078, .0314, .2275), k);
  s.line *= 1. - k;
  paint(s, vec3(1., .99, .95), vec3(.9373, .8863, .9176), max(cut(t1), cut(t2))*k);
  paint(s, vec3(.8157, .4392, .3529), vec3(.5725, .251, .3529),
      cut(length(vec2(p.x, (p.y - up + gap)*1.3)) - .06)*k*(1. - cut(t1))*sat(O*5.));
  draw(s, max(cut(max(abs(p.y - up) - .0085*(1. - .6*x*x), ax - cw)),
      pen(dm, .9)*step(.004, gap)));
  {
    vec2 v = vec2(ax - .185, p.y + .232 - .02*W);
    draw(s, cut(min(length(v) - .0075, min(length(v - vec2(.042, .024)),
        length(v - vec2(.03, -.022))) - .0065)));
  }
} else if (id == 3) s.shine = cut(.93 - nh);
else if (claw) {
  if (id == 16) {
    float b = z - .15 - .022*(abs(fract(w/.075) - .5)*4. - 1.);
    if (b > 0.) ink(s, M_MOON);
    draw(s, pen(b, .8));
  }
  s.shine = cut(abs(nh - .86) - .06)*.8;
  s.dark = -.1;
  if (uNox.y > .004) lay(gOver, mix(uInks(M_TEAM*2), vec3(1.), .35), uNox.y*(1. - s.line));
}
s.line = sat(s.line);
//// own
if (dark && !gNight) col = byDay(s);
else {
  col = press(s);
  if (dark) col = col*(1. - gSky.a) + gSky.rgb;
}
col = col*(1. - gOver.a) + gOver.rgb;
if (uGhost.x > 0.) {
  gInk = max(dark ? max(gRim, gSky.a) : max(engrave(s.h, s.dh, .2, uPrint.x), s.line),
      gOver.a)*(1. - gBlank);
  if (id == 2 && uGhost.y < .5 && gOver.a > 0.) {
    float a = gInk*.85*(1. - gOver.a);
    oCol = vec4((gOver.rgb + (gNight ? vec3(.78, .74, 1.) : s.shade*.45)*a)/(gOver.a + a),
        gOver.a + a);
    return;
  }
}
