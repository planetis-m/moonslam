// Small signs that face the eye: stars, eyes, wings.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;
layout(location = 0) in vec2 vQ;
layout(location = 1) flat in vec4 vB;
layout(location = 2) flat in vec4 vC;
layout(location = 3) flat in vec4 vD;
layout(location = 4) flat in float vPx;
float g, line_;

void body(float d, vec3 c) {
  over(DARK, fill(d - line_, g));
  over(c, fill(d, g));
}

float box(vec2 p, vec2 h, float r) {
  vec2 q = abs(p) - h + r;
  return min(max(q.x, q.y), 0.) + length(max(q, 0.)) - r;
}

float star5(vec2 p, float r, float k) {
  const vec2 a = vec2(.809017, -.587785), b = vec2(-.809017, -.587785);
  p.x = abs(p.x);
  p -= 2.*max(dot(a, p), 0.)*a;
  p -= 2.*max(dot(b, p), 0.)*b;
  p.x = abs(p.x);
  p.y -= r;
  vec2 e = k*vec2(-a.y, a.x) - vec2(0., 1.);
  float h = clamp(dot(p, e)/dot(e, e), 0., r);
  return length(p - e*h)*sign(p.y*e.x - p.x*e.y);
}

float lids(vec2 p, float w, float h) {
  h = max(h, .02);
  float R = (w*w + h*h)/(2.*h);
  return length(vec2(p.x, abs(p.y) + R - h)) - R;
}

void main() {
  vec2 p = vQ;
  int kind = int(vB.x + .5);
  float k = vB.z, fine = uView.w*.5;
  vec3 ink = vC.rgb, shade = vD.rgb;
  g = vPx;
  line_ = 2.3*fine*g;
  if (kind == 0) {
    float d = star5(p, .84, .46) - .1, a = atan(p.x, p.y)/TAU*5.;
    body(d, ink);
    over(shade, step(.5, fract(a))*fill(d + .02, g));
    over(WHITE, fill(length(p - vec2(-.12, .16)) - .13, g));
  } else if (kind == 1) {
    float d = cap(p, vec2(0., -.36), vec2(0., .88), .55, .02);
    body(d, ink);
    over(shade, fill(-(length(p - vec2(-.2, -.22)) - .56), g)*fill(d + .02, g));
    over(WHITE, fill(cap(p, vec2(-.24, -.42), vec2(-.2, -.1), .07, .1), g));
  } else if (kind == 2) {
    vec2 r = vec2(-.72, -.62);
    for (int i = 0; i < 4; i++) {
      float f = float(i), a = -.12 + .37*f, L = .86 + .27*f;
      vec2 q = spin(p - r, a) - vec2(L*.5 + .06, -.05*f);
      float d = lids(q, L*.5 + .1, .19 + .012*f);
      body(d, i == 3 ? ink : mix(shade, ink, .25 + .22*f));
      over(shade, fill(abs(q.y + .02) - .018, g)*fill(d + .06, g));
    }
    body(length(p - r - vec2(.08, .06)) - .22, ink);
  } else if (kind == 3) {
    float w = k*TAU, y = p.y + .55;
    vec2 q = vec2(p.x + (.2*sin(p.y*3.6 - w) + .06*sin(p.y*8. - w*2.))*y*.75, p.y);
    float d = cap(q, vec2(0., -.42), vec2(.04, .92), .48, .02);
    d = melt(d, cap(q, vec2(-.3, -.5), vec2(-.52, .28 + .16*sin(w)), .26, .02), .12);
    d = melt(d, cap(q, vec2(.28, -.52), vec2(.5, .1 - .16*sin(w)), .24, .02), .12);
    d *= .85;
    body(d, shade);
    over(ink, fill(cap(q, vec2(0., -.46), vec2(.03, .52), .36, .02)*.85, g));
    over(WHITE, fill(cap(q, vec2(0., -.52), vec2(.02, .04), .2, .02)*.85, g));
  } else if (kind == 4) {
    vec2 c = vec2(.16, -.34), q = p - c;
    float R = .68, a0 = 3.8, a1 = -.7, a = atan(q.y, q.x);
    if (a < -1.7) a += TAU;
    float t = clamp((a0 - a)/(a0 - a1), 0., k), b = mix(a0, a1, t), r = R*(1. - .3*t*t),
        w = mix(.19, .02, pow(t/max(k, .01), 1.8))*min(1., k*3.);
    vec2 e = q - r*vec2(cos(b), sin(b));
    float d = length(e) - w, leaf = 9.;
    for (int i = 0; i < 3; i++) {
      float t2 = .2 + .22*float(i), on = sat((k - t2)*6.), b2 = mix(a0, a1, t2),
          r2 = R*(1. - .3*t2*t2);
      vec2 u = vec2(cos(b2), sin(b2)), s = u*r2;
      if (i == 1) leaf = lids(spin(q - s - u*.24*on, b2 + .5), .3*on + .001, .13*on);
      else d = min(d, cap(q, s, s + (u*.3 + vec2(u.y, -u.x)*.1)*on, .09*on, .004));
    }
    if (k > .45) {
      body(leaf, mix(ink, vec3(1., .96, .52), .45));
    }
    body(d*.95, ink);
    over(shade, fill(length(q) - r + .02, g)*fill(d + .03, g));
  } else if (kind == 5) {
    float d = min(box(p, vec2(.8, .27), .09), box(p, vec2(.27, .8), .09));
    body(d, ink);
    over(shade, fill(p.y + .14, g)*fill(d + .02, g));
  } else if (kind == 6) {
    for (int i = 0; i < 2; i++) {
      vec2 q = vec2(abs(p.x), p.y + .42 - .62*float(i));
      float d = min(cap(q, vec2(0., .28), vec2(.66, -.22), .15, .15), 9.);
      body(d, i == 0 ? mix(ink, shade, .5) : ink);
    }
  } else if (kind == 7) {
    for (int i = -1; i <= 1; i += 2) {
      vec2 q = spin(p - vec2(float(i)*.54, 0.), float(i)*-.3);
      q.x *= float(i);
      float open = .3*k + .015, d = lids(q, .4, open);
      over(ink, fill(d - 2.2*line_, g));
      over(DARK, fill(d - .6*line_, g));
      over(WHITE, fill(d, g));
      vec2 e = q - vec2(-.06, 0.);
      over(ink, fill(max(length(e) - .235, d + .02), g));
      over(DARK, fill(max(lids(e.yx, .24, .075), d), g));
      over(WHITE, fill(max(length(e - vec2(-.08, .09)) - .055, d), g));
    }
  } else if (kind == 8) {
    float d = max(abs(p.x)*.8 - (p.y + .92)*.5, p.y - .62 + abs(p.x)*.3)*.92 - .05;
    body(d, ink);
    over(shade, step(0., p.x)*fill(d + .02, g));
  } else if (kind == 9) {
    float d = (abs(p.x)*1.75 + abs(p.y) - .96)*.5;
    body(d, ink);
    over(shade, step(0., p.x + p.y*.12)*fill(d + .02, g));
    over(WHITE, fill(abs(p.x*.8 + .22 - p.y*.35) - .05, g)*fill(d + .05, g));
  } else if (kind == 10) {
    float d = min(abs(length(p) - .74) - .16, box(spin(p, -.7854), vec2(.15, .64), .02));
    body(d, ink);
    over(shade, fill(length(p - vec2(-.05, .07)) - .74,
        g)*fill(d + .02, g)*step(.74, length(p))*.6);
  } else {
    float s = p.y/.34, on = bars(s, .56, g/.34), e = abs(p.x);
    over(DARK, fill(e - 2.6*fine*g, g)*bars(s, .74, g/.34)*.75);
    over(ink, fill(e - 1.3*fine*g, g)*on);
  }
  if (o.a < .004) discard;
  oCol = o;
}

