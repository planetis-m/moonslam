// The mound over Digby's tunnel.
// Numbers: 0 uDig.
//// vertex head
#define uDig NUMBER(0)

float foot(vec2 q) {
  return length(q/vec2(.94, q.y > 0. ? .94 : 1.18));
}

float bell(vec2 q) {
  float r = foot(q);
  r = max(1. - r*r, 0.);
  return .5*r*r;
}

mat3 about(vec3 a, float w) {
  float c = cos(w), s = sin(w);
  vec3 k = a*(1. - c);
  return mat3(k*a.x + vec3(c, a.z*s, -a.y*s), k*a.y + vec3(-a.z*s, c, a.x*s),
      k*a.z + vec3(a.y*s, -a.x*s, c));
}

void dig(inout vec3 p, inout vec3 n, inout vec3 g) {
  float i = floor(p.x/3. + .5), big = uDig.x, up = min(big, 1.),
      fat = 1. + .24*max(big - 1., 0.), stir = uDig.z, gone = uDig.w, T = uClock;
  p.x -= i*3.;
  mat3 R;
  if (i < .5) {
    p.xz *= fat*mix(.6, 1., up)*(1. - .55*gone);
    p.y = p.y*big*(1. - gone) - .1*(1. - smoothstep(0., .4, up))
        - .15*smoothstep(.75, 1., gone);
    return;
  }
  if (i < 1.5) {
    float out_ = up*(1. - gone)*smoothstep(.45, .05, stir)*smoothstep(-.35, .05, sin(T*.8)),
        a = 1.1*sin(T*1.3) + .7*sin(T*2.9);
    R = about(vec3(0., 1., 0.), a)*about(vec3(1., 0., 0.), .12 + .16*sin(T*2.1));
    p = R*p + vec3(.1, bell(vec2(.1, -.12))*big*(1. - gone) + .1 - .5*(1. - out_), -.12);
    n = R*n;
    g = R*g;
    return;
  }
  vec2 at;
  float size = 1., high, sunk;
  vec4 k;
  if (i < 31.5) {
    bool slab = i > 21.5;
    float way = fract(i*.5698403) + uDig.y/2.6 + 100., life = floor(way), t = way - life;
    k = h4(vec2(i, life));
    float lane = fract(i*.7548777 + .1)*2. - 1.;
    at = vec2(slab ? sign(lane)*mix(.3, 1.02, abs(lane)) : lane*.84, 1.3 - 2.6*t);
    float r = foot(at);
    vec2 off = at/max(length(at), .05);
    if (slab) {
      sunk = smoothstep(1.06, 1.3, r);
      float tilt = .85*smoothstep(1.06, .72, r)*smoothstep(.1, .5, r)
          + stir*.1*smoothstep(.12, 0., sunk)*sin(T*(9. + 5.*k.x) + k.y*TAU);
      R = about(vec3(off.y, 0., -off.x), tilt)*about(vec3(0., 1., 0.), k.z*TAU);
      high = .02 + .09*smoothstep(1.2, .9, r) + bell(at)*.94*big;
    } else {
      sunk = smoothstep(.8, 1.04, r);
      size = .8 + .4*k.w;
      R = about(normalize(vec3(k.y - .5, .15, k.x - .5)),
          k.z*TAU + uDig.y*(1. + k.x)*.8 + .3*stir*sin(T*(8. + 4.*k.x) + k.y*TAU));
      high = bell(at)*big*.92 + .02;
    }
    high += stir*.09*abs(sin(T*(7. + 6.*k.x) + k.w*TAU))*(1. - sunk);
  } else {
    float way = h1(vec2(i, 3.)) + T*(1.2 + .5*h1(vec2(i, 7.))), life = floor(way),
        t = way - life;
    k = h4(vec2(i, life));
    float a = k.x*TAU;
    at = (vec2(sin(a), cos(a))*(.1 + (.5 + .65*k.y)*t) + vec2(0., .12))*stir;
    sunk = .5*smoothstep(.88, 1., t);
    high = mix(.35*big, .03, t) + 4.*(.3 + .45*k.z)*stir*t*(1. - t);
    R = about(normalize(k.xyz - .5), t*(6. + 9.*k.w));
  }
  at *= fat;
  if (gone > 0.) {
    at += at/max(length(at), .1)*gone*(.9 + 1.7*k.w);
    high += 4.*(.7 + 1.1*k.z)*gone*(1. - gone) - high*gone;
    sunk = max(sunk*(1. - smoothstep(0., .25, gone)), smoothstep(.86, 1., gone));
    R = about(normalize(vec3(k.y - .5, .1, k.w - .5)), gone*(5. + 8.*k.x))*R;
  }
  high -= .46*max(sunk, 1. - smoothstep(0., .6, up));
  vec3 b = i < 31.5 ? i > 21.5 ? vec3(.25, .045, .18) : vec3(.1) : vec3(.05);
  if (high + size*dot(abs(vec3(R[0].y, R[1].y, R[2].y)), b) < .03) high -= .3;
  p = vec3(at.x, high, at.y) + R*p*size;
  n = R*n;
  g = R*g;
}

//// move
dig(p, n, g);
//// head
#define uDig NUMBER(0)
//// detail
vec3 q = vQ;
q.x -= floor(q.x/3. + .5)*3.;
if (m == 2) {
  if (s.P.z < 0.) ink(s, 3);
  s.tone = .02;
  if (id < 60 && vO.y > .9) {
    float e = .02 - vX.y;
    vec2 w = vec2(q.x, q.z);
    draw(s, .7*fill(ticks(w + float(id), .16, .5), grad(w.x)));
  }
} else if (id == 2) {
  s.tone = .02;
  draw(s, .7*bars(q.y/.03, .16)*step(q.y, .245));
  draw(s, cut(length(vec2(abs(q.x) - .017, q.y - .3)) - .0075)*step(0., q.z));
} else {
  float crest = fill(.6 - vK.w/255., grad(vK.w/255.)), near_ = sat(2.2 - s.px*110.);
  vec3 o = abs(vO);
  vec2 w = o.y > max(o.x, o.z) ? q.xz : o.x > o.z ? q.yz : q.xy;
  if (id == 1) w = vec2(q.x, q.z + uDig.y);
  s.shine = 0.;
  s.tone = .06;
  s.dark += .08;
  paint(s, s.lit*1.24 + .03, s.shade*1.25 + .03, .85*crest);
  float f = facet(w*(id == 1 ? 6. : 15.) + float(id)*3.);
  paint(s, uInks(2), uInks(3), cut(.62 - f)*(id == 1 ? 1. : 0.));
  paint(s, s.lit*1.24 + .03, s.shade*1.25 + .03, cut(.8 - f)*(id == 1 ? 1. : near_));
  draw(s, .8*fill(length((fract(w*9.) - .5 - (h2(floor(w*9.)) - .5)*.6)/9.)
      - .01*h1(floor(w*9.) + 3.), s.px)*near_);
}
s.line = sat(s.line);
