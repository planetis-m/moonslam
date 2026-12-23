// Laika.
// SKINNED
// Numbers: 0 uFace, 1 uGaze, 2 uFog, 3 uHowl.
//// both heads
#define uFace NUMBER(0)
#define uGaze NUMBER(1)
const vec3 BOWL = vec3(0., 1.69, 0.), MID = vec3(0., 1.65, 0.);
const float BOWL_R = .627, HEAD_SIZE = 1.1;
const int NECK = 9, HEAD_ = 12;
//// vertex head
const float JAW = .55;

// `v` as the bone at row `k` places it, and only turned.
vec3 put(int k, vec3 v) {
  vec4 at = vec4(v, 1.);
  return vec3(dot(uBone(k), at), dot(uBone(k + 1), at), dot(uBone(k + 2), at));
}

vec3 turn(int k, vec3 v) {
  return vec3(dot(uBone(k).xyz, v), dot(uBone(k + 1).xyz, v), dot(uBone(k + 2).xyz, v));
}

//// move
// For SKINNED shapes.
int id_ = int(aM.y + .5);
if (id_ >= 8 && id_ <= 10 || id_ == 36) {
  bool shadow_ = length((viewMatrix*vec4(uCam.xyz, 1.)).xyz) > .01;
  vec3 c_ = put(NECK, BOWL);
  float R_ = BOWL_R*length(turn(NECK, vec3(1., 0., 0.)));
  if (id_ == 36 && shadow_) {
    mat3 E = transpose(mat3(viewMatrix));
    vec3 L = projectionMatrix[2].w < -.5 ? normalize(-E*viewMatrix[3].xyz - c_) : E[2],
        X = normalize(cross(vec3(0., 1., 1e-3), L)), Y = cross(L, X);
    float a = aX.z, b = aX.w;
    p = c_ + (cos(a)*X + sin(a)*Y)*(R_ - .016 + .02*cos(b)) + L*.02*sin(b);
  } else if (shadow_ || id_ == 36 || id_ == 9) p = c_;
  else if (id_ == 10) {
    vec3 V = normalize(uCam.xyz - c_), X = normalize(cross(vec3(0., 1., 0.), V)),
        Y = cross(V, X);
    whichPrint(c_);
    vec3 L = mainLight(c_);
    float k = aX.z, a = atan(dot(L, Y), dot(L, X))
        + .22*dot(turn(NECK, vec3(1., 0., 0.)), V) - k*.6,
        r = .775 + aX.w*.07*sqrt(max(0., 1. - .8*k*k));
    n = r*(cos(a)*X + sin(a)*Y) + sqrt(1. - r*r)*V;
    p = c_ + n*R_*1.004;
  }
} else if (id_ == 7) {
  float o_ = smoothstep(.15, .75, uFace.w)*smoothstep(.12, .55, uFace.z), t = aX.z,
      d = t*mix(.07, .215, o_), a = aX.w*TAU, lip = .092, r = .022, arc = r*1.5708;
  vec2 y;
  vec2 e;
  if (d < lip) {
    y = vec2(0., d);
    e = vec2(0., 1.);
  } else if (d < lip + arc) {
    float b = (d - lip)/r;
    y = vec2(-r*(1. - cos(b)), lip + r*sin(b));
    e = vec2(-sin(b), cos(b));
  } else {
    y = vec2(-r - (d - lip - arc), lip + r);
    e = vec2(-1., 0.);
  }
  float w_ = .052*sqrt(max(0., 1. - pow(t, 5.)))*step(.02, o_),
      sway = .1*t*t*(.25 + .06*sin(uClock*9.));
  vec3 m = vec3(sway + w_*cos(a), 1.424 + y.x + e.y*w_*.22*sin(a),
      .334 + y.y - e.x*w_*.22*sin(a));
  m = (m - MID)*HEAD_SIZE + BOWL;
  p = put(HEAD_, m);
  n = normalize(turn(HEAD_, vec3(cos(a)*.35, e.y*sin(a), -e.x*sin(a))));
  g = turn(HEAD_, vec3(1., 0., 0.));
}
if ((id_ == 1 || id_ == 4 || id_ == 7) && uFace.z > .01) {
  vec3 x_ = turn(HEAD_, vec3(1., 0., 0.)), y_ = turn(HEAD_, vec3(0., 1., 0.)),
      z_ = turn(HEAD_, vec3(0., 0., 1.)), d_ = p - put(HEAD_, BOWL),
      h_ = p - put(HEAD_, (vec3(0., 1.455, .04) - MID)*HEAD_SIZE + BOWL),
      w_ = normalize(x_);
  float open_ = min(uFace.z, 1.), u_ = 1./(dot(x_, x_)*HEAD_SIZE),
      a_ = JAW*open_*(id_ == 7 ? 1. : clamp((1.446
      - MID.y - dot(d_, y_)*u_)/(.02 + .07*open_), 0., 1.)*smoothstep(.05, .22,
      dot(d_, z_)*u_)), c_ = cos(a_), s_ = sin(a_);
  p += h_*(c_ - 1.) + cross(w_, h_)*s_ + w_*dot(w_, h_)*(1. - c_);
  n = n*c_ + cross(w_, n)*s_ + w_*dot(w_, n)*(1. - c_);
}
//// head
#define uFog NUMBER(2).x
#define uHowl NUMBER(3).x
const int M_FUR = 0;
const int M_DARK = 1;
const int M_CREAM = 2;
const int M_GREEN = 3;
const int M_RUBBER = 4;
const int M_TEAM = 5;
const int M_CHROME = 6;
const int M_BRASS = 7;
const int M_GLASS = 8;
const int M_TONGUE = 9;
const int M_PALE = 10;
const int M_TENNIS = 11;
const mat4 TANK = mat4(.90563, .0772, -.01782,
    0., -.07923, .88242, -.20372, 0., 0., .2045, .88579, 0., -.18181, -.52545, .63446, 1.);

void patch_(inout Surf s, float d, int m, float along) {
  float k = cut(d);
  dye(s, m, k);
  s.line *= 1. - k;
  s.tone *= 1. - k;
  draw(s, pen(d, .8));
  draw(s, .9*thread(d + .014, along, .026, .5));
}

vec3 arm(vec3 q) {
  vec2 p = vec2(abs(q.x) - .41, q.y - .93);
  return vec3(p.x*.91355 + p.y*.40674, p.y*.91355 - p.x*.40674, q.z);
}

float ragged(float x) {
  return abs(fract(x) - .5)*2. - .5 + .4*(abs(fract(x*2.7 + .3) - .5)*2. - .5);
}

void hairs(inout Surf s, float along) {
  s.tone += .85*(vn(vec2(vX.x*58., along*5.)) - .56);
}

void quilt(inout Surf s, float a, float y, float k, float up, float turn) {
  float fine = sat(1.75 - grad(a - y)*14.);
  if (fine <= 0.) return;
  vec2 g = vec2(a + y, a - y), t = fract(g + .5) - .5, e = abs(t)/k,
      r = sign(t)*(1. - 2.*abs(t))*(1. - 2.*abs(t));
  float d = min(e.x, e.y), l = (e.x < e.y ? g.y : g.x)/k;
  vec3 U = normalize(vG)*up, A = cross(U, s.N)*turn;
  s.N = normalize(s.N - fine*.46*(r.x*(A + U) + r.y*(A - U)));
  s.dark += .22*sat(1. - d/.03)*fine;
  draw(s, .9*fine*thread(d, l, .034, .6));
}

struct Pane {
  vec3 n, N, P;
  float rho;
  vec2 at;
  float seen;
};

Pane pane(vec3 P) {
  vec4 a = uBone(NECK), b = uBone(NECK + 1), c = uBone(NECK + 2);
  mat3 A = transpose(mat3(a.xyz, b.xyz, c.xyz)), I = inverse(A);
  vec3 T = vec3(a.w, b.w, c.w), o = I*(uCam.xyz - T) - BOWL, d = I*(P - T) - BOWL - o;
  float l = length(d);
  d /= l;
  float q = dot(o, d);
  vec3 m = o - d*q;
  float r1 = dot(m, m)/(BOWL_R*BOWL_R), r2 = min(r1, .9999), t = -q - BOWL_R*sqrt(1. - r2);
  Pane g;
  g.n = (o + d*t)/BOWL_R;
  g.N = normalize(A*g.n);
  g.P = A*(g.n*BOWL_R + BOWL) + T;
  g.rho = sqrt(r2);
  g.seen = step(t, l - .003)*step(0., t)*step(r1, 1.);
  vec3 X = normalize(cross(vec3(0., 1., 0.), -uLook.xyz)), Y = cross(-uLook.xyz, X),
      w = A*m/BOWL_R;
  g.at = vec2(dot(w, X), dot(w, Y));
  return g;
}

vec3 white() {
  return gNight ? (gEdge < 0. ? mix(vec3(.95, .94, 1.), vec3(1., .94, .8), gEdgeWarm)
      : vec3(.62, .66, .92)) : vec3(1., 1., .96);
}

void spark(inout Surf s, float k) {
  s.glow = max(s.glow, k);
  s.lit = mix(s.lit, white(), k);
  s.line *= 1. - k;
}

vec3 glazed(Surf s, vec3 col, Pane g, float air) {
  float f = max(grad(g.rho), 1e-4), r = fill(.915 - g.rho, f);
  vec3 W = white(), rim = gNight && gEdge >= 0.
      ? uInks(M_GLASS*2 + 1)*vec3(.52, .55, .72) : uInks(M_GLASS*2 + 1);
  col = mix(col, rim, .55*r);
  col = mix(col, mix(rim, W, .75), .9*stroke(g.rho - .915, f, .55));
  vec3 X = normalize(cross(vec3(0., 1., 0.), -uLook.xyz));
  vec2 l = normalize(vec2(dot(s.L, X), dot(s.L, cross(-uLook.xyz, X))));
  float c = dot(g.at, -l)/max(g.rho, 1e-3),
      e = max(abs(g.rho - .835) - .02*sqrt(max(0., 1. - pow(max(0., (1. - c)/.13), 2.))),
      .87 - c);
  col = mix(col, W, .85*fill(e, max(grad(e), 1e-4)));
  vec3 n = g.n;
  float sc = 1.;
  for (int i = 0; i < 5; i++) {
    vec4 o = h4(vec2(float(i), 17.));
    float a = o.x*TAU, y = .15 + .65*o.y;
    vec3 m = vec3(sqrt(1. - y*y)*sin(a), y, sqrt(1. - y*y)*cos(a)),
        u = normalize(cross(m, vec3(o.z - .5, .3, o.w - .5))), v = cross(m, u);
    vec2 p = vec2(dot(n - m, u), dot(n - m, v));
    if (dot(n, m) > .8)
      sc = min(sc, cap(p, vec2(-.07 - .06*o.z, 0.), vec2(.07, .012), .0045, .001));
  }
  const vec3 K = vec3(-.363, .926, .101);
  if (dot(n, K) > .8) {
    vec3 u = normalize(cross(vec3(0., 1., 0.), K));
    vec2 p = vec2(dot(n, u), dot(n, cross(K, u)));
    float q = length(p), a = atan(p.y, p.x)/TAU*7. + .16*sin(q*70.) + .1*sin(q*151. + 2.),
        k = floor(a);
    sc = min(sc, max(abs(fract(a) - .5)/7.*TAU*q - .0055*sat(1. - q/.46),
        q - .26 - .2*h1(vec2(k, 3.))));
  }
  if (sc < .5) col = mix(col, W, .75*cut(sc)*(1. - r));
  float fog = max(uFog, .75*sat(uFace.z*1.5)*smoothstep(.15, .8, uFace.w))*air;
  if (fog > .01) {
    vec4 a = uBone(HEAD_), b = uBone(HEAD_ + 1), c_ = uBone(HEAD_ + 2);
    vec3 q = inverse(transpose(mat3(a.xyz, b.xyz, c_.xyz)))*(g.P - vec3(a.w, b.w, c_.w))
        - BOWL;
    q /= HEAD_SIZE;
    vec2 p = vec2(q.x, q.y + .19);
    float an = atan(p.x, p.y), d = length(p)
        - (.1 + .21*fog)*(.94 + .13*abs(sin(an*3.5 + .4)) + .03*sin(an*2. + uClock*1.3));
    if (q.z > 0.) {
      float k = cut(d);
      col = mix(col, W, k*max(engrave(q.y, grad(q.y), .34 + .3*sat(1. + d/.1), uPrint.x),
          cut(-d - .0055))*.9*min(1., fog*3.));
    }
  }
  return col;
}

//// detail
vec3 q = id <= 13 ? (vQ - BOWL)/HEAD_SIZE + MID : vQ;
float ax = abs(q.x), sx = sign(q.x), nh = dot(s.N, normalize(s.L + s.V));
Pane g_;
g_.seen = 0.;
if (id <= 8 || id == 12 || id == 16) g_ = pane(vP);
float sg = max(grad(vX.y), s.px*.5);
s.line = fill(vX.y - sg*1.1, sg);
if (id == 8) {
  s.P = g_.P + g_.N*.01;
  s.N = g_.N;
  s.h = asin(clamp(g_.n.y, -1., 1.))*BOWL_R;
  s.dh = grad(s.h);
  s.line = 0.;
  s.shine = 0.;
  s.dark = -.06;
  s.tone = -.1;
} else if (id == 10) {
  s.glow = 1.;
  s.lit = white();
  s.line = 0.;
  s.shine = 0.;
} else if (id == 1) {
  s.dark = s.dark*.45 - .06;
  s.shine = 0.;
  float lids = uFace.x, shut_ = sat(lids), wide = sat(-lids), brow = uFace.y,
      open_ = sat(uFace.z), grin = uFace.w, joy = sat(grin),
      hurt = sat(-grin*1.2)*(1. - uHowl), effort = uGaze.z, dizzy = uGaze.w;
  float th = atan(q.y - 1.595, q.z + .06)*.3;
  if (th < -.47) th += TAU*.3;
  float blaze = ax - mix(.036, .06, smoothstep(.15, .5, th))*smoothstep(1.06, .62, th)
      + .012*smoothstep(.95, 1.06, th) + .011*ragged(th*12.),
      muzzle = (length((q - vec3(0., 1.447, .28))/vec3(.205, .158, .285)) - 1.)*.18
      + .013*ragged(atan(q.y - 1.447, ax)*3.2 + q.z*4.);
  float pale = min(blaze, muzzle), eyed = (
      length((q - vec3(-.166, 1.69, .1))/vec3(.15, .168, .22)) - 1.)*.14
      + .013*ragged(atan(q.y - 1.68, q.x + .166)*3.5);
  dye(s, M_DARK, cut(eyed));
  dye(s, M_CREAM, cut(pale));
  hairs(s, th*4. + q.z*2.);
  REGION(q.z + .02)
    vec2 e = vec2(ax - .134, q.y - 1.672), er = vec2(.087, .107)*(1. + .06*wide);
    e.x += e.y*.1;
    float stern = min(abs(brow), 1.), slant = -.05 + (brow > 0. ? .66 : .42)*brow,
        line_ = mix(-.036, .03, joy) + (e.x*e.x - .0025)*mix(5., -9., joy);
    float up = mix(.097 + .09*wide - .03*effort
        - .016*max(brow, 0.) + slant*e.x - mix(4.5, 1., stern)*e.x*e.x, line_, shut_),
        low_ = mix(-.13 + .058*joy + .048*effort - 5.*joy*e.x*e.x, line_, shut_);
    float egg = (length(e/er) - 1.)*min(er.x, er.y), top = e.y - up,
        de = max(egg, max(top, low_ - e.y)), in_ = cut(de);
    REGION(.05 - de)
      paint(s, vec3(1., .99, .94), vec3(.851, .7686, .8392), in_);
      s.dark = mix(s.dark, -.1, in_);
      s.tone *= 1. - in_;
      vec2 g = vec2(q.x - sx*.125 - uGaze.x*.028, q.y - 1.663 - uGaze.y*.03);
      float small = 1. - .16*wide, di = length(g/vec2(1., 1.08)) - .071*small,
          ii = cut(di)*in_*(1. - dizzy);
      paint(s, vec3(.5412, .2902, .1176), vec3(.3686, .1882, .1098), ii);
      paint(s, vec3(.851, .5608, .2196), vec3(.6588, .3961, .1725),
          cut(max(length(g - vec2(0., .006)) - .064*small, g.y + .016))*ii);
      paint(s, vec3(.1647, .0627, .1882), vec3(.1098, .0314, .149),
          cut(length(g) - .048*small)*ii);
      s.line *= 1. - in_;
      draw(s, pen(di, .7)*in_*(1. - dizzy));
      if (dizzy > .01) {
        float turn = atan(g.y, g.x*sx)/TAU;
        paint(s, vec3(.4824, .2902, .1882), vec3(.2902, .1647, .1412),
            in_*dizzy*bars(length(g)/.032 - turn - uClock*1.4, .42,
            clamp(grad(length(g))/.032, 1e-4, 8.)));
      }
      float under = cut(-(top + .015))*in_*(1. - shut_);
      s.lit = mix(s.lit, s.lit*vec3(.82, .74, .84), under);
      s.shade = mix(s.shade, s.shade*vec3(.78, .7, .84), under);
      spark(s, max(cut(length(g - vec2(-.026, .032)) - .023),
          cut(length(g - vec2(.026, -.03)) - .01))*in_*(1. - dizzy));
      draw(s, cut(abs(de) - mix(.0042, .011,
          smoothstep(-.2, .8, e.y/er.y + .35*e.x/er.x))));
  END_REGION
  float lift_ = (sx > 0. ? .016 : -.002)*(1. - abs(brow)*.6) + .034*wide
      - .026*shut_*(1. - joy) - .012*effort;
  vec2 b = vec2(ax, q.y - 1.814 - lift_);
  float br = cap(b, vec2(.088, .002 - .04*brow),
      vec2(.156, -.006 + .02*brow - .01*sat(-brow)), .027, .018), bi = cut(br);
  dye(s, M_CREAM, bi);
  s.line *= 1. - bi;
  draw(s, pen(br, .8));
  float back = (.455 - q.z)/.262, t = mix(sat(back), max(sat(back), sat(ax/.098)), uHowl),
      corner = .042 + .05*joy - .085*hurt, yu = 1.44
      + corner*t*t - .015*(1. - hurt)*sin(PI*sat(t*1.5)) + .005*exp(-q.x*q.x*900.)
      + .052*uHowl*open_*sqrt(max(0., 1. - t*t)),
      gap = (mix(.08, .15, uHowl)*open_ + .03*hurt*(1. - open_)
      + .012*effort)*sqrt(max(0., 1. - t*t)),
      dm = max(max(q.y - yu, yu - gap - q.y), (t - .985)*.3);
  REGION(.05 - abs(q.y - yu + gap*.5) + gap)
    float mi = cut(dm)*step(.003, gap);
    paint(s, vec3(.3529, .102, .2353), vec3(.2196, .0471, .2039), mi);
    s.line *= 1. - mi;
    s.tone *= 1. - mi;
    dye(s, M_TONGUE, cut(max(dm + .003, q.y - yu + gap*mix(.75, .4, joy)))*sat(open_*6.
        - .6));
    float clench = sat(hurt*1.6 - .2)*(1. - .5*open_),
        teeth = cut(max(dm + .003, yu - mix(.014, .2, max(clench, effort*.8)) - q.y))*(1.
        - sat(open_*(1. - joy)*(1. - hurt)*3. - .6));
    paint(s, vec3(1., .99, .94), vec3(.851, .7686, .8392), teeth);
    draw(s, .8*teeth*bars(ax/.032 + .5, .1));
    draw(s, cut(abs(gap > .003 ? dm : q.y - yu) - .0052)*step(t, .985));
    draw(s, cut(cap(vec2(.455 - q.z, q.y), vec2(.254, 1.438 + corner*.94),
        vec2(.284, 1.458 + corner*1.25), .009, .003))*(1. - hurt)*(1. - uHowl));
  END_REGION
  draw(s, cut(abs(q.x) - .0042)*step(yu, q.y)*step(.25, q.z)*step(q.y, 1.57));
  for (int k = 0; k < 3; k++)
    draw(s, .75*cut(length(vec2(ax - .096 - float(k)*.015,
        q.y - 1.503 + (k == 1 ? .017 : -.004))) - .0066)*step(.2, q.z));
  END_REGION
} else if (id == 2) {
  s.tone = 0.;
  s.shine = cut(.978 - nh);
  s.spec = vec3(1.);
  spark(s, cut(length(vec2(q.x + .02, (q.y - 1.603)*1.5 + (q.z - .455)*.5)) - .019));
  draw(s, cut(cap(vec2(ax, q.y), vec2(.024, 1.556), vec2(.042, 1.565), .01, .004)));
} else if (id == 3) {
  dye(s, M_CREAM, cut(ax - .08 + .02*ragged(q.y*14.) + step(q.z, 0.)));
  hairs(s, q.y*6.);
} else if (id == 4) {
  s.line = 0.;
  s.tone = .08*sat(1. - vX.z*2.);
} else if (id == 5 || id == 6) {
  s.line = 0.;
  s.tone = .06 + .12*sat(1. - vX.z*2.5);
  bool l_ = id == 5;
  float inner = abs(vX.w) - .62*sqrt(max(0., 1. - pow(max(0., (vX.z - .5)*2.), 4.)))
      + .06*ragged(vX.z*9.);
  if (l_ ? vX.y >= 0. && dot(vO, vec3(-.2, .5, .85)) > .1 : vO.x > .3) {
    dye(s, l_ ? M_CREAM : M_FUR, cut(inner));
    draw(s, .8*pen(inner, .7));
  }
  if (l_) dye(s, M_CREAM, cut(.8 + .05*ragged(vX.w*2.4) - vX.z));
} else if (id == 7) {
  float e = abs(cos(vX.w*TAU));
  s.line = 0.;
  s.shine = 0.;
  s.h = q.x;
  s.dh = 1.;
  s.tone = 0.;
  s.dark = -.1;
  draw(s, cut(.8 - e));
  draw(s, .8*cut(e - .07)*step(.15, vX.z)*step(vX.z, .86));
} else if (id == 11) s.shine = cut(abs(nh - .9) - .05);
else if (id == 12) {
  float a = atan(q.x, q.z)/TAU*12., d = abs(fract(a + .5) - .5)*TAU*.4/12.;
  s.h = a*.18;
  s.dh = grad(a)*.18;
  s.tone = .16*sat(1. - d/.05);
  s.dark += .25*sat(1. - d/.05);
  draw(s, pen(d, .9));
  s.shine = cut(.955 - nh)*cut(.03 - d)*.9;
} else if (id == 13) {
  vec2 b = vec2(q.x, (q.y - 1.085)*1.024);
  s.shine = cut(abs(nh - .86) - .04);
  REGION(.03 - abs(b.y))
    float d = min(seg(b, vec2(-.086, .022), vec2(-.086, -.022)),
        seg(b, vec2(-.086, -.022), vec2(-.063, -.022)));
    d = min(d, min(min(seg(b, vec2(-.052, -.022), vec2(-.037, .022)),
        seg(b, vec2(-.037, .022), vec2(-.022, -.022))),
        seg(b, vec2(-.047, -.009), vec2(-.027, -.009))));
    d = min(d, min(seg(b, vec2(-.004, -.022), vec2(-.004, .022)),
        seg(b, vec2(.015, -.022), vec2(.015, .022))));
    d = min(d, min(seg(b, vec2(.015, -.004), vec2(.038, .022)),
        seg(b, vec2(.022, .004), vec2(.04, -.022))));
    d = min(d, min(min(seg(b, vec2(.053, -.022), vec2(.068, .022)),
        seg(b, vec2(.068, .022), vec2(.083, -.022))),
        seg(b, vec2(.058, -.009), vec2(.078, -.009))));
    float k = cut(d - .0046);
    dye(s, M_RUBBER, k);
    s.shine *= 1. - k;
    s.tone *= 1. - k;
  END_REGION
} else if (id == 14) {
  quilt(s, atan(q.x, q.z)/TAU*12., (q.y - .1)/.165, 8.7, 1., 1.);
  REGION(q.z)
    draw(s, pen(ax - .014, .7));
    draw(s, step(ax, .014)*bars(q.y/.018, .5)*.8);
    vec2 b = vec2(q.x + .15, q.y - .85);
    patch_(s, length(b) - .06, M_RUBBER, atan(b.x, b.y)*.05);
    float mo = max(length(b + vec2(.006, .004)) - .034, .03 - length(b - vec2(.012, .01))),
        st = starf(b - vec2(.016, .012), 5., .017, .45);
    dye(s, M_CREAM, cut(mo));
    dye(s, M_BRASS, cut(st));
    s.line *= 1. - max(cut(mo), cut(st));
  END_REGION
} else if (id == 33) {
  vec2 b = vec2((q.x - .15)*1.13, q.y - .824);
  float d = max(abs(b.x) - .056, abs(b.y) - .044);
  draw(s, .9*thread(d, abs(b.x)/.056 > abs(b.y)/.044 ? b.y : b.x, .026, .5)*step(b.y, .03));
  draw(s, pen(b.y - .03, .8));
  draw(s, pen(length(b - vec2(0., .012)) - .01, .8));
} else if (id == 34) {
  s.shine = 0.;
  s.lit = vec3(.9412, .7529, .4392);
  s.shade = vec3(.7216, .4863, .251);
} else if (id == 15) {
  vec3 p = arm(q);
  quilt(s, atan(p.x, p.z)/TAU*5., p.y/.155, 9.6, -1., sx);
  vec2 b = vec2(p.z*(sx > 0. ? -1. : 1.), p.y + .125);
  float R = length(b);
  REGION(min(p.x, .095 - R))
    patch_(s, R - .08, M_GREEN, atan(b.x, b.y)*.07);
    if (sx > 0.) {
      float pl = R - .036, rg = abs(length(vec2(b.x*.94 + b.y*.34, (b.y*.94 - b.x*.34)*3.2))
          - .062) - .01, fr = max(cut(-pl), step(b.y*.94 - b.x*.34, 0.));
      dye(s, M_BRASS, cut(pl));
      draw(s, pen(pl, .7));
      dye(s, M_CREAM, cut(rg)*fr);
      draw(s, pen(rg, .6)*fr);
    } else
      for (int k = 0; k < 3; k++) {
        float a = float(k)*TAU/3.;
        float st = starf(b - vec2(sin(a), cos(a))*.032, 5., .026, .45);
        dye(s, M_BRASS, cut(st));
        draw(s, pen(st, .6));
      }
  END_REGION
  vec3 e = p - vec3(-.02, -.205, -.1);
  REGION(-p.z)
    patch_(s, length(e) - .066, M_BRASS, atan(e.x, e.y)*.056);
  END_REGION
} else if (id == 18) {
  vec3 p = vec3(ax - .19, q.y, q.z);
  quilt(s, atan(p.x, p.z)/TAU*6., (q.y - .1)/.15, 9.4, -1., sx);
  vec2 k = vec2(p.x + .005, q.y - .435);
  REGION(q.z - .03)
    float d = max(abs(k.x) - .072, abs(k.y) - .058);
    patch_(s, d, M_BRASS, abs(k.x)/.072 > abs(k.y)/.058 ? k.y : k.x);
    draw(s, .6*cut(d + .022)*bars((k.x + k.y)/.026, .22)*sat(1.6 - grad(k.x)*110.));
  END_REGION
} else if (id == 16) draw(s, .55*bars(vX.x/.019, .34));
else if (id == 17) {
  vec3 p = arm(q);
  p = vec3(p.x, p.y + .52, p.z)/1.15 + vec3(.012, .12, 0.);
  float l = 1.;
  for (int k = -1; k <= 1; k++)
    l = min(l, cap(p.zy, vec2(float(k)*.05, -.03), vec2(float(k)*.056, .04), .005, .0018));
  draw(s, cut(l)*step(.03, p.x));
  draw(s, cut(min(abs(p.z - .044), abs(p.z + .052))
      - .0052*smoothstep(-.07, -.095, p.y - 2.*sat(-.085 - p.x)))*step(p.y
      - 2.*sat(-.085 - p.x), -.07));
  s.shine = cut((gNight ? .982 : .965) - nh)*.9;
  shadeShine = 0.;
  if (sx > 0.) {
    REGION(-p.x)
      float d = melt(melt(length(p.zy - vec2(-.004, .002)) - .045,
          length(p.zy - vec2(-.044, .028)) - .025, .03),
          length(p.zy - vec2(.036, .028)) - .025, .03);
      for (int k = 0; k < 3; k++) {
        float z = float(k)*.102 - .106;
        d = min(d, length((p.zy - vec2(z, -.124 - (k == 1 ? .01 : 0.)))*vec2(1., .82))
            - .026);
      }
      float k = cut(d);
      dye(s, M_CREAM, k);
      s.line *= 1. - k;
      s.shine *= 1. - k;
      draw(s, pen(d, .9));
    END_REGION
  }
} else if (id == 19) {
  s.shine = cut(.962 - nh)*.9*step(.05, q.z);
  shadeShine = 0.;
} else if (id == 20) {
  s.tone = .1;
  draw(s, pen(q.y - .06, .6));
  dye(s, M_CREAM, cut(abs(q.y - .072) - .009));
  if (q.y < .01) {
    vec2 b = vec2(ax - .205, q.z - .165);
    float d = melt(length(b - vec2(0., -.035)) - .044,
        length(vec2(abs(b.x) - .034, b.y + .062)) - .024, .03);
    for (int k = 0; k < 4; k++) {
      float a = float(k)*.62 - .93;
      d = min(d, length((b - vec2(sin(a)*.088, cos(a)*.105 - .035))*vec2(1., .8)) - .021);
    }
    dye(s, M_CREAM, cut(d));
  }
} else if (id == 22) {
  vec3 p = (TANK*vec4(ax, q.y, q.z, 1.)).xyz;
  float band = abs(p.y - .045) - .086;
  dye(s, M_CREAM, cut(band));
  draw(s, pen(band, .9));
  draw(s, .8*pen(band - .018, .6));
  vec2 b = vec2(-sx*atan(p.x, -p.z)*.205, p.y - .045);
  float d;
  if (sx > 0.) {
    vec2 k = b - vec2(-.002, -.02);
    d = min(min(seg(b, vec2(-.034, .058), vec2(.04, .058)),
        seg(b, vec2(-.034, .058), vec2(-.038, .012))),
        k.x < -.022 && k.y < 0. ? length(k - vec2(-.03, -.029)) : k.x < -.026
        ? length(k - vec2(-.03, .029)) : abs(length(k) - .042));
    d = max(d - .0135, .0042 - abs(k.y + .002 - k.x*.2)*step(0., k.x) - step(k.x, 0.));
  } else
    d = max(min(seg(b, vec2(-.042, .058), vec2(.04, .058)),
        seg(b, vec2(.04, .058), vec2(-.012, -.062))) - .0135,
        .0042 - abs(b.y - .006 + b.x*.4));
  float k = cut(max(d, abs(b.x) - .09));
  dye(s, M_RUBBER, k);
  s.shine = cut(abs(nh - .93) - .022)*(1. - k);
} else if (id == 23) s.shine = cut(abs(nh - .86) - .05);
else if (id == 28 || id == 29 || id == 26) metal(s, 1.);
else if (id == 27 || id == 30) {
  s.glow = .7;
  s.lit = vec3(.7843, 1., .6902);
  s.shade = vec3(.3451, .8784, .5412);
  if (id == 27) {
    const int T = 114;
    mat4 B = transpose(mat4(uBone(T), uBone(T + 1), uBone(T + 2), vec4(0., 0., 0., 1.)));
    vec3 A = normalize(mat3(B)*vec3(0., .70846, -.70575)),
        X = normalize(cross(s.V, A) + 1e-4), Y = cross(X, s.V),
        b = vP - (B*vec4(vec3(0., 1.22156, -1.179), 1.)).xyz;
    float foot_ = dot(b, A) + .05;
    vec2 w = vec2(abs(dot(b, X)), dot(b, Y));
    float k = cut(foot_), wire = min(seg(w, vec2(.022, -.09), vec2(.024, .01)),
        min(seg(w, vec2(.024, .01), vec2(.012, -.012)),
        seg(w, vec2(.012, -.012), vec2(0., .014))));
    s.glow *= 1. - k;
    dye(s, M_BRASS, k);
    s.shine = cut(length(vec2(dot(b, X) + .034, w.y - .036)) - .011)*(1. - k);
    s.spec = vec3(1.);
    s.line = 0.;
    draw(s, pen(foot_, .8));
    draw(s, cut(wire - .0028)*(1. - k));
  }
} else if (id == 31) {
  vec3 p = normalize(q - vec3(.335, .552, .18));
  bool bite = min(length(q - vec3(.427, .604, .206)) - .036,
      min(length(q - vec3(.436, .556, .224)) - .034,
      length(q - vec3(.42, .514, .238)) - .03)) < .003;
  p = vec3(p.x*.8 + p.z*.6, p.y, p.z*.8 - p.x*.6);
  float st = abs(p.z + 1.1*(p.x*p.x - p.y*p.y))*.098/length(vec3(2.2*p.x, -2.2*p.y, 1.))
      - .008;
  s.tone += .06;
  dye(s, M_PALE, cut(st));
  draw(s, pen(st, .6));
  draw(s, .7*fill(ticks(q.xy*1.4 + q.z, .08, .4), grad(q.x)*1.4)*cut(-st));
  if (bite) {
    dye(s, M_RUBBER, 1.);
    s.line = 0.;
  }
} else if (id == 32) {
  vec2 b = vX.zw;
  float fine = sat(2.2 - s.px*260.);
  s.tone = 0.;
  s.lit = vec3(.9647, .7882, .549);
  s.shade = vec3(.7529, .549, .3686);
  float pad = abs(b.x) - .044;
  dye(s, M_CREAM, cut(pad));
  draw(s, pen(pad, .7)*fine);
  for (int k = 0; k < 6; k++)
    draw(s, .8*fine*cut(length(vec2(abs(b.x) - .064 - float(k % 3)*.022, abs(b.y) - .015))
        - .0042));
}
s.line = sat(s.line);
//// own
col = press(s);
if (g_.seen > .5) col = glazed(s, col, g_, id == 1 || id == 2 || id == 7 ? 0. : 1.);
