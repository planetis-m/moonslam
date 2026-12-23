// The print of Laika's paw.
const int PADS = 7;
const vec4 PAD[PADS] = vec4[PADS](vec4(.47, .22, .29, .18),
    vec4(.47, -.22, .29, .18), vec4(.12, .64, .27, .17), vec4(.12, -.64, .27, .17),
    vec4(-.3, 0., .36, .4), vec4(-.5, .29, .23, .25), vec4(-.5, -.29, .23, .25));
const float LEAN[PADS] = float[PADS](.1, -.1, .42, -.42, 0., 0., 0.);

float paw(vec2 p) {
  float d = 9.;
  for (int i = 0; i < PADS; i++) {
    vec2 r = PAD[i].zw, q = spin(p - PAD[i].xy, LEAN[i])/r;
    d = min(d, (length(q) - 1.)*min(r.x, r.y));
  }
  return d;
}

