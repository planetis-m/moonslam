// Drawing with lines: antialiased fills, strokes and engraving. A distance `d` is
// below 0 inside; `g` is how much it changes a pixel, from `grad`.
#include "noise.glsl"

float grad(float x) {
  return max(length(vec2(dFdx(x), dFdy(x))), 1e-6);
}

float fill(float d, float g) {
  return clamp(.5 - d/g, 0., 1.);
}

float stroke(float d, float g, float w) {
  w *= uView.w*.5;
  return clamp(w + .5 - abs(d)/g, 0., 1.)*min(1., w*2. + .15);
}

float cut(float d) {
  return fill(d, grad(d));
}

float pen(float d, float w) {
  return stroke(d, grad(d), w);
}

float seg(vec2 p, vec2 a, vec2 b) {
  vec2 q = p - a, e = b - a;
  return length(q - e*sat(dot(q, e)/dot(e, e)));
}

float cap(vec2 p, vec2 a, vec2 b, float r0, float r1) {
  vec2 q = p - a, e = b - a;
  float t = sat(dot(q, e)/dot(e, e));
  return length(q - e*t) - mix(r0, r1, t);
}

float melt(float a, float b, float k) {
  float h = max(k - abs(a - b), 0.)/k;
  return min(a, b) - h*h*k*.25;
}

float starf(vec2 p, float n, float r, float k) {
  float a = atan(p.x, p.y), c = cos(a*n)*.5 + .5;
  return length(p) - r*mix(k, 1., c*c);
}

float bars(float x, float w, float f) {
  float lo = .5 - .5*w;
  vec2 e = x + .5 + vec2(-.5, .5)*f, F = floor(e)*w + clamp(e - floor(e) - lo, 0., w);
  return (F.y - F.x)/f;
}

float bars(float x, float w) {
  return bars(x, w, clamp(grad(x), 1e-4, 8.));
}

float thread(float d, float s, float long_, float w) {
  return pen(d, w)*bars(s/long_, .62);
}

// Lines of ink that cover the share `a` of the paper, `T` pixels apart or up to
// twice that: where they would lie closer, every second one runs out. `h` counts
// across the lines and changes by `dh` a pixel.
float engrave(float h, float dh, float a, float T) {
  a = sat(a);
  if (a <= .001) return 0.;
  int at = floatBitsToInt(max(dh, 1e-6)*T*2.), n = at & 0x7f800000;
  float inv = intBitsToFloat(0x7f000000 - n), f = max(dh*inv, 1e-4),
      k = 2. - intBitsToFloat(at & 0x7fffff | 0x3f800000);
  k *= k*(3. - 2.*k);
  vec2 w = a*vec2(1. - .5*k, .5*k), lo = .5 - .5*w, x = h*inv + vec2(.5, 1.), e = x - .5*f,
      i = floor(e);
  x += .5*f;
  vec2 j = floor(x);
  return dot(clamp(x - j - lo, vec2(0.), w) - clamp(e - i - lo, vec2(0.), w) + (j - i)*w,
      vec2(1./f));
}

float ticks(vec2 p, float cell, float share) {
  vec2 q = p/cell, b = floor(q);
  vec4 o = h4(b + 611.);
  if (o.w > share) return 9.;
  vec2 w = (q - b - .5 - (o.xy - .5)*.35)*cell;
  float a = (o.z - .5)*.9;
  w = mat2(cos(a), -sin(a), sin(a), cos(a))*w;
  float n = 3. + floor(o.x*3.), sp = cell*.07, k = clamp(floor(w.y/sp + .5), -1., n - 2.),
      L = cell*(.09 + .15*h1(vec2(k, o.y*97.))),
      x = w.x - cell*.07*(h1(vec2(k*7., o.z*31.)) - .5), f = min(abs(x)/L, 1.);
  return max(abs(w.y - k*sp) - cell*.009*(1. - f*f), abs(x) - L);
}

float crack(vec2 p, vec2 h, vec4 k) {
  vec2 a = vec2(-h.x, (k.x - .5)*1.6*h.y),
      b = vec2((k.y - .3)*h.x, h.y*(k.w > .5 ? 1. : -1.));
  float d = 9.;
  vec2 u = a;
  for (int i = 1; i <= 6; i++) {
    float t = float(i)/6.;
    vec2 v = mix(a, b, t) + (h2(vec2(k.x*977. + float(i), k.y*313.)) - .5)*.34*sin(t*PI);
    d = min(d, seg(p, u, v) - mix(.02, .003, t));
    u = v;
  }
  return d;
}

float perPixel(vec3 g, vec3 N, vec3 V, float px) {
  float nv = max(abs(dot(N, V)), .1);
  return px*length(g - N*(dot(g, V)/nv));
}

float turning(vec2 f, vec2 a, vec2 b) {
  return length(vec2(f.y*a.x - f.x*a.y, f.y*b.x - f.x*b.y))/max(dot(f, f), 1e-3);
}

