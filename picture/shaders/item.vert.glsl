// What only items show: flames, jets, the keys and the shadow of a piano, a sip.
#include "light.glsl"
#include "print.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 aA;
layout(location = 1) in vec4 aB;
layout(location = 2) in vec4 aP;
layout(location = 0) out vec2 vQ;
layout(location = 1) flat out vec4 vP;
layout(location = 2) flat out vec2 vHow;

void main() {
  vec2 position = cornerOf();
  vec3 O = aA.xyz, X, Y, W;
  vec2 q = position;
  int kind = int(aB.w + .5);
  vHow = vec2(aB.w, aA.w);
  vP = aP;
  float lift = .1;
  if (kind == 0) {
    vec3 V = normalize(uCam.xyz - O);
    facing(V, X, Y);
    q = vec2(q.x*.8, .56 + q.y*.8);
    W = O + (X*q.x + Y*q.y)*aA.w*min(aP.x, 1.);
  } else if (kind == 4) {
    Y = aB.xyz;
    X = cross(Y, normalize(uCam.xyz - O));
    X /= max(length(X), .1);
    q = vec2(q.x*.36, .5 + q.y*.62);
    W = O + (X*q.x + Y*q.y)*aA.w;
  } else if (kind == 1) {
    X = vec3(aB.x, 0., aB.y);
    Y = vec3(-aB.y, 0., aB.x);
    q *= .78;
    W = O + (X*q.x + Y*q.y)*aA.w;
  } else if (kind == 3) {
    X = aB.xyz;
    Y = cross(normalize(uCam.xyz - O), X);
    Y /= max(length(Y), .1);
    q *= vec2(1.15, .44);
    W = O + (X*q.x + Y*q.y)*aA.w;
  } else {
    vec3 D = aB.xyz - O;
    float l = max(length(D), .01);
    vec3 M = O + D*.5, V = normalize(uCam.xyz - M);
    D /= l;
    Y = normalize(cross(V, D));
    q = vec2(q.x*(l*.5 + .1), q.y*(.12*l + .2));
    W = M + D*q.x + Y*q.y;
    q.x += l*.5;
    vHow.y = l;
    lift = 1.2;
  }
  vQ = q;
  vec3 N = kind == 0 ? O + X*q.x*aA.w + vec3(0., max(q.y, .1)*aA.w, 0.) : W;
  gl_Position = seenAt(W, N + normalize(uCam.xyz - N)*lift);
}

