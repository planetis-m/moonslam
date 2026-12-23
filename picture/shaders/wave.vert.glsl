// A rolling wave.
// One step around it by one step of its profile. iE: how high it has risen,
// first step, width of a step, step of the profile (negative: the dark line).
#include "light.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 iA;
layout(location = 1) in vec4 iB;
layout(location = 2) in vec4 iC;
layout(location = 3) in vec4 iD;
layout(location = 4) in vec4 iE;
layout(location = 0) out float vAng;
layout(location = 1) out float vR;
layout(location = 2) out vec3 vP;
layout(location = 3) out vec2 vS;
layout(location = 4) flat out vec4 vB;
layout(location = 5) flat out vec4 vC;
layout(location = 6) flat out vec4 vD;
layout(location = 7) flat out float vLine;
const vec4 CUT[15] = vec4[15](vec4(0., 0., .6306, .7761),
    vec4(-.16, .13, .7643, .6449), vec4(-.27, .32, .9417, .3363),
    vec4(-.31, .55, .9998, -.0222), vec4(-.26, .77, .8944, -.4472),
    vec4(-.12, .93, .609, -.7932), vec4(.02, .985, 1., -0.), vec4(-.12, 1.02, .0468, .9989),
    vec4(-.3, 1., -.3624, .932), vec4(-.48, .88, -.6668, .7452),
    vec4(-.68, .66, -.7526, .6585), vec4(-.9, .4, -.722, .6919),
    vec4(-1.14, .18, -.6114, .7913), vec4(-1.34, .06, -.4229, .9062),
    vec4(-1.5, .012, -.2873, .9578));

void main() {
  vec2 e = cornerOf()*.5 + .5;
  bool thin = iE.w < 0.;
  float row = (thin ? -iE.w - 1. : iE.w) + e.y;
  vec4 c = CUT[int(row + .5)];
  bool full = iB.y > 3.1;
  float half_ = full ? PI : iB.y;
  vAng = ((iE.y + e.x*iE.z)*2. - 1.)*half_;
  float k = iE.x*(full ? 1. : smoothstep(0., 1., (half_ - abs(vAng))*iB.x/max(1.6, iB.w)));
  vR = max(iB.x + c.x*iB.w*mix(.25, 1., k), 0.);
  vec2 t = iA.zw, d = t*cos(vAng) + vec2(t.y, -t.x)*sin(vAng);
  vec3 n = normalize(vec3(d.x*c.z, c.w, d.y*c.z)),
      P = vec3(iA.x + d.x*vR, c.y*iB.z*k + .01, iA.y + d.y*vR);
  vS = vec2(row*2., c.y);
  vB = iB;
  vC = iC;
  vD = iD;
  vLine = thin ? 1. : 0.;
  if (thin) P += n*pixelAt(P)*1.5*uView.w;
  vP = P;
  gl_Position = seenAt(P, P + vec3(0., thin ? .02 : .06, 0.));
}

