// Drawing effects: paper cuts, pen lines and shapes with a premultiplied colour.
#include "tones.glsl"
#ifdef FRAG
#include "ink.glsl"
#endif

vec3 rgb24(float c) {
  return floor(mod(vec3(c/65536., c/256., c), 256.))/255.;
}

float outq(float x) {
  x = 1. - sat(x);
  return 1. - x*x*x;
}

float inq(float x) {
  x = sat(x);
  return x*x;
}

float sm(float x) {
  x = sat(x);
  return x*x*(3. - 2.*x);
}

float hump(float x, float a) {
  return x < a ? outq(x/a) : 1. - inq((x - a)/(1. - a));
}

// How far a place is outside the paving, in metres.
float outside(vec2 p) {
  p = abs(p);
  return max(max(p.x - 54., p.y - 30.), (p.x + p.y - 71.)*.7071);
}

#ifdef FRAG
// How long a pixel is on the mark, its short and its long way, and between them.
vec2 PIX = vec2(1.);
float G;

void paper(vec2 p) {
  float a = length(dFdx(p)), b = length(dFdy(p));
  PIX = vec2(min(a, b)*.95, max(a, b)*1.05);
  G = mix(PIX.x, PIX.y, .5);
}

float near(float d) {
  return clamp(grad(d), PIX.x, PIX.y);
}

void over(inout vec4 c, vec3 k, float a) {
  c = vec4(k*a, a) + c*(1. - a);
}

// For an effect with a single layer of its own.
vec4 o = vec4(0.);

void over(vec3 k, float a) {
  over(o, k, sat(a));
}

void put(inout vec4 c, vec3 k, float d) {
  over(c, k, fill(d, G));
}

void ringed(inout vec4 c, vec3 k, float d, float w) {
  over(c, k, fill(d - w*uView.w*.5*G, G));
}

float band(float d, float w, float g) {
  return fill(d, g) - fill(d + w, g);
}

void lay(inout vec4 c, vec3 k, float d) {
  over(c, k, fill(d, near(d)));
}

void rim(inout vec4 c, vec3 k, float d, float w) {
  float g = near(d);
  over(c, k, fill(d - w*uView.w*.5*g, g));
}

void line(inout vec4 c, vec3 k, float d, float w) {
  if (w > 0.) over(c, k, stroke(d, near(d), w));
}

float star(vec2 p, float n, float R, float r) {
  float k = TAU/n, b = abs(fract(atan(p.x, p.y)/k + .5) - .5)*k;
  vec2 q = length(p)*vec2(cos(b), sin(b)), A = vec2(R, 0.),
      e = r*vec2(cos(k*.5), sin(k*.5)) - A, w = q - A;
  return (e.y*w.x - e.x*w.y)/length(e);
}

float jag(vec2 p, float n, float seed, float R, float m, out vec4 at) {
  float u = atan(p.y, p.x)/TAU*n, i = floor(u + .5), f = u - i, s = TAU/n, r = length(p);
  i = mod(i + n, n);
  vec2 o = h2(vec2(i + 17., seed)), q = r*vec2(cos(f*s), sin(f*s));
  float lean = (o.y - .5)*.5*s;
  vec2 D = vec2(cos(lean), sin(lean)), T =
      R*(mod(i, 2.) < .5 ? 1. - .16*o.x : .6 + .18*o.x)*D;
  float c = D.x*q.y - D.y*q.x, e = c < 0. ? -1. : 1., j = mod(e > 0. ? i : i + n - 1., n);
  vec2 N = R*m*(.78 + .44*h1(vec2(j + 31., seed)))*vec2(cos(.5*s), e*sin(.5*s)), a = N - T,
      b = q - T;
  at = vec4(i, dot(q, D)/length(T), c, r*sin((.5 - abs(f))*s));
  return e*(a.y*b.x - a.x*b.y)/length(a);
}

float lens(vec2 p, float h) {
  float R = (1. + h*h)/(2.*h);
  return length(vec2(p.x, abs(p.y) + R - h)) - R;
}

#endif
