// The gongs beside the paving, and how they swing.
// PLAIN
// Numbers: 0 uRing.
//// vertex head
#define uRing NUMBER(0)
//// move
{
  vec4 k = uRing;
  float up = smoothstep(.36, .6, p.y);
  if (k.w > .001 && up > 0.) {
    float r = length(p.xz), a = atan(p.x, p.z), w = k.w*exp(-k.z*1.35);
    p.y += up*r*r*.03*w*sin(k.z*46.)*cos(a*4.);
    p.xz *= 1. + up*.012*w*sin(k.z*46.)*cos(a*4.);
    float t = up*.17*w*sin(k.z*7.6), c = cos(t), s_ = sin(t);
    vec3 ax = vec3(k.y, 0., -k.x), q = p - vec3(0., .38, 0.);
    p = q*c + cross(ax, q)*s_ + ax*dot(ax, q)*(1. - c) + vec3(0., .38, 0.);
    n = n*c + cross(ax, n)*s_ + ax*dot(ax, n)*(1. - c);
  }
}
//// head
#define uRing NUMBER(0)

float ln(float d, float w, float g) {
  return min(fill(abs(d) - w, g), 2.*w/g);
}

vec2 beaten(vec2 p) {
  vec2 i = floor(p), k = p - i;
  float A = 9., B = 9., id = 0.;
  for (int y = -1; y <= 1; y++)
    for (int x = -1; x <= 1; x++) {
      vec2 c = vec2(x, y), o = vec2(mod(i.x + c.x, 26.), i.y + c.y),
          w = c + .5 + (h2(o) - .5)*.76 - k;
      float e = dot(w, w);
      if (e < A) {
        B = A;
        A = e;
        id = h1(o + 9.);
      } else B = min(B, e);
    }
  return vec2(id, (sqrt(B) - sqrt(A))*.5);
}

//// detail
{
  float r = length(vQ.xz), a = atan(vQ.x, vQ.z), g = grad(r);
  vec4 k = uRing;
  bool warm = vP.z > 0.;
  s.soft = .4;
  if (m == 0) {
    s.lit = warm ? vec3(.8235, .6941, .5373) : vec3(.5765, .6431, .7765);
    s.shade = warm ? vec3(.5176, .3765, .6039) : vec3(.2902, .3333, .5961);
    s.line = max(s.line, bars(a/TAU*9., .035));
  } else if (m == 3 || (m == 1 && vQ.y > 1.335)) {
    metal(s, 1.);
    s.lift = .4;
  } else {
    bool face = m == 2;
    vec2 c = beaten(face ? vQ.xz*7.2 + 40. : vec2(a/TAU*26., vQ.y*4.6 + 9.));
    float gc = face ? g*7.2 : grad(vQ.y)*4.6;
    if (!face || r > .635) {
      s.lit *= c.x < .34 ? .84 : c.x < .72 ? 1. : 1.14;
      s.shade *= c.x < .5 ? .86 : 1.12;
      s.line = max(s.line, .5*fill(c.y - .035, gc));
      if (c.x > .86) s.shine = max(s.shine, .75*fill(.17 - c.y, gc));
    } else {
      vec3 T = vec3(cos(a), 0., -sin(a)), H = normalize(s.L + s.V);
      float q = abs(dot(T, H)), gq = max(grad(q), 1e-3);
      s.lit = mix(s.lit, vec3(.9412, .7804, .3882), fill(q - .2, gq));
      s.shine = max(s.shine*.3, fill(q - .07, gq)*.95);
      s.line = max(s.line, .6*max(max(ln(r - .44, .006, g), ln(r - .5, .006, g)),
          ln(r - .56, .006, g)));
    }
    if (face) s.line = max(s.line, max(ln(r - .635, .014, g), ln(r - .855, .012, g)));
    s.lift = .25;
  }
  if (gNight && (m == 1 || m == 2)) {
    s.h = dot(vQ.xz, vec2(.8, .6));
    s.dh = grad(s.h);
  }
  if (gNight && m > 0) {
    float up_ = -sign(uLook.z), far = smoothstep(-.4, .4, gEdge);
    vec2 w = vQ.xz/max(r, 1e-3);
    if (m < 3 && vQ.y < 1.335) s.dark += .45*far;
    if (m == 1 && vQ.y > 1.335)
      s.glow = max(s.glow, far*.62*ln(r - .945,
          .017, g)*max(smoothstep(.45, .8, -dot(w, vec2(.7, .72)*up_)),
          .55*smoothstep(.8, .95, dot(w, vec2(.7, .72)*up_))));
    if (m == 3)
      s.glow = max(s.glow, far*.62*cut(.965 - dot(s.N,
          normalize(vec3(-.3*up_, .86, -.36*up_)))));
    if (s.glow > 0.) s.lit = vec3(.9529, .749, .3333);
  }
  float loud_ = k.w*exp(-k.z*1.5);
  if (m > 0 && loud_ > .01) {
    float way = m == 1 && vQ.y < 1.335 ? 1. + (1.33 - vQ.y) : r, x = (way - k.z*3.2)*3.2,
        wave = bars(x, .34)*step(way, k.z*3.2)*sat(loud_*1.6);
    s.lit = mix(s.lit, vec3(1., .9529, .7686), wave*.9);
    s.shade = mix(s.shade, vec3(.949, .7333, .2275), wave*.7);
    s.glow = max(s.glow, exp(-k.z*7.)*min(k.w, 1.));
    if (s.glow > 0.) s.lit = mix(s.lit, vec3(1., .9529, .7686), s.glow);
  }
}
