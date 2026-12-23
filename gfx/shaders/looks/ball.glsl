// Superball's ball.
// PLAIN
//// detail
vec3 q = vQ*.28;
float w = (q.y*4.2 + q.x*2.6 - q.z*1.5)*1. + 1.3*vn3(q*6.5 + 3.);
s.tone *= .2;
paint(s, uInks(2), uInks(3), bars(w, .46));
