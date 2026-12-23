// Digby's scars and claw marks on the ground, screw threads in the air.
#include "light.glsl"
#include "effect.glsl"
#include "print.glsl"
layout(location = 0) in vec4 aA;
layout(location = 1) in vec4 aX;
layout(location = 2) in vec4 aY;
layout(location = 3) in vec4 aP;
layout(location = 4) in vec4 aC;
layout(location = 0) out vec2 vQ;
layout(location = 1) out vec3 vW;
layout(location = 2) flat out vec4 vP;
layout(location = 3) flat out vec2 vK;  // kind, half width
layout(location = 4) flat out vec3 vL;
layout(location = 5) flat out vec3 vS;

void main() {
  vec2 position = cornerOf(), q;
  int kind = int(aX.w + .5);
  vec3 O = aA.xyz, X = aX.xyz, Y = aY.xyz, W;
  float px = pixelAt(O);
  vP = aP;
  vK = vec2(aX.w, aA.w);
  vL = rgb24(aC.x);
  vS = rgb24(aC.y);
  if (kind == 2) {
    vec3 V = normalize(uCam.xyz - O);
    Y = normalize(cross(X, V));
    q = vec2(mix(-.12, 1.12, position.x*.5 + .5)*aP.x, position.y*aA.w*1.25);
  } else q = position*(aA.w + 5.*px);
  W = O + X*q.x + Y*q.y;
  vQ = q;
  vW = W;
  gl_Position = seenAt(W, kind < 2 ? W + vec3(0., .05, 0.)
      : W + normalize(uCam.xyz - W)*aY.w);
}

