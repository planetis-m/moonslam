// The window's square, a little nearer to the eye than the figure.
#include "sheet.glsl"
#include "corner.glsl"

UNIFORMS(1) Window {
  vec4 uHole;
  vec4 uWide;
};

layout(location = 0) out vec2 vC;
layout(location = 1) out vec3 vP;

void main() {
  mat3 V = transpose(mat3(viewMatrix));
  vC = cornerOf();
  vP = uHole.xyz + V*vec3(vC*uWide.xy, uWide.x*.6);
  gl_Position = projectionMatrix*viewMatrix*vec4(vP, 1.);
}

