// Nox's night, jaws and slits on the ground, the claws and the mark's eye.
#include "light.glsl"
#include "effect.glsl"
#include "print.glsl"
layout(location = 0) in vec4 aA;
layout(location = 1) in vec4 aX;
layout(location = 2) in vec4 aY;
layout(location = 3) in vec4 aP;
layout(location = 4) in vec4 aC;
layout(location = 0) out vec2 vQ;
layout(location = 1) out vec3 vW;
layout(location = 2) flat out vec4 vP;
layout(location = 3) flat out vec4 vX;
layout(location = 4) flat out vec4 vY;
layout(location = 5) flat out vec3 vL;
layout(location = 6) flat out vec3 vS;

void main() {
  int kind = int(aX.w + .5);
  vec3 O = aA.xyz, X = aX.xyz, Y = aY.xyz, V = normalize(uCam.xyz - O);
  if (kind == 0) {
    X = vec3(1., 0., 0.);
    Y = vec3(0., 0., 1.);
  } else if (dot(Y, Y) < .01) {
    if (dot(X, X) > .01) facing(V, X, X, Y);
    else facing(V, X, Y);
  }
  float px = pixelAt(O);
  vec2 q = cornerOf()*(aA.w + 6.*uView.w*px);
  vec3 W = O + X*q.x + Y*q.y;
  vQ = q;
  vW = W;
  vP = aP;
  vX = aX;
  vY = aY;
  vL = rgb24(aC.x);
  vS = rgb24(aC.y);
  gl_Position = seenAt(W, kind == 0 ? W : kind < 3 ? W + vec3(0., .07, 0.) : W + V*aC.w);
  if (kind == 0) gl_Position.z -= 1.2e-4*gl_Position.w;
}

