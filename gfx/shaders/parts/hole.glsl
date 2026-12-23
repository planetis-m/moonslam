// The walls of holes in the floor: `press` without shadow maps, which effects
// can't read.
#include "light.glsl"
#include "print.glsl"

struct Surf {
  vec3 P, N, V, L;
  float px;  // metres a pixel
  vec3 lit, shade;
  float h, dh;  // what the engraving counts, and its change a pixel
  float tone, dark, line, shut, shine, glow;
};

// `inked` is how much ink lies where the light falls.
vec3 press(Surf s, float inked) {
  float nl = dot(s.N, s.L), e;
  vec3 deep = s.shade*s.shade*.8 + s.shade*.08, col;
  if (gNight) {
    bool on = gEdge < 0. && nl > .05 && s.shut < .5;
    vec3 a = on ? nMid(s.lit) : nDark(s.lit), b = on ? nMoon(s.lit) : nMid(s.lit);
    e = engrave(s.h, s.dh, on ? .3 + .5*nl : .25*(1. - s.dark), uPrint.x);
    col = mix(mix(a, b, e), nDark(s.lit)*.6, s.line);
  } else {
    float on = clamp((nl - .1)/max(grad(nl), 2.5e-3) + .5, 0., 1.)*(1. - s.shut);
    e = engrave(s.h, s.dh, min(on > .5 ? inked : .14 + s.dark, .8), uPrint.x);
    col = mix(mix(s.shade, s.lit, on), mix(deep, mix(s.lit, s.shade, .86), on), e);
    col = mix(col, mix(deep*.7, s.shade*.5, on), s.line);
  }
  return mix(mix(col, mix(s.shade, WHITE, .7), s.shine), s.lit, s.glow);
}

vec3 press(Surf s) {
  return press(s, .14 + s.dark);
}

Surf bare(vec3 P, vec3 N, vec3 L) {
  Surf s;
  s.P = P;
  s.N = N;
  s.V = normalize(uCam.xyz - P);
  s.L = L;
  s.px = -dot(uCam.xyz - P, uLook.xyz)/uView.z;
  s.lit = s.shade = vec3(0.);
  s.h = 0.;
  s.dh = 1e-4;
  s.tone = s.dark = s.line = s.shut = s.shine = s.glow = 0.;
  return s;
}

void paint(inout Surf s, vec3 lit, vec3 shade, float k) {
  s.lit = mix(s.lit, lit, k);
  s.shade = mix(s.shade, shade, k);
}

Surf opened(vec3 P) {
  whichPrint(P);
  return bare(P, vec3(0., 1., 0.), mainLight(P));
}

