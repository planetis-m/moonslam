// Drawn shapes that burst and vanish, or are held.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;
layout(location = 0) in vec2 vQ;
layout(location = 1) flat in vec4 vHow;
layout(location = 2) flat in vec3 vA;
layout(location = 3) flat in vec3 vB;
layout(location = 4) flat in vec3 vC;
layout(location = 5) flat in vec3 vD;
layout(location = 6) flat in int vKind;

vec4 pop(vec2 p, float k, float n, float seed) {
  vec4 c = vec4(0.), at, a2;
  float grow = .6 + .4*outq(k/.15), gone = sm((k - .2)/.8), r = length(p);
  p *= max(r - .26*gone*gone, 1e-3)/max(r, 1e-3);
  float d = jag(p, n, seed, grow, mix(.5, .34, gone), at),
      hole = gone > 0. ? jag(spin(p, .4), n, seed + 3., 1.12*gone, .6, a2) : 9.;
  float torn = max(-hole, .065*sm((gone - .22)*2.) - PIX.y - abs(at.z)*1.6);
  d = max(d, torn);
  const vec2 AWAY = vec2(-.55, .83);
  float a = at.x/n*TAU, z = at.z < 0. ? -1. : 1., b = a + z*TAU/n,
      side = at.z*sign(dot(vec2(-sin(a), cos(a)), AWAY)),
      next = z*dot(vec2(-sin(b), cos(b)), AWAY) > 0. ? 1. : 0.;
  rim(c, vD, d, 2.3);
  lay(c, vA, d);
  over(c, vB, fill(d, near(d))*mix(next, fill(side + .004, near(side)),
      sat(.5 + at.w/PIX.y)));
  float hot = jag(p, n, seed, grow*mix(1.04, .6, outq(k/.24)), .52, a2);
  lay(c, vC, max(max(hot, d), -hole + .03*sat(k*6.)));
  float run = sat((at.y - fract(h1(vec2(at.x + 5., seed)) + k*1.7) + .3)/.36),
      across = abs(at.z + .05*(h1(vec2(at.x, seed + 9.)) - .5));
  lay(c, vD, max(across - .07*run*(1. - run)*sat(at.y*5.) + .6*PIX.y, d));
  return c;
}

vec4 glint(vec2 p, float k, float n, float seed) {
  vec4 c = vec4(0.);
  float g = hump(k, .2);
  p = spin(p, (k - .3)*.7 + (h1(vec2(seed, 3.)) - .5)*.5);
  vec2 q = spin(p, PI*.25);
  float d = min(min(star(p, 4., g, .13*g), star(q, 4., .52*g, .12*g)), length(p) - .17*g);
  rim(c, vD, d, 1.7);
  lay(c, vA, d);
  lay(c, vC, min(star(p, 4., .74*g, .085*g), length(p) - .115*g));
  return c;
}

vec4 swoosh(vec2 p, float k, float n, float seed) {
  vec4 c = vec4(0.);
  float a = atan(p.y, p.x), r = length(p), head = mix(-n*.3, n, outq(k/.46)),
      tail = mix(-n, n*1.01, sm((k - .14)/.86)), span = max(head - tail, 1e-3);
  float u = (a - tail)/span, hair = .62*vn(vec2(r*24., seed*7.3))
      + .38*vn(vec2(r*61., seed*3.1)), w = min(1.04,
      .8*n)*pow(sat(u), 1.35)*pow(sat(1. - u), .4)*(1. - .4*k),
      ends = max(tail - a, a - head)*r;
  float d = max(max(r - 1., 1. - w - r), ends),
      dry = max(d, (.95*hair*(.45 + .55*sm(k*1.8)) - .12 - u)*span*r), l = 9.;
  for (float i = 0.; i < 2.; i++) {
    float R = .69 - .15*i - .05*k, s = sat((a
        - tail - .1*span*(i + 1.))/(span*(.84 - .22*i)));
    l = min(l, max(abs(r - R) - .045*pow(s, .8)*pow(1. - s, .6)*(1. - k*k), ends));
  }
  rim(c, vD, l, 1.5);
  lay(c, vA, l);
  rim(c, vD, dry, 2.2);
  lay(c, vA, dry);
  lay(c, vB, max(dry, r - 1. + w*(.62 + .2*hair)));
  lay(c, vC, max(dry, 1. - w*.36*sat(u*2.2 - .5) - r));
  return c;
}

vec4 puff(vec2 p, float k, float n, float seed) {
  vec4 c = vec4(0.);
  float g = outq(k/.55), d = 9., lit = 9., curl = 9.;
  for (int i = 0; i < 8; i++) {
    float f = float(i);
    vec4 o = h4(vec2(f + 3., seed));
    float a = TAU*(f + .45*o.x)/7., late = .12 + .26*o.z;
    bool mid = i == 7;
    if (mid) late = .08;
    float size = (mid ? .38 : .23 + .15*o.y)*(.45 + .55*outq(k/.16)),
        b = a + (o.w - .5)*1.7, open = sm((k - late)/(.98 - late));
    if (open >= 1.) continue;
    if (mid) b = 1.1;
    vec2 q = p - (mid ? vec2(0., .05) : vec2(cos(a), sin(a)*.72)*(.24 + .3*g + .1*o.w)),
        e = vec2(cos(b), sin(b));
    float off = mix(2.45, .4, open), bite = length(q + e*size*off) - size*1.42,
        one = max(length(q) - size, -bite) + .03*(1. - sat((off - .42)*5.));
    d = min(d, one);
    lit = min(lit, max(length(q - size*vec2(-.2, .28)) - size*.88, .035*size - bite));
    if (o.w > .42)
      curl = min(curl, max(max(abs(length(q - size*vec2(-.02, .02)) - size*.6) - .004,
          dot(q, vec2(-.62, .78)) - size*.05), max(one, -bite + size*.12)));
  }
  rim(c, vD, d, 2.);
  lay(c, vB, d);
  lay(c, vA, max(lit, d));
  line(c, vD, curl, .6);
  return c;
}

vec4 splat(vec2 p, float k, float n, float seed) {
  vec4 c = vec4(0.);
  float g = outq(k/.24), wet = 1. - inq((k - .42)/.58), d = length(p) - .34*g*wet,
      near_ = 9., side = 0.;
  for (int i = 0; i < 9; i++) {
    float f = float(i);
    vec4 o = h4(vec2(f + 5., seed));
    float a = TAU*(f + .85*o.x)/9., l = (.42 + .5*o.y*o.y)*g;
    vec2 e = vec2(cos(a), sin(a)), s = vec2(-e.y, e.x);
    float arm = min(cap(p, e*.1, e*l, .11*wet, .03*wet),
        length(p - e*(l + .03 + .1*k)) - (.045 + .075*o.z)*wet*g);
    if (arm < near_) {
      near_ = arm;
      side = dot(p, s)*sign(dot(s, vec2(-.55, .83)));
    }
    d = melt(d, cap(p, e*.1, e*l, .11*wet, .03*wet), .11);
    d = melt(d, length(p - e*(l + .03 + .1*k)) - (.045 + .075*o.z)*wet*g, .05);
  }
  float body = .36*g*wet, dark = mix(side + .012,
      body*.94 - length(p - vec2(-.07, .1)*g),
      smoothstep(1.25, .95, length(p)/max(body, 1e-3)));
  rim(c, vD, d, 2.);
  lay(c, vA, d);
  lay(c, vB, max(d, dark));
  lay(c, vC, cap(p, vec2(-.16, .13)*g, vec2(-.06, .19)*g, .03*wet*g, .018*wet*g));
  return c;
}

vec4 crackle(vec2 p, float k, float n, float seed) {
  vec4 c = vec4(0.);
  float d = 9., g = outq(k/.26), w = 1. - sm((k - .3)/.7);
  int m = int(n + .5);
  for (int i = 0; i < 9; i++) {
    if (i >= m) break;
    float f = float(i);
    vec4 o = h4(vec2(f + 9., seed));
    float a = TAU*(f + .7*o.x)/n, L = .58 + .42*o.y;
    vec2 u = vec2(0.), e = vec2(cos(a), sin(a)), s = vec2(-e.y, e.x);
    for (int j = 1; j <= 4; j++) {
      float t0 = float(j - 1)*.25;
      if (t0 >= g) break;
      float t = min(t0 + .25, g);
      vec2 v = e*t*L + s*(h1(vec2(f*7. + float(j), seed)) - .5)*.26*(t0 < .7 ? 1. : .3);
      d = min(d, cap(p, u, v, .052*(1. - t0)*w, .052*(1. - t)*w));
      u = v;
    }
  }
  d += (1. - sat(w*5.))*.03;
  rim(c, vD, d, 2.*sat(w*4.));
  lay(c, vA, d - .012*w);
  lay(c, vC, d);
  return c;
}

vec4 hoop(vec2 p, float k, float n, float seed, float from) {
  vec4 c = vec4(0.);
  float r = length(p), R = mix(from, 1., outq(k)), d = 9., b = 9.;
  if (r < R*.86 - .27 || r > R + .27) return c;
  float u = atan(p.y, p.x)/TAU*n;
  for (int i = -1; i <= 0; i++) {
    float j = floor(u) + float(i);
    vec4 o = h4(vec2(mod(j + n, n) + 41., seed));
    float l = .7 + .75*o.x, f = (u - j - .1*o.y)/l, dry = 1. - pow(k, 1.6);
    float w = .15*(.3 + .7*R)*dry*pow(max(f, 0.),
        .35)*pow(max(1. - f, 0.), .8)*1.6*(.55 + .45*o.z), q = r - R*(.86 + .14*o.y),
        ends = max(-f, f - 1.)*l*TAU/n*r, e = max(abs(q) - w, ends);
    if (e < d) b = q;
    d = min(d, e);
  }
  rim(c, vD, d, 1.9*sat((1. - k)*9.));
  lay(c, vA, d);
  lay(c, vB, max(d, b + .012));
  return c;
}

vec4 dropp(vec2 p, float k) {
  vec4 c = vec4(0.);
  float d = cap(p, vec2(.35, 0.), vec2(-.85, 0.), .42*(1. - k*k), .02);
  rim(c, vD, d, 1.6);
  lay(c, vA, d);
  lay(c, vB, max(d, .02 + p.y));
  lay(c, vC, length(p - vec2(.42, .12)) - .1*(1. - k));
  return c;
}

vec3 deepOf(vec3 t) {
  return t.b > t.r ? vec3(.043, .12, .37) : vec3(.3, .03, .17);
}

void sided(inout vec4 c, float d, float w) {
  if (vHow.w > 0.) {
    rim(c, INK, d, w + 5.2*vHow.w);
    rim(c, PAPER, d, w + 3.8*vHow.w);
  }
  rim(c, vD, d, w);
  rim(c, deepOf(vD), d, w*.5);
}

vec4 comet(vec2 p, float n, float seed) {
  vec4 c = vec4(0.);
  float a = uClock*3.4 + seed, m = sat(n), burn = uClock*9. + seed;
  float d = min(star(spin(p, a), 4., 1., .32), star(spin(p, a + .785), 4., .7, .3));
  float hot = .82 + .18*vHow.x, wreath = n > .02
      ? star(spin(p, -a*.8), 9., (.72 + .2*n)*hot + .05*sin(burn), (.5 + .1*n)*hot) : 9.;
  float w2 = n > 1.02 ? star(spin(p, a*.5 + .3),
      14., (.6 + .2*n)*hot + .04*sin(burn*1.3 + 2.), (.56 + .12*n)*hot) : 9.;
  float all = min(d, min(wreath, w2));
  sided(c, all, 5.2 + .5*n);
  if (n > 1.02) {
    lay(c, vD, w2);
    rim(c, deepOf(vD), min(wreath, d), 1.6);
  }
  if (n > .02) {
    lay(c, vB, wreath);
    rim(c, INK, d, 1.4);
  }
  lay(c, vA, d);
  float e = min(star(spin(p, a), 4., .74, .25), star(spin(p, a + .785), 4., .5, .23));
  lay(c, vC, e);
  line(c, vB, e, .6);
  lay(c, mix(vC, vec3(1.), vHow.x), length(p) - .22 - .03*n);
  return c;
}

vec4 bolt(vec2 p, float n, float seed) {
  vec4 c = vec4(0.);
  float a = uClock*7. + seed, d = min(star(spin(p, a), 4., 1., .34), length(p) - .42);
  sided(c, d, 4.6);
  lay(c, vA, d);
  lay(c, vC, length(p) - .34);
  line(c, vB, length(p) - .34, .6);
  return c;
}

vec4 sun(vec2 p, float n, float seed) {
  vec4 c = vec4(0.);
  float a = uClock*2.2 + seed, r = length(p),
      ray = star(spin(p, a), 8., 1. + .06*sin(uClock*13. + seed), .6), d = min(ray, r - .6);
  sided(c, d, 5.);
  lay(c, vA, d);
  lay(c, vB, max(ray, .66 - r));
  rim(c, INK, r - .6, .9);
  lay(c, vA, r - .58);
  lay(c, vC, length(p - vec2(-.07, .09)) - .38);
  line(c, vB, max(abs(r - .44) - .004, dot(p, vec2(-.5, .8))), .7);
  return c;
}

vec4 orb(vec2 p, float n, float seed) {
  vec4 c = vec4(0.);
  float r = length(p), a = uClock*5. + seed,
      w = n > .02 ? star(spin(p, a*.4), 10., .72 + .2*n, .58 + .1*n) : 9., d = r - .66;
  sided(c, min(d, w), 5. + .4*n);
  if (n > .02) {
    lay(c, vD, w);
    line(c, deepOf(vD), w + .09, .7);
    rim(c, INK, d, 1.3);
  }
  lay(c, vB, d);
  lay(c, vA, max(d, length(p - vec2(-.14, .19)) - .6));
  vec2 q = spin(p, a);
  float s = max(abs(length(q - vec2(0., .18)) - .3) - .02, -q.x);
  line(c, vB, max(s, d + .1), .8);
  lay(c, vC, length(p - vec2(-.2, .24)) - .19);
  return c;
}

vec4 spit(vec2 p, float n, float seed) {
  vec4 c = vec4(0.);
  float wob = .05*sin(uClock*22. + seed), d =
      melt(cap(p, vec2(.3, 0.), vec2(-.55, wob), .46, .16),
      length(p - vec2(-1.02, wob*1.8)) - .13, .2);
  rim(c, INK, d, 1.7);
  lay(c, vD, d);
  lay(c, vB, max(d, p.y + .1 + .1*p.x));
  lay(c, vC, length(p - vec2(.36, .17)) - .12);
  return c;
}

vec4 charge(vec2 p, float k, float seed) {
  vec4 c = vec4(0.);
  float a = uClock*4. + seed, b = .8 + .12*sin(uClock*17. + seed),
      d = min(star(spin(p, a), 4., k, .26*k), star(spin(p, -a*1.4), 6., k*b*.72, .34*k));
  rim(c, vD, d, 4.4);
  rim(c, deepOf(vD), d, 2.2);
  lay(c, vA, d);
  lay(c, vC, min(length(p) - .34*k, star(spin(p, a), 4., .66*k, .22*k)));
  float s = fract(uClock*2.6 + floor(atan(p.y, p.x)/TAU*7. + .5)*.37),
      f = fract(atan(p.y, p.x)/TAU*7. + .5) - .5, r = length(p);
  line(c, vC, max(abs(f)*r*.9 - .012*(1. - s), max(1.35 - s*.8 - r - 0., r - 1.55 + s*.8)),
      .7*step(.3, k));
  return c;
}

vec4 halo(vec2 p, float n, float seed) {
  vec4 c = vec4(0.);
  float a = uClock*2.6 + seed, f = uClock*11. + seed;
  vec2 q = vec2(p.x + .16 + .66*p.y*p.y, p.y);
  float d = min(star(spin(q, a), 7., .9 + .07*n + .05*sin(f), .52 + .06*n),
      star(spin(q, a + .45), 7., .72 + .08*n + .05*sin(f*1.3 + 2.), .52 + .06*n)),
      e = star(spin(q, -a*.7), 9., (.5 + .12*n)*sat(n*2.), .38 + .08*n)
      + .4*(1. - sat(n*2.));
  sided(c, d, 4.4 + .5*n);
  lay(c, vD, d);
  lay(c, vB, max(d, dot(p, vec2(-.45, .9)) + .1));
  line(c, vB, e, .8);
  lay(c, vC, max(d + .05, e));
  return c;
}

vec4 wave(vec2 p, float n, float seed) {
  vec4 c = vec4(0.);
  float v = max(1. - p.y*p.y, 0.), q = .42*v - .1 - p.x,
      u = p.y*4.5 + .5 + .22*sin(uClock*8. + p.y*4. + seed),
      th = pow(v, .6)*(.24 + (.12 + .3*h1(vec2(floor(u), seed))
      + .04*n)*(1. - pow(abs(fract(u) - .5)*2., .8)));
  float w0 = pow(v, .6), base = max(max(-q, q - .2*w0), abs(p.y) - .99),
      d = max(max(-q, q - th), abs(p.y) - .99), e = 9.;
  for (float i = 0.; i < 4.; i++) {
    float on = sat(n + 2. - i), w = .82 - .16*i, y = p.y/w, z = max(1. - y*y, 0.);
    if (on > 0.)
      e = min(e, max(abs(.36*z*w - .6 - .23*i - .035*sin(uClock*12. - i*1.4) - p.x)
          - .055*z*on, abs(y) - .98));
  }
  vec3 dark = deepOf(vD);
  rim(c, dark, e, 2.6);
  lay(c, vD, e);
  sided(c, base, 4.4);
  rim(c, dark, d, 1.2);
  lay(c, dark, d);
  lay(c, vD, max(d, q - th*.6));
  lay(c, vA, max(d, max(q - .155*v, .085*v - q)));
  lay(c, vC, max(d, q - .085*v));
  return c;
}

void main() {
  vec2 p = vQ;
  float k = vHow.x, n = vHow.y, s = vHow.z;
  vec4 c = vec4(0.);
  paper(p);
  switch (vKind) {
    case 0:
      c = pop(p, k, n, s);
      break;
    case 1:
      c = glint(p, k, n, s);
      break;
    case 2:
      c = swoosh(p, k, n, s);
      break;
    case 3:
      c = puff(p, k, n, s);
      break;
    case 4:
      c = splat(p, k, n, s);
      break;
    case 5:
      c = crackle(p, k, n, s);
      break;
    case 6:
      c = hoop(p, k, n, s, vHow.w);
      break;
    case 7:
      c = dropp(p, k);
      break;
    case 8:
      c = comet(p, n, s);
      break;
    case 9:
      c = bolt(p, n, s);
      break;
    case 10:
      c = sun(p, n, s);
      break;
    case 11:
      c = orb(p, n, s);
      break;
    case 12:
      c = spit(p, n, s);
      break;
    case 13:
      c = charge(p, k, s);
      break;
    case 14:
      c = halo(p, n, s);
      break;
    case 15:
      c = wave(p, n, s);
      break;
  }
  if (c.a < .004) discard;
  oCol = c;
}

