// Thump's rings on the ground: beats, the hand that announces an encore, jagged rings.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) in vec2 vQ;
layout(location = 1) in vec2 vP;
layout(location = 2) flat in vec4 vB;
layout(location = 3) flat in vec4 vC;
layout(location = 4) flat in vec4 vD;
layout(location = 5) flat in vec4 vE;
layout(location = 0) out vec4 oCol;

#include "hand.glsl"

#define PER(n) max(length(vec2(dot(n, gx), dot(n, gy))), 1e-5)

void main() {
  vec2 q = vQ, gx = dFdx(q), gy = dFdy(q);
  if (outside(vP) > .04) discard;
  float l = max(length(q), 1e-4), a = atan(q.x, q.y), fine = uView.w*.5, R = vB.x;
  vec2 n = q/l;
  vec3 ink = vC.rgb;
  int kind = int(vC.w + .5);
  float g = PER(n), t = uClock;
  if (kind == 0) {
    float W = max(vB.w, 1.7*fine*g), d = l - R, hot = vE.w, bold_ = floor(vE.x),
        gap = max(W*2.3, (vE.x - bold_)*4.);
    float lv = log2(max(TAU*R/9., 1.)), kk = floor(lv), f = lv - kk, N = 6.*exp2(kk),
        s1 = vD.a*TAU, wob = 0.;
    f = f*f*(3. - 2.*f);
    if (vB.y < 3.1) {
      float e = (vB.y - abs(a))*l;
      if (e < -g) discard;
      W *= sqrt(sat(e/max(.9, W*4.)));
    }
    for (int i = 5; i >= 0; i--) {
      float I = float(i), J = I - bold_;
      bool bold = J < -.5;
      if (J > 2.5) continue;
      float s = bold ? I*gap : (bold_ - 1.)*gap
          + (vB.z - (bold_ - 1.)*gap - W)*(J + 1.)/3.2*(.8 + .07*J),
          k = bold ? 1. - .16*I : (.44 - .09*J)*hot,
          tear = sat(vE.z + (bold ? 0. : .2 + .13*J));
      float swing = mix(sin(N*a + s1 + I), sin(2.*N*a + s1 + I), f)*cos(t*46. - I*1.9),
          away = (i == 0 ? 0. : vE.y*(bold ? .5 : .45 + .3*I))*swing;
      float w = W*k*sat((1.75 - 2.9*tear - mix(cos(N*a*.5 + s1 + I*2.3),
          cos(N*a + s1 + I*2.3), f))*1.5)*(1. + (i == 0 ? .3 : .16)*swing),
          x = d + s + away;
      if (R - s < W) continue;
      float e = i == 0 ? max(x, -x - w) : abs(x + W*.5*k) - w*.5, there = sat(w/(fine*g)),
          c = max(1.3*fine*g, min(w*.26, .035));
      over(DARK, fill(e - c, g)*there*mix(.55, .9, hot));
      over(ink, fill(e, g)*there);
      if (bold && hot > .3)
        over(WHITE, fill(abs(x + W*.4*k) - w*.15, g)*there*step(tear, .55));
    }
  } else if (kind == 1) {
    float r = l/R, u = a*16./TAU, i = floor(u + .5), x = (u - i)*TAU/16.*r, gr = g/R,
        whole = 1. - vE.y, turn = mod(i + 16., 16.), lit = step(turn + .5, vE.x*16.),
        c = 1.4*fine*gr;
    float ray = max(abs(x) - .085*whole*sat((.98 - r)/.24), max(.7 - r, r - .98)),
        ring = abs(r - .6) - .03*whole, h = hand(q/R/.98)*.98 + .05*vE.y;
    float gh = max(length(vec2(dFdx(h), dFdy(h))), gr*.5), e = min(ring, h);
    over(DARK, fill(e - c, max(gr, gh*.8))*.85*step(vE.y, .97));
    over(DARK, fill(ray - c, gr)*mix(.5, .85, lit)*step(vE.y, .97));
    over(ink, fill(ring, gr));
    over(ink, fill(h, gh));
    over(lit > .5 ? ink : vD.rgb, fill(ray + (1. - lit)*.02, gr)*mix(.75, 1., lit));
    over(WHITE, fill(h + .035, gh)*sat(vE.z)*.9);
  } else {
    float w = max(vB.w, 1.7*fine*g)*(1. - vE.y), c = 1.3*fine*g, N = floor(TAU*R/1.05 + .5),
        u = a*N/TAU, z = abs(fract(u) - .5)*2., deep = vB.z - .08,
        slope = deep/(TAU*R/N*.5), y = R - .08 - deep*(1. - z);
    float e = max(abs(l - y)/sqrt(1. + slope*slope) - w*.5, (abs(a) - PI*vE.x*1.002)*l);
    over(DARK, fill(e - c, g)*.8*sat(w/(fine*g)));
    over(ink, fill(e, g)*sat(w/(fine*g)));
  }
  if (o.a < .004) discard;
  oCol = o;
}

