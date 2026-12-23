// Leaves on the ground, which the wind and feet move.
// PENLESS PLAIN
// Fixed numbers: 3 for each leaf, the rows of its place. A vertex says which
// leaf it belongs to in aX.x and its kind in aX.y.
// Numbers: 0 the first leaf to leave out.
// Shared numbers: 0 uWind, 1 uFoot (32), 33 uWay (32), 65 uShock, 66 uFeet.
//// vertex head
#define aKind aX.y
layout(location = 11) out float vWide;
layout(location = 12) flat out vec3 vKind;
#define uWind SHARED(0).x
#define uFoot(i) SHARED(1 + (i))
#define uWay(i) SHARED(33 + (i))
#define uShock SHARED(65)
#define uFeet SHARED(66).x

vec2 pushed(vec2 r) {
  vec2 sum = vec2(0.), best = vec2(0.);
  float top = 0.;
  vec4 a = vec4(0.), wa = vec4(0.);
  for (int i = 0; i < int(uFeet); i++) {
    vec4 b = uFoot(i), w = uWay(i);
    if (w.w > .5) {
      sum += best;
      best = vec2(0.);
      top = 0.;
      a = b;
      wa = w;
    }
    vec2 ab = b.xy - a.xy, q = r - a.xy;
    float t = clamp(dot(q, ab)/max(dot(ab, ab), 1e-6), 0., 1.), age = mix(a.z, b.z, t),
        l = length(q - ab*t), e = mix(a.w, b.w, t)*(1. - smoothstep(w.z*.12, w.z, l)),
        rest = sat(1. - age/1.7);
    rest *= rest;
    float now_ = e*rest*exp(-age*1.4);
    if (now_ > top) {
      top = now_;
      vec2 d = q - ab*t + mix(wa.xy, w.xy, t)*.42*min(w.z, 1.);
      best = d/max(length(d), .06)*e*rest*exp(-age*1.4)*(cos(age*6.2) + .23*sin(age*6.2));
    }
    a = b;
    wa = w;
  }
  if (uShock.w > 0.) {
    vec2 d = r - uShock.xy;
    float l = max(length(d), .1), t = uShock.z - l/26.;
    sum += d/l*uShock.w*exp(-l*.03)*(t < 0.
        ? smoothstep(-.12, 0., t) : exp(-t*2.4)*cos(t*7.));
  }
  return sum + best;
}

//// move
// PENLESS: without contour lines.
{
  int k_ = int(aX.x + .5)*3;
  M4 = transpose(mat4(FIXED(k_), FIXED(k_ + 1), FIXED(k_ + 2), vec4(0., 0., 0., 1.)));
  vX.x = 0.;
  vX.y = 9.;
}
if (aKind > 1.5) {
  int k = int(aKind);
  float t = p.y, u = p.x, L = length(M4[0].xyz), die = fract(aKind),
      w = k == 2 ? (t < .1 ? .08 : t < .4 ? .46 : t < .6 ? .3 : t < .8 ? .31 : .15) : k == 3
      ? .3*sqrt(t)*(1. - t*t*t)*1.45 + .02 : k == 4
      ? .085*(.45 + 1.1*t)*(1. - pow(t, 4.)) + .003 : .34*sqrt(t)*(1. - pow(t, 5.)) + .03,
      bow = k == 4 ? .62 : k == 2 ? .16 : .22;
  vec2 root = (M4[3]).xz;
  float sway = (.03*sin(uWind*1.916372 + root.x*.7 + die*9.)
      + .012*sin(uWind*5.434955 + die*40.))*t;
  vKind = vec3(die, float(k), root.y > 0. ? 1. : 0.);
  vWide = w*L;
  p = vec3(u*w + sway, abs(u)*w*.34 - bow*t*t + sway, t*(1. - .18*bow*t));
  n = normalize(vec3(0., 1., 2.*bow*t));
  g = vec3(1., 0., 0.);
} else {
  vec2 r = M4[3].xz;
  float H = M4[3].y, t = p.y, u = p.x;
  mat3 B = mat3(M4);
  vec2 d = B[2].xz;
  vec4 o = h4(vec2(floor(aKind*6e4), 3.));
  bool ear = o.w > .925;
  float gust = sin(dot(r, vec2(.62, .38)) - uWind*1.69646)
      + .5*sin(dot(r, vec2(-.4, 1.1)) - uWind*2.607522 + 1.),
      lean = ear ? .14 : mix(.12, .74, o.x), W = ear ? .078 : mix(.08, .124, o.y);
  vec2 b = d*(lean + sin(uWind*5.309292 + o.z*43. + r.x*3.)*.045)
      + vec2(.8, .45)*(.12 + .12*gust) + pushed(r)*1.7;
  float k = length(b);
  b *= 1.05/sqrt(1. + k*k*.46);
  float bb = min(dot(b, b), 1.62), q = t*t*(.55 + .45*t);
  vec3 P = vec3(b.x*H*q, H*t*(1. - .4*bb*t*t), b.y*H*q),
      T = normalize(vec3(b.x*H*(1.1*t + 1.35*t*t),
      H*(1. - 1.2*bb*t*t) + .03, b.y*H*(1.1*t + 1.35*t*t))), S = vec3(d.y, 0., -d.x);
  S = normalize(S - T*dot(S, T));
  float w = W*(ear ? mix(.2, 1.15, smoothstep(.6, .72, t))*sqrt(
      max(1. - pow(max(t - .72, 0.)/.28, 2.), 0.)) : (.44 + 1.02*t)*(1. - pow(t, 3.4)))
      + .002;
  vec3 F = cross(T, S);
  if (F.y < 0.) F = -F;
  vWide = w;
  vKind = vec3(sat((.5 + .5*sin(r.x*1.1 + 2.*sin(r.y*.9)))*.72 + o.z*.32),
      ear ? 1. : 0., r.y > 0. ? 1. : 0.);
  p = transpose(B)*(P + S*u*w) - vec3(0., H, 0.);
  n = transpose(B)*F;
  g = transpose(B)*S;
}
if (aX.x + .5 > NUMBER(0).x) p = vec3(0.);
//// head
layout(location = 11) in float vWide;
layout(location = 12) flat in vec3 vKind;
//// detail
{
  float u = vX.z, t = vX.w, side = sign(u), w = vWide, k = vKind.x;
  vec3 S = normalize(vG), F = normalize(vN);
  if (F.y < 0.) F = -F;
  bool warm = vKind.z > .5, dark = dot(S*side, uSun.xyz) < 0.;
  s.P = vP + uSun.xyz*.55*smoothstep(.15, .7, t);
  s.N = normalize(mix(F + S*side*.55, vec3(0., 1., 0.), .74));
  s.soft = .35;
  s.spec = vec3(1., .98, .86);
  s.shine = 0.;
  if (warm) {
    if (k < .36) {
      s.lit = vec3(.6471, .6667, .2745);
      s.shade = vec3(.2471, .3804, .3255);
    } else if (k < .7) {
      s.lit = vec3(.7608, .7255, .3137);
      s.shade = vec3(.3373, .4235, .3137);
    } else {
      s.lit = vec3(.8627, .7804, .4);
      s.shade = vec3(.4902, .4549, .298);
    }
  } else if (k < .36) {
    s.lit = vec3(.4353, .651, .5608);
    s.shade = vec3(.1569, .3373, .3725);
  } else if (k < .7) {
    s.lit = vec3(.549, .7412, .651);
    s.shade = vec3(.2078, .4, .4314);
  } else {
    s.lit = vec3(.698, .8275, .7608);
    s.shade = vec3(.3059, .4863, .5333);
  }
  if (dark) {
    s.lit *= vec3(.83, .87, .84);
    s.shade *= vec3(.86, .86, .92);
  }
  if (vKind.y > 1.5) {
    int K = int(vKind.y + .5);
    s.P = vP + uSun.xyz*.1 + vec3(0., .03, 0.);
    s.N = normalize(mix(F + S*side*.75, vec3(0., 1., 0.), K == 2 ? .35 : .55));
    bool one = k < .5;
    if (K == 2) {
      s.lit = warm ? (one ? vec3(.6039, .6118, .2431)
          : k < .82 ? vec3(.702, .6627, .2706) : vec3(.7529, .5412, .2353))
          : (one ? vec3(.4157, .6392, .5725) : vec3(.5529, .7412, .6824));
      s.shade = warm ? (one ? vec3(.2196, .3373, .2902)
          : k < .82 ? vec3(.298, .3922, .2902) : vec3(.4196, .2471, .298))
          : (one ? vec3(.1451, .3333, .3765) : vec3(.2, .4, .4353));
    } else if (K == 3) {
      s.lit = warm ? (one ? vec3(.6078, .651, .2627) : vec3(.7176, .698, .298))
          : (one ? vec3(.4549, .6627, .5804) : vec3(.5647, .749, .6745));
      s.shade = warm ? (one ? vec3(.2314, .3569, .2941) : vec3(.302, .4118, .298))
          : (one ? vec3(.1608, .3451, .3804) : vec3(.2157, .4118, .4392));
    } else if (K == 4) {
      s.lit = warm ? vec3(.7882, .7098, .3216) : vec3(.6627, .8157, .7765);
      s.shade = warm ? vec3(.4196, .3922, .2824) : vec3(.2745, .4706, .5412);
    } else {
      bool star = K == 6;
      s.lit = warm ? (star ? vec3(.9294, .7216, .2706) : vec3(.9804, .9255, .7961))
          : (star ? vec3(.8745, .8863, .9647) : vec3(.7333, .6588, .9373));
      s.shade = warm ? (star ? vec3(.6588, .3843, .2471) : vec3(.6706, .5529, .7608))
          : (star ? vec3(.5255, .5608, .7882) : vec3(.4235, .3216, .7137));
      if (t < .3) {
        s.lit = warm ? (star ? vec3(.5412, .3098, .2118) : vec3(.8784, .6275, .2353))
            : vec3(.9412, .8235, .4784);
        s.shade = s.lit*.6;
      }
    }
    if (dark) {
      s.lit *= vec3(.86, .89, .87);
      s.shade *= vec3(.88, .88, .93);
    }
  } else if (vKind.y > .5) {
    if (t > .64) {
      s.lit = warm ? vec3(.9137, .6941, .3216) : vec3(.7882, .7255, .9176);
      s.shade = warm ? vec3(.5412, .2902, .2353) : vec3(.3725, .3098, .6275);
      if (dark) s.lit *= .84;
      float b = t*21. + abs(u)*1.4;
      s.line = bars(b, .24)*.8;
    } else {
      s.lit = warm ? vec3(.7765, .7373, .4078) : vec3(.6392, .7686, .7216);
    }
  }
  float e = (1. - abs(u))*w, g = max(s.px*1.1, 1e-5),
      low = vKind.y > 1.5 ? .35*(1. - smoothstep(0., .4, t)) : 1. - smoothstep(0., .55, t),
      thin = clamp(w/g*.12, .15, 1.);
  s.h = abs(u)*w*1.2 + t*1.3;
  s.dh = s.px*1.2;
  s.tone = low*.42 + (dark ? .02 : 0.);
  s.dark = low*.25 - .1;
  s.line = max(s.line, stroke(e, g, (dark ? .85 : .45)*thin));
  s.line = max(s.line, stroke(u*w, g, .38)*.6*step(3.5*g, w));
}
