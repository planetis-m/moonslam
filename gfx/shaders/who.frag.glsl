// Red: the mark that parts of one figure share, plus 128 if it is drawn in
// front of everything. Green: how much it turns to the light. Blue, alpha: the
// instance.
#include "light.glsl"
#define FIRST_BUFFER 0
#include "instance.glsl"
layout(location = 0) in vec3 vN;
layout(location = 1) flat in int vWho;
layout(location = 0) out vec4 oWho;

void main() {
  float mark = instances[vWho].state.w;
  bool front = instances[vWho].stopSize[1].w > .5;
  float lit = dot(normalize(vN), normalize(vec3(uSun.x, .9, uSun.z)));
  oWho = vec4(mark + (front && gl_FragCoord.z <= .02 ? 128. : 0.),
      sat(lit*.5 + .5)*255., vWho & 255, vWho >> 8)/255.;
}

