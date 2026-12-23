// Moss's hedges.
// Numbers: 0 uAge, 1 uLot.
//// vertex head
#define uAge NUMBER(0)
#define uLot NUMBER(1)
#define vBit vExtra

const vec4 HUB[63] = vec4[](vec4(0., 0., 0., 0.),
    vec4(0., 0., 0., 1.), vec4(-.5428, .365, .4738, 2.1058),
    vec4(.1447, .4184, .4379, 2.1975), vec4(.752, .4028, .4398, 2.0608),
    vec4(-.8781, .7633, .4724, 2.4523), vec4(-.4456, .8173, .4762, 2.3132),
    vec4(-.0911, .7416, .4494, 2.6365), vec4(.3167, .7951, .4615, 2.2861),
    vec4(.6454, .7906, .4618, 2.5811), vec4(-.6609, 1.1736, .4409, 2.7051),
    vec4(-.287, 1.1771, .4834, 2.4064), vec4(.106, 1.144, .4728, 2.581),
    vec4(.4875, 1.1441, .4506, 2.6934), vec4(.8567, 1.1012, .4659, 2.7702),
    vec4(-.8286, 1.4644, .3062, 2.6348), vec4(-.4975, 1.4317, .2855, 2.8737),
    vec4(-.0727, 1.4589, .3228, 2.8019), vec4(.2654, 1.4444, .2989, 2.5761),
    vec4(.6435, 1.4003, .2837, 2.3172), vec4(-.6406, 1.5524, .0599, 2.7463),
    vec4(-.103, 1.5624, .0749, 2.7881), vec4(.3, 1.5402, .0763, 2.8658),
    vec4(.7921, 1.5489, .0588, 2.5839), vec4(-.5101, .403, -.4397, 2.2678),
    vec4(.133, .4158, -.4716, 2.2101), vec4(.7836, .4285, -.4442, 2.5514),
    vec4(-.8619, .7608, -.4484, 2.6521), vec4(-.4909, .8183, -.4591, 2.4704),
    vec4(-.061, .7897, -.4747, 2.5197), vec4(.2928, .7848, -.4726, 2.262),
    vec4(.6788, .7714, -.4905, 2.3792), vec4(-.6338, 1.1541, -.4748, 2.208),
    vec4(-.3297, 1.1602, -.4402, 2.3625), vec4(.113, 1.1576, -.4379, 2.4317),
    vec4(.4925, 1.1553, -.4486, 2.5268), vec4(.8104, 1.1618, -.4502, 2.6305),
    vec4(-.8043, 1.4226, -.317, 2.8698), vec4(-.4443, 1.4206, -.3009, 2.3835),
    vec4(-.0595, 1.4136, -.2869, 2.8388), vec4(.3385, 1.4387, -.3038, 2.6436),
    vec4(.6985, 1.4676, -.2785, 2.4629), vec4(-.6425, 1.5427, -.0524, 2.7416),
    vec4(-.0965, 1.571, -.0701, 2.5266), vec4(.3162, 1.5597, -.0649, 2.7646),
    vec4(.819, 1.5552, -.0546, 2.7171), vec4(0., 1.36, .63, 3.294),
    vec4(0., 1.36, -.63, 3.294), vec4(-.6333, 1.34, .65, 4.196), vec4(0., 1.34, .65, 4.392),
    vec4(.6333, 1.34, .65, 4.588), vec4(-.6333, 1.34, -.65, 4.196),
    vec4(0., 1.34, -.65, 4.392), vec4(.6333, 1.34, -.65, 4.588), vec4(-.56, 1.62, .2, 5.49),
    vec4(.5, 1.64, -.24, 5.588), vec4(-.3, .74, .62, 5.686), vec4(.42, .68, -.63, 5.784),
    vec4(-.24, 1.42, -.12, 6.539), vec4(.44, 1.46, .14, 6.686), vec4(.02, 1.4, .24, 6.833),
    vec4(.58, .02, .62, 7.686), vec4(-.44, .02, -.64, 7.882));

float pop(float x) {
  x = sat(x) - 1.;
  return 1. + x*x*(2.7*x + 1.7);
}

float wild(float x) {
  vec2 w = (place()*vec4(x, 0., 0., 1.)).xz;
  return 1. + .085*sin(w.x*1.1 + w.y*1.37) + .065*sin(w.x*2.7 - w.y*2.3 + 1.7);
}

void turnX(inout vec3 v, float a) {
  float c = cos(a), s = sin(a);
  v.yz = vec2(c*v.y - s*v.z, s*v.y + c*v.z);
}

void hedge(inout vec3 p, inout vec3 n, inout vec3 g) {
  vec4 A = uAge, B = uLot;
  float f = floor(p.x/4. + .5), t = A.x, time = uClock;
  p.x -= f*4.;
  vec4 H = HUB[int(f)];
  int kind = int(H.w);
  float late = fract(H.w), die = fract(sin(B.x*91.7 + f*12.9898)*43758.5453),
      side = sign(H.z);
  vec3 at = H.xyz, q = p - at;
  float up = t <= 0. ? 0. : 1. - exp(-7.*t)*cos(8.*t),
      wide = .38 + .62*smoothstep(0., .33, t), dry = clamp(A.y*1.7 - .7*die, 0., 1.),
      k = 1.;
  bool all_ = kind == 0 || kind == 1;
  if (all_) {
    at = p;
    q = vec3(0.);
  }
  if (kind == 1) {
    up = pop(t/.16);
    wide = .7 + .3*smoothstep(0., .2, t);
  } else if (kind == 2) {
    k = pop((t - .06 - .2*late)/.22)*(1. - .42*dry)*(.9 + .22*die);
    q.y -= dry*.5*length(q.xz);
  } else if (kind == 3) {
    at.x += q.x*pop((t - .02)/.24)*(1. - smoothstep(.1, .6, A.z));
    q.x = 0.;
  } else if (kind == 4) {
    float b = max(0., t - .04 - .2*late);
    k = pop(b/.14);
    float a = 1.3*exp(-5.*b)*cos(11.*b) + .15*sin(time*2.3 + at.x*1.9 + B.x*40.)
        + .07*sin(time*5.1 + at.x*3.) - .5*A.w - .7*dry*dry;
    turnX(q, -side*a);
    turnX(n, -side*a);
  } else {
    bool bloom = kind == 5;
    k = pop((t - .24 - .5*late - (bloom ? .34 : 0.))/.24)*step(die,
        bloom ? 1. : kind == 7 ? .5 : .75)*(1. - .3*dry)*(bloom ? 1.5 : 1.);
    if (kind == 6)
      q.x += q.y*q.y*(.11*sin(time*1.7 + B.x*30. + at.x*2.) + .5*dry)
          + .1*q.y*sin(time*31.)*B.w;
  }
  float dx = at.x - B.z, room = A.w*exp(-1.7*dx*dx);
  at.x += .55*room*dx/(abs(dx) + .3);
  up *= 1. - .52*room;
  k *= 1. - .25*room;
  float fall = A.z, down = smoothstep(.5*die, .5*die + .45, fall),
      over = 1. - smoothstep(.72, 1., fall), thin = 1. - .3*dry;
  at.y *= up*wild(all_ ? p.x : at.x);
  at.xz += .05*B.w*vec2(sin(time*43. + f*2.1), cos(time*37. + f*1.7));
  if (kind == 1) p = vec3(at.x, at.y*(1. - fall), at.z*wide*sqrt(over));
  else if (kind == 0)
    p = vec3(at.x, at.y*thin*(1. - smoothstep(0., .8, fall)),
        at.z*wide*thin*(1. - .85*smoothstep(0., .8, fall)));
  else
    p = vec3(at.x, at.y*(1. - down) + .04*down, at.z*wide*(1. - .16*dry)*(1. + .5*down))
        + q*vec3(1., 1. - .9*down, 1.)*k*over;
  vBit = vec4(dry, die, B.x, A.z);
}

//// move
hedge(p, n, g);
//// head
#define vBit vExtra

#include "plants.glsl"
//// detail
float nh = dot(s.N, normalize(s.L + s.V));
float dry = vBit.x;
bool cloth = false;
if (id == 73) {
  s.lit = vec3(.2353, .6039, .3059);
  s.shade = vec3(.1098, .3608, .2824);
  s.tone = .1;
  s.dark += .1;
} else if (id == 108) {
  s.lit = vec3(.6039, .4157, .2824);
  s.shade = vec3(.3294, .1882, .2902);
  s.h = vQ.x*.4 + vQ.z;
  s.dh = grad(s.h);
  s.tone = .08;
  draw(s, .8*cut(ticks(vec2(vQ.x, vQ.z)*1.4 + vBit.z*9., .42, .7)/1.4));
} else if (id == 90) {
  cloth = true;
  s.dark -= .1;
  s.N = normalize(s.N*.45 + vec3(0., .55*clamp(s.N.y*8. + .8, -1., 1.), 0.));
  draw(s, .8*pen(vX.z - .14, .6));
  draw(s, .7*thread((1. - vX.z)*(1. - abs(vX.w))*.3 - .035, vX.z*.66, .05, .5));
} else if (id == 91) {
  cloth = true;
  metal(s, 1.);
} else if (id == 82) {
  s.dark -= .1;
  vec2 w = vec2(vX.z/TAU*5., vX.w*9.);
  w.x += .5*mod(floor(w.y), 2.);
  vec2 e = fract(w) - .5;
  paint(s, vec3(1., .97, .88), vec3(.8745, .8157, .7686),
      cut((length(e*vec2(1.1, .9)) - .27)*.1));
  s.shine = cut(.978 - nh);
} else if (id == 66) {
  s.dark -= .1;
  s.tone = .02;
  draw(s, .7*cut(abs(vX.w) - .06*(1. - vX.z))*step(vX.z, .6));
} else if (id == 74) cloth = true;
else {
  grown(s, id, nh);
  if (id == 72 && m == M_LEAF) {
    float k = step(.7, vBit.y);
    s.lit = mix(s.lit, vec3(.6039, .8314, .2667), k);
    s.shade = mix(s.shade, vec3(.2275, .5412, .298), k);
  }
}
if (!cloth) {
  s.lit = mix(s.lit, vec3(.8235, .6353, .3059), dry*.85);
  s.shade = mix(s.shade, vec3(.5412, .3529, .2353), dry*.85);
  s.tone += .1*dry;
}
s.line = sat(s.line);
