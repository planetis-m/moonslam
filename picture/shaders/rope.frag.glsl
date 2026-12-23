// The crabs' ropes to the moon and the ring they are fast to.
// The strip as a round rope of strands or metal. Effects can't read shadow maps, so
// no shadow falls on them; else as `press`.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) in vec3 vQ;
layout(location = 1) in vec3 vT;
layout(location = 2) in vec3 vRef;
layout(location = 3) in vec4 vRope;
layout(location = 4) in vec2 vR;
layout(location = 0) out vec4 oCol;
const float T0 = .1, LIFT = .55;
float gInk = 0.;
struct Surf {
  vec3 P, N, V, L;
  float px;
  vec3 lit, shade;
  float h, dh, tone, dark, line;
  vec3 spec;
  float shine;
};

#include "metal.glsl"

vec3 day(Surf s) {
  float nl = dot(s.N, uSun.xyz), g = max(grad(nl), 2.5e-3),
      on = clamp((nl - T0)/g + .5, 0., 1.);
  vec3 deep = deeper(s.shade);
  float f = 1. - sat((nl - T0)/.4), aL = .6*f*f + s.tone,
      bounce = max(dot(s.N, normalize(vec3(-uSun.x, -.35, -uSun.z))), 0.),
      aS = .14 + s.dark + .26*sat(1. - abs(nl - T0)*3.2) + .26*max(-s.N.y, 0.) - .2*bounce;
  float e = engrave(s.h, s.dh, min(on > .5 ? aL : aS, .8), uPrint.x);
  gInk = max(e*(on > .5 ? .5 : 1.), s.line);
  vec3 col = mix(mix(s.shade, s.lit, on), mix(deep, mix(s.lit, s.shade, .86), on), e);
  col = mix(col, hot(s.lit, s.shade), clamp(1.25 - abs(nl - T0)/g, 0., 1.)*.85);
  col = mix(col, mix(deep*.55, s.shade*.3 + vec3(.03, 0., .05), on), s.line);
  return mix(col, mix(mix(s.shade, s.spec, .32), s.spec, on), s.shine);
}

vec3 night(Surf s) {
  float nl = dot(s.N, s.L), e;
  vec3 col;
  if (gEdge < 0. && gHole <= 0.) {
    float w = gEdgeWarm, face = clamp((nl - .05)/max(grad(nl), 2.5e-3) + .5, 0., 1.),
        b = .7*face*(.7 + .3*sat(nl*1.5)) - s.tone*.35;
    vec3 c0 = mix(nDark(s.lit), deeper(s.shade), LIFT),
        c1 = mix(mix(nMid(s.lit), nEmber(s.lit), w),
        s.shade*mix(vec3(.96, .92, 1.06), vec3(1.04, .9, .7), w) + .02, LIFT),
        c2 = mix(mix(nMoon(s.lit), nWarm(s.lit), w),
        s.lit*mix(vec3(.97, .97, 1.), vec3(1.03, .95, .8), w), LIFT);
    if (b < .02) {
      e = engrave(s.h, s.dh, sat(.12 + s.dark*.7 + .25*max(-s.N.y, 0.)), uPrint.x);
      col = mix(c1, mix(c0, c1, .35), e);
    } else {
      e = engrave(s.h, s.dh, smoothstep(0., .86, b), uPrint.x);
      col = mix(c1, c2, e);
    }
    gInk = max(e*.8, s.line);
    float bright = smoothstep(0., .35, b);
    col = mix(col, mix(c0*.62, c1*.46, bright), s.line);
    return mix(col, mix(c1, s.spec*mix(vec3(.93, .92, 1.), vec3(1., .95, .8), w), bright),
        s.shine*(.25 + .75*bright));
  }
  vec3 c0 = mix(nDark(s.lit), s.shade*vec3(.46, .4, .62) + vec3(.035, .02, .11), LIFT),
      c1 = mix(nMid(s.lit), s.shade*vec3(.96, .92, 1.06) + .02, LIFT);
  float t = .1 + .07*s.N.y - s.dark*.18 + .05*s.V.y - s.tone*.1 + .12*LIFT + .1*sat(nl);
  e = engrave(s.h, s.dh, smoothstep(0., .86, sat(t*2.)), uPrint.x);
  gInk = max(e, s.line);
  col = mix(mix(c0, c1, e), c0*.42, s.line);
  return mix(col, mix(c0, c1, .8), s.shine*.6);
}

void main() {
  bool ring = vRope.w > 2.5, ghost = vRope.z > 0.;
  float r = vR.x, c = clamp(vRope.x, -1., 1.);
  if (r <= 0.) discard;
  Surf s;
  vec3 T = normalize(vT), V = normalize(uCam.xyz - vQ), W = normalize(cross(T, V)),
      F = cross(W, T);
  s.N = W*c + F*sqrt(1. - c*c);
  s.P = vQ + s.N*r;
  s.V = normalize(uCam.xyz - s.P);
  s.px = -dot(uCam.xyz - s.P, uLook.xyz)/uView.z;
  whichPrint(s.P);
  s.L = mainLight(s.P);
  vec3 X = normalize(cross(vRef, T)), Y = cross(T, X);
  float a = atan(dot(s.N, Y), dot(s.N, X)), u = a/TAU*3. - vRope.y*vR.y;
  vec3 O = Y*cos(a) - X*sin(a), G = (O*(3./(TAU*max(r, .01))) - T*vR.y)*.36;
  s.dh = max(perPixel(G, s.N, s.V, s.px), 1e-6);
  s.tone = 0.;
  s.dark = 0.;
  s.line = 0.;
  s.shine = 0.;
  s.spec = vec3(1., .985, .93);
  s.h = a/TAU;
  s.lit = ring ? vec3(.502, .5333, .6196) : vec3(.9137, .7961, .5843);
  s.shade = ring ? vec3(.2275, .2275, .4) : vec3(.5922, .3843, .4784);
  if (ring) {
    metal(s, .8);
    float b = abs(fract(vRope.y*.38) - .5);
    s.line = .8*pen(b - .045, .9);
  } else {
    float f = fract(u) - .5, w = .5 - abs(f);
    s.N = normalize(s.N + normalize(G)*f*1.5);
    s.line = stroke(w, s.dh/.36, 1.25);
    s.dark += .3*smoothstep(.22, 0., w);
    s.h = u*.36;
  }
  vec3 col = gNight ? night(s) : day(s);
  float off = (abs(vRope.x) - 1.)*r/s.px, there = clamp(.5 - off, 0., 1.);
  if (ghost) {
    float g = vRope.z;
    gInk *= 1. - smoothstep(.45, .95, g);
    float keep = gInk*.85, k = min(1., g*1.5)*step(.02, keep);
    float some = max(engrave(s.h + .37, s.dh, 1. - g, uPrint.x*1.3), keep);
    col = mix(col, gNight ? vec3(.78, .74, 1.) : s.shade*.45 + vec3(.05, .01, .08), k);
    there *= mix(some, keep, g);
  } else {
    // The contour, as line.vert.glsl draws one with a nib of .95.
    float fine = uView.w*.5, grow = pow(clamp(.0105/s.px, .2, 12.), .42)*fine,
        lit = dot(W*sign(vRope.x), s.L), w = .95*grow*mix(1.25,
        .42, smoothstep(-.35, .6, lit))*1.*(.82 + .36*vn3(s.P*2.3)),
        line = clamp(w + .5 - abs(off - .35*grow), 0., 1.)*min(1., w*2.2);
    vec3 ink = mix(vec3(.1647, .0588, .2275),
        vec3(.2902, .1098, .2353), smoothstep(.1, .7, lit));
    col = mix(col, ink, line);
    there = max(there, line);
  }
  oCol = vec4(col*there, there);
}

