// The owls on the lamps.
// CHEAP PENLESS PLAIN
// Numbers: 0 aRow.
//// vertex head
#define aRow NUMBER(0)
layout(location = 11) flat out vec2 vOwl;
//// move
// For CHEAP shapes.
// PENLESS: without contour lines.
{
  vec4 w_ = aRow;
  M4[0].w = w_.x;
  M4[1].w = w_.y;
  M4[2].w = w_.z;
  M4[3].w = w_.w;
}
{
  float open = min(M4[0].w/.49, 1.), A = M4[1].w, B = M4[2].w,
      look = (fract(M4[3].w) - .5)*TAU*1.02;
  int part = int(aM.x + .5);
  vOwl = vec2(floor(M4[3].w), open);
  float sit = 1. - open, c = cos(sit*.98), s_ = sin(sit*.98);
  mat3 up = mat3(1., 0., 0., 0., c, -s_, 0., s_, c);
  vec3 O = vec3(0., .27, -.04);
  if (part == 4) {
    float s = aM.y > 5.5 ? 1. : -1., u = aX.z, v = aX.w, a = u*.72, r1 = min(a, .3),
        r2 = max(a - .3, 0.), tip = (B - A)*.5;
    vec3 fly = vec3(s*(.12 + r1*cos(A) + r2*cos(B)),
        .4 + r1*sin(A) + r2*sin(B) - v*.1*sin(A)*u, p.z),
        rest = vec3(s*(.195 + .035*sin(PI*min(v*1.3, 1.)) - .09*u*u),
        .4 - .23*v - .05*u, .16 - .5*u);
    p = mix(rest, fly, smoothstep(0., 1., open));
    float w = mix(A, B, smoothstep(.2, .6, a));
    n = normalize(mix(vec3(s, .35, 0.), vec3(-s*sin(w), cos(w), 0.), open));
  }
  if (part == 3) p.x *= .55 + .45*open;
  if (part == 1 || part == 2) {
    float cl = cos(look), sl = sin(look);
    vec3 H = vec3(0., .36, .27), q = p - H;
    q = vec3(cl*q.x + sl*q.z, q.y, -sl*q.x + cl*q.z);
    p = q + up*(H - O) + O + sit*vec3(0., -.03, .05);
    n = vec3(cl*n.x + sl*n.z, n.y, -sl*n.x + cl*n.z);
    g = vec3(cl*g.x + sl*g.z, g.y, -sl*g.x + cl*g.z);
  } else {
    p = up*(p - O) + O;
    n = up*n;
    g = up*g;
  }
}
//// head
layout(location = 11) flat in vec2 vOwl;
//// detail
{
  float g = grad(vQ.x) + grad(vQ.y) + grad(vQ.z), u = vX.z, v = vX.w;
  vec4 o = h4(vec2(vOwl.x, 5.));
  vec3 A = mix(uInks(0), vec3(.6039, .4784, .4471), step(.62, o.x)),
      B = mix(uInks(1), vec3(.3412, .2078, .3451), step(.62, o.x));
  s.soft = .3;
  s.shine = 0.;
  if (m != 2) {
    s.lit = A;
    s.shade = B;
  }
  if (m == 0) {
    float d = max(vQ.y - .3 + .02*sin(vQ.z*40.), -.24 - vQ.z), k = fill(d, g*.7);
    s.lit = mix(s.lit, vec3(.8667, .8157, .7843), k);
    s.shade = mix(s.shade, vec3(.5529, .4902, .6784), k);
    if (d < 0.) s.line = max(s.line, .6*fill(ticks(vQ.xz*vec2(1.6, 1.) + .4, .085, .6), g));
    s.tone = -.08;
  } else if (m == 1) {
    vec2 e = vec2(vQ.x, vQ.y - .36);
    if (vQ.z > .27) {
      float d = length(vec2(abs(e.x) - .072, e.y - .005)) - .098, k = fill(d, g*.6);
      s.lit = mix(s.lit, vec3(.9255, .8784, .8314), k);
      s.shade = mix(s.shade, vec3(.6471, .5843, .7765), k);
      s.line = max(s.line*(1. - k), .8*stroke(d, g*.6, .9));
      vec2 y = vec2(abs(e.x) - .078, e.y - .018);
      float eye = length(y) - .046, i = fill(eye, g*.6);
      if (gNight) {
        s.lit = mix(s.lit, vec3(1., .7882, .3686), i);
        s.glow = i;
        s.line = max(s.line*(1. - i), max(fill(length(y) - .021, g*.6),
            .9*stroke(eye, g*.6, 1.)));
      } else
        s.line = max(s.line*(1. - i), i*(1. - fill(length(y - vec2(-.014, .016)) - .014,
            g*.6)));
    }
  } else if (m >= 3) {
    bool tail = m == 3;
    float n = tail ? 4. : 7., q = tail ? (u*.5 + .5)*n : u*n, f = fract(q) - .5,
        edge = tail ? .98 - .22*f*f*4. - .1*abs(u)
        : (.93 - .34*u*u)*(1. - .26*f*f*4.*(.5 + u)), d = v - edge;
    float G = max(grad(v), grad(u)*.4), side_ = tail ? 1. : .985 - .3*(v - .3)*(v - .3) - u;
    if (d > G*.5 || side_ < 0.) discard;
    s.N = normalize(vec3(0., gl_FrontFacing ? 1. : -1., 0.) + .001*s.N);
    float pale = fill(abs(v - edge + .3) - .055, G);
    s.lit = mix(s.lit, vec3(.7961, .7255, .7686), pale*.8);
    s.shade = mix(s.shade, vec3(.4902, .4196, .6353), pale*.8);
    s.line = max(s.line*.3, max(.9*stroke(d + G, G, 1.2),
        v > .38 ? .6*pen(abs(f) - .47, .7) : 0.));
    s.line = max(s.line, .9*stroke(side_ - grad(u), grad(u), 1.));
    if (v < grad(v)*1.6) s.line = 1.;
  }
  if (m < 2) {
    float c = max(dot(normalize(vN), normalize(uCam.xyz - vP)), 0.);
    c *= c;
    s.line = max(s.line, .85*fill(c/grad(c) - .7*uView.w, 1.));
  }
  if (gNight) s.lift = .25 + .3*vOwl.y;
}
