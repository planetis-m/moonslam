// A golden apple, and how it burns away.
// Numbers: 0 uBurn.
//// head
#define uBurn NUMBER(0).x

void coat(inout Surf s, int m, float k) {
  paint(s, uInks(m*2), uInks(m*2 + 1), k);
  s.line *= 1. - k;
  s.shine *= 1. - k;
}

//// detail
vec3 q = vQ;
float nh = dot(s.N, normalize(s.L + s.V));
if (id == 1 || id == 2) {
  bool big = id == 1;
  float R = big ? 1.2 : .45;
  vec3 o = q/R;
  float r = length(o.xz), a = atan(o.x, o.z);
  s.tone = -.16;
  s.dark *= .5;
  s.shine = max(cut(.962 - nh), cut(abs(nh - .885) - .012)*step(-.1, o.y));
  if (big) s.shine = max(s.shine, cut(abs(nh - .8) - .009)*step(.05, o.y));
  shadeShine = .5;
  float ru = max(r - .36 - .1*vn(vec2(a*5.0929581789, 3.))
      - .05*vn(vec2(a*12.7323954474, 9.)), -o.y);
  paint(s, vec3(.8902, .6039, .1725), vec3(.6588, .3765, .1647), cut(ru));
  draw(s, .8*pen(ru, .6));
  vec2 w = vec2(a/TAU*26., o.y*4.2), b = floor(w);
  vec4 k = h4(vec2(mod(b.x + 26., 26.), b.y + 40.));
  vec2 e = (w - b - .5 - (k.xy - .5)*.5)*.24*R;
  float fr = fill(length(e) - R*.016*(.4 + k.z), s.px)*step(abs(o.y), .62)*step(k.w, .6);
  paint(s, vec3(1., .9412, .7059), vec3(.9647, .7725, .3216), fr);
  if (big) {
    vec2 p = o.z > 0. ? o.xy : vec2(-o.x, o.y);
    float d = 9.;
    if (o.z > 0.) {
      d = min(d, seg(p, vec2(-.34, -.32), vec2(-.34, .36)));
      d = min(d, seg(p, vec2(-.34, .36), vec2(.06, .36)));
      d = min(d, seg(p, vec2(-.34, .03), vec2(-.02, .03)));
      d = min(d, seg(p, vec2(.27, .38), vec2(.25, -.06)));
      d = min(d, seg(p, vec2(.24, -.31), vec2(.245, -.315)));
    } else {
      d = min(d, seg(p, vec2(-.15, .42), vec2(.15, .42)));
      d = min(d, seg(p, vec2(0., .42), vec2(0., -.44)));
      d = min(d, seg(p, vec2(-.21, -.2), vec2(0., -.44)));
      d = min(d, seg(p, vec2(.21, -.2), vec2(0., -.44)));
    }
    REGION(.2 - d)
      float e_ = max(d - .052 - .012*(vn(p*70.) - .5),
          (vn(p*vec2(38., 60.)) - mix(.8, 1.1, sat(s.px*90. - .4)))*.05),
          ch = cut(e_)*step(.2, abs(o.z));
      paint(s, vec3(1., .9922, .9569), vec3(.9647, .8863, .8), ch);
      s.line *= 1. - ch;
      s.shine *= 1. - ch;
      draw(s, .8*pen(e_, .6)*step(.2, abs(o.z)));
    END_REGION
  }
  if (uBurn > 0.) {
    float n1 = vn3(o*3.4 + 7.), n2 = vn3(o*8. + 3.),
        f = (1. - o.y)*.5 + (n1 - .5)*.42 + (n2 - .5)*.1 - uBurn*1.35 + .18, in_ = cut(f),
        cr = abs(vn3(o*3.1 + 1.1*n2) - .5) - .026 - .026*uBurn, v = cut(cr)*in_,
        edge = cut(abs(f) - .035);
    coat(s, 7, in_);
    s.dark = mix(s.dark, .1, in_);
    paint(s, vec3(1., .7059, .1804), vec3(1., .7059, .1804), cut(cr - .024)*in_);
    paint(s, vec3(1., .9137, .6275), vec3(1., .9137, .6275), v);
    paint(s, vec3(1., .6549, .2), vec3(1., .6549, .2), cut(abs(f + .02) - .085));
    paint(s, vec3(1., .9725, .8627), vec3(1., .9725, .8627), edge);
    float hot_ = max(max(edge, cut(abs(f + .02) - .085)), cut(cr - .022)*in_);
    s.glow = max(s.glow, hot_);
    s.line *= 1. - hot_;
  }
} else if (id == 3) {
  s.tone = .1;
  s.dark += .1;
  if (uBurn > 0.) coat(s, 7, step(.02, uBurn));
} else if (id >= 7) {
  s.line = 0.;
  float t = vX.z, v = vX.w, side = step(0., v), g = grad(v);
  s.tone = -.1;
  s.lit = mix(s.lit, s.lit*vec3(.8, .9, .82), side);
  s.shade = mix(s.shade, s.shade*vec3(.8, .86, .92), side);
  draw(s, stroke(v, g, 1.2*(1. - t*.7)));
  draw(s, .9*fill(1. - abs(v) - .02, g));
  draw(s, .7*bars((t - abs(v)*.16)*8., .12)*sat(1.6 - grad(t*8.)*3.));
  if (uBurn > 0.) {
    float f = t - 1. + uBurn*3.2 - abs(v)*.12 - (vn(vec2(v*3., t*9.)) - .5)*.2;
    coat(s, 7, cut(-f));
    float g_ = cut(abs(f) - .05);
    paint(s, vec3(1., .8235, .3412), vec3(1., .8235, .3412), g_);
    s.glow = max(s.glow, g_);
    s.line *= 1. - g_;
  }
} else if (id == 4) {
  s.tone = -.1;
  s.dark *= .5;
  float y = q.y + .006*sin(vX.z*3. + 1.);
  float d1 = abs(y - .055) - .04, d2 = abs(y + .08) - .017,
      st = length(vec2(vX.z - 2.2, (y - .055)*4.4)) - .17;
  coat(s, 0, cut(d1));
  coat(s, 6, cut(d2));
  coat(s, 6, cut(st));
  s.shine = cut(.95 - nh);
  draw(s, .8*pen(d1, .6));
  draw(s, .8*pen(d2, .5));
  draw(s, .8*pen(st, .6));
} else if (id == 5) {
  float r = length(q.xz) - .425;
  s.line = 0.;
  s.tone = -.3;
  s.dark = -.1;
  s.glow = .8;
  coat(s, 6, cut(r + .038));
  coat(s, 5, cut(abs(r + .03) - .009));
} else {
  s.dark *= .4;
  s.shine = cut(.93 - nh);
}
s.line = sat(s.line);
