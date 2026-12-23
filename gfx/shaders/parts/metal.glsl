// Bright bands on polished metal; needs a Surf.
void metal(inout Surf s, float k) {
  vec3 R = reflect(-s.V, s.N);
  float a = dot(R, s.L);
  s.shine = max(s.shine, max(cut(.84 - a), cut(abs(a - .6) - .03))*k);
  s.tone += .42*cut(abs(R.y - .02) - .13);
  s.dark += .3*cut(abs(R.y - .02) - .13);
  float sky = max(cut(.86 - R.y), cut(abs(R.y - .66) - .035));
  s.shade = mix(s.shade, s.lit*vec3(1.04, .94, .86) + vec3(.04, .05, .06), sky*.62);
  s.dark -= .3*sky;
  s.spec = mix(s.lit, vec3(1., .985, .93), .85);
}

