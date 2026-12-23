// The painted drawings of the paving, for the floor and for loose stones.
vec4 rec(int i) {
  return FIXED(i);
}

int square(vec2 p) {
  ivec2 c = clamp(ivec2(floor((p + vec2(54., 30.))/.5)), ivec2(0), ivec2(215, 119));
  return c.x + c.y*216;
}

vec4 part(vec2 p, vec4 a, vec4 b, int op) {
  vec2 q = p - a.xy;
  if ((op & 4) != 0) {
    float l = max(length(q), 1e-4), d = l - a.z;
    if (a.w < 3.14) {
      float m = atan(q.y, q.x) - b.y;
      m -= TAU*floor(m/TAU + .5);
      if (abs(m) > a.w) {
        float t = b.y + sign(m)*a.w;
        q -= a.z*vec2(cos(t), sin(t));
        l = max(length(q), 1e-4);
        return vec4(l - b.x, q/l, b.x);
      }
    }
    return vec4(abs(d) - b.x, q/(d < 0. ? -l : l), b.x);
  }
  if ((op & 8) != 0) {
    float c = cos(b.y), s = sin(b.y);
    vec2 u = vec2(q.x*c + q.y*s, q.y*c - q.x*s), k = sign(u), e = abs(u) - a.zw + b.x,
        o = max(e, 0.);
    float l = length(o), d = max(e.x, e.y);
    bool in_ = d <= 0.;
    vec2 n = in_ ? (e.x > e.y ? vec2(k.x, 0.) : vec2(0., k.y)) : o/max(l, 1e-5)*k;
    return vec4((in_ ? d : l) - b.x, n.x*c - n.y*s, n.x*s + n.y*c, min(a.z, a.w));
  }
  vec2 e = a.zw - a.xy;
  float t = sat(dot(q, e)/max(dot(e, e), 1e-6)), w = mix(b.x, b.y, t);
  q -= e*t;
  float l = max(length(q), 1e-4);
  return vec4(l - w, q/l, w);
}

// Goes through the drawings of a square of the paving and calls MARK with the kind,
// the distance and the seed of each. A drawing is a list of parts, two rows each: added
// to it, cut out of it, or the first of the next.
#define DRAWINGS(p, SQUARE, MARK) { \
  vec4 c_ = SQUARE; \
  int i_ = int(c_.x), n_ = i_ + int(c_.y)*2, of_ = -1; \
  vec4 D_ = vec4(9., 0., 1., 0.); \
  float seed_ = 0.; \
  for (; ; i_ += 2) { \
    vec4 b_ = vec4(0., 0., 1., 0.), e_ = D_; \
    int op_ = 1; \
    if (i_ < n_) { b_ = rec(i_ + 1); op_ = int(b_.z); e_ = part(p, rec(i_), b_, op_); } \
    if ((op_ & 1) != 0) { \
      if (of_ >= 0) { MARK(of_, D_, seed_) } \
      if (i_ >= n_) break; \
      of_ = op_ >> 4; seed_ = b_.w; D_ = e_; \
    } else if ((op_ & 2) != 0) { \
      if (-e_.x > D_.x) D_ = vec4(-e_.xyz, D_.w); \
    } else if (e_.x < D_.x) D_ = e_; \
  } \
}

float ln(float d, float w, float g) {
  return min(fill(abs(d) - w, g), 2.*w/g);
}

