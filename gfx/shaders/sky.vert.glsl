// A triangle over all of the picture, with the way that each pixel looks.
#include "light.glsl"
layout(location = 0) out vec3 vR;

void main() {
  vec2 p = vec2(gl_VertexIndex == 1 ? 3. : -1., gl_VertexIndex == 2 ? 3. : -1.);
  vec4 a = uUnproject*vec4(p, 1., 1.);
  vR = a.xyz/a.w - uCam.xyz;
  gl_Position = vec4(p, 1., 1.);
}

