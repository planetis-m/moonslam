// Digby's holes: a screw-shaped pit, or a trench cut along a line.
#include "light.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 iA;
layout(location = 1) in vec4 iB;
layout(location = 2) in vec4 iC;
layout(location = 3) in vec4 iD;
layout(location = 4) in vec4 iE;
layout(location = 0) out vec3 vP;
layout(location = 1) out vec2 vQ;
layout(location = 2) flat out vec4 vA;
layout(location = 3) flat out vec4 vB;
layout(location = 4) flat out vec4 vC;
layout(location = 5) flat out vec4 vD;
layout(location = 6) flat out vec3 vS;

void main() {
  vec2 position = cornerOf(), q, P;
  vA = iA;
  vB = iB;
  vC = iC;
  vD = iD;
  vS = iE.xyz;
  if (iB.x < .5) {
    q = position*(iA.z*1.1 + .9);
    P = iA.xy + q;
  } else {
    q = vec2(mix(iC.z - .9, iC.w + .9, position.x*.5 + .5), position.y*(iA.z + 1.));
    P = iA.xy + iC.xy*q.x + vec2(-iC.y, iC.x)*q.y;
  }
  vQ = q;
  vP = vec3(P.x, 0., P.y);
  gl_Position = seenAt(vP, vec3(P.x, .05, P.y));
}

