// Mira's splinters, circle and skating trail.
#include "light.glsl"
#include "effect.glsl"
#include "print.glsl"
layout(location = 0) in vec4 aA;
layout(location = 1) in vec4 aX;
layout(location = 2) in vec4 aP;
layout(location = 3) in vec4 aC;
layout(location = 0) out vec2 vQ;
layout(location = 1) out vec3 vW;
layout(location = 2) flat out vec4 vP;
layout(location = 3) flat out vec3 vL;
layout(location = 4) flat out vec3 vS;
layout(location = 5) flat out int vK;

void main() {
  vK = int(aX.w + .5);
  vec2 at = cornerOf();
  vec3 O = aA.xyz, X = aX.xyz, Y = vec3(X.z, 0., -X.x);
  float m = 6.*uView.w*pixelAt(O);
  vec2 q = at*(aA.w + m);
  if (vK == 3) q = vec2(at.x*(aP.w + m), mix(-m, aP.x + m, at.y*.5 + .5));
  vec3 W = O + Y*q.x + X*q.y;
  vQ = q;
  vW = W;
  vP = aP;
  vL = rgb24(aC.x);
  vS = rgb24(aC.y);
  gl_Position = seenAt(W, W + vec3(0., .07, 0.));
}

