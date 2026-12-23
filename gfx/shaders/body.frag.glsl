// Figures in the scene pass: a look's paint, engraved by its light. GHOST lets them
// fade, CHEAP takes light and shadow per figure.
#include "plate.glsl"
#ifndef CHEAP
layout(location = 13) flat in vec4 vExtra;
#endif
@LOOKHEAD
#ifdef CHEAP
layout(location = 10) flat in vec4 vEasy;

vec3 easy(Surf s) {
  vec3 L = normalize(vEasy.xyz);
  float w = vEasy.w, nl = dot(s.N, L), lit =
      clamp((nl - T0)/max(grad(nl), 2.5e-3) + .5, 0., 1.), T = uPrint.x, loud = voice(s);
  vec3 a = s.lit, b = s.shade, c = deeper(s.shade);
  float k;
  if (w < 1.5) {
    lit *= 1. - step(.5, w);
    k = lit > .5 ? s.tone : .14 + s.dark;
  } else if (w < 3.5) {
    float v = fract(w), warm = length(vEasy.xyz) - 1.;
    a = mix(mix(nMid(s.lit), nEmber(s.lit), warm),
        mix(nMoon(s.lit), nWarm(s.lit), warm), .45 + .55*sat(v*2.));
    b = mix(nMid(s.lit), nEmber(s.lit), warm);
    c = nDark(s.lit);
    if (s.lift > 0.) {
      a = mix(a, s.lit, s.lift);
      b = mix(b, s.shade, s.lift);
    }
    k = lit > .5 ? s.tone : .16 + s.dark;
  } else {
    lit = 0.;
    b = nDark(s.lit);
    c = nMid(s.lit);
    if (s.lift > 0.) {
      b = mix(b, s.shade*vec3(.46, .4, .62) + vec3(.035, .02, .11), s.lift);
      c = mix(c, s.shade, s.lift);
    }
    k = .16 + .14*sat(nl);
  }
  float e = engrave(s.h, s.dh, min(k, .8), T);
  gInk = max(e, s.line);
  vec3 col = mix(b, a, lit);
  col = mix(col, lit > .5 ? mix(a, b, .8) : c, e*loud);
  col = mix(col, c*.6, s.line*loud);
  return mix(col, s.spec, s.shine*lit*loud);
}

#endif

void main() {
  Surf s = surf();
#ifdef CHEAP
  s.L = normalize(vEasy.xyz);
#endif
  int m = int(vK.x + .5), id = int(vK.y + .5);
  @DETAIL
  vec3 col;
  @OWN
  finish(s, col);
}

