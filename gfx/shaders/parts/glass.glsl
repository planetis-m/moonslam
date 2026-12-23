// The mirror that Mira is made of, and its splinters.
const int M_SKY = 0;
const int M_HIGH = 1;
const int M_GROUND = 2;
const int M_NIGHT = 3;
const int M_CHINA = 4;
const int M_GOLD = 5;
const int M_HAIR = 6;
const int M_TEAM = 7;
const int M_SILK = 8;

float strip(float x, float mid, float half_, float g) {
  return fill(abs(fract(x - mid + .5) - .5) - half_, g);
}

float leaving() {
  return smoothstep(0., .35, uGhost.x);
}

void polish(inout Surf s) {
  s.tone = -.6;
  s.dark = -.6;
  if (!gNight) {
    s.shade = mix(s.shade, s.lit, mix(.5, 1., step(.12, dot(s.N, uSun.xyz))));
    s.shut = 1.;
  } else s.tone += 7.*leaving();
}

float star4(vec2 p, float r, float k) {
  p = abs(p);
  if (p.y > p.x) p = p.yx;
  float m = r*k;
  return dot(p - vec2(r, 0.), normalize(vec2(m, r - m)));
}

void sparkle(inout Surf s, vec2 p, float r) {
  float d = min(star4(p*vec2(1., .84), r, .11),
      min(length(p) - r*.17, star4(p - r*vec2(.52, .46), r*.36, .13))), g = grad(d),
      k = fill(d, g);
  draw(s, stroke(d - g*.8, g, .7)*(1. - k));
  s.line *= 1. - k;
  s.glow = max(s.glow, k);
  s.lit = mix(s.lit, vec3(1.), k);
}

void mirror(inout Surf s) {
  vec3 X = normalize(vG - s.N*dot(vG, s.N)), Y = cross(s.N, X), w = X*vX.z + Y*vX.w,
      up = normalize(vec3(.34, 1., .12));
  float nv = dot(s.N, s.V);
  vec3 R = reflect(-s.V, s.N), G = dot(s.N, up)*s.V + nv*up;
  G -= s.N*dot(G, s.N);
  G /= length(G) + .15;
  float x = dot(R, up)*1.3 + dot(R.xz, vec2(.5, -.3)) + dot(w, G)*1.7 + vX.x, g = grad(x);
  dye(s, M_SKY, 1.);
  dye(s, M_GROUND, strip(x, .14, .14, g));
  dye(s, M_NIGHT, strip(x, .335, .055, g));
  dye(s, M_HIGH, strip(x, .89, .11, g));
  float t = fract(x), l = bars(t/.036, .15 + .7*sat((t - .15)/.13))*step(.15,
      t)*step(t, .285);
  dye(s, M_NIGHT, l*sat(1.5 - g/.036*2.2));
  s.h = x/1.7;
  s.dh = g/1.7;
  s.line = 0.;
  polish(s);
  g = grad(vX.y);
  l = fill(vX.y - g*min(.0035/s.px, .55*uView.w), g);
  dye(s, M_SKY, l);
  draw(s, l*leaving());
}

vec3 now(vec3 v, mat3 S, vec3 N) {
  vec3 n = normalize(vO), x = normalize(cross(n, abs(dot(n, S[1])) > .9 ? S[0] : S[1])),
      X = normalize(vG - N*dot(vG, N));
  return N*dot(v, n) + X*dot(v, x) + cross(N, X)*dot(v, cross(n, x));
}

vec4 star(vec3 left) {
  float q = atan(left.z, left.x)*3.8197 + uClock*.8, slot = floor(q);
  return vec4(q - slot, h4(vec2(mod(slot, 24.)*1.7, 3.)).xyz);
}

void glint(inout Surf s, vec3 c, float t, float r) {
  vec3 A = normalize(vec3(-uLook.z, 0., uLook.x));
  sparkle(s, -vec2(dot(c, A), dot(c, cross(A, uLook.xyz))),
      r*smoothstep(0., .16, t)*smoothstep(1., .7, t) + 1e-4);
}

void paler(inout Surf s) {
  s.lit = mix(s.lit, vec3(.96, .95, 1.), .22*uTwin);
  s.shade = mix(s.shade, vec3(.7, .66, .9), .26*uTwin);
}

void crest(inout Surf s) {
  s.line = 0.;
  dye(s, M_SKY, 1.);
  s.shine = 1.;
  s.spec = vec3(1.);
  s.shade = mix(s.shade, vec3(1., .97, 1.), .6);
  polish(s);
}

