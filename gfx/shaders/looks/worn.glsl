// What is worn, and how it moves when nothing more is said.
// SKINNED
// Numbers: 0 live, 1 fit, 2 floor.
//// vertex head
#include "fitted.glsl"
//// before
fitted(part, p, n, g);
//// move
if (p.y > -9.) p.y = max(p.y, mix(NUMBER(2).x, p.y, .03));
