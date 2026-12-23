// The badge of a Guard that is sewn on: its checks, dots, mouth and flap.
void guardCheck(inout Surf s, vec2 q, int a, int b) {
  vec2 c = vec2(bars(q.x/.14, .5), bars(q.y/.14, .5));
  a = (a)*2;
  b = (b)*2;
  paint(s, mix(uInks(a), uInks(b), .42), mix(uInks(a + 1), uInks(b + 1), .42),
      c.x + c.y - c.x*c.y);
  paint(s, uInks(a), uInks(a + 1), c.x*c.y);
  s.tone *= .3;
}

void guardDots(inout Surf s, vec2 q, int a) {
  vec2 c = q/.26;
  c.x += .5*mod(floor(c.y), 2.);
  a = (a)*2;
  paint(s, uInks(a), uInks(a + 1), fill((length(fract(c) - .5) - .28)*.26, grad(q.y)*1.2));
  s.tone *= .3;
}

void guardMouth(inout Surf s, vec2 q, vec2 h, int a) {
  vec2 e = vec2(abs(q.x), q.y);
  float d = .05*h.y + h.y*1.02*e.x/h.x*.95 - q.y;
  a = (a)*2;
  paint(s, uInks(a), uInks(a + 1), cut(d*.7));
  s.line = max(s.line, max(fill(seg(e, vec2(0., -.02), vec2(h.x, -h.y)) - .008,
      grad(q.x + q.y))*step(q.y, 0.)*step(max(e.x - h.x, abs(q.y) - h.y), 0.),
      pen(d*.7, 1.)*step(e.x, h.x*.94)));
  s.tone *= .3;
}

void guardFlap(inout Surf s, vec2 q, vec2 h) {
  s.line = max(s.line, fill(seg(vec2(abs(q.x), q.y), vec2(0., -.02), h) - .009,
      grad(q.x + q.y))*step(max(abs(q.x) - h.x, abs(q.y) - h.y), 0.));
  s.tone *= .3;
}

