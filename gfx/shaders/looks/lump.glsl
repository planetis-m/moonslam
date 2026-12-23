// A lump of earth that flies about.
// PLAIN
// Numbers: 0 aLit, 1 aShade.
//// detail
s.lit = NUMBER(0).xyz;
s.shade = NUMBER(1).xyz;
s.h = dot(vQ, vec3(.5, .9, .3));
s.dh = grad(s.h);
s.tone += .1;
