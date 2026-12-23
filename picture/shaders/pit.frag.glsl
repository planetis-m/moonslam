// The hole in the floor that opens and closes.
// It is seen into, down the wall to where the pieces fall.
#include "hole.glsl"
layout(location = 0) out vec4 oCol;
layout(location = 0) in vec3 vP;
layout(location = 1) flat in vec4 vA;
layout(location = 2) flat in vec4 vB;

float gR;

float lipAt(float a) {
  return gR*(1. + .045*zig(a*3.5 + vA.w*70.) + .03*zig(a*9.1 + vA.w*31.));
}

float footAt(float a) {
  return -(1.45 + .75*facet(vec2(cos(a), sin(a))*2.6 + vA.w*40.)
      + .35*zig(a*7. + vA.w*13.));
}

vec3 wall(vec2 q, vec3 D) {
  float A = dot(D.xz, D.xz), B = dot(q, D.xz), R = gR*1.02;
  return vec3(q.x, 0., q.y) + D*((-B + sqrt(max(B*B - A*(dot(q, q) - R*R), 0.)))/max(A,
      1e-5));
}

vec2 piece(int i) {
  vec2 k = h2(vec2(float(i), vA.w*97.));
  if (i == 0) return (k - .5)*.3;
  float a = (float(i) + (k.x - .5)*.5)/6.*TAU;
  return vec2(sin(a), cos(a))*(.6 + .1*k.y);
}

Surf stone(vec3 P, vec3 N, float px, bool cold) {
  Surf s;
  s.P = P;
  s.N = N;
  s.V = normalize(uCam.xyz - P);
  s.px = px;
  s.lit = cold ? vec3(.6157, .698, .8118) : vec3(.902, .7412, .498);
  s.shade = cold ? vec3(.3098, .3647, .6275) : vec3(.5529, .3725, .651);
  s.h = P.y;
  s.dh = px;
  s.dark = 0.;
  s.line = 0.;
  s.shine = 0.;
  s.shut = 0.;
  return s;
}

void main() {
  gR = vA.z*vB.z;
  vec2 q = vP.xz - vA.xy;
  float l = length(q), a = atan(q.x, q.y), px = -dot(uCam.xyz - vP, uLook.xyz)/uView.z,
      fine = uView.w*.5, R = max(gR, .001), seed = vA.w*97.;
  bool cold = vP.z < 0., open = vB.y >= 0.;
  whichPrint(vP);
  vec3 L = mainLight(vP);
  vec3 contour = gNight ? vec3(.055, .03, .12) : INK,
      rimmed = gNight ? (gEdge < 0. ? vec3(.93, .91, 1.) : vec3(.52, .47, .82)) : WHITE;
  float lip = lipAt(a), d = l - lip, g = max(grad(l), px*.6);
  if (open && d < 2.*g && gR > .02) {
    vec3 D = normalize(vP - uCam.xyz), C = vec3(vA.x, 0., vA.y), H = wall(q, D);
    float ah = atan(H.x, H.z), foot = footAt(ah), e = H.y - foot,
        ge = max(grad(H.y), px*.5);
    vec3 col = vec3(0.);
    float in_ = 0.;
    if (e > -4.*ge) {
      vec3 N = normalize(vec3(-H.x, 0., -H.z));
      Surf s = stone(C + H, N, px*1.05, cold);
      s.L = L;
      float up = -H.y/max(L.y, .05);
      vec2 top = H.xz + L.xz*up;
      s.shut = clamp((length(top) - R)/max(grad(length(top)), 1e-4) + .5, 0., 1.);
      if (gNight && gEdge > 0.) s.shut = 1.;
      float y = -H.y, k = ah*R, chips = facet(vec2(k*1.3, y*1.9) + seed);
      s.h = y*1.1 + chips*.5;
      s.dh = grad(s.h);
      s.dark = .1 + .3*sat(y*.55);
      s.line = max(pen(y - .42 - .05*zig(k*3.), 1.1),
          fill(abs(chips - .5) - .01, grad(chips))*step(.5, y));
      if (y > .45) {
        s.lit *= .8;
        s.shade *= .82;
      }
      s.line = max(s.line, .8*fill(abs(fract(k*.62 + .3*floor(y)) - .5)*1.6 - .02,
          grad(k*.62)*1.6)*step(y, .42));
      s.shine = .8*fill(abs(y - .05) - .03, ge);
      col = press(s);
      in_ = fill(-e, ge);
    }
    if (vB.y < 1.1)
      for (int i = 0; i < 7; i++) {
        vec4 k = h4(vec2(float(i), seed + 5.));
        float t = vB.y, y = -(1.2*t + 15.*t*t)*(.75 + .5*k.x) - .02;
        vec2 c = piece(i), at_ = (q + D.xz*(y/D.y))/R - c*(1. + t*.25);
        float w = (k.y - .5)*5.*t, cs = cos(w), sn = sin(w);
        at_ = vec2(cs*at_.x - sn*at_.y, sn*at_.x + cs*at_.y)*(1. + t*(k.z)*.8);
        vec2 p = at_ + c;
        float b = length(p) - 1.;
        for (int j = 0; j < 7; j++)
          if (j != i) {
            vec2 m = piece(j) - c;
            b = max(b, dot(at_, m)/length(m) - length(m)*.5);
          }
        b += .02;
        float gb = px/R*1.1;
        if (y > H.y || y < foot - 30.) {
          float body = fill(b, gb);
          if (body > 0. && (y > H.y || in_ < .5)) {
            vec3 lit = cold ? vec3(.6157, .698, .8118) : vec3(.902, .7412, .498),
                sh = cold ? vec3(.3098, .3647, .6275) : vec3(.5529, .3725, .651);
            if (gNight) {
              lit = gEdge < 0. ? nMoon(lit) : nMid(lit);
              sh = nDark(sh);
            }
            vec3 pc = mix(lit, sh, engrave(p.x*3. + p.y*2.,
                grad(p.x*3. + p.y*2.), .15 + sat(-y*.12), uPrint.x));
            pc = mix(pc, contour, fill(-b - gb*2.6*fine, gb));
            col = mix(col, pc, body);
            in_ = max(in_, body);
          }
        }
      }
    float inside = fill(d, g);
    over(col, in_*inside);
    over(contour, clamp(2.2*fine - abs(e/ge), 0., 1.)*inside);
  }
  {
    float n = 11., u = a/TAU*n + vA.w*5., i = floor(u), grown = open ? 1. : vB.x, c = 9.;
    vec4 k = h4(vec2(mod(i, n), seed + 9.));
    float r0 = open ? lip : gR*(1. - grown)*.6,
        len_ = (.35 + .85*k.y)*grown*(open ? vB.z : 1.),
        t = (l - r0)/max(len_ + (open ? 0. : R - r0), .01),
        off = (k.x - .5)*.5 + (zig(l*5. + k.z*40.) - .5)*.34*min(1., l*.8);
    float w = abs(u - i - .5 - off)/n*TAU*l;
    if (t > -.02 && t < 1.) c = w - .055*(1. - t)*(open ? 1. : grown);
    float gc = max(px, 1e-4);
    over(rimmed, fill(c - 1.5*fine*px, gc)*.5*step(0.,
        (u - i - .5 - off)*(L.x*q.y - L.z*q.x)));
    over(contour, fill(c, gc));
    if (!open && grown > .35) {
      float e = abs(l - R*(1. + .05*(zig(a*4. + seed) - .5))) - .02*grown;
      float part = fract(u*.5) < (grown - .35)*1.6 ? 1. : 0.;
      over(contour, fill(e, g)*part);
    }
    if (open) {
      over(rimmed, fill(abs(d - .055 - .02*zig(a*13.)) - .03, g)*.85*vB.z);
      over(contour, clamp(2.*fine - abs(d/g), 0., 1.));
    }
  }
  if (o.a < .004) discard;
  oCol = o;
}

