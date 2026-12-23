// Slates on roofs, and lamps in windows.

#define uLamps NUMBER(0).x

float slate(vec2 e, float w) {
  return pen(min(e.y + e.x*e.x*1.2 - .03, w - abs(e.x) + .03), 1.);
}

void slates(inout Surf s, float el, float a, float seed, vec3 rib0, vec3 rib1, float g) {
  float row = floor(el*7.2), x = a/TAU*40. + .5*mod(row, 2.), c = floor(x), w = 3.2*cos(el),
      rib = abs(fract(a/TAU*8. + .5) - .5)/8.*TAU*w - .075, k = fill(rib, g);
  s.lit *= .9 + .2*h1(vec2(c + 60., row + seed*20.));
  s.line = max(s.line, .75*slate(vec2((x - c - .5)*TAU/40.*w, (el*7.2 - row)*.44),
      .16*w/3.));
  paint(s, rib0, rib1, k);
  s.line = max(s.line*(1. - k), .8*stroke(rib, g, 1.));
}

