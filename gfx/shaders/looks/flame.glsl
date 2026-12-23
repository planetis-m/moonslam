// The flame of the jet skates.
// PLAIN
//// detail
paint(s, uInks(2), uInks(3), cut(-vQ.z*.6
    + .8*(1. - abs(dot(s.N, s.V))) - .5 - .16*zig(atan(vQ.x, vQ.y)*1.6
    + floor(uClock*14.)*3.7)));
s.glow = 1.;
