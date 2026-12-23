// The part of the screen that figures and their outlines can reach.
#include "corner.glsl"
layout(location = 0) in vec4 aBox;  // clip space
layout(location = 1) in vec4 aHow;  // reach in pixels, which: see lines.frag
layout(location = 0) flat out ivec2 vHow;

void main() {
  vec2 q = cornerOf()*.5 + .5;
  vHow = ivec2(aHow.xy);
  gl_Position = vec4(mix(aBox.xy, aBox.zw, q), 0., 1.);
}

