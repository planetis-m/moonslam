// The walls of the pit that Newt's slab leaves.
// PLAIN
//// head
// Numbers: 0 uRim (7), 7 how deep.
#define uRim(i) NUMBER(i).xyz
//// detail
{
  const int i = 0;
  vec2 q = vP.xz, n = vec2(0., 1.);
  vec3 D = -s.V, L = s.L;
  float rim = -9., t = 99.;
  for (int j = i; j < i + 7; j++) {
    float e = dot(uRim(j).xy, q) - uRim(j).z, c = dot(uRim(j).xy, D.xz);
    rim = max(rim, e);
    if (c > 1e-4 && -e < t*c) {
      t = -e/c;
      n = uRim(j).xy;
    }
  }
  float deep = NUMBER(7).x, y = -D.y*t, low = y - deep;
  bool side = low < 0.;
  if (!side) {
    t = deep/-D.y;
    y = deep;
  }
  s.P = vP + D*t;
  s.N = side ? vec3(-n.x, 0., -n.y) : vec3(0., 1., 0.);
  if (!side) ink(s, 1);
  vec2 o = s.P.xz + L.xz*(y/max(L.y, .1));
  float shut = -9.;
  for (int j = i; j < i + 7; j++) shut = max(shut, dot(uRim(j).xy, o) - uRim(j).z);
  s.shut = fill(-shut, max(grad(shut), s.px));
  if (gNight && gEdge > 0.) s.shut = 1.;
  float along = dot(vec2(-n.y, n.x), s.P.xz),
      chips = facet(side ? vec2(along*1.6, y*2.6) + n*7. : s.P.xz*1.3);
  s.h = side ? y*1.5 + chips*.4 : dot(s.P.xz, vec2(.8, .6));
  s.dh = max(grad(s.h), 1e-4);
  s.dark = side ? .1 + .4*sat(y) : .4;
  s.tone = side ? .12 : .3;
  s.line = max(pen(low, 1.4), side ? max(pen(y - .15 - .05*zig(along*2.6), 1.1),
      .7*pen(chips - .5, .8)*step(.2, y)) : .6*pen(chips - .5, .8));
  s.line = max(s.line, pen(rim, 2.8));
}
