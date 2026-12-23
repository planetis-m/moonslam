// Scorches, cracks and other traces on the ground.
#include "light.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 iA;
layout(location = 1) in vec4 iB;
layout(location = 2) in vec4 iC;
layout(location = 3) in vec4 iD;
layout(location = 0) out vec2 vQ;
layout(location = 1) out vec2 vP;
layout(location = 2) flat out vec4 vB;
layout(location = 3) flat out vec4 vC;
layout(location = 4) flat out vec4 vD;

void main() {
  vec2 position = cornerOf();
  vec2 q = position*(iB.x*1.04);
  vQ = position*1.04;
  vB = iB;
  vC = iC;
  vD = iD;
  vec3 P = onGround(iA, q);
  vP = P.xz;
  gl_Position = seenAt(P, P + vec3(0., .05, 0.));
}

