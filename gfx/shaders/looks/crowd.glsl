// The many on the stands, lit per figure.
// CHEAP PENLESS PLAIN
// Numbers: 0 aRow.
// Shared numbers: 0 uBow, 1 uBeat, 2 uGaze (4), 6 uCue (8), 14 uCueAt (8), 22
// uWave, 23 uDuck, 24 uLamps.
//// vertex head
#include "seated.glsl"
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
  float part = floor(p.y*.25 + .5);
  p.y -= part*4.;
  if (aM.x == 7. && hatless()) p = vec3(0., .4, 0.);
  pose(part, p, n, g);
}
//// head
layout(location = 11) flat in vec4 vSeat;
const vec3 FUR[16] = vec3[](vec3(.7686, .6471, .549),
    vec3(.4824, .3529, .5412), vec3(.6039, .4392, .3765), vec3(.3608, .2118, .3765),
    vec3(.4902, .3529, .3608), vec3(.2902, .1686, .3294), vec3(.6471, .6196, .7216),
    vec3(.3765, .3529, .5882), vec3(.7255, .5608, .3843), vec3(.4549, .2902, .3922),
    vec3(.8039, .7373, .6824), vec3(.498, .4196, .6118), vec3(.4196, .3647, .4941),
    vec3(.2431, .2078, .3922), vec3(.5608, .5294, .5804), vec3(.3176, .2863, .4745));
const vec3 SHIRT[18] = vec3[](vec3(.4824, .6157, .7412),
    vec3(.298, .4, .6196), vec3(.3294, .451, .6235), vec3(.2157, .2902, .5098),
    vec3(.702, .7765, .8314), vec3(.4824, .5608, .7216), vec3(.7412, .5098, .4784),
    vec3(.5412, .298, .4314), vec3(.5843, .3373, .3922), vec3(.4039, .1843, .3451),
    vec3(.8588, .7255, .6706), vec3(.6275, .4471, .5569), vec3(.7882, .6471, .3686),
    vec3(.5412, .3373, .3843), vec3(.498, .4157, .5922), vec3(.2941, .2275, .451),
    vec3(.7843, .7373, .6588), vec3(.498, .4353, .6118)),
    MITTS[6] = vec3[](vec3(.851, .8902, .9255),
    vec3(.6627, .7333, .8784), vec3(.949, .8471, .7961), vec3(.8235, .6471, .7216),
    vec3(.9098, .8706, .8039), vec3(.7216, .6627, .7922));

#include "lantern.glsl"
//// detail
{
  vec4 a = h4(vec2(vSeat.x, 3.)), b = h4(vec2(vSeat.x, 11.)), c = h4(vec2(vSeat.x, 23.));
  float part = floor(vQ.y*.25 + .5);
  vec3 q = vQ - vec3(0., part*4., 0.);
  int side = int(vSeat.y)*6;
  bool hat = fract(b.z*7.) <= .7;
  int f = int(c.x*7.99)*2, f2 = (f + 6) % 16;
  vec3 A = FUR[f], B = FUR[f + 1];
  float g = grad(q.x) + grad(q.y);
  int w0 = c.y < .72 ? 0 : 2, w1 = c.y < .72 ? (c.y < .3 ? 4 : 2) : 0;
  vec3 W = SHIRT[side + w0], X = SHIRT[side + w0 + 1], W1 = SHIRT[side + w1],
      X1 = SHIRT[side + w1 + 1];
  if (m == 0) {
    s.lit = A;
    s.shade = B;
    if (part == 1.) {
      vec2 e = vec2(q.x, q.y - .33)/vec2(.44, .38);
      float rim = .4 + .34*q.z - q.y;
      if (c.z < .4) {
        float k = fill(length(q - vec3(.25*sign(c.w - .5), .5, .02)) - .25, g);
        s.lit = mix(s.lit, FUR[f2], k);
        s.shade = mix(s.shade, FUR[f2 + 1], k);
      }
      if (hat) {
        float k = fill(rim, g), G = max(grad(q.y + q.z*.4), 1e-3),
            r = c.w < .5 ? bars((q.y + q.z*.2)/.15, .5, max(G/.15, 1e-3))
            : bars(atan(q.x, q.z)/TAU*12., .42,
            max(grad(q.x)/max(length(q.xz), .05)*2., 1e-3));
        r = rim > -.1 ? 0. : r;
        vec3 l = mix(W, W1, r), h = mix(X, X1, r);
        if (rim > -.1) {
          l = W1;
          h = X1;
        }
        s.lit = mix(s.lit, l, k);
        s.shade = mix(s.shade, h, k);
        s.line = max(s.line, .8*k*stroke(rim + .1, g, .8));
        s.line = max(s.line, .8*stroke(rim, g, .8));
      }
      if (q.z > .02) {
        float d = (length(e*vec2(1.06, 1.) - vec2(0., -.06)) - .74)*.4;
        if (d < g) {
          vec3 l = mix(vec3(.8392, .8, .8392), vec3(.8784, .8118, .6667), step(.55, c.w)),
              h = vec3(.5804, .5255, .7294);
          float dark = fill(-(length(e - vec2(.2*sign(a.w - .5), .06)) - .62)*.4, g);
          l = mix(l, mix(l, h, .55), dark);
          h = mix(h, vec3(.4784, .4157, .6588), dark);
          vec2 y = vec2(abs(e.x) - .31, e.y + .02);
          float eye = (length(y*vec2(1., .66)) - .125)*.4,
              wink = fill(eye, g)*(1. - fill((length(y - vec2(-.04, .07)) - .045)*.4, g)),
              k = fill(d, g);
          s.lit = mix(s.lit, l, k);
          s.shade = mix(s.shade, h, k);
          s.line = max(s.line*(1. - k), k*wink);
          s.line = max(s.line, .9*stroke(d, g, 1.));
          if (g < .02) {
            float r = d/.4, a2 = atan(e.x*1.06, e.y - .06)/TAU*22.;
            s.line = max(s.line, .55*fill(max(abs(fract(a2) - .5)*.115
                - .012*(1. - smoothstep(-.17, -.06, r)), max(r + .055, -.155 - r)), g*2.5));
            s.line = max(s.line, .6*stroke(d + .017, g, .6));
          }
        }
      }
    }
  } else if (m == 5) {
    vec2 e = vec2(abs(q.x) - .075, q.y - .195);
    s.line = max(s.line, step(.3, q.z)*fill(
        (length(e*vec2(1., .72) + vec2(e.y*.35, 0.)) - .026), g));
    s.line = max(s.line, step(.3, q.z)*.7*fill(
        max(abs(q.y - .105 - q.x*q.x*1.6) - .006, abs(q.x) - .12), g));
  } else if (m == 2) {
    bool shirt = b.y < .55;
    s.lit = shirt ? W : A;
    s.shade = shirt ? X : B;
    if (shirt && part == 0. && c.w > .5) {
      float k = bars(q.y/.17, .5, max(grad(q.y)/.17, 1e-3));
      s.lit = mix(W, W1, k);
      s.shade = mix(X, X1, k);
    }
    if (part > 3.5) {
      float d = q.y + .215, k = fill(d, g);
      s.lit = mix(s.lit, MITTS[side/3], k);
      s.shade = mix(s.shade, MITTS[side/3 + 1], k);
      s.line = max(s.line, .8*stroke(d, g, .9));
    }
  } else if (m == 3) {
    float k = bars(vX.z/TAU*(q.y > .6 && q.z < .36 ? 9. : 0.) + q.y*7.,
        .5, max(grad(q.x)*3. + grad(q.y)*7., 1e-3));
    s.lit = mix(W, SHIRT[side + 4], k);
    s.shade = mix(X, SHIRT[side + 5], k);
  } else if (m == 7) {
    s.lit = SHIRT[side + 4];
    s.shade = SHIRT[side + 5];
    if (!hat) {
      s.lit = A;
      s.shade = B;
    }
  }
  s.lit *= .92 + .13*a.y;
  s.soft = .3;
  s.shine *= .4;
  {
    float c = max(dot(normalize(vN), normalize(uCam.xyz - vP)), 0.);
    c *= c;
    s.line = max(s.line, .8*fill(c/grad(c) - .62*uView.w, 1.));
  }
  lantern(s, vSeat.zw);
}
