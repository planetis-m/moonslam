// The sky, the hills and the clouds under the floating arena, behind everything.
#include "light.glsl"
#include "ink.glsl"
#include "tones.glsl"
layout(location = 0) in vec3 vR;
layout(location = 0) out vec4 oCol;

UNIFORMS(1) Paint {
  vec4 uWet;
};

const float RIM = 124.;
const vec3 RING[5] = vec3[5](vec3(118., 5., 22.),
    vec3(168., 20., 25.), vec3(245., 62., 32.), vec3(370., 118., 46.),
    vec3(580., 205., 70.));
const vec2 LOBES[5] = vec2[5](vec2(34., 21.8063),
    vec2(42., 25.1327), vec2(48., 32.0704), vec2(51., 45.5839), vec2(52., 70.0817));

float gE, gC, gU, gR, gF = 1.;
vec2 gN, gM, gId;

void lay(float d, vec2 w, vec2 id) {
  if (d < 0.) {
    gE = d;
    gN = w;
    gId = id;
    gC = 1e3;
  } else if (d < gC) {
    gC = d;
    gM = w;
  }
  gU = min(gU, d);
}

void lift() {
  gE = 1e3;
  gC = 1e3;
  gU = 1e3;
  gN = gM = vec2(0., 1.);
  gId = vec2(0.);
}

float bank(vec2 id, float seed) {
  return vn(id*.29 + seed)*.8 + .2*vn(id*.71 + seed + 40.);
}

float lobe(vec2 w, float R, vec4 o) {
  float r = length(w), n = 6. + floor(o.w*5.),
      a = (fract(atan(w.y, w.x)/TAU*n + o.x*5.) - .5)*TAU/n;
  return min(r - .9*R, length(vec2(cos(a)*r - .8*R, sin(a)*r)) - .9*R*sin(PI/n));
}

void heap(vec2 p, vec2 drift, float cell, float low, float seed) {
  lift();
  vec2 q = (p + drift)/cell, i = floor(q), f = q - i;
  for (int y = -1; y <= 1; y++)
    for (int x = -1; x <= 1; x++) {
      vec2 g = vec2(float(x), float(y)), id = i + g;
      vec4 o = h4(id + seed);
      vec2 w = f - g - .5 - (o.xy - .5)*.6;
      float r = length(p - w*cell), out_ = sat((RIM - cell*.55 - r)/9.),
          up = bank(id, seed) - low + .35*smoothstep(62., 98., r);
      if (up < 0. || out_ <= 0.) continue;
      lay(lobe(w, (.36 + .46*o.z)*min(1., .45 + up*5.)*out_, o)*cell, w, id);
    }
}

float whole(vec2 p, float cell, float low, float seed) {
  vec2 q = p/cell, i = floor(q), f = q - i;
  float d = 1e3;
  for (int y = -1; y <= 1; y++)
    for (int x = -1; x <= 1; x++) {
      vec2 g = vec2(float(x), float(y)), id = i + g;
      float up = bank(id, seed) - low;
      if (up < 0.) continue;
      vec4 o = h4(id + seed);
      d = min(d, lobe(f - g - .5 - (o.xy - .5)*.6,
          (.36 + .46*o.z)*min(1., .45 + up*5.), o)*cell);
    }
  return d;
}

vec2 tower(float t, float seed) {
  vec3 k = vec3(3., 5., 11.), a = k*t + seed*vec3(1.7, 2.9, 4.3), w = vec3(1., .85, .45);
  float m = dot(sin(a), w), dm = dot(cos(a), w*k), s = sat((m - .05)/1.7);
  return vec2(s*s*(3. - 2.*s), 6.*s*(1. - s)*dm/1.7);
}

void ridge(vec2 p, float n, float cell, float tall, float seed, float flat_) {
  lift();
  float dy = cell*.66/flat_, r0 = floor(p.y/dy);
  for (int j = 2; j >= -2; j--) {
    float row = r0 + float(j);
    if (row < -9.) continue;
    float odd = mod(row, 2.)*.5, i = floor(p.x/cell - odd);
    for (int m = -1; m <= 1; m++) {
      float col = i + float(m), id = mod(col, n) + odd,
          over = tower((id + .5)/n*TAU, seed).x*tall - row*dy;
      if (row > 0. && over < dy*.4) continue;
      vec4 o = h4(vec2(id*2., row*7. + seed));
      vec2 w = (p - vec2((col + odd + .5 + (o.x - .5)*(row > 0. ? .3 : .5))*cell,
          (row + (o.y - .5)*.6)*dy))*vec2(1., flat_);
      if (w.y < 0.) w.y *= .56;
      float l = lobe(w, cell*(.5 + .42*o.z*o.z)*(row > 0.
          ? .62 + .38*sat(over/(dy*2.5)) : 1.), o);
      vec2 N = normalize(w + 1e-5);
      float k = mix(1., flat_, abs(N.y)), e = l + .02*cell,
          d = l/mix(1., k, smoothstep(-.42, -.12, l/cell));
      if (d < 0.)
        gF = (e/mix(1., k, smoothstep(-.42, -.12, e/cell))
            - d)/(.02*cell)*length(vec2(N.x, N.y*(N.y < 0. ? .56 : 1.)*flat_));
      lay(d, w, vec2(id, row));
    }
  }
  if (gE > 0. && p.y < -8.*dy) {
    gE = p.y - 99.;
    gU = -99.;
    gN = vec2(0., 1.);
  }
}

vec3 paper(mat3 c, float ge, float gc, vec2 L, float deep, float k, float T) {
  float away = -dot(gN, L), own = smoothstep(-deep*1.2,
      -deep*.05, gE)*sat(away*1.4 - .15)*smoothstep(.04, .2, gR),
      front = smoothstep(deep*1.1, 0., gC)*sat(.55 + .45*dot(gM, L)), a = max(own, front);
  vec3 col = mix(c[0], c[1], engrave(gE, ge, max(a*.92, k) + .3*a*k, T));
  col = mix(col, c[2], clamp(1.6 - abs(gE/ge + 2.8),
      0., 1.)*smoothstep(-.15, .4, -away)*step(3., gC/gc));
  vec3 line = gNight ? c[2] : c[1]*.78;
  return mix(col, line, max(stroke(gE, ge, 1.)*step(gE, 0.),
      stroke(gC, gc, 1.))*(gNight ? .85 : .9));
}

void main() {
  vec3 d = normalize(vR), P0 = uCam.xyz;
  float T = uPrint.x*1.15, ahead = max(dot(d, uLook.xyz), .2), ang = ahead*ahead/uView.z;
  float el = asin(clamp(d.y, -1., 1.)), up_ = smoothstep(0., .16, el);
  {
    float t = d.y < -1e-3 ? -P0.y/d.y : 1e4;
    vec2 q = P0.xz + d.xz*min(t, 90./max(length(d.xz), 1e-3));
    float r = length(q);
    q *= min(1., 60./max(r, 1e-3));
    if (uSweep.w > .5)
      q += uSweep.xy*up_*(el*26. + (zig(el*8.) - .5)*8.
          + (zig(el*29. + 4.) - .5)*2.6 + (zig(el*96. + 9.) - .5)*.9);
    whichPrint(vec3(q, 0.).xzy);
  }
  float az = atan(d.x, -d.z), side = -sign(uSun.x);
  vec2 side_ = vec2(side);
  vec3 col;
  float open = 1.;
  vec3 sum = vec3(0.);
#define LAY(c, a) { float a_ = (a); sum += open*a_*(c); open *= 1. - a_; }
  vec3 haze = gNight ? vec3(.2627, .2157, .6039) : vec3(1., .8745, .651);
  if (d.y < -.03) {
    vec2 L = normalize(uSun.xz)*side_, fw = normalize(d.xz + 1e-5)*side_,
        sd = vec2(-fw.y, fw.x);
    float slope = length(uSun.xz)/uSun.y;
    for (int l = 0; l < 3 && open > .01; l++) {
      float y = l == 0 ? (-17.) : l == 1 ? (-33.) : (-58.), t = (y - P0.y)/d.y;
      if (t <= 0.) continue;
      vec2 p = P0.xz + d.xz*t;
      if (length(p) > RIM) continue;
      p *= side_;
      float k = float(l), cell = 15. + 6.*k, v = uClock*(.55 - .15*k), px = t/uView.z,
          low = l == 0 ? .5 : l == 1 ? .42 : .34, seed = 7. + 31.*k;
      heap(p, vec2(v, v*.22), cell, low, seed);
      if (gU > px*6.) continue;
      gR = length(gN);
      gN = normalize(gN + 1e-5);
      gM = normalize(gM + 1e-5);
      float flat_ = 1./max(-d.y, .06), ge = px*length(vec2(dot(gN, sd), dot(gN, fw)*flat_)),
          gc = px*length(vec2(dot(gM, sd), dot(gM, fw)*flat_));
      mat3 c = gNight ? (l == 0 ? mat3(vec3(.2471, .2118, .5647),
          vec3(.1137, .0902, .3333), vec3(.5922, .549, .902)) : l == 1
          ? mat3(vec3(.1569, .1294, .4118), vec3(.0824, .0627, .251),
          vec3(.3412, .298, .6902)) : mat3(vec3(.102, .0784, .298),
          vec3(.0549, .0392, .1882), vec3(.2196, .1843, .4941)))
          : (l == 0 ? mat3(vec3(.9137, .749, .6353),
          vec3(.6706, .502, .698), vec3(1., .9255, .8157)) : l == 1
          ? mat3(vec3(.7255, .5608, .7216), vec3(.5098, .3961, .6667),
          vec3(.8627, .7216, .8118)) : mat3(vec3(.5412, .4392, .6902),
          vec3(.3725, .2941, .5922), vec3(.6706, .5843, .7961)));
      float dark = sat(.12 + (bank(gId + L*1.6, seed) - bank(gId, seed))*2.6);
      {
        vec2 h = abs(p + L*(6. - y)*slope*(1. - .25*k));
        float sh = fill(max(max(h.x - 65., h.y - 41.), (h.x + h.y)*.7071 - 61.), px*flat_);
        c[0] = mix(c[0], mix(c[0], c[1], .8), sh);
        c[1] = mix(c[1], c[1]*.86, sh);
        c[2] = mix(c[2], c[0], sh*.75);
      }
      if (l > 0) {
        float k0 = k - 1., v0 = uClock*(.55 - .15*k0),
            h = whole(p + L*(l == 1 ? 16. : 25.)*slope*.5 + vec2(v0, v0*.22),
            15. + 6.*k0, l == 1 ? .5 : .42, 7. + 31.*k0), sh = fill(h, px*flat_);
        c[0] = mix(c[0], mix(c[0], c[1], .7), sh);
        c[2] = mix(c[2], c[0], sh*.8);
      }
      vec3 q = paper(c, ge, gc, L, cell*.3, smoothstep(.3, .8, dark)*.8, T);
      q = mix(q, haze, sat((t - 150.)/420.)*.5);
      LAY(q, fill(gU, max(ge, px)))
    }
    if (open > .01 && length(P0.xz + d.xz*((-58.) - P0.y)/d.y) < RIM) {
      vec3 c = gNight ? vec3(.0549, .0392, .1882) : vec3(.3608, .2941, .5961);
      vec2 p = P0.xz + d.xz*(-120. - P0.y)/d.y;
      if (gNight) {
        vec2 q = p/9., i = floor(q);
        vec4 o = h4(i + 900.);
        float r = length(q - i - .5 - (o.xy - .5)*.7)*9. - (.16 + .5*o.z*o.z*o.z);
        c = mix(c, vec3(.86, .82, 1.), fill(r, (120. + P0.y)/-d.y/uView.z)*step(.45, o.w));
      }
      LAY(c, 1.)
    }
  }
  if (open > .01 && el < .62) {
    for (int r = 0; r < 5; r++) {
      if (open > .01) {
        float b = dot(P0.xz, d.xz), a = dot(d.xz, d.xz),
            t = (-b + sqrt(max(0., b*b - a*(dot(P0.xz, P0.xz) - RING[r].x*RING[r].x))))/max(
            a, 1e-4);
        vec3 H = P0 + d*t;
        float ph = atan(H.x, -H.z), n = LOBES[r].x, w = LOBES[r].y, g = t/uView.z,
            turn = uClock*(.5*(1. - float(r)*.13));
        vec2 L = normalize(vec2(dot(vec2(cos(ph), sin(ph)), uSun.xz)*1.6, uSun.y)),
            q0 = vec2(ph*RING[r].x + turn, H.y - (-17. + float(r)*1.6));
        q0.x = mod(q0.x, n*w);
        if (q0.y < RING[r].y + RING[r].z) {
          ridge(q0, n, w, RING[r].y, (11. + float(r)*17.), r < 1 ? 1.7 : r < 2 ? 1.35 : 1.);
          if (gU < g*3.) {
            gR = length(gN);
            gN = normalize(gN + 1e-5);
            gM = normalize(gM + 1e-5);
            float far = float(r)/4., against = dot(vec2(sin(ph), -cos(ph)),
                normalize(uSun.xz)), flank = tower((gId.x + .5)/n*TAU,
                (11. + float(r)*17.)).y*L.x, dark =
                sat(.02 + .5*smoothstep(-.1, .8, against) + flank*.34),
                low = sat(1. - (gId.y*w*.66 + .4*w*h1(gId + 5.))/(7. + RING[r].y*.55));
            mat3 c = gNight ? mat3(mix(vec3(.2275, .1922, .5373),
                vec3(.3137, .2745, .6588), far), mix(vec3(.102, .0824, .3098),
                vec3(.1686, .1333, .4549), far), vec3(.702, .6549, .9647))
                : mat3(mix(vec3(.9529, .7961, .6118), vec3(1., .9098, .7333), far),
                mix(vec3(.6392, .4745, .698), vec3(.851, .6784, .7647), far),
                vec3(1., .9725, .8941));
            c[0] = mix(c[0], haze, low*.45);
            c[1] = mix(c[1], haze, low*.62);
            c[2] = mix(c[2], haze, low*.5);
            vec3 q = paper(c, g*max(gF, .6), g,
                L, RING[r].z*.42, smoothstep(.22, .72, dark)*.9, T);
            LAY(q, fill(gU, g))
          }
        }
      }
    }
  }
  if (open > .01) {
    if (gNight) {
      float t = clamp((el + .02)/.42, 0., 2.9999), i = floor(t);
      col = i < 1. ? mix(vec3(.2627, .2157, .6039),
          vec3(.1569, .1176, .4157), engrave(el, ang, smoothstep(.1, .9, t), T*1.4))
          : i < 2. ? mix(vec3(.1569, .1176, .4157),
          vec3(.0902, .0627, .2863), engrave(el, ang, smoothstep(.1, .9, t - 1.), T*1.4))
          : mix(vec3(.0902, .0627, .2863), vec3(.051, .0353, .1882),
          engrave(el, ang, smoothstep(.1, .9, t - 2.), T*1.4));
      vec3 M = normalize(vec3(.75*side, .56, .35*side));
      float off = asin(dot(d, M)), along = atan(
          dot(d, normalize(cross(M, vec3(0., 1., 0.)))),
          dot(d, normalize(cross(M, cross(M, vec3(0., 1., 0.)))))),
          dust = vn(vec2(along*5., off*11.) + 3.)*.6 + .4*vn(vec2(along*13., off*30.)),
          band = exp(-off*off*26.)*smoothstep(.3, .72, dust)*smoothstep(-.02, .25, el);
      col = mix(col, vec3(.5608, .502, .8784),
          engrave(off + (vn(vec2(along*4., 2.)) - .5)*.02, ang, band*.75, T)*.75);
      for (int l = 0; l < 2; l++) {
        float s = l == 0 ? 13. : 38., row = floor(el*s),
            n = max(floor(TAU*s*cos((row + .5)/s)), 1.), x = az/TAU*n, c = floor(x);
        vec4 o = h4(vec2(mod(c, n), row + 70. + 300.*float(l)));
        vec2 w = (vec2(fract(x) - .5, fract(el*s) - .5) - (o.xy - .5)*.5)/s;
        float R = l == 0 ? .0016 + .015*pow(o.z, 5.) : .0009 + .0013*o.z,
            cs = cos(atan(w.x, w.y)*4.)*.5 + .5,
            tw = 1. + .22*sin(uClock*(1.1 + o.x*2.) + o.y*40.),
            r = length(w) - R*tw*mix(R > .0042 ? .2 : 1., 1., cs*cs*cs);
        if (el > 0. && o.w > (l == 0 ? .3 : .5 - band*.5))
          col = mix(col, vec3(1., .97, .88), fill(r, ang));
      }
      {
        float k = floor(uClock/11.), f = fract(uClock/11.)*11.;
        vec2 o = h2(vec2(k, 17.)), a = vec2((o.x - .5)*4.4, .4 + .3*o.y),
            dir = normalize(vec2(o.y > .5 ? 1. : -1., -.34));
        vec2 w = vec2(mod(az - a.x + PI, TAU) - PI, el - a.y);
        float s = dot(w, dir), c = dot(w, vec2(-dir.y, dir.x)), head = f*.34 + .08*f*f,
            on = smoothstep(0., .6, f)*(1. - smoothstep(1.5, 2.4, f)),
            u = (head - s)/max(.36*on, 1e-3);
        if (f < 2.4 && s < head + .03 && u < 1.) {
          float r = length(vec2(s - head, c)), cs = cos(atan(s - head, c)*4.)*.5 + .5,
              g = fill(r - .0135*on*mix(.22, 1., cs*cs*cs), ang), v = abs(c);
          if (u > 0.) {
            g = max(g, fill(v - .0036*on*(1. - u)*smoothstep(0., .06, u), ang));
            g = max(g, fill(abs(v - .0052 - .011*u)
                - .0013*on*smoothstep(.02, .12, u)*sat(1. - u*1.5), ang));
            g = max(g, fill(abs(v - .0098 - .022*u)
                - .0009*on*smoothstep(.05, .14, u)*sat(1. - u*2.4), ang));
          }
          col = mix(col, vec3(1., .96, .84), g);
        }
      }
    } else {
      float t = clamp((el + .03)/.36, 0., 2.9999), i = floor(t);
      vec3 c0 = vec3(1., .8745, .6235), c1 = vec3(.9686, .8039, .6157),
          c2 = vec3(.851, .6941, .8235), c3 = vec3(.6706, .5725, .8471);
      float k = smoothstep(.12, .88, t - i), e = engrave(el, ang, k, T*1.4);
      col = i < 1. ? mix(c0, c1, e) : i < 2. ? mix(c1, c2, e) : mix(c2, c3, e);
      vec3 S = uSun.xyz, X = normalize(cross(S, vec3(0., 1., 0.))), Y = cross(X, S);
      vec2 w = vec2(dot(d, X), dot(d, Y));
      if (dot(d, S) > .6) {
        float r = length(w), a = atan(w.x, w.y), n = 36.;
        col = mix(col, vec3(1., .9333, .7686),
            bars(a/TAU*n + uClock*.04, .62*sat(1.25 - r*2.9)*smoothstep(.085, .1, r),
            max(ang/max(r, .02)*n/TAU, 1e-4))*.85);
        col = mix(col, vec3(1., .9529, .8235), fill(r - .092, ang));
        col = mix(col, vec3(.9529, .7529, .4784),
            clamp(1.4 - abs(r - .078)/ang, 0., 1.)*.8);
      }
      for (int j = 0; j < 7; j++) {
        float f = float(j), n = 5. + mod(f*3., 4.),
            x = fract(az/TAU + f*.137 + uClock*.00022*(4. + f))*n, c = floor(x);
        vec2 o = h2(vec2(c*1.7 + .5, f*7. + 3.));
        if (o.x < .35) continue;
        float u = (x - c - .5)*2./(.35 + .5*o.y), y = el - .1 - .058*f - (o.x - .6)*.05,
            h = (.004 + .01*fract(o.x*9.7))*pow(max(0., 1. - u*u), .7);
        if (abs(u) < 1.) {
          col = mix(col, vec3(1., .9255, .7765), fill(abs(y) - h, ang));
          col = mix(col, vec3(.8627, .6902, .7686), fill(abs(y + h*.55) - h*.45, ang)*.7);
        }
      }
    }
    LAY(col, 1.)
  }
  if (uWet.y < 9.) {
    vec2 p = vec2(gl_FragCoord.x, uView.y - gl_FragCoord.y)/uView.y;
    float k = sat((uWet.y - length(p - uWet.zw))*3.4 + (vn(p*7.) - .5)*.5);
    sum = mix(vec3(1., .98431, .94118), sum, engrave(el + .37, ang, k, uPrint.x*1.5));
  }
  oCol = vec4(sum, 1.);
  if (uSweep.w > .5) {
    float w = .9*uView.w, g1 = clamp(grad(gLine), 1e-3, 9.);
    if (g1 < 2.) {
      oCol.rgb = mix(oCol.rgb, vec3(1., .965, .875),
          min(clamp(-gLine/g1 + .5, 0., 1.), fill(
          -(gLine + .85 + up_*(.5 + (zig(el*41. + 2.) - .5)*1.1
          + (zig(el*130. + 5.) - .5)*.5)), g1)));
      oCol.rgb = mix(oCol.rgb, INK, clamp(w + .5 - abs(gLine/g1), 0., 1.));
    }
  }
}

