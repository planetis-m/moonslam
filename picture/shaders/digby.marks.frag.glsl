// Digby's scars and claw marks on the ground, screw threads in the air.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) in vec2 vQ;
layout(location = 1) in vec3 vW;
layout(location = 2) flat in vec4 vP;
layout(location = 3) flat in vec2 vK;
layout(location = 4) flat in vec3 vL;
layout(location = 5) flat in vec3 vS;
layout(location = 0) out vec4 oCol;
const vec3 EARTH = vec3(.6039, .3922, .251), EARTHD = vec3(.3294, .1882, .2431),
    LOAM = vec3(.4157, .2353, .2824), DEEP = vec3(.2549, .1412, .2667),
    HONEY = vec3(.9412, .8118, .5961), SLATE = vec3(.7059, .7647, .8549);

vec4 scar(vec2 q) {
  // How bright the paving is.
  whichPrint(vW);
  mainLight(vW);
  float bright = gNight && gEdge > 0. ? .45 : 1.;
  vec4 c = vec4(0.);
  float r = vP.z, seed = vP.y*97.;
  float l = length(q), d = l - r*vP.x*(.62 + .5*facet(q*2.1/r + seed));
  if (l > r*1.3) return c;
  ringed(c, INK, d, 1.5);
  put(c, LOAM, d);
  put(c, DEEP, max(d, -(facet(q*3.7/r + seed + 5.) - .52)*.3));
  for (int i = 0; i < 5; i++) {
    vec4 k = h4(vec2(float(i), seed));
    vec2 p = q - (k.xy - .5)*1.5*r*mix(.5, 1., vP.x);
    float s = r*(.13 + .12*k.z)*sat(vP.x*2. - k.w*.6);
    p = spin(p, k.w*6.);
    vec2 b = abs(p) - s*vec2(1., .72);
    float e = max(max(b.x, b.y), (abs(p.x) + abs(p.y))*.7071 - s*.95);
    if (s < .01) continue;
    ringed(c, INK, e, 1.5);
    put(c, k.z > .7 ? (vW.z < 0. ? SLATE : HONEY)*bright : EARTH, e);
    put(c, EARTHD, max(e, p.y + s*.1));
  }
  return c;
}

vec4 rake(vec2 q) {
  vec4 c = vec4(0.);
  float l = length(q), a = atan(q.x, q.y);
  if (a < -1.4 || a > 1.4) return c;
  for (int i = 0; i < 4; i++) {
    float f = (float(i) - 1.5)/1.5, m = f*vP.w*.74, out_ = vP.x*(1. - .05*f*f),
        t = (l - out_)/vP.y;
    float bend = m - .16*sin(sat(t)*3.14), w =
        .15*vP.z*pow(sat(1. - t), .6)*sat(t*9. + .55),
        d = max(abs(a - bend)*l - w, max(-t*vP.y - .1, (t - 1.)*vP.y));
    if (w < .006) continue;
    ringed(c, INK, d, 4.2);
    ringed(c, vL, d, 2.4);
    put(c, vS, d);
    put(c, PAPER, max(d, (a - bend)*l + w*.15));
  }
  return c;
}

vec4 thread(vec2 q) {
  float L = vP.x, k = vP.y, x = q.x/L, B = vK.y;
  if (x < -.1 || x > 1.1) return vec4(0.);
  float w = B*mix(pow(sat(1.02 - x), .8), .42 + .58*sat(x), vP.w)*(1. - .35*k),
      y = q.y/max(w, .001), s = asin(clamp(y, -1., 1.)), n = 3.4 + .6*vP.w,
      v = x*n - s/TAU*1.6 - vP.z;
  vec4 c = vec4(0.);
  if (abs(y) > 1.3) return c;
  float r = floor(v + .5), at = (r + s/TAU*1.6 + vP.z)/n,
      on = sm((at - k*k*1.25)/.16 + .5)*sm((1.06 - at)/.12),
      t = (.34 - .1*k)*on*sqrt(max(1. - y*y, 0.)), g = L/n, d = (abs(v - r) - t)*g*.86;
  if (on < .02) return c;
  if (abs(y) >= .995) d = max(d, (abs(y) - .995)*w);
  ringed(c, INK, d, 4.4);
  ringed(c, vL, d, 2.4);
  put(c, vS, d);
  put(c, PAPER, max(d, (v - r)*g + t*g*.1));
  return c;
}

void main() {
  int kind = int(vK.x + .5);
  paper(vQ);
  if (kind < 2 && outside(vW.xz) > .04) discard;
  vec4 c;
  c = kind == 0 ? scar(vQ) : kind == 1 ? rake(vQ) : thread(vQ);
  if (c.a < .004) discard;
  oCol = c;
}

