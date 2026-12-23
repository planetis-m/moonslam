// The walls of Digby's pit.
// PLAIN
//// detail
float cut_ = step(1.5, length(vO));
bool cold = vP.z < 0.;
if (cut_ > .5) {
  s.lit = cold ? vec3(.7059, .7647, .8549) : vec3(.9412, .8118, .5961);
  s.shade = cold ? vec3(.3098, .3647, .6275) : vec3(.6039, .4353, .7059);
} else {
  float k = facet(vQ.xz*2.4 + vQ.y*3.);
  s.line = .7*pen(k - .5, 1.);
  s.tone = .1 + .12*step(.5, k);
  s.dark = .15;
}
