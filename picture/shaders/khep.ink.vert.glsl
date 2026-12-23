// Khep's rays, bows, prints, stars and blazes.
#include "light.glsl"
#include "effect.glsl"
#include "print.glsl"
layout(location = 0) in vec4 aA;
layout(location = 1) in vec4 aX;
layout(location = 2) in vec4 aP;
layout(location = 3) in vec4 aR;
layout(location = 4) in vec4 aC;
layout(location = 0) out vec2 vQ;
layout(location = 1) out vec3 vW;
layout(location = 2) flat out vec4 vP;
layout(location = 3) flat out vec4 vR;
layout(location = 4) flat out vec3 vD;
layout(location = 5) flat out vec3 vE;
layout(location = 6) flat out int vK;

void main() {
  int kind = int(aX.w + .5);
  vec2 at = cornerOf();
  vec3 O = aA.xyz, X = aX.xyz, Y = vec3(X.z, 0., -X.x), V = normalize(uCam.xyz - O);
  vK = kind;
  float px = pixelAt(O), m = 6.*uView.w*px;
  vec2 q = at*(aA.w + m);
  if (kind == 0)
    q = vec2(at.x*(abs(aP.y) + aP.w*.95 + m), mix(-m, aP.x + aP.w*1.2 + m, at.y*.5 + .5));
  else if (kind >= 3) {
    facing(V, Y, X);
  }
  vec3 W = O + Y*q.x + X*q.y;
  vQ = q;
  vW = W;
  vP = aP;
  vR = aR;
  vD = rgb24(aC.x);
  vE = rgb24(aC.y);
  gl_Position = seenAt(W, kind < 3 ? W + vec3(0., .07, 0.) : W + V*aC.w);
}

