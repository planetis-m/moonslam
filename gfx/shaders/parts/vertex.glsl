// A shape's vertex, as in shapes.nim's Vertex. A look's own code replaces the
// marked places.
layout(location = 0) in vec3 aPosition;
layout(location = 1) in vec4 aN;  // normal
layout(location = 2) in vec4 aG;  // which way the hatching climbs; hollow
layout(location = 3) in vec4 aX;  // hatch height, distance to a seam, u, v
layout(location = 4) in uvec4 aMat;  // ink, part, pen strength, worn edge
#ifdef SKIN
layout(location = 5) in uvec4 aJoints;
layout(location = 6) in vec4 aWeights;
#endif
#define aM vec4(aMat)
vec3 gBase;  // where the figure stands; a look may move it
@HEAD

void standing(out vec3 p, out vec3 n, out vec3 g) {
  p = aPosition;
  n = aN.xyz;
  g = aG.xyz;
  mat4 M4 = place();
  gBase = M4[3].xyz;
#ifdef SKIN
  int part = int(aJoints.x);
  {
    @BEFORE
  }
  bend(vec4(aJoints), aWeights, p, n, g);
  {
    @MOVE
  }
  p = (M4*vec4(p, 1.)).xyz;
  n = mat3(M4)*n;
  g = mat3(M4)*g;
#else
  {
    @MOVE
  }
  p = (M4*vec4(p, 1.)).xyz;
  n = mat3(M4)*n;
  g = mat3(M4)*g;
#endif
}

