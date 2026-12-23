// The buildings around the arena.
// SKINNED PLAIN
// Numbers: 0 uLamps.
//// move
// For SKINNED shapes.
if (aM.x == 5. && aM.y >= 200.) p += n*.2*sin(uClock*1.9 + p.x*1.7 + aM.y*2.3);
//// head
#include "slates.glsl"

float window(vec2 p, float w, float h) {
  return p.y > h - w ? length(vec2(p.x, p.y - h + w)) - w : max(abs(p.x) - w, -p.y);
}

void glass(inout Surf s, float d, float g) {
  vec3 day = vec3(.2, .149, .3098);
  s.line = max(s.line, .8*stroke(d - .1, g, .9));
  float k = fill(d, g);
  vec3 c = gNight ? mix(day, vec3(1., .8118, .4549), uLamps) : day;
  s.lit = mix(s.lit, c, k);
  s.shade = mix(s.shade, c, k);
  if (gNight) s.glow = max(s.glow, k*uLamps);
  s.line = max(s.line*(1. - k), .8*stroke(d, g, 1.));
}

//// detail
{
  float g = max(grad(vX.z), grad(vX.w)), u = vX.z, v = vX.w;
  s.soft = .35;
  s.shine *= .6;
  if (m == 0) {
    s.lit *= .84 + .3*v;
    s.shade *= .86 + .24*fract(v*7.);
    s.line *= .8;
    s.tone = -.05 + .12*v;
  } else if (m == 1) {
    vec2 q = vec2(u, v);
    float G = grad(u) + grad(v), d = vn(q*.55 + 4.) - .56,
        k = fill(d*1.6, max(grad(d)*1.6, 1e-4));
    s.lit = mix(s.lit, s.lit*vec3(.8, .92, .92), k);
    s.line = max(s.line, .5*fill(ticks(q*vec2(1., .8), .75, .5), G));
    s.shine = 0.;
  } else if (m == 16) {
    float d = 9., c = floor(u);
    for (float i = -1.; i < 2.; i++) {
      float l = .34 + .6*h1(vec2(c + i, 7.));
      vec2 e = vec2((u - c - i - .5)/.62, v/l);
      d = min(d, (length(e) - 1.)*l);
    }
    float G = max(grad(u)*.8, grad(v));
    if (d > G*.5) discard;
    s.line = max(s.line, .8*stroke(d + G*.6, G, 1.));
  } else if (m == 2) {
    if (id != 93 && id != 64 && id != 90) {
      float r = floor(v/.72), q = u/1.5 + .5*mod(r, 2.), c = floor(q);
      s.lit *= .92 + .15*h1(vec2(c, r + float(id)));
      s.shade *= .94 + .12*h1(vec2(c + 9., r));
      if (g < .25)
        s.line = max(s.line, .55*fill(min(min(fract(v/.72), 1. - fract(v/.72))*.72,
            min(q - c, 1. - q + c)*1.5) - .022, g));
    }
    if (id == 81 || id == 70) {
      float R = id == 81 ? 2.7 : 2.6, a = u/R/TAU*3., y = (v - 2.)/3.1, r = floor(y);
      vec2 p = vec2((fract(a + r*.37) - .5)/3.*TAU*1.9, (y - r)*3.1 - .8);
      if (r >= 0. && r < 3.) glass(s, window(p, .3, 1.15), g);
    }
    if (id == 95) glass(s, window(vec2(u - .95, v - .35), .28, .9), g);
  } else if (m == 3) {
    float G = max(grad(u), grad(v)), a = abs(u), R = length(vec2(u, v));
    vec3 deep = vec3(.4157, .3529, .5804);
    vec2 e = vec2(a - 2.35, v - .62);
    float lid = abs(e.y + .55 - e.x*e.x*.3) - .1*(1. - e.x*e.x*.4);
    if (abs(e.x) > 1.45) lid = 1.;
    float lash = 1.;
    for (int i = 0; i < 5; i++) {
      float x = -1.1 + .55*float(i);
      vec2 b = vec2(x, -.55 + x*x*.3);
      lash = min(lash, seg(e, b, b + vec2(x*.24, -.42)) - .055);
    }
    s.line = max(s.line, fill(min(lid, lash), G));
    float brow = abs(v - 2.85 + (a - 2.2)*(a - 2.2)*.17)
        - .13*(1. - pow(abs(a - 2.2)/1.7, 4.));
    if (abs(a - 2.2) < 1.7) s.line = max(s.line, .8*fill(brow, G));
    float mouth = abs(v + 3.22 - u*u*.045) - .075*(1.2 - u*u*.35);
    if (a < 1.75) s.line = max(s.line, fill(mouth, G));
    vec2 n = vec2(a - .42, v + 1.42);
    s.line = max(s.line, .8*fill(length(n*vec2(1., 1.7)) - .17, G));
    float moon = max(length(vec2(u, v - 4.25)) - .78,
        .62 - length(vec2(u + .38, v - 4.42)));
    paint(s, vec3(.851, .6667, .3059), vec3(.5882, .3373, .298), fill(moon, G));
    s.line = max(s.line, .8*stroke(moon, G, 1.));
    float rim = R - 5.55;
    s.line = max(s.line, .8*stroke(rim, G, 1.1));
    float w = atan(u, v)/TAU*44.;
    if (rim > 0.)
      s.line = max(s.line, .7*fill(max(abs(fract(w) - .5)*.8 - .12*(1. - rim), .15 - rim),
          G));
    if (rim > 0.) {
      s.lit *= .93;
      s.shade *= .93;
    }
    for (int i = 0; i < 4; i++) {
      vec3 c = vec3[](vec3(-4.3, -2.6, .55),
          vec3(3.9, -.9, .38), vec3(-3.7, 3.4, .42), vec3(2.4, -4.4, .6))[i];
      float d = length(vec2(u, v) - c.xy) - c.z;
      s.line = max(s.line, .6*stroke(d, G, .9));
      if (d < 0.) s.tone += .1;
    }
    s.line = max(s.line, .75*fill(crack(vec2(u*.35 - .3, v*.35 + .2),
        vec2(1.1), vec4(.32, .7, .8, .3))*2.6 - .01, G));
    s.line = max(s.line, .5*fill(ticks(vec2(u, v), 1.2, .28), G));
  } else if (m == 4) {
    float t = uClock;
    s.shine = 0.;
    s.soft = .5;
    s.line *= .4;
    s.tone = -.2;
    s.lift = .45;
    if (id == 63) {
      float r = v*1.1 - t*.55, k = floor(r);
      s.line = max(s.line, .7*pen(abs(r - k - .5)/1.1 - .02, 1.)*step(v, 1.9));
    } else
      for (int l = 0; l < 2; l++) {
        float N = l == 0 ? 5. : 8., q = (u*.5 + .5)*N, c = floor(q),
            k = h1(vec2(c, float(l)*7. + 3.)), len = l == 0 ? 5. : 3.,
            y = v/len - t*(l == 0 ? 1. : 1.5)*(.8 + .4*k) + k*9., r = floor(y),
            k2 = h1(vec2(r, c + 20.*float(l))), wide = grad(q);
        vec2 p = vec2(q - c - .5, (y - r - .5)*len);
        float half_ = len*.5*(.25 + .5*k2), d =
            max(abs(p.x) - (.1 + .26*k2)*(1. - pow(abs(p.y)/half_, 3.)),
            (abs(p.y) - half_)*.2);
        if (abs(p.y) > half_) continue;
        float f = fill(d, max(wide, 1e-4));
        if (l == 0) paint(s, vec3(.9922, .9765, .9843), vec3(.902, .8706, .9725), f);
        else paint(s, vec3(.6627, .6118, .8471), vec3(.4588, .4078, .7216), f*.9);
      }
    if (id != 63) s.line = max(s.line, .55*fill(.96 - abs(u), grad(u)));
  } else if (m == 5) {
    s.lift = .5;
    s.tone = -.15;
    s.shine = 0.;
  } else if (m == 6) {
    metal(s, 1.);
    s.shine *= .7;
    if (gNight) s.lift = .5;
    if (id == 57) s.line = max(s.line, .7*pen(abs(fract(v*.45) - .5)/.45 - .07, .9));
  } else if (m == 7)
    slates(s, v, u, 3., uInks(12), uInks(13), max(grad(vQ.x), max(grad(vQ.y), grad(vQ.z))));
  else if (m == 8) {
    float n = 14., r = floor(v*n/1.6), y = v*n/1.6 - r,
        N = max(4., floor(TAU*n/1.6*cos((r + .5)*1.6/n))), x = u/TAU*N, c = floor(x);
    vec4 o = h4(vec2(c, r + 5.));
    vec2 p = (vec2(x - c, y) - .5 - (o.xy - .5)*.4)*.6;
    float d = starf(p, 5., .1 + .15*o.z*o.z, .42);
    if (o.w > .25) {
      float k = fill(d, max(grad(v)*n/1.6*.6, 1e-3));
      paint(s, vec3(.9137, .7529, .4118), vec3(.6588, .4627, .3098), k);
      if (gNight) s.glow = k;
    }
  } else if (m == 9) {
    if (id == 100 || id == 101) {
      float r = abs(u)*6.;
      s.line = max(s.line, .7*pen(abs(fract(r) - .5) - .47, .8));
      s.lit *= .92 + .16*h1(vec2(floor(r) + .5, sign(u)));
      if (id == 100) {
        float k = fill(abs(abs(u) - .8) - .07, grad(u));
        paint(s, uInks(26), uInks(27), k);
      }
    }
  } else if (m == 14) {
    float r = u*2.2;
    s.line = max(s.line, .6*pen(abs(fract(r) - .5) - .47, .8));
    s.lit *= .93 + .14*h1(vec2(floor(r), 3.));
  } else if (m == 10) {
    vec2 q = vQ.xz*1.3 + vQ.y*.7;
    float G = grad(q.x) + grad(q.y);
    s.line = max(s.line, .7*fill(ticks(q*1.4, .8, .7), G));
    s.tone = .05;
    s.shine = 0.;
  } else if (m == 11) {
    if (gNight) {
      s.lit = mix(s.lit, vec3(1., .851, .4941), uLamps);
      s.glow = uLamps;
    }
    s.shine *= .5;
  } else if (m == 12) {
    float r = floor(v/.42), q = u/.5 + .5*mod(r, 2.);
    s.line = max(s.line, .6*fill(min(min(fract(v/.42), 1.)*.42,
        min(fract(q), 1. - fract(q))*.5) - .025, g));
  } else if (m == 13) {
    if (id == 108) {
      float k = bars(u/PI*7., .5);
      paint(s, vec3(.4824, .3961, .6078), vec3(.2745, .2078, .4392), k);
    } else {
      s.lit *= mod(u, 2.) < 1. ? 1. : .93;
      float r = abs(v - 1.3) - .08;
      paint(s, vec3(.8157, .6039, .2588), vec3(.5412, .3059, .3451), fill(r, grad(v)));
    }
  }
}
