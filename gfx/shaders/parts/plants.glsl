// The inks of Moss and Moss's plants, and what their leaves, thatch and polished
// wood have in common. `nh` is how much the surface shines at the eye.
const int M_SKIN = 0;
const int M_SHELL = 1;
const int M_GROOVE = 2;
const int M_LAWN = 3;
const int M_LEAF = 4;
const int M_BARK = 5;
const int M_CREAM = 6;
const int M_MUSTARD = 7;
const int M_BRASS = 8;
const int M_POND = 9;
const int M_STONE = 10;
const int M_BIRD = 11;
const int M_STRAW = 12;
const int M_TEAM = 13;
const int M_DEEP = 14;
const int M_HORN = 15;

void grown(inout Surf s, int id, float nh) {
  if (id == 72 || id == 65 || id == 68 || id == 106 || id == 103) {
    if (id == 72 || id == 106) {
      float far = sat(1.8 - grad(vX.z)*26.);
      draw(s, (.35 + .65*far)*cut(abs(vX.w) - .05*(1.1 - vX.z))*step(vX.z, .92));
      float v = abs(fract((vX.z - abs(vX.w)*.16)*7.) - .5)/7.;
      draw(s, .7*pen(v, .5)*step(.14, vX.z)*step(vX.z, .92)*far);
      s.lit = mix(s.lit, s.lit*vec3(1.24, 1.12, .95), step(0., vX.w)*.8);
    }
  } else if (id == 76) {
    vec2 p = vec2(vX.z*3.2, vX.w/.03);
    p.x += .5*mod(floor(p.y), 2.);
    draw(s, .8*pen(abs(length(fract(p) - vec2(.5, .1)) - .46), .7)*step(vX.w, .16));
  } else if (id == 75) {
    s.shine = cut(.93 - nh);
    s.tone = .05;
  }
}

