// The HUD: rectangles, pictures, letters, arcs and free shapes. The rows are from
// hud.nim.
#include "corner.glsl"
layout(set = 1, binding = 0, std140) uniform Screen {
  vec4 uScreen;
};  // size in points, pixels per point

layout(location = 0) in vec4 aBox;  // x, y, w, h
layout(location = 1) in vec4 aUv;  // part of the picture, or by kind
layout(location = 2) in vec4 aTop;  // colour at the top
layout(location = 3) in vec4 aBottom;
layout(location = 4) in vec4 aBorder;
layout(location = 5) in vec4 aHow;  // radius, border width, turn, kind
layout(location = 6) in vec4 aCut;  // the free clip: first edge, edges, rule
layout(location = 0) out vec2 vP;
layout(location = 1) out vec2 vUv;
layout(location = 2) out vec4 vFill;
layout(location = 3) flat out vec4 vBorder;
layout(location = 4) flat out vec4 vHow;
layout(location = 5) flat out vec2 vHalf;
layout(location = 6) flat out vec4 vMore;
layout(location = 7) flat out vec4 vCut;

void main() {
  int kind = int(aHow.w + .5);
  vec2 half_ = aBox.zw*.5;
  // A soft edge needs a pixel more, unless the box lies on whole pixels.
  vec2 room = half_ + (kind == 3 || (kind == 0 && aHow.z != 0.) ? 1./uScreen.z : 0.);
  vP = cornerOf()*room;
  vHalf = half_;
  vHow = aHow;
  vBorder = aBorder;
  vMore = aUv;
  vCut = aCut;
  vec2 t = vP/max(half_, vec2(1e-4))*.5 + .5;
  vUv = mix(aUv.xy, aUv.zw, t);
  bool across = (kind == 0 || kind == 4) && aUv.x > .5;
  vFill = mix(aTop, aBottom, clamp(across ? t.x : t.y, 0., 1.));
  float c = cos(aHow.z), s = sin(aHow.z);
  vec2 at = aBox.xy + half_ + vec2(c*vP.x - s*vP.y, s*vP.x + c*vP.y);
  gl_Position = vec4(at.x/uScreen.x*2. - 1., 1. - at.y/uScreen.y*2., 0., 1.);
}

