// The letters of WHAM, THOOM and BONG.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;
layout(location = 0) in vec2 vQ;
layout(location = 1) flat in vec4 vI;
layout(location = 2) flat in vec3 vA;
layout(location = 3) flat in vec3 vB;

float S(vec2 p, float ax, float ay, float bx, float by) {
  vec2 a = vec2(ax, ay), e = vec2(bx, by) - a, q = p - a;
  float l = length(e);
  e /= l;
  vec2 r = vec2(dot(q, e) - l*.5, dot(q, vec2(-e.y, e.x)));
  r = abs(r) - vec2(l*.5 + .07, .165);
  return length(max(r, 0.)) + min(max(r.x, r.y), 0.);
}

float glyph(int c, vec2 p) {
  float d = 9.;
  if (c == 0) {
    d = min(S(p, -.42, -.6, .02, .62), min(S(p, .02, .62, .44, -.6),
        S(p, -.22, -.18, .26, -.2)));
  } else if (c == 1) {
    d = min(S(p, -.34, -.6, -.3, .6), min(abs(length((p - vec2(-.02, .28))*vec2(.95, 1.))
        - .32) - .155, abs(length((p - vec2(.02, -.28))*vec2(.9, 1.)) - .34) - .155));
    d = max(d, -.5 - p.x);
  } else if (c == 2) {
    d = abs(length(p*vec2(1.05, .8)) - .48) - .175;
    d = max(d, min(p.x - .06, min(p.y + .1, .3 - p.y)));
    d = min(d, S(p, .1, -.08, .42, -.1));
  } else if (c == 3) {
    d = min(S(p, -.38, -.6, -.34, .6), min(S(p, .36, -.6, .4, .6),
        S(p, -.36, .02, .38, 0.)));
  } else if (c == 4) {
    d = min(S(p, -.36, -.6, -.32, .6), min(S(p, -.28, -.04, .4, .6),
        S(p, -.1, .1, .42, -.6)));
  } else if (c == 5) {
    d = min(min(S(p, -.48, -.6, -.42, .6), S(p, .42, .6, .48, -.6)),
        min(S(p, -.42, .56, 0., -.12), S(p, 0., -.12, .42, .56)));
  } else if (c == 6) {
    d = min(S(p, -.38, -.6, -.36, .6), min(S(p, .36, -.6, .38, .6),
        S(p, -.36, .56, .36, -.56)));
  } else if (c == 7) {
    d = abs(length(p*vec2(1.08, .8)) - .48) - .175;
  } else if (c == 8) {
    d = min(S(p, -.34, -.6, -.3, .6), min(max(abs(length(p - vec2(-0., .26)) - .33) - .155,
        -.45 - p.x), S(p, -.02, -.04, .4, -.6)));
  } else if (c == 9) {
    d = min(S(p, -.44, .56, .44, .6), S(p, 0., .52, -.03, -.6));
  } else if (c == 10) {
    d = min(min(S(p, -.52, .6, -.3, -.6), S(p, .52, .6, .3, -.6)),
        min(S(p, -.3, -.56, 0., .2), S(p, 0., .2, .3, -.56)));
  } else {
    d = min(cap(p, vec2(.03, .56), vec2(-.02, -.12), .19, .09),
        length(p - vec2(-.03, -.52)) - .15);
  }
  return d;
}

void main() {
  vec2 p = vQ;
  paper(p);
  int c = int(vI.x + .5);
  float d = glyph(c, p), e = glyph(c, p - vec2(.055, -.075));
  vec4 o = vec4(0.);
  rim(o, INK, min(d, e), 3.2);
  lay(o, vB, e);
  rim(o, INK, d, 1.6);
  lay(o, PAPER, d);
  lay(o, vA, max(d + .035, p.y - .1 - .05*zig(p.x*9.)));
  if (o.a < .004) discard;
  oCol = o;
}

