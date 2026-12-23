// Bands that sweep over a hidden figure.
float glimpse(vec3 p) {
  float a = dot(p, vec3(.35, 1., .25))*.42 - uClock*.38, b = 1. - abs(fract(a) - .5)*2.,
      n = vn(p.xy*3.1 + p.z*2.3 + floor(a)*7.);
  return clamp(.5 + (b - .84)/max(fwidth(b), 1e-4), 0.,
      1.)*clamp(.5 + (n - .48)/max(fwidth(n), 1e-4), 0., 1.);
}

