// The lantern that hangs on a seat.
void lantern(inout Surf s, vec2 at) {
  if (!gNight || at.y <= 0.) return;
  vec2 front = -normalize(s.P.xz*vec2(1., 1.6));
  vec3 L = normalize(vec3(sin(at.x) + front.x*.55, .42, cos(at.x) + front.y*.55));
  float f = dot(s.N, L), g = grad(f), k = fill(.98 - at.y*1.35 - f, g);
  if (k <= 0.) return;
  float deep = fill(.8 - at.y*.75 - f, g);
  vec3 warm = s.lit*vec3(1.02, .79, .52) + vec3(.04, .016, 0.);
  warm = mix(warm, warm*vec3(.62, .52, .66), deep);
  s.lit = mix(s.lit, mix(warm, warm*.24, s.line*.9), k);
  s.glow = max(s.glow, k);
}

