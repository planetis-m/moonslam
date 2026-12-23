// Moss's flowers.
// Numbers: 0 uBlooms.
//// vertex head
#define uBlooms NUMBER(0)
#define vBloom vExtra
vec4 uBloom;
const vec4 RING[4] = vec4[](vec4(7., .5, 1.14, .14),
    vec4(5., 0., .5, .1), vec4(8., 0., 1., .12), vec4(8., .5, .66, .1)),
    TURN[4] = vec4[](vec4(1.0821, -.5236, .2094, -.2967),
    vec4(.9076, .5934, .0698, -.9076), vec4(.8727, 1.5359, .7156, -1.0123),
    vec4(1.0123, 1.0821, 1.1519, -.7679));
const vec2 WILT[4] = vec2[](vec2(.0175, .0175),
    vec2(-.1047, .0698), vec2(.1047, -1.0821), vec2(.4189, -1.501));
const vec3 HIGH[4] = vec3[](vec3(.02, .02, .01),
    vec3(.1, .14, .1), vec3(.12, .17, .3), vec3(.14, .2, .32));

void bloom(inout vec3 p, inout vec3 n, inout vec3 g) {
  int k = int(floor(p.y + .5));
  p.y -= float(k);
  float open = uBloom.x, wilt = uBloom.y;
  if (k > 3) {
    p *= mix(.55, 1., open)*(1. - .22*wilt);
    p.y += mix(.16, .22, open) + .11*wilt;
    p.xz += p.y*uBloom.w*vec2(0., 1.);
    return;
  }
  vec4 R = RING[k];
  float r = length(p.xz), a = atan(p.x, p.z), step_ = 6.2831853/R.x,
      i = floor(a/step_ - R.y + .5), mid = (i + R.y)*step_,
      own = h1(vec2(mod(i + R.x, R.x), float(k)*7. + 3.));
  open = clamp(open*1.3 - .3*own, 0., max(1., open));
  wilt = k < 2 ? min(wilt*2., 1.) : clamp(wilt*1.5 - .5*own, 0., 1.);
  vec2 A = mix(mix(TURN[k].xy, TURN[k].zw, open), WILT[k], wilt);
  A.x += (own - .5)*(.12*open + .34*wilt)*step(1.5, float(k)) + uBloom.w*cos(mid)*.8;
  float b = A.y/R.z;
  b = abs(b) < .02 ? .02 : b;
  float f = A.x + b*(r - R.w), y = mix(mix(HIGH[k].x, HIGH[k].y, open), HIGH[k].z, wilt),
      narrow = 1. - .42*wilt*step(1.5, float(k));
  float out_ = max(R.w + (sin(f) - sin(A.x))/b - p.y*sin(f), .004),
      up = max(y + (cos(A.x) - cos(f))/b + p.y*cos(f), .012 + .04*float(k)*wilt + p.y*.4),
      thin = r/(out_*narrow), c = cos(f), z = sin(f), t = mid + (a - mid)*narrow;
  vec3 e = vec3(sin(a), 0., cos(a)), v = vec3(e.z, 0., -e.x), E = vec3(sin(t), 0., cos(t)),
      V = vec3(E.z, 0., -E.x);
  vec3 N = vec3(dot(n, e), n.y, dot(n, v)*thin), G = vec3(dot(g, e), g.y, dot(g, v)*thin);
  p = E*out_ + vec3(0., up, 0.);
  n = normalize(E*(N.x*c - N.y*z) + vec3(0., N.x*z + N.y*c, 0.) + V*N.z);
  g = E*(G.x*c - G.y*z) + vec3(0., G.x*z + G.y*c, 0.) + V*G.z;
}

//// move
vBloom = uBloom = uBlooms;
bloom(p, n, g);
//// head
#define vBloom vExtra

#include "plants.glsl"
//// detail
float nh = dot(s.N, normalize(s.L + s.V));
float dry = vBloom.y, u = vX.z, w = abs(vX.w);
if (id == 105) {
  s.dark -= .1;
  s.tone = .02;
  float band = w - .52*sqrt(max(0., 1. - pow(u/.84, 1.6)));
  dye(s, M_TEAM, cut(band));
  draw(s, .8*pen(band, .8));
  draw(s, .8*cut(w - .035*(1. - u))*step(u, .74));
  draw(s, .7*pen(w - .66 + .12*u, .5)*step(.3, u)*step(u, .86));
  s.lit *= mix(.74, 1., vBloom.z);
  vec3 old = vec3(.7843, .6039, .3608), dark_ = vec3(.4863, .3098, .2275);
  s.lit = mix(s.lit, old, dry*.82);
  s.shade = mix(s.shade, dark_, dry*.82);
  s.tone += .12*dry;
} else if (id == 107) {
  float r = length(vQ.xz), j = floor(r/.042), many = max(1., j*6.),
      a = (fract(atan(vQ.x, vQ.z)/TAU*many + .5*mod(j, 2.)) - .5)*TAU*(j + .5)*.042/many,
      d = length(vec2(a, r - (j + .5)*.042)) - .0145;
  s.dark -= .2;
  if (r < .25) {
    draw(s, .85*cut(d));
    s.shine = cut(length(vec2(a + .004, r - (j + .5)*.042 + .004)) - .005)*step(.02, r);
  }
  draw(s, pen(r - .252, .9));
  s.lit = mix(mix(s.lit, vec3(.6588, .4549, .2275), dry*.8),
      vec3(1., .9529, .6902), vBloom.z);
  s.shade = mix(s.shade, vec3(.3686, .2039, .149), dry*.8);
} else {
  grown(s, id, nh);
  s.lit = mix(s.lit, vec3(.7176, .6275, .2902), dry*.7);
  s.shade = mix(s.shade, vec3(.4196, .3529, .2039), dry*.7);
}
s.glow = max(s.glow, vBloom.z*(id == 105 || id == 107 ? .9 : .35));
s.line = sat(s.line);
