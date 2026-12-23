// Depth only: shadow maps, and with EYE the veil under a fading figure.
#include "light.glsl"
#define FIRST_BUFFER 0
#include "instance.glsl"
vec4 vX;
vec3 vQ;  // looks may read and write them
#include "vertex.glsl"
#ifndef EYE

UNIFORMS(1) Light {
  mat4 uLightM;
};

#endif

void main() {
  gWho = WHO;
  vQ = aPosition;
  vX = aX;
  vec3 p, n, g;
  standing(p, n, g);
#ifdef EYE
  gl_Position = projectionMatrix*viewMatrix*vec4(p, 1.);
  // Behind what lies on it.
  gl_Position.z += 2e-5*gl_Position.w;
#else
  gl_Position = uLightM*vec4(p, 1.);
#endif
}

