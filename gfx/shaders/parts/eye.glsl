// The painted eye of the cores and the lighthouses.
void inkOver(inout Surf s, int m, float k) {
  paint(s, uInks(m*2), uInks(m*2 + 1), k);
}

void shine(inout Surf s, vec3 col, float k) {
  s.lit = mix(s.lit, col, k);
}

vec2 joint(vec2 q, float n, float turn) {
  float k = floor(atan(q.x, q.y)*n/TAU - turn + .5), a = (k + turn)*TAU/n;
  return vec2(q.x*cos(a) - q.y*sin(a), k);
}

vec3 aside(vec2 q, float n, float turn) {
  float k = floor(atan(q.x, q.y)*n/TAU - turn + .5), a = (k + turn)*TAU/n;
  return vec3(cos(a), 0., -sin(a));
}

float starp(vec2 p, float n, float R, float k) {
  float w = TAU/n, b = abs(mod(atan(p.x, p.y) + .5*w, w) - .5*w), r = length(p);
  vec2 q = r*vec2(sin(b), cos(b)), A = vec2(0., R), e = R*k*vec2(sin(.5*w), cos(.5*w)) - A;
  return dot(q - A, normalize(vec2(-e.y, e.x)));
}

void drawEye(inout Surf s, vec3 q) {
  vec3 o = normalize(q), G = normalize(vec3(uGaze.xy, 1.)),
      X = normalize(vec3(G.z, 0., -G.x)), Y = cross(G, X);
  vec2 e = vec2(dot(o, X), dot(o, Y)), f = e;
  float r = length(e), hot = uGaze.w, wake = uLamp.y;
  if (dot(o, G) < 0.) {
    e *= (2. - r)/max(r, .01);
    r = 2. - r;
  }
  float g = clamp(turning(e, dFdx(e), dFdy(e)), 1e-5, .5);
  vec3 col = mix(mix(vec3(1., .9098, .6118), vec3(1., .9569, .8), hot),
      mix(vec3(1., .7569, .2196), vec3(1., .8275, .3529), hot),
      bars(atan(e.x, e.y)*48./TAU, clamp(1.1*(r - .5), 0., .6), min(g*7.64, 4.)));
  float rim = r - .54 - .05*wake, in_ = smoothstep(.2, .54, r), hole = .25*uGaze.z;
  vec3 iris = mix(mix(vec3(1., .7098, .1647), vec3(1., .8235, .2902), hot),
      mix(vec3(.8588, .4902, .0784), vec3(.9098, .5412, .0627), hot),
      bars(atan(e.x, e.y)*36./TAU + uGaze.x, .22 + .5*in_, min(g*5.73, 4.)));
  col = mix(col, iris, cut(rim));
  col = mix(col, vec3(.5412, .2392, .0627), max(pen(rim, 1.5), .9*pen(r - .46, .6)));
  col = mix(col, vec3(.1647, .0588, .2275), cut(r - hole));
  if (wake > .001) {
    float st = starp(e, 8., (.14 + .62*wake)*sqrt(wake), .4);
    col = mix(col, vec3(1., .8471, .4), cut(st - .05*wake));
    col = mix(col, vec3(1., .995, .95), cut(st));
  }
  col = mix(col, vec3(1., .995, .95), max(cut(length(e - vec2(-.2, .24)) - .115),
      cut(length(e - vec2(.17, -.16)) - .05)));
  s.glow = .97*uLamp.x;
  s.lit = mix(mix(col, vec3(dot(col, vec3(.3, .5, .2))), .55)*.8, col, uLamp.x);
  float dazed = max(1. - smoothstep(.15, .45, uLamp.x), uFly.y);
  if (dazed > 0.) {
    float ring = min(abs(fract(r/.26 - atan(e.x, e.y)/TAU + uClock*1.1) - .5)*.26 - .042,
        r - .085), ray = bars(atan(e.x, e.y)*24./TAU, .5*sat(r - .75));
    s.lit = mix(s.lit, mix(mix(mix(vec3(.9137, .8627, .8118),
        vec3(.8039, .7373, .7961), ray), mix(vec3(1., .9451, .7608),
        vec3(1., .8118, .3451), ray), uLamp.x),
        mix(vec3(.2941, .1647, .3451), vec3(.5412, .2392, .0627), uLamp.x),
        fill(ring, g)*cut(r - .84)), dazed);
  }
  s.shade = s.lit*vec3(.52, .42, .66);
  s.line = 0.;
  float ax = sqrt(f.x*f.x + .012), up = dot(o, vec3(0., 1., 0.)), sx = abs(o.x),
      top = up - mix(1.4, -.42, uLamp.z) - uMood.x*.55*(ax - .45),
      low = mix(-1.4, -.1, uLamp.w) - up - uMood.z*(.62*sx*sx - .3), lid = -max(top, low);
  if (lid < .1) {
    float k = cut(lid);
    s.glow *= 1. - k;
    inkOver(s, 29, k);
    s.lift = max(s.lift, k);
    s.line = max(pen(lid, 2.2), k*.8*pen(abs(lid + .1), .7));
  }
}

