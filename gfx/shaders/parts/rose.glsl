// Khep's star of eight points.
float spark(vec2 p, float r, float w) {
  p = abs(p);
  vec2 k = vec2(w, 1.)/length(vec2(w, 1.));
  return min(dot(p, k), dot(p, k.yx)) - r*k.x;
}

float rose(vec2 p, float r) {
  return min(spark(p, r, .27), spark(vec2(p.x + p.y, p.y - p.x)*.7071, r*.68, .4));
}

