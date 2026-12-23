// The light that Digby's headlamp throws on the ground, by night.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) in vec2 vW;
layout(location = 1) flat in vec4 vL;
layout(location = 0) out vec4 oCol;
const float N = 84., HALF = .7854, FAR = 20.;

float rays(float a, float l, float g) {
  float x = (a/HALF*.5 + .5)*N, i = floor(x), A = abs(a)/HALF,
      end = mix(.8, 1., h1(vec2(i, 3.)))*(1. - .42*A*A*A*A),
      w = 1.3*(1. - smoothstep(.08, end, l/FAR))*(1. - .8*smoothstep(.78, 1., A));
  return fill((abs(x - i - .5) - .5*w)*l*2.*HALF/N, g);
}

void main() {
  float g = max(length(dFdx(vW)), length(dFdy(vW)));
  if (outside(vW) > .02) discard;
  vec3 P = vec3(vW.x, 0., vW.y);
  vec2 q = vW - vL.xy;
  float l = length(q), a = atan(q.x, q.y) - vL.z;
  a -= TAU*floor(a/TAU + .5);
  float side = (abs(a) - HALF)*l;
  if (l < .7 || vL.w < .01) discard;
  whichPrint(P);
  if (!gNight) discard;
  mainLight(P);
  float on = vL.w*fill(side, g)*rays(a, l,
      g)*mix(.8, .34, smoothstep(0., .62, l/FAR))*(gEdge < 0. ? .22 : 1.);
  if (on < .004) discard;
  oCol = vec4(vec3(1., .7608, .3686)*on*.8, on*.56);
}

