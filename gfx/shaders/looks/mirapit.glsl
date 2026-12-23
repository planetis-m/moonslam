// The walls of the pit under Mira's mirror.
// PLAIN
//// detail
{
  float y = -vQ.y, k = dot(vQ.xz, vec2(-s.N.z, s.N.x)),
      chips = facet(vec2(k*1.1, y*1.5) + 9.);
  s.h = y*1.1 + chips*.5;
  s.dh = max(grad(s.h), 1e-4);
  s.dark = .1 + .5*sat(y*.3);
  s.line = max(pen(y - .42 - .05*zig(k*3.), 1.1),
      .8*fill(abs(chips - .5) - .012, grad(chips))*step(.45, y));
  if (y > .45) {
    s.lit *= .84;
    s.shade *= .84;
  }
}
