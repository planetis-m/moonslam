// Confetti and streamers.
// CHEAP PENLESS PLAIN
// Shared numbers: 0 uBow, 1 uToss (3), 4 whose side is theirs. Fixed numbers:
// 2 for each piece: where it starts and its hue; its heading and its side.
// A vertex says which piece it belongs to in aX.x.
//// vertex head
#define uBow SHARED(0)

#include "bow.glsl"

#define uToss(i) SHARED(1 + (i))
layout(location = 11) flat out vec3 vBit;

mat3 turn(vec3 a, float w) {
  float c = cos(w), s = sin(w);
  return mat3(c + a.x*a.x*(1. - c), a.x*a.y*(1. - c) + a.z*s, a.x*a.z*(1. - c) - a.y*s,
      a.x*a.y*(1. - c) - a.z*s, c + a.y*a.y*(1. - c), a.y*a.z*(1. - c) + a.x*s,
      a.x*a.z*(1. - c) + a.y*s, a.y*a.z*(1. - c) - a.x*s, c + a.z*a.z*(1. - c));
}

//// move
// For CHEAP shapes.
// PENLESS: without contour lines.
{
  int k_ = int(aX.x + .5)*2;
  vec4 a_ = FIXED(k_), b_ = FIXED(k_ + 1);
  M4 = mat4(1.);
  M4[3] = vec4(a_.xyz, 1.);
  M4[0].w = a_.w;
  M4[1].w = b_.x;
  M4[2].w = abs(b_.y - SHARED(4).x);
  vX.x = 0.;
  gBase = a_.xyz;
}
{
  vec4 a = h4(M4[3].xz*3.1 + M4[0].w*70.), b = h4(M4[3].zx*2.3 + M4[0].w*90.);
  vec4 T = uToss(int(a.x*2.99));
  bool band = b.x < .17;
  float life = 3.3 + 1.7*a.z, t = T.x - a.y*a.y*2.3, u = aX.z, v = aX.w - .5;
  if (T.z <= b.w || abs(T.y - M4[2].w) > .5 || t <= 0. || t >= life + .7)
    p = vec3(0., -99., 0.);
  else {
    float yaw = M4[1].w, q = max(band ? t - u*.55 : t, 0.), k = band ? 1.7 : 2.3,
        fall = band ? 1.5 : 1. + .7*b.y, e = exp(-k*q), E = (1. - e)/k, w = 1.5 + 1.6*b.z,
        f = b.y*TAU, wide = smoothstep(0., .15, q);
    vec3 D = vec3(sin(yaw), 0., cos(yaw)), S = vec3(D.z, 0., -D.x),
        V = D*(1. + 5.*a.w) + S*(b.z - .5)*7.;
    V.y = (band ? 9. : 8.5) + 6.5*fract(a.w*7.3);
    vec3 P = V*E;
    P.y = (V.y + fall)*E - fall*q;
    P += (S*sin(q*w + f) + D*.6*cos(q*w*.8 + f))*.42*wide;
    float gone = 1. - smoothstep(life - .5, life, band ? t - (1. - u)*.6 : t);
    if (band) {
      vec3 way = V*e;
      way.y = (V.y + fall)*e - fall;
      way += S*cos(q*w + f)*w*.42;
      way = normalize(way + vec3(1e-3));
      vec3 W = normalize(cross(way, vec3(.02, 1., .01)));
      W = turn(way, u*7. + t*2. + f)*W;
      n = normalize(cross(W, way));
      p = P + W*v*.16*(1. + .8*uPrint.z)*gone;
    } else {
      mat3 R = turn(normalize(vec3(b.y - .5, .8, a.w - .5)),
          t*w*1.6 + f)*turn(normalize(vec3(1., .3*a.z, .2)), t*(3. + 3.*b.z) + f*2.);
      vec2 c = vec2(u - .5, v)*vec2(.44, .29)*(.8
          + .5*a.z)*(1. + .75*uPrint.z)*gone*smoothstep(0., .1, t);
      p = P + R*vec3(c, .25*c.x*c.x*4.);
      n = R*vec3(-c.x*2., 0., 1.);
    }
    float y = M4[3].y + p.y, z = M4[3].z + p.z;
    if (y > 2.3) p.y -= (y - 2.3)*bowed(z)*.76;
  }
  vBit = vec3(fract(a.y*13.7), M4[2].w, a.z);
}
//// head
layout(location = 11) flat in vec3 vBit;
const vec3 SHIRT[18] = vec3[](vec3(.4824, .6157, .7412),
    vec3(.298, .4, .6196), vec3(.3294, .451, .6235), vec3(.2157, .2902, .5098),
    vec3(.702, .7765, .8314), vec3(.4824, .5608, .7216), vec3(.7412, .5098, .4784),
    vec3(.5412, .298, .4314), vec3(.5843, .3373, .3922), vec3(.4039, .1843, .3451),
    vec3(.8588, .7255, .6706), vec3(.6275, .4471, .5569), vec3(.7882, .6471, .3686),
    vec3(.5412, .3373, .3843), vec3(.498, .4157, .5922), vec3(.2941, .2275, .451),
    vec3(.7843, .7373, .6588), vec3(.498, .4353, .6118));
//// detail
{
  int k = int(vBit.x*9.99), o = int(vBit.y + .5)*6;
  vec3 A = vec3(.9569, .9176, .8471), B = vec3(.7765, .7294, .8784);
  if (k > 8) {
    A = vec3(.902, .7137, .3059);
    B = vec3(.6588, .3922, .3059);
  } else if (k > 7) {
    A = SHIRT[o];
    B = SHIRT[o + 1];
  } else if (k > 5) {
    A = SHIRT[o + 4];
    B = SHIRT[o + 5];
  }
  float g = grad(vX.w), e = min(.5 - abs(vX.w - .5), 1.);
  s.lit = A;
  s.shade = B;
  s.dark = -.14;
  s.soft = 0.;
  s.shine = 0.;
  s.line = .75*stroke(e, g, 1.);
  if (gNight && vBit.z > .3) {
    s.lit *= vec3(1., .8, .55);
    s.shade = s.lit*vec3(.62, .5, .62);
    s.glow = 1.;
  }
}
