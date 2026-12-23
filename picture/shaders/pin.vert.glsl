// Small signs that face the eye: stars, eyes, wings.
#include "light.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 iA;
layout(location = 1) in vec4 iB;
layout(location = 2) in vec4 iC;
layout(location = 3) in vec4 iD;
layout(location = 4) in vec4 iE;
layout(location = 0) out vec2 vQ;
layout(location = 1) flat out vec4 vB;
layout(location = 2) flat out vec4 vC;
layout(location = 3) flat out vec4 vD;
layout(location = 4) flat out float vPx;

void main() {
  vec2 position = cornerOf();
  vec3 R = vec3(viewMatrix[0][0], viewMatrix[1][0], viewMatrix[2][0]),
      U = vec3(viewMatrix[0][1], viewMatrix[1][1], viewMatrix[2][1]), P = iA.xyz;
  int kind = int(iB.x + .5);
  float px = pixelAt(P), size = max(iA.w, iB.w*uView.w*px),
      room = 1.12 + 3.*uView.w*px/size;
  P += (R*iE.x + U*iE.y)*(size/iA.w);
  vec2 q = position*room;
  vQ = q;
  vB = iB;
  vC = iC;
  vD = iD;
  vPx = px/size;
  vec2 w = spin(vec2(q.x*iC.w, q.y), -iB.y)*size;
  if (kind == 11) {
    U = vec3(0., 1., 0.);
    vQ = position*vec2(6.*uView.w*px, size + 2.*px);
    w = vQ;
    vPx = px;
  }
  vec3 W = P + R*w.x + U*w.y;
  gl_Position = seenAt(W, W + normalize(uCam.xyz - W)*iD.w);
}

