// Areas of danger, outlines, chevrons, paths and torn rings on the ground.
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
layout(location = 2) flat out vec4 vA;
layout(location = 3) flat out vec4 vB;
layout(location = 4) flat out vec4 vC;
layout(location = 5) flat out vec4 vD;
layout(location = 6) flat out vec4 vE;
layout(location = 7) flat out vec4 vF;

void main() {
  vec2 position = cornerOf();
  int kind = int(iE.w + .5) & 31, shape = kind & 7;
  vec2 o = iA.xy, t = iA.zw, q;
  float r = iB.x, w = iB.y;
  float px = pixelAt(vec3(o.x, iD.w, o.y)), m = px*5.*uView.w;
  vec2 at = position*.5 + .5;
  if (shape == 4 || shape == 5) {
    vec2 d = t - o;
    float l = length(d);
    t = l > 1e-5 ? d/l : vec2(0., 1.);
    m += iE.x;
    q = mix(vec2(-m), vec2(m, l + m), at);
  } else if (shape == 2) q = mix(vec2(-w - m, -m), vec2(w + m, r + m), at);
  else if (shape == 1) {
    float c = cos(w), s = c > 0. ? sin(w) : 1.;
    q = mix(vec2(-r*s - m, min(r*c, 0.) - m), vec2(r*s + m, r + m), at);
  } else q = position*(r + m);
  vQ = q;
  vA = iA;
  vB = iB;
  vC = iC;
  vD = iD;
  vE = iE;
  vF = iF;
  vec3 P = onGround(vec4(o, t), q) + vec3(0., iD.w, 0.);
  vP = P.xz;
  gl_Position = seenAt(P, P + vec3(0., .07, 0.));
}

