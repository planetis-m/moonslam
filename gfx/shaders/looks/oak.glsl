// Moss's oak, from sprout to tree.
// Numbers: 0 uOak.
//// vertex head
#define uOak NUMBER(0)
#define vOak vExtra

float pop(float x) {
  x = sat(x) - 1.;
  return 1. + x*x*(2.7*x + 1.7);
}

const vec4 CROWN[4] = vec4[](vec4(0., 0., 0., 0.),
    vec4(.48, 1.95, .12, .46), vec4(-.44, 2.28, -.14, .44), vec4(.1, 2.74, .05, .52));

void oak(inout vec3 p) {
  vec4 A = vOak = uOak;
  float f = floor(p.x/4. + .5), t = max(A.x, 0.), time = uClock,
      up = t <= 0. ? 0. : 1. - exp(-6.5*t)*cos(9.*t), thick = .3 + .7*smoothstep(0., .3, t);
  p.x -= f*4.;
  vec3 at = CROWN[int(f)].xyz;
  p = f < .5 ? vec3(p.x*thick, p.y*up, p.z*thick)
      : vec3(at.x*thick, at.y*up, at.z*thick)
      + p*pop((t - .08 - .07*f)/.24)*(1. - .4*A.y)*(1. - A.z);
  float b = p.y*p.y*.05;
  p.x += b*(1.1*exp(-4.*t)*sin(15.*t) + .17*sin(time*1.3 + A.w*40.));
  p.z += b*.14*sin(time*1.1 + A.w*71.);
  p.y *= 1. - A.z;
}

//// move
oak(p);
//// head
#define vOak vExtra

#include "plants.glsl"
//// detail
float nh = dot(s.N, normalize(s.L + s.V));
if (id == 70) {
  s.dark -= .05;
  draw(s, .8*pen(abs(fract(vX.w*3.5 + .25*sin(vX.z*7.)) - .5) - .4, .8));
} else if (id == 73) {
  s.lit = vec3(.4235, .7373, .2275);
  s.shade = vec3(.1216, .4157, .2824);
  s.tone = .1;
} else {
  grown(s, id, nh);
}
if (id != 70) {
  s.lit = mix(s.lit, vec3(.8235, .6353, .3059), vOak.y*.85);
  s.shade = mix(s.shade, vec3(.5412, .3529, .2353), vOak.y*.85);
}
s.line = sat(s.line);
