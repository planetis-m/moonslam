// Strokes of a brush, flames, beams and wedges.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;
layout(location = 0) in vec4 vQ;
layout(location = 1) in vec2 vR;
layout(location = 2) flat in vec4 vHow;
layout(location = 3) flat in vec4 vMore;
layout(location = 4) flat in vec4 vTurn;
layout(location = 5) flat in vec3 vA;
layout(location = 6) flat in vec3 vB;
layout(location = 7) flat in vec3 vC;
layout(location = 8) flat in vec3 vD;
layout(location = 9) flat in float vShort;

float hairs(float W) {
  return clamp(floor(W*13.), 1., 6.);
}

float brush(float s, float b, float y, float age, float W, float n, float life, float seed,
    float front, float slits, out float hair, out float thick) {
  thick = 0.;
  hair = .5;
  if (abs(y) > W*1.12 + 3.*PIX.y*uView.w) return 9.;
  float dry = sat(age/life), at = sat(b/(W*2.2) + .05),
      w = W*(1. - dry*dry*.3)*sqrt(at*(2. - at)), sway_ = vn(vec2(s*.7, seed)) - .5,
      u = (y/w*.5 + .5)*n + .09*n*sway_, d = 9.;
  hair = vn(vec2(y/W*4.5 + seed*3.1, s*.28 + seed));
  for (float j = max(floor(u) - 1., 0.); j < min(floor(u) + 2., n); j++) {
    float o = mix(1., h1(vec2(j + 9., seed)), sat((n - 1.)*.34)), p = s*(.8 + .5*o) + o*50.,
        k = min(sat((.34 + .64*o - dry + .24*slits*sin(p + .8*sin(p)))/.42),
        min(sat(s/(W*4.) - fract(o*7.)*.8), sat(front/(W*3.) - fract(o*11.)*.8)));
    float f = .74*pow(k, .75)*(1. + .2*sin(p*1.7)), e = abs(u - j - .5) - f;
    if (e < d) {
      d = e;
      thick = min(sat(k*3.5), sat(f*w/n/(PIX.x*uView.w)*.5));
    }
  }
  return max(abs(y) - w*(1. + .16*sway_), d*2.*w/n + .6*PIX.x);
}

float tongue(float b, float L, float w) {
  return w*pow(sat(1. - b/L), .72)*smoothstep(-.12, .14, b) - max(b - L, 0.)*.5;
}

float sway(float b, float p) {
  return (sin(b*4.3 - uClock*25. + p)*.046*smoothstep(.1, 1.3, b)
      + sin(b*9.7 - uClock*41. + p*2.3)*.017*smoothstep(.3, 1., b));
}

void main() {
  paper(vQ.xy);
  int bits = int(vHow.w + .5), flags = bits & 63;
  float past = max((flags & 1) != 0 ? -vR.x : -1., (flags & 2) != 0 ? vR.x - vR.y : -1.),
      y = past > 0. ? length(vec2(past, vQ.y))*(vQ.y < 0. ? -1. : 1.) : vQ.y, s = vQ.x,
      off = 0., press = 1.;
  if (flags > 15) {
    if ((flags & 16) != 0) {
      vec2 p = vec2(vR.x*vShort, vQ.y), t = vTurn.xy, n = t + vec2(1., 0.);
      if (vR.x < 0.) {
        if (dot(p, t) < -.5*PIX.y) off = 9.;
        y = length(p)*(t.y < 0. ? -1. : 1.);
        s -= vR.x;
      } else if (dot(p, n) < -.5*PIX.y*length(n)) off = 9.;
    }
    if ((flags & 32) != 0) {
      vec2 p = vec2((vR.x - vR.y)*vShort, vQ.y), n = vTurn.zw + vec2(1., 0.);
      if (vR.x > vR.y || dot(p, n) > .5*PIX.y*length(n)) off = 9.;
    }
    press = .72 + .28*exp(-1.1*min((flags & 16) != 0 ? max(vR.x, 0.) : 99.,
        (flags & 32) != 0 ? max(vR.y - vR.x, 0.) : 99.));
  }
  float age = vQ.z, W = vHow.x, life = vHow.z, seed = vMore.w, b = vMore.x - s,
      gone = float(bits >> 6)/64., front = gone > 0. ? b - gone : 99., hair, thick;
  int kind = int(vHow.y + .5);
  vec4 c = vec4(0.);
  if (kind == 1 && b > vMore.y*1.35 + .3 && abs(y) > W*(.36 + .09*vMore.z)
      + 3.*PIX.y*uView.w)
    discard;
  if (kind == 0) {
    float n = hairs(W*1.1), way = vMore.y > 0. ? 1. : 0.;
    W *= press*(1. - .36*way*sat(s/max(vMore.y, .1)));
    float d = brush(s, b, y, age, W, n, life, seed, front, way, hair, thick) + off;
    rim(c, vD, d, 1.7*thick);
    lay(c, vA, d);
    float far = sat(1.4 - W/(PIX.y*uView.w)*.155);
    lay(c, vB, max(d, (.3 + .34*far)*W + y + (hair - .5)*W*(1.3 - far)));
    lay(c, vC, max(d, max(abs(y + W*.18) - W*.3*sat(1. - b/(W*9.)) + .6*PIX.y, -b)));
  } else if (kind == 1) {
    float L = vMore.y, m = vMore.z, t = uClock, k = W/.62;
    float way = brush(s, b - L*.3, y, age, W*(.34 + .08*m)*press,
        hairs(W*.55), life, seed, front, 0., hair, thick) + off;
    rim(c, vD, way, 1.5*thick);
    lay(c, vA, way);
    lay(c, vB, max(way, y + (hair - .5)*W*.5 + W*.06));
    s = vQ.x;
    b = vMore.x - s;
    front = gone > 0. ? b - gone : 99.;
    if (b < L*1.35 + .3) {
      y = vQ.y;
      float f = k*sqrt(sat(min(s, front)/(W*2.2))), z = y - sway(b, seed)*k,
          d0 = abs(z) - tongue(b, L, .36*f), d =
          min(d0, min(abs(y - (.25 + b*.03)*k - sway(b, seed + 2.)*k*1.3)
          - tongue(b, L*.64, .15*f), abs(y + (.25 + b*.036)*k - sway(b, seed + 4.)*k*1.3)
          - tongue(b, L*.74, .14*f)));
      if (m > .02) {
        float o = min(m, 1.);
        d = min(d, min(abs(y - (.42 + b*.06)*k - sway(b, seed + 5.)*k*1.6)
            - tongue(b, L*.46*o, .115*f*o), abs(y
            + (.42 + b*.055)*k - sway(b, seed + 7.)*k*1.6) - tongue(b, L*.54*o, .115*f*o)));
      }
      for (float j = 0.; j < 3.; j++) {
        float q = fract(t*2.3 + j*.337 + seed*.13),
            o = h1(vec2(j + 3., floor(seed) + floor(t*2.3 + j*.337 + seed*.13))) - .5;
        d = min(d, cap(vec2(b - L*(.7 + .6*q), y - o*(.5 + .4*q)*k),
            vec2(-.06, 0.), vec2(.34, o*.1)*k, .072*k*(1. - q*q), .004));
      }
      d = max(d, .06*W - min(min(s, front), b + .1));
      if ((flags & 8) != 0) {
        rim(c, INK, d, 6.6);
        rim(c, PAPER, d, 5.);
      }
      rim(c, vD, d, 2.6);
      lay(c, vA, d);
      line(c, vB, max(max(abs(fract(y/k*8. + sin(b*2.6 - t*14.)*.35) - .5)*.125*k - .012,
          d + .03), .12*L - b), .55);
      float e1 = max(d, abs(z) - tongue(b, L*.74, .225*f));
      lay(c, vC, e1);
      line(c, vec3(.91, .47, .165), e1, .7);
      lay(c, PAPER, max(d, abs(z) - tongue(b, L*(.44 + .06*m), (.115 + .012*m)*f)));
    }
  } else if (kind == 2) {
    float o = outq(age*7.)*(1. - inq((age - .3)/.7)), w = W*o*(.86 + .14*sat(b/(W*3.))),
        d = abs(y) - w*sqrt(sat(b/(W*1.2) + .2))*sat(s/W + .25);
    rim(c, vD, d, 2.2);
    lay(c, vA, d);
    lay(c, vC, d + w*.46);
    line(c, vB, max(max(abs(fract(y/W*2.5 + .5) - .5)*W*.4 - .01, d + .02),
        abs(fract(s*.22 - uClock*5. + floor(y/W*2.5 + .5)*.37) - .5)*4. - 1.2), .6);
  } else if (kind == 3) {
    float n = 6., u = (y/W*.5 + .5)*n, i = clamp(floor(u), 0., n - 1.), loud = vMore.z;
    vec2 o = h2(vec2(i + 3., seed));
    float x = s*.2 - uClock*(1.5 + .9*o.y)*vMore.y + o.x*7., j = floor(x), f = x - j;
    vec2 o2 = h2(vec2(j, i + seed*3.));
    float l = .3 + .52*o2.x, g = f/l;
    float q = (u - i - .5)*W/n*2. + sin(s*.8 + o.x*9. + uClock*1.3)*.07*W,
        w = .115*W*(.5 + .7*o2.y)*loud*sat((.12
        + .88*loud - h1(vec2(j + 5., i*7. + seed)))*6.)*pow(sat(g), .55)*pow(sat(1. - g),
        .9)*sat(vR.x/1.4)*sat((vR.y - vR.x)/.8);
    bool side = i == 0. || i == n - 1.;
    if (side) q = (abs(y) - W*.97)*sign(y);
    float d = max(abs(q) - w, max(-g, g - 1.)*l*5.) + PIX.y*(1. - sat(w*60.));
    rim(c, vD, d, 1.2*sat(w*60.));
    lay(c, side ? vC : vA, d);
  } else {
    float u = sat(b/vMore.y), w = W*(u < .24
        ? pow(u/.24, .8) : pow(1. - (u - .24)/.76, 1.2)), d = abs(y) - w,
        up = y*(vQ.w < 0. ? -1. : 1.);
    rim(c, vD, d, 1.9*sat(w/W*7.));
    lay(c, vA, d);
    lay(c, vB, max(d, up + w*.12));
    lay(c, vC, max(d + w*.3, .42*w - up));
  }
  if (c.a < .004) discard;
  oCol = c;
}

