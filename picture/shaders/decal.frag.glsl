// Scorches, cracks and other traces on the ground.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;

layout(location = 0) in vec2 vQ;
layout(location = 1) in vec2 vP;
layout(location = 2) flat in vec4 vB;
layout(location = 3) flat in vec4 vC;
layout(location = 4) flat in vec4 vD;

vec2 jag(vec2 p, float n, float long_, float w) {
  if (p.y < 0. || p.y > long_) return vec2(9.);
  float x = p.x - (zig(p.y*9. + n) - .5)*.2*min(1., p.y*5.)
      - (zig(p.y*23. + n*3.) - .5)*.05;
  return vec2(x, abs(x)*.86 - w*(1. - p.y/long_));
}

const vec2 SEAT[32] = vec2[32](vec2(.077, .187),
    vec2(.214, -.057), vec2(-.03, -.137), vec2(-.138, .089), vec2(.195, .385),
    vec2(.457, -.131), vec2(.107, -.375), vec2(-.262, -.389), vec2(-.389, .037),
    vec2(-.203, .408), vec2(.599, .535), vec2(.826, -.089), vec2(.72, -.433),
    vec2(.357, -.747), vec2(-.445, -.639), vec2(-.678, -.309), vec2(-.83, .046),
    vec2(-.556, .527), vec2(.084, .785), vec2(.787, .785), vec2(.958, .39),
    vec2(1.071, -.184), vec2(.97, -.461), vec2(.559, -.937), vec2(.113, -1.111),
    vec2(-.583, -.971), vec2(-.767, -.659), vec2(-.994, -.224), vec2(-1.036, .403),
    vec2(-.727, .849), vec2(-.357, .962), vec2(.417, 1.081));

void main() {
  vec2 u = vQ, gx = dFdx(u), gy = dFdy(u);
  float l = max(length(u), 1e-4);
  if (l > 1.03 || outside(vP) > .04) discard;
  int look = int(vB.y + .5);
  float g = (length(gx) + length(gy))*.5, fine = uView.w*.5, in_ = vB.z, out_ = vB.w,
      seed = vC.w*97., age = vD.w, a = atan(u.x, u.y)/TAU, da = turning(u, gx, gy)/TAU,
      left = 1. - out_*out_;
  vec3 ink = vC.rgb, deep = vD.rgb;
  if (look == 0) {
    float n = 34., x = a*n, i = floor(x), f = abs(fract(x) - .5)*2.;
    vec4 k = h4(vec2(i, seed));
    float rad = (.42 + .08*vn(u*4. + seed) + (.06 + .5*k.x*k.x)*(1. - f)*(1. - f*.4))*in_*(
        1. - out_*(.35 + .65*k.y)), d = l - rad, e = fill(d, clamp(grad(d), g*.6, g*9.));
    over(DARK, e*.26);
    over(DARK, engrave(a*n + k.z, da*n, .92 - l*1.15 - out_*.6, uPrint.x*1.2)*e);
    float hot = .3*in_*exp(-age*1.1);
    if (hot > .02) {
      float r2 = hot*(.7 + .6*k.w*(1. - f));
      over(ink, engrave(a*n, da*n, sat(1.2 - l/max(r2, .01)), uPrint.x)*fill(l - r2, g));
    }
  } else if (look == 1) {
    float open = in_*left, lit = 0., m = 3.*g;
    vec2 b = vec2(1., l - .05*open);
    for (int j = -1; j < 2; j++) {
      float i = floor(a*8.) + float(j);
      i -= 8.*floor(i/8.);
      vec4 k = h4(vec2(i, seed));
      float t = (i + k.x*.7)/8.*TAU;
      vec2 p = spin(u, -t);
      if (p.y < -.05) continue;
      float long_ = (.62 + .38*k.y)*in_, n = k.z*91.;
      if (abs(p.x) < .18 + m) {
        vec2 c = jag(p, n, long_, .042*open);
        if (c.y < b.y) {
          b = c;
          lit = cos(t);
        }
      }
      float y0 = long_*(.3 + .25*k.w), way = k.x > .5 ? .6816 : -.6816;
      vec2 q = vec2(p.x, p.y - y0);
      if (abs(.7317*q.x - way*q.y) < .26 + m) {
        q.x -= (zig(y0*9. + n) - .5)*.2*min(1., y0*5.);
        vec2 c = jag(vec2(.7317*q.x - way*q.y, way*q.x + .7317*q.y),
            k.w*57., long_*.45, .024*open);
        if (c.y < b.y) {
          b = c;
          lit = -lit;
        }
      }
      float e = l - (.2 + .17*k.w)*in_;
      if (k.z > .35 && abs(e) < .06 + m) {
        float ang = atan(p.x, p.y);
        if (ang > -.05 && ang < TAU/8.*1.05) {
          e -= (zig(ang*7. + k.y*31.) - .5)*.07;
          float w = abs(e)*.9 - .016*open;
          if (w < b.y) {
            b = vec2(e, w);
            lit = 1.;
          }
        }
      }
    }
    over(WHITE, fill(b.y - 1.6*fine*g, g)*.55*step(0., b.x*lit)*left);
    over(DARK, fill(b.y, g));
    if (fract(vB.y) > .1) over(ink, fill(b.y + .016*open, g)*step(.01, open));
  } else if (look == 2) {
    float s1 = h1(vec2(seed, 1.))*TAU, s2 = h1(vec2(seed, 2.))*TAU, A = a*TAU,
        big = in_*(1. - out_*out_), d = (l - (.47
        + .09*sin(A*3. + s1) + .06*sin(A*5. + s2) + .05*sin(A*8. + s1*2.))*big)*.86;
    for (int i = 0; i < 9; i++) {
      vec4 k = h4(vec2(float(i), seed + 3.));
      float t = (float(i) + k.x*.8)/9.*TAU, rr = (.6 + .34*k.y)*mix(.5, 1., in_);
      vec2 c = vec2(sin(t), cos(t))*rr;
      float e = length(u - c) - (.022 + .062*k.z)*big;
      if (k.w > .55) e = min(e, cap(u, vec2(sin(t), cos(t))*.35, c, .05*big, .012*big));
      d = melt(d, e, .07);
    }
    float gg = clamp(grad(d), g*.5, g*3.);
    over(DARK, fill(d - 1.3*fine*g, gg)*.85*step(.02, big));
    over(ink, fill(d, gg)*step(.02, big));
    over(mix(ink, deep, .75), engrave(u.x*vB.x*.8 + u.y*vB.x*.6,
        length(vec2(dot(vec2(.8, .6), gx), dot(vec2(.8, .6), gy)))*vB.x,
        .34*sat((l - .12)*2.4), uPrint.x*1.2)*fill(d + .012, gg));
    over(mix(ink, WHITE, .75), fill(cap(u, vec2(-.2, .2)*big,
        vec2(.02, .3)*big, .012*big, .028*big), g)*step(.1, big));
  } else if (look == 3) {
    over(ink, engrave(a*TAU*13., da*TAU*13.,
        (1.12 - l*1.18/max(in_, .05))*left*left, uPrint.x*1.2));
  } else if (look == 4) {
    float x = a*3. - log2(l)*.95 - age*1.1, f = da*3. + g/l*1.4,
        w = .52*smoothstep(1., .55, l/max(in_, .05))*smoothstep(.06, .3, l)*left;
    over(DARK, bars(x, min(1., w + 2.6*fine*f)*step(.01, w), f)*.75);
    over(ink, bars(x, w, f));
  } else if (look == 5) {
    float d = 9., side = 0., m = .15 + 3.*g, out1 = .86*mix(.35, 1., in_),
        r0 = max(l - m - out_*.1, 0.)/out1, r1 = max(l + m - out_*.1, 0.)/out1;
    vec4 kk = vec4(0.);
    for (int i = int(max(20.*r0*r0 - .9, 0.)), end = min(int(20.*r1*r1), 19); i <= end;
        i++) {
      vec4 k = h4(vec2(float(i), seed));
      float t = (float(i)*.618 + k.x*.12)*TAU,
          rr = sqrt((float(i) + .3 + k.y*.6)/20.)*out1 + out_*.1,
          big = in_*(.72 + .5*k.y)*sat((1. - out_)*3. - k.z*2.);
      vec2 p = u - vec2(sin(t), cos(t))*rr;
      if (big < .02 || dot(p, p) > m*m) continue;
      p = spin(p, -k.w*TAU - out_*2. - (1. - in_)*3.);
      float wa = .056*big, lo = .118*big, R = (wa*wa + lo*lo)/(2.*wa),
          e = length(vec2(abs(p.x) + R - wa, p.y)) - R;
      if (e < d) {
        d = e;
        side = p.x;
        kk = k;
      }
    }
    over(DARK, fill(d - 1.2*fine*g, g)*.8);
    over(mix(ink, WHITE, kk.z*.4), fill(d, g));
    over(mix(ink, deep, .55), fill(d + .003, g)*fill(-side + .004, g)*.8);
  } else if (look == 6) {
    float turn = seed*.37, fl = fract(seed*1.7) > .5 ? 1. : -1.;
    u = spin(u, -turn);
    u.x *= fl;
    int id = 0;
    float best = 99., d = -9.;
    for (int i = 0; i < SEAT.length(); i++) {
      vec2 e = u - SEAT[i];
      float n = dot(e, e);
      if (n < best) {
        best = n;
        id = i;
      }
    }
    if (id > 18) discard;
    vec2 at = SEAT[id];
    for (int i = 0; i < SEAT.length(); i++)
      if (i != id) {
        vec2 e = SEAT[i] - at;
        d = max(d, dot(u - at - e*.5, e)*inversesqrt(dot(e, e)));
      }
    vec4 k = h4(vec2(float(id) + 60., seed));
    float t = atan(at.x, at.y) + (k.x - .5)*1.7,
        cut_ = dot(u - at*(1. + .1*k.y), vec2(cos(t), -sin(t))),
        half_ = cut_ > 0. ? 1. : 0.;
    d = max(d, -abs(cut_));
    k = h4(vec2(float(id)*2. + half_ + 90., seed));
    float far = length(at);
    d += in_*(.008 + .05*far*far*(.4 + k.x)) + .3*(1. - in_) + .32*sat(out_*1.8 - k.y*.8);
    if (d > g*4.) discard;
    float h = dot(u, vec2(cos(k.z*3.), sin(k.z*3.)))*vB.x;
    bool glint = k.w > .87;
    over(DARK, fill(d - 1.3*fine*g, g)*.85);
    over(glint ? mix(ink, WHITE, .8) : mix(deep, ink, .2 + .6*k.z), fill(d, g)*.9);
    if (!glint) over(ink, engrave(h, grad(h), .2 + k.w*.45, uPrint.x*1.4)*fill(d, g));
    over(WHITE, band(d, 1.5*fine*g, g));
  } else {
    for (int i = 0; i < 3; i++) {
      float t = fract(age*.75 + float(i)/3.), rr = mix(.08, .98, t)*in_,
          w = .03*(1. - t)*left*smoothstep(0., .12, t), d = abs(l - rr) - w;
      over(DARK, fill(d - 1.2*fine*g, g)*.6*step(.001, w));
      over(ink, fill(d, g)*step(.001, w));
    }
  }
  if (o.a < .004) discard;
  oCol = o*mix(1., .4, smoothstep(.12, .6, age));
}

