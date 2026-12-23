// Khep's rays, bows, prints, stars and blazes.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;

#include "rose.glsl"

layout(location = 0) in vec2 vQ;
layout(location = 1) in vec3 vW;
layout(location = 2) flat in vec4 vP;
layout(location = 3) flat in vec4 vR;
layout(location = 4) flat in vec3 vD;
layout(location = 5) flat in vec3 vE;
layout(location = 6) flat in int vK;
const vec3 GOLD = vec3(1., .8235, .3686), AMBER = vec3(.8784, .5725, .1647),
    FIRE = vec3(1., .6039, .1804);

float hand(vec2 p, float o, out float cracks) {
  float d = cap(p, vec2(-.01, .13), vec2(-.01, .34), .155, .205);
  cracks = 9.;
  for (int i = 0; i < 4; i++) {
    float f = float(i) - 1.5, a = -f*mix(.02, .26, o),
        l = mix(.1, .4 - .055*abs(f + .35), o);
    vec2 b = vec2(-f*.112 - .01, .42 - .02*f*f), e = b + l*vec2(sin(a), cos(a));
    d = melt(d, cap(p, b, e, .066, .056), .035);
    if (i > 0)
      cracks = min(cracks, seg(p, vec2(-f*.112 + .046, .37), vec2(-f*.112 + .046, .56)));
  }
  vec2 t = vec2(.17, .15), e = t + mix(vec2(-.1, .26), vec2(.25, .26), o);
  return melt(d, cap(p, t, e, .078, .058), .05*o + .005);
}

vec4 ray(vec2 q) {
  float L = vP.x, h = vP.w, t = clamp(q.y/L, 0., 1.), x = q.x - 4.*vP.y*t*(1. - t),
      w = vP.z*mix(1., .42, t);
  vec4 o = vec4(0.);
  float slope = 4.*vP.y*(1. - 2.*t)/L, body =
      max(abs(x)/sqrt(1. + slope*slope) - w, max(vR.z - q.y, q.y - L));
  float end = -4.*vP.y/L, c1 = 1./sqrt(1. + end*end), s1 = end*c1;
  vec2 p = vec2(q.x, q.y - L);
  p = vec2(p.x*c1 - p.y*s1, p.x*s1 + p.y*c1)/h;
  p.x *= vR.y;
  float cracks, fist = hand(p, vR.x, cracks)*h,
      cuff = max(abs(p.y + .015) - .062, abs(p.x) - .15)*h;
  float all = min(min(body, fist), cuff);
  ringed(o, INK, all, 3.);
  if (all > G) return o;
  put(o, GOLD, min(body, fist));
  put(o, AMBER, max(body, x));
  put(o, AMBER, max(fist, (p.x + .11 + .1*p.y)*h));
  over(o, INK, stroke(cracks*h, G, .8)*(1. - vR.x)*fill(fist, G));
  ringed(o, INK, cuff, 1.6);
  put(o, vD, cuff);
  put(o, vE, max(cuff, (p.x + .04)*h));
  return o;
}

vec4 bow(vec2 q) {
  float r = vP.x, l = length(q), a = atan(q.x, q.y)/vP.y, k = sat(1. - a*a),
      w = vP.z*pow(k, .62), in_ = r - l;
  vec4 o = vec4(0.);
  if (abs(a) > 1.02) return o;
  float n = floor((a*.5 + .5)*13.), long_ =
      w*(1. - vP.w*(.35 + .65*h1(vec2(n, 5. + vR.z)))), d = max(-in_, in_ - long_),
      notch = (.5 - abs(fract((a*.5 + .5)*13.) - .5))/13.*2.*vP.y*l;
  d = max(d, min(in_ - w*.42*(1. - vP.w), .05*vP.w*vP.z - notch));
  ringed(o, INK, d, 2.6);
  put(o, vD, d);
  put(o, vE, max(d, w*.46 - in_));
  put(o, PAPER, max(d, in_ - w*.17));
  return o;
}

vec4 print_(vec2 q) {
  float r = vP.x;
  vec4 o = vec4(0.);
  vec2 p = spin(q, vP.z);
  float d = rose(p, r), i = rose(p, r*.55);
  if (d > .1*r + 3.*G) return o;
  float on = step(.02, vP.y);
  over(o, vE, stroke(d, G, 1.7*vP.y)*on);
  over(o, vE, stroke(i, G, 1.1*vP.y)*on);
  return o;
}

vec4 star4(vec2 q) {
  float r = vP.x*vP.z;
  vec4 o = vec4(0.);
  if (r < .02) return o;
  vec2 p = spin(q, (1. - vP.z)*1.5);
  float d = spark(p, r, .3), b = length(p) - r*.2;
  ringed(o, INK, min(d, b), 5.);
  if (min(d, b) > G) return o;
  float a = atan(p.x, p.y), i = mod(floor(a/(PI*.5) + .5) + 4., 4.);
  bool on = i < vP.y - .5;
  bool lit = fract(a/(PI*.5) + .5) > .5;
  put(o, vD, d);
  float in_ = d + .055*r;
  put(o, on ? lit ? GOLD : AMBER : lit ? vec3(.2627, .2118, .6039)
      : vec3(.1216, .0863, .3216), in_);
  if (on) put(o, PAPER, max(in_ + .085*r, -abs(abs(p.x) - abs(p.y)) + .2*r));
  ringed(o, INK, b, 1.5);
  put(o, vP.y > .5 ? PAPER : GOLD, b);
  return o;
}

vec4 blaze(vec2 q) {
  float r = vP.x, k = vP.y, l = length(q), a = atan(q.x, q.y);
  vec4 o = vec4(0.);
  float grow = outq(k*3.)*(1. - .1*k), lick = .1*sin(a*8. + l/r*9. - k*14.)*sat(l/r*2.);
  vec2 p = spin(q, lick + .25*k);
  float d = min(spark(p, r*grow, .3), spark(vec2(p.x + p.y, p.y - p.x)*.7071,
      r*.62*grow, .42)), hole = r*(1.02*k*k + .04)*(1. + .1*sin(a*12. + vP.z)) - l;
  d = max(d, k > .25 ? hole : -9.);
  ringed(o, INK, d, 5.);
  if (d > G) return o;
  put(o, FIRE, d);
  put(o, GOLD, d + .055*r);
  put(o, PAPER, d + .13*r);
  return o;
}

void main() {
  if (vK < 3 && outside(vW.xz) > .04) discard;
  paper(vQ);
  vec4 o;
  switch (vK) {
    case 0:
      o = ray(vQ);
      break;
    case 1:
      o = bow(vQ);
      break;
    case 2:
      o = print_(vQ);
      break;
    case 3:
      o = star4(vQ);
      break;
    default:
      o = blaze(vQ);
  }
  if (o.a < .004) discard;
  oCol = o;
}

