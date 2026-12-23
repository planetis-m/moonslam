// A team's core: its face, its lamps, and how it breaks.
// SKINNED
// Numbers: 0 uGaze, 1 uLamp, 2 uMood, 3 uFly, 4 uWin (3), 7 uTurn, 8 uInto
// (3).
//// head
#define uGaze NUMBER(0)
#define uLamp NUMBER(1)
#define uMood NUMBER(2)
#define uFly NUMBER(3)

#include "eye.glsl"

#define uWin(i) NUMBER(4 + (i))
#define uTurn NUMBER(7).x
#define uInto mat3(NUMBER(8).xyz, NUMBER(9).xyz, NUMBER(10).xyz)

vec3 machine(vec3 w, float dark) {
  float r = length(w.xz), A = atan(w.x, w.z), u = uTurn;
  vec3 floor_ = mix(vec3(1., .8118, .3451), vec3(.2078, .0784, .2902), dark),
      steel = mix(vec3(.898, .5608, .1412), vec3(.4157, .2078, .4078), dark),
      line = mix(vec3(.5412, .2392, .0784), vec3(.1098, .0392, .1725), dark);
  vec3 col = mix(floor_, steel, .55*bars(A*40./TAU, .3)*step(1.9, r));
  float rim = max(r - 1.72 - .15*sat(cos(A*16. + u*16.)*2.5 + .5), 1.38 - r),
      a = floor((A + u)*5./TAU + .5)*TAU/5. - u,
      spoke = max(abs(w.x*cos(a) - w.z*sin(a)) - .1, r - 1.42), wheel = min(rim, spoke);
  col = mix(col, steel, cut(wheel));
  col = mix(col, line, pen(wheel, 1.2));
  float k = -u*1.7;
  vec2 p = vec2(w.x*cos(k) - w.z*sin(k), w.x*sin(k) + w.z*cos(k));
  float star = starp(p, 8., 1.26, .52), small = starp(p, 8., .8, .52);
  col = mix(col, mix(vec3(1., .9412, .7059), vec3(1., .6627, .1333), dark), cut(star));
  col = mix(col, line, pen(star, 1.4));
  return mix(col, mix(vec3(1.), vec3(1., .9137, .651), dark), cut(small));
}

vec3 inside(vec3 q, vec3 V, float dark) {
  vec3 v = uInto*(-V);
  return machine(q + v*((2.2 - q.y)/min(v.y, -.1)), dark);
}

//// detail
// For SKINNED shapes.
vec3 q = vQ;
if (id >= 70 && id < 80) {
  int i = id - 70;
  float gone = uWin(i/4)[i % 4];
  vec2 p = vX.zw;
  float lit = uLamp.x;
  s.glow = .97*lit;
  s.line = 0.;
  vec3 col = inside(q, s.V, 0.);
  float lead = min(abs(p.x) - .02, abs(length(p - vec2(0., -1.25)) - 1.25) - .02);
  col = mix(col, vec3(.4157, .1725, .1333), cut(lead));
  col = mix(col, vec3(1., .99, .92), .75*cut(abs(p.x*.8 + p.y*.6 - .42) - .055)*step(.03,
      abs(p.x)) + .75*cut(abs(p.x*.8 + p.y*.6 - .56) - .02));
  if (gone > .001) {
    float edge = min((.46 - .256*p.y)*.97 - abs(p.x), .92 - abs(p.y)),
        jag = facet(p*4.6 + float(i)*7.), hole = .03 + .2*jag + (1. - gone)*.6 - edge;
    vec3 deep_ = inside(q, s.V, 1.);
    if (uFly.x > 0.) deep_ = mix(deep_, inside(q, s.V, 0.), uFly.x);
    col = mix(col, deep_, cut(hole));
    col = mix(col, vec3(.1412, .0353, .1843), pen(hole, 2.));
    col = mix(col, vec3(1., .97, .82), pen(hole - .03, 1.));
  }
  s.lit = col;
  s.shade = col*vec3(.5, .4, .62);
} else if (id >= 80 && id < 90) {
  vec2 p = vX.zw;
  float w = p.y < -.78 ? mix(.5, .8, (p.y + 1.34)/.56) : mix(.8, .42, (p.y + .78)/1.76),
      rim = (w - abs(p.x))*.95, st = starp(p - vec2(0., -.38), 5., .3, .46),
      hem = min(rim, min(1.06 - p.y - abs(p.x)*.28, p.y + 1.3));
  s.lift = 1.;
  draw(s, .9*pen(hem - .1, .9));
  inkOver(s, 13, cut(abs(st - .035) - .022));
  draw(s, .9*max(pen(st - .057, .8), pen(st - .013, .8)));
  if (vO.y < 0.) {
    float f = atan(p.x, p.y + 2.2);
    draw(s, .7*pen((fract(f*9. + .5) - .5)/9.*(p.y + 2.2),
        .8)*step(.17, hem)*cut(-(st - .12)));
  }
  float k = cut(st - .013);
  shine(s, vec3(1., .8863, .5412), k);
  s.shade = mix(s.shade, vec3(.5412, .3529, .4392), k);
  s.glow = k*uLamp.x;
  s.line *= 1. - k*.9;
} else if (id >= 90 && id < 100) {
  vec2 p = vX.zw;
  float d = .6285 - .256*p.y - abs(p.x) - .06;
  s.lift = 1.;
  inkOver(s, 11, cut(abs(d) - .016));
  draw(s, .8*pen(abs(d) - .016, .6));
} else if (id == 30) drawEye(s, q - vec3(0., 7.4, 0.));
else if (id == 31) {
  s.lift = 1.;
} else if (id == 32) {
  s.lift = .6;
  metal(s, 1.);
} else if (id == 110) {
  s.lit = machine(q, 1.);
  s.glow = 1.;
  s.line = 0.;
} else if ((id == 100 || id == 9) && dot(vO.xz, q.xz) < -.35*length(q.xz)) {
  s.lit = vec3(.3569, .1843, .3882);
  s.shade = vec3(.2078, .0784, .2902);
  s.lift = 1.;
} else if (id == 111) {
  s.lift = 1.;
} else if (id == 100 || id == 1) {
  float row = id == 1 ? 0. : floor((q.y - .6)/.55), n = id == 1 ? 14. : 20.,
      turn = .5*mod(row, 2.) + .25;
  vec2 j = joint(q.xz, n, turn);
  float gj = perPixel(aside(q.xz, n, turn), s.N, s.V, s.px);
  s.soft = .45;
  draw(s, .9*fill(abs(j.x) - .013 - .01*vn(vec2(q.y*5., j.y)), gj));
  if (id == 100) draw(s, .9*cut(abs(q.y - .6 - .55*(floor((q.y - .6)/.55 + .5))) - .012));
  s.dark += .1*step(.5, h1(vec2(floor((j.y + (j.x > 0. ? .5 : -.5))*1.), row)));
  if (uMood.y > .1 && id == 100) {
    vec2 st = joint(q.xz, n, turn + .5);
    vec4 h = h4(vec2(st.y + 9., row + 33.));
    if (h.x < uMood.y - .1)
      draw(s, fill(crack(vec2(st.x, fract((q.y - .6)/.55)*.55 - .275),
          vec2(.36, .28), h.yzwx) - .012 - .012*uMood.y, gj));
  }
} else if (id == 104) {
  vec2 j = joint(q.xz, 12., 0.);
  float r = length(q.xz);
  s.soft = .5;
  if (r > .58)
    draw(s, .9*fill(max(abs(j.x) - .018 - .014*step(mod(j.y + 12., 3.), .5), .76 - r),
        max(grad(r), perPixel(aside(q.xz, 12., 0.), s.N, s.V, s.px)))*step(r, .99));
  draw(s, pen(r - .7, .9));
} else if (id == 101) s.soft = .5;
else if (id == 108) {
  float r = length(q.xz), A = atan(q.x, q.z), k = uTurn*2.,
      hole = r - 1.52 - .22*facet(q.xz*2.1),
      st = starp(vec2(q.x*cos(k) - q.z*sin(k), q.x*sin(k) + q.z*cos(k)), 9., 1.55, .55),
      on = cut(hole);
  s.soft = .5;
  draw(s, .9*cut(abs(fract(A*11./TAU + .3*facet(q.xz*3.)) - .5)*TAU/11.*r - .02));
  s.glow = on*uFly.x;
  s.line *= 1. - on;
  shine(s, mix(mix(vec3(.2078, .0784, .2902), vec3(1., .7098, .1804), uFly.x),
      mix(vec3(.4157, .2078, .4078), vec3(1., .985, .9), uFly.x), cut(st)), on);
  draw(s, pen(hole, 2.4));
} else if (id == 109) {
  float nv = dot(s.N, s.V), lick = .12*sin(atan(q.x, q.z)*5. + q.y*2.6 + uClock*34.)
      + .05*q.y;
  s.glow = 1.;
  s.line = 0.;
  s.lit = mix(vec3(1., .6471, .1176), vec3(1., .8235, .3412),
      fill(.4 - nv - lick, grad(nv)));
  s.lit = mix(s.lit, vec3(1., .985, .9), fill(.7 - nv - lick, grad(nv)));
} else if (id == 21) {
  vec2 p = vX.zw;
  s.glow = .95*uLamp.x;
  s.lit = mix(vec3(.6039, .4157, .4784), vec3(1., .8431, .4), uLamp.x);
  s.shade = vec3(.3294, .1882, .4784);
  shine(s, vec3(.4784, .2039, .0627), max(pen(p.x, 1.1), pen(p.y - .24, 1.1)));
} else if (id == 60) {
  float r = length(q.xz);
  float w = q.y - 1.56 - .11*sin(atan(q.x, q.z)*3.)*sin(atan(q.x, q.z)*2. + 1.);
  draw(s, .8*pen(w, .8));
  s.lit = mix(s.lit, vec3(1., .86, .55), uMood.w*cut(-w));
} else if (id == 61) {
  float nv = dot(s.N, s.V) - 1.5*abs(q.y - 2.22);
  s.glow = 1.;
  s.lit = mix(vec3(1., .6471, .1176), vec3(1., .9529, .7686), fill(.52 - nv, grad(nv)));
  s.line = 0.;
} else if (id == 34) {
  metal(s, 1.);
  draw(s, .8*pen(length(q - vec3(0., 7.4, 0.)) - .93, .6));
} else if (m == 11 || m == 13 || m == 14) metal(s, 1.);
s.line = sat(s.line);
s.lift = max(s.lift, uFly.z);
