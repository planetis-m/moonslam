// The vertex side of an effect: where a square of it lies, and its depth.
#include "corner.glsl"

vec4 seenAt(vec3 W, vec3 Z) {
  mat4 M = projectionMatrix*viewMatrix;
  vec4 C = M*vec4(W, 1.), D = M*vec4(Z, 1.);
  return vec4(C.xy, D.z/D.w*C.w, C.w);
}

// Metres a pixel at `P`.
float pixelAt(vec3 P) {
  return max(dot(P - uCam.xyz, uLook.xyz), 1.)/uView.z;
}

// What is right and what is up for a picture that is seen along `V`.
void facing(vec3 V, out vec3 R, out vec3 U) {
  R = normalize(cross(vec3(0., 1., 0.), V));
  U = cross(V, R);
}

// The same, but turned so that its right points along `D` on the screen.
void facing(vec3 V, vec3 D, out vec3 X, out vec3 Y) {
  vec3 R, U;
  facing(V, R, U);
  vec2 q = normalize(vec2(dot(D, R), dot(D, U)) + vec2(1e-5, 0.));
  X = R*q.x + U*q.y;
  Y = U*q.x - R*q.y;
}

// `q` on the ground, y the way that `at.zw` leads from the place `at.xy`.
vec3 onGround(vec4 at, vec2 q) {
  return vec3(at.x + at.z*q.y + at.w*q.x, 0., at.y + at.w*q.y - at.z*q.x);
}

