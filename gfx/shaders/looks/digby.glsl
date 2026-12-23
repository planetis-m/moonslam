// Digby and the drill.
// Numbers: 0 uFace, 1 uGaze, 2 uWork.
//// head
#include "fur.glsl"
//// detail
vec3 q = vQ;
float ax = abs(q.x), sx = sign(q.x), nh = dot(s.N, normalize(s.L + s.V));
if (m == M_STEEL || m == M_BRASS || m == M_IRON) metal(s, id == 56 ? 0. : 1.);
if (id == 1) {
  fur(s, vX.z, .115, .15);
  float lids = uFace.x, wide = sat(-lids), brow = uFace.y, open_ = sat(uFace.z),
      grin = uFace.w, joy = sat(grin), hurt = sat(-grin), effort = uGaze.z;
  REGION(q.z - .14)
    float round_ = abs(vX.x)*2.5, chin = vX.z
        - mix(.405, .545, smoothstep(1.7, 2.7, round_))
        - .055*(abs(fract(vX.x/.052) - .5)*2. - .5) + .5*step(round_, 1.15);
    {
      float k = cut(chin*.8);
      dye(s, M_PALE, k);
      draw(s, .7*pen(chin*.8, .6));
    }
    vec2 b = vec2(ax - .185, q.y - (sx > 0. ? 1.928 : 1.912)
        - .026*wide + .018*sat(lids) + .01*effort);
    b.y = (b.y - b.x*(.42*brow + (sx > 0. ? .06 : -.03))
        + 1.3*b.x*b.x*(1. - .6*abs(brow)))*1.3;
    float saw = (abs(fract(b.x/.036 + .3) - .5) - .25)*.02*step(0., b.y),
        br = cap(b, vec2(-.09, 0.), vec2(.11, 0.), .036, .02) + saw, k = cut(br);
    paint(s, vec3(.9529, .8118, .6353), vec3(.7882, .5765, .4235), k);
    s.line *= 1. - k;
    s.dark *= 1. - .8*k;
    draw(s, pen(br, .8)*step(1.8, q.y));
    mark(s, .8*k*bars(b.x/.022 + b.y*9., .22));
    float gasp = open_*(1. - joy)*(1. - hurt), clench = sat(max(hurt, effort)*1.6 - .2),
        hw = .225 + .065*joy - .08*gasp - .01*hurt, x2 = 1. - q.x*q.x/(hw*hw),
        deep = .01 + .125*open_ + .022*joy + .05*clench*(1. - open_);
    float e = (length(vec2(q.x - .006, q.y - 1.362)/vec2(.31, .205)) - 1.)*.205,
        dm = max(max(e - deep*max(x2, 0.), abs(q.x) - hw), q.y - 1.36),
        mi = cut(dm)*step(q.z, .6);
    paint(s, vec3(.3059, .0941, .2196), vec3(.1882, .0392, .1882), mi);
    s.line *= 1. - mi;
    s.dark *= 1. - mi;
    s.tone *= 1. - mi;
    paint(s, vec3(.7882, .5412, .502), vec3(.5412, .3137, .3765),
        mi*cut(length(vec2(q.x - .015, (q.y - 1.128 + deep*.75)*1.5)) - .125)*sat(open_*6.
        - .6)*(1. - hurt));
    float low = cut(max(dm + .007, -.056 - dm))*clench*mi;
    paint(s, uInks(M_CREAM*2), uInks(M_CREAM*2 + 1), low);
    draw(s, .9*low*bars(q.x/.05 + .5, .12));
    draw(s, pen(dm, 1.)*step(q.y, 1.35)*step(-.02, x2));
    vec2 a = vec2(ax - hw, q.y - 1.362 + .205*sqrt(max(1. - hw*hw/.0961, 0.)));
    draw(s, cut(cap(a, vec2(-.012, 0.), vec2(.036, .022 + .024*joy - .062*hurt),
        .009, .004)));
  END_REGION
} else if (id == 2) {
  fur(s, vX.z, .075, .12);
  draw(s, cut(cap(q.xy, vec2(0., 1.42), vec2(0., 1.24), .006, .009))*step(.5,
      q.z)*step(q.y, 1.36));
  for (int k = 0; k < 3; k++)
    mark(s, cut(length(vec2(ax - .165 - (k == 1 ? .035 : 0.), q.y - 1.405 + float(k)*.042))
        - .01));
} else if (id == 3) {
  vec3 d = q - STAR;
  vec2 p = vec2(dot(d, STAR_X), dot(d, STAR_Y));
  float r = length(p), no = (length(vec2(abs(p.x) - .03 - p.y*.22,
      p.y + .006)/vec2(.72, 1.2)) - .0215)*.8;
  s.tone = .04;
  dye(s, M_PALE, .34*cut(.14 - r));
  if (r < .07) {
    float k = cut(no);
    paint(s, vec3(.2353, .1098, .2196), vec3(.149, .0588, .1725), k);
    s.line *= 1. - k;
    s.shine = cut(length((p - vec2(-.006, .046))/vec2(1.6, 1.)) - .009);
  }
} else if (id == 4) {
  s.tone = .02;
  mark(s, .8*cut(cap(q.xy, vec2(q.x > 0. ? .062 : -.06, 1.19),
      vec2(q.x > 0. ? .064 : -.062, 1.15), .0035, .001)));
} else if (id == 5) {
  fur(s, vX.z*.24, .11, .16);
  s.dark += .1*(1. - vX.z);
} else if (id == 6) {
  vec3 d = vec3(ax, q.y, q.z) - EYE;
  float a = atan(dot(d, EYE_X), dot(d, EYE_Y));
  s.tone += .05;
  draw(s, cut(length(vec2((fract(a/TAU*8.) - .5)*.8,
      dot(d, vec3(.15794, .33447, .92908)) + .04)) - .013)*step(.15,
      length(vec2(dot(d, EYE_X), dot(d, EYE_Y)))));
} else if (id == 7) {
  vec3 d = vec3(ax, q.y, q.z) - EYE;
  vec2 p = vec2(dot(d, EYE_X), dot(d, EYE_Y));
  float R = length(p), lids = uFace.x, shut_ = sat(lids), wide = sat(-lids), brow = uFace.y,
      joy = sat(uFace.w), effort = uGaze.z, dizzy = uGaze.w;
  s.h = p.y;
  s.dh = grad(p.y);
  s.tone = -.6;
  s.dark = -.14;
  float slant = -.13*(1. - abs(brow)) + (brow > 0. ? .72 : .62)*brow,
      line_ = mix(-.03, .03, joy) + (p.x*p.x - .005)*mix(4.4, -7., joy);
  float up = mix(.078 + .073*wide - .048*effort - .022*max(brow, 0.) + slant*p.x,
      line_, shut_), low_ = mix(-.128 - .03*wide + .05*joy + .05*effort + .012*brow,
      line_, shut_), top = p.y - up, de = max(top, low_ - p.y), in_ = cut(de);
  paint(s, uInks(M_LENS*2)*vec3(.88, .8, .74), uInks(M_LENS*2 + 1)*vec3(.8, .72, .78),
      cut(.118 - length(p - vec2(.006, -.018))));
  vec2 g = vec2(p.x*sx - uGaze.x*.056 + sx*.014, p.y - uGaze.y*.05 + .006);
  float size = (sx > 0. ? .041 : .046)*(1. - .26*wide + .1*joy),
      di = length(g/vec2(1., 1.14)) - size;
  paint(s, vec3(.1725, .0627, .2118), vec3(.1255, .0392, .1725), cut(di)*(1. - dizzy));
  s.shine = cut(length(g - vec2(-.015, .018)) - .0125)*(1. - dizzy)*in_;
  s.spec = vec3(1.);
  if (dizzy > .01) {
    float turn = atan(p.y, p.x*sx)/TAU, l = length(p);
    paint(s, vec3(.2902, .1412, .3451), vec3(.2275, .102, .298),
        dizzy*bars(l/.036 - turn - uClock*1.4, .4, clamp(grad(l)/.036, 1e-4, 8.)));
  }
  dye(s, M_FUR, 1. - in_);
  float lid = 1. - in_;
  draw(s, cut(abs(top) - mix(.0095, .012, shut_))*step(low_ - .013, p.y));
  draw(s, pen(low_ - p.y, 1.));
  mark(s, .8*lid*pen(top - .03 - .3*p.x*p.x, 1.2)*step(.02, top));
  mark(s, .7*lid*cut(abs(fract(p.x/.03) - .5)*.03 - .0032*sat((top - .045)*40.)));
  float w = p.x*sx*.8 + p.y*.6;
  s.shine = max(s.shine, max(cut(abs(w - .07) - .0095),
      cut(abs(w - .094) - .0035))*cut(R - .108)*.85);
} else if (id == 8) {
  draw(s, .8*thread(abs(vX.w) - .031, vX.z, .034, .5));
  s.tone = .05;
} else if (id == 10 || id == 11 || id == 13) {
  vec3 h = (TO_HELMET*vec4(q, 1.)).xyz;
  float a = atan(h.x, h.z), R = length(h.xz);
  s.shine = max(s.shine, max(cut(.962 - nh + .012*facet(h.xz*18.)),
      cut(abs(nh - .915) - .008)));
  shadeShine = 0.;
  s.tone = -.1;
  if (id != 11) {
    vec2 p = h.xz - vec2(-.105, -.15);
    p = mat2(.819, .574, -.574, .819)*p;
    float b1 = max(abs(p.x) - .15, abs(p.y) - .04),
        b2 = max(abs(p.x) - .04, abs(p.y) - .15),
        r1 = length(max(abs(p) - vec2(.122, .012), 0.)) - .028,
        r2 = length(max(abs(p) - vec2(.012, .122), 0.)) - .028, u = min(r1, r2);
    if (h.y > .1) {
      float k = cut(u);
      paint(s, vec3(.9529, .8118, .6118), vec3(.7216, .5412, .3843), k);
      s.line *= 1. - k;
      s.shine *= 1. - k;
      s.tone = mix(s.tone, 0., k);
      draw(s, pen(u, .9));
      mark(s, k*pen(r1, .9)*step(r2, 0.));
      float pad = max(abs(p.x), abs(p.y)) - .034;
      mark(s, .9*k*pen(pad, .8));
      vec2 o = abs(p);
      if (o.y > o.x) o = o.yx;
      mark(s, k*step(.045, o.x)*cut(length(vec2(abs(o.x - .085) - .014, o.y - .011))
          - .005));
    }
  }
  if (id == 10) {
    vec2 t = vec2(-(a - 2.36)*.42, h.y - .165);
    for (int g = 0; g < 3; g++) {
      vec2 e = t - vec2((float(g) - 1.)*.128, 0.);
      float l = 9.;
      for (int k = 0; k < (g == 2 ? 2 : 4); k++)
        l = min(l, cap(e, vec2(float(k)*.022 - .033, -.034),
            vec2(float(k)*.022 - .029, .036), .0052, .0034));
      if (g < 2) l = min(l, cap(e, vec2(-.05, -.022), vec2(.05, .024), .005, .0034));
      draw(s, .9*cut(l));
    }
    draw(s, pen(h.y - .112, .7));
  }
  float chip = facet(vec2(a*6.5, id == 11 ? R*30. : h.y*24.)*1.) - .945
      + (id == 11 ? .1*smoothstep(.495, .555, R) : 0.),
      ck = cut(-chip)*step(id == 10 ? .12 : -1., h.y)*sat(2.2 - s.px*130.);
  dye(s, M_IRON, ck);
  s.shine *= 1. - ck;
  draw(s, .8*pen(chip, .7)*step(id == 10 ? .12 : -1., h.y)*sat(2.2 - s.px*130.));
} else if (id == 12 || id == 41) {
  draw(s, .75*thread(abs(vX.w) - (id == 12 ? .024 : .03), vX.z, .036, .5));
  s.tone = .05;
} else if (id == 14) s.tone += .04;
else if (id == 21) {
  s.shade = vec3(.2275, .1098, .1882);
  s.shut = 1.;
} else if (id == 15) {
  vec3 d = (TO_HELMET*vec4(q, 1.)).xyz - LAMP;
  vec2 p = vec2(d.x, dot(d, LAMP_Y));
  float R = length(p);
  s.h = R;
  s.dh = grad(R);
  s.tone = -.6;
  s.dark = -.12;
  float on_ = uWork.y;
  paint(s, vec3(1., .9647, .8118), vec3(1., .8745, .549), cut(R - .085));
  paint(s, vec3(1., .7882, .3529), vec3(.949, .6275, .2275), cut(abs(R - .125) - .007));
  paint(s, vec3(.7255, .6588, .4706), vec3(.4863, .4157, .4706), 1. - on_);
  {
    float bulb = length(p) - .036;
    paint(s, vec3(.9412, .6588, .2275), vec3(.8784, .549, .1725), cut(abs(bulb) - .0045));
    paint(s, vec3(1., 1., 1.), vec3(1., .9529, .7686), cut(bulb + .0045));
  }
  vec2 o = vec2(-.168, .052);
  float cr = min(min(min(cap(p, o, vec2(-.098, .03), .0085, .0065),
      cap(p, vec2(-.098, .03), vec2(-.066, -.03), .0065, .005)),
      min(cap(p, vec2(-.066, -.03), vec2(-.012, -.052), .005, .004),
      cap(p, vec2(-.012, -.052), vec2(.03, -.108), .004, .001))),
      min(cap(p, vec2(-.098, .03), vec2(-.04, .064), .005, .003),
      min(cap(p, vec2(-.04, .064), vec2(-.022, .118), .003, .001),
      cap(p, vec2(-.066, -.03), vec2(-.09, -.092), .004, .001))));
  s.shine = max(cut(abs(p.x*.8 - p.y*.6 + .082) - .014),
      cut(abs(p.x*.8 - p.y*.6 + .048) - .005))*cut(abs(R - .1) - .048)*.95;
  float k = cut(cr);
  paint(s, vec3(.4157, .2039, .1255), vec3(.4157, .2039, .1255), k);
  s.shine = max(s.shine*(1. - k), cut(cr - .004)*(1. - k)*.8);
  s.glow = (gNight ? .85 : .3)*on_;
} else if (id == 16) {
  s.tone = .02;
  s.dark -= .04;
} else if (id == 18) {
  vec2 p = vX.zw;
  float k = cut(spade(p/.046)*.046);
  paint(s, vec3(.1725, .0667, .251), vec3(.1098, .0392, .1882), k);
  s.line *= 1. - k;
  vec2 o = p*(p.y > 0. ? 1. : -1.) + vec2(.06, -.082);
  float l = min(min(seg(o, vec2(-.014, -.016), vec2(0., .02)),
      seg(o, vec2(.014, -.016), vec2(0., .02))),
      seg(o, vec2(-.008, -.004), vec2(.008, -.004))) - .0042;
  draw(s, cut(min(l, spade((o + vec2(0., .04))/.015)*.015)));
  float e = max(abs(p.x) - .078, abs(p.y) - .112);
  mark(s, .7*pen(e, .7));
  s.tone = 0.;
  mark(s, .8*cut(cap(p, vec2(.088, .06), vec2(.04, .02), .0035, .001)));
} else if (id == 20) {
  draw(s, .7*thread(abs(q.y - 1.83) - .036, q.x, .03, .5));
} else if (id == 25) {
  fur(s, vX.z, .1, .16);
  REGION(q.z - .3)
    vec2 b = vec2(q.x - .01, q.y - .795);
    float l = min(cap(b, vec2(-.026, -.026), vec2(.026, .026), .0075, .0075),
        cap(b, vec2(.026, -.026), vec2(-.026, .026), .0075, .0075));
    float k = cut(l - .004);
    s.line *= 1. - k;
    s.soft = 0.;
    draw(s, cut(l));
  END_REGION
} else if (id == 26) {
  if (m == M_LEATHER) s.tone = .1;
  else {
    float b1 = abs(ax - .32) - .046, b2 = abs(q.y - .806 - .01*cos(q.x*5.)) - .038,
        b = min(b1, b2), k = cut(b), in_ = cut(b + .013);
    dye(s, M_CREAM, k);
    s.line *= 1. - k;
    draw(s, pen(b, .9));
    if (in_ > 0.) {
      paint(s, vec3(.9451, .9529, .9333), vec3(.6627, .651, .8235), in_);
      vec2 w = vec2(q.x + q.y, q.x - q.y)/.036;
      mark(s, .55*in_*max(bars(w.x, .14), bars(w.y, .14))*sat(1.6 - grad(w.x)*3.));
    }
    s.tone += .02*k;
    if (gNight) s.glow = .22*k;
    float t = vX.z*2. - 1., open1 = 1. - abs(t), open2 = open1*(.39 + .91*open1),
        hem = min(vX.w*.62, open2) - .03;
    draw(s, .8*(1. - k)*thread(hem, vX.w*.62 < open2 ? t*(1.7 - .7*abs(t))*1.3 : vX.w*.62,
        .032, .5));
    REGION(-q.z)
      vec2 p = vec2(q.x, (q.y - .965)*1.1 - (q.z + .515)*.42);
      float sg = min(arrow(vec2(ax - .08, .012 - p.y)/.082)*.082,
          max(abs(p.x) - .155, abs(p.y - .104) - .013)), kk = cut(sg)*(1. - k);
      paint(s, uInks(M_TEAM*2 + 1)*.42 + .02, uInks(M_TEAM*2 + 1)*.3, kk);
      s.line *= 1. - kk;
      s.dark *= 1. - kk;
      s.tone *= 1. - kk;
      vec2 e = vec2(q.x + .5, q.y - .745);
      patch_(s, max(abs(e.x + e.y*.12) - .062, abs(e.y - e.x*.1) - .05), M_CANVAS,
          abs(e.x)/.062 > abs(e.y)/.05 ? e.y : e.x);
    END_REGION
  }
} else if (id == 27) draw(s, .7*thread(vX.w - .012, vX.z, .036, .5));
else if (id == 28) {
  draw(s, .75*thread(abs(vX.w) - .034, vX.z, .036, .5));
  s.tone = .04;
} else if (id == 30) {
  s.tone = .15;
  s.dark += .1;
  float mid_ = pen(q.x, .9)*step(q.y, .6);
  draw(s, mid_);
  draw(s, .7*thread(ax - .018, q.y + q.z*.6, .032, .5));
  REGION(q.z - .05)
    vec2 k = vec2(q.x - .335, q.y - .325);
    patch_(s, max(abs(k.x + k.y*.1) - .082, abs(k.y) - .062), M_LEATHER,
        abs(k.x)/.082 > abs(k.y)/.062 ? k.y : k.x);
  END_REGION
  REGION(-q.z - .3)
    vec2 t = vec2(q.x, q.y - .412);
    float r = length(t) - .104, k = cut(abs(r) - .017);
    dye(s, M_LEATHER, k);
    s.line *= 1. - k;
    draw(s, pen(abs(r) - .017, .8));
    draw(s, .8*k*bars(atan(t.x, t.y)*3.8, .22));
  END_REGION
} else if (id == 31) {
  s.tone = .05;
  float r = (-q.z - .5)/.046;
  mark(s, .85*bars(r, .16));
} else if (id == 32) {
  s.shine = max(cut(.955 - nh), cut(abs(nh - .895) - .012));
  shadeShine = 0.;
  float mud = q.y - .125 - .05*vn(vec2(q.x*9. + q.z*5., q.z*11.))
      - .03*facet(vec2(q.x, q.z)*24.), k = cut(mud);
  paint(s, vec3(.6588, .4627, .2902), vec3(.4157, .251, .2196), k);
  s.shine *= 1. - k;
  draw(s, .8*pen(mud, .7));
  draw(s, .8*pen(q.y - .165 - .02*sin(q.z*7.), .7)*step(0., mud));
} else if (id == 33) {
  s.shine = max(cut(.955 - nh), cut(abs(nh - .895) - .012));
  shadeShine = 0.;
  vec2 e = (q.xz - vec2(-.362, .305))/vec2(.082, .064);
  float r = (length(e) - 1. - .07*sin(atan(e.x, e.y)*12.))*.07;
  if (q.y > .16) {
    float k = cut(r);
    dye(s, M_RUBBER, k);
    s.line *= 1. - k;
    s.shine *= 1. - k*.7;
    draw(s, pen(r, .8));
    mark(s, k*pen(r + .016, .7));
  }
  draw(s, .8*pen(q.y - .175 - .02*sin(q.z*7.), .7));
} else if (id == 34) {
  s.tone = .08;
  draw(s, pen(q.y - .07, .6));
  paint(s, vec3(.5176, .4549, .6431), vec3(.2706, .2118, .3961),
      cut(abs(q.y - .08) - .009));
  if (q.y < .062) draw(s, .8*bars(q.z/.06, .32));
} else if (id == 35) draw(s, .5*bars(vX.z/.026, .24));
else if (id == 40) fur(s, vX.z, .095, .13);
else if (id == 43) {
  vec3 p = armL(q);
  vec2 e = vec2(p.z, p.y - -.478);
  float r = length(e), a = 1.9*sin(uClock*.83) + 1.2*sin(uClock*2.1 + 1.) + uClock*.35;
  s.tone = -.5;
  s.dark = -.1;
  vec2 w = mat2(cos(a), -sin(a), sin(a), cos(a))*e;
  draw(s, .9*cut(abs(fract(atan(e.x, e.y)/TAU*8. + .5) - .5)*r*.78 - .0028)*step(.048,
      r)*step(r, .06));
  float nd = max(dot(vec2(abs(w.x), abs(w.y) - .046), vec2(.93, .37)), -.1), k = cut(nd);
  paint(s, w.y > 0. ? vec3(.9098, .6039, .1176) : vec3(.2902, .1647, .3608),
      w.y > 0. ? vec3(.6902, .3922, .1176) : vec3(.1725, .0784, .2667), k);
  s.line *= 1. - k;
  draw(s, .8*pen(nd, .6));
  draw(s, cut(r - .006));
} else if (id == 44) {
  vec3 p = armL(q)/1.16;
  float y = p.y - -.39655;
  s.tone = .03;
  float l = 9.;
  for (int k = -1; k <= 1; k++)
    l = min(l, cap(vec2(p.z, y), vec2(float(k)*.126, -.285),
        vec2(float(k)*.14, -.43), .0035, .008));
  draw(s, cut(l)*step(-.11, p.x));
  for (int k = 0; k < 4; k++) {
    float z = (float(k) - 1.5)*.128, d = (k == 0 || k == 3 ? .33 : .37);
    mark(s, .9*cut(min(cap(vec2(p.z, y), vec2(z - .03, -d),
        vec2(z + .03, -d - .006), .004, .003),
        cap(vec2(p.z, y), vec2(z - .024, -d - .02), vec2(z + .026, -d - .025), .004,
        .003)))*step(0., p.x));
  }
  float dirt = -y - .435 + .05*facet(vec2(p.z, y)*20.) + .035*vn(vec2(p.z*13., y*4.))
      + (abs(p.z) > .13 ? .045 : 0.);
  {
    float k = cut(-dirt);
    paint(s, vec3(.5412, .3529, .2667), vec3(.3294, .1882, .2275), k*.9);
  }
} else if (id == 45) {
  s.tone = .02;
  float r = vX.z;
  paint(s, vec3(.6902, .549, .4471), vec3(.4314, .2902, .3451),
      cut(r - .03 - .012*sin(vX.w*90.)));
  mark(s, .8*bars(vX.w/.03, .12)*step(.06, r)*step(r, .21));
} else if (id == 46) {
  vec3 p = armR(q);
  float y = p.y + .36, a = atan(p.x, p.z)*.2;
  draw(s, .8*thread(y - .012, a, .034, .5));
  draw(s, .8*thread(y + .066, a, .034, .5));
  draw(s, pen(y + .04, .8));
  draw(s, pen(y + .052, .8));
  s.tone = .05;
} else if (id == 47) {
  vec3 p = armR(q);
  float a = atan(p.x, p.z), y = p.y - -.62;
  s.shine = max(s.shine, cut(.965 - nh));
  shadeShine = 0.;
  s.tone = -.08;
  float hz = max(-y - .002, y - .038), k = cut(hz);
  if (k > 0.) {
    float w = bars(a*14./TAU + y*9., .5);
    paint(s, vec3(.2353, .1412, .3373), vec3(.1333, .0706, .2353), k*w);
    s.shine *= 1. - w*.7;
  }
  draw(s, .9*pen(hz, .7));
  draw(s, cut(length(vec2((fract(a/TAU*8.) - .5)*1.5, y - .149)) - .012));
} else if (id == 49) {
  float u = vX.z + .03*zig(vX.w*60.);
  paint(s, vec3(.7843, .502, .2275), vec3(.4863, .2588, .2196), cut(u - .2));
  paint(s, vec3(.549, .3294, .4078), vec3(.3333, .1725, .3137), cut(u - .11));
  if (dot(vO, vec3(0., 0., 1.)) > 2.) s.tone = 0.;
} else if (id == 50) {
  vec3 p = armR(q);
  vec2 e = vec2(p.x + .01, p.y - -.3);
  s.shine = max(s.shine, cut(.975 - nh));
  shadeShine = 0.;
  float ring = length(vec2(p.x + .01 - 0., atan(e.y, p.z - .292)*.113 - .1)) - .046,
      k = cut(ring), drop = min(length(vec2(p.x + .01, atan(e.y, p.z - .292)*.113 - .094))
      - .017, max(dot(vec2(abs(p.x + .01), atan(e.y, p.z - .292)*.113 - .134),
      vec2(.9, .43)), .09 - atan(e.y, p.z - .292)*.113));
  dye(s, M_CREAM, k);
  s.line *= 1. - k;
  draw(s, pen(ring, .7));
  draw(s, cut(drop));
  draw(s, .8*pen(abs(p.x + .01) - .142, .7));
} else if (id == 51) {
  vec3 p = armR(q);
  vec2 e = vec2(p.z + .03, p.y - -.53);
  float r = length(e);
  draw(s, .9*bars(atan(e.x, e.y)/TAU*9., .2)*step(.076, r)*step(r, .112));
} else if (id == 52) {
  draw(s, .9*cut(min(vX.w, 1. - vX.w) - .1));
} else if (id == 53) {
  s.tone = .06;
  draw(s, .7*bars(vX.z/.034, .16));
} else if (id == 54) {
  vec3 p = armR(q);
  float y = p.y - -.62, turn = atan(p.x, p.z);
  float kn = max(-.158 - y, y + .106);
  draw(s, .75*cut(kn)*bars(turn/TAU*56., .3));
  s.tone += .03;
} else if (id == 56) {
  drill(s, uWork.x);
} else if (id == 60) {
  if (ax < .396) {
    vec2 e = vec2(q.y - .566, q.z - -.762);
    float a = atan(e.x, -e.y)*.084;
    vec2 p = vec2(q.x*.93, a);
    draw(s, .8*pen(a - .155 - .01*sin(q.x*30.), .8));
    float way_ = p.y - .035*sin(p.x*13.) - .02;
    draw(s, step(-.29, p.x)*step(p.x, .245)*pen(way_, 1.3)*bars(p.x/.04, .58));
    vec2 x = p - vec2(.285, .008);
    draw(s, cut(min(cap(x, vec2(-.026), vec2(.026), .0065, .0065),
        cap(x, vec2(-.026, .026), vec2(.026, -.026), .0065, .0065))));
    mark(s, .8*pen(length((p - vec2(-.06, .075))/vec2(1.5, 1.)) - .03, .8));
    mark(s, .8*pen(length((p - vec2(-.06, .075))/vec2(1.5, 1.)) - .048, .8));
    s.tone = .02;
  } else {
    vec2 e = vec2(q.y - .566, q.z - -.762);
    float r = length(e);
    s.h = r;
    s.dh = grad(r);
    draw(s, .9*bars(r/.018 - atan(e.x, e.y)/TAU, .22, clamp(grad(r)/.018, 1e-4, 8.)));
  }
} else if (id == 61) s.tone = .06;
else if (id == 62) {
  vec3 d = q - vec3(.64, .49, -.44);
  vec2 p = vec2(dot(d, vec3(.5736, 0., .8192)), d.y);
  s.tone += .03;
  float side = dot(d, vec3(.8192, 0., -.5736));
  draw(s, pen(p.y - .058, .9));
  if (side > 0.) {
    float wx = clamp(p.x, -.072, .07), sl = .72*cos(wx*45.),
        wd = length((p - vec2(wx, -.016 + .016*sin(wx*45.)))/vec2(1., sqrt(1. + sl*sl)))
        - .015, k = cut(wd);
    paint(s, vec3(.851, .6275, .5569), vec3(.5804, .3765, .3686), k);
    s.line *= 1. - k;
    draw(s, pen(wd, .8));
    mark(s, .8*k*bars(p.x/.017, .18));
    draw(s, cut(length(p - vec2(.071, -.012 + .016*sin(.07*45.))) - .0045));
  }
} else if (id == 63) {
  vec3 d = q - vec3(-.655, .485, -.44);
  s.tone = 0.;
  float y = d.y + d.x*.17, r = length(d.xz - vec2(y*.17, 0.)*0.);
  draw(s, .9*cut(abs(y - .07) - .008));
  if (r < .069 && y < .07 && y > -.05 && vO.y > .5)
    paint(s, vec3(.4157, .2275, .1725), vec3(.2353, .1098, .1725), 1.);
} else if (id == 65) {
  vec3 d = q - vec3(.53, .5, .57);
  vec2 p = vec2(dot(d, vec3(.9804, 0., .1968)), d.y);
  float f = dot(d, vec3(-.1968, 0., .9804));
  s.dark -= .1;
  if (f > 0.) {
    vec2 e = vec2(abs(p.x) - .0235, p.y - .01);
    float r = length(e/vec2(1., 1.15)) - .0195, k = cut(r);
    paint(s, vec3(1., .99, .95), vec3(.8941, .8392, .9569), k);
    s.line *= 1. - k;
    draw(s, pen(r, .7));
    draw(s, cut(length(e - vec2(-.004, -.003)) - .0068));
    draw(s, cut(cap(vec2(abs(p.x), p.y), vec2(.007, .0435), vec2(.04, .03), .004, .0028)));
  }
  vec2 w = vec2(f + .012, d.y + .078);
  draw(s, .9*pen(length(w/vec2(1.25, 1.)) - .03, 1.2)*step(f, .03)*step(w.y, .02));
}
s.line = sat(s.line);
