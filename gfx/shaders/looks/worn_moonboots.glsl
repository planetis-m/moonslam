// Worn: the moon boots.
// Numbers: 0 live, 1 fit, 2 floor.
//// head
#define live NUMBER(0)
//// detail
if (m == 1) {
  paint(s, uInks(4), uInks(5), 1. - live.x);
  vec2 q = vQ.zy;
  float d = min(length(q - vec2(.42, .15)) - .055, length(q - vec2(-.14, .11)) - .045);
  s.tone += .4*cut(d);
  s.line = max(s.line, pen(d, .8));
}
