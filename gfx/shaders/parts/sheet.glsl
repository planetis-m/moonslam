// What every shader of a view is told, and small maths. The block is lighting.nim's
// Sheet, in the same order.
#extension GL_EXT_control_flow_attributes : enable
#ifdef FRAG
#define UNIFORMS(slot) layout(set = 3, binding = slot, std140) uniform
#else
#define UNIFORMS(slot) layout(set = 1, binding = slot, std140) uniform
#endif

UNIFORMS(0) Sheet {
  vec4 uCam;  // where the eye is
  vec4 uLook;  // view direction
  vec4 uView;  // width, height, pixels per metre at 1 m, line scale
  vec4 uPrint;  // hatch pitch, seconds, how far the camera is, blindness
  vec4 uSunMap;  // size, texel width, texel height, depth range
  mat4 uSunM;
  mat4 uTileM[3];
  vec4 uTile[3];  // near, far, texel size, tile size
  vec4 uSun;
  vec4 uSweep;  // where day turns to night
  vec4 uCount;  // lights, which only Nim reads, shades, eyes, glows
  vec4 uLight[14];
  vec4 uLightInk[14];
  vec4 uShade[4];
  vec4 uEye[4];
  vec4 uGlow[10];
  vec4 uGlowInk[10];
  mat4 viewMatrix;
  mat4 projectionMatrix;
  mat4 uUnproject;  // clip space back to the world
  uvec4 uNear[80];  // 32 x 20 squares of 4 m: a bit for each light that
  // can matter there, 16 bits a square
};

#define uClock uPrint.y  // seconds of drawing time
const float TAU = 6.28318530718, PI = 3.14159265359;

float sat(float x) {
  return clamp(x, 0., 1.);
}

// Turned clockwise, as seen with y up.
vec2 spin(vec2 p, float a) {
  float c = cos(a), s = sin(a);
  return vec2(c*p.x + s*p.y, c*p.y - s*p.x);
}

