// Sparks, dust, leaves and other bits that fly.
// Here they fly: from where, how fast and since when is all that is sent.
#include "light.glsl"
#include "print.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 aP;
layout(location = 1) in vec4 aV;
layout(location = 2) in vec4 aS;
layout(location = 3) in vec4 aK;
layout(location = 4) in vec4 aC;
layout(location = 0) out vec2 vQ;
layout(location = 1) flat out vec3 vA;
layout(location = 2) flat out vec3 vS;
layout(location = 3) flat out vec4 vI;

void main() {
  vec2 position = cornerOf();
  float t = uClock - aP.w, k = t/aV.w, g = aS.z, air = aS.w;
  int look = int(aK.x + .5);
  gl_Position = vec4(2., 2., 2., 1.);
  vQ = vec2(0.);
  vI = vec4(0.);
  vA = vS = vec3(0.);
  if (t < 0. || k >= 1.) return;
  float slow = exp(-air*t), e = air > .01 ? (1. - slow)/air : t;
  vec3 P = aP.xyz + aV.xyz*e, v = aV.xyz*slow;
  P.y -= air > .01 ? g*(t - e)/air : .5*g*t*t;
  v.y -= g*e;
  float s = mix(aS.x, aS.y, outq(k))*min(1., .45 + t*22.)*(1. - inq((k - .45)/.55)),
      px = dot(P - uCam.xyz, uLook.xyz)/uView.z;
  float low = aK.w > .5 ? s*.5 : -1e3;
  if (P.y < low) {
    P.y = low;
    v.y = 0.;
  }
  bool late = k > .3 + .4*fract(aK.y*.618);
  vA = rgb24(late ? aC.z : aC.x);
  vS = rgb24(late ? aC.w : aC.y);
  vec3 V = normalize(uCam.xyz - P), R, U, X, Y;
  facing(V, R, U);
  float flip = 1., room = 1. + 3.*uView.w*px/max(s, 1e-3);
  if (look == 1) {
    float l = length(v);
    X = v/max(l, 1e-3);
    Y = normalize(cross(X, V));
    X *= 1.6 + min(l, 12.)*.34;
  } else {
    float a = aK.y*2.4 + aK.z*t;
    if (look == 8) a = sin(aK.y)*.3;
    if (look == 3 || look == 9) a = sin(aK.y*2.4)*.5;
    if (look == 5) {
      P += (R*sin(t*5. + aK.y) + U*.3*cos(t*3.7 + aK.y))*.16*min(1., t*3.);
    }
    float c = cos(a), q = sin(a);
    X = R*c + U*q;
    Y = U*c - R*q;
    if (look == 5 || look == 6) {
      flip = cos(aK.z*1.3*t + aK.y*1.7);
      Y *= sign(flip)*max(abs(flip), .16);
    }
  }
  vQ = position*room;
  vec3 W = P + (X*vQ.x + Y*vQ.y)*s;
  gl_Position = seenAt(W, W + V*.35);
  vI = vec4(float(look), aK.y, k, flip);
  if (s/px < .5) gl_Position = vec4(2., 2., 2., 1.);
}

