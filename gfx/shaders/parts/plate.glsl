// The start of every surface shader: `surf()` fills a Surf from the shape's own
// ink data, `finish()` adds what all surfaces share.
#include "light.glsl"
#include "ink.glsl"
#include "press.glsl"
#define FIRST_BUFFER 2
#include "instance.glsl"
layout(location = 0) in vec3 vP;
layout(location = 1) in vec3 vN;
layout(location = 2) in vec3 vG;
layout(location = 3) in vec3 vQ;  // where the point was before it moved
layout(location = 4) in vec3 vO;  // its normal then
layout(location = 5) in vec3 vLit;
layout(location = 6) in vec3 vShade;
layout(location = 7) in vec4 vX;
layout(location = 8) in vec4 vK;  // ink, part, hollow, worn edge
layout(location = 9) flat in int vWho;
layout(location = 0) out vec4 oCol;
#include "glimpse.glsl"

void ink(inout Surf s, int m) {
  s.lit = uInks(m*2);
  s.shade = uInks(m*2 + 1);
}

void draw(inout Surf s, float k) {
  s.line = max(s.line, k);
}

void dye(inout Surf s, int m, float k) {
  paint(s, uInks(m*2), uInks(m*2 + 1), k);
}

Surf surf() {
  gWho = vWho;
  vec4 material = instances[gWho].material;
  Surf s;
  s.P = gAt = vP;
  s.N = normalize(vN);
  if (!gl_FrontFacing) s.N = -s.N;
  vec3 d = uCam.xyz - vP;
  float z = -dot(d, uLook.xyz);
  s.V = normalize(d);
  s.px = z/uView.z;
  whichPrint(vP);
#ifndef CHEAP
  s.L = mainLight(vP);
#endif
  s.h = vX.x;
  s.dh = perPixel(vG, s.N, s.V, s.px);
  s.lit = vLit;
  s.shade = vShade;
  s.tone = 0.;
  s.dark = (1. - vK.z)*.55;
  s.line = 0.;
  s.soft = 0.;
  s.shut = 0.;
  s.self = instances[gWho].state.x;
  s.rays = material.z;
  s.lift = material.x;
  s.calm = material.y;
  s.spec = WHITE;
  s.shine = 0.;
  s.glow = material.w;
#ifndef CHEAP
  {
    float g = max(grad(vX.y), s.px*.5);
    s.line = fill(vX.y - g*1.1, g);
    s.shine = .9*fill(.6 - vK.w/255., grad(vK.w/255.));
  }
#endif
  return s;
}

// The surface in two flat tones, before it is painted.
vec3 under(Surf s) {
  vec3 lit = vLit, shade = vShade;
  if (gNight) {
    shade = mix(nMid(lit), shade, s.lift);
    lit = mix(nMoon(lit), lit, s.lift);
  }
  return mix(shade, lit, step(.1, dot(s.N, mainLight(s.P))));
}

void finish(Surf s, vec3 col) {
  col = borders(s, col);
  float flash = instances[gWho].state.y;
  vec4 wet = instances[gWho].wet;
  if (flash > 0. || wet.y < 9.) {
    if (grad(s.h) < s.dh*.01) {
      s.h = dot(vP, vec3(.3, 1., .2));
      s.dh = grad(s.h);
    }
    float l = max(s.line, engrave(s.h, s.dh,
        .06 + .62*sat(.55 - dot(s.N, vec3(-.33, .8, .5))), uPrint.x));
    col = mix(col, mix(WHITE, INK, l), flash);
    if (wet.y < 9.) {
      vec3 base = WHITE;
      if (wet.x < 0.) base = under(s);
      vec2 p = vec2(gl_FragCoord.x, uView.y - gl_FragCoord.y)/uView.y;
      float k = sat((wet.y - length(p - wet.zw))*3.4 + (vn(p*7.) - .5)*.5);
      col = mix(mix(base, INK, l*abs(wet.x)),
          col, engrave(s.h + .37, s.dh, k, uPrint.x*1.5));
    }
  }
  float a = 1.;
#ifdef GHOST
  vec4 ghost = instances[gWho].ghost;
  if (ghost.x > 0.) {
    float keep = gInk*(ghost.y > .5 ? glimpse(vP) : .85);
    a = mix(max(engrave(s.h + .37, s.dh, 1. - ghost.x, uPrint.x*1.3), keep), keep, ghost.x);
    col = mix(col, gNight ? vec3(.78, .74, 1.) : s.shade*.45 + vec3(.05, .01, .08),
        min(1., ghost.x*1.5)*step(.02, keep));
  }
  if (ghost.z > 0.) {
    a *= 1. - .58*ghost.z;
    col = mix(col, gNight ? vec3(.62, .66, 1.) : vec3(.96, .97, 1.), .26*ghost.z);
  }
#endif
  oCol = vec4(col, a);
}

