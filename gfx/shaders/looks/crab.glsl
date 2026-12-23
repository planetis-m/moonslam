// The crabs that hold the moon.
// SKINNED
// Numbers: 0 uGaze, 1 uFace, 2 uState.
//// head
#define uGaze NUMBER(0)
#define uFace NUMBER(1)
#define uState NUMBER(2)
const vec3 EYES[2] = vec3[](vec3(.42, 1.4, 1.22), vec3(-.42, 1.4, 1.22)),
    WRISTS[2] = vec3[](vec3(1.3, .52, 1.02), vec3(-1.3, .52, 1.02));

vec4 cushion(vec2 p, float grow) {
  vec2 c = floor(p);
  vec4 o = vec4(9., 0., 0., 0.);
  float top = -1.;
  for (int j = -1; j < 2; j++)
    for (int i = -1; i < 2; i++) {
      vec2 q = c + vec2(i, j);
      vec4 h = h4(q + 40.);
      vec2 z = p - q - .5 - (h.xy - .5)*.6;
      float l = length(z), r = (.5 + .2*h.z)*sat(grow*1.5 + .5 - .55*h.w);
      if (r > .14 && l < r && h.w > top) {
        top = h.w;
        o = vec4(l - r, z/max(l, 1e-3), h.z);
      }
    }
  return o;
}

//// detail
// For SKINNED shapes.
{
  s.h *= 1.4615;
  s.dh /= 1.4615;
  s.soft = .25;
  vec3 W = vQ*1.4615;
  if (m == 0) {
    s.shine *= .6;
    s.calm = uState.x;
    vec2 M = W.xz*(1. + .42*(2.6 - W.y))*2.3;
    float g = max(grad(M.x), grad(M.y));
    vec4 o = cushion(M, 2.2*(vQ.y - 1.04) + .35*(vO.y - .5));
    float e = o.x < 0. ? 1. : 0.;
    if (e > 0.) {
      float side = -dot(o.yz, normalize(uSun.xz)), w = .05 + .05*sat(side);
      s.line = .85*stroke(o.x + w, g, 1. + .9*sat(side));
      paint(s, uInks(2)*(.93 + .16*o.w), uInks(3)*(.92 + .18*o.w), 1.);
      s.shine = .7*stroke(o.x + .16, g, 1.1)*sat(-side*2.2 - .9);
      s.soft = .8;
    }
    vec2 f = vX.zw*1.4615;
    float w = ticks(f + float(id)*3.7, .62, .42);
    s.line = max(s.line, (1. - e)*fill(w, grad(f.x) + grad(f.y))*.9);
    float x = facet(vec2(f.x*1.9 + float(id), f.y*.55)) - .5;
    s.line = max(s.line, (1. - e)*pen(x*.4, .9)*step(.72, vn(f*1.3 + 9.)));
  } else if (m == 1 || m == 9) {
    s.line = max(s.line, id >= 16 ? .7*pen(vX.w*.05, .7) : 0.);
    s.calm = uState.x;
  } else if (m == 2 || m == 3) {
    s.lift = 1.;
    vec3 q = vQ;
    if (id == 3) {
      float up = q.y - (.5 - .1*sin(q.x*3.));
      paint(s, uInks(8), uInks(9), cut(up));
      s.line = max(s.line, pen(up, 1.));
      if (q.z > .5) {
        vec2 e = vec2(q.x, q.y - .555);
        float open = .02 + .05*max(uFace.y, 0.), y = e.y + .26*e.x*e.x*(1. + 1.4*uFace.y);
        float d = max(abs(y) - open, abs(e.x) - .34);
        s.line = max(s.line, fill(d, grad(y)));
        vec2 t = vec2(abs(e.x) - .17, y - open);
        paint(s, uInks(12), uInks(13), cut(max(abs(t.x)*1.6 + t.y - .02, -t.y - .055))*step(
            d - .05, 0.));
        if (d < 0. && max(abs(t.x)*1.6 + t.y - .02, -t.y - .055) < 0.) s.line = 0.;
      }
      float a = atan(q.x, q.z)*3.8;
      vec2 o = vec2((fract(a) - .5)/3.8, q.y - .66);
      if (h1(vec2(floor(a), 3.)) < .7) s.line = max(s.line, .8*pen(length(o) - .03, .8));
    } else if (id == 4 || id == 6) {
      float k = cut(abs(q.y + .86) - .06);
      paint(s, uInks(8), uInks(9), k);
      s.line = max(s.line, .8*pen(abs(q.y + .86) - .06, .8));
      vec2 o = vec2(fract(vX.z*1.6) - .5, fract(q.y*5.) - .5);
      s.line = max(s.line, .6*pen((length(o*vec2(.5, 1.)) - .16)*.2, .7)*step(-.7, q.y));
    } else if (id == 5) {
      float k = cut(q.y + .64);
      paint(s, uInks(6), uInks(7), k);
      s.line = max(s.line, pen(q.y + .64, .9));
      for (int i = 0; i < 2; i++) {
        float b = abs(q.y + .26 + .17*float(i)) - .032;
        k = cut(b);
        paint(s, uInks(8), uInks(9), k);
        s.line = max(s.line, .7*pen(b, .7));
      }
    } else if (id == 7 || id == 8 || id == 9) {
      int i = q.x > 0. ? 0 : 1;
      float big = i == 0 ? 1.42 : 1.14;
      vec3 p = (q - WRISTS[i])/big;
      p.x *= i == 0 ? 1. : -1.;
      if (id != 7) {
        float t = p.z - (id == 8 ? .9 : .84);
        paint(s, uInks(6), uInks(7), cut(-t));
        s.line = max(s.line, pen(t, 1.));
        if (id == 8 && t < 0. && p.z > .56) {
          float b = abs(p.x - .165) - .05;
          vec2 o = vec2(p.x - .175, (fract(p.z*11.) - .5)/11.);
          paint(s, uInks(8), uInks(9), cut(length(o) - .032));
          s.line = max(s.line, .8*pen(length(o) - .032, .8));
        }
      } else {
        for (int k = 0; k < 5; k++) {
          vec2 o = p.xz - (k == 0 ? vec2(.02, .3)
              : k == 1 ? vec2(.17, .22) : k == 2 ? vec2(-.1, .16) : k == 3 ? vec2(.1, .44)
              : vec2(-.14, .36));
          float d = length(o) - (k == 0 ? .07 : k < 3 ? .042 : .026);
          if (q.y > WRISTS[i].y) {
            paint(s, uInks(8), uInks(9), cut(d));
            s.line = max(s.line, .8*pen(d, .9));
          }
        }
      }
    } else if (id == 10) s.line = max(s.line, .6*bars(q.y*13., .2));
  } else if (m == 4) s.lift = 1.;
  else if (m == 5) {
    s.lift = 1.;
    int i = id - 11;
    vec3 o = normalize(vQ - EYES[i]);
    o.yz = vec2(o.y*.77 - o.z*.64, o.y*.64 + o.z*.77);
    vec3 G = normalize(vec3(uGaze.x, uGaze.y, 1.)), X = normalize(vec3(G.z, 0., -G.x)),
        Y = cross(G, X);
    vec2 e = vec2(dot(o, X), dot(o, Y));
    if (dot(o, G) < 0.) e = e*9./max(length(e), .01);
    float r = length(e), g = min(grad(r), .3);
    s.line = 0.;
    float k = fill(r - .43*uGaze.z, g);
    if (uGaze.w > .3) {
      float t = atan(e.y, e.x)/TAU;
      k = fill(max(abs(fract(r/.3 - t + uClock*1.3*(i == 0 ? 1. : -1.)) - .5)*.3 - .055,
          r - .74), g);
    }
    paint(s, vec3(.1647, .0588, .2275), vec3(.1059, .0471, .1804), k);
    if (uGaze.w <= .3) {
      float w = fill(length(e - vec2(-.15, .17)) - .11 - .05*uFace.w, g);
      if (uFace.w > .02) {
        vec2 q = e - vec2(.16, -.14 + .03*sin(uClock*7.));
        w = max(w, fill(length(q) - .13*uFace.w, g));
        w = max(w, fill(length(e - vec2(-.02, -.26)) - .07*uFace.w, g));
      }
      paint(s, vec3(1.), vec3(.92, .88, 1.), w);
    }
    s.shine = 0.;
    float side = o.x*(i == 0 ? 1. : -1.), top = o.y
        - mix(1.25, -1.1, uFace.x) - .62*uFace.y*(side*.9 + .05) + .28*abs(uFace.y),
        low = -o.y - mix(1.2, .75, uFace.x) + (uFace.y < 0. ? 0. : .12*uFace.y),
        lid = -max(top, low);
    float c0 = cut(lid);
    paint(s, uInks(4), uInks(5), c0);
    s.line = max(s.line*(1. - c0), pen(lid, 2.));
  } else if (m == 10) {
    s.lift = 1.;
    s.shine = 0.;
    s.glow = uState.y;
    float v = vX.w, u = vX.z;
    if (id == 20 || id == 23) {
      float d = 1. - abs(v), g = min(grad(v), .5);
      s.line = max(s.line, stroke(d - .2, g, .9));
      if (d > .2) {
        float f = id == 20 ? facet(vec2(u*2.6, v*.7)) - .5 : 9.;
        s.line = max(s.line, .55*pen(f*.3, .8)*step(.6, vn(vec2(u*1.7, 3.))));
      }
    } else if (id == 22) {
      float f = abs(fract(v*3.) - .5);
      s.line = max(s.line, .6*pen((.5 - f)*.2, .8)*step(.12, u*0. + abs(v - .5)));
    }
  } else if (m == 11) {
    s.lift = .8;
    s.shine = 0.;
    float a = vX.z/TAU, v = vX.w;
    s.line = max(s.line, id == 25 ? pen((abs(fract(a*9.) - .5) - .02)*.1, .8)*step(.25, v)
        : pen((abs(fract(a*2. - v*5.) - .5) - .01)*.14, 1.1));
  } else if (m == 12) {
    s.calm = 1.;
    s.shine = 0.;
    float o = facet(W.xz*2.3) - .5;
    s.line = max(s.line, .5*pen(o*.2, .8)*step(.5, vn(W.xz*1.1)));
    float t = ticks(W.xz, .8, .5);
    s.line = max(s.line, .6*fill(t, grad(W.x) + grad(W.z)));
  } else {
    bool heart = id == 14;
    s.shine = 0.;
    s.lift = .4*(1. - uState.x);
    s.calm = .6*uState.x;
    if (heart) {
      vec2 f = vQ.xz*28.;
      s.line = max(s.line, .6*cut(length(fract(f) - .5) - .22));
    } else {
      float a = abs(fract(vX.z) - .5), q = vX.w;
      s.line = max(s.line, pen((.5 - a)*q*.1, .9)*step(.3, q));
      s.line = max(s.line, .55*pen((a)*.12, .6)*step(.42, q)*step(q, .78));
    }
  }
  float hit = m == 10 ? 0. : uFace.z;
  s.lit = mix(s.lit, vec3(1., .985, .94), hit);
  s.shade = mix(s.shade, vec3(.93, .86, 1.), hit);
}
