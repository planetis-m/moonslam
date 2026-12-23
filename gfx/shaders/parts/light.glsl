// Day or night at a point, and the lamps that matter there.
#include "sheet.glsl"
#include "noise.glsl"

float gLine, gAlong, gHole;
bool gNight;

void whichPrint(vec3 P) {
  gLine = uSweep.w < -.5 ? uSweep.z - length(P.xz - uSweep.xy)
      : dot(P.xz, uSweep.xy) - uSweep.z;
  if (uSweep.w > .5) {
    vec2 g = P.xz + uLook.xz*(.8*P.y/max(.4, -uLook.y));
    float a = dot(g, vec2(-uSweep.y, uSweep.x));
    gLine = dot(g, uSweep.xy) - uSweep.z + (zig(a*.9) - .5)*.9 + (zig(a*4.3 + 7.) - .5)*.3;
    gAlong = a;
  }
  gHole = -1e3;
  int n = int(uCount.y);
  for (int i = 0; i < n; i++) gHole = max(gHole, uShade[i].w - length(P.xz - uShade[i].xz));
  gNight = max(gLine, gHole) > 0.;
}

// The lights that matter at a place on the ground. A loop takes one after
// the other: for (uint m = lightsAt(p); m != 0u; m &= m - 1u) findLSB(m)
uint lightsAt(vec2 p) {
  // no light reaches beyond the squares
  ivec2 q = clamp(ivec2(floor(p*.25)) + ivec2(16, 10), ivec2(0), ivec2(31, 19));
  uint i = uint(q.y*32 + q.x);
  return uNear[i >> 3][(i >> 1) & 3u] >> ((i & 1u)*16u) & 0xffffu;
}

float gEdge = 1e3, gEdgeWarm = 1.;
vec2 gEdgeTo = vec2(0., 1.);

vec3 mainLight(vec3 P) {
  if (!gNight) return uSun.xyz;
  vec3 L = vec3(-.3, 1., -.2);
  float q = -9.;
  gEdge = 1e3;
  for (uint m = lightsAt(P.xz); m != 0u; m &= m - 1u) {
    int i = findLSB(m);
    vec4 l = uLight[i];
    if (l.w < .01) continue;
    vec3 d = l.xyz - P;
    float g = length(d.xz), e = g - l.w, k = 1. - g/l.w;
    if (e < gEdge) {
      gEdge = e;
      gEdgeWarm = uLightInk[i].x;
      gEdgeTo = d.xz;
    }
    if (k > q) {
      q = k;
      L = d;
    }
  }
  return normalize(L);
}

