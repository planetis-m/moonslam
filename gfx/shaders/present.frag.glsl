// Fits the drawn picture to the window: COPY as is, SHRINK by area, or enlarge
// along edges.
layout(set = 2, binding = 0) uniform sampler2D uPic;
layout(set = 3, binding = 0, std140) uniform Size {
  vec4 uSize;
};  // from, to

layout(location = 0) out vec4 o;
#if defined(COPY)

void main() {
  o = vec4(texelFetch(uPic, ivec2(gl_FragCoord.xy), 0).rgb, 1.);
}

#elif defined(SHRINK)

void under(float x, float r, out vec2 at, out vec2 share) {
  float a = x - r*.5, b = x + r*.5, i = floor(a + 1e-3), w0 = min(b, i + 1.) - a,
      w1 = clamp(b - i - 1., 0., 1.);
  at = vec2(i + .5 + w1/(w0 + w1), i + 2.5);
  share = vec2(w0 + w1, clamp(b - i - 2., 0., 1.))/r;
}

void main() {
  vec2 r = uSize.xy/uSize.zw, c = gl_FragCoord.xy*r, k = 1./uSize.xy, x, y, u, v;
  under(c.x, r.x, x, u);
  under(c.y, r.y, y, v);
  o = vec4((texture(uPic, vec2(x.x, y.x)*k).rgb*u.x
      + texture(uPic, vec2(x.y, y.x)*k).rgb*u.y)*v.x
      + (texture(uPic, vec2(x.x, y.y)*k).rgb*u.x
      + texture(uPic, vec2(x.y, y.y)*k).rgb*u.y)*v.y, 1.);
}

#else
ivec2 end;

vec4 at(ivec2 i) {
  vec3 c = texelFetch(uPic, clamp(i, ivec2(0), end), 0).rgb;
  return vec4(c, dot(c, vec3(.5, 1., .25)));
}

vec2 way = vec2(0.);
float sure = 0.;

void look(float a, float b, float c, float d, float e, float w) {
  vec2 g = vec2(d - b, e - a), m = max(vec2(max(abs(d - c), abs(c - b)),
      max(abs(e - c), abs(c - a))), vec2(1e-5)), s = clamp(abs(g)/m, 0., 1.);
  way += g*w;
  sure += dot(s, s)*w;
}

vec3 sum = vec3(0.);
float all = 0.;
vec2 dir, scale;
float lob, end2;

void tap(vec2 d, vec4 c) {
  vec2 v = vec2(dot(d, dir), dot(d, vec2(-dir.y, dir.x)))*scale;
  float q = min(dot(v, v), end2), b = .4*q - 1., a = lob*q - 1.;
  float w = (1.5625*b*b - .5625)*a*a;
  sum += c.rgb*w;
  all += w;
}

void main() {
  end = ivec2(uSize.xy) - 1;
  vec2 p = gl_FragCoord.xy*uSize.xy/uSize.zw - .5, f = floor(p);
  ivec2 i = ivec2(f);
  f = p - f;
  vec4 b = at(i + ivec2(0, -1)), c = at(i + ivec2(1, -1)), e = at(i + ivec2(-1, 0)),
      F = at(i), g = at(i + ivec2(1, 0)), h = at(i + ivec2(2, 0)), j = at(i + ivec2(-1, 1)),
      k = at(i + ivec2(0, 1)), l = at(i + ivec2(1, 1)), m = at(i + ivec2(2, 1)),
      n = at(i + ivec2(0, 2)), q = at(i + ivec2(1, 2));
  look(b.w, e.w, F.w, g.w, k.w, (1. - f.x)*(1. - f.y));
  look(c.w, F.w, g.w, h.w, l.w, f.x*(1. - f.y));
  look(F.w, j.w, k.w, l.w, n.w, (1. - f.x)*f.y);
  look(g.w, k.w, l.w, m.w, q.w, f.x*f.y);
  float s = dot(way, way);
  dir = s < 3e-5 ? vec2(1., 0.) : way/sqrt(s);
  sure = sure*.5;
  sure *= sure;
  scale = vec2(1. + (1./max(abs(dir.x), abs(dir.y)) - 1.)*sure, 1. - .5*sure);
  lob = .5 - .29*sure;
  end2 = 1./lob;
  tap(vec2(0., -1.) - f, b);
  tap(vec2(1., -1.) - f, c);
  tap(vec2(-1., 0.) - f, e);
  tap(-f, F);
  tap(vec2(1., 0.) - f, g);
  tap(vec2(2., 0.) - f, h);
  tap(vec2(-1., 1.) - f, j);
  tap(vec2(0., 1.) - f, k);
  tap(vec2(1.) - f, l);
  tap(vec2(2., 1.) - f, m);
  tap(vec2(0., 2.) - f, n);
  tap(vec2(1., 2.) - f, q);
  o = vec4(clamp(sum/all, min(min(F.rgb, g.rgb), min(k.rgb, l.rgb)),
      max(max(F.rgb, g.rgb), max(k.rgb, l.rgb))), 1.);
}

#endif
