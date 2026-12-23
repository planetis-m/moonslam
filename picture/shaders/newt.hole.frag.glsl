// The hole that a slab of the floor leaves, for Newt.
#include "hole.glsl"
layout(location = 0) in vec3 vP;
layout(location = 1) flat in vec4 vA;
layout(location = 2) flat in vec4 vB;
layout(location = 0) out vec4 oCol;
// The sides of the slab: the way each faces and how far out it is.
const vec3 SIDE[7] = vec3[7](vec3(.9988, .0499, .8949),
    vec3(.487, .8734, .7572), vec3(-.4796, .8775, .847), vec3(-.903, .4295, .7175),
    vec3(-.8799, -.4752, .8477), vec3(.0299, -.9996, .6771), vec3(.7937, -.6083, .9134));

void main() {
  Surf s = opened(vP);
  float c = cos(vA.w), d = sin(vA.w), size = vA.z;
  vec2 q = vP.xz - vA.xy, n = vec2(0., 1.);
  vec3 rims[7];
  for (int j = 0; j < 7; j++) {
    vec3 k = SIDE[j];
    rims[j] = vec3(k.x*c + k.y*d, k.y*c - k.x*d, k.z*size);
  }
  vec3 D = -s.V, L = s.L;
  float rim = -9., lid = -9., t = 99.;
  for (int j = 0; j < 7; j++) {
    float e = dot(rims[j].xy, q) - rims[j].z, k = dot(rims[j].xy, D.xz);
    rim = max(rim, e + rims[j].z*vB.y);
    lid = max(lid, e);
    if (k > 1e-4 && -e < t*k) {
      t = -e/k;
      n = rims[j].xy;
    }
  }
  float g = grad(rim);
  if (rim > .5*g || (vB.z > .5 && lid < -.03*size)) discard;
  float deep = vB.x, y = -D.y*t, low = y - deep;
  bool side = low < 0.;
  if (!side) {
    t = deep/-D.y;
    y = deep;
  }
  s.lit = side ? vec3(.7098, .6039, .651) : vec3(.4784, .4039, .5882);
  s.shade = side ? vec3(.3608, .2745, .5333) : vec3(.2275, .1725, .4);
  s.P = vP + D*t;
  s.N = side ? vec3(-n.x, 0., -n.y) : vec3(0., 1., 0.);
  vec2 at_ = s.P.xz - vA.xy, o = at_ + L.xz*(y/max(L.y, .1));
  float shut = -9.;
  for (int j = 0; j < 7; j++) shut = max(shut, dot(rims[j].xy, o) - rims[j].z);
  s.shut = fill(-shut, max(grad(shut), s.px));
  if (gNight && gEdge > 0.) s.shut = 1.;
  float along = dot(vec2(-n.y, n.x), s.P.xz),
      chips = facet(side ? vec2(along*1.6, y*2.6) + n*7. : s.P.xz*1.3);
  s.h = side ? y*1.5 + chips*.4 : dot(s.P.xz, vec2(.8, .6));
  s.dh = max(grad(s.h), 1e-4);
  s.dark = side ? .1 + .4*sat(y) : .4;
  s.line = max(pen(low, 1.4), side ? max(pen(y - .15 - .05*zig(along*2.6), 1.1),
      .7*pen(chips - .5, .8)*step(.2, y)) : .6*pen(chips - .5, .8));
  s.line = max(s.line, pen(rim, 2.8));
  float there = fill(rim, g);
  oCol = vec4(press(s)*there, there);
}

