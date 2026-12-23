// Outlined figures once more, for lines.frag: who is where, and how deep.
#include "light.glsl"
#define FIRST_BUFFER 0
#include "instance.glsl"
vec4 vX;
vec3 vQ;  // looks may read and write them
#include "vertex.glsl"
layout(location = 0) out vec3 vN;
layout(location = 1) flat out int vWho;

void main() {
  gWho = WHO;
  vWho = gWho;
  vQ = aPosition;
  vX = aX;
  vec3 p, n, g;
  standing(p, n, g);
  vN = n;
  gl_Position = projectionMatrix*viewMatrix*vec4(p, 1.);
}

