// The colours of the engraved look: ink and paper, and what a colour turns
// into in shade, by night and in lamp light.
const vec3 INK = vec3(.165, .059, .227), PAPER = vec3(1., .985, .902);
// The paper of what is drawn in the world, and the pen's colour on it.
const vec3 WHITE = vec3(1., .985, .94), DARK = vec3(.115, .04, .17);

vec3 deeper(vec3 c) {
  vec3 d = c*c*.8 + c*.08;
  return max(mix(vec3(dot(d, vec3(.3, .55, .15))), d, 1.25), 0.)*vec3(.92, .86, 1.)
      + vec3(.012, .004, .03);
}

vec3 hot(vec3 lit, vec3 shade) {
  vec3 m = mix(lit, shade, .5);
  float g = dot(m, vec3(.3, .55, .15));
  return clamp(mix(vec3(g), m, 1.55)*1.12 + vec3(.1, 0., -.06), 0., 1.);
}

vec3 nDark(vec3 c) {
  return vec3(.075, .058, .215) + c*vec3(.07, .066, .14);
}

vec3 nMid(vec3 c) {
  return vec3(.19, .16, .44) + c*vec3(.21, .19, .28);
}

vec3 nMoon(vec3 c) {
  return mix(vec3(dot(c, vec3(.3, .5, .2))), c, .62)*vec3(.86, .84, .92)
      + vec3(.13, .12, .17);
}

vec3 nWarm(vec3 c) {
  return mix(vec3(dot(c, vec3(.3, .5, .2))), c, .6)*vec3(1.1, .905, .54)
      + vec3(.05, .03, 0.);
}

vec3 nEmber(vec3 c) {
  return mix(vec3(dot(c, vec3(.3, .5, .2))), c, .6)*vec3(.45, .345, .16)
      + vec3(.11, .075, .1);
}

