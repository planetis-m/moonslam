// The dark hatched window around your own figure behind a wall.
#include "light.glsl"
#include "ink.glsl"

UNIFORMS(1) Window {
  vec4 uHole;
  vec4 uWide;
};

layout(set = 2, binding = 0) uniform sampler2D uWho;
layout(location = 0) in vec2 vC;
layout(location = 1) in vec3 vP;
layout(location = 0) out vec4 oCol;

void main() {
  if (texelFetch(uWho, ivec2(gl_FragCoord.xy), 0).r > 0.) discard;  // figures
  vec3 d = vP - uCam.xyz;
  vec2 q = uCam.xz + d.xz*((1.6 - uCam.y)/d.y);
  float h = dot(q, vec2(.6, -.8)), l = length(vC);
  oCol = vec4(.085, .035, .17, engrave(h, grad(h),
      uHole.w*.97*smoothstep(1., .48, l), uPrint.x*1.15));
  if (oCol.a < .004) discard;
}

