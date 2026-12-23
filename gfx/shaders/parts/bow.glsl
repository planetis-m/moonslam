// Bends the stands and what is on them, as in a wide lens; needs uBow.
float bowed(float z) {
  return uBow.y*smoothstep(14., 31., z*uBow.x);
}

void bow(inout vec3 p, inout vec3 n) {
  float k = 1. - bowed(p.z)*.76;
  if (p.y > 2.3) {
    p.y = 2.3 + (p.y - 2.3)*k;
    n = normalize(vec3(n.x*k, n.y, n.z*k));
  }
}

