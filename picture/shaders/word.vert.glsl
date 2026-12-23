// The letters of WHAM, THOOM and BONG.
#include "light.glsl"
#include "print.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 aAt;
layout(location = 1) in vec4 aX;
layout(location = 2) in vec4 aHow;
layout(location = 3) in vec4 aC;
layout(location = 0) out vec2 vQ;
layout(location = 1) flat out vec4 vI;
layout(location = 2) flat out vec3 vA;
layout(location = 3) flat out vec3 vB;

void main() {
  vec2 position = cornerOf();
  float t = uClock - aAt.w - aHow.y, life = aHow.z, out_ = sat((t - life)/.22);
  vQ = vec2(0.);
  vI = vec4(aHow.x, 0., 0., 0.);
  vA = rgb24(aC.x);
  vB = rgb24(aC.y);
  gl_Position = vec4(2., 2., 2., 1.);
  if (t < 0. || out_ >= 1.) return;
  float s = aX.w*(1. + .55*exp(-t*17.)*cos(t*24.))*(1. - out_*out_),
      a = aHow.w + .1*exp(-t*9.)*sin(t*30.) + out_*.6*sign(aHow.w + .001);
  vec3 V = normalize(uCam.xyz - aAt.xyz), R, U;
  facing(V, R, U);
  vec2 q = position*vec2(.98, 1.05), r = spin(q, -a);
  vQ = q;
  vec3 P = aAt.xyz + R*(aX.x + r.x*s) + U*(aX.y + r.y*s - out_*out_*s*.8);
  gl_Position = seenAt(P, P + V*3.);
}

