// The light that Digby's headlamp throws on the ground, by night.
// One triangle of it. iA: the lamp's place, its heading, how bright. iB: the two
// far corners.
#include "light.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 iA;
layout(location = 1) in vec4 iB;
layout(location = 0) out vec2 vW;
layout(location = 1) flat out vec4 vL;

void main() {
  vec2 c = cornerOf(), p = c.x < 0. ? (c.y < 0. ? iA.xy : iB.zw)
      : (c.y < 0. ? iB.xy : iB.zw);
  vW = p;
  vL = iA;
  gl_Position = seenAt(vec3(p.x, 0., p.y), vec3(p.x, .03, p.y));
}

