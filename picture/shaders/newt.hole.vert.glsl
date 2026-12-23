// The hole that a slab of the floor leaves, for Newt.
// iA: place, size, turn; iB: depth, how far it has closed, 1 if the piece of
// floor lies in it, so that only the crack shows.
#include "light.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 iA;
layout(location = 1) in vec4 iB;
layout(location = 0) out vec3 vP;
layout(location = 1) flat out vec4 vA;
layout(location = 2) flat out vec4 vB;

void main() {
  vec2 q = cornerOf()*iA.z*1.05;
  vA = iA;
  vB = iB;
  vP = vec3(iA.x + q.x, 0., iA.y + q.y);
  gl_Position = seenAt(vP, vec3(vP.x, .03, vP.z));
}

