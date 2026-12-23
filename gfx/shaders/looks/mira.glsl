// Mira.
// Numbers: 0 uFace, 1 uGaze, 2 uTwin.
//// head
#define uFace NUMBER(0)
#define uGaze NUMBER(1)
#define uTwin NUMBER(2).x

#include "glass.glsl"

mat2 turn(float a) {
  float c = cos(a), s = sin(a);
  return mat2(c, s, -s, c);
}

float zig(vec2 p, vec2 a, vec2 b, vec2 c, vec2 d) {
  return min(seg(p, a, b), min(seg(p, b, c), seg(p, c, d)));
}

void gold(inout Surf s, float d) {
  float g = min(grad(d), length(fwidth(vQ))), k = fill(d - g*.55, g);
  paint(s, uInks(M_GOLD*2), mix(uInks(M_GOLD*2 + 1), uInks(M_GOLD*2), .45), k);
  s.dark = mix(s.dark, -.5, k);
  s.tone = mix(s.tone, -.5, k);
  draw(s, .75*stroke(d - g*1.3, g, .35));
}

vec3 armOf(vec3 q) {
  const vec2 c = vec2(.64279, .76604);
  vec2 p = vec2(abs(q.x) - .18, q.y - 1.5);
  return vec3(p.x*c.x + p.y*c.y, p.y*c.x - p.x*c.y, q.z);
}

const vec3 HUB = vec3(0., 1.49, -.18);
const vec2 LEAN = vec2(0., 1.), CUP = vec2(.99452, .10453);
const float LONG[4] = float[4](1.3, 1.25, 1.14, 1.);

mat3 shardOf(float no) {
  float a = (no - 4.)*.48869, S = sin(a), C = cos(a);
  vec3 x = vec3(C, -S*LEAN.x, S*LEAN.y), y =
      vec3(S*CUP.x, C*CUP.x*LEAN.x + CUP.y*LEAN.y, CUP.y*LEAN.x - C*CUP.x*LEAN.y);
  return mat3(x, y, cross(x, y));
}

void wheel(inout Surf s, float no) {
  mat3 S = shardOf(no);
  vec3 l = (vQ - HUB)*S;
  float long_ = LONG[int(abs(no - 4.) + .5)];
  if (abs(no - (uTwin > .5 ? 2. : 6.)) < .5) {
    vec2 p = vec2(uTwin > .5 ? -l.x : l.x, l.y);
    gold(s, min(zig(p, vec2(-.19, .54), vec2(-.06, .63), vec2(.02, .59), vec2(.19, .72)),
        seg(p, vec2(-.06, .63), vec2(-.02, .79))) - .004);
  }
  vec4 o = star(now(vec3(1., 0., 0.), S, s.N));
  if (abs(no - 1. - floor(o.y*7.)) < .5)
    glint(s, now(S*(vec3((o.w - .5)*.14, long_*mix(.42, .85, o.z), .06) - l), S, s.N), o.x,
        .3);
}

//// detail
vec3 q = vQ;
if (uTwin > .5) q.x = -q.x;
if (id >= 3 && id <= 7) {
  const vec3 H = vec3(0., 1.71, 0.);
  q = H + (q - H)/1.32;
}
float ax = abs(q.x), sx = sign(q.x), nh = dot(s.N, normalize(s.L + s.V));
if (id == 1) {
  mirror(s);
  if (vX.x > 1.) wheel(s, floor(vX.x));
} else if (id == 2) crest(s);
else if (id == 26) {
  s.line = 0.;
  dye(s, M_SKY, 1.);
  dye(s, M_HIGH, step(.62, vX.x));
  dye(s, M_GROUND, step(.88, vX.x));
  polish(s);
} else if (id == 3) {
  float dark_ = cut(-q.x), y = q.y - 1.878;
  s.line = 0.;
  vec3 side = normalize(vec3(s.V.z, 0., -s.V.x));
  float x = 2.*s.N.y - s.V.y - .1*ax/.14, g = grad(x), sky = fill(-.3 - x, g),
      rim_ = fill(abs(x + .335) - .02, g), t = dot(s.N, side), gt = grad(t);
  float lamp = max(fill(abs(t + .6) - .105, gt),
      max(fill(abs(t + .435) - .018, gt), fill(abs(t - .7) - .05, gt)))*sky,
      top_ = fill(.62 - x, g);
  vec3 a = mix(uInks(M_HIGH*2), uInks(0), .56), b = mix(uInks(M_HIGH*2 + 1), uInks(1), .56);
  paint(s, uInks(M_HIGH*2), uInks(M_HIGH*2 + 1), 1.);
  paint(s, a, b, sky);
  dye(s, M_SKY, max(max(lamp, rim_), top_));
  a = uInks(M_NIGHT*2);
  b = uInks(M_NIGHT*2 + 1);
  paint(s, a, b*1.2, dark_);
  paint(s, a*1.5, a, dark_*sky);
  paint(s, mix(a, uInks(M_HIGH*2), .42), mix(a, uInks(M_HIGH*2 + 1), .42),
      max(max(lamp, top_), rim_*.6)*dark_);
  polish(s);
  float lids = uFace.x, brow = uFace.y, open_ = sat(uFace.z),
      joy = smoothstep(.55, .95, uFace.w), rage = sat(brow)*(1. - joy), effort = uGaze.z,
      r = .043*(1. + .12*sat(-lids)), full = r*2.06;
  vec2 e = turn(-.1 - .46*brow - uGaze.x*sx*.45
      + uGaze.w*(uClock*6. + (sx > 0. ? 0. : 1.6)))*(vec2(ax - .066, y - .006)
      - vec2(uGaze.x*sx*.012, uGaze.y*.014));
  float th = lids < 0. ? mix(.029, full, -lids) : mix(.029, .0055, lids);
  th = max(th, r*1.02*rage*(1. - .5*sat(lids)))*(1. - .15*effort);
  float above = mix(th, full, joy), below =
      mix(full - th*.3*sat(effort + .6*sat(-uFace.w))*(1. - sat(lids)*.7), th, joy),
      Ra = r*mix(1.12, 5., rage), Rb = r*mix(2.6, 1.12, joy);
  float eye = max(length(e) - r, max(Ra - length(e - vec2(0., above + Ra - r)),
      Rb - length(e + vec2(0., below + Rb - r)))), in_ = cut(eye);
  paint(s, mix(b, uInks(0), dark_), mix(b, uInks(1), dark_), in_);
  float mid = ax - .0028;
  if (open_ > .004) {
    float hh = .034 + .042*open_, v = (y + .1)/hh,
        slit = max(ax - .036*open_*(1. - v*v), abs(y + .1) - hh);
    dye(s, M_NIGHT, cut(slit));
    mid = slit < -.004*sat(open_*8.) ? 1. : min(mid,
        abs(slit + .002) - .0035*sat(open_*8.));
  }
  vec2 p = vec2(ax, y);
  float far_ = effort*.14;
  if (far_ > .004) {
    float c = q.x > 0. ? min(min(zig(p, vec2(0., .078),
        vec2(.024, .092), vec2(.041, .084), vec2(.088, .112)),
        seg(p, vec2(.041, .084), vec2(.07, .072))),
        zig(p, vec2(0., -.04), vec2(.022, -.054), vec2(.046, -.046), vec2(.1, -.078)))
        : min(min(zig(p, vec2(0., .118), vec2(.028, .132),
        vec2(.047, .12), vec2(.095, .135)), zig(p,
        vec2(0., -.022), vec2(.03, -.05), vec2(.052, -.044), vec2(.118, -.06))),
        seg(p, vec2(.03, -.05), vec2(.044, -.082)));
    mid = min(mid, max(c - .003*(1. - .75*ax/.13), ax - far_));
  }
  if (q.x > 0.)
    mid = min(mid, min(zig(p, vec2(.15, .092),
        vec2(.112, .1), vec2(.096, .078), vec2(.07, .09)),
        seg(p, vec2(.096, .078), vec2(.088, .06))) - .0013);
  gold(s, mid);
  draw(s, .9*pen(eye, .6));
} else if (id == 5) {
  float rod = floor(vX.x/(.19*TAU)*16.);
  paint(s, vec3(1., .8, 1.), uInks(M_HAIR*2)*.86, step(.7, h1(vec2(rod, 3.))));
  s.tone = -.2;
  s.line = 0.;
  draw(s, cut(.93 - abs(vX.z))*sat(1.7 - grad(vX.z)*2.2));
  s.shine = cut(abs(vX.z + .25) - .15)*step(.3, nh);
} else if (id == 6) {
  float a = vX.z/TAU*3. - vX.w*9.;
  draw(s, cut(abs(fract(a) - .5) - .06));
  s.shine = cut(abs(fract(a + .3) - .5) - .07)*step(.45, nh);
  s.tone = -.1;
} else if (id == 7) {
  s.shine = cut(abs(vX.w + .2) - .12)*step(.3, nh);
} else if (id == 22) {
  vec3 d = q - HUB;
  vec2 p = vec2(d.x, d.y*LEAN.x - d.z*LEAN.y);
  float r = length(p);
  s.shine = max(s.shine, cut(.93 - nh));
  draw(s, pen(abs(r - .066) - .003, .4));
  float n = seg(vec2(uTwin > .5 ? abs(p.x) - .009 : p.x, p.y),
      vec2(0., -.017), vec2(0., .017)) - .0035;
  draw(s, cut(n));
} else if (id == 21 || id == 20 || id == 23) {
  s.shine = max(s.shine, cut(.93 - nh));
  s.tone = .04;
} else if (id == 24 || id == 25) {
  float d = .5 - abs(vX.z - .5);
  s.line = 0.;
  s.shine = cut(.978 - nh)*step(.1, d)*.9;
  s.tone = .1;
  draw(s, .8*pen(d - .1, .5));
} else if (id == 12) {
  s.tone = .06;
  draw(s, .7*pen(vX.w - .93, .5));
} else if (id == 10 || id == 18 || id == 11 || id == 15) {
  s.tone = .05;
  s.shine = cut(.955 - nh);
  if (id == 15) {
    draw(s, pen(q.y - .04, .5));
    float t = bars(q.y/.0075, .5)*step(q.y, .036);
    dye(s, M_GOLD, t*step(0., q.z - .012));
  }
} else {
  s.shine = cut(.955 - nh);
  s.tone = -.12;
  s.dark -= .06;
  if (id == 9)
    gold(s, (q.z > 0. ? min(zig(q.xy, vec2(.02, 1.545),
        vec2(.048, 1.51), vec2(.04, 1.488), vec2(.078, 1.44)),
        seg(q.xy, vec2(.048, 1.51), vec2(.105, 1.5)))
        : zig(q.xy, vec2(-.03, 1.54), vec2(-.055, 1.5), vec2(-.045, 1.475),
        vec2(-.09, 1.43))) - .0012);
  else if (id == 16 && q.x > 0.) {
    vec3 a = armOf(q);
    vec2 p = vec2(atan(a.z, a.x)*.034, a.y);
    gold(s, min(zig(p, vec2(.015, -.03), vec2(-.012, -.085),
        vec2(.01, -.12), vec2(-.02, -.2)), min(
        zig(p, vec2(-.012, -.085), vec2(-.045, -.1), vec2(-.055, -.13), vec2(-.085, -.15)),
        seg(p, vec2(.01, -.12), vec2(.042, -.142)))) - .0014);
  }
  else if (id == 17 && q.x < 0.) {
    vec3 a = armOf(q);
    vec2 p = vec2(atan(a.z, a.x)*.026, a.y);
    gold(s, min(zig(p, vec2(-.02, -.33), vec2(.008, -.375),
        vec2(-.008, -.405), vec2(.018, -.47)), seg(p, vec2(.008, -.375), vec2(.045, -.39)))
        - .0012);
  }
  else if (id == 13 && q.x < 0.) {
    vec2 p = vec2(atan(q.x + .085, q.z)*.055, q.y);
    gold(s, min(zig(p, vec2(-.05, .99), vec2(-.012, .9), vec2(-.03, .86), vec2(.012, .74)),
        min(seg(p, vec2(-.012, .9), vec2(.045, .87)),
        seg(p, vec2(-.03, .86), vec2(-.07, .82)))) - .0015);
  }
  else if (id == 14) {
    float a = atan(q.x - sx*.085, q.z + .008)/TAU, y = q.y - .21;
    if (y < .2) {
      float d = min(abs(fract(a + (y - .055)*4.6 + .5) - .5),
          abs(fract(a - (y - .055)*4.6 + .5) - .5))*.15 - .0085;
      d = min(max(d, y - .15), abs(y - .156) - .009);
      s.shine *= 1. - cut(d);
      dye(s, M_TEAM, cut(d));
      draw(s, pen(d, .5));
    }
    if (q.x > 0.) {
      vec2 p = vec2(atan(q.x - .085, q.z)*.045, q.y);
      gold(s, zig(p, vec2(.03, .6), vec2(.002, .555), vec2(.018, .53), vec2(-.012, .455))
          - .0013);
    }
  }
}
paler(s);
s.line = sat(s.line);
