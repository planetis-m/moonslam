// The print that Laika's paw leaves in the floor.
// iA: place and way; iB: size, depth, heat.
#include "light.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 iA;
layout(location = 1) in vec4 iB;
layout(location = 0) out vec3 vP;
layout(location = 1) flat out vec4 vA;
layout(location = 2) flat out vec4 vB;

void main() {
  vec2 q = cornerOf()*iB.x*1.02;
  vA = iA;
  vB = iB;
  vP = onGround(iA, q.yx);
  gl_Position = seenAt(vP, vec3(vP.x, .03, vP.z));
}

