// The HUD's shapes, over the finished picture.
layout(set = 2, binding = 0) uniform sampler2D uPicture;
layout(set = 2, binding = 1, std430) readonly buffer Edges {
  vec4 edges[];
};

layout(set = 3, binding = 0, std140) uniform Screen {
  vec4 uScreen;
};

layout(location = 0) in vec2 vP;
layout(location = 1) in vec2 vUv;
layout(location = 2) in vec4 vFill;
layout(location = 3) flat in vec4 vBorder;
layout(location = 4) flat in vec4 vHow;
layout(location = 5) flat in vec2 vHalf;
layout(location = 6) flat in vec4 vMore;
layout(location = 7) flat in vec4 vCut;
layout(location = 0) out vec4 oCol;  // premultiplied

// The integral of clamp(1 - x, 0, 1).
float under(float x) {
  return x < 0. ? x : x < 1. ? x - .5*x*x : .5;
}

// How much of this pixel lies inside outlines: each edge adds the signed area
// to its right.
float covered(int first, int count, bool evenOdd) {
  vec2 o = gl_FragCoord.xy - .5;
  float sum = 0.;
  for (int i = first; i < first + count; i++) {
    vec4 e = edges[i] - o.xyxy;
    float y0 = clamp(e.y, 0., 1.), y1 = clamp(e.w, 0., 1.);
    if (y0 == y1) continue;
    float slope = (e.z - e.x)/(e.w - e.y), x0 = e.x + slope*(y0 - e.y),
        x1 = e.x + slope*(y1 - e.y), dx = x1 - x0;
    sum += (y1 - y0)*(abs(dx) < 1e-2 ? clamp(1. - .5*(x0 + x1), 0., 1.)
        : (under(x1) - under(x0))/dx);
  }
  sum = abs(sum);
  return evenOdd ? 1. - abs(1. - mod(sum, 2.)) : min(sum, 1.);
}

void main() {
  int kind = int(vHow.w + .5);  // 0 plain, 1 letter, 2 picture, 3 arc, 4 shape
  vec4 pic = texture(uPicture, vUv);
  float cut = vCut.y > .5 ? covered(int(vCut.x), int(vCut.y), vCut.z > .5) : 1.;
  if (kind == 1) {
    float a = pic.a*vFill.a*cut;
    oCol = vec4(vFill.rgb*a, a);
    return;
  }
  if (kind == 4) {
    float a = covered(int(vMore.y), int(vMore.z), vMore.w > .5)*vFill.a*cut;
    oCol = vec4(vFill.rgb*a, a);
    return;
  }
  if (kind == 3) {
    // The box is turned so that the arc's middle is at the top.
    float l = length(vP), d = l - vHow.x, a = vMore.x;
    if (vHow.y < vHow.x) d = max(d, vHow.x - vHow.y - l);
    if (a < 3.1415) {
      vec2 p = vec2(abs(vP.x), -vP.y), way = vec2(sin(a), cos(a));
      float side = p.x*way.y - p.y*way.x;  // beyond the end
      d = max(d, a > 1.5708 || dot(p, way) > 0. ? side : l);
    }
    float c = clamp(.5 - d*uScreen.z, 0., 1.)*vFill.a*cut;
    oCol = vec4(vFill.rgb*c, c);
    return;
  }
  float r = min(vHow.x, min(vHalf.x, vHalf.y));
  vec2 q = abs(vP) - vHalf + r;
  float d = (length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r)*uScreen.z;
  float inside = clamp(.5 - d, 0., 1.);
  vec4 fill_ = kind == 2 ? pic*vFill : vFill;
  fill_.rgb *= fill_.a;
  if (vHow.y > 0.) {
    float b = clamp(.5 + d + vHow.y*uScreen.z, 0., 1.)*vBorder.a;
    fill_ = vec4(vBorder.rgb*b, b) + fill_*(1. - b);
  }
  oCol = fill_*inside*cut;
}

