// The lighthouses: their faces and lamps.
// SKINNED
// Numbers: 0 uGaze, 1 uLamp, 2 uMood, 3 uFly.
//// head
#define uGaze NUMBER(0)
#define uLamp NUMBER(1)
#define uMood NUMBER(2)
#define uFly NUMBER(3)

#include "eye.glsl"

const vec4 BRICK[7] = vec4[](vec4(.7854, 1.2, .24, .16),
    vec4(-.3927, 2.35, .25, .16), vec4(-.3927, 4.42, .22, .14),
    vec4(-.7854, 1.06, .22, .15), vec4(1.5708, 3.3, .21, .14),
    vec4(-1.5708, 3.42, .22, .15), vec4(2.7489, 2.5, .22, .14));
const float LOOSE[7] = float[](.14, .27, .4, .52, .63, .74, .85);

void holes(inout Surf s, vec3 q) {
  for (int i = 0; i < 7; i++) {
    vec4 b = BRICK[i];
    if (uMood.y < LOOSE[i] || abs(q.y - b.y) > .4) continue;
    vec2 p = vec2(q.x*cos(b.x) - q.z*sin(b.x), q.y - b.y);
    if (q.x*sin(b.x) + q.z*cos(b.x) < 0. || abs(p.x) > .5) continue;
    vec2 a = abs(p) - b.zw;
    float d = max(a.x, a.y) - .1*facet(p*9. + float(i)*5.) + .02, k = cut(d);
    paint(s, vec3(.2275, .0941, .2706), vec3(.1647, .0627, .2196), k);
    s.lift = mix(s.lift, 1., k);
    s.line *= 1. - k;
    float leak = k*uLamp.x*cut(p.y + .03 + .05*facet(p*vec2(12., 3.)));
    shine(s, vec3(1., .7098, .1647), leak);
    s.shade = mix(s.shade, vec3(.8784, .5216, .102), leak);
    s.glow = max(s.glow*(1. - k), leak);
    draw(s, pen(d, 1.6));
  }
}

//// detail
// For SKINNED shapes.
vec3 q = vQ;
if (id >= 2 && id <= 5) {
  int k = id - 2;
  float y0 = k == 0 ? .5 : k == 1 ? 1.72 : k == 2 ? 2.86 : 3.94,
      y1 = k == 0 ? 1.72 : k == 1 ? 2.86 : k == 2 ? 3.94 : 4.9, round_ = atan(q.x, q.z),
      mid = mix(y0, y1, .47) + .02*sin(round_*3. + float(k)), up = step(mid, q.y),
      n = k < 2 ? 8. : 7., turn = up*.5 + h1(vec2(float(k), 3.));
  vec2 j = joint(q.xz, n, turn), st = joint(q.xz, n, turn + .5);
  float gj = perPixel(aside(q.xz, n, turn), s.N, s.V, s.px),
      wide = .011 + .012*vn(vec2(q.y*5., j.y + float(k)*7.)),
      on = step(.16, h1(vec2(j.y + 40., up + float(k)*5.)));
  float d = abs(j.x) - wide, e = abs(q.y - mid) - .011 - .01*vn(vec2(round_*6., float(k)));
  if (k == 1 || k == 3) {
    float p = facet(vec2(round_*4.2, q.y*4.) + float(k)*9.)*.24
        + facet(vec2(round_*11., q.y*10.))*.08,
        f = p - .235 + .1*smoothstep(.12, 0., min(q.y - y0, y1 - q.y) - .06) + .05*uMood.y,
        kk = cut(f);
    inkOver(s, 28, kk);
    draw(s, .8*pen(f, .6));
    s.lift = kk;
  }
  s.soft = .45;
  draw(s, .9*max(fill(d, gj)*on, cut(e)));
  s.shine = max(s.shine, .55*max(stroke(j.x - wide - .018, gj, .5)*on,
      pen(q.y - mid + .034, .5)));
  s.dark += .1*step(.5, h1(vec2(st.y + 9., up + float(k)*3.)));
  if (uMood.y > .1) {
    vec4 h = h4(vec2(st.y + 20.*up, float(k) + 60.));
    if (h.x < uMood.y*1.15 - .1)
      draw(s, fill(crack(vec2(st.x, q.y - mix(mid + y0, mid + y1, up)*.5),
          vec2(.36, .3), h.yzwx) - .012 - .012*uMood.y, gj));
    holes(s, q);
  }
} else if (id == 30) drawEye(s, q - vec3(0., 6.6, 0.));
else if (id == 33) {
  s.glow = .92*uLamp.x;
  s.lit = mix(vec3(.6549, .6039, .5804), mix(vec3(1., .949, .7765), vec3(1.), uLamp.y),
      uLamp.x);
  s.shade = vec3(.4157, .3294, .502);
  s.line = 0.;
} else if (id == 31) {
  s.lift = 1.;
} else if (id == 32) {
  s.lift = .6;
  if (m == 14) metal(s, 1.);
  else {
    s.tone = .25;
    s.dark = .2;
  }
} else if (id == 6) {
  s.soft = .5;
  float n = 10.;
  vec2 j = joint(q.xz, n, .5);
  draw(s, .8*fill(abs(j.x) - .012, perPixel(aside(q.xz, n, .5), s.N, s.V, s.px))*step(.5,
      length(q.xz)));
} else if (id == 20) {
  draw(s, .8*bars(vX.z/.13 + .5, .13));
  float b = min(abs(vX.w - .22), abs(vX.w - .62)) - .045;
  inkOver(s, 15, cut(b));
  draw(s, pen(b, .7));
} else if (id >= 50 && id < 54) {
  vec2 p = vX.zw;
  float d = max(p.y, (abs(p.x) + p.y*.711 - .27)*.815);
  s.lift = 1.;
  draw(s, 1. - cut(d + .022));
  if (id == 51 || id == 53) ink(s, 21);
} else if (id == 54) {
  vec2 p = vX.zw;
  float d = max(max(p.y, abs(p.x) - .3), (-p.y - 1.025 - abs(p.x)*.75)*.8),
      mo = max(length(p + vec2(0., .5)) - .19, -(length(p + vec2(-.09, .44)) - .15));
  s.lift = 1.;
  draw(s, 1. - cut(d + .022));
  inkOver(s, 21, max(cut(abs(d + .07) - .018), cut(mo)));
  draw(s, .8*pen(mo, .7));
} else if (id == 21) {
  vec2 p = vX.zw;
  s.glow = .95*uLamp.x;
  s.lit = mix(vec3(.6039, .4157, .4784), vec3(1., .8431, .4), uLamp.x);
  s.shade = vec3(.3294, .1882, .4784);
  shine(s, vec3(.4784, .2039, .0627), max(pen(p.x, 1.1), pen(p.y - .24, 1.1)));
} else if (id == 60) {
  float r = length(q.xz);
  float w = q.y - 1.22 - .11*sin(atan(q.x, q.z)*3.)*sin(atan(q.x, q.z)*2. + 1.);
  draw(s, .8*pen(w, .8));
  s.lit = mix(s.lit, vec3(1., .86, .55), uMood.w*cut(-w));
} else if (id == 61) {
  float nv = dot(s.N, s.V) - 1.5*abs(q.y - 1.82);
  s.glow = 1.;
  s.lit = mix(vec3(1., .6471, .1176), vec3(1., .9529, .7686), fill(.52 - nv, grad(nv)));
  s.line = 0.;
} else if (id == 34) {
  metal(s, 1.);
  draw(s, .8*pen(length(q - vec3(0., 6.6, 0.)) - .93, .6));
} else if (m == 11 || m == 13 || m == 14) metal(s, 1.);
s.line = sat(s.line);
