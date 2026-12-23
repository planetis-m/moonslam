// Strokes of a brush, flames, beams and wedges.
#include "light.glsl"
#include "print.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 aA;
layout(location = 1) in vec4 aB;
layout(location = 2) in vec4 aTa;
layout(location = 3) in vec4 aTb;
layout(location = 4) in vec4 aHow;
layout(location = 5) in vec4 aMore;
layout(location = 6) in vec4 aC;
layout(location = 0) out vec4 vQ;
layout(location = 1) out vec2 vR;
layout(location = 2) flat out vec4 vHow;
layout(location = 3) flat out vec4 vMore;
layout(location = 4) flat out vec4 vTurn;
layout(location = 5) flat out vec3 vA;
layout(location = 6) flat out vec3 vB;
layout(location = 7) flat out vec3 vC;
layout(location = 8) flat out vec3 vD;
layout(location = 9) flat out float vShort;

vec2 seen(vec3 w, vec3 D, vec3 V) {
  vec2 p = vec2(dot(w, normalize(D - V*dot(D, V))), dot(w, normalize(cross(D, V))));
  return p/max(length(p), 1e-5);
}

void main() {
  vec2 position = cornerOf();
  float e = position.x*.5 + .5, W = aHow.x,
      px = max(dot(mix(aA.xyz, aB.xyz, e) - uCam.xyz, uLook.xyz), .1)/uView.z;
  int flags = int(aHow.w + .5);
  vec3 G = aB.xyz - aA.xyz, D = (flags & 48) != 0
      ? normalize(G) : normalize(mix(aTa.xyz, aTb.xyz, e));
  float long_ = max(length(G), 1e-4), side = W*(aHow.y > .5 && aHow.y < 1.5 ? 1.25 : 1.1)
      + 5.*uView.w*px, over_ = e < .5 ? ((flags & 1) != 0 ? -side : 0.)
      : ((flags & 2) != 0 ? side : 0.);
  vec3 P = mix(aA.xyz, aB.xyz, e) + G/long_*over_, V = normalize(uCam.xyz - P),
      S = (flags & 4) != 0 ? vec3(-D.z, 0., D.x) : normalize(cross(D, V));
  vQ = vec4(mix(aA.w, aB.w, e) + over_, position.y*side,
      mix(aTa.w, aTb.w, e), dot(S, normalize(cross(vec3(0., 1., 0.), V)))*-.55
      + dot(S, vec3(0., 1., 0.))*.83);
  vR = vec2((e < .5 ? 0. : long_) + over_, long_);
  vHow = aHow;
  vMore = aMore;
  vTurn = vec4(0.);
  vShort = 1.;
  if ((flags & 48) != 0) {
    vec3 U = normalize(uCam.xyz - aA.xyz), Z = normalize(uCam.xyz - aB.xyz);
    vTurn = vec4(seen(aTa.xyz, D, U), seen(aTb.xyz, D, Z));
    vShort = sqrt(max(1. - pow(dot(D, V), 2.), .01));
  }
  vA = rgb24(aC.x);
  vB = rgb24(aC.y);
  vC = rgb24(aC.z);
  vD = rgb24(aC.w);
  vec3 X = P + S*vQ.y;
  gl_Position = seenAt(X, X + V*.12);
}

