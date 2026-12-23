// The machinery under the arena.
// SKINNED PLAIN
// Numbers: 0 uLamps.
//// head
#include "slates.glsl"

float fuse(float w) {
  return smoothstep(0., .03, uLamps*1.9 - w);
}

//// detail
// For SKINNED shapes.
{
  float g = max(grad(vQ.x), max(grad(vQ.y), grad(vQ.z)));
  s.soft = .35;
  if (m == 0 || m == 4) {
    metal(s, 1.);
    s.shine *= .7;
    if (gNight) s.lift = id >= 20 && id < 23 ? .25 : .55;
  }
  if (id >= 20 && id < 23) {
    float r = length(vQ.xz), R = (id == 20 ? 69.5 : id == 21 ? 74.2 : 78.2),
        w = (id == 20 ? 1.35 : id == 21 ? .95 : 1.6);
    if (abs(vO.y) > .6) {
      float a = atan(vQ.x, vQ.z)*R, t = floor(a/.95 + .5), n = mod(abs(t), 10.),
          L = n < .5 ? 1.45 : n == 5. ? 1. : .5, y = r - (R - w), b = floor(a/9.5),
          q = length(vec2(a - (b + .5)*9.5, r - R - w*.25));
      float marks = max(.85*fill(max(abs(a - t*.95) - .06, max(y - .28 - L*w*.8, .28 - y)),
          g), .8*max(pen(y - .28, 1.), pen(2.*w - .28 - y, 1.)));
      marks = max(marks, .85*max(pen(q - w*.3, 1.2),
          mod(b, 2.) < .5 ? fill(q - w*.15, g) : 0.));
      if (gNight) {
        s.lit = mix(s.lit, vec3(.9412, .7176, .3608), marks);
        s.glow = marks*fuse(atan(vQ.x, vQ.z)/TAU + .5);
      } else s.line = max(s.line, marks);
    } else {
      float n = floor(TAU*R/2.4 + .5), x = (atan(vQ.x, vQ.z)/TAU + .5)*n, c = floor(x),
          d = length(vec2((x - c - .5)*TAU*r/n, vQ.y)) - .22, k = fill(d, g);
      s.line = max(s.line, .8*stroke(d, g, 1.));
      s.lit = mix(s.lit, gNight ? vec3(1., .851, .5412) : vec3(.9569, .8745, .6824), k);
      if (gNight) s.glow = k*fuse(c/n);
    }
  } else if (m == 1) {
    if (id == 5) s.line = max(s.line, .75*slate(vec2(vX.w, fract(vX.z*7.)*.45 - .2), .5));
    else slates(s, vX.w, vX.z, float(id), uInks(0), uInks(1), g);
  } else if (m == 2 && gNight && id == 6) {
    s.lit = vec3(.851, .5412, .2706);
    s.glow = 1.;
    s.line = max(s.line, .5*bars(vQ.y*3., .3));
  } else if (m == 3) {
    float r = length(vQ.xy - vec2(0., 4.75)), w = atan(vQ.x, vQ.y - 4.75);
    if (abs(vO.z) > .7) {
      float mid = 3.585, n = 12., c = floor(w/TAU*n), t = (w/TAU*n - c - .5)*TAU/n*mid;
      vec2 q = vec2(t, r - mid);
      float d = length(q) - .32, ph = (mod(c + 6., n)/n - .5)*2.;
      s.lit = mix(s.lit, vec3(.3451, .2667, .4706), fill(d, g));
      s.shade = mix(s.shade, vec3(.2, .149, .3529), fill(d, g));
      float lit = max(d, length(q - vec2(ph*.62, 0.)) - .32 - abs(1. - abs(ph))*.05);
      s.lit = mix(s.lit, vec3(.9412, .8118, .5255), fill(lit, g));
      s.shade = mix(s.shade, vec3(.6627, .549, .7686), fill(lit, g));
      if (gNight) s.glow = fill(lit, g);
      s.line = max(s.line, .9*stroke(d, g, 1.));
      s.line = max(s.line, .7*stroke(abs(r - mid) - .44, g, 1.));
    }
    s.line = max(s.line, .7*fill(ticks(vQ.xy*1.1 + vQ.z, .9, .4), g*1.1));
  } else if (m == 5) {
    s.glow = gNight ? 1. : 0.;
    if (gNight) s.lit = vec3(1., .851, .4941);
  } else if (m == 6) s.line = max(s.line, .5*pen(abs(fract(vQ.y*1.6) - .5)/1.6 - .02, .8));
}
