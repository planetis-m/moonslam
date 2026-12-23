// Thump's rings on the ground: beats, the hand that announces an encore, jagged rings.
// A ring comes in pieces. iF: where this one starts and how wide it is, of 0..1.
#include "light.glsl"
#include "effect.glsl"
layout(location = 0) in vec4 iA;
layout(location = 1) in vec4 iB;
layout(location = 2) in vec4 iC;
layout(location = 3) in vec4 iD;
layout(location = 4) in vec4 iE;
layout(location = 5) in vec4 iF;
layout(location = 0) out vec2 vQ;
layout(location = 1) out vec2 vP;
layout(location = 2) flat out vec4 vB;
layout(location = 3) flat out vec4 vC;
layout(location = 4) flat out vec4 vD;
layout(location = 5) flat out vec4 vE;

void main() {
  vec2 e = cornerOf()*.5 + .5;
  float px = pixelAt(vec3(iA.x, 0., iA.y)), m = px*7.*uView.w + .03,
      in_ = max(iB.x - iB.z - m, 0.), h = min(iB.y + 2.*m/max(in_, .5), PI),
      a = ((iF.x + e.x*iF.y)*2. - 1.)*h;
  vec2 t = int(iC.w + .5) == 1 ? normalize(uLook.xz) : iA.zw,
      q = vec2(sin(a), cos(a))*(e.y > .5 ? (iB.x + m)/cos(h*iF.y) : in_*.998);
  vQ = q;
  vB = iB;
  vC = iC;
  vD = iD;
  vE = iE;
  vec3 P = onGround(vec4(iA.xy, t), q);
  vP = P.xz;
  gl_Position = seenAt(P, vec3(P.x, .07, P.z));
}

