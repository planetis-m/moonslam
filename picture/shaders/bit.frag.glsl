// Sparks, dust, leaves and other bits that fly.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;
layout(location = 0) in vec2 vQ;
layout(location = 1) flat in vec3 vA;
layout(location = 2) flat in vec3 vS;
layout(location = 3) flat in vec4 vI;

void main() {
  vec2 p = vQ;
  vec4 c = vec4(0.);
  int look = int(vI.x + .5);
  paper(p);
  float seed = vI.y, k = vI.z, small = clamp(.16/PIX.y, .35, 1.);
  float w = 1.7*small, d, e;
  switch (look) {
    case 0:
      d = length(p) - .84;
      rim(c, INK, d, w);
      lay(c, vS, d);
      lay(c, vA, max(d, length(p - vec2(-.16, .22)) - .74));
      break;
    case 1:
      d = abs(p.y) - .8*(p.x < .55 ? (p.x + 1.)/1.55 : (1. - p.x)/.45)
          + max(-1. - p.x, 0.)*7.;
      rim(c, INK, d, w);
      lay(c, vA, d);
      lay(c, PAPER, max(d + .34, -.15 - p.x));
      break;
    case 2:
      d = star(p, 4., 1., .34);
      rim(c, INK, d, w);
      lay(c, vA, d);
      lay(c, PAPER, star(p, 4., .62, .22));
      break;
    case 3:
    case 9:
      {
        float n = look == 3 ? 5. : 3.;
        d = 9.;
        e = 9.;
        for (float i = 0.; i < n; i++) {
          vec2 o = h2(vec2(i + 2., seed));
          float a = TAU*(i + .5*o.x)/n, r = (look == 3 ? .4 : .46) + .14*o.y;
          vec2 q = p - vec2(cos(a), sin(a)*.7)*.42;
          d = min(d, length(q) - r);
          e = min(e, length(q - r*vec2(-.22, .28)) - r*.84);
        }
        rim(c, INK, d, w);
        lay(c, vS, d);
        lay(c, vA, max(d, e));
        line(c, vS*.6, max(abs(length(p - vec2(.02, -.06)) - .34) - .01,
            dot(p, vec2(-.6, .8)) + .02), .6*small);
        break;
      }
    case 4:
      d = abs(length(p) - .8) - .15*(1. - k);
      d = max(d, .1*sm(k*2.) - abs(fract(atan(p.y, p.x)/TAU*3. + seed*.37) - .5)*1.4);
      rim(c, INK, d, w);
      lay(c, vA, d);
      break;
    case 5:
      d = lens(vec2(p.x, p.y), .52);
      rim(c, INK, d, w);
      lay(c, vI.w > 0. ? vA : vS, d);
      line(c, INK, max(abs(p.y) - .01, abs(p.x) - .78), .6*small);
      break;
    case 6:
      {
        d = -9.;
        for (float i = 0.; i < 4.; i++) {
          vec2 o = h2(vec2(i + 7., seed));
          float a = TAU*(i + .55*o.x)/4.;
          d = max(d, dot(p, vec2(cos(a), sin(a))) - (.4 + .42*o.y));
        }
        d = max(d, length(p) - 1.);
        e = dot(p, normalize(h2(vec2(1., seed)) - .5)) + .06;
        bool up = vI.w > 0.;
        rim(c, INK, d, w);
        lay(c, up ? vA : vS, d);
        lay(c, up ? vS : vA, max(d, e));
        line(c, PAPER, max(d + .1, abs(e) - .01), .7*small);
        break;
      }
    case 7:
      {
        float pop_ = sm((k - .8)/.2);
        d = abs(length(p) - .84) - .035;
        d = max(d, pop_*.5 - abs(fract(atan(p.y, p.x)/TAU*5. + seed) - .5));
        rim(c, INK, d, w*.8);
        lay(c, vA, d);
        lay(c, PAPER, max(max(abs(length(p) - .6) - .06, dot(p, vec2(.75, -.66)) + .34),
            pop_ - .5));
        break;
      }
    case 8:
      {
        float t = uClock*9. + seed;
        vec2 q = p - vec2(sin(p.y*3.4 - t)*.13*sat(p.y + .7), 0.);
        d = cap(q, vec2(0., -.42), vec2(0., .94), .5, .01);
        rim(c, INK, d, w);
        lay(c, vA, d);
        lay(c, vS, max(d, .14 - q.x));
        lay(c, PAPER, cap(q, vec2(0., -.46), vec2(0., .34), .27, .01));
        break;
      }
  }
  if (c.a < .004) discard;
  oCol = c;
}

