// A runner's scarf, bent along a rope of 15 points.
// Numbers: 0 uRope (15), 15 uWide (15), 30 uCloth, 31 uCut.
//// both heads
#define uCloth NUMBER(30)
#define uCut NUMBER(31)

float breadth(float s) {
  return uCloth.x*mix(uCut.z, 1., smoothstep(0., .22, s))*mix(1., uCut.w, s);
}

//// vertex head
#define uRope(i) NUMBER(i)
#define uWide(i) NUMBER(15 + (i))

void lay(inout vec3 p, inout vec3 n, inout vec3 g) {
  float a = p.x, s = clamp(p.y, 0., 1.);
  s -= uCut.y*(1. - abs(a))*smoothstep(.8, 1., s);
  float x = s*float(14);
  int i = min(int(x), 13);
  float f = x - float(i);
  vec3 p0 = uRope(max(i - 1, 0)).xyz, p1 = uRope(i).xyz, p2 = uRope(i + 1).xyz,
      p3 = uRope(min(i + 2, 14)).xyz, q2 = 2.*p0 - 5.*p1 + 4.*p2 - p3,
      q3 = 3.*p1 - p0 - 3.*p2 + p3;
  vec3 c = .5*(2.*p1 + (p2 - p0)*f + q2*f*f + q3*f*f*f),
      T = normalize(p2 - p0 + 2.*q2*f + 3.*q3*f*f + 1e-6);
  vec3 B = mix(uWide(i).xyz, uWide(i + 1).xyz, f*f*(3. - 2.*f));
  B = normalize(B - T*dot(B, T) + 1e-6);
  vec3 U = cross(B, T);
  float w = breadth(s), t = uClock, amp = uCloth.z*smoothstep(0., .25, s), u = s*uCloth.y,
      A = u*4.6 - t*8.2 + a*.9 + uCloth.w, A2 = u*8.7 - t*12.4 - a*1.5 + uCloth.w*2.,
      A3 = u*1.7 - t*2.1 + uCloth.w;
  float y = amp*(.05*sin(A) + .02*sin(A2)) + .05*w*(1. - a*a)*sin(A3),
      dyu = amp*(.23*cos(A) + .174*cos(A2)),
      dya = amp*(.045*cos(A) - .03*cos(A2)) - .1*w*a*sin(A3);
  vec3 dU = T + U*dyu, dA = B*w + U*dya, M = normalize(cross(dA, dU));
  g = normalize(dU);
  n = cross(g, M)*n.x + g*n.y + M*n.z;
  p = c + B*(a*w) + U*y + n*uCut.x;
}

//// move
lay(p, n, g);
//// head
vec4 onCloth() {
  float w = breadth(vX.w), a = (vX.z*2. - 1.)*w;
  return vec4(vX.w*uCloth.y, a, w - abs(a), (1. - vX.w)*uCloth.y);
}

//// detail
vec4 q = onCloth();
float gu = grad(q.x), ga = grad(q.y), gb = max(gu, ga);
s.h = q.x;
s.dh = gu;
s.tone = .05;
vec3 A = uInks(0), B = uInks(1), D = uInks(3);
float hem = q.z - .026;
if (hem < 0.) {
  s.lit = mix(A, vec3(1.), .28);
  s.shade = mix(B, A, .35);
}
s.line = .9*stroke(hem, ga, .6);
float b1 = abs(q.w - .34) - .085, b2 = min(abs(q.w - .5) - .022, abs(q.w - .185) - .02),
    k = fill(b1, gu);
paint(s, uInks(4), uInks(5), k);
paint(s, D*1.25, D*.8, fill(b2, gu));
s.line = max(s.line, max(stroke(b1, gu, .7), stroke(b2, gu, .5)));
{
  float d = abs(fract(q.y/.062 + .5) - .5)*.062 + abs(q.w - .34) - .034;
  paint(s, A, B, fill(d, gb)*k);
  s.line = max(s.line, stroke(d, gb, .5)*k);
}
if (q.w > .62 && q.x > .25) {
  vec2 p = vec2((fract(q.x/.42) - .5)*.42 - .05, q.y);
  float d = min(starf(p.yx, 2.5, .05, .42),
      max(max(abs(p.y) - .022*sat(1. + p.x/.17), p.x), -(p.x + .17)));
  paint(s, mix(A, vec3(1.), .72), mix(B, A, .75), fill(d, gb));
  s.line = max(s.line, .8*stroke(d, gb, .55));
}
s.tone += .1*bars(q.y/.0125, .4);
