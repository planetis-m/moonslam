// Worn: the glove.
// Numbers: 0 live, 1 fit, 2 floor.
//// detail
if (id == 1) {
  vec2 q = vQ.xz;
  float back = .02 - vQ.y, d = max(max(length(q - vec2(.03, .03)) - .135,
      .115 - length(q - vec2(.09, .07))), back), k = cut(d);
  paint(s, uInks(4), uInks(5), k);
  s.line = max(s.line, pen(d, 1.));
  float e = 9.;
  for (int i = -1; i < 2; i++)
    e = min(e, seg(q, vec2(.1 + float(i)*.1, .2 - .02*float(i)),
        vec2(.1 + float(i)*.115, .31 - .03*float(i))));
  s.line = max(s.line, cut(max(e - .013, back)));
}
