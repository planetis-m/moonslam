// Khep.
// Numbers: 0 uFace, 1 uGaze.
//// head
#define uFace NUMBER(0)
#define uGaze NUMBER(1)

#include "rose.glsl"

const int M_BRONZE = 0;
const int M_GOLD = 1;
const int M_ENAMEL = 2;
const int M_TEAM = 3;
const int M_IVORY = 4;
const int M_DARK = 5;
const int M_LEATHER = 6;
const int M_GLASS = 7;
const int M_WHITE = 8;

void lay(inout Surf s, int m, float k) {
  dye(s, m, k);
  s.line *= 1. - k;
}

float wire(float d, float w) {
  float g = grad(d), h = max(w, g*.5);
  return clamp(.5 + (h - abs(d))/g, 0., 1.)*min(1., 2.*w/g);
}

float wide(float t) {
  return .88*pow(max(0., 1. - t), .62)*(.66 + 2.0876*t - .7657*t*t)*(1. - .16*exp(-t/.045));
}

float rim(vec2 p) {
  float t = p.y/1.42, k = (wide(t + .004) - wide(t - .004))/.01136;
  return (wide(t) - p.x)/sqrt(1. + k*k);
}

vec3 arm(vec3 q, vec3 o, vec2 w) {
  vec2 p = vec2(abs(q.x) - o.x, q.y - o.y);
  return vec3(p.x*w.x + p.y*w.y, p.y*w.x - p.x*w.y, q.z - o.z);
}

float sign_(vec2 p, float r) {
  return min(max(length(p) - r, .84*r - length(p - vec2(0., .46*r))),
      length(p - vec2(0., .42*r)) - .4*r);
}

void polish(inout Surf s, float r) {
  vec3 R = reflect(-s.V, s.N), U = normalize(vec3(0., 1., 0.)
      - s.L*s.L.y + vec3(1e-4, 0., 0.)), S = cross(U, s.L);
  float c = dot(R, s.L);
  s.shine = max(s.shine, cut(sign_(vec2(dot(R, S), dot(R, U))/max(c, .1), r))*step(.1, c));
}

void bronze(inout Surf s, float r, float k) {
  polish(s, r);
  float y = reflect(-s.V, s.N).y, sky = cut(.86 - y), low = k*cut(abs(y + .02) - .1);
  paint(s, s.lit*vec3(.6, .47, .42), s.shade*vec3(.58, .48, .52), low);
  s.tone -= .22;
  s.dark -= .3*sky + .22;
  s.shade = mix(s.shade, s.lit*vec3(1., .88, .74), sky*.6);
  s.spec = vec3(1., .965, .8);
}

void enamel(inout Surf s, float r) {
  if (r > 0.) polish(s, r);
  paint(s, vec3(.1216, .5176, .3843), vec3(.051, .2667, .251),
      cut(.8 - reflect(-s.V, s.N).y));
  s.spec = vec3(1., .985, .88);
  s.dark -= .06;
}

float upward(vec2 k) {
  float d = max(abs(k.y + .046) - .004, abs(k.x) - .036);
  k.x = abs(k.x) - .018;
  return min(d, min(max(abs(k.x) - .005, max(-.035 - k.y, k.y - .012)),
      max(abs(k.x) + (k.y - .034)*.62 - .001, .008 - k.y)));
}

void chart(inout Surf s, vec2 p) {
  vec2 c = vec2(p.x, .68 - p.y);
  float R = length(c), a = atan(c.x, c.y)/TAU, g = max(grad(p.x), grad(p.y)),
      f = g/(TAU*max(R, .02)), fine = sat(2. - g/.006), au = 0., iv = 0.;
  float st = rose(c, .275), ks = cut(st), hs = cut(-R*sin(TAU*a*8.)/8.);
  au = max(au, ks);
  iv = max(iv, ks*hs);
  float hub = R - .058;
  au = max(au*cut(-hub + .016), cut(abs(hub) - .012));
  iv = iv*cut(-hub) + cut(hub + .022);
  au = max(au, wire(R - .292, .0055));
  float i = floor(a*12.), b = (i + .5)/12.*TAU, ph = fract((i + .5)/12. + .5);
  vec2 m = c - .365*vec2(sin(b), cos(b));
  float dm = length(m) - .037, edge = cos(TAU*ph)*sqrt(max(.037*.037 - m.y*m.y, 0.)),
      lit = ph < .5 ? edge - m.x : m.x + edge;
  iv = max(iv, fill(max(dm, lit), g));
  au = max(au, clamp(.5 + (max(.005, g*.5) - abs(dm - .008))/g, 0., 1.)*min(1., .01/g));
  au = max(au, max(wire(R - .436, .007), wire(R - .47, .0045)));
  au = max(au, fill(abs(R - .453) - .017, g)*bars(a*72., .34, max(f*72., 1e-4)));
  au = max(au, .8*fine*wire(R*sin(TAU*a*12.)/12., .0024)*cut(.47 - R));
  au = max(au, wire(R - .6, .0045)*bars(a*150., .5, max(f*150., 1e-4)));
  {
    float w = c.x > 0. ? R - .535 : 9.;
    iv = max(iv, clamp(.5 + (max(.0065, g*.5) - abs(w))/g,
        0., 1.)*min(1., .013/g)*bars(a*56., .56, max(f*56., 1e-4))*step(.19, a)*step(a,
        .43));
    vec2 x = c - .535*vec2(sin(TAU*.175), cos(TAU*.175));
    x = abs(vec2(x.x + x.y, x.y - x.x)*.7071);
    iv = max(iv, fill(min(max(x.x - .042, x.y - .009), max(x.y - .042, x.x - .009)), g));
  }
  vec2 q = vec2(abs(p.x), p.y);
  float web = 9., dot_ = 9.;
  bool left = p.x > 0.;
  vec2 v[6];
  if (left) {
    v[0] = vec2(.14, 1.17);
    v[1] = vec2(.2, 1.02);
    v[2] = vec2(.3, 1.12);
    v[3] = vec2(.4, .98);
    v[4] = vec2(.45, 1.08);
    v[5] = vec2(.52, .92);
  } else {
    v[0] = vec2(.12, .13);
    v[1] = vec2(.25, .2);
    v[2] = vec2(.35, .14);
    v[3] = vec2(.47, .22);
    v[4] = vec2(.6, .19);
    v[5] = vec2(.58, .34);
  }
  for (int k = 0; k < 6; k++) {
    if (k > 0) web = min(web, seg(q, v[k - 1], v[k]));
    dot_ = min(dot_, k == 3 ? spark(q - v[k], .058, .27) : length(q - v[k]) - .0125);
  }
  au = max(au, wire(web, .0032)*cut(-(dot_ - .012)));
  iv = max(iv, cut(dot_));
  if (left) {
    vec2 k = q - vec2(.3, .16);
    float head_ = rose(k, .058), w = dot(k, vec2(.86, .51)),
        u = dot(k, vec2(-.51, .86)) - .5*w*w;
    au = max(au, max(cut(head_), cut(max(max(abs(abs(u) - .013) - .0045, -w),
        w - .26 + abs(u)*2.))));
  } else {
    vec2 k = q - vec2(.27, 1.06);
    vec2 e = vec2(k.x*.94 + k.y*.34, (k.y*.94 - k.x*.34)*3.);
    float ball_ = length(k) - .048, ring = abs(length(e) - .088) - .01;
    au = max(au, max(cut(ball_), cut(max(ring, -max(ball_ - .01, -e.y)))));
  }
  {
    vec2 k = floor(p/.095);
    vec4 o = h4(k + 40.);
    vec2 e = p - (k + .25 + .5*o.xy)*.095;
    iv = max(iv, step(.45, o.z)*step(.49, R)*fill(length(e) - .004 - .005*o.w,
        g)*cut(-(min(web, dot_) - .03)));
  }
  dye(s, M_GOLD, au);
  dye(s, M_IVORY, iv);
}

//// detail
vec3 q = vQ;
float ax = abs(q.x), sx = sign(q.x), nh = dot(s.N, normalize(s.L + s.V));
if (id == 5) {
  if (vX.w > 5.) {
    ink(s, M_DARK);
    s.tone = .1;
  } else {
    vec2 p = vec2(vX.z*sx, vX.w);
    float d = rim(vX.zw), e = d - .17*(.4 + .6*smoothstep(0., .34, vX.w)),
        in_ = cut(.012 - e);
    enamel(s, 0.);
    vec3 H = normalize(s.L + s.V), D = normalize(vG);
    s.shine = cut(sign_(vec2(p.x - sx*.4, .3 - p.y)
        + .13*vec2(-dot(H, cross(D, s.N)), dot(H, D)), .15*smoothstep(.25, .7, dot(H, s.N)))
        + .002);
    REGION(e)
      chart(s, p);
    END_REGION
    if (sx < 0.) {
      vec2 k = vX.zw;
      float cr = min(min(cap(k, vec2(.8, .4), vec2(.665, .475), .011, .009),
          cap(k, vec2(.665, .475), vec2(.6, .42), .009, .009)),
          min(cap(k, vec2(.6, .42), vec2(.475, .535), .009, .007),
          min(cap(k, vec2(.475, .535), vec2(.35, .49), .007, .003),
          cap(k, vec2(.6, .42), vec2(.53, .33), .007, .003))));
      float st = min(min(cap(k, vec2(.705, .405), vec2(.755, .48), .01, .01),
          cap(k, vec2(.505, .44), vec2(.57, .515), .01, .01)),
          cap(k, vec2(.44, .475), vec2(.415, .56), .01, .01));
      lay(s, M_GOLD, cut(cr));
      draw(s, pen(cr, .8)*in_);
      lay(s, M_IVORY, cut(st)*in_);
      draw(s, pen(st, .8)*in_);
    }
    float k = cut(e), a = atan(p.x, .68 - p.y)*.8;
    lay(s, M_TEAM, k);
    s.shine *= 1. - .6*k;
    float bar_ = abs(e + .04) - .013, close_ = sat(2. - grad(e)/.0055);
    paint(s, s.lit*vec3(.18, .16, .3), s.shade*vec3(.2, .16, .34),
        k*close_*cut(bar_)*bars(a/.115, .5));
    draw(s, .8*pen(bar_, .5)*k*close_);
    s.dark -= .12*k;
  }
} else if (m == M_BRONZE) {
  float hand_ = id == 14 ? 1. : 0.;
  bronze(s, id == 15 || id == 26 ? .5 : .62, 1. - hand_);
  s.shine *= 1. - .5*hand_;
  if (id == 1) {
    vec3 w = q - vec3(0., 1.46, .03);
    float r = length(vec3(w.x*.86, w.y*.96, w.z)), a = atan(w.x, length(w.yz))*r/.062;
    REGION(.585 - r)
      lay(s, M_ENAMEL, cut(r - .515));
      lay(s, M_GOLD, cut(abs(r - .325) - .012));
      lay(s, M_GOLD, cut(abs(r - .425) - .01));
      lay(s, M_GOLD, cut(abs(r - .512) - .012));
      float bead = length(vec2((fract(a*.62) - .5)*.1, r - .375)) - .026;
      lay(s, M_GOLD, fill(bead, grad(r)));
      float dart_ = max(abs(fract(a*.5) - .5)*.124 - .052 + (r - .44)*.62,
          max(.442 - r, r - .496));
      lay(s, M_IVORY, fill(dart_, grad(r)));
      float drop = length(vec2((fract(a*.5 + .5) - .5)*.124, (r - .546)*.8)) - .022;
      lay(s, M_IVORY, fill(drop, grad(r)));
      draw(s, .8*stroke(drop, grad(r), .7));
      draw(s, pen(r - .525, .8));
    END_REGION
    float y = q.y + .1*q.x*q.x;
    for (int k = 0; k < 2; k++) {
      float e = y - .93 + float(k)*.075;
      draw(s, pen(e, 1.)*step(.56, r));
    }
  } else if (id == 3) {
    float a = (vX.z - .5)*1.5, y = vX.w - .56, r = length(vec2(a, y*.42)),
        w = abs(y + .04 + .3*a*a) - .34 + .3*abs(a);
    lay(s, M_GOLD, wire(w, .016)*step(abs(a), .6));
    lay(s, M_GOLD, cut(r - .074));
    draw(s, pen(r - .074, .9));
    lay(s, M_ENAMEL, cut(r - .052));
    draw(s, pen(r - .052, .7));
    lay(s, M_GOLD, cut(rose(vec2(a, y*.42), .046)));
  } else if (id == 10) {
    vec3 p = arm(q, vec3(.58, 1.34, .1), vec2(.83867, .54464));
    draw(s, .8*pen(p.y + .262, .7));
  } else if (id == 12) {
    vec3 p = arm(q, vec3(.58, 1.34, .1), vec2(.83867, .54464));
    float a = atan(p.z, p.x);
    draw(s, .9*pen(abs(p.y - -.42 + .062) - .009, .7));
    vec2 k = vec2((a - 1.75)*.16, p.y - -.82 - .125);
    float t = cap(k, vec2(-.112, -.02), vec2(-.005, .026), .0052, .0034);
    for (int j = 0; j < 7; j++) {
      float x = float(j)*.024 - (j < 4 ? .095 : .051);
      t = min(t, cap(k, vec2(x, -.036), vec2(x + .005, .038), .0052, .0034));
    }
    draw(s, cut(t)*step(abs(k.x), .16)*step(sx, 0.));
  } else if (id == 14) {
    vec3 p = arm(q, vec3(.58, 1.34, .1), vec2(.83867, .54464)) - vec3(0., -.82, 0.);
    draw(s, .9*pen(p.y + .285, .8)*step(-.34, p.y));
    draw(s, .8*pen(p.y + .392, .7));
  } else if (id == 23) draw(s, .9*pen(abs(q.y - .475) - .008, .7));
} else if (id == 10) {
  vec3 p = arm(q, vec3(.58, 1.34, .1), vec2(.83867, .54464));
  float a = atan(p.z, p.x), y = abs(p.y + .01) - .013;
  polish(s, .62);
  s.spec = vec3(1., .985, .92);
  s.dark -= .12;
  lay(s, M_GOLD, cut(y));
  draw(s, pen(y, .8));
  float top = length(p.xz);
  lay(s, M_GOLD, cut(abs(top - .085) - .01)*step(.1, p.y));
  draw(s, pen(abs(top - .085) - .01, .7)*step(.1, p.y));
  if (sx < 0.) {
    vec2 k = vec2((a - 1.12)*.19, p.y - .082);
    float b = max(abs(k.x) - .064, abs(k.y) - .042), in_ = cut(b);
    lay(s, M_BRONZE, in_);
    draw(s, pen(b, .9));
    lay(s, M_IVORY, in_*cut(length(vec2(abs(k.x) - .046, abs(k.y) - .024)) - .0095));
    draw(s, in_*pen(length(vec2(abs(k.x) - .046, abs(k.y) - .024)) - .0095, .7));
    s.shine *= 1. - in_;
  }
} else if (id == 37) {
  vec3 p = arm(q, vec3(.58, 1.34, .1), vec2(.83867, .54464)) - vec3(.1, -.82 - .15, .012);
  float r = length(p.yz), st = rose(p.zy, .064);
  polish(s, .5);
  s.dark -= .4;
  draw(s, pen(r - .07, .8));
  lay(s, M_ENAMEL, cut(st));
  draw(s, pen(st, .7));
} else if (id == 27) {
  enamel(s, .55);
  float t = (q.y*.62 - q.z*.78)/.082;
  lay(s, M_GOLD, bars(t, .4));
  draw(s, .55*pen(abs(fract(t) - .5)*.082 - .5*(1. - .4)*.082, .5)*sat(1.6 - grad(t)*3.));
} else if (id == 34) {
  float a = atan(q.x, q.z - .6);
  vec2 k = vec2(vX.x/.062, abs(fract(a/TAU*4.) - .5));
  lay(s, M_GOLD, bars(k.x + k.y*1.2, .36));
  polish(s, .5);
} else if (id == 2) {
  float t = (q.y*.62 + q.z*.78)/.13;
  s.tone = .06;
  lay(s, M_GOLD, bars(t + .13, .15));
  draw(s, .9*bars(t, .1));
  vec2 k = vec2(-q.x, q.y*.68 + q.z*.73 - .21);
  k = vec2(k.x*.985 - k.y*.17, k.y*.985 + k.x*.17)/3.2;
  float back_ = step(.94, q.y*.73 - q.z*.68),
      b = max(abs(k.x) - .056, abs(k.y + .006) - .062);
  lay(s, M_WHITE, cut(b)*back_);
  draw(s, back_*max(pen(b, .9), cut(upward(k))));
} else if (id == 9) {
  float u = vX.z, v = vX.w, e = min(u, 1. - u)*.42;
  dye(s, M_GOLD, bars(v*18. - u*3., .42));
  float rib = min(abs(u - .1 - .02*v), abs(u - .16 - .62*v*v));
  lay(s, M_BRONZE, max(cut(rib - .022), cut(e - .012)));
  s.shine = max(s.shine, cut(abs(fract((u*.42 + v*1.2)*1.2) - .5) - .06)*.7);
  s.spec = vec3(1.);
} else if (id == 31) {
  float t = vX.x/.045;
  s.shine = cut(.955 - nh);
  s.tone = .02;
  draw(s, .7*bars(t, .12)*smoothstep(.62, .4, ax)*sat(1.6 - grad(t)*3.));
} else if (id == 32) {
  vec3 R = reflect(-s.V, s.N), w = q - vec3(0., 2.62, .52);
  vec2 k = vec2(w.x, dot(w, vec3(0., .5, -.86603)))/1.15;
  float r = length(k), st = rose(k, .14);
  draw(s, pen(r - .168, .9));
  draw(s, pen(st, .9));
  dye(s, M_IVORY, cut(st));
  draw(s, .9*cut(abs(r - .04) - .006));
  s.shine = r < .175 ? .8*max(cut(abs(k.x*.8 + k.y*.6 - R.x*.35 + R.z*.2 + .06) - .03),
      cut(abs(k.x*.8 + k.y*.6 - R.x*.35 + R.z*.2 - .005) - .008)) : cut(abs(nh - .9) - .06);
  s.shine *= 1. - cut(st - .004);
  s.spec = vec3(1., .99, .9);
} else if (id == 33) {
  s.shine = .8*cut(abs(nh - .86) - .06);
  s.spec = vec3(.7804, .6039, .5255);
} else if (id == 18) {
  vec2 k = vec2(atan(q.x, q.z)*.4, vX.x);
  draw(s, .7*bars(k.x/.028, .5)*wire(abs(vX.y) - .02, .004));
} else if (id == 19) {
  polish(s, .5);
  vec2 k = vec2(q.x, q.y - .735);
  float r = length(k), st = rose(k, .07);
  draw(s, pen(r - .08, .8));
  draw(s, pen(st, .8));
  dye(s, M_IVORY, cut(st));
} else if (id == 20) {
  float u = vX.z - .5, v = vX.w;
  s.tone = .04;
  lay(s, M_GOLD, cut(.88 - v)*cut(v - .94));
  draw(s, .8*bars(u*7., .1)*cut(v - .88));
  draw(s, bars(u*16., .3)*cut(.94 - v));
  vec2 k = vec2(u*.27, (.52 - v)*.4);
  float st = rose(k, .076);
  lay(s, M_GOLD, cut(st));
  draw(s, pen(st, .8));
} else if (id == 17) {
  vec3 p = (arm(q, vec3(.4, .96, .18), vec2(.86603, .5)) - vec3(0., -.48, 0.))/.56;
  float l = 1.;
  for (int k = -1; k <= 1; k++)
    l = min(l, cap(p.zy, vec2(float(k)*.048 + .008, -.2),
        vec2(float(k)*.056 + .008, -.1), .0065, .003));
  draw(s, cut(l)*step(.03, p.x));
  s.dark -= .1;
} else if (id == 21) {
  vec2 k = vX.zw, gl = k - vec2(.044, -.005);
  float w = max(max(abs(gl.x) - .017 - .1*(gl.y - .02), abs(gl.y - .018) - .018), -9.);
  w = min(w, min(max(abs(gl.x) - .0032, abs(gl.y + .014) - .018),
      max(abs(gl.x) - .013, abs(gl.y + .034) - .0035)));
  draw(s, cut(upward(k + vec2(.014, 0.))));
  draw(s, cut(w));
  float hole = length(k - vec2(0., .085)) - .021;
  dye(s, M_BRONZE, cut(hole));
  draw(s, .8*pen(hole, .6));
  draw(s, .6*pen(max(abs(k.x) - .062, abs(k.y + .02) - .083), .5)*step(k.y, .055));
} else if (id == 22) {
  polish(s, .7);
  vec3 w = (q - vec3(.445, .585, .16))/.062;
  paint(s, vec3(.2275, .1412, .4392), vec3(.1059, .0588, .2706), 1.);
  float st = rose(w.xy, .7);
  paint(s, vec3(1., .949, .7529), vec3(1., .7608, .2902), cut(st));
} else if (id == 36) {
  float t = dot(q - vec3(-.424, 1.8, .4), vec3(.0983, -.1573, .9827));
  lay(s, M_WHITE, cut(.158 - t));
  lay(s, M_DARK, cut(.226 - t));
  lay(s, M_IVORY, cut(t + .206));
  draw(s, .9*pen(abs(t + .188) - .014, .7));
} else if (id == 28) {
  s.dark = s.dark*.45 - .1;
  polish(s, .42);
  s.spec = vec3(1., .985, .86);
  float shut_ = sat(uFace.x), wide_ = sat(-uFace.x), brow = uFace.y, open_ = sat(uFace.z),
      grin = uFace.w, effort = uGaze.z, dizzy = uGaze.w, joy = sat(grin), low = sat(-grin),
      smug = joy*(1. - open_);
  REGION(q.z - .42)
    vec2 e = vec2(ax - .154, q.y - 1.66)/1.2;
    float x2 = max(1. - e.x*e.x/.0106, 0.),
        open = mix(mix(.56, 1.18, wide_), 0., shut_)*(1. - .34*effort) + .06*max(-brow, 0.),
        slant = (brow > 0. ? .34 : .26)*brow;
    float floor_ = -.036*(1. - .75*joy + .12*wide_), line_ = mix(floor_*.8, .022, joy)*x2,
        up = mix(line_, .068*pow(x2, .8), open) + slant*e.x*sat(open*2.)
        - .012*max(brow, 0.)*open, low_ = mix(line_, floor_*x2, sat(open*2.5)),
        crease = max(.094*pow(x2, .62) + .03*wide_ + slant*e.x*.6, up + .012);
    float de = max(max(e.y - up, low_ - e.y), abs(e.x) - .103),
        lid = max(max(e.y - crease, up - e.y), abs(e.x) - .103),
        in_ = cut(de)*step(.004, open);
    lay(s, M_ENAMEL, cut(lid));
    draw(s, pen(lid, .8));
    paint(s, vec3(1., .985, .92), vec3(.902, .7961, .651), in_);
    s.dark = mix(s.dark, -.1, in_);
    s.shine *= 1. - in_;
    vec2 g = vec2((q.x - sx*.154)/1.2, e.y)
        - mix(uGaze.xy*vec2(.04, .02), .034*vec2(cos(uClock*7.*sx), .62*sin(uClock*7.*sx)),
        dizzy);
    float di = length(g) - .04, dp = length(g) - .022;
    paint(s, vec3(.5412, .2902, .0863), vec3(.3608, .1725, .0706), cut(di)*in_);
    paint(s, vec3(.1412, .0627, .1098), vec3(.0941, .0392, .0863), cut(dp)*in_);
    s.line *= 1. - in_;
    draw(s, pen(di, .7)*in_);
    float sp = cut(length(g - vec2(-.013, .014)) - .009)*in_;
    s.shine = max(s.shine, sp);
    float k = min(max(abs(e.y - up) - .0105, abs(e.x) - .106),
        cap(e, vec2(.096, .002 + slant*.09), vec2(.15, .016 + slant*.05), .0115, .005));
    draw(s, cut(k));
    draw(s, pen(de, .9)*step(.004, open));
    float hor = min(cap(e, vec2(-.004, -.052), vec2(-.016, -.128), .01, .004),
        min(cap(e, vec2(.044, -.046), vec2(.094, -.106), .0085, .006),
        abs(length(e - vec2(.105, -.092)) - .016) - .005));
    draw(s, cut(hor));
    vec2 b = vec2(ax, q.y - 1.822 - .036*wide_
        + .014*effort + .01*shut_ - .012*joy - .052*smug*step(0., sx));
    float br = min(cap(b, vec2(.056, -.01 - .046*brow),
        vec2(.165, .024 - .004*brow), .0225, .019),
        cap(b, vec2(.165, .024 - .004*brow), vec2(.284, -.022 + .026*brow), .019, .005));
    lay(s, M_ENAMEL, cut(br));
    draw(s, pen(br, .9));
    draw(s, cut(cap(vec2(ax, q.y), vec2(.026, 1.512), vec2(.056, 1.534), .006, .002))*step(
        .6, q.z));
    float hurt = sat(low*1.3), clench = max(sat(low*1.6 - .2)*(1. - .4*open_),
        .9*sat(effort*1.4 - .4)), gasp = open_*(1. - joy)*(1. - clench);
    vec2 m_ = vec2(q.x, q.y - 1.346)/1.22;
    float hw = .072 + .04*joy + .022*clench - .028*gasp,
        bend_ = 1.6*joy + 5.*smug - 2.6*low - .7*(1. - joy), lift_ = .01*low - .028*smug,
        bow_ = bend_*m_.x*m_.x + lift_, end_ = bend_*hw*hw + lift_,
        mx = sat(1. - m_.x*m_.x/(hw*hw)), deep =
        (.007 + .078*open_ + .02*joy*open_ + .03*clench)*mix(mx, sat(mx*2.6), clench);
    float dm = max(max(m_.y - bow_ - .008*open_*mx, bow_ - deep - m_.y), abs(m_.x) - hw),
        mi = cut(dm);
    paint(s, vec3(.2902, .1098, .102), vec3(.1725, .0588, .0863), mi);
    s.line *= 1. - mi;
    s.shine *= 1. - mi;
    float teeth = cut(max(dm + .004, bow_ - mix(.02*open_, .1, clench) - m_.y))*step(.01,
        open_ + clench);
    paint(s, vec3(1., .985, .92), vec3(.902, .7961, .651), teeth);
    draw(s, .8*teeth*bars(m_.x/.03 + .5, .12));
    draw(s, .9*teeth*sat(clench*2.)*pen(m_.y - bow_ + deep*.5, .6));
    draw(s, pen(dm, 1.1));
    draw(s, .7*cut(cap(m_, vec2(-.03, -.034 - deep + lift_),
        vec2(.03, -.034 - deep + lift_), .003, .003)));
    draw(s, sat(joy*4.)*cut(cap(vec2(abs(m_.x), m_.y),
        vec2(hw - .009, end_ + .016), vec2(hw + .012, end_ - .012), .0055, .003)));
    vec2 bl = vec2(q.x, q.y - 1.955);
    float bd = length(bl) - .034;
    REGION(q.z - .5)
      lay(s, M_ENAMEL, cut(bd));
      draw(s, pen(bd, .9));
      lay(s, M_IVORY, cut(rose(bl, .032)));
  END_REGION
  if (sx < 0.) {
    float cr = min(cap(q.xy, vec2(-.3, 1.5), vec2(-.245, 1.47), .0055, .004),
        min(cap(q.xy, vec2(-.245, 1.47), vec2(-.225, 1.43), .004, .004),
        cap(q.xy, vec2(-.225, 1.43), vec2(-.17, 1.405), .004, .0012)));
    draw(s, cut(cr));
    float rv = min(cap(q.xy, vec2(-.262, 1.505), vec2(-.248, 1.44), .0075, .0075),
        cap(q.xy, vec2(-.205, 1.452), vec2(-.2, 1.385), .0075, .0075));
    lay(s, M_IVORY, cut(rv));
    draw(s, pen(rv, .7));
  }
  END_REGION
} else if (m == M_TEAM) s.dark -= .12;
else if (m == M_GOLD) {
  s.shine = max(s.shine, cut(abs(nh - .88) - .05));
  s.spec = vec3(1., .985, .86);
}
s.line = sat(s.line);
