// Fits a ring or a cap of radius 1 to the body that wears it: number 1 holds the
// half axes, and in w how much thicker its outside gets, or 0.
void fitted(int part, inout vec3 p, inout vec3 n, inout vec3 g) {
  vec4 w = NUMBER(1);
  if (w.w > 0.) {
    float r = max(length(p.xz), 1e-4), t = clamp(p.y, -1., 1.), e;
    vec2 d = p.xz/r, c = vec2(-d.y, d.x);
    e = 1./length(d/w.xz);
    p = vec3(d.x*(e*min(r, 1.) + w.w*max(r - 1., 0.)),
        t*w.y + (p.y - t)*w.w, d.y*(e*min(r, 1.) + w.w*max(r - 1., 0.)));
    g.xz = d*dot(g.xz, d)/w.w + c*dot(g.xz, c)/e;
    g.y /= w.y;
  }
  // The bones of what is worn may stretch it.
  vec3 a = uBone(part*3).xyz, b = uBone(part*3 + 1).xyz, c = uBone(part*3 + 2).xyz,
      q = 1./max(a*a + b*b + c*c, 1e-9);
  n *= q;
  g *= q;
}

