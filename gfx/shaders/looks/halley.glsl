// Halley.
// Numbers: 0 uFace, 1 uGaze.
//// head
#define uFace NUMBER(0)
#define uGaze NUMBER(1)
const int M_SKIN = 0;
const int M_HAIR = 1;
const int M_CREAM = 2;
const int M_YELLOW = 3;
const int M_CLOTH = 4;
const int M_GLOVE = 5;
const int M_BOOT = 6;
const int M_DARK = 7;
const int M_LEATHER = 8;
const int M_BRASS = 9;
const int M_LENS = 10;
const int M_TEAM = 11;
const int M_DECK = 12;
const int M_STAR = 13;
const int M_TIP = 14;
const mat4 TO_BOARD = mat4(.65244, -.75784,
    0., 0., .71446, .61509, -.33349, 0., .25273, .21758, .94275, 0., -.61504, -.50311,
    .75301, 1.);

void patch_(inout Surf s, float d, int m, float along) {
  float k = cut(d);
  dye(s, m, k);
  s.line *= 1. - k;
  draw(s, pen(d, .8));
  draw(s, .9*thread(d + .014, along, .026, .5));
}

vec3 arm(vec3 q) {
  vec2 p = vec2(abs(q.x) - .31, q.y - 1.09);
  return vec3(p.x*.80902 + p.y*.58779, p.y*.80902 - p.x*.58779, q.z);
}

float roll(vec3 p) {
  vec3 w = vec3(abs(p.x) - .205, p.y - .386, p.z - .004);
  return length(vec2(length(vec2(w.x, w.z*.9962 + w.y*.0872)) - .15, w.y*.9962 - w.z*.0872))
      - .039;
}

float comet(vec2 p) {
  float w = .243*pow(max(0., sin(PI*(.3 + .7*sat((p.y + .52)/1.37)))), .62),
      d = max(abs(p.x) - w, max(-.52 - p.y, p.y - .86))*.85;
  d = melt(d, cap(p, vec2(0., -.3), vec2(0., -.92), .12, .035), .06);
  d = melt(d, cap(p, vec2(.12, -.3), vec2(.205, -.76), .1, .032), .06);
  return melt(d, cap(p, vec2(-.12, -.3), vec2(-.205, -.76), .1, .032), .06);
}

//// detail
vec3 q = vQ;
float ax = abs(q.x), sx = sign(q.x), nh = dot(s.N, normalize(s.L + s.V));
float sg = max(grad(vX.y), s.px*.5);
s.line = id < 100 ? fill(vX.y - sg*1.1, sg) : 0.;
if (id == 13 && q.y < .57) {
  int k = q.x > 0. ? 54 : 66;
  vec4 a = uBone(k), b = uBone(k + 1), c = uBone(k + 2);
  vec3 e = vP - vec3(a.w, b.w, c.w);
  float r = roll(e.x*a.xyz + e.y*b.xyz + e.z*c.xyz) - .012;
  s.line = cut(r);
  s.dark = min(s.dark, .28);
}
if (id == 2 || id >= 100) {
  bool lock_ = id >= 100;
  vec3 T = lock_ ? normalize(vG) : normalize(cross(s.N, normalize(vG)));
  float w = lock_ ? vX.w : q.x*3.4;
  s.dh = grad(s.h);
  float th = dot(T, normalize(s.L + s.V)), gw = grad(w),
      jag = mix(abs(fract(w*3.5 + float(id)*.37) - .5)*2., .5, smoothstep(.12, .3, gw*3.5))
      + mix(.5*abs(fract(w*8.5) - .5), .125, smoothstep(.12, .3, gw*8.5));
  s.shine = cut(abs(th - .02) - (.035 + .2*jag)*smoothstep(.15, .7, nh)
      + .06 + (lock_ ? 0. : .35*smoothstep(.16, -.1, q.z)))*step(.2, nh);
  s.spec = vec3(1., .975, .8);
  s.tone = .1 + (lock_ ? .16*sat(1. - vX.z*2.2) : 0.);
  s.dark += .06;
  if (lock_) {
    float tongue = .57 + .2*(abs(fract(w*1.6 + float(id)*.29) - .5)*2. - .5)
        + .07*abs(fract(w*4.7) - .5);
    dye(s, M_TIP, cut(tongue - vX.z));
  } else {
    dye(s, M_TIP, 1.);
    s.dark += .15;
    shadeShine = 0.;
  }
} else if (id == 1) {
  s.dark = s.dark*.45 - .1;
  float lids = uFace.x, shut_ = sat(lids), wide = sat(-lids), brow = uFace.y,
      open_ = sat(uFace.z), grin = uFace.w, effort = uGaze.z, dizzy = uGaze.w;
  REGION(q.z - .05)
    vec2 e = vec2(ax - .181, q.y - 1.583), er = vec2(.11, .144)*(1. + .07*wide);
    e.x += e.y*.08;
    float slant = mix(sx > 0. ? .16 : .3, .1, sat(-brow)) + (brow > 0. ? .42 : .55)*brow,
        joy = sat(grin), line_ = mix(-.046, .04, joy) + (e.x*e.x - .004)*mix(3.6, -7., joy);
    float up = mix(.098 + .1*wide - .034*effort - .018*max(brow, 0.) + slant*e.x,
        line_, shut_), low_ = mix(-.17 + .075*sat(grin) + .06*effort, line_, shut_);
    float egg = (length(e/er) - 1.)*min(er.x, er.y), top = e.y - up,
        de = max(egg, max(top, low_ - e.y)), in_ = cut(de);
    REGION(.06 - de)
      paint(s, vec3(1., .99, .95), vec3(.851, .7843, .949), in_);
      s.dark = mix(s.dark, -.1, in_);
      vec2 g = vec2(q.x - sx*.17 - uGaze.x*.036, q.y - 1.572 - uGaze.y*.036);
      float small = 1. - .16*wide, di = length(g/vec2(1., 1.12)) - .088*small,
          ii = cut(di)*in_*(1. - dizzy);
      paint(s, vec3(.498, .2706, .8784), vec3(.3294, .1569, .6784), ii);
      paint(s, vec3(1., .6902, .2275), vec3(.9098, .5412, .1647),
          cut(length(g - vec2(0., -.046)) - .05)*ii*cut(.048 - length(g)));
      paint(s, vec3(.1373, .0353, .2471), vec3(.0941, .0196, .1882),
          cut(length(g) - .048*small)*ii);
      s.line *= 1. - in_;
      draw(s, pen(di, .7)*in_*(1. - dizzy));
      if (dizzy > .01) {
        float turn = atan(g.y, g.x*sx)/TAU;
        paint(s, vec3(.3569, .1843, .7059), vec3(.2392, .1098, .5255),
            in_*dizzy*bars(length(g)/.04 - turn - uClock*1.4, .42,
            clamp(grad(length(g))/.04, 1e-4, 8.)));
      }
      float under = cut(-(top + .024))*in_*(1. - shut_);
      s.lit = mix(s.lit, s.lit*vec3(.78, .68, .9), under);
      s.shade = mix(s.shade, s.shade*vec3(.74, .68, .88), under);
      s.shine = max(s.shine, max(cut(length(g - vec2(-.032, .04)) - .027),
          cut(length(g - vec2(.03, -.038)) - .013))*in_*(1. - dizzy));
      s.spec = vec3(1.);
      draw(s, cut(abs(de) - .0125)*step(-.006, top + .012)*step(-er.x*.98, e.x));
      draw(s, pen(de, .8));
      draw(s, cut(min(cap(e, vec2(.082, up + .01), vec2(.15, up + .052), .015, .002),
          cap(e, vec2(.094, up - .026), vec2(.156, up + .004), .012, .002)))*(1.
          - .7*shut_)*(1. - in_));
  END_REGION
  float lift_ = (sx > 0. ? .03 : -.006)*(1. - abs(brow)*.6) + .04*wide - .026*shut_
      - .016*effort;
  vec2 b = vec2(ax, q.y - 1.782 - lift_);
  float br = cap(b, vec2(.066, -.018 - .05*brow),
      vec2(.268, .004 + .022*brow - .02*sat(-brow)), .036, .014), bi = cut(br);
  paint(s, vec3(.698, .3098, .0627), vec3(.4549, .1647, .0627), bi);
  s.line *= 1. - bi;
  draw(s, pen(br, .8));
  float hurt = sat(-grin*1.3), gasp = open_*(1. - joy)*(1. - hurt),
      smile = .42*(1. - gasp) + .58*joy - 1.5*hurt;
  vec2 m = vec2(q.x - .018*(1. - hurt), q.y - 1.392 + .012*hurt - q.x*.16*(1. - hurt));
  float hw = .108 + .04*joy + (.012 + .034*open_)*hurt - .066*gasp,
      bow_ = smile*2.*m.x*m.x + gasp*(.034 - 5.*m.x*m.x), x2 = 1. - m.x*m.x/(hw*hw),
      deep = (.026 + .08*open_ + .036*joy + .024*hurt + .03*gasp)*mix(max(x2, 0.),
      sat(x2*2.5), sat(hurt*3. - .6));
  float dm = max(max(m.y - bow_ - .012*open_*x2, bow_ - deep - m.y), abs(m.x) - hw);
  dm = mix(dm, (length((m - vec2(0., -.046))/vec2(.052, .06)) - 1.)*.056,
      smoothstep(.2, .6, gasp));
  float mi = cut(dm);
  paint(s, vec3(.3294, .0745, .2471), vec3(.2078, .0314, .2275), mi);
  s.dark *= 1. - mi;
  s.line *= 1. - mi;
  paint(s, vec3(.8784, .4392, .3529), vec3(.6275, .2353, .3137),
      cut(max(dm + .004, length(m - vec2(.01, -.018 - deep)) - .05 - .02*joy))*sat(open_*8.
      - .8));
  float clench = sat(hurt*1.6 - .2)*(1. - .55*open_),
      teeth = cut(max(dm + .005, bow_ - mix(.03, .2, clench) - m.y))*(1.
      - sat(gasp*3. - .6));
  paint(s, vec3(1., .99, .95), vec3(.851, .7843, .949), teeth);
  draw(s, .85*teeth*bars(m.x/.042 + .5, .1));
  draw(s, .9*teeth*sat(clench*2.)*pen(m.y - bow_ + deep*.5, .6));
  draw(s, pen(dm, 1.1));
  draw(s, cut(cap(q.xy, vec2(.018 + hw, 1.412 + hw*.16 + bow_*0.),
      vec2(.034 + hw, 1.434 + hw*.16), .004, .01))*(1. - hurt));
  draw(s, cut(cap(q.xy, vec2(-.022, 1.516), vec2(.022, 1.514), .0035, .0035))*step(.36,
      q.z));
  for (int k = 0; k < 3; k++)
    draw(s, .62*cut(length(vec2(ax - .246 - float(k)*.034,
        q.y - 1.416 - (k == 1 ? .012 : -.008))) - .0068));
  vec2 pl = vec2(q.x - .008, q.y - 1.572);
  float pa = max(abs(pl.x + pl.y*.2) - .062, abs(pl.y - pl.x*.2) - .021);
  REGION(q.z - .38)
    float k = cut(pa);
    paint(s, vec3(1., .9412, .8157), vec3(.7647, .6431, .8471), k);
    s.line *= 1. - k;
    draw(s, pen(pa, .6));
    draw(s, .7*k*cut(length(vec2(abs(pl.x) - .012, pl.y)) - .005));
  END_REGION
  {
    float ch = cut(length(vec2(ax - .275, q.y - 1.432)/vec2(1., .62)) - .066);
    paint(s, vec3(.9608, .6039, .4235), vec3(.7686, .3765, .2471), ch*.9);
  }
  END_REGION
} else if (id == 4) s.tone = .1;
else if (id == 5) {
  s.shine = cut(abs(nh - .9) - .035) + cut(.985 - nh);
  s.tone = .06;
} else if (id == 6) {
  vec3 R = reflect(-s.V, s.N);
  float a = q.x*2.4 + (R.x*.55 + R.z*.35) - (q.y + q.z*.4)*.9 + .95;
  s.shine = max(cut(abs(a - .1) - .115), cut(abs(a + .13) - .028));
  s.spec = vec3(.9137, .8627, 1.);
  s.tone = .1;
  s.dark -= .1;
  paint(s, vec3(.8784, .5412, .1725), vec3(.6039, .2902, .1333),
      cut(vX.y - .026 - .01*sin(q.x*21.)));
} else if (id == 7) {
  s.tone = .06;
  s.h = atan(q.x, q.z)*.34;
} else if (id == 8) {
  float a = atan(q.x, q.z), yoke = q.y - 1.045 - .05*cos(a*2.) + .02*cos(a*4.);
  dye(s, M_YELLOW, cut(-yoke));
  draw(s, pen(yoke, .9));
  draw(s, .8*thread(abs(yoke) - .017, a*.33, .03, .55));
  REGION(q.z)
    draw(s, pen(ax - .016, .7));
    draw(s, step(ax, .016)*bars(q.y/.016, .5)*.8);
    vec2 p = vec2(ax - .19, q.y - .8);
    float over = dot(p, vec2(.82, .57)), along = dot(p, vec2(-.57, .82)),
        k = step(abs(along), .075);
    draw(s, cut(abs(over) - .004)*k);
    draw(s, .8*k*thread(over - .02, along, .03, .55));
  END_REGION
  draw(s, .75*pen(abs(fract((q.y - .7)/.125 + .5) - .5)*.125,
      .65)*step(q.y, 1.)*step(.72, q.y));
} else if (id == 9) {
  vec3 p = arm(q);
  float b1 = abs(p.y + .205) - .034, b2 = abs(p.y + .265) - .009;
  dye(s, M_YELLOW, cut(b1));
  draw(s, pen(b1, .8));
  draw(s, .7*thread(b1 + .012, atan(p.z, p.x)*.13, .028, .5));
  dye(s, M_CLOTH, cut(b2));
  vec3 e = p - vec3(.022, -.295, -.112);
  REGION(-p.z)
    patch_(s, length(e) - .085, M_LEATHER, atan(e.x, e.y)*.075);
  END_REGION
} else if (id == 10 || id == 12) draw(s, .55*bars(vX.x/.017, .34));
else if (id == 11) {
  vec3 p = arm(q) - vec3(-.016, -.686, .007);
  float l = 1., hem = p.y - .072;
  for (int k = -1; k <= 1; k++)
    l = min(l, cap(p.zy, vec2(float(k)*.048, -.045),
        vec2(float(k)*.054, .05), .0045, .0018));
  draw(s, cut(l)*step(.03, p.x));
  draw(s, pen(hem, .8));
  draw(s, .8*thread(hem - .018, atan(p.x, p.z)*.12, .026, .55));
  if (hem > 0.) ink(s, M_CREAM);
  s.shine = cut((gNight ? .982 : .968) - nh)*.9;
  shadeShine = 0.;
} else if (id == 13) {
  float leg = ax - (.13 + (.6 - q.y)*.31), st = abs(q.z - .01) - .026;
  REGION(leg - .03)
    dye(s, M_YELLOW, cut(st));
    draw(s, pen(st, .7));
  END_REGION
  vec2 kn = vec2(ax - .183, q.y - .508);
  REGION(q.z - .02)
    patch_(s, max(abs(kn.x) - .066, abs(kn.y) - .046), M_LEATHER,
        abs(kn.x)/.066 > abs(kn.y)/.046 ? kn.y : kn.x);
  END_REGION
} else if (id == 14) {
  if (q.y > .19) {
    float b = abs((q.y - .268)*.9659 - (q.z - .012)*.2588) - .037, r = roll(q) - .006;
    s.line = max(cut(b), cut(r));
  }
  float toe = length(q - vec3(sx*.222, .12, .3)) - .165, k = cut(toe),
      a = atan(ax - .222, q.y - .12)*.14;
  dye(s, M_CREAM, k);
  draw(s, pen(toe, .9));
  draw(s, .8*thread(abs(toe) - .017, a, .027, .55));
  draw(s, cut(abs(fract(q.z/.045) - .5)*.045 - .007)*step(.06,
      q.z)*step(q.z, .22)*step(abs(ax - .222), .055)*step(.2, q.y)*step(q.y, .25));
  s.shine = cut(.965 - nh)*.9*step(.2, q.z);
  shadeShine = 0.;
} else if (id == 15) {
  s.tone = .1;
  draw(s, pen(q.y - .066, .6));
  dye(s, M_CREAM, cut(abs(q.y - .078) - .01));
  if (q.y < .06) draw(s, .8*bars(q.z/.055, .3));
} else if (id == 16 || id == 18) s.tone = .08;
else if (id == 17) s.shine = cut(abs(nh - .86) - .05);
else if (id == 19) {
  float fl = q.y - .665;
  draw(s, pen(fl, .8));
  draw(s, .8*thread(fl - .014, q.z, .024, .5));
  s.shine = cut(.97 - nh);
} else if (id == 20) {
  s.line = fill(vX.y + .014, sg);
  vec2 w = vec2(vX.z/.041, vX.w/.026 + 8.);
  w.x += .5*mod(floor(w.y), 2.);
  vec2 c = fract(w) - vec2(.5, .12);
  float d = abs(length(c*vec2(1., .9)) - .46), g = max(grad(w.x), grad(w.y));
  draw(s, .62*stroke(d, g, .6)*step(0., c.y)*sat(1.6 - g*3.));
  s.tone = .02;
} else if (id == 40) {
  vec3 b = (TO_BOARD*vec4(q, 1.)).xyz;
  vec2 p = b.xy, c = p - vec2(0., .4);
  s.h = p.x;
  s.dh = grad(p.x);
  float R = length(c), y = c.y, bow = b.z + .085*p.y*p.y;
  float f = min(max(abs(p.x) - .115*sat(1. + y/1.25)*step(y, 0.), y),
      max(abs(abs(p.x) - .125 - .02*sin(y*9.)) - .03*sat(1. + (y + .1)/.95), y + .02));
  dye(s, M_HAIR, cut(f));
  draw(s, pen(f, .8));
  float in_ = max(abs(p.x) - .055*sat(1. + y/.95), y);
  dye(s, M_CREAM, cut(in_));
  draw(s, pen(in_, .6)*step(y, -.02));
  float st = starf(c, 4., .205, .42), ks = cut(st), rg = abs(R - .112) - .01;
  dye(s, M_HAIR, ks);
  s.line *= 1. - ks;
  draw(s, pen(st, 1.));
  dye(s, M_CREAM, cut(rg));
  draw(s, pen(rg, .5));
  for (int j = 0; j < 4; j++) {
    float k = cut(starf(p - vec2(j == 0 ? .1 : j == 1 ? -.12 : j == 2 ? -.06 : .07,
        j == 0 ? .7 : j == 1 ? .62 : j == 2 ? .76 : .6), 4., .036, .3));
    dye(s, M_CREAM, k);
    s.line *= 1. - k;
  }
  float sc = 1.;
  for (int j = 0; j < 5; j++) {
    vec4 o = h4(vec2(float(j), bow < 0. ? 3. : 9.));
    vec2 a = vec2((o.x - .5)*.34, (o.y - .5)*1.1 + .1);
    sc = min(sc, cap(p, a, a + normalize(vec2(o.z - .5, 1.2))*(.05 + .1*o.w), .003, .0008));
  }
  s.shine = max(s.shine, cut(sc)*.55);
  float ol = comet(p), rim = -ol - .034;
  if (rim < 0.) {
    int k = 129;
    vec2 L = normalize((mat3(TO_BOARD)*(mat3(uBone(k).xyz,
        uBone(k + 1).xyz, uBone(k + 2).xyz)*s.L)).xy);
    ink(s, M_BRASS);
    s.line = 0.;
    s.h = ol - abs(bow);
    s.dh = grad(s.h);
    s.tone = -.6;
    s.dark = -.6;
    float f = dot(normalize(vec2(p.x*17., (p.y + .05)*1.3)), L);
    s.shine = stroke(ol + .015, grad(ol), .3 + 1.5*sat(f))*step(0., f);
    float low = step(f, -.1)*cut(-ol - .017);
    s.shade = mix(s.shade, s.shade*vec3(.72, .6, .8), low);
    s.lit = mix(s.lit, vec3(.9, .56, .16), low);
  }
  draw(s, pen(rim, .9));
} else if (id == 42) {
  s.glow = .75;
  s.lit = vec3(1., .97, .8);
  s.shade = vec3(1., .72, .2);
}
s.line = sat(s.line);
