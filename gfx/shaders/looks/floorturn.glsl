// Lays out the pieces of a disc of floor that turns over.
// PENLESS PLAIN
// Numbers: after the floor's own, 35 its middle, the inner radius and 1, or
// -1 for the side below; 36 how far it reaches in each of 97 directions (25).
// A vertex is its direction, how it finds its radius and how deep it lies.
//// move
{
  vec4 T = NUMBER(35);
  int i = int(aPosition.x + .5);
  float reach = NUMBER(36 + i/4)[i & 3], way = float(i)/96.*6.2831853,
      r = aPosition.y < .5 ? min(T.z, reach) : aPosition.y < 1.5 ? reach
      : T.z*(aPosition.y < 2.5 ? 1. : .45);
  vec3 to = vec3(sin(way), 0., cos(way));
  p = (vec3(T.x, 0., T.y) + to*r)*T.w;
  p.y = -aPosition.z;
  if (abs(aN.y) < .5) n = to*aN.x;
  vQ = p;
}
