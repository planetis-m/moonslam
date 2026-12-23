// A triangle of the ground where the floor is left out; see `openFloor`.
#include "light.glsl"
layout(location = 0) in vec4 aAB;
layout(location = 1) in vec4 aC;

void main() {
  vec2 p = gl_VertexIndex == 0 ? aAB.xy : gl_VertexIndex == 1 ? aAB.zw : aC.xy;
  gl_Position = projectionMatrix*viewMatrix*vec4(p.x, 0., p.y, 1.);
}

