// Worn: the cardboard armour.
// Numbers: 0 live, 1 fit, 2 floor.
//// head
#define live NUMBER(0)
//// detail
if (id == 1) {
  vec2 q = vQ.xy - vec2(0., -.03);
  float front = .4 - vQ.z, e = max(max(abs(abs(q.x) - .14), abs(q.y)/max(live.x, .08))
      - .078, front), k = cut(e);
  paint(s, uInks(6), uInks(7), cut(max(max(abs(vQ.x) - .055, front), .12 - vQ.y)));
  paint(s, uInks(8), uInks(9), k);
  s.line = max(s.line*(1. - k), pen(e, 1.2));
  s.tone *= 1. - k;
  s.dark = mix(s.dark, 0., k);
}
