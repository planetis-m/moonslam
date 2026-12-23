// Laika's arcs, paw, flames, bolts, leash, collar and burnt seams.
// aB.w is the kind plus 8 times how it lies: 0 flat along aB, 1 facing the eye
// along aB, 2 facing it from aA to aB, 3 flat from aA to aB.
#include "light.glsl"
#include "print.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 aA;
layout(location = 1) in vec4 aB;
layout(location = 2) in vec4 aP;
layout(location = 3) in vec4 aR;
layout(location = 4) in vec4 aC;
layout(location = 0) out vec2 vQ;
layout(location = 1) out vec3 vW;
layout(location = 2) flat out vec4 vP;
layout(location = 3) flat out vec4 vR;
layout(location = 4) flat out vec3 vD;
layout(location = 5) flat out vec3 vE;
layout(location = 6) flat out float vL;
layout(location = 7) flat out int vK;

void main() {
  int code = int(aB.w + .5), how = code >> 3;
  vec3 O = aA.xyz, X = aB.xyz, Y;
  float L = 0., px = pixelAt(O), m = aA.w + 7.*uView.w*px;
  vec2 q = cornerOf()*m;
  if (how > 1) {
    X -= O;
    L = max(length(X), 1e-3);
    X /= L;
    q.x = mix(-m, L + m, cornerOf().x*.5 + .5);
  }
  vec3 V = normalize(uCam.xyz - O - X*L*.5);
  if (how == 0 || how == 3) {
    X = normalize(vec3(X.x, 0., X.z));
    Y = vec3(X.z, 0., -X.x);
  } else if (how == 2) Y = normalize(cross(V, X));
  else facing(V, X, X, Y);
  vec3 W = O + X*q.x + Y*q.y, D = W + V*aC.z;
  if (D.y < .07) D += V*(.07 - D.y)/max(V.y, .05);
  vQ = q;
  vW = W;
  vP = aP;
  vR = aR;
  vL = L;
  vK = code & 7;
  vD = rgb24(aC.x);
  vE = rgb24(aC.y);
  gl_Position = seenAt(W, D);
}

