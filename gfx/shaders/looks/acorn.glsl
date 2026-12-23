// Moss's acorn.
//// head
#include "plants.glsl"
//// detail
float nh = dot(s.N, normalize(s.L + s.V));
grown(s, id, nh);
