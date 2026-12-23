// The rim of Mira's mirror.
// PLAIN
//// detail
{
  float y = -vQ.y, g = grad(y);
  s.h = y*2.;
  s.dh = max(g*2., 1e-4);
  s.line = max(fill(y - 1.6*g, g), fill(.4 - y - 1.6*g, g));
  s.spec = vec3(1.);
  s.shine = fill(abs(y - .12) - .035, g);
  s.tone = -.2;
}
