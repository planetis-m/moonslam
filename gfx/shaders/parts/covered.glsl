// Whether a wall, given as up to three thick segments, stands between a point and
// the eye. Needs `vWho`, the instance.
float apart(vec2 p, vec2 a, vec2 b) {
  vec2 e = b - a;
  return length(p - a - e*clamp(dot(p - a, e)/max(dot(e, e), 1e-6), 0., 1.));
}

bool covered(vec3 P) {
  vec3 V = uCam.xyz - P;
  for (int i = 0; i < 3; i++) {
    vec4 stop_ = instances[vWho].stop[i];
    vec2 size = instances[vWho].stopSize[i].xy;
    float up = size.y - P.y;
    if (up <= 0.) continue;
    vec2 a = stop_.xy, b = stop_.zw, q = P.xz + V.xz*min(up/max(V.y, .01), 1.),
        u = q - P.xz, w = b - a;
    float r = size.x + .12, n = u.x*w.y - u.y*w.x;
    if (min(min(apart(a, P.xz, q), apart(b, P.xz, q)),
        min(apart(P.xz, a, b), apart(q, a, b))) < r)
      return true;
    if (abs(n) > 1e-5) {
      vec2 d = a - P.xz;
      float s = (d.x*w.y - d.y*w.x)/n, t = (d.x*u.y - d.y*u.x)/n;
      if (s > 0. && s < 1. && t > 0. && t < 1.) return true;
    }
  }
  return false;
}

