// Figures in the scene pass. SKIN bends them with their bones, CHEAP works out
// light and shadow for all of it.
#include "light.glsl"
#ifdef CHEAP
layout(set = 0, binding = 0) uniform sampler2D uSunDepth;
#define FIRST_BUFFER 1
#else
#define FIRST_BUFFER 0
#endif
layout(location = 0) out vec3 vP;
layout(location = 1) out vec3 vN;
layout(location = 2) out vec3 vG;
layout(location = 3) out vec3 vQ;
layout(location = 4) out vec3 vO;
layout(location = 5) out vec3 vLit;
layout(location = 6) out vec3 vShade;
layout(location = 7) out vec4 vX;
layout(location = 8) out vec4 vK;
layout(location = 9) flat out int vWho;
#ifndef CHEAP
layout(location = 13) flat out vec4 vExtra;  // for the looks of a family
#define HAS_EXTRA
#endif
#ifdef CHEAP
layout(location = 10) flat out vec4 vEasy;
#endif
#include "instance.glsl"
#include "vertex.glsl"

void main() {
  gWho = WHO;
  vWho = gWho;
#ifndef CHEAP
  vExtra = vec4(0.);
#endif
  vQ = aPosition;
  vO = aN.xyz;
  vX = aX;
  vK = vec4(aM.x, aM.y, aG.w, aM.w);
  int m = int(aMat.x)*2;
  vLit = uInks(m);
  vShade = uInks(m + 1);
  vec3 p, n, g;
  standing(p, n, g);
  vP = p;
  vN = n;
  vG = g;
#ifdef CHEAP
  vec3 B = gBase + vec3(0., instances[gWho].ghost.w, 0.);
  whichPrint(B);
  vec3 L = mainLight(B);
  float far = 0.;
  if (!gNight) {
    vec3 c = (uSunM*vec4(B, 1.)).xyz;
    if (all(lessThan(abs(c.xy - .5), vec2(.499))))
      far = step(texelFetch(uSunDepth, ivec2(c.xy*uSunMap.x), 0).r, c.z - .05/uSunMap.w);
  }
  // The length says how warm the light is.
  vEasy = vec4(L*(1. + gEdgeWarm), gNight ? (gEdge < 0. && gHole < 0.
      ? 2. + clamp(-gEdge/14., 0., .99) : 4.) : far);
#endif
  gl_Position = projectionMatrix*viewMatrix*vec4(vP, 1.);
}

