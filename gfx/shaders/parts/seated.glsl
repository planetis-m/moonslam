// Those who sit on the stands, for `crowd` and `guest`: where each sits, how it
// is built and dressed, and how it moves.

#define aRow NUMBER(0)
#define uBow SHARED(0)
#include "bow.glsl"
#define uBeat SHARED(1).x
#define uGaze(i) SHARED(2 + (i))
#define uCue(i) SHARED(6 + (i))
#define uCueAt(i) SHARED(14 + (i))
#define uWave SHARED(22)
#define uDuck SHARED(23)
#define uLamps SHARED(24).x
layout(location = 11) flat out vec4 vSeat;
int gHold;
bool gSat = false;
float gLift, gTall, gArm, gArm2, gFore, gFore2, gReach, gFlap, gDrop;
vec4 gA, gB;
mat3 gHead, gBody;

mat3 rx(float a) {
  float c = cos(a), s = sin(a);
  return mat3(1., 0., 0., 0., c, s, 0., -s, c);
}

mat3 ry(float a) {
  float c = cos(a), s = sin(a);
  return mat3(c, 0., -s, 0., 1., 0., s, 0., c);
}

mat3 rz(float a) {
  float c = cos(a), s = sin(a);
  return mat3(c, s, 0., -s, c, 0., 0., 0., 1.);
}

vec2 hops(float a, float T) {
  float u = fract(a/T + .72), v = u/.72;
  if (u < .72) return vec2(4.*v*(1. - v), 4.*(1. - 2.*v)/(.72*T));
  v = (u - .72)/.28;
  const float A = 4.*.28/(.72*PI);
  return -A*vec2(sin(v*PI), cos(v*PI)*PI/(.28*T));
}

void add(inout float a, float b) {
  a += (1. - a)*b;
}

void seat(mat4 m) {
  gSat = true;
  float id = floor(m[1].w), side = mod(m[2].w, 4.);
  vec2 at = m[3].xz;
  vec4 a = h4(vec2(id, 3.)), b = h4(vec2(id, 11.));
  gA = a;
  gB = b;
  float t = uBeat, lift = 0., v = 0., raise = 0., sulk = 0., hush = uWave.z*(.5 + .5*b.x),
      laugh = 0., yawn = 0., tense = smoothstep(a.z*.75, a.z*.75 + .25, uWave.w),
      stand = tense, duck = uDuck.w*smoothstep(17., 6., distance(at, uDuck.xy)), beat = 0.;
  for (int i = 0; i < 8; i++) {
    vec4 c = uCue(i), p = uCueAt(i);
    if (c.z <= 0.) continue;
    float A = c.x - a.x*.2 - length(at - p.xy)*p.z, D = p.w*(.75 + .45*b.y),
        e = smoothstep(0., .2, A)*(1. - smoothstep(D - .7, D, A));
    if (e <= 0.) continue;
    float k = side < .5 ? c.y : side < 1.5 ? c.w : (c.y == 1. || c.w == 1.) ? 1.
        : (c.y == 7. || c.w == 7.) ? 0. : c.y;
    if (side > 1.5 && k == 1.) e *= .7;
    if (k == 1.) {
      vec2 h = hops(A, .44 + .15*a.y)*e*(.2 + .46*b.z)*min(1.6,
          .35 + c.z*.7)*step(b.w, .35 + c.z*.6);
      lift += h.x;
      v += h.y;
      add(raise, e*mix(.6, 1., step(b.w, .35 + c.z*.6)));
      beat = A;
    } else if (k == 6.) add(yawn, smoothstep(0., .9, A)*(1. - smoothstep(D - 1.2, D, A)));
    else if (k == 7.) {
      add(stand, e);
      add(raise, .85*e*step(b.w, .7));
    } else if (k == 2.) add(sulk, e*min(1., c.z));
    else if (k == 3.) add(hush, e*min(1., c.z));
    else if (k == 4.) add(laugh, e*min(1., c.z));
    else if (k == 5.) add(duck, e*min(1., c.z)*smoothstep(15., 5., length(at - p.xy)));
  }
  {
    float d = fract(uWave.x - atan(at.y*1.6, at.x)/TAU + .5) - .5, w = .052;
    if (abs(d) < w) {
      float e = cos(d/w*PI*.5);
      e *= e*uWave.y;
      lift += e*.4;
      add(raise, e);
    }
  }
  float calm = (1. - hush)*(1. - .7*sulk)*(1. - raise)*(1. - yawn),
      w1 = t*(1.9 + 1.3*a.y) + a.z*TAU, w2 = t*(.7 + .5*a.w) + b.x*TAU;
  gTall = 1. + min(lift, 0.)*.75 + .03*sin(w1)*calm - .11*sulk + .07*hush - .42*duck
      + .03*laugh*sin(t*21. + a.w*9.) + .13*stand + .09*yawn;
  gLift = max(lift, 0.) + .26*stand;
  gBody = rz((.07*sin(w2)*(.4 + .6*calm) + raise*.12*sin(t*(5. + 2.*a.w) + b.y*TAU)))*rx(.03
      + .13*hush + .17*sulk - .24*laugh + .2*duck - .2*yawn);
  float f = a.x*2.99;
  vec3 q = mix(uGaze(int(f)).xyz, uGaze(int(f) + 1).xyz, fract(f)) - vec3(at, m[3].y + 1.);
  float yaw = atan(q.x, q.y) - atan(m[2].x, m[2].z),
      up = clamp(atan(q.z, length(q.xy)), -.4, .85)*(1. - .6*sulk);
  yaw = mod(yaw + PI, TAU) - PI;
  yaw = clamp(yaw, -1.2, 1.2)*(1. - .6*sulk) + .35*sin(w2*.7 + 2.)*step(.86, b.y)
      + .32*sulk*sin(t*2.6 + a.z*TAU);
  gHead = ry(yaw)*rx(.04 - up + .5*sulk + .35*duck
      - .38*laugh - .22*raise - .5*yawn)*rz(.11*sin(w2*1.3 + 1.)*(.4 + .6*calm)
      + .1*(b.w - .5));
  gFlap = clamp(.3 + .5*sulk + .25*duck - .2*hush - v*.085 + .1*sin(w1*.5 + 1.), -.9, 1.25);
  float wag = sin(t*(8. + 3.*a.w) + b.z*TAU),
      oh = hush*(1. - raise)*(1. - duck)*(1. - tense);
  gArm = mix(.42 + .1*sin(w1), 2.62 + .26*wag, raise) + 1.9*duck*(1. - raise);
  gArm2 = mix(.42 - .1*sin(w1), 2.62 - .26*sin(t*(8. + 3.*a.w) + b.z*TAU + 1.3), raise)
      + 1.9*duck*(1. - raise);
  float high = tense*step(b.w, .66)*(1. - raise)*(1. - duck);
  gArm = mix(gArm, 2.66 + .15*sin(t*1.7 + a.x*2.), high);
  gArm2 = mix(gArm2, 2.66 - .15*sin(t*1.7 + a.x*2.), high);
  gArm = mix(gArm, 2.7 + .05*sin(t*23. + a.x*9.), yawn*(1. - raise));
  gArm2 = mix(gArm2, 2.45 - .05*sin(t*23. + a.x*9.), yawn*(1. - raise));
  gReach = .45*yawn*(1. - raise) + .6*raise + .45*high + .25*duck*(1. - raise) + .23*oh;
  gFore = gFore2 = 1.47*oh;
  gArm = mix(gArm, -.33, oh);
  gArm2 = mix(gArm2, -.33, oh);
  int H = gHold = int(m[2].w*.25);
  float lamp = smoothstep(m[3].w*.75, m[3].w*.75 + .2, uLamps);
  if (H > 0 && H != 7) gFore = 0.;
  if (H == 1)
    gArm = 2.15 + .24*sin(t*(1.5 + a.w) + b.x*TAU)*(1. - hush) + raise*(.25 + .3*wag);
  else if (H == 2) gArm = mix(1. + .1*sin(w1), 2.55 + .28*sin(t*(7. + 2.*a.w)), raise);
  else if (H == 3) gArm = mix(gArm, 2.05 + .12*sin(w2) + .25*raise*wag + .55*tense, lamp);
  else if (H == 4) {
    gArm = gArm2 = 2.72 + .08*sin(w2) + .12*raise*wag;
    gReach = .42;
    gFore2 = 0.;
  }
  else if (H == 5) {
    gArm = 1.05 + .42*sin(uBeat*7.4 + .3*a.x);
    gArm2 = 1.05 - .42*sin(uBeat*7.4 + .3*a.x);
    gReach = gFore2 = 0.;
  }
  else if (H == 6 || H == 8) {
    gArm = gArm2 = .62;
    gReach = gFore2 = 0.;
    if (H == 6) {
      gHead = ry(.05*sin(w2) + .22*sin(t*1.1 + a.x*9.))*rx(.62);
      gLift *= 0.;
    }
  }
  if (H == 8) {
    float s_ = t*8.4 + a.x*TAU;
    gBody = rz(.085*sin(s_))*rx(.04);
    gLift = .05*(.5 - .5*cos(s_*2.));
    gHead = ry(.5*sin(t*.9 + b.x*9.))*rx(.02);
  } else if (H == 9)
    gArm = mix(.95 + .06*sin(w1) + .75*smoothstep(.86, 1., sin(t*(.35 + .2*a.w) + b.x*TAU)),
        2.3 + .2*wag, raise*step(.6, b.w));
  else if (H == 7) {
    gTall = .9 + .055*sin(t*1.25);
    gLift = 0.;
    gBody = rz(.2)*rx(-.16);
    gHead = rx(-.1 + .05*sin(t*1.25))*rz(.42);
    gFlap = .85 + .1*sin(t*1.25 + .6);
    gArm = gArm2 = .15;
    gReach = gFore = gFore2 = 0.;
  }
  float y = m[3].y, k = 1. - bowed(m[3].z)*.76;
  gDrop = (y - 2.3)*(k - 1.)/length(m[1].xyz);
  vSeat = vec4(id, side, (m[1].w - id)*TAU/.98, m[0].w/.49*lamp);
}

bool hatless() {
  return gB.z*7. - floor(gB.z*7.) > .7;
}

void pose(float part, inout vec3 p, inout vec3 n, inout vec3 g) {
  if (part == 1. || part == 2. || part == 3.) {
    if (part > 1.5) {
      float s = part > 2.5 ? 1. : -1.;
      mat3 r = ry(-s*.25)*rz(-s*gFlap);
      p = r*p + vec3(s*.35, .4, -.03);
      n = r*n;
      g = r*g;
    }
    p = gHead*p + vec3(0., .74, .02);
    n = gHead*n;
    g = gHead*g;
  } else if (part > 3.5 && part < 5.5) {
    float s = part > 4.5 ? 1. : -1.;
    mat3 r = rx(-.25 - (s > 0. ? gFore : gFore2))*rz(s*(s > 0. ? gArm : gArm2));
    p.y -= gReach*(1. - smoothstep(-.2, -.02, p.y));
    p = r*p + vec3(s*.33, .6, .05);
    n = r*n;
    g = r*g;
  }
  if (part > 5.5 && part < 8.5) {
    mat3 T = mat3(1.);
    vec3 O = vec3(0.);
    if (part < 6.5) {
      O = rx(-.25)*rz(gArm)*vec3(0., -.42 - gReach, 0.) + vec3(.33, .6, .05);
      if (gHold == 1) T = rz(-(gArm - 2.15)*.75 - .12)*rx(-.12);
      else if (gHold == 2) T = rz((gArm - 2.2)*.55)*rx(-.1);
      else if (gHold == 3) T = rz(.16*sin(uBeat*(1.7 + gA.w) + gB.z*TAU));
    } else if (part < 7.5) {
      O = vec3(0., 1.42, .08);
      T = rz(.05*sin(uBeat*(1.1 + gA.w) + gB.x*TAU))*rx(-.12);
    } else if (part < 8.5) {
      O = vec3(0., gHold == 5 ? .36 : .5, .56);
      T = rx(gHold == 6 ? -.55 : gHold == 5 ? -.9 : 0.);
    }
    p = T*p + O;
    n = T*n;
    g = T*g;
  }
  float w = 1./sqrt(gTall);
  p = gBody*(p*vec3(w, gTall, w));
  n = gBody*normalize(n/vec3(w, gTall, w));
  g = gBody*g;
  p.y += gLift + gDrop;
}

