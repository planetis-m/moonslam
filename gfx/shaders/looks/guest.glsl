// The guests in the boxes, who are seen from close by.
// CHEAP PENLESS PLAIN
// Numbers: 0 aRow.
// Shared numbers: 0 uBow, 1 uBeat, 2 uGaze (4), 6 uCue (8), 14 uCueAt (8), 22
// uWave, 23 uDuck, 24 uLamps.
//// vertex head
#include "seated.glsl"

layout(location = 12) out float vFold;
//// move
// For CHEAP shapes.
// PENLESS: without contour lines.
{
  vec4 w_ = aRow;
  M4[0].w = w_.x;
  M4[1].w = w_.y;
  M4[2].w = w_.z;
  M4[3].w = w_.w;
}
if (!gSat) seat(M4);
{
  float part = floor(p.y*.25 + .5), t = uBeat;
  p.y -= part*4.;
  int k = int(aM.x + .5);
  bool on = true;
  if (aM.y > .5) on = int(aM.y + .5) == gHold;
  if (k == 1) {
    float L = aX.z, a = -.3 + .35*sin(t*.4 + gA.x*TAU), w = 5.5 + 2.*gA.w,
        ph = L*3.3 - t*w + gB.x*TAU, side = .17*L*sin(ph),
        sl = .17*(L*3.3*cos(ph) + sin(ph));
    mat3 R0 = mat3(M4);
    float sc = 1./length(R0[0]);
    vec3 W = normalize(vec3(cos(a), 0., sin(a))*R0), N = vec3(-W.z, 0., W.x);
    p += W*L*.98 + N*side;
    p.y += .1*sin(ph + 1.)*L - .1*L*L + (aX.w - .5)*-.1*L;
    n = normalize(N - W*sl);
    vFold = sl*3.4 + .55;
  }
  if (k == 11) {
    float i = aX.x, f = fract(t*.33 + i/3.),
        s_ = (.16 + .34*f)*smoothstep(0., .16, f)*(1. - smoothstep(.8, 1., f)),
        a = sin(f*6. + i*2.)*.35;
    vec3 R = normalize(cross(uLook.xyz, vec3(0., 1., 0.))), V = cross(R, uLook.xyz);
    vec2 q = vec2(cos(a)*aX.z - sin(a)*aX.w, sin(a)*aX.z + cos(a)*aX.w)*s_*2.;
    vec3 w = R*(q.x + .3 + .35*sin(f*4. + i)) + V*q.y;
    p = transpose(mat3(M4))*w/dot(M4[0].xyz, M4[0].xyz)
        + vec3(0., 1.35 + 1.5*f + gDrop, 0.);
    n = -uLook.xyz;
    vFold = 0.;
  } else pose(part, p, n, g);
  if (gHold == 3) {
    float e = smoothstep(M4[3].w*.75 - .02, M4[3].w*.75 + .1, uLamps);
    if (e <= 0.) on = false;
  }
  if (!on) p = vec3(0., -99., 0.);
}
//// head
layout(location = 11) flat in vec4 vSeat;
layout(location = 12) in float vFold;
const vec3 SHIRT[18] = vec3[](vec3(.4824, .6157, .7412),
    vec3(.298, .4, .6196), vec3(.3294, .451, .6235), vec3(.2157, .2902, .5098),
    vec3(.702, .7765, .8314), vec3(.4824, .5608, .7216), vec3(.7412, .5098, .4784),
    vec3(.5412, .298, .4314), vec3(.5843, .3373, .3922), vec3(.4039, .1843, .3451),
    vec3(.8588, .7255, .6706), vec3(.6275, .4471, .5569), vec3(.7882, .6471, .3686),
    vec3(.5412, .3373, .3843), vec3(.498, .4157, .5922), vec3(.2941, .2275, .451),
    vec3(.7843, .7373, .6588), vec3(.498, .4353, .6118));
const int TEXT_[96] = int[](0, 1, 0, 0, 0,
    0, 2, 3, 2, 0, 0, 0, 4, 5, 6, 7, 0, 0, 1, 8, 9, 0, 0, 0, 10, 1, 11, 12, 0, 0, 5, 6, 11,
    13, 0, 0, 10, 6, 8, 0, 0, 0, 11, 0, 12, 12, 14, 12, 2, 6, 5, 12, 0, 0, 2, 6, 6, 10, 0,
    0, 14, 1, 8, 0, 0, 0, 4, 6, 15, 10, 0, 0, 2, 6, 6, 0, 0, 0, 8, 6, 6, 0, 0, 0, 16, 4, 0,
    0, 0, 0, 14, 7, 16, 11, 12, 0), LONG[16] =
    int[](2, 3, 4, 3, 4, 4, 3, 6, 4, 4, 3, 4, 3, 3, 2, 5);
const vec4 STROKE[82] = vec4[](vec4(0., 0., 0., 6.),
    vec4(4., 0., 4., 6.), vec4(0., 3., 4., 3.), vec4(2., 0., 2., 6.), vec4(0., 0., 0., 6.),
    vec4(0., 6., 2., 2.), vec4(2., 2., 4., 6.), vec4(4., 6., 4., 0.), vec4(0., 6., 0., 1.),
    vec4(0., 1., 1., 0.), vec4(1., 0., 3., 0.), vec4(3., 0., 4., 1.), vec4(4., 1., 4., 6.),
    vec4(0., 0., 0., 6.), vec4(0., 6., 2., 6.), vec4(2., 6., 4., 4.), vec4(4., 4., 4., 2.),
    vec4(4., 2., 2., 0.), vec4(2., 0., 0., 0.), vec4(0., 0., 0., 6.), vec4(0., 6., 3., 6.),
    vec4(3., 6., 4., 5.), vec4(4., 5., 4., 4.), vec4(4., 4., 3., 3.), vec4(3., 3., 0., 3.),
    vec4(2., 3., 4., 0.), vec4(1., 0., 0., 1.), vec4(0., 1., 0., 5.), vec4(0., 5., 1., 6.),
    vec4(1., 6., 3., 6.), vec4(3., 6., 4., 5.), vec4(4., 5., 4., 1.), vec4(4., 1., 3., 0.),
    vec4(3., 0., 1., 0.), vec4(0., 0., 0., 6.), vec4(0., 6., 3., 6.), vec4(3., 6., 4., 5.),
    vec4(4., 5., 4., 4.), vec4(4., 4., 3., 3.), vec4(3., 3., 0., 3.), vec4(0., 6., 4., 6.),
    vec4(2., 6., 2., 0.), vec4(2., 6., 2., 2.), vec4(2., 0., 2., 0.), vec4(0., 0., 0., 6.),
    vec4(0., 6., 4., 0.), vec4(4., 0., 4., 6.), vec4(4., 5., 3., 6.), vec4(3., 6., 1., 6.),
    vec4(1., 6., 0., 5.), vec4(0., 5., 0., 1.), vec4(0., 1., 1., 0.), vec4(1., 0., 3., 0.),
    vec4(3., 0., 4., 1.), vec4(4., 6., 0., 6.), vec4(0., 6., 0., 0.), vec4(0., 0., 4., 0.),
    vec4(0., 3., 3., 3.), vec4(0., 0., 0., 6.), vec4(4., 6., 0., 3.), vec4(0., 3., 4., 0.),
    vec4(4., 5., 3., 6.), vec4(3., 6., 1., 6.), vec4(1., 6., 0., 5.), vec4(0., 5., 0., 4.),
    vec4(0., 4., 1., 3.), vec4(1., 3., 3., 3.), vec4(3., 3., 4., 2.), vec4(4., 2., 4., 1.),
    vec4(4., 1., 3., 0.), vec4(3., 0., 1., 0.), vec4(1., 0., 0., 1.), vec4(0., 6., 1., 0.),
    vec4(1., 0., 2., 4.), vec4(2., 4., 3., 0.), vec4(3., 0., 4., 6.), vec4(0., 0., 2., 6.),
    vec4(2., 6., 4., 0.), vec4(1., 2., 3., 2.), vec4(0., 6., 4., 6.), vec4(4., 6., 0., 0.),
    vec4(0., 0., 4., 0.));
const int GLYPH[19] = int[](0, 3, 4, 8, 13,
    19, 26, 34, 40, 42, 44, 47, 54, 58, 61, 72, 76, 79, 82);

float glyph(int n, vec2 p) {
  float d = 9.;
  if (p.x < -1. || p.x > 5. || p.y < -1. || p.y > 7.) return d;
  for (int i = GLYPH[n]; i < GLYPH[n + 1]; i++) {
    vec2 q = p - STROKE[i].xy, e = STROKE[i].zw - STROKE[i].xy;
    d = min(d, length(q - e*sat(dot(q, e)/max(dot(e, e), 1e-4))));
  }
  return d;
}

#include "lantern.glsl"
//// detail
{
  vec4 a = h4(vec2(vSeat.x, 41.));
  int side = int(vSeat.y)*6, w0 = a.x < .7 ? 0 : 2;
  vec3 W = SHIRT[side + w0], X = SHIRT[side + w0 + 1], C = SHIRT[side + 4],
      D = SHIRT[side + 5];
  float u = vX.z, v = vX.w, g = max(grad(u), grad(v));
  s.shine = 0.;
  s.soft = .3;
  s.line = 0.;
  float hem = 9.;
  if (m == 1) {
    float k = a.y < .35 ? bars(v*2.5 + .25, .5, max(grad(v)*2.5, 1e-3)) : a.y < .6
        ? 1. - fill(length(vec2((u - .45)*1.45, v*.68 - .34)) - .22, g) : a.y < .8
        ? fill(u - .5, g) : 1.;
    s.lit = mix(C, W, k);
    s.shade = mix(D, X, k);
    hem = min(min(v, 1. - v)*.68, min(1. - u, u + .05)*.98);
    float f = fill(vFold, grad(vFold));
    s.lit = mix(s.lit, mix(s.lit, s.shade, .62), f);
    s.N = gNight ? normalize(vec3(0., .9, .2)) : normalize(uSun.xyz);
  } else if (m == 2) {
    s.lit = W;
    s.shade = X;
    if (u < 50.) {
      float k = fill(min(length(vec2(abs(u) - .2, v - .72)*vec2(1., .55)) - .1,
          abs(v - .18) - .05), g);
      s.lit = mix(W, C, k);
      s.shade = mix(X, D, k);
      hem = 9.;
    }
  } else if (m == 3) {
    s.lit = mix(vec3(1., .851, .4941), vec3(.949, .6353, .2902), step(.5, a.z));
    s.shade = s.lit*.72;
    float r = bars(v*6., .16);
    s.line = .5*r;
    if (gNight) {
      s.lit = mix(s.lit, s.lit*vec3(1., .74, .52),
          max(fill(abs(v - .5) - .5 + .16, g)*0. + step(.4, abs(v - .5)), r));
      s.glow = 1.;
    }
  } else if (m == 5) {
    s.lit = mix(vec3(.8471, .7882, .651), vec3(.8039, .7412, .7529), step(.5, a.y));
    s.shade = vec3(.5608, .4784, .6431);
    if (u < 50. && s.N.y > -9.) {
      hem = min(.97 - abs(u), .5 - abs(v));
      if (gl_FrontFacing && vO.z > .5) {
        int n = int(mod(vSeat.x, 8.))*2 + (v > 0. ? 0 : 1), l = LONG[n];
        float U_ = min(.062, 1.72/(float(l)*5.4)), k = u/(U_*5.4) + float(l)*.5,
            c = floor(k);
        if (c >= 0. && c < float(l)) {
          float d = (glyph(TEXT_[n*6 + int(c)],
              vec2((k - c)*5.4 - .7, (v - (v > 0. ? .06 : -.42))/U_)) - .62)*U_;
          float q = fill(d, g)*(1. - .75*smoothstep(.35, .8, g/U_));
          s.lit = mix(s.lit, vec3(.2078, .1255, .3059), q);
          s.shade = mix(s.shade, vec3(.2078, .1255, .3059), q);
        }
      }
    }
  } else if (m == 6) {
    s.lit = vec3(.8902, .8275, .7216);
    s.shade = vec3(.5961, .502, .6824);
    float d = length(vQ.xz);
    s.line = max(s.line, .8*pen(d - .36, 1.));
  } else if (m == 7) {
    float z = abs(fract(u/TAU*6.) - .5)*2.;
    s.lit = mix(W, C, fill(abs(v - z) - .16, g*1.5));
    s.shade = mix(X, D, fill(abs(v - z) - .16, g*1.5));
  } else if (m == 8) {
    hem = min(.34 - abs(u), .23 - abs(v));
    s.lit = vec3(.9137, .8745, .7843);
    s.shade = vec3(.6627, .5922, .7686);
    s.line = max(s.line, .5*bars(v*18., .28)*step(.05,
        abs(u))*step(abs(u), .29)*step(abs(v), .17));
    s.line = max(s.line, .8*pen(u, 1.));
  } else if (m == 10) {
    float k = bars(vQ.y*9., .5);
    s.lit = mix(vec3(.8863, .8392, .7529), W, k);
    s.shade = mix(vec3(.6039, .5255, .6902), X, k);
  } else if (m == 11) {
    float d = (glyph(17, vec2(u, v)*8. + vec2(2., 3.)) - .75)/8.;
    if (d > .055) discard;
    s.lit = mix(vec3(.2275, .1412, .3451), vec3(.949, .9098, .8392), fill(d, g));
    s.glow = 1.;
  }
  s.line = max(s.line, .85*fill(hem - s.px*1.*uView.w, s.px));
  {
    float c = max(dot(normalize(vN), normalize(uCam.xyz - vP)), 0.);
    c *= c;
    if (m == 3 || m == 0 || m == 10 || m == 7 || m == 4)
      s.line = max(s.line, .75*fill(c/grad(c) - .55*uView.w, 1.));
  }
  if (m != 3 && m != 11) lantern(s, vSeat.zw);
}
