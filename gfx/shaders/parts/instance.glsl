// The buffers of the frame. `FIRST_BUFFER` is the first storage binding, after the
// stage's samplers. Instance is renderer.nim's InstanceData, in the same order.
struct Instance {
  vec4 place[3];  // rows of the model matrix
  vec4 material;  // lift, calm, rays, glow
  vec4 state;  // self light, flash, how much of the ink is drawn, the mark that its
  // parts share
  vec4 ghost;  // faded, shows glimpses, glass, cheap light's height
  vec4 rows;  // first bone row or -1, first number, first ink, number among its kind
  vec4 line;  // the outline's colour, w: your own figure
  vec4 inkDark, inkLit;  // the pen's colour in shade and in light
  vec4 nib;  // width, outward shift, width in light, pull to the eye
  vec4 wet;  // painting it in: base, how far, centre of the brush
  vec4 stop[3];  // what hides it: a segment on the ground
  vec4 stopSize[3];  // radius, height; and what found no other place:
  // [0] first shared number, first fixed number
  // [1] w: 1 if drawn in front of everything
  // [2] number of its look and of how it moves in its family
};

#ifdef FRAG
#define STAGE_SET 2
#else
#define STAGE_SET 0
#endif
layout(set = STAGE_SET, binding = FIRST_BUFFER, std430) readonly buffer Instances {
  Instance instances[];
};

layout(set = STAGE_SET, binding = FIRST_BUFFER + 1, std430) readonly buffer Rows {
  vec4 uRow[];
};  // bones, and numbers for looks

layout(set = STAGE_SET, binding = FIRST_BUFFER + 2, std430) readonly buffer Paints {
  vec4 uPaint[];
};

// A look's own numbers and inks; `gWho` is the instance at hand.
int gWho;
#define NUMBER(i) uRow[int(instances[gWho].rows.y) + (i)]
#define SHARED(i) uRow[int(instances[gWho].stopSize[0].z) + (i)]  // the look's
#define FIXED(i) uPaint[int(instances[gWho].stopSize[0].w) + (i)]  // sent once
#define uBone(i) uRow[int(instances[gWho].rows.x) + (i)]
#define uGhost instances[gWho].ghost
// The numbers of its look and of how it moves in families.nim.
#define uKind instances[gWho].stopSize[2].z
#define uMover instances[gWho].stopSize[2].w
#define uInks(i) uPaint[int(instances[gWho].rows.z) + (i)].rgb
#ifndef FRAG
#ifndef HAS_EXTRA
vec4 vExtra;
#endif
layout(set = 0, binding = FIRST_BUFFER + 3, std430) readonly buffer Visible {
  uint visible[];
};

#define WHO int(visible[gl_InstanceIndex])
#define uNth int(instances[gWho].rows.w)

mat4 place() {
  vec4 a = instances[gWho].place[0], b = instances[gWho].place[1],
      c = instances[gWho].place[2];
  return mat4(a.x, b.x, c.x, 0., a.y, b.y, c.y, 0., a.z, b.z, c.z, 0., a.w, b.w, c.w, 1.);
}

void bend(vec4 si, vec4 sw, inout vec3 p, inout vec3 n, inout vec3 g) {
  vec4 a = vec4(0.), b = vec4(0.), c = vec4(0.);
  int first = int(instances[gWho].rows.x);
  for (int k = 0; k < 4; k++) {
    int i = first + int(si[k])*3;
    float w = sw[k];
    if (w > 0.) {
      a += uRow[i]*w;
      b += uRow[i + 1]*w;
      c += uRow[i + 2]*w;
    }
  }
  vec4 q = vec4(p, 1.);
  p = vec3(dot(a, q), dot(b, q), dot(c, q));
  n = normalize(vec3(dot(a.xyz, n), dot(b.xyz, n), dot(c.xyz, n)));
  g = vec3(dot(a.xyz, g), dot(b.xyz, g), dot(c.xyz, g));
}

#endif
