// The pen's strokes in the scene pass, antialiased across their width.
#include "light.glsl"
#define FIRST_BUFFER 0
#include "instance.glsl"
layout(location = 0) in vec2 vSW;
layout(location = 1) in vec3 vC;
layout(location = 2) in vec3 vP;
layout(location = 3) flat in int vWho;
layout(location = 0) out vec4 oCol;
#include "glimpse.glsl"

void main() {
  vec4 ghost = instances[vWho].ghost;
  float a = clamp(vSW.y + .5 - abs(vSW.x), 0., 1.)*min(1., vSW.y*2.2);
  if (ghost.x > 0. && ghost.y > .5) a *= mix(1., glimpse(vP), ghost.x);
  a *= 1. - .3*ghost.z;
  oCol = vec4(vC, a);
}

