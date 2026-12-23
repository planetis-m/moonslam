// A rolling wave.
#include "light.glsl"
#include "print.glsl"
layout(location = 0) out vec4 oCol;

layout(location = 0) in float vAng;
layout(location = 1) in float vR;
layout(location = 2) in vec3 vP;
layout(location = 3) in vec2 vS;
layout(location = 4) flat in vec4 vB;
layout(location = 5) flat in vec4 vC;
layout(location = 6) flat in vec4 vD;
layout(location = 7) flat in float vLine;

void main() {
  if (outside(vP.xz) > 0.) discard;
  if (vLine > .5) {
    oCol = vec4(.1, .035, .16, 1.);
    return;
  }
  float v = vS.x/28., dv = grad(v), da = grad(vAng), R = vB.x, fine = uView.w*.5,
      lip = .4286;
  vec3 ink = vC.rgb, shade = vD.rgb, deep = shade*.42 + vec3(.02, 0., .04);
  float lv = log2(max(TAU*R/1.7/8., 1.)), kk = floor(lv), f = lv - kk, n = 8.*exp2(kk),
      cell = TAU*R/n, x = (vAng/TAU + .5)*n + vD.a;
  f = f*f*(3. - 2.*f);
  float w1 = cell*.5*(1. - .5*f), w2 = cell*.25*f, x1 = (fract(x + .5) - .5)*cell/w1,
      x2 = (fract(x) - .5)*cell/max(w2, 1e-3);
  float g1 = 1. - pow(abs(x1 + .25*(1. - x1*x1)), 1.7),
      g2 = abs(x2) < 1. ? 1. - pow(abs(x2 + .25*(1. - x2*x2)), 1.7) : 0.,
      finger = max(g1*min(w1, .8), g2*min(w2, .8));
  if (vC.a > .01) {
    if (v < lip) {
      float h = v*4.2, e = engrave(h, grad(h),
          .16 + .52*sat((lip - v)*4.2 - .55), uPrint.x*1.5);
      over(shade, 1.);
      over(deep, e);
      float d = lip - v - finger*.17 - .035;
      over(DARK, fill(d - 1.6*fine*dv, max(grad(d), dv)));
      over(WHITE, fill(d, max(grad(d), dv)));
    } else {
      float b = (v - lip)/(1. - lip), whole =
          bars(vAng*n/TAU*4., 1. - .96*smoothstep(.34,
          1., b + .22*(h1(vec2(floor(vAng*n/TAU*4. + .5), 3.)) - .5)),
          clamp(da*n/TAU*4., 1e-4, 8.));
      over(ink, whole*(b > .97 ? 0. : 1.));
      over(shade, engrave(vAng*18., da*18., .05 + .42*sat(b*1.5), uPrint.x*1.4)*whole);
      float d = b - .1 - finger*.1;
      over(WHITE, fill(d, max(grad(d), dv)));
    }
    float foot = v/dv;
    over(DARK, clamp(2.6*fine - foot, 0., 1.));
    if (vC.a < .99) o *= bars(vAng*n/TAU*4. + .5, vC.a, clamp(da*n/TAU*4., 1e-4, 8.));
  }
  if (vC.a < .99) {
    float d = abs(v - lip)/dv, w = max(2.1*fine,
        .035/max(length(vec2(dFdx(vP.y), dFdy(vP.y))) + length(vec2(dFdx(vR), dFdy(vR))),
        1e-4)*.5);
    float b = (v - lip)/(1. - lip), s = b > .06 && b < .9
        ? bars(vAng*n/TAU*2. + .25, .1*(1. - b), clamp(da*n/TAU*2., 1e-4, 8.)) : 0.;
    over(DARK, clamp(w + 1.6*fine - d, 0., 1.)*.8);
    over(ink, clamp(w - d, 0., 1.));
    over(ink, s);
    over(DARK, clamp(3.4*fine - v/dv, 0., 1.)*.7);
    over(ink, clamp(2.2*fine - v/dv, 0., 1.));
  }
  if (o.a < .01) discard;
  oCol = o;
}

