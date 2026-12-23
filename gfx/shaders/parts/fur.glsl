// Digby's fur, face and arms, and the parts that fly off.

#define uFace NUMBER(0)
#define uGaze NUMBER(1)
#define uWork NUMBER(2)
const int M_FUR = 0;
const int M_PALE = 1;
const int M_SKIN = 2;
const int M_PAINT = 3;
const int M_TEAM = 4;
const int M_CREAM = 5;
const int M_STEEL = 6;
const int M_BRASS = 7;
const int M_LEATHER = 8;
const int M_CANVAS = 9;
const int M_BOOT = 10;
const int M_WELLY = 11;
const int M_RUBBER = 12;
const int M_IRON = 13;
const int M_CLAW = 14;
const int M_LENS = 15;
const int M_LAMP = 16;
const int M_BIRD = 17;

const mat4 TO_HELMET = mat4(.99863, -.04977,
    -.01617, 0., .05234, .94975, .30859, 0., 0., -.30902, .95106, 0., -.11064, -1.80514,
    -.53395, 1.);
const vec3 EYE = vec3(.19, 1.71, .478), LAMP = vec3(0., .17, .435),
    STAR = vec3(0., 1.475, .905);
const vec3 EYE_X = vec3(.98586, 0., -.1676), EYE_Y = vec3(-.05606, .94241, -.32974);
const vec3 LAMP_X = vec3(1., 0., 0.), LAMP_Y = vec3(0., .92198, -.38723);
const vec3 STAR_X = vec3(1., 0., 0.), STAR_Y = vec3(0., .95783, -.28735);

vec3 armL(vec3 q) {
  vec2 p = vec2(q.x*1. - .555, q.y - 1.05);
  return vec3(p.x*.71934 + p.y*.69466, p.y*.71934 - p.x*.69466, q.z - -.02);
}

vec3 armR(vec3 q) {
  vec2 p = vec2(q.x*-1. - .555, q.y - 1.05);
  return vec3(p.x*.40674 + p.y*.91355, p.y*.40674 - p.x*.91355, q.z - -.02);
}

void mark(inout Surf s, float k) {
  if (k > s.line) {
    s.line = k;
    s.soft = 1.;
  }
}

void patch_(inout Surf s, float d, int m, float along) {
  float k = cut(d);
  dye(s, m, k);
  s.line *= 1. - k;
  draw(s, pen(d, .8));
  draw(s, .9*thread(d + .014, along, .026, .5));
}

float hairs(vec2 p, vec2 cell, float many, float g) {
  vec2 q = p/cell;
  float r = floor(q.y), k = 0.;
  for (int i = 0; i < 2; i++) {
    float y = r - float(i), x = q.x + h1(vec2(y, 17.)), a = floor(x);
    vec4 d = h4(vec2(a, y*3. + 1.));
    if (d.w > many) continue;
    float t = (q.y - y - d.y*.5)/(.8 + .6*d.z);
    if (t <= 0. || t >= 1.) continue;
    float w = x - a - .5 - (d.x - .5)*.4 + (d.x - .5)*.5*t*t;
    k = max(k, fill((abs(w) - .26*sqrt(t)*(1. - t))*cell.x, g));
  }
  return k*sat(1.7 - g/cell.x*5.);
}

void fur(inout Surf s, float along, float len, float size) {
  vec2 p = vec2(vX.x, along);
  float g = max(grad(along), s.dh), inv = exp2(
      -floor(log2(max(s.dh, 1e-6)*uPrint.x*64.)))*32., near_ = sat(1.6 - g*230.);
  float mine = floor(s.h*inv*2. + .5)*.5/inv,
      t = fract(along/len + h1(vec2(floor(mine*4096. + .5), 9.))),
      w = smoothstep(0., .2, t)*smoothstep(1., .42, t);
  s.tone += mix(-.34, .15, w);
  s.dark += mix(-.38, .24, w) + .16*(vn(p*vec2(11., 4.)) - .5);
  float v = along/size + abs(fract(p.x/size + .4*vn(p*3.)) - .5)*2.2,
      z = abs(fract(v) - .5)*2. - .5;
  s.N = normalize(s.N + s.L*z*.24);
  mark(s, hairs(p, vec2(.085, .14), .34, g)*mix(.6, 0., near_));
}

float spade(vec2 p) {
  float x = abs(p.x);
  return min(max(max(dot(vec2(x, p.y - 1.), vec2(.8, .6)), -.24 - p.y), x - .9),
      min(length(vec2(x - .43, p.y + .22)) - .43,
      max(x - .1 - .16*sat(-p.y*1.4 - .3), max(p.y, -.92 - p.y))));
}

float arrow(vec2 p) {
  float x = abs(p.x);
  return min(max(x - .15, abs(p.y + .25) - .55),
      max(dot(vec2(x, p.y - 1.), vec2(.78, .62)), .15 - p.y));
}

// The drill, `hot` from 0 to 1 at its tip.
void drill(inout Surf s, float hot) {
  float u = vX.z, v = vX.w, d = (abs(v - .5925) - .2075)*.2, land = cut(d);
  metal(s, land);
  s.shine = max(s.shine, .9*fill(.6 - vK.w/255., grad(vK.w/255.)));
  vec3 A = vec3(.5529, .6039, .7686), B = vec3(.2784, .302, .5255);
  float t = u + .012*zig(v*9. + floor(u*8.)) - .06*(1. - land), o = t + .74*hot,
      k1 = cut(.7 - o), k2 = cut(.785 - o), k3 = cut(.86 - o), k4 = cut(.945 - o);
  vec3 a = s.lit, b = s.shade;
  a = mix(mix(mix(mix(a, vec3(.9412, .8118, .4784), k1), vec3(.7882, .5333, .2588), k2),
      vec3(.5412, .3529, .4784), k3), vec3(.2902, .2275, .3608), k4);
  b = mix(mix(mix(mix(b, vec3(.6588, .4784, .2902), k1), vec3(.4863, .2745, .2039), k2),
      vec3(.3059, .1725, .3451), k3), vec3(.1569, .102, .251), k4);
  s.lit = mix(mix(A, a*.6, k1), a, land);
  s.shade = mix(mix(B, b*.62, k1), b, land);
  s.spec = mix(s.spec, a + .25, k1*.7);
  s.dark += .06*(1. - land);
  s.line = pen(d, 1.1);
  float e = t - 1. + .8*hot, h1_ = cut(-e)*smoothstep(0., .04, hot), h2_ = cut(.15 - e),
      h3_ = cut(.33 - e), h4_ = cut(.55 - e);
  vec3 h = mix(mix(mix(mix(vec3(.6196, .2902, .0941), vec3(.7882, .4157, .102), h2_),
      vec3(.9255, .5961, .1216), h3_), vec3(1., .7843, .3059), h4_),
      mix(mix(mix(vec3(.8863, .502, .1098), vec3(.9725, .651, .1647), h2_),
      vec3(1., .8118, .3529), h3_), vec3(1., .949, .7373), h4_), land);
  s.lit = mix(s.lit, h, h1_);
  s.shade = mix(s.shade, h, h1_);
  s.glow = max(s.glow, h1_);
  s.shine *= 1. - h1_;
}

