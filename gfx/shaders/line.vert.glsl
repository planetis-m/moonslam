// Contours in the scene pass: every triangle of the ink mesh becomes a stroke where
// the surface turns away from the eye. Needs no edges of the drawn mesh.
#include "light.glsl"
#define FIRST_BUFFER 0
#include "instance.glsl"
struct InkPoint {
  vec4 at;
  uvec4 more;
};  // more: normal (2x16), joints, weights

layout(set = 0, binding = 4, std430) readonly buffer Points {
  InkPoint points[];
};

layout(set = 0, binding = 5, std430) readonly buffer Tris {
  uvec4 tris[];
};

layout(location = 0) out vec2 vSW;
layout(location = 1) out vec3 vC;
layout(location = 2) out vec3 vP;
layout(location = 3) flat out int vWho;
@HEAD

void point(uint i, out vec3 p, out vec3 n) {
  InkPoint t = points[i];
  p = t.at.xyz;
  vec2 e = unpackSnorm2x16(t.more.x);
  n = vec3(e, 1. - abs(e.x) - abs(e.y));
  if (n.z < 0.) n.xy = (1. - abs(n.yx))*vec2(n.x < 0. ? -1. : 1., n.y < 0. ? -1. : 1.);
  vec3 g = vec3(0.);
  if (instances[gWho].rows.x >= 0.) {
    int part = int(t.more.y & 255u);
    {
      @BEFORE
    }
    bend(vec4(t.more.y & 255u, t.more.y >> 8 & 255u, t.more.y >> 16 & 255u, t.more.y >> 24),
        unpackUnorm4x8(t.more.z), p, n, g);
  }
  mat4 M4 = place();
  {
    @MOVE
  }
}

vec4 VP(vec3 x, float w) {
  return projectionMatrix*(viewMatrix*vec4(x, w));
}

vec3 curved(vec3 a, vec3 b, vec3 na, vec3 nb, float t) {
  vec3 e = b - a, p = a + (e - na*dot(e, na))/3., q = b - (e - nb*dot(e, nb))/3.;
  float s = 1. - t;
  return a*(s*s*s) + p*(3.*s*s*t) + q*(3.*s*t*t) + b*(t*t*t);
}

void main() {
  int id = gl_VertexIndex >> 2, corner = gl_VertexIndex & 3;
  bool second = corner > 1, outer = (corner & 1) == 0;
  gWho = WHO;
  vWho = gWho;
  Instance I = instances[gWho];
  uvec4 T = tris[id];
  vec3 P[3], N[3];
  point(T.x, P[0], N[0]);
  point(T.y, P[1], N[1]);
  point(T.z, P[2], N[2]);
  mat4 M4 = place();
  mat3 M3 = mat3(M4);
  for (int k = 0; k < 3; k++) {
    P[k] = (M4*vec4(P[k], 1.)).xyz;
    N[k] = M3*N[k];
  }
  gl_Position = vec4(2., 2., 2., 1.);
  vSW = vec2(0.);
  vC = vec3(0.);
  vP = vec3(0.);
  vec3 X, M;
  vec4 C;
  vec2 dir, slip = vec2(0.);
  float w = 1., bendy = 4.;
  uint kind = T.w >> 8;
  bool hard = kind > 0u;
  if (hard) {
    N[0] = normalize(N[0]);
    N[1] = normalize(N[1]);
    float a = dot(N[0], uCam.xyz - P[0]), b = dot(N[1], uCam.xyz - P[0]);
    if (a <= 0. && b <= 0.) return;
    bool rim = (a > 0.) != (b > 0.);
    if (!rim) {
      if (kind < 2u) return;
      w = .42;
    }
    X = second ? P[1] : P[0];
    M = normalize(N[0] + N[1] + (rim ? (a > 0. ? N[1] : N[0])*.5 : vec3(0.)) + 1e-5);
    C = VP(X, 1.);
    vec4 A = VP(P[0], 1.), B = VP(P[1], 1.), D = VP(M, 0.);
    vec2 along = normalize((B.xy*A.w - A.xy*B.w)*sign(A.w*B.w)*uView.xy + 1e-6);
    dir = vec2(-along.y, along.x);
    if (dot(dir, D.xy*C.w - C.xy*D.w) < 0.) dir = -dir;
    slip = along*(second ? 1. : -1.);
  } else {
    float d[3];
    for (int k = 0; k < 3; k++) d[k] = dot(N[k], uCam.xyz - P[k]);
    bool a = d[0] > 0., b = d[1] > 0., c = d[2] > 0.;
    if (a == b && b == c) return;
    int o = (a != b && a != c) ? 0 : (b != a && b != c) ? 1 : 2, i = (o + 1) % 3,
        j = (o + 2) % 3;
    for (int k = 0; k < 3; k++) {
      float l = length(N[k]);
      N[k] /= l;
      d[k] /= l;
    }
    float s = d[o]/(d[o] - d[i]), t = d[o]/(d[o] - d[j]);
    vec3 e1 = P[i] - P[o], e2 = P[j] - P[o], W = uCam.xyz - P[o] - (e1*s + e2*t)*.5;
    float m1 = dot(e1, e1), m2 = dot(e1, e2), m3 = dot(e2, e2), r1 = dot(W, e1),
        r2 = dot(W, e2), q = m1*m3 - m2*m2;
    if (q < 1e-5*m1*m3) return;
    bendy = (((r1*m3 - r2*m2)*(d[i] - d[o]) + (r2*m1 - r1*m2)*(d[j] - d[o]))/q)/dot(W, W);
    if (bendy <= 0.) return;
    int e = second ? j : i;
    float f = second ? t : s;
    X = curved(P[o], P[e], N[o], N[e], f);
    M = normalize(mix(N[o], N[e], f));
    C = VP(X, 1.);
    vec4 D = VP(M, 0.);
    dir = normalize((D.xy*C.w - C.xy*D.w)*uView.xy);
  }
  vec3 V = uCam.xyz - X;
  float dist = length(V), px = C.w/uView.z, fine = uView.w*.5,
      grow = pow(clamp(.0105/px, .2, 12.), .42)*fine;
  vec4 nib = I.nib;
  float shift = nib.y*grow;
  vec3 dark = I.inkDark.rgb, light = I.inkLit.rgb;
  whichPrint(X);
  float lit = dot(M, mainLight(X));
  w *= nib.x*grow*mix(1.25, nib.z, smoothstep(-.35, .6, lit))*(.25
      + 1.5*float(T.w & 255u)/255.)*(1. + .3*max(-M.y, 0.))*(.82 + .36*vn3(X*2.3));
  vC = mix(dark, light, smoothstep(.1, .7, lit));
  if (I.ghost.x > 0. && gNight) vC = mix(vC, vec3(.78, .74, 1.), I.ghost.x);
  if (!hard) w *= smoothstep(0., .12, bendy*dist*px*60.);
  if (I.state.z < 1.) w *= smoothstep(0., .3, I.state.z*1.3 - vn3(X*.23));
  float s = outer ? w + 1. : -w - 1., off = s + shift,
      pull = hard ? .02 + px*2. : outer ? .012 + px*1.5
      : sqrt(2.*max(-off, 0.)*px/max(bendy, .25)) + .012 + px;
  vec4 B = VP(X + V/dist*(pull + nib.w), 1.);
  gl_Position = vec4(C.xy + (dir*off + slip*w*.6)*2./uView.xy*C.w, B.z/B.w*C.w, C.w);
  vSW = vec2(s, w);
  vP = X;
}

