// Hashes of cells and smooth noise.
#include "sheet.glsl"

uint hU(uvec2 q) {
  q *= uvec2(1597334677u, 3812015801u);
  uint n = (q.x ^ q.y)*1597334677u;
  return n ^ (n >> 15);
}

float h1(vec2 c) {
  return float(hU(uvec2(ivec2(c))))*2.3283064e-10;
}

vec2 h2(vec2 c) {
  uint n = hU(uvec2(ivec2(c)));
  return vec2(float(n), float(n*48271u))*2.3283064e-10;
}

vec4 h4(vec2 c) {
  uint n = hU(uvec2(ivec2(c)));
  return vec4(float(n), float(n*48271u), float(n*69621u), float(n*40692u))*2.3283064e-10;
}

float h13(vec3 c) {
  ivec3 i = ivec3(c);
  return float(hU(uvec2(i.x + i.z*7919, i.y - i.z*104729)))*2.3283064e-10;
}

float vn(vec2 p) {
  vec2 i = floor(p), f = p - i;
  f = f*f*f*(f*(f*6. - 15.) + 10.);
  return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x),
      mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}

float facet(vec2 p) {
  vec2 s = p + (p.x + p.y)*.3660254, i = floor(s), f = s - i;
  bool b = f.x > f.y;
  vec3 w = b ? vec3(1. - f.x, f.x - f.y, f.y) : vec3(1. - f.y, f.y - f.x, f.x);
  return dot(w, vec3(h1(i), h1(i + (b ? vec2(1, 0) : vec2(0, 1))), h1(i + 1.)));
}

float vn3(vec3 p) {
  vec3 i = floor(p), f = p - i;
  f = f*f*(3. - 2.*f);
  return mix(mix(mix(h13(i), h13(i + vec3(1, 0, 0)), f.x),
      mix(h13(i + vec3(0, 1, 0)), h13(i + vec3(1, 1, 0)), f.x), f.y),
      mix(mix(h13(i + vec3(0, 0, 1)), h13(i + vec3(1, 0, 1)), f.x),
      mix(h13(i + vec3(0, 1, 1)), h13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float zig(float x) {
  float i = floor(x);
  return mix(h1(vec2(i, 71.)), h1(vec2(i + 1., 71.)), x - i);
}

