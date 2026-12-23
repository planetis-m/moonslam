// The corners of a square, -1 .. 1, for its six indices.
vec2 cornerOf() {
  int k = gl_VertexIndex & 3;
  return vec2(k == 1 || k == 2 ? 1. : -1., k > 1 ? 1. : -1.);
}

