// Drawn shapes that burst and vanish, or are held.
#include "light.glsl"
#include "print.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 aAt;
layout(location = 1) in vec4 aX;
layout(location = 2) in vec4 aY;
layout(location = 3) in vec4 aHow;
layout(location = 4) in vec4 aMore;
layout(location = 5) in vec4 aC;
layout(location = 0) out vec2 vQ;
layout(location = 1) flat out vec4 vHow;
layout(location = 2) flat out vec3 vA;
layout(location = 3) flat out vec3 vB;
layout(location = 4) flat out vec3 vC;
layout(location = 5) flat out vec3 vD;
layout(location = 6) flat out int vKind;

void main() {
  vec2 position = cornerOf();
  float k = aHow.y > 0. ? (uClock - aAt.w)/aHow.y : aHow.z, r = aHow.x;
  int kind = int(aX.w + .5);
  gl_Position = vec4(2., 2., 2., 1.);
  vQ = vec2(0.);
  vHow = vec4(k, aHow.w, aY.w, aMore.x);
  vKind = kind;
  vA = rgb24(aC.x);
  vB = rgb24(aC.y);
  vC = rgb24(aC.z);
  vD = rgb24(aC.w);
  if (k < 0. || k > 1. || r < .001) return;
  if (kind >= 8 && kind != 13) {
    vC = mix(vA, vC, k);
    vA = mix(vB, vA, .4 + .6*k);
  }
  vec3 P = aAt.xyz + aX.xyz*aMore.w*outq(k), V = normalize(uCam.xyz - P), X, Y;
  facing(V, X, Y);
  if (dot(aY.xyz, aY.xyz) > .01) {
    X = aX.xyz;
    Y = aY.xyz;
  } else if (kind != 3 && dot(aX.xyz, aX.xyz) > .01) facing(V, aX.xyz, X, Y);
  X *= aMore.y;
  Y /= aMore.y;
  float px = dot(P - uCam.xyz, uLook.xyz)/uView.z, room = 1.12 + 5.*uView.w*px/r;
  if (kind >= 8) room += .35;
  if (kind == 6) room = max(room, aMore.x*1.12);
  vQ = position*room;
  vec3 W = P + (X*vQ.x + Y*vQ.y)*r;
  vec3 e = normalize(uCam.xyz - W), N = W + V*aMore.z;
  if (N.y < .1) N += e*(.1 - N.y)/max(e.y, .05);
  gl_Position = seenAt(W, N);
}

