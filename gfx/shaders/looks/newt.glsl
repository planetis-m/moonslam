// Newt.
// Numbers: 0 uFace, 1 uGaze.
//// head
#define uFace NUMBER(0)
#define uGaze NUMBER(1)
const int M_SKIN = 0;
const int M_MUSTARD = 1;
const int M_WOOL = 2;
const int M_LEAF = 3;
const int M_LEATHER = 4;
const int M_BARK = 5;
const int M_BRASS = 6;
const int M_GILL = 7;
const int M_PAPER = 8;
const int M_GLASS = 9;
const int M_DARK = 10;
const int M_APPLE = 11;
const int M_STONE = 12;
const int M_TEAM = 13;
const int M_DEEP = 14;
const vec4 SPOT[9] = vec4[9](vec4(.12, 1.473, -.03, .062),
    vec4(-.13, 1.4628, -.05, .054), vec4(.28, 1.4521, .02, .046),
    vec4(-.29, 1.4518, .03, .058), vec4(.01, 1.5163, .12, .04),
    vec4(.395, 1.4247, .13, .034), vec4(-.4, 1.4249, .16, .028),
    vec4(.035, 1.5022, .34, .026), vec4(-.045, 1.4761, .42, .02));

float spot(vec3 q) {
  q += .01*sin(q.yzx*34.);
  float d = 9.;
  for (int i = 0; i < 9; i++) d = min(d, length(q - SPOT[i].xyz) - SPOT[i].w);
  return d;
}

const vec4 BACK[12] = vec4[12](vec4(-.1706, .469, -.4361, .0676),
    vec4(.008, .4248, -.5606, .0839), vec4(-.2572, .4009, -.6455, .0748),
    vec4(-.0871, .3759, -.7794, .0642), vec4(-.3163, .3655, -.8708, .0554),
    vec4(-.1183, .3612, -1.0052, .0659), vec4(-.2214, .3719, -1.1384, .0544),
    vec4(-.0047, .3851, -1.223, .0458), vec4(-.0423, .4092, -1.3418, .0357),
    vec4(.1556, .4302, -1.4157, .0412), vec4(.1368, .4785, -1.5216, .0303),
    vec4(.2486, .546, -1.6163, .0201));

float back(vec3 q) {
  q += .01*sin(q.yzx*34.);
  float d = 9.;
  for (int i = 0; i < 12; i++) d = min(d, length(q - BACK[i].xyz) - BACK[i].w);
  return d;
}

void patch_(inout Surf s, float d, int m, float along) {
  float k = cut(d);
  dye(s, m, k);
  s.line *= 1. - k;
  draw(s, pen(d, .8));
  draw(s, .9*thread(d + .014, along, .026, .5));
}

void spotted(inout Surf s, float d) {
  float k = cut(d);
  dye(s, M_MUSTARD, k);
  s.line *= 1. - k;
  draw(s, pen(d, .8));
}

vec3 arm(vec3 q) {
  vec2 p = vec2(abs(q.x) - .285, q.y - .93);
  return vec3(p.x*.7431 + p.y*.6691, p.y*.7431 - p.x*.6691, q.z - 0.);
}

vec3 home(int k, vec3 v) {
  return v.x*uBone(k).xyz + v.y*uBone(k + 1).xyz + v.z*uBone(k + 2).xyz;
}

vec3 away(int k, vec3 v) {
  return vec3(dot(uBone(k).xyz, v), dot(uBone(k + 1).xyz, v), dot(uBone(k + 2).xyz, v));
}

void eye(inout Surf s, vec2 e, float sd) {
  float shut = sat(uFace.x), wide = sat(-uFace.x), eff = uGaze.z, joy = sat(uFace.w)*shut,
      o = e.x*sd;
  ink(s, M_GLASS);
  s.line = 0.;
  s.dark = -.1;
  s.tone = 0.;
  vec2 g = e - vec2(uGaze.x*.34 - sd*.05, uGaze.y*.36 - .04);
  float ri = .6, r = length(g);
  float k = cut(r - ri);
  paint(s, vec3(1., .7098, .1647), vec3(.851, .4706, .1647), k);
  paint(s, vec3(1., .851, .3608), vec3(.9412, .6353, .2353),
      cut(length(g - vec2(.03, -.17)) - .36)*k);
  draw(s, pen(r - ri, 1.));
  float pu = mix(1., .68, wide), p = length(g*vec2(.8, 1.12)) - .33*pu;
  paint(s, vec3(.1373, .0353, .2471), vec3(.0941, .0196, .1882), cut(p));
  s.line *= 1. - cut(p);
  s.shine = max(cut(length(g - vec2(-.17, .19)) - .125),
      cut(length(g - vec2(.19, -.2)) - .055));
  s.spec = vec3(1.);
  if (uGaze.w > 0.) {
    float a = atan(g.y, g.x), x = r*2.9 - a/TAU - uClock*.9;
    ink(s, M_GLASS);
    s.shine = 0.;
    s.line = bars(x, .4, clamp(length(vec2(grad(r)*2.9, grad(r)/max(r, .05)*.16)),
        1e-4, 8.));
  }
  float up = mix(.98 + .3*wide, -.12, shut) - eff*.3*(1. - shut) + joy*.3,
      dn = mix(-1.05 - .2*wide, -.16, shut) + eff*.26*(1. - shut) + joy*.26,
      bow = mix(.2, joy > .2 ? .55 : -.3, shut);
  float a = e.y - (up - bow*e.x*e.x*mix(1., .8, shut)
      + uFace.y*mix(.34, .52, sat(uFace.y))*o*(1. - shut*.5)),
      b = (dn + mix(-.1, bow, shut)*-e.x*e.x) - e.y, lid = max(a, b), in_ = cut(-lid);
  paint(s, uInks(M_SKIN*2), uInks(M_SKIN*2 + 1), in_);
  s.shine *= 1. - in_;
  s.line *= 1. - in_;
  draw(s, pen(lid, 1.5)*step(-.2, -abs(e.x) + 1.));
}

//// detail
vec3 q = vQ;
float ax = abs(q.x), sx = sign(q.x), nh = dot(s.N, normalize(s.L + s.V));
float sg = max(grad(vX.y), s.px*.5);
s.line = fill(vX.y - sg*1.1, sg);
if (id >= 100) {
  s.line = 0.;
  vec3 r = away(78, normalize(q - vec3(.04, 2.1, -.86)));
  s.N = normalize(s.N*.55 + r*.75);
  float t = vX.z, v = vX.w, side = step(0., v), g = grad(v);
  s.dark = s.dark*.5 - .1;
  s.tone = -.35;
  s.lit = mix(s.lit, s.lit*vec3(.8, .9, .82), side);
  s.shade = mix(s.shade, s.shade*vec3(.8, .86, .92), side);
  draw(s, stroke(v, g, 1.1*(1. - t*.7)));
  draw(s, .9*fill(1. - abs(v) - .02, g));
  draw(s, .55*bars((t - abs(v)*.16)*7., .16)*sat(1.6 - grad(t*7.)*3.));
} else if (id == 1) {
  s.dark = s.dark*.45 - .06;
  s.tone = -.25;
  spotted(s, max(spot(q), 1.36 - q.y));
  s.shine = cut(.962 - nh + .02*sin(q.x*23. + q.z*17.));
  shadeShine = 0.;
  float t = atan(q.x/.445, (q.z - .26)/.46)/1.28, up_ = sat(uFace.w), dn_ = sat(-uFace.w),
      clench = sat(max(uGaze.z, dn_)), open = max(uFace.z, .2*clench),
      oh = sat(uFace.z*1.6)*(1. - up_)*(1. - dn_);
  float rise = .095 + .04*up_ - .165*dn_ - .22*oh,
      wide = mix(mix(1., .66, uFace.z*(1. - .75*up_)), .27, oh), at_ = abs(t),
      tt = min(t*t, 1.), line = 1.168 + rise*tt + .03*smoothstep(.7, 1., at_)*(1. - 2.*dn_);
  float T = t/wide, bell = max(0., 1. - T*T),
      top = line + (.03 + .11*oh)*open*pow(bell, mix(1., .5, oh)),
      low = max(line - (.165 + .09*oh)*open*pow(bell, mix(.6, .5, oh)), 1.012),
      dm = max(q.y - top, low - q.y), in_ = cut(dm)*step(abs(T), 1.)*step(.001, open);
  float throat = q.y - (at_ < 1. ? min(line, mix(low, line, step(1., abs(T))))
      : line - (at_ - 1.)*.36);
  dye(s, M_MUSTARD, cut(throat));
  s.shine *= 1. - cut(throat);
  s.line *= 1. - cut(throat);
  draw(s, max(pen(throat, .8), cut(abs(throat)
      - .0095*sqrt(max(0., 1.08 - at_*at_)))*step(at_, 1.03)));
  s.line *= 1. - in_;
  if (open > .001) {
    paint(s, vec3(.2275, .0667, .3137), vec3(.149, .0392, .2353), in_);
    s.dark *= 1. - in_;
    s.shine *= 1. - in_;
    float tongue = cut(max(length(vec2(t*.56 - .03, q.y - low + .02)/vec2(1., .62))
        - .13*open - .03, dm + .006))*step(clench, .5);
    dye(s, M_GILL, tongue*in_);
    float teeth = cut(max(dm + .004, mix(top - .034 - q.y,
        -1., smoothstep(.35, .7, clench))))*in_*step(.15, max(up_*open*2., clench));
    paint(s, vec3(1., .9804, .9412), vec3(.8471, .7843, .949), teeth);
    draw(s, teeth*max(pen(abs(fract(t*7.5) - .5)/7.5*.56, .55),
        smoothstep(.35, .7, clench)*pen(q.y - mix(low, top, .5), .8)));
    draw(s, pen(dm, 1.3)*step(abs(T), .995));
  }
  REGION(q.z - .3)
    draw(s, cut(cap(vec2(ax, q.y), vec2(.05, 1.272), vec2(.068, 1.284), .009, .005))*step(
        .55, q.z));
  END_REGION
  vec3 e = q - vec3(sx*.235, 1.5, .27);
  float bx = e.x*sx, by = e.y*.8 - e.z*.6 - .036
      - .034*sat(-uFace.y) - .036*sat(-uFace.x) - (sx > 0. ? .016 : 0.)*(1. - abs(uFace.y))
      - .046*sat(uFace.y);
  float br = cap(vec2(bx, by), vec2(-.092, -.058*uFace.y),
      vec2(.14, .07*uFace.y - .03), .044, .01)
      + .013*(abs(fract((bx - by*.55)*21.) - .5)*2. - .7)*smoothstep(-.03, .02,
      by + .058*uFace.y*sat(.4 - bx*4.)), front = step(0., e.z), bi = cut(br)*front;
  dye(s, M_WOOL, bi);
  s.line *= 1. - bi;
  s.shine *= 1. - bi;
  draw(s, pen(br, mix(1.2, .3, sat(grad(bx)*110. - .5)))*front);
  draw(s, .6*bi*bars((bx + by*.7)/.022, .2)*sat(1.6 - grad(bx/.022)*3.));
} else if (id == 34 || id == 35) {
  float sd = id == 34 ? 1. : -1.;
  vec2 g = vX.zw;
  int k = 150;
  vec3 N0 = vec3(.1355*sd, .5, .8554), X0 = vec3(.9877, 0., -.1564*sd), Y0 = cross(N0, X0),
      v = home(k, s.V);
  vec2 vt = clamp(vec2(dot(v, X0), dot(v, Y0))/max(dot(v, N0), .35), -1.6, 1.6);
  s.N = away(k, N0);
  eye(s, (g - vt*.22)*1.02, sd);
  float see = max(.8, sat(max(max(uGaze.y*2.6, abs(uFace.x)*2.2),
      max(uGaze.z*1.6, uGaze.w*3.))));
  vec2 n = vec2(-.42, .907);
  float a = dot(g, n) - .16*dot(vt, n) + .06*dot(vt, vec2(n.y, -n.x)),
      c_ = mix(-.34, .72, see), gl = max(cut(c_ - a),
      cut(abs(a - c_ + .19) - .055)*(1. - see*.5));
  paint(s, vec3(1., .9843, .9098), vec3(1., .9333, .7686), gl);
  s.dark = mix(s.dark, -.4, gl);
  s.line *= 1. - gl;
  s.shine *= 1. - gl;
  draw(s, .8*pen(a - c_, .6)*(1. - see));
} else if (id == 33) {
  s.line = 0.;
  s.shine = cut(abs(nh - .9) - .05);
  s.tone = .05;
} else if (id == 3) {
  s.tone = -.05;
} else if (id == 6) {
  s.dark = s.dark*.5;
  spotted(s, back(q));
  s.shine = cut(.972 - nh + .015*sin(q.z*40.));
  shadeShine = 0.;
} else if (id == 7) {
  s.line = 0.;
  s.tone = -.1;
  float x = vX.w*21.;
  draw(s, .8*bars(x, .1)*step(vX.z, .86)*sat(1.7 - grad(x)*3.));
  s.shine = cut(.965 - nh);
  shadeShine = 0.;
} else if (id == 4) {
  vec3 p = arm(q);
  s.dark *= .5;
  float d = min(length(p - vec3(.052, -.615, .034)) - .024,
      length(p - vec3(.052, -.65, -.03)) - .017);
  spotted(s, d);
  s.shine = cut(.955 - nh);
  shadeShine = 0.;
} else if (id == 5) {
  s.dark *= .5;
  vec2 p = vec2(ax - .192, q.z);
  spotted(s, min(length(vec3(p.x - .03, q.y - .105, p.y - .115)) - .034,
      length(vec3(p.x + .04, q.y - .11, p.y - .055)) - .024));
  s.shine = cut(.965 - nh)*step(q.y, .2);
  shadeShine = 0.;
} else if (id == 8) {
  float t = vX.z, v = vX.w, g = grad(v);
  s.line = 0.;
  s.tone = -.3;
  s.dark = s.dark*.3 - .1;
  s.lit = mix(s.lit, s.lit*vec3(.9, .86, .98), step(v*sx, 0.));
  draw(s, stroke(v, g, 1.2*(1. - t*.8))*step(t, .9));
  draw(s, .6*bars((t - abs(v)*.1)*8., .12)*step(.12, abs(v))*sat(1.6 - grad(t*8.)*3.));
} else if (id == 10) {
  float a = atan(q.x, q.z), hem = q.y - .372,
      g = mix(.226, .088, smoothstep(.56, .85, q.y)) + .075*smoothstep(.86, 1.02, q.y),
      ed = ax - g - .024;
  draw(s, pen(hem, .7));
  draw(s, .75*thread(hem - .016, a*.33, .034, .55));
  REGION(q.z - .05)
    draw(s, pen(ed, .7)*step(q.y, .66));
    draw(s, .75*thread(ed - .013, q.y, .034, .55)*step(q.y, .66));
    vec2 b = vec2(q.x + .055 + g, q.y - .624);
    draw(s, cut(min(min(seg(b, vec2(-.011, -.011), vec2(.011, .011)),
        seg(b, vec2(-.011, .011), vec2(.011, -.011))),
        min(seg(b, vec2(0., 0.), vec2(.022, -.045)),
        seg(b, vec2(0., 0.), vec2(-.012, -.055)))) - .0035));
  END_REGION
} else if (id == 11) {
  vec3 p = arm(q);
  vec3 e = p - vec3(.02, -.27, -.105);
  REGION(-p.z)
    patch_(s, length(e*vec3(1., .82, 1.)) - .078, M_LEATHER, atan(e.x, e.y)*.075);
  END_REGION
  s.line *= step(-.42, p.y);
  float hole = p.y - -.507;
  if (hole < 0.) {
    ink(s, M_DARK);
    s.line = 0.;
  }
} else if (id == 12) {
  float e = abs(vX.w) - .04;
  draw(s, .8*thread(e, vX.z, .032, .55));
  if (q.x < 0.) {
    vec3 p = arm(q);
    float a = atan(p.x, p.z) - 1., y = p.y - -.495,
        ch = (vn(vec2(a*2.2, y*52.)) - .5)*.9 + a*a*.75 + y*y*500. - .42;
    ch = cut(ch);
    paint(s, vec3(1., .9922, .9569), vec3(.8941, .8392, .9333), ch);
    s.line *= 1. - ch;
  }
} else if (id == 19) {
  float e = .083 - abs(vX.z - .5)*.166, d = min(e, (1. - vX.w)*.15) - .013;
  draw(s, .8*thread(d, e < (1. - vX.w)*.15 ? vX.w*.15 : vX.z*.166, .028, .5));
  draw(s, .8*pen(vX.w*.15 - .03, .7));
} else if (id == 13) {
  draw(s, .7*pen(vX.z - .86, .7)*step(vX.w, .6));
  s.tone = .04;
} else if (id == 14) {
  s.line = 0.;
  s.tone = .03;
  float v = vX.w, hem = ((.115 + .085*smoothstep(0., .5, v))*(1.
      - pow(max(0., v - .42)/.58, 1.9)) - abs(vX.z))*mix(1., .8, v) - .024;
  dye(s, M_WOOL, cut(hem));
  draw(s, pen(hem, .9));
  draw(s, .65*pen(vX.z, .6)*cut(-hem)*step(v, .22));
  draw(s, .7*thread(hem - .016, v*1.1, .036, .5));
  if (m == M_TEAM) {
    vec2 p = vec2(-vX.z, .6 - v*1.1)/1.22;
    float d = 9.;
    if (q.x > 0.) {
      d = min(d, seg(p, vec2(0., .03), vec2(0., .21)));
      d = min(d, seg(p, vec2(-.05, .155), vec2(0., .21)));
      d = min(d, seg(p, vec2(.05, .155), vec2(0., .21)));
      d = min(d, seg(p, vec2(.004, -.05), vec2(.02, -.018)));
      d = min(d, abs(length((p - vec2(0., -.098))/vec2(1., .94)) - .052));
    } else {
      d = min(d, seg(p, vec2(-.105, -.065), vec2(-.105, .065)));
      d = min(d, seg(p, vec2(-.105, .065), vec2(-.045, .065)));
      d = min(d, seg(p, vec2(-.105, .004), vec2(-.057, .004)));
      d = min(d, seg(p, vec2(-.022, .022), vec2(.03, .022)));
      d = min(d, seg(p, vec2(-.022, -.022), vec2(.03, -.022)));
      d = min(d, seg(p, vec2(.056, .036), vec2(.07, .062)));
      d = min(d, seg(p, vec2(.07, .062), vec2(.096, .062)));
      d = min(d, seg(p, vec2(.096, .062), vec2(.108, .038)));
      d = min(d, seg(p, vec2(.108, .038), vec2(.083, .004)));
      d = min(d, seg(p, vec2(.083, .004), vec2(.083, -.024)));
      d = min(d, seg(p, vec2(.083, -.058), vec2(.084, -.058)));
      float w = p.y - .135 - p.x*.22;
      float smear = max(vn(vec2(p.x*7. + 3., w*64.)) - .6 + 60.*w*w, abs(p.x) - .125);
      paint(s, vec3(1., .9922, .9569), vec3(.851, .8314, .9725), cut(smear)*cut(-hem)*.9);
      s.line *= 1. - cut(smear);
    }
    float k = cut(d - .0085 - .004*(vn(p*90.) - .5))*cut(-hem);
    paint(s, vec3(1., .9922, .9569), vec3(.8941, .8706, .9843), k);
    s.line *= 1. - k;
  }
} else if (id == 20) {
  float a = atan(q.x, q.z + .45), mid = q.y - .8 - .012*cos(a*2.),
      po = length((q - vec3(sx*.285, .79, -.41))/vec3(1., 1.35, 1.2)) - .098;
  s.shine = cut(.968 - nh);
  s.tone = .05;
  draw(s, .8*pen(mid, .8)*step(0., po));
  draw(s, .8*thread(mid - .016, a*.28, .036, .55)*step(0., po));
  draw(s, .8*thread(po + .012, atan(q.z + .41, q.y - .79)*.1, .032, .55));
} else if (id == 17) {
  s.tone = .04;
  s.shine = cut(.965 - nh);
  float w = bars(vX.z/.062, .16);
  draw(s, .8*w);
} else if (id == 18) {
  s.dark += .35;
  s.lit = mix(s.lit, s.shade, .5);
} else if (id == 21) {
  float v = vX.w, e = min(1. - abs(vX.z*2. - 1.), (1. - v)*2.2) - .1;
  draw(s, .85*thread(e, v*.6 + abs(vX.z - .5)*.4, .036, .6));
  s.shine = cut(.972 - nh);
  s.tone = .02;
  vec2 p = vec2(-q.x, (q.y - .905)*1.03);
  float globe = length(p) - .082, a = .42;
  vec2 r = mat2(cos(a), sin(a), -sin(a), cos(a))*p;
  float rg = abs(length(r*vec2(1., 3.1)) - .132)/1.6 - .012;
  bool front = r.y < 0.;
  REGION(.17 - length(p))
    float k = cut(globe);
    dye(s, M_MUSTARD, k);
    s.line *= 1. - k;
    s.shine *= 1. - k;
    draw(s, pen(globe, .9));
    draw(s, .7*k*pen(abs(p.y - p.x*.45 + .024) - .014, .6));
    float kr = cut(rg)*(front ? 1. : 1. - k);
    dye(s, M_PAPER, kr);
    s.line *= 1. - kr;
    s.shine *= 1. - kr;
    draw(s, pen(rg, .7)*(front ? 1. : 1. - k));
  END_REGION
} else if (id == 22) draw(s, .7*thread((abs(vX.z*2. - 1.) - .62)*.036, vX.w*1.3, .035, .5));
else if (id == 28) {
  s.tone = -.1;
  s.dark -= .12;
  s.lit *= 1.12;
  s.shade = mix(s.shade, s.lit, .35);
} else if (id == 24) {
  float y = vX.w;
  s.tone = -.05;
  if (y > .486) {
    dye(s, M_DARK, 1.);
    s.dark = .2;
  } else {
    float t = abs(y - .3) - .011;
    dye(s, M_LEATHER, cut(t));
    draw(s, pen(t, .8));
  }
} else if (id == 25 || id == 26) {
  s.shine = cut(abs(nh - .88) - .045) + cut(.99 - nh);
  s.tone = .03;
} else if (id == 27) {
  s.tone = .16;
  s.dark += .1;
  draw(s, .8*fill(abs(vn3(q*vec3(26., 6., 26.)) - .5) - .035,
      grad(vn3(q*vec3(26., 6., 26.)))));
} else if (id == 29) {
  s.lit = vec3(.0824, .3216, .2471);
  s.shade = vec3(.0549, .2196, .2118);
  s.tone = -.4;
  s.dark = -.1;
} else if (id == 30 || id == 31) {
  s.line = 0.;
  s.tone = -.2;
  s.dark *= .4;
  s.shine = max(cut(.955 - nh), cut(abs(nh - .87) - .014)*step(0., s.N.y));
  shadeShine = .6;
  if (id == 31) {
    float d = .157 - length(q - vec3(-.3631, 2.1628, -1.175));
    float k = cut(-d);
    if (q.y < 2.2651) {
      dye(s, M_PAPER, k);
      s.line *= 1. - k;
      draw(s, pen(d, 1.));
      s.shine *= 1. - k;
    }
  }
} else if (id == 38) {
  s.line = 0.;
  vec3 a = q - vec3(-.82, .86, .22);
  float y = dot(a, normalize(vec3(.35, 1., .25)));
  dye(s, M_BRASS, cut(abs(y - .05) - .008));
  s.shine = cut(.955 - nh);
} else if (id == 39) {
  s.line = 0.;
  s.shine = cut(.93 - nh);
  s.lit = vec3(.851, .5412, .1804);
  s.shade = vec3(.5412, .2627, .1333);
} else if (id == 40) {
  s.line = 0.;
  vec3 a = q - vec3(.62, 1.86, -.62);
  float y = dot(a, normalize(vec3(-.5, 1., .3))),
      b = abs(y) - .052 - .008*sin(atan(a.x, a.z)*5.);
  dye(s, M_PAPER, cut(b));
  draw(s, pen(b, .8));
  if (y > .088) ink(s, M_BARK);
} else if (id == 36) {
  float z = dot(q - vec3(-.415, 1.5, .34), vec3(.1173, -.5864, .8015)), l = .5116;
  s.line = 0.;
  dye(s, M_PAPER, cut(.006*sin(vX.z*6.) - z));
  dye(s, M_DARK, cut(.052 - z));
  dye(s, M_BRASS, cut(z + l - .075));
  dye(s, M_GILL, cut(z + l - .045));
  draw(s, pen(z + l - .075, .7));
  draw(s, pen(z + l - .045, .7));
  draw(s, .5*bars(vX.z*.95493, .12)*step(z, 0.)*step(.075 - l, z));
} else if (id == 37) {
  s.shine = cut(.965 - nh);
  float r = abs(dot(q - vec3(.82, .84, .24), normalize(vec3(.35, 1., -.3)))) - .009;
  dye(s, M_PAPER, cut(r));
  draw(s, pen(r, .6));
}
s.line = sat(s.line);
