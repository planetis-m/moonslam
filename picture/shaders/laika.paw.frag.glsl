// The print that Laika's paw leaves in the floor.
#include "hole.glsl"
#include "paw.glsl"
layout(location = 0) in vec3 vP;
layout(location = 1) flat in vec4 vA;
layout(location = 2) flat in vec4 vB;
layout(location = 0) out vec4 oCol;

void main() {
  vec4 a = vA, b = vB;
  vec2 X = a.zw, Y = vec2(X.y, -X.x), w = vP.xz - a.xy, q = vec2(dot(w, X), dot(w, Y))/b.x;
  float rim = paw(q)*b.x, g = grad(rim);
  Surf s = opened(vP);
  if (rim > 1.5*g) discard;
  vec3 D = -s.V, L = s.L;
  vec2 e = vec2(dot(D.xz, X), dot(D.xz, Y))/b.x, n = vec2(1., 0.);
  float t = 0.;
  for (int j = 0; j < 3; j++)
    for (int k = 0; k < PADS; k++) {
      vec2 r = PAD[k].zw, m = spin(q + e*t - PAD[k].xy, LEAN[k])/r, v = spin(e, LEAN[k])/r;
      float A = dot(v, v), B = dot(m, v), C = dot(m, m) - 1.;
      if (C > -1e-3 || A < 1e-6) continue;
      float x = (-B + sqrt(max(B*B - A*C, 0.)))/A;
      t += x;
      n = normalize(spin((m + v*x)/r, -LEAN[k]));
    }
  float deep = b.y, y = -D.y*t, low = y - deep;
  bool side = low < 0.;
  if (!side) {
    t = deep/-D.y;
    y = deep;
  }
  n = X*n.x + Y*n.y;
  s.lit = side ? vec3(.851, .7765, .7216) : vec3(.7255, .6588, .6745);
  s.shade = side ? vec3(.3608, .2745, .5333) : vec3(.4706, .4, .6235);
  s.P = vP + D*t;
  s.N = side ? vec3(-n.x, 0., -n.y) : vec3(0., 1., 0.);
  vec2 o = s.P.xz - a.xy, f = vec2(dot(o, X), dot(o, Y))/b.x;
  vec2 u = f + vec2(dot(L.xz, X), dot(L.xz, Y))/b.x*(y/max(L.y, .1));
  float shut = paw(u)*b.x;
  s.shut = fill(-shut, max(grad(shut), s.px));
  if (gNight && gEdge > 0.) s.shut = 1.;
  float along = dot(vec2(-n.y, n.x), s.P.xz),
      chips = facet(side ? vec2(along*1.6, y*3.) + n*7. : s.P.xz*1.1), in_ = paw(f)*b.x;
  s.h = side ? y*1.5 + chips*.4 : dot(s.P.xz, vec2(.8, .6));
  s.dh = max(grad(s.h), 1e-4);
  s.dark = side ? .3 : .2;
  s.line = max(pen(low, 1.6), .6*pen(chips - .5, .8));
  s.line = max(s.line, pen(rim, 3.2));
  float cold = b.x*(1. - min(b.z, 1.)), hot = in_
      + .3*b.x*(1. - b.z) + .9*cold*abs(chips - .5) + .05*zig(along*3. + f.x*9.);
  if (!side && b.z > .01) {
    float k = fill(hot, grad(hot));
    paint(s, vec3(.902, .9333, .3451), vec3(.5961, .6431, .1725), k);
    s.glow = max(s.glow, k);
    s.line = mix(s.line, 0., k);
    float w2 = hot + .2 + .26*b.x*sat(1.6 - b.z);
    k = fill(w2, grad(w2));
    paint(s, vec3(1., .985, .902), vec3(.902, .9333, .3451), k);
  }
  float there = fill(rim - .5*g, g);
  oCol = vec4(press(s)*there, there);
}

