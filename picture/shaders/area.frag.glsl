// Areas of danger, outlines, chevrons, paths and torn rings on the ground.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;

layout(location = 0) in vec2 vQ;
layout(location = 1) in vec2 vP;
layout(location = 2) flat in vec4 vA;
layout(location = 3) flat in vec4 vB;
layout(location = 4) flat in vec4 vC;
layout(location = 5) flat in vec4 vD;
layout(location = 6) flat in vec4 vE;
layout(location = 7) flat in vec4 vF;

const vec3 DARKLINE = vec3(.1, .035, .16);

void main() {
  if (vD.w <= .15 && outside(vP) > .04) discard;
  vec2 q = vQ, gx = dFdx(q), gy = dFdy(q);
  int kind = int(vE.w + .5) & 31, shape = kind & 7;
  float fine = uView.w*.5;
  vec3 ink = vC.rgb;
#define PER(n) max(length(vec2(dot(n, gx), dot(n, gy))), 1e-5)
  float l = max(length(q), 1e-4), r = vB.x, w = vB.y;
  if (shape < 4) {
    float d, s, ds, f, df;
    vec2 n = q/l;
    float round_ = turning(q, gx, gy);
    if (shape == 0) {
      d = l - r;
      s = atan(q.x, q.y)*r;
      ds = round_*r;
      f = l/r;
      df = PER(n)/r;
    } else if (shape == 3) {
      bool out_ = l - r > w - l;
      d = out_ ? l - r : w - l;
      s = atan(q.x, q.y)*r;
      ds = round_*r;
      f = (l - w)/max(r - w, 1e-3);
      df = PER(n)/max(r - w, 1e-3);
      if (!out_) n = -n;
    } else if (shape == 2) {
      float x = abs(q.x) - w, a = abs(q.y - r*.5) - r*.5;
      f = q.y/max(r, 1e-3);
      df = PER(vec2(0., 1.))/max(r, 1e-3);
      if (x > a) {
        d = x;
        n = vec2(sign(q.x), 0.);
        s = q.y;
        ds = PER(vec2(0., 1.));
      } else {
        d = a;
        n = vec2(0., sign(q.y - r*.5));
        s = q.x + w;
        ds = PER(vec2(1., 0.));
      }
    } else {
      vec2 c = vec2(cos(w), -sin(w));
      float a = l - r, b = dot(vec2(abs(q.x), q.y), c);
      f = l/r;
      df = PER(n)/r;
      if (a > b) {
        d = a;
        s = atan(q.x, q.y)*r;
        ds = round_*r;
      } else {
        d = b;
        n = vec2(c.x*sign(q.x), c.y);
        s = l;
        ds = PER(q/l);
      }
    }
    if (vB.z < 0.) {
      vec2 c = vec2(cos(w), sin(w)), e = normalize(vec2(r*c.y, r*c.x + vB.z)),
          v = vec2(abs(q.x), q.y);
      float a = dot(v + vec2(0., vB.z), vec2(-e.y, e.x)), b = dot(v, vec2(c.x, -c.y)),
          x = q.x < 0. ? -1. : 1.;
      d = max(a, b);
      n = a > b ? vec2(-e.y*x, e.x) : vec2(c.x*x, -c.y);
    }
    float g = PER(n);
    if (kind < 8) {
      float in_ = fill(d, g), u = d;
      if (in_ <= 0.) discard;
      vec2 dir = vec2(cos(vF.w), sin(vF.w)), Q = vB.w > 0. ? vP : q;
      float h = dot(Q, dir) + vF.y, dh = max(
          length(vec2(dFdx(dot(Q, dir)), dFdy(dot(Q, dir)))), 1e-5), T = uPrint.x*2.1,
          deep = vF.z < 0. ? smoothstep(0., 1., u/vF.z) : 1.,
          a = vE.x*(vF.z > 0. ? pow(sat(1. + u/vF.z), 1.3) : deep),
          e = vE.z >= 1. ? 0. : engrave(h, dh, a, T);
      if (vE.z > 0.) {
        float b = vE.z >= 1. ? 1. : fill(f - vE.z, df);
        if (b > 0.) e = mix(e, engrave(h, dh, max(a, vE.y), T), b);
        if (vE.z < 1.) e = max(e, band(f - vE.z, max(1.6*fine*df, .03/max(r, 1.)), df));
      }
      over(vB.z < 0. ? mix(ink, vD.rgb, fill(q.x, PER(vec2(1., 0.)))) : vD.rgb,
          vF.x*in_*deep);
      over(mix(ink, WHITE, max(vB.z, 0.)), e*in_);
    } else if (kind < 16) {
      float lw = max(vE.x, vE.y*fine*g);
      if (vF.x < 0.) {
        float x = s/(PI*r*vF.w);
        if (abs(x) >= 1.) discard;
        lw *= 1. - x*x;
      }
      float c = max(1.3*fine*g, min(lw*.24, .03));
      if (d > c + g*2. || d < -lw - c - g*2. - vE.z*1.5) discard;
      float a = band(d, lw, g), b = band(d - c, lw + c*2., g);
      if (vF.x > 0.) {
        float x = s/vF.x - vF.y, dx = ds/vF.x;
        a *= bars(x, vF.w, dx);
        b *= bars(x, min(1., vF.w + 2.*c/vF.x), dx);
      }
      if (vE.z > 0.) {
        float hw = max(lw*.24, 1.2*fine*g), h_ = band(d + lw + vE.z - hw, hw, g);
        a = max(a, h_*.85);
      }
      over(vD.rgb, b*vF.z*sat(lw/(1.2*fine*g)));
      over(ink, a*sat(lw/(.5*fine*g)));
    } else {
      float every = vE.x, way = sign(vE.y), size = abs(vE.y),
          x = (fract(s/every) - .5)*every, y = -d;
      if (y < -g || y > vE.z + size*2.) discard;
      float at_ = vF.x, grow = sat(at_*5.)*sat((1. - at_)*4.),
          y0 = size*.9 + at_*(vE.z - size), hw = size*.5*grow,
          th = max(size*.17, 1.1*fine*g)*grow;
      vec2 v = vec2(abs(x), way*(y - y0));
      float e = length(v - vec2(1., -1.)*.7071*clamp(dot(v, vec2(.7071, -.7071)),
          0., hw*1.4142)) - th;
      over(vD.rgb, fill(e - 1.3*fine*g, g)*vF.z*step(.01, grow));
      over(ink, fill(e, g)*step(.01, grow));
    }
  } else if (shape < 6) {
    vec2 A = vA.xy, B = vA.zw, t = B - A;
    float L = length(t);
    t /= L;
    vec2 P = vec2(t.x*q.y + t.y*q.x, t.y*q.y - t.x*q.x);
    if (dot(P, vB.xy) < 0. || dot(P - (B - A), vB.zw) > 0.) discard;
    float y = clamp(q.y, 0., L);
    vec2 c = vec2(q.x, q.y - y);
    float d = length(c);
    vec2 n = d > 1e-4 ? c/d : vec2(1., 0.);
    float g = PER(n), hw = vE.x, s = vE.y + y, all = abs(vE.z), ds = PER(vec2(0., 1.)),
        dash = vF.x;
    if (shape == 4) {
      hw = max(hw, .8*fine*g);
      float e = d - hw;
      if (dash > 0.) {
        float i = floor((s - vF.y)/dash), mid = (i + .5)*dash + vF.y,
            k = vE.z > 0. ? sat(1. - mid/all) : 1.,
            on = max(vF.w*dash*.5*min(1., k*1.4) - hw*.5, 0.);
        hw *= sat(k*6.)*step(mid, all + .01)*step(-.01, mid);
        if (hw <= 0.) discard;
        vec2 v = vec2(q.x, max(abs(vE.y + q.y - mid) - on, 0.));
        e = (y > 0. && y < L ? length(v) : max(length(v), d)) - hw;
      }
      over(vD.rgb, fill(e - max(1.2*fine*g, hw*.4), g)*vF.z);
      over(ink, fill(e, g));
    } else {
      float e = d - hw, in_ = fill(e, g), lw = max(.045, 2.*fine*g),
          k = vE.z > 0. ? sat((1. - s/all)*3.) : 1.;
      if (in_ <= 0. && e > 2.*fine*g) discard;
      over(vD.rgb, in_*vF.w*k);
      if (vF.z > 0.) {
        float x = (s + d*.8 - vF.y)/dash, dx = (ds + .8*PER(vec2(1., 0.)))/dash;
        over(ink, bars(x, vF.z*k, dx)*in_);
      }
      over(DARKLINE, band(e - 1.2*fine*g, lw*k + 2.4*fine*g, g)*.75*step(.01, k));
      over(ink, band(e, lw*k, g));
    }
  } else {
    float d = l - r, g = PER(q/l), lw = max(vE.x, .5*fine*g)*(1. - vE.z*vE.z), n = vF.x;
    if (d > 3.*g || d < -vE.y - 3.*g) discard;
    float a = atan(q.x, q.y)/TAU*n, i = floor(a), da = turning(q, gx, gy)/TAU*n;
    vec4 o4 = h4(vec2(i, vB.z*31. + 7.));
    float x = abs(a - i - .5 - (o4.x - .5)*.4)/n*TAU*l,
        len_ = vE.y*(.25 + .75*o4.y)*(1. - vE.z*.8), y = -d/max(len_, 1e-3);
    float torn = vE.z*1.25 - o4.z*.25, front =
        band(d, lw, g)*(vE.z <= 0. ? 1. : bars(a + .5, 1. - sat(torn)*.999, da)),
        back = y > 0. && y < 1. ? fill(x - min(l/n*TAU*.47,
        vF.y)*pow(1. - y, 1.4)*(1. - sat(torn)), da*l/n*TAU) : 0.;
    over(vD.rgb, band(d - 1.3*fine*g, lw + 2.6*fine*g, g)*vF.z*(1. - sat(torn))*sat(lw/g));
    over(ink, max(front, back*fill(d, g)));
  }
  o *= vC.a;
  if (o.a < .004) discard;
  oCol = o;
}

