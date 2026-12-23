// Worn: the eviction notice.
// Numbers: 0 live, 1 fit, 2 floor.
//// head
float evictPrint(vec2 q) {
  float s = max(cap(q, vec2(-.01, .02), vec2(.03, .28), .16, .2), -q.y - .12),
      h = max(length(q - vec2(-.02, -.31)) - .16, q.y + .21);
  return min(s, h);
}

//// detail
if (id == 2) {
  vec2 q = vX.zw - .5;
  vec2 r = mat2(.94, -.34, .34, .94)*(q*vec2(.47, .53) - vec2(-.005, -.035))/.44;
  s.tone *= .4;
  float d = min(max(abs(q.y - .4) - .035, abs(q.x) - .36),
      max(abs(q.y - .29) - .022, abs(q.x + .06) - .28))*.47;
  paint(s, uInks(10), uInks(11), max(cut(d), cut(evictPrint(r)*.44)));
}
if (m == 4) metal(s, 1.);
