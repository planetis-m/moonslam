// The crabs' ropes to the moon and the ring they are fast to.
// Each stretch is a strip that faces the eye, which rope.frag.glsl rounds.
// iE: how much is solid, for the pen, which stretch, which rope plus 4 for the copy
// that fades.
#include "light.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 iA;
layout(location = 1) in vec4 iB;
layout(location = 2) in vec4 iC;
layout(location = 3) in vec4 iD;
layout(location = 4) in vec4 iE;
layout(location = 0) out vec3 vQ;  // on the rope's middle line
layout(location = 1) out vec3 vT;  // along it
layout(location = 2) out vec3 vRef;
layout(location = 3) out vec4 vRope;  // out from the middle in radii, metres, fade, which
layout(location = 4) out vec2 vR;  // radius, how fast the strands turn

void main() {
  vec2 c = cornerOf();
  int k = int(iE.w) & 3;
  bool ghost = iE.w > 3.5;
  float t = (iE.z + step(0., c.y))/63., s, r, turns, fade = 0.;
  vec4 A = iA, B = iB, C = iC, D = iD;
  vec3 q, T, ref;
  if (k == 3) {
    vec3 X = normalize(cross(B.xyz, vec3(0., 0., 1.))), Z = cross(X, B.xyz);
    float b = t*TAU;
    q = A.xyz + (X*cos(b) + Z*sin(b))*B.w;
    T = Z*cos(b) - X*sin(b);
    s = b*B.w;
    r = A.w;
    ref = B.xyz;
    turns = 0.;
  } else {
    float high = smoothstep(45., 75., uCam.y),
        whole = max(high, smoothstep(-.78, -.66, uLook.y));
    if (ghost) {
      fade = t;
      t = mix(mix(iE.x, B.w, t), 1., whole);
    } else t = pow(t, 1.25)*mix(iE.x, 1., whole);
    r = A.w*mix(1., 1.5, high);
    turns = mix(1.75, .7, high)/(max(A.w, 1e-3)*TAU);
    vec3 a0 = C.xyz - A.xyz, a1 = B.xyz - C.xyz;
    q = mix(mix(A.xyz, C.xyz, t), mix(C.xyz, B.xyz, t), t);
    T = mix(a0, a1, t);
    s = (length(a0) + 4.*length(mix(a0, a1, t*.5)) + length(T))*t/3.;
    float knot = smoothstep(D.x - 1.3, D.x - .7, s)*(1. - .6*smoothstep(D.x - .5, D.x, s));
    r *= mix(1. - .45*fade, 1. + .9*knot, whole);
    ref = k == 2 ? vec3(0., 0., 1.) : vec3(1., 0., 0.);
    vec3 N = normalize(cross(T, ref));
    float o = 1./(1. + s*s*.03);
    q += ref*D.w*(sin(s*1.05 + .9) - .783)*o;
    T = normalize(T) + ref*D.w*cos(s*1.05 + .9)*1.05*o;
    q += N*(C.w*sin(uClock*47. + s*1.3)*min(s*.4, 1.) + D.z*exp(-pow((s - D.y)*.5, 2.)));
  }
  T = normalize(T);
  vec3 V = normalize(uCam.xyz - q), W = normalize(cross(T, V)), F = cross(W, T);
  float px = -dot(uCam.xyz - q, uLook.xyz)/uView.z, wide = r > 0. ? r + 3.*px*uView.w : 0.;
  vQ = q;
  vT = T;
  vRef = ref;
  vRope = vec4(c.x*wide/max(r, 1e-4), s, fade, float(k));
  vR = vec2(r, turns);
  gl_Position = seenAt(q + W*c.x*wide, q + W*c.x*wide + F*r);
}

