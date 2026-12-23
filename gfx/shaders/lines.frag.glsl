// Outlines, and silhouettes behind walls, from what who.frag wrote. The depth
// it gives lets every sample decide what is in front.
#include "light.glsl"
#include "ink.glsl"
layout(set = 2, binding = 0) uniform sampler2D uDeep;
layout(set = 2, binding = 1) uniform sampler2D uWho;
layout(set = 2, binding = 2) uniform sampler2D uTiles;
#define FIRST_BUFFER 3
#include "instance.glsl"
// How far to search; 0 outlines, 1 what walls hide, 2 what shows through them.
layout(location = 0) flat in ivec2 vHow;
layout(location = 0) out vec4 oCol;
int vWho;
#include "covered.glsl"
#include "glimpse.glsl"

vec4 who(ivec2 p) {
  return texelFetch(uWho, p, 0);
}

bool inFront(vec4 w) {
  return w.r > .5;
}

int instance(vec4 w) {
  return int(w.b*255. + .5) + int(w.a*255. + .5)*256;
}

float deep(ivec2 p, vec4 w) {
  return texelFetch(uDeep, p, 0).r*(inFront(w) ? 50. : 1.);
}

vec3 world(vec2 p, float z) {
  vec4 W = uUnproject*vec4(p.x/uView.x*2. - 1., 1. - p.y/uView.y*2., z, 1.);
  return W.xyz/W.w;
}

float away(float z) {
  return projectionMatrix[3][2]/(z + projectionMatrix[2][2]);
}

float nearer(float z, float metres) {
  return projectionMatrix[3][2]/max(away(z) - metres, .01) - projectionMatrix[2][2];
}

void main() {
  ivec2 here = ivec2(gl_FragCoord.xy);
  vec4 tile = texelFetch(uTiles, here >> 3, 0);
  bool one = tile.x == tile.y;
  if (tile.y == 0. || one && tile.w > .5 && vHow.y != 1) discard;
  vec4 w = who(here);
  bool behind = vHow.y == 1, own = w.r > 0.;
  vec3 ray = world(gl_FragCoord.xy, .5) - uCam.xyz;
  vec2 q = uCam.xz + ray.xz*((1.6 - uCam.y)/ray.y);
  float h = dot(q, vec2(.6, -.8)), dh = grad(h);
  if (own && behind) {
    if (inFront(w)) discard;
    float z = deep(here, w);
    vWho = gWho = instance(w);
    vec3 P = world(gl_FragCoord.xy, z);
    if (!covered(P)) discard;
    vec3 ink = instances[gWho].line.rgb;
    whichPrint(P);
    float side = step(ink.r, ink.b), k = step(w.g*2. - 1., .42),
        e = engrave(h, dh, mix(.56, .24, k)*mix(1., .5, side), uPrint.x*1.15);
    oCol = vec4(ink*(gNight ? 1. : .86), max(e, mix(.18, .05, side)));
    gl_FragDepth = nearer(z, .05);
    return;
  }
  // The nearest texel of another figure, going outwards: 0, -2, 2, -4 and so
  // on. A gather gives four of them, in the order 01 11 10 00.
  int R = tile.z > 0. ? vHow.x : (vHow.x*4 + 6)/7 + 1;
  ivec2 to = ivec2(0);
  vec2 texel = 1./vec2(textureSize(uWho, 0));
  float far = 1e9, end = R*R + 1;
  vec4 front = vec4(vHow.y == 2 ? 1. : 0.);
  if (!(own && one))
    for (int j = 0; j <= R + 1 && j*j < end; j++) {
      int y = (j & 1) == 0 ? j : -j - 1;
      for (int i = 0; i*i + j*j < end; i++) {
        int x = (i & 1) == 0 ? i : -i - 1;
        vec4 m = textureGather(uWho, vec2(here + ivec2(x, y) + 1)*texel),
            X = vec4(x, x + 1, x + 1, x), Y = vec4(y + 1, y + 1, y, y), d = X*X + Y*Y;
        d += 1e9*(1. - step(.001, m)*step(.001,
            abs(m - w.r))*(1. - abs(step(.5, m) - front)));
        for (int k = 0; k < 4; k++)
          if (d[k] < far) {
            far = end = d[k];
            to = ivec2(X[k], Y[k]);
          }
      }
    }
  ivec2 at = here + to;
  bool rim = false;
  if (own && inFront(w) == (vHow.y == 2)) {
    // On another figure, or at the rim: there the line shows where the figure
    // leaves a sample free.
    float r = w.r;
    rim = far > 1e8;
    if (!rim) rim = deep(at, who(at)) > deep(here, w);
    if (rim && r == who(here + ivec2(1, 0)).r && r == who(here - ivec2(1, 0)).r
        && r == who(here + ivec2(0, 1)).r && r == who(here - ivec2(0, 1)).r)
      discard;
  }
  if (rim) {
    at = here;
    far = 0.;
  } else w = who(at);
  if (far > 1e8) discard;
  vWho = gWho = instance(w);
  Instance I = instances[gWho];
  float z = deep(at, w), px = away(z)/uView.z, fine = uView.w*.5,
      grow = pow(clamp(.0105/px, .2, 12.), .42)*fine*(1.
      + .5*smoothstep(.003, .01, px*fine))*max(1., .75/fine), d = max(sqrt(far) - .5, 0.);
  vec3 P = world(vec2(at) + .5, z), ink = I.line.rgb;
  if (behind && (inFront(w) || !covered(P))) discard;
  float width = I.line.w > .5 ? 5.6 : behind && ink.b > ink.r ? 2.7 : 4.,
      a = sat(width*grow - d + .5);
  if (I.line.w > .5) {  // yours has a dark line around the coloured one
    ink = mix(vec3(.105, .035, .19), ink, a);
    a = sat(7.4*grow - d + .5);
  }
  if (I.ghost.x > 0. && I.ghost.y > .5) a *= mix(1., glimpse(P), I.ghost.x);
  if (a < .004) discard;
  oCol = vec4(ink, a);
  gl_FragDepth = rim ? (inFront(w) ? nearer(z, -.15)*.02 : nearer(z, -.15)) : inFront(w)
      ? 0. : nearer(z, .02 + px*(d + 2.));
}

