// Grass and small life that bends in the wind and shies from feet.
// PLAIN
// Shared numbers: 0 uBlow (4), 4 uShy (6), 10 uAir, 11 uNight.
//// vertex head
#define uBlow(i) SHARED(0 + (i))
#define uShy(i) SHARED(4 + (i))
#define uAir SHARED(10).x
#define uNight SHARED(11).x
#define vWhich vExtra

const float W0 = .031416;

vec3 shy(vec3 P) {
  vec3 o = vec3(0.);
  for (int i = 0; i < 6; i++) {
    vec4 h = uShy(i);
    if (h.z < .001) continue;
    vec2 d = P.xz - h.xy;
    float l = length(d), k = h.z*(1. - smoothstep(.3, 3.2, l));
    o += vec3(d.x, 0., d.y)/(l + .25)*k*2.1 + vec3(0., k*1.1, 0.);
  }
  return o;
}

vec4 flutter(float a, vec3 home, vec4 o) {
  vec4 n = floor(vec4(9., 23., 11., 29.) + o*vec4(7., 13., 6., 11.));
  vec2 q = 1.75*vec2(sin(a*n.x + o.y*TAU), cos(a*n.z + o.x*TAU))
      + .62*vec2(sin(a*n.y + o.z*TAU), cos(a*n.w + o.w*TAU));
  float sit = smoothstep(.5, .92, sin(a*floor(8. + o.w*5.) + o.y*9.));
  vec3 P = home + vec3(q.x, .85 + .35*sin(a*n.y + o.x*5.), q.y);
  vec3 s = shy(P);
  sit *= 1. - sat(length(s)*1.6);
  return vec4(mix(P, home + vec3(0., .11, 0.), sit) + s, sit);
}

//// move
{
  int kind = int(mod(place()[3].y, 10.) + .5), v = int(place()[3].y*.1 + .01);
  vec3 home = vec3(place()[3].x, 0., place()[3].z), P = home;
  int is = int(floor(p.z*.1 + .5));
  bool body = p.x > 2.5;
  vec3 q = p - vec3(body ? 5. : 0., 0., float(is)*10.);
  float side_ = sign(q.x);
  vec4 o = h4(floor(home.xz*64. + .5));
  vWhich = vec4(o.xy, home.z > 0. ? 1. : 0., float(kind));
  vec3 rx = normalize(cross(uLook.xyz, vec3(0., 1., 0.))), ry = cross(rx, uLook.xyz);
  float a = uAir*W0;
  mat3 B = mat3(place());
  bool off = is != kind || (kind != 0 && dot(
      vec3(viewMatrix[0].z, viewMatrix[1].z, viewMatrix[2].z), uLook.xyz) > -.9999);
  if (off) q = vec3(0.);
  else if (kind == 0) {
    vec4 A = flutter(a, home, o), Z = flutter(a + .05*W0, home, o);
    vec2 way = Z.xz - A.xz + vec2(sin(o.z*TAU), cos(o.z*TAU))*.004;
    way = normalize(way);
    float ph = a*1700. + o.x*TAU, sit = A.w,
        open_ = mix(.1 + .62*(1. + sin(ph)), .75 + .55*sin(a*62. + o.y*TAU), sit),
        c = cos(open_), s_ = sin(open_), S = (.78
        + .26*o.z)*(1. - smoothstep(.05, .55, uNight));
    if (!body) {
      q.y = abs(q.x)*s_;
      n = vec3(-side_*s_, c, 0.);
      q.x *= c;
    }
    q.y += .05*cos(ph)*(1. - sit);
    vec3 z = vec3(way.x, 0., way.y), x = vec3(way.y, 0., -way.x);
    P = A.xyz + (x*q.x + vec3(0., 1., 0.)*q.y + z*q.z)*S;
    n = x*n.x + vec3(0., n.y, 0.) + z*n.z;
    q = vec3(0.);
  }
  else if (kind == 1) {
    vec4 n4 = floor(vec4(5., 13., 6., 17.) + o*vec4(5., 9., 5., 8.));
    float beat = .5 + .5*sin(a*floor(48. + o.w*34.) + o.x*TAU),
        on = smoothstep(.45, 1., uNight)*(.22 + .78*beat*beat*beat);
    P += vec3(1.9*sin(a*n4.x + o.y*TAU) + .7*sin(a*n4.y + o.z*TAU),
        .95 + .5*sin(a*n4.w + o.w*TAU), 1.9*cos(a*n4.z + o.x*TAU)
        + .7*cos(a*n4.y + o.w*TAU)) + (rx*q.x + ry*q.y)*on;
    n = -uLook.xyz;
    q = vec3(0.);
  }
  else {
    float blow = uBlow(v).x, kick = 3.4*(1. - exp(-blow*6.))*exp(-blow*.75);
    vec3 d = B[2], x = B[0];
    float px = dot(home - uCam.xyz, uLook.xyz)/uView.z,
        near_ = 1. - smoothstep(34., 46., uView.y*px);
    if (kind == 2) {
      float k = fract(uAir*floor(22. + o.x*9.)/200. + o.y), w = o.z*TAU + k*7.,
          R = .95*sqrt(o.w)*(1. - k*.45), lean = .5*sin(a*floor(60. + o.x*30.) + o.w*9.),
          S = smoothstep(0., .1, k)*(1. - smoothstep(.8, 1., k))*(.85 + .5*o.w)*near_;
      P += x*sin(w)*R + d*(cos(w)*R + .7*k + 5.2*k*k + kick*.5)
          + vec3(0., .15 + 4.3*k*(1.35 - .35*k) + kick*(.5 + .8*o.x), 0.)
          + (rx*(q.x*cos(lean) - q.y*sin(lean)) + ry*(q.x*sin(lean) + q.y*cos(lean)))*S;
      n = vec3(0., 1., 0.);
    } else {
      float k = fract(uAir*floor(62. + o.x*22.)/200. + o.y), lift_ = kick*.8,
          lo = max(k*4.6 - 1.7 + lift_, .06), hi =
          max(min(k*4.6, 2. + .85*o.z) + lift_, lo), up_ = mix(lo, hi, q.y),
          w = up_*3.1 + o.z*TAU, r = .95*sqrt(o.w);
      vec3 c = x*(sin(o.x*TAU)*r + .16*sin(w))
          + d*(cos(o.x*TAU)*r + .16*cos(w*.8) + .1*up_*up_) + vec3(0., up_, 0.),
          T = x*.5*cos(w) - d*(.4*sin(w*.8) - .2*up_) + vec3(0., 1., 0.),
          S = normalize(cross(T, uLook.xyz));
      P += c + S*q.x*max(.017, .7*px)*sqrt(max(sin(PI*q.y), 0.))*sat(
          (hi - lo)*2.)*smoothstep(0., .04, k)*(1. - smoothstep(.96, 1., k))*near_;
      n = -uLook.xyz;
    }
    q = vec3(0.);
  }
  p = transpose(B)*(P - home) - vec3(0., place()[3].y, 0.);
  if (off) p = vec3(0.);
  n = transpose(B)*n;
}
//// head
#define vWhich vExtra

float ln(float d, float w, float g) {
  return min(fill(abs(d) - w, g), 2.*w/g);
}

//// detail
{
  int kind = int(vWhich.w + .5);
  bool warm = vWhich.z > .5;
  if (m == 0) {
    float k = vWhich.x, v = vX.w, g = max(grad(v), 1e-3);
    if (warm) {
      s.lit = k < .45 ? vec3(.9216, .7059, .251) : k < .75 ? vec3(.9843, .9333, .7961)
          : vec3(.851, .7882, .3922);
      s.shade = k < .45 ? vec3(.6588, .3843, .2471) : k < .75 ? vec3(.6627, .5333, .7412)
          : vec3(.4902, .4157, .2902);
    } else {
      s.lit = k < .45 ? vec3(.7176, .6353, .9333) : k < .75 ? vec3(.8745, .8902, .9569)
          : vec3(.5451, .5098, .8627);
      s.shade = k < .45 ? vec3(.4157, .3098, .7059) : k < .75 ? vec3(.5216, .5647, .7843)
          : vec3(.298, .2471, .6196);
    }
    s.line = max(s.line, max(fill(.84 - v, g), ln(v - .6, .035, g))*sat(1.6 - s.px*70.));
    s.soft = .5;
    s.P += uSun.xyz*.4;
  } else if (kind == 1 || kind == 3) s.glow = 1.;
  else if (kind == 2) s.P += uSun.xyz*2.;
  s.lift = max(s.lift, .5);
}
