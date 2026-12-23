// The hole in the floor that opens and closes.
#include "light.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 iA;
layout(location = 1) in vec4 iB;
layout(location = 0) out vec3 vP;
layout(location = 1) flat out vec4 vA;
layout(location = 2) flat out vec4 vB;

void main() {
  vec2 position = cornerOf();
  vA = iA;
  vB = iB;
  vP = vec3(iA.x, 0., iA.y) + vec3(position.x, 0., position.y)*(iA.z + 1.25);
  gl_Position = seenAt(vP, vP + vec3(0., .05, 0.));
}

