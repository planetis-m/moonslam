// Moss's brambles.
// Numbers: 0 uTie.
//// vertex head
#define uTie NUMBER(0)
#define vTie vExtra

vec3 runner(float k, float t, float die) {
  float odd = mod(k, 2.)*2. - 1., a = (k/5. + die)*TAU + odd*(t - .5)*2.7,
      up = sin(PI*clamp(t, 0., 1.));
  return vec3(sin(a), 0., cos(a))*mix(1.42, 1.02, up)
      + vec3(0., (.5 + .28*k)*pow(max(up, 0.), .8) - .06, 0.);
}

void tie(inout vec3 p, inout vec3 n, inout vec3 g) {
  vec4 A = vTie = uTie;
  float k = floor(p.x/4. + .5), t = p.z/3., have = clamp(A.x*1.25 - .06*k, 0., 1.),
      s = min(t, have), thick = smoothstep(-.001, .14, have - t)*(1. - .35*A.y);
  p.x -= k*4.;
  vec3 c = runner(k, s, A.z), T = normalize(runner(k, s + .01, A.z)
      - runner(k, s - .01, A.z)), S = normalize(cross(T, vec3(c.x, .5, c.z))),
      U = cross(S, T);
  p = c + (S*p.x + U*p.y)*thick;
  n = S*n.x + U*n.y + T*n.z;
  g = S*g.x + U*g.y + T*g.z;
}

//// move
tie(p, n, g);
//// head
#define vTie vExtra

#include "plants.glsl"
//// detail
float nh = dot(s.N, normalize(s.L + s.V));
if (id == 101) {
  s.dark -= .1;
  draw(s, .7*pen(abs(fract(vX.z*5.) - .5) - .44, .7));
} else if (id == 102) {
  float t = vX.z;
  dye(s, M_TEAM, cut(.42 - t));
  draw(s, .8*pen(t - .42, .7));
  s.shine = cut(.93 - nh)*step(.42, t);
  s.dark -= .2;
} else {
  grown(s, id, nh);
}
s.lit = mix(s.lit, vec3(.7176, .6275, .2902), vTie.y*.7);
s.shade = mix(s.shade, vec3(.4196, .3529, .2039), vTie.y*.7);
s.line = sat(s.line);
