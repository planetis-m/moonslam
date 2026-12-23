// For each tile of 8 x 8 pixels the least mark of the figures in it, 1 without
// any, and the greatest; in blue whether yours is there, in alpha whether
// figures cover all of it. SPREAD: of the tiles around it too, as far as a line
// reaches. Where both marks are the same there is one figure at most, and
// lines.frag needn't search for another.
layout(set = 2, binding = 0) uniform sampler2D uFrom;
layout(set = 3, binding = 0, std140) uniform Reach {
  vec4 uReach;
};  // tiles, your mark

layout(location = 0) out vec4 oTile;

void main() {
  float low = 1., high = 0., you = 0., full = 1.;
#ifdef SPREAD
  ivec2 at = ivec2(gl_FragCoord.xy), end = textureSize(uFrom, 0) - 1;
  int n = int(uReach.x);
  for (int y = -n; y <= n; y++)
    for (int x = -n; x <= n; x++) {
      vec4 t = texelFetch(uFrom, clamp(at + ivec2(x, y), ivec2(0), end), 0);
      low = min(low, t.x);
      high = max(high, t.y);
      you = max(you, t.z);
      full = min(full, t.w);
    }
#else
  vec2 one = 1./vec2(textureSize(uFrom, 0));
  ivec2 from = ivec2(gl_FragCoord.xy)*8 + 1;
  for (int y = 0; y < 8; y += 2)
    for (int x = 0; x < 8; x += 2) {
      vec4 m = textureGather(uFrom, vec2(from + ivec2(x, y))*one),
          mine = step(abs(m - uReach.y), vec4(.001)), some = step(.001, m),
          l = mix(vec4(1.), m, some);
      low = min(low, min(min(l.x, l.y), min(l.z, l.w)));
      full = min(full, min(min(some.x, some.y), min(some.z, some.w)));
      high = max(high, max(max(m.x, m.y), max(m.z, m.w)));
      you = max(you, max(max(mine.x, mine.y), max(mine.z, mine.w)));
    }
#endif
  oTile = vec4(low, high, you, full);
}

